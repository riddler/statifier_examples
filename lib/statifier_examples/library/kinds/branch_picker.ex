defmodule StatifierExamples.Library.Kinds.BranchPicker do
  @moduledoc """
  The branch picker, the one kind in `StatifierExamples.Library.Kinds`: a
  `label`, a template riddler renders, and the `branches` a patron picks
  among, each a map of a `value` and a `label`, carried as the document
  writes them.

  Riddler admits it with these two fields and resolves it as any leaf. It
  is not a question to riddler: riddler validates no response for it. The
  branch a patron picks reaches the host under the element's `key` in the
  submit's responses, which `RiddlerLiveView.Journey` reads from the form
  for a kind its component map draws.
  """

  @behaviour Riddler.Screens.Type

  @doc "A branch picker's fields: a `label` and its `branches`, both required."
  @impl Riddler.Screens.Type
  @spec fields() :: %{required: [atom()], optional: [atom()]}
  def fields, do: %{required: [:label, :branches], optional: []}

  @doc """
  Raises no finding of its own: the shape of `branches` is the schema
  fragment's (`StatifierExamples.Library.Kinds.schema/1`), and the
  component draws only the branches that carry a string `value` and
  `label`.
  """
  @impl Riddler.Screens.Type
  @spec validate(Riddler.Screens.Type.element()) :: [Riddler.Finding.t()]
  def validate(_element), do: []
end
