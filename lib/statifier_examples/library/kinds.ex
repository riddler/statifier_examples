defmodule StatifierExamples.Library.Kinds do
  @moduledoc """
  The library's own element types, in the one type set this app names:
  `library.kinds/1` (`Riddler.Screens.TypeSet`).

  It holds one kind, the branch picker, `"branch_picker"`
  (`StatifierExamples.Library.Kinds.BranchPicker`): the branches a patron
  may collect holds from, each with the line a patron reads about it, of
  which the patron picks one.

  Riddler knows the kind only in a call this set is passed to, and in no
  other way. This app passes it in three places:

    * where it admits a screens document that carries the kind
      (`StatifierExamples.Signup.Screens.admit/2`);
    * where `StatifierExamples.Signup.Journey` presents a screen, under
      `"sets"` in the screen status's options, beside the `"supports"` the
      client named;
    * to `RiddlerLiveView.Journey`, in its `sets` assign, beside the
      component map that draws the kind
      (`StatifierExamplesWeb.LibraryKinds.components/0`).

  A client that does not name `library.kinds/1` is handed a screen showing
  a branch picker as riddler's `unsupported_elements` waiting answer.
  """

  @behaviour Riddler.Screens.TypeSet

  alias StatifierExamples.Library.Kinds.BranchPicker

  @name "library.kinds/1"
  @branch_picker "branch_picker"

  @doc "The set's name, as a client names it in `supports`."
  @impl Riddler.Screens.TypeSet
  @spec name() :: String.t()
  def name, do: @name

  @doc "The set's one kind: the branch picker."
  @impl Riddler.Screens.TypeSet
  @spec types() :: %{String.t() => module()}
  def types, do: %{@branch_picker => BranchPicker}

  @doc """
  The JSON Schema fragment describing a branch picker: a `label`, and the
  `branches` to pick among, each a `value` and a `label`.
  """
  @impl Riddler.Screens.TypeSet
  @spec schema(String.t()) :: map()
  def schema(@branch_picker) do
    %{
      "type" => "object",
      "required" => ["type", "key", "label", "branches"],
      "properties" => %{
        "type" => %{"const" => @branch_picker},
        "key" => %{"type" => "string"},
        "label" => %{"type" => "string"},
        "branches" => %{
          "type" => "array",
          "minItems" => 1,
          "items" => %{
            "type" => "object",
            "required" => ["value", "label"],
            "properties" => %{
              "value" => %{"type" => "string"},
              "label" => %{"type" => "string"}
            }
          }
        }
      }
    }
  end
end
