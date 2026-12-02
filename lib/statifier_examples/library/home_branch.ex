defmodule StatifierExamples.Library.HomeBranch do
  @moduledoc """
  A new patron's home branch, as a Journey in two steps: the patron's
  name, then the branch they collect holds from.

  Two documents, the block half and the element half of one Path, both
  under `priv/library/`: `patron_home_branch.json` is a `core.sequence` of
  two `myapp.step` blocks (`StatifierExamples.Signup.ReturnableStep`), and
  `patron_home_branch_screens.json` says what is on their screens.

  It is the Path that shows what riddler 0.10 adds to a screen:

    * the name screen sets its two questions out in a `group` titled "Your
      name" holding a `row`, so a client that names `riddler.screens/2` is
      handed the tree, and one that names no set is handed the flattened
      screen, the group's title first as a `heading`;
    * the branch screen shows the library's own kind, the branch picker
      (`StatifierExamples.Library.Kinds`), so a client that does not name
      `library.kinds/1` is handed riddler's `unsupported_elements` waiting
      answer for it.

  The screens document carries a kind of the library's own, so it is
  admitted only with that set passed, and it is kept out of
  `priv/fixtures/`, whose screens documents are each admitted with none.
  Like the patron registration steps, it is run as a supplied Path:
  `options/0`, with the library's set beside it, is what every
  `StatifierExamples.Signup.Journey` call over it takes, and `StatifierExamplesWeb.SignupJourneyLive` runs it under the
  key `key/0`.
  """

  alias StatifierBlocks.{Decode, Document}

  @key "patron_home_branch"
  @path_file "patron_home_branch.json"
  @screens_file "patron_home_branch_screens.json"

  @doc "The key a page names this Path by."
  @spec key() :: String.t()
  def key, do: @key

  @doc "The Path: the block document of `myapp.step` blocks."
  @spec document() :: Document.t()
  def document do
    case Decode.decode(File.read!(library_file(@path_file))) do
      {:ok, document} -> document
      {:error, error} -> raise "#{@path_file} is not a block document: #{inspect(error)}"
    end
  end

  @doc "The screens document the Path's steps name, decoded."
  @spec screens() :: map()
  def screens, do: @screens_file |> library_file() |> File.read!() |> Jason.decode!()

  @doc """
  The options every `StatifierExamples.Signup.Journey` call over this Path
  takes beside the library's type set: the screens document and the Path.
  The screens document is admitted only with `StatifierExamples.Library.Kinds`
  passed under `sets:`, which `StatifierExamplesWeb.JourneyHost.path_options/1`
  adds for this Path.
  """
  @spec options() :: [screens: map(), path: Document.t()]
  def options, do: [screens: screens(), path: document()]

  @spec library_file(String.t()) :: Path.t()
  defp library_file(file),
    do: Path.join([Application.app_dir(:statifier_examples), "priv", "library", file])
end
