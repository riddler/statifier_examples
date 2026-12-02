defmodule StatifierExamples.ScreenEditor.Group do
  @moduledoc """
  `myapp.screens.group`: a titled, vertical run of elements that survives
  resolution - a patron's address, set out under "Your address", say.

  Its `elements` slot holds what the group shows, in order, and needs at
  least one, because a group with none has nothing to show. `title` is
  the group's own heading, and `style` a hint a renderer reads, offered as
  an open list (`StatifierExamples.ScreenEditor.field_candidates/0`):
  `card` or `plain`. Its other fields are the ones every element carries
  (`StatifierExamples.ScreenEditor.Element`).

  A group is a type of a version 2 screen document, and riddler says how
  deep groups and rows may nest; the walk writes what the author placed
  and riddler's findings say what it refuses.
  """

  use StatifierBlocks.BlockType

  alias StatifierExamples.ScreenEditor.Element

  @impl StatifierBlocks.BlockType
  def slots(_config), do: [{"elements", :at_least_one, "Elements"}]

  @impl StatifierBlocks.BlockType
  def config_schema(_config) do
    Element.common_fields() ++
      [
        Element.field("title", :string, "Title", false, ""),
        Element.field("style", :string, "Style", false, "")
      ]
  end

  @impl StatifierBlocks.BlockType
  def validate_config(config), do: Element.validate(config, [])

  @impl StatifierBlocks.BlockType
  def palette_entry do
    %{
      label: "Group",
      group: "Screens",
      description: "A titled run of elements, one under the other.",
      icon: "rectangle-group",
      keywords: ["group", "section", "card", "fieldset", "container"],
      order: 13
    }
  end

  @impl StatifierBlocks.BlockType
  def emit(_block, context), do: Element.emit_elements(context)
end
