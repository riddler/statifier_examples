defmodule StatifierExamples.Signup.Validation do
  @moduledoc """
  Whether what a screen collected is good enough to send: the pure check
  `StatifierExamples.Signup.Journey` runs before it raises a button's
  outcome.

  The rules are riddler's. `validate/2` hands the nodes and the responses to
  `Riddler.Screens.validate_screen/3` and turns each finding it answers into
  the pair a page puts beside an input. What it keeps of its own is the
  shape of its answer and the wording a reader sees, and it is deliberately
  a **function over resolved nodes**, not a schema and not a changeset. The
  element document already says which questions a screen asks and what each
  one demands; a second declaration of the same rules somewhere else would
  be a second place for them to drift, which is the argument
  `StatifierExamples.Signup.Screen` makes about buttons.

  ## It checks what is on the screen, not what is in the document

  The nodes it takes are `StatifierExamples.Signup.Screens.resolve/2`'s
  output - conditions already evaluated - so a `required` question whose
  condition hides it is not checked. Every node it is handed is checked: a
  `condition` still on one is dropped before riddler sees it, because the
  caller has already decided the node is on the screen.

  A `group` or a `row` among them is checked through: the nodes go to
  riddler as a version 2 screen, under `elements`, which is the version
  that knows the two containers, so a question a container nests is held
  to its `required`, its `format` and its `checks` as a question beside it
  would be. Wrapped as a version 1 screen they were not: riddler checked
  no question inside a container, and such a press was accepted.
  The nodes are read as resolved nodes are spelled, children under
  `elements`, and a resolved screen holds no variant, so every condition
  is dropped at every depth.

  ## The rules, and the one this app keeps for itself

  `required` and `format` are what riddler checks a `text_question` for. A
  `required` that is not the boolean `true` requires nothing, a blank or
  absent response is not put to a format, and a question answers one
  finding however many of its rules it breaks.

  The one rule this module keeps is which formats a document may ask for.
  Riddler checks more than one, and this app has a reader-facing message
  for `email`, `phone`, `pattern`, `integer` and `number`, and for the date
  and time formats `date`, `time` and `datetime`, alone, so a
  `text_question` naming any other format **raises**, for
  `StatifierExamplesWeb.SignupElements`' reason about an unknown element
  type: a check this app cannot explain to a reader is a screen that cannot
  be finished, which is worse than a page that will not draw.

  ## A question's own checks, against the host's context

  A question may carry `checks`: conditions its author wrote over
  `responses` and `context`, which riddler evaluates after the built-in
  rules (`Riddler.Screens.validate_screen/3`). Riddler's resolve drops them
  from a resolved node, as it drops a condition, so a caller that wants
  them checked puts each shown question's `checks` back from the document
  before it calls `validate/3` (`StatifierExamples.Signup.Journey` does).
  `context` is the host's: `validate/3` and `check/3` put it in the root
  beside the responses, and `validate/2` and `check/2` put an empty one, so
  a check reading `context.today` decides nothing there and raises
  nothing. A failing check is put to a reader in its author's words, the
  check's `message`.

  ## A finding is a pair, and the key is the element key

  `{key, message}` - the same key the response lands at (`responses.<key>`,
  ruled by the operator for Riddler, 2026-09-12), so a page can put the
  message beside the input it belongs to without a second lookup, and the
  order is the document's. The key is riddler's `element_key`; the message is
  this app's for the two codes a shipped screen can raise (a format finding
  is worded for the format the question names), the author's for a failing
  check, and riddler's own for any other, an out-of-range number among them.
  """

  alias Riddler.Finding
  alias Riddler.Screens.Document
  alias StatifierExamples.Signup.Screens

  @typedoc """
  One reason a screen cannot be submitted: the element key of the question
  at fault, and what to tell the reader about it.
  """
  @type finding :: {key :: String.t(), message :: String.t()}

  # The formats this app has a message for, and the message each is put as.
  # See the moduledoc.
  @format_messages %{
    "email" => "must look like an email address",
    "phone" => "must be a phone number, with at least seven digits",
    "pattern" => "must be written in the form this question asks for",
    "integer" => "must be a whole number",
    "number" => "must be a number",
    "date" => "must be a date, written YYYY-MM-DD",
    "time" => "must be a time, written HH:MM or HH:MM:SS",
    "datetime" =>
      "must be a date and time, written YYYY-MM-DDTHH:MM or YYYY-MM-DDTHH:MM:SS, then Z or an offset such as +02:00"
  }
  @formats Map.keys(@format_messages) |> Enum.sort()

  # The screen the nodes are wrapped in to reach riddler. Its key and title
  # are never shown and never read back.
  @screen_key "validated_screen"

  @doc """
  Every reason `nodes` cannot be submitted with `responses`, in document
  order, or `[]`.

  `nodes` are resolved nodes - `StatifierExamples.Signup.Screens.resolve/2`'s
  answer - and `responses` is keyed by element key, as a form posts it.

  ## Examples

      iex> nodes = [%{"type" => "text_question", "key" => "email",
      ...>            "required" => true, "format" => "email"}]
      iex> StatifierExamples.Signup.Validation.validate(nodes, %{"email" => ""})
      [{"email", "is required"}]
      iex> StatifierExamples.Signup.Validation.validate(nodes, %{"email" => "ada"})
      [{"email", "must look like an email address"}]
      iex> StatifierExamples.Signup.Validation.validate(nodes, %{"email" => "ada@example.com"})
      []
  """
  @spec validate([Screens.node_doc()], %{optional(String.t()) => term()}) :: [finding()]
  def validate(nodes, responses) when is_list(nodes) and is_map(responses),
    do: validate(nodes, responses, %{})

  @doc """
  `validate/2` with `context`, the host's root, beside the responses: what
  a question's `checks` read as `context` (the moduledoc's "A question's own
  checks, against the host's context").

      iex> nodes = [%{"type" => "text_question", "key" => "birth_date", "format" => "date",
      ...>            "checks" => [%{"code" => "check.birth_date_in_future",
      ...>                           "condition" => "responses.birth_date::date <= context.today::date",
      ...>                           "message" => "A date of birth cannot be in the future."}]}]
      iex> StatifierExamples.Signup.Validation.validate(nodes, %{"birth_date" => "2031-04-17"},
      ...>   %{"today" => "2026-11-27"})
      [{"birth_date", "A date of birth cannot be in the future."}]
      iex> StatifierExamples.Signup.Validation.validate(nodes, %{"birth_date" => "1990-04-17"},
      ...>   %{"today" => "2026-11-27"})
      []
  """
  @spec validate([Screens.node_doc()], %{optional(String.t()) => term()}, map()) ::
          [finding()]
  def validate(nodes, responses, context)
      when is_list(nodes) and is_map(responses) and is_map(context) do
    formats = formats_by_key(nodes)

    nodes |> refusals(responses, context) |> Enum.map(&pair(&1, formats))
  end

  @doc """
  The same check as `validate/2`, answered as riddler's own findings, for a
  renderer that draws `Riddler.Finding` structs: each carries, as its
  `author_message`, the words `validate/2` pairs its key with for the two
  codes a shipped screen can raise, and keeps riddler's own otherwise.

      iex> nodes = [%{"type" => "text_question", "key" => "email",
      ...>            "required" => true, "format" => "email"}]
      iex> [finding] = StatifierExamples.Signup.Validation.check(nodes, %{"email" => "ada"})
      iex> {finding.code, finding.element_key, finding.author_message}
      {"response.format", "email", "must look like an email address"}
  """
  @spec check([Screens.node_doc()], %{optional(String.t()) => term()}) :: [Finding.t()]
  def check(nodes, responses) when is_list(nodes) and is_map(responses),
    do: check(nodes, responses, %{})

  @doc """
  `check/2` with `context` beside the responses, as `validate/3` takes it.
  """
  @spec check([Screens.node_doc()], %{optional(String.t()) => term()}, map()) :: [Finding.t()]
  def check(nodes, responses, context)
      when is_list(nodes) and is_map(responses) and is_map(context) do
    formats = formats_by_key(nodes)

    nodes
    |> refusals(responses, context)
    |> Enum.map(&%{&1 | author_message: reader_message(&1, formats) || &1.author_message})
  end

  @spec refusals([Screens.node_doc()], %{optional(String.t()) => term()}, map()) ::
          [Finding.t()]
  defp refusals(nodes, responses, context) do
    nodes |> leaves() |> Enum.each(&known_format!/1)

    document = admit!(nodes)
    root = %{"responses" => responses, "context" => context}

    case Riddler.Screens.validate_screen(document, @screen_key, root) do
      :ok -> []
      {:error, findings} -> findings
    end
  end

  @doc """
  The `text_question` formats this module has a reader-facing message
  for. A question naming any other format raises in `validate/2` (see the
  moduledoc).

      iex> StatifierExamples.Signup.Validation.formats()
      ["date", "datetime", "email", "integer", "number", "pattern", "phone", "time"]
  """
  @spec formats() :: [String.t()]
  def formats, do: @formats

  @spec known_format!(Screens.node_doc()) :: :ok
  defp known_format!(%{"type" => "text_question"} = question) do
    case Map.get(question, "format") do
      nil ->
        :ok

      format when format in @formats ->
        :ok

      format ->
        raise ArgumentError,
              "no check for format #{inspect(format)} " <>
                "(question #{inspect(Map.get(question, "key"))})"
    end
  end

  defp known_format!(_not_a_text_question), do: :ok

  # The nodes as one version 2 screen, the version that checks inside a
  # `group` and a `row` (the moduledoc's "It checks what is on the screen,
  # not what is in the document"), every condition dropped at every depth.
  @spec admit!([Screens.node_doc()]) :: Document.t()
  defp admit!(nodes) do
    envelope = %{
      "schema_version" => 2,
      "id" => "edoc_validated",
      "screens" => [
        %{
          "key" => @screen_key,
          "title" => @screen_key,
          "elements" => Enum.map(nodes, &unconditioned/1)
        }
      ]
    }

    case Document.admit(envelope) do
      nil -> raise ArgumentError, "the nodes are not ones riddler admits as a screen's"
      document -> document
    end
  end

  # The format each text question names, by its key: a format finding is
  # worded for the format its question asks for.
  @spec formats_by_key([Screens.node_doc()]) :: %{optional(String.t()) => String.t()}
  defp formats_by_key(nodes) do
    for %{"type" => "text_question", "key" => key, "format" => format} <- leaves(nodes),
        into: %{},
        do: {key, format}
  end

  # The nodes with what a `group` or a `row` nests in among them, at any
  # depth.
  @spec leaves([Screens.node_doc()]) :: [Screens.node_doc()]
  defp leaves(nodes) do
    Enum.flat_map(nodes, fn
      %{"elements" => inner} = node when is_list(inner) -> [node | leaves(inner)]
      node -> [node]
    end)
  end

  @spec unconditioned(Screens.node_doc()) :: Screens.node_doc()
  defp unconditioned(%{"elements" => inner} = node) when is_list(inner),
    do: node |> Map.delete("condition") |> Map.put("elements", Enum.map(inner, &unconditioned/1))

  defp unconditioned(node), do: Map.delete(node, "condition")

  @spec pair(Finding.t(), %{optional(String.t()) => String.t()}) :: finding()
  defp pair(%Finding{element_key: key, message: message} = finding, formats),
    do: {key, reader_message(finding, formats) || message}

  # This app's words for the two codes a shipped screen can raise, or nil
  # where it has none and riddler's are used.
  @spec reader_message(Finding.t(), %{optional(String.t()) => String.t()}) :: String.t() | nil
  defp reader_message(%Finding{code: "response.required"}, _formats), do: "is required"

  # A pattern question declaring no pattern is the author's defect, not the
  # reader's: riddler's own sentence says so and is kept.
  defp reader_message(%Finding{code: "response.format", field: "pattern"}, _formats), do: nil

  defp reader_message(%Finding{code: "response.format", element_key: key}, formats),
    do: Map.get(@format_messages, Map.get(formats, key))

  # A failing check is told in its author's words (the moduledoc's "A
  # question's own checks, against the host's context").
  defp reader_message(%Finding{field: "checks", author_message: message}, _formats)
       when is_binary(message),
       do: message

  defp reader_message(_finding, _formats), do: nil
end
