defmodule Libwbxml.TreeTest do
  use ExUnit.Case, async: true

  alias Libwbxml.Tree
  alias Libwbxml.Tree.{Attribute, CData, Element, SubTree, Text}

  doctest Libwbxml.Tree

  defp elt(name, children \\ [], attrs \\ []),
    do: %Element{name: {:literal, name}, attrs: attrs, children: children}

  defp text(data), do: %Text{data: data}

  test "element_name/1 handles token and literal names for elements and attributes" do
    assert Tree.element_name(elt("Sync")) == "Sync"

    assert Tree.element_name(%Element{
             name: {:token, %{name: "Ping", page: 13, token: 5, options: []}}
           }) == "Ping"

    assert Tree.element_name(%Attribute{name: {:token, %{name: "href", page: 0, token: 6}}}) ==
             "href"

    assert Tree.element_name(%Attribute{name: {:literal, "custom"}}) == "custom"
  end

  test "has_child_element?/1" do
    assert Tree.has_child_element?(elt("a", [text("x"), elt("b")]))
    refute Tree.has_child_element?(elt("a", [text("x"), %CData{children: [text("y")]}]))
    refute Tree.has_child_element?(elt("a"))
    refute Tree.has_child_element?(text("x"))
    assert Tree.has_child_element?(%CData{children: [elt("b")]})
    refute Tree.has_child_element?(%SubTree{tree: %Tree{}})
  end

  test "find_element/3 searches siblings and, optionally, descendants" do
    inner = elt("Type", [text("t")])
    meta = elt("Meta", [inner])
    nodes = [text("skip"), elt("Other"), meta, elt("Meta", [])]

    assert Tree.find_element(nodes, "Meta") == meta
    assert Tree.find_element(nodes, "Type") == nil
    assert Tree.find_element(nodes, "Type", true) == inner
    assert Tree.find_element([], "Meta") == nil
    # depth-first: a match inside an earlier sibling wins over a later sibling
    later = elt("Type")
    assert Tree.find_element([meta, later], "Type", true) == inner
  end

  describe "syncml_data_type/2" do
    defp item(type_text, extra \\ []) do
      meta = elt("Meta", [elt("Type", [text(type_text)])])
      data = elt("Data", [text("payload")])
      {data, elt("Item", [meta, data] ++ extra)}
    end

    test "non-Data elements and non-element nodes are :normal" do
      assert Tree.syncml_data_type(elt("Meta"), []) == :normal
      assert Tree.syncml_data_type(text("x"), [elt("Data")]) == :normal
      assert Tree.syncml_data_type(%SubTree{}, []) == :normal
      assert Tree.syncml_data_type(%CData{}, []) == :normal
    end

    test "Meta/Type in the parent selects the type" do
      for {type, expected} <- [
            {"application/vnd.syncml-devinf+wbxml", :wbxml},
            {"application/vnd.syncml-devinf+xml", :normal},
            {"application/vnd.syncml.dmtnds+wbxml", :wbxml},
            {"application/vnd.syncml.dmtnds+xml", :normal},
            {"text/clear", :clear},
            {"text/directory;profile=vCard", :directory_vcard},
            {"text/x-vcard", :vcard},
            {"text/x-vcalendar", :vcalendar},
            {"text/plain", :normal}
          ] do
        {data, item} = item(type)
        assert Tree.syncml_data_type(data, [item, elt("Results")]) == expected, type
      end
    end

    test "Meta/Type in the grandparent is used when the parent has none" do
      data = elt("Data")
      item = elt("Item", [data])
      meta = elt("Meta", [elt("Type", [text("text/x-vcard")])])
      cmd = elt("Replace", [meta, item])

      assert Tree.syncml_data_type(data, [item, cmd]) == :vcard
    end

    test "a parent Meta without Type falls through to the grandparent's Meta" do
      data = elt("Data")
      item = elt("Item", [elt("Meta", [elt("Format", [text("b64")])]), data])
      cmd = elt("Add", [elt("Meta", [elt("Type", [text("text/x-vcalendar")])]), item])

      assert Tree.syncml_data_type(data, [item, cmd]) == :vcalendar
    end

    test "Type whose first child is not text is ignored" do
      data = elt("Data")
      item = elt("Item", [elt("Meta", [elt("Type", [elt("X")])]), data])

      assert Tree.syncml_data_type(data, [item, elt("Add")]) == :vobject
      assert Tree.syncml_data_type(data, [item, elt("Results")]) == :normal
    end

    test "Data inside an Add/Replace item with no known type is a vObject" do
      data = elt("Data", [text("BEGIN:VCARD")])
      item = elt("Item", [data])

      assert Tree.syncml_data_type(data, [item, elt("Replace")]) == :vobject
      assert Tree.syncml_data_type(data, [item, elt("Add")]) == :vobject
      assert Tree.syncml_data_type(data, [item, elt("Delete")]) == :normal
      assert Tree.syncml_data_type(data, [item]) == :normal
      assert Tree.syncml_data_type(data, []) == :normal
    end

    test "a CDATA node is checked through its parent element" do
      cdata = %CData{children: [text("BEGIN:VCARD")]}
      data = elt("Data", [cdata])
      item = elt("Item", [data])

      assert Tree.syncml_data_type(cdata, [data, item, elt("Replace")]) == :vobject
      assert Tree.syncml_data_type(cdata, [data, item, elt("Sync")]) == :normal
    end
  end
end
