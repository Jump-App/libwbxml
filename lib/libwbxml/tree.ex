defmodule Libwbxml.Tree do
  @moduledoc """
  The document tree shared by the WBXML parser, the XML reader, the WBXML
  encoder and the XML writer.

  Port of the data model in upstream `wbxml_tree.h` / `wbxml_elt.h`
  (libwbxml 0.11.10), plus the few tree helpers from `wbxml_tree.c` that the
  codecs use. Nodes are plain structs; there are no parent pointers, so
  helpers that need context take the list of ancestors explicitly.

  ## Nodes

  | Struct                    | Upstream                       | Fields |
  |---------------------------|--------------------------------|--------|
  | `Libwbxml.Tree`           | `WBXMLTree`                    | `lang` (language atom), `orig_charset` (MIBenum), `root` (`Element`) |
  | `Libwbxml.Tree.Element`   | `WBXML_TREE_ELEMENT_NODE`      | `name`, `attrs` (`[Attribute]`), `children` |
  | `Libwbxml.Tree.Attribute` | `WBXMLAttribute`               | `name`, `value` (string) |
  | `Libwbxml.Tree.Text`      | `WBXML_TREE_TEXT_NODE`         | `data` (string) |
  | `Libwbxml.Tree.CData`     | `WBXML_TREE_CDATA_NODE`        | `children` (text nodes) |
  | `Libwbxml.Tree.PI`        | `WBXML_TREE_PI_NODE`           | `target`, `data` |
  | `Libwbxml.Tree.SubTree`   | `WBXML_TREE_TREE_NODE`         | `tree` (an embedded `Libwbxml.Tree`, e.g. SyncML DevInf) |

  Element and attribute names are either `{:token, entry}` — `entry` being a
  tag/attribute map from the token tables with at least the keys `:name`,
  `:page` and `:token` (tags also carry `:options`) — or `{:literal, name}`
  for names that have no token (`WBXML_VALUE_LITERAL`). This module treats
  the entry as opaque and only reads `:name`.
  """

  defmodule Element do
    @moduledoc "An element node. See `Libwbxml.Tree`."
    defstruct name: nil, attrs: [], children: []

    @type t :: %__MODULE__{
            name: Libwbxml.Tree.name(),
            attrs: [Libwbxml.Tree.Attribute.t()],
            children: [Libwbxml.Tree.tree_node()]
          }
  end

  defmodule Attribute do
    @moduledoc "An attribute of an element. See `Libwbxml.Tree`."
    defstruct name: nil, value: ""

    @type t :: %__MODULE__{name: Libwbxml.Tree.name(), value: String.t()}
  end

  defmodule Text do
    @moduledoc "A text node. See `Libwbxml.Tree`."
    defstruct data: ""

    @type t :: %__MODULE__{data: String.t()}
  end

  defmodule CData do
    @moduledoc "A CDATA section; its children are `Libwbxml.Tree.Text` nodes."
    defstruct children: []

    @type t :: %__MODULE__{children: [Libwbxml.Tree.tree_node()]}
  end

  defmodule PI do
    @moduledoc "A processing instruction. See `Libwbxml.Tree`."
    defstruct target: nil, data: nil

    @type t :: %__MODULE__{target: String.t() | nil, data: String.t() | nil}
  end

  defmodule SubTree do
    @moduledoc "An embedded document (SyncML DevInf / DM DDF). See `Libwbxml.Tree`."
    defstruct tree: nil

    @type t :: %__MODULE__{tree: Libwbxml.Tree.t()}
  end

  defstruct lang: nil, orig_charset: nil, root: nil

  @typedoc "A tokenised name (`{:token, table_entry}`) or a literal one."
  @type name ::
          {:token, %{required(:name) => String.t(), optional(atom()) => term()}}
          | {:literal, String.t()}

  @type tree_node :: Element.t() | Text.t() | CData.t() | PI.t() | SubTree.t()

  @type t :: %__MODULE__{
          lang: atom() | nil,
          orig_charset: non_neg_integer() | nil,
          root: Element.t() | nil
        }

  @typedoc """
  SyncML `<Data>` content type, as `WBXMLSyncMLDataType`:

  * `:normal` — no specific type
  * `:wbxml` — `application/vnd.syncml-devinf+wbxml` or
    `application/vnd.syncml.dmtnds+wbxml` (an embedded WBXML document)
  * `:clear` — `text/clear`
  * `:directory_vcard` — `text/directory;profile=vCard`
  * `:vcard` — `text/x-vcard`
  * `:vcalendar` — `text/x-vcalendar`
  * `:vobject` — upstream's hack: any `<Data>` in an `<Add>`/`<Replace>` item
  """
  @type syncml_data_type ::
          :normal | :wbxml | :clear | :directory_vcard | :vcard | :vcalendar | :vobject

  @doc """
  The XML name of an element or attribute node, or of a bare name
  (`wbxml_tag_get_xml_name` / `wbxml_attribute_get_xml_name`).

      iex> Libwbxml.Tree.element_name(%Libwbxml.Tree.Element{name: {:literal, "Foo"}})
      "Foo"
      iex> Libwbxml.Tree.element_name({:token, %{name: "Ping", page: 13, token: 5}})
      "Ping"
  """
  @spec element_name(Element.t() | Attribute.t() | name()) :: String.t()
  def element_name(%Element{name: name}), do: element_name(name)
  def element_name(%Attribute{name: name}), do: element_name(name)
  def element_name({:token, %{name: name}}), do: name
  def element_name({:literal, name}) when is_binary(name), do: name

  @doc """
  True when at least one direct child is an `Element`
  (`wbxml_tree_node_have_child_elt`).
  """
  @spec has_child_element?(tree_node()) :: boolean()
  def has_child_element?(%{children: children}) when is_list(children),
    do: Enum.any?(children, &match?(%Element{}, &1))

  def has_child_element?(_node), do: false

  @doc """
  Finds the first element named `name` in a list of sibling nodes
  (`wbxml_tree_node_elt_get_from_name`). Non-element siblings are skipped.
  With `recursive?` the search also descends, depth-first, into the children
  of each element that does not match.
  """
  @spec find_element([tree_node()], String.t(), boolean()) :: Element.t() | nil
  def find_element(nodes, name, recursive? \\ false)

  def find_element([%Element{} = element | rest], name, recursive?) do
    cond do
      element_name(element) == name ->
        element

      recursive? && element.children != [] ->
        find_element(element.children, name, true) || find_element(rest, name, true)

      true ->
        find_element(rest, name, recursive?)
    end
  end

  def find_element([_other | rest], name, recursive?), do: find_element(rest, name, recursive?)
  def find_element([], _name, _recursive?), do: nil

  @doc """
  Determines the content type of a SyncML `<Data>` node
  (`wbxml_tree_node_get_syncml_data_type`).

  `ancestors` is the chain of enclosing elements, nearest first (`[parent,
  grandparent, …]`), which replaces upstream's parent pointers. For a `CData`
  node the check is performed on its parent element instead.

  The rules, in upstream order:

  1. Anything that is not an element named `Data` is `:normal`.
  2. Look for a `Meta` element among the parent's children, then among the
     grandparent's children, and take the first `Type` element inside it
     whose first child is a text node. Its text selects the type (see
     `t:syncml_data_type/0`); the `+xml` variants of DevInf/DDF are `:normal`.
  3. Otherwise, if the grandparent is named `Add` or `Replace`, `:vobject`.
  4. Otherwise `:normal`.
  """
  @spec syncml_data_type(tree_node(), [Element.t()]) :: syncml_data_type()
  def syncml_data_type(node, ancestors)

  def syncml_data_type(%CData{}, [parent | ancestors]), do: syncml_data_type(parent, ancestors)
  def syncml_data_type(%CData{}, []), do: :normal

  def syncml_data_type(%Element{} = node, ancestors) do
    if element_name(node) == "Data" do
      {parent, grandparent} =
        case ancestors do
          [p, g | _] -> {p, g}
          [p] -> {p, nil}
          [] -> {nil, nil}
        end

      case type_text(parent) || type_text(grandparent) do
        "application/vnd.syncml-devinf+wbxml" -> :wbxml
        "application/vnd.syncml-devinf+xml" -> :normal
        "application/vnd.syncml.dmtnds+wbxml" -> :wbxml
        "application/vnd.syncml.dmtnds+xml" -> :normal
        "text/clear" -> :clear
        "text/directory;profile=vCard" -> :directory_vcard
        "text/x-vcard" -> :vcard
        "text/x-vcalendar" -> :vcalendar
        _ -> vobject_hack(grandparent)
      end
    else
      :normal
    end
  end

  def syncml_data_type(_node, _ancestors), do: :normal

  # Text of the first child of <Meta><Type> under `element`, if that child is
  # a text node; nil otherwise (so the caller falls through to the next
  # ancestor, exactly like upstream's chained && / || expression).
  defp type_text(%Element{children: children}) do
    with %Element{children: meta_children} <- find_element(children, "Meta"),
         %Element{children: [%Text{data: data} | _]} <- find_element(meta_children, "Type") do
      data
    else
      _ -> nil
    end
  end

  defp type_text(_other), do: nil

  defp vobject_hack(%Element{} = grandparent) do
    if element_name(grandparent) in ["Add", "Replace"], do: :vobject, else: :normal
  end

  defp vobject_hack(_other), do: :normal
end
