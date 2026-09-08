defmodule Libwbxml.Parser.TreeBuilder do
  @moduledoc """
  Builds a `Libwbxml.Tree` from the events `Libwbxml.Parser` emits.

  Port of the parser callbacks in upstream `wbxml_tree_clb_wbxml.c` together
  with the node-insertion rule of `wbxml_tree_add_node` (libwbxml 0.11.10).
  Upstream keeps a `current` pointer into a mutable tree; here the open nodes
  form a stack of frames whose top is the node `current` points at, and a
  frame is turned into a `Libwbxml.Tree.Element` / `Libwbxml.Tree.CData` when
  it is popped.

  Behaviour reproduced from upstream:

  * `start_element/3` adds the element under the current node and makes it
    current.
  * `characters/3` first classifies the current node with
    `Libwbxml.Tree.syncml_data_type/2` (this runs for every language, the
    check is purely name based): an embedded WBXML document is parsed with the
    function given as third argument and added as a `SubTree` (or as text if
    that fails); vObject-like content opens a `CData` node, which becomes the
    current node, and the text goes inside it; anything else is a plain text
    node. A text node added right after another text node is merged into it.
  * `end_element/1` pops the current node — twice when the current node is a
    `CData` (the CDATA section is assumed to end with its element) — and does
    nothing at all for the root element. Because a second `characters` call
    inside an open `CData` opens *another* `CData` inside it, this faithfully
    reproduces upstream's mis-nesting for multi-part vObject data.
  * Processing instructions are dropped (`wbxml_tree_clb_wbxml_pi` is a
    no-op).

  All functions return `{:ok, builder}` / `{:error, :internal}` where upstream
  sets `tree_ctx->error`.
  """

  alias Libwbxml.Tree
  alias Libwbxml.Tree.{CData, Element, SubTree, Text}

  defstruct stack: [], root: nil, lang: nil, charset: nil

  @typedoc "An open element (`{:element, name, attrs, children_reversed}`) or CDATA node."
  @type frame ::
          {:element, Tree.name(), [Tree.Attribute.t()], [Tree.tree_node()]}
          | {:cdata, [Tree.tree_node()]}

  @type t :: %__MODULE__{
          stack: [frame()],
          root: Element.t() | nil,
          lang: atom() | nil,
          charset: non_neg_integer() | nil
        }

  @typedoc "Parser for embedded WBXML documents (SyncML DevInf / DDF data)."
  @type embedded_parser :: (binary() -> {:ok, Tree.t()} | {:error, term()})

  @cdata_types [:clear, :directory_vcard, :vcalendar, :vcard, :vobject]

  @doc """
  Starts a document (`wbxml_tree_clb_wbxml_start_document`): records the
  language and the charset the document was parsed with.
  """
  @spec new(atom(), non_neg_integer()) :: t()
  def new(lang, charset), do: %__MODULE__{lang: lang, charset: charset}

  @doc """
  Opens an element with its (already parsed) attributes.
  """
  @spec start_element(t(), Tree.name(), [Tree.Attribute.t()]) :: {:ok, t()} | {:error, :internal}
  def start_element(%__MODULE__{stack: [], root: root}, _name, _attrs) when root != nil do
    # wbxml_tree_add_node() refuses a second root.
    {:error, :internal}
  end

  def start_element(%__MODULE__{} = builder, name, attrs) do
    {:ok, push(builder, {:element, name, attrs, []})}
  end

  @doc """
  Adds character data to the current node, see the module documentation.
  `parse_embedded` is called with the bytes when the current `Data` element
  carries an embedded WBXML document.
  """
  @spec characters(t(), binary(), embedded_parser()) :: {:ok, t()} | {:error, :internal}
  def characters(%__MODULE__{stack: []}, _text, _parse_embedded), do: {:error, :internal}

  def characters(%__MODULE__{} = builder, text, parse_embedded) when is_binary(text) do
    case data_type(builder.stack) do
      :wbxml ->
        case parse_embedded.(text) do
          {:ok, %Tree{} = tree} -> {:ok, add_child(builder, %SubTree{tree: tree})}
          {:error, _reason} -> {:ok, add_child(builder, %Text{data: text})}
        end

      type when type in @cdata_types ->
        {:ok, builder |> push({:cdata, []}) |> add_child(%Text{data: text})}

      :normal ->
        {:ok, add_child(builder, %Text{data: text})}
    end
  end

  @doc """
  Closes the current element.
  """
  @spec end_element(t()) :: {:ok, t()} | {:error, :internal}
  def end_element(%__MODULE__{stack: []}), do: {:error, :internal}
  def end_element(%__MODULE__{stack: [_root]} = builder), do: {:ok, builder}

  def end_element(%__MODULE__{stack: [{:cdata, _} | _]} = builder),
    do: {:ok, builder |> pop() |> pop()}

  def end_element(%__MODULE__{} = builder), do: {:ok, pop(builder)}

  @doc """
  Ends the document: closes whatever is still open and returns the tree.
  """
  @spec finish(t()) :: {:ok, Tree.t()} | {:error, :internal}
  def finish(%__MODULE__{stack: [], root: nil}), do: {:error, :internal}

  def finish(%__MODULE__{stack: [], root: root} = builder),
    do: {:ok, %Tree{lang: builder.lang, orig_charset: builder.charset, root: root}}

  def finish(%__MODULE__{} = builder), do: builder |> pop() |> finish()

  ## Stack operations

  defp push(%__MODULE__{stack: stack} = builder, frame), do: %{builder | stack: [frame | stack]}

  # Closes the top frame and attaches it to its parent (`current = current->parent`).
  defp pop(%__MODULE__{stack: [top]} = builder), do: %{builder | stack: [], root: finalize(top)}

  defp pop(%__MODULE__{stack: [top, parent | rest]} = builder),
    do: %{builder | stack: [append(parent, finalize(top)) | rest]}

  defp add_child(%__MODULE__{stack: [top | rest]} = builder, node),
    do: %{builder | stack: [append(top, node) | rest]}

  # wbxml_tree_add_node(): a text node following a text node is merged into it.
  defp append({:element, name, attrs, children}, node),
    do: {:element, name, attrs, merge_text(node, children)}

  defp append({:cdata, children}, node), do: {:cdata, merge_text(node, children)}

  defp merge_text(%Text{data: new}, [%Text{data: old} | rest]),
    do: [%Text{data: old <> new} | rest]

  defp merge_text(node, children), do: [node | children]

  defp finalize({:element, name, attrs, children}),
    do: %Element{name: name, attrs: attrs, children: Enum.reverse(children)}

  defp finalize({:cdata, children}), do: %CData{children: Enum.reverse(children)}

  ## SyncML data type of the current node

  # wbxml_tree_node_get_syncml_data_type(current): a CDATA node is judged by
  # its parent; only an element named "Data" needs the (expensive) ancestor
  # materialisation.
  defp data_type([{:cdata, _} | rest]), do: element_data_type(rest)
  defp data_type(stack), do: element_data_type(stack)

  defp element_data_type([{:element, name, _attrs, _children} = current | ancestors]) do
    if Tree.element_name(name) == "Data" do
      Tree.syncml_data_type(finalize(current), ancestors |> Enum.take(2) |> Enum.map(&finalize/1))
    else
      :normal
    end
  end

  defp element_data_type(_other), do: :normal
end
