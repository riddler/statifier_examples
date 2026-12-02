defmodule StatifierExamples.ScreenEditor.Row do
  @moduledoc """
  `myapp.screens.row`: elements side by side where there is room - a
  patron's town and postal code on one line, say.

  Its `elements` slot holds what the row shows, in order, and needs at
  least one. `align` places the row's elements across it - `start`,
  `center`, `end` or `stretch` - and `justify` along it - `start`,
  `center`, `end` or `space_between`; each is blank for none, and each is
  a closed list, because riddler admits those values and no other. A
  row's element says how much of the row it asks for with its own
  `weight` (`StatifierExamples.ScreenEditor.Element.common_fields/0`).
  Its other fields are the ones every element carries.

  A row is a type of a version 2 screen document. riddler refuses a row
  inside a row, and a weight on an element that is not a row's; the walk
  writes what the author placed and riddler's findings say so.
  """

  use StatifierBlocks.BlockType

  alias StatifierExamples.ScreenEditor.Element

  @aligns [
    {"", "None"},
    {"start", "Start"},
    {"center", "Center"},
    {"end", "End"},
    {"stretch", "Stretch"}
  ]

  @justifies [
    {"", "None"},
    {"start", "Start"},
    {"center", "Center"},
    {"end", "End"},
    {"space_between", "Space between"}
  ]

  @impl StatifierBlocks.BlockType
  def slots(_config), do: [{"elements", :at_least_one, "Elements"}]

  @impl StatifierBlocks.BlockType
  def config_schema(_config) do
    Element.common_fields() ++
      [
        Element.field("align", {:select, @aligns}, "Align", false, ""),
        Element.field("justify", {:select, @justifies}, "Justify", false, "")
      ]
  end

  @impl StatifierBlocks.BlockType
  def validate_config(config) do
    Element.validate(
      config,
      choice_findings(config, "align", @aligns) ++
        choice_findings(config, "justify", @justifies)
    )
  end

  @impl StatifierBlocks.BlockType
  def palette_entry do
    %{
      label: "Row",
      group: "Screens",
      description: "Elements side by side where there is room.",
      icon: "view-columns",
      keywords: ["row", "columns", "side by side", "inline", "container"],
      order: 14
    }
  end

  @impl StatifierBlocks.BlockType
  def emit(_block, context), do: Element.emit_elements(context)

  defp choice_findings(config, field, choices) do
    value = Map.get(config, field)

    if is_nil(value) or Enum.any?(choices, fn {choice, _label} -> choice == value end),
      do: [],
      else: [{field, "#{field} is one of #{names(choices)}, or blank for none"}]
  end

  defp names(choices) do
    choices
    |> Enum.map(&elem(&1, 0))
    |> Enum.reject(&(&1 == ""))
    |> Enum.join(", ")
  end
end
