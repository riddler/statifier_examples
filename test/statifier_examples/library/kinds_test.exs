defmodule StatifierExamples.Library.KindsTest do
  @moduledoc """
  The library's type set, `library.kinds/1`, and the patron home branch
  Path whose screens carry its one kind, the branch picker: the screens
  document is admitted with the set and refused without it, each branch
  picker it writes keeps to the set's schema fragment, and the Path is a
  block document its palette's schema accepts (it lives under
  `priv/library/`, outside the globs `StatifierExamples.BlockSchemaTest`
  reads).
  """

  use ExUnit.Case, async: true

  alias StatifierBlocks.Schema
  alias StatifierExamples.Charts
  alias StatifierExamples.Library.{HomeBranch, Kinds}
  alias StatifierExamples.Library.Kinds.BranchPicker
  alias StatifierExamples.Signup.Screens

  defp pickers(screens) do
    for screen <- screens["screens"],
        element <- screen["elements"],
        element["type"] == "branch_picker",
        do: element
  end

  test "the set is named library.kinds/1 and holds the branch picker alone" do
    assert Kinds.name() == "library.kinds/1"
    assert Kinds.types() == %{"branch_picker" => BranchPicker}
    assert BranchPicker.fields() == %{required: [:label, :branches], optional: []}
  end

  # Sabotage (run): made `StatifierExamples.Signup.Screens.admit/2` admit
  # with no set whatever it was passed; the screens were refused with the
  # set too and this went red. Restored from a copy.
  test "the home branch screens are admitted with the set, and refused without it" do
    screens = HomeBranch.screens()

    assert {:ok, _admitted} = Screens.admit(screens, sets: [Kinds])
    assert {:error, findings} = Screens.admit(screens)

    assert [%{code: "document.unknown_type", element_key: "home_branch"}] =
             Enum.map(findings, &Map.take(&1, [:code, :element_key]))
  end

  test "every branch picker the screens write keeps to the set's schema fragment" do
    schema = "branch_picker" |> Kinds.schema() |> ExJsonSchema.Schema.resolve()
    pickers = pickers(HomeBranch.screens())

    assert [_picker] = pickers

    for picker <- pickers do
      assert :ok == ExJsonSchema.Validator.validate(schema, picker)
    end

    assert {:error, _errors} =
             ExJsonSchema.Validator.validate(schema, Map.delete(hd(pickers), "branches"))
  end

  test "the home branch Path is a block document its palette's schema accepts" do
    schema = Charts.palette() |> Schema.for_palette() |> ExJsonSchema.Schema.resolve()

    path =
      Path.join([
        Application.app_dir(:statifier_examples),
        "priv",
        "library",
        "patron_home_branch.json"
      ])

    assert :ok == ExJsonSchema.Validator.validate(schema, path |> File.read!() |> Jason.decode!())
    assert HomeBranch.document().id == "bdoc_patron_home_branch"
  end
end
