defmodule StatifierExamplesWeb.JourneyHost do
  @moduledoc """
  The Journey page's host: the four callbacks of `Riddler.Journey.Host`,
  and the re-present function, that `RiddlerLiveView.Journey` drives
  `StatifierExamples.Signup.Journey` through.

  The component draws what riddler answers and hands back what the reader
  submits; every step is this module's, through `Signup.Journey`, which
  loads the execution from storage on every call. Nothing here keeps
  state.

  ## A Journey's name

  The component names a Journey by a string it never reads. Here the
  string is `journey/2`'s: the page's `?path=` key, when it names one, and
  the execution id from the URL, as a query string, so `parse/1` reads
  both back and a callback knows which Path and which options to run.
  For the branch onboarding the execution id is the onboarding's own, and
  each callback asks `StatifierExamples.Library.Onboarding.focus/1` again
  which execution to step, as the page did before the component.

  ## The answers

  `present/1`, `submit/2` and `back/2` answer riddler's answer itself, the
  one `Signup.Journey`'s view is drawn from (its `answer`). A submit the
  screen refuses answers its findings as `Riddler.Finding` structs, each
  carrying this app's words for it as its `author_message`
  (the refused view's `refusals`, `StatifierExamples.Signup.Validation.check/3`'s
  answer), which is what the
  component draws beside the question. An execution, a Path or a name
  this module does not have is `{:error, :no_such_journey}`.

  A refusal of any other kind - a press `Signup.Journey` refuses for a
  reason that is not a finding - answers `{:error, []}`, so nothing drawn
  changes, and the page says why (below).

  ## Telling the page

  The component runs in the page's process, and so does every callback
  here. After a submit or a back request, each callback sends that process
  `{StatifierExamplesWeb.JourneyHost, {:view, view}}` with the view it
  stepped to, or `{StatifierExamplesWeb.JourneyHost, {:error, reason}}`,
  so the page draws what it shows beside the component - the execution
  id, a discarded press, the waiting reason and the receipt - from the
  same view. A caller that is not a page has the message in its mailbox
  and may ignore it.

  ## The outcome check

  The draft a re-present draws is the browser's, so `submit/2` is what
  bounds the outcome a reader presses: `Signup.Journey.submit/4` finds the
  pressed button among the screen's elements resolved with the submitted
  responses laid over what the chart holds, so a button the draft revealed
  is accepted only where the submitted responses reveal it too.

  ## The scope

  A Journey starts under the scope the page that starts it gives,
  `start/2`'s, and the execution records it
  (`StatifierExamples.Charts.Durable.scope/1`). Which kind of scope a
  Path's Journeys take is `scope_kind/1`'s: a branch library's for the
  branch onboarding and the setups, a patron's for patron registration,
  and the open scope every visitor holds for the signup Path.
  `start/2` refuses a scope of another kind.

  `start/2` does not ask whether its caller holds the scope, and need
  not: `c:Riddler.Journey.Host.start/2` is handed a Path and a scope and
  no actor, so this module cannot read who is asking, and the behaviour
  puts that question on the caller, which asks
  `Riddler.Journey.Access.check/4` with `:present` and the scope before
  it calls `start/2` ("What a renderer asks, and when"). Both of this
  app's starts do: the Journey page and the settings page take the scope
  from `StatifierExamplesWeb.JourneyAccess.start_scope/2` for the
  session's actor and ask the access module with it first. A caller that
  skips that check starts a Journey under a scope it names, of the right
  kind; the check of the kind here is what this module can answer for
  itself.

  `present/1` answers the scope the presented execution records, so the
  component checks it with `StatifierExamplesWeb.JourneyAccess`, the
  access module for all of them. A setup the branch onboarding runs is a
  durable subchart child, and it records the onboarding's branch scope
  because the driver copies it into the child when it creates it: the
  check on a press inside a setup is asked against that copy. An
  execution of a library Path that records no scope - one started by code
  rather than by a page - is a Journey this module does not have. A
  signup Path execution that records none is answered under the open
  scope, and one that records another scope is refused, so an execution
  of a library Path named without its page key is not opened as the
  signup Path's.

  ## The sets of element types

  A client names the sets of element types it draws, and riddler fits what
  it is handed to them. This module exports the optional `present/2` of
  `Riddler.Journey.Host`, so each transport hands it the names its client
  sent - `%{"supports" => names}`, or `%{}` for a client that named none -
  and it presents with them, passing them on to
  `StatifierExamples.Signup.Journey` as `supports:`. A client that names
  none is handed what a caller naming no set is: a `group` and a `row`
  flattened, a titled group's title first as a `heading`. The Journey
  page's `re_present/2` hands the names its renderer sent in the draft on
  the same way.

  The library names one set of its own, `library.kinds/1`
  (`StatifierExamples.Library.Kinds`, `sets/0`), holding the branch
  picker. The Path whose screens carry it, the patron home branch
  (`StatifierExamples.Library.HomeBranch`), is run with it under `sets:`
  (`path_options/1`), so its screens document is admitted with it and
  riddler is handed it under `"sets"`. A client that does not name
  `library.kinds/1` is handed the branch picker's screen as riddler's
  `unsupported_elements` waiting answer, which this module routes on as it
  is.

  `present/1`, `start/2`, `submit/2` and `back/2` name no set: what they
  answer is what a caller naming none gets, and each transport fits it or
  asks `present/2` again. The view a press tells the page is the one
  exception: on a Path run with the library's sets it is read with the
  names the page draws (`page_opts/1`), since the page draws it beside the
  component.
  """

  @behaviour Riddler.Journey.Host

  alias Riddler.Journey.{Access, Scope}
  alias StatifierBlocks.Decode
  alias StatifierExamples.Charts.Durable
  alias StatifierExamples.Library.{HomeBranch, Kinds, Onboarding, RegistrationSteps, Setups}
  alias StatifierExamples.ScreenEditor.Try
  alias StatifierExamples.Signup.Journey
  alias StatifierExamplesWeb.JourneyAccess

  # The signup Path, named for a start: on the page it is the Path no
  # `?path=` names.
  @signup "signup_path"

  # Patron registration as the screen editor's document authored it, run
  # on the Path the editor's Try derives for it.
  @registration "patron_registration"
  @registration_file "patron_registration_screens.json"

  # The library's own type sets, the ones a Path carrying a kind of the
  # library's is admitted and presented with (the moduledoc's "The sets of
  # element types").
  @sets [Kinds]

  # The sets of element types riddler ships, which the Journey page's
  # renderer draws.
  @core_sets ["riddler.screens/1", "riddler.screens/2"]

  @doc """
  The scope a Journey of the signup Path runs under: the open scope every
  visitor holds (`StatifierExamplesWeb.JourneyAccess.open_scope/0`).
  """
  @spec scope() :: Scope.t()
  def scope, do: JourneyAccess.open_scope()

  @doc """
  The kind of scope a Journey of the Path the page key `path` names runs
  under (the moduledoc's "The scope"), `:error` for a key no list holds.

      iex> StatifierExamplesWeb.JourneyHost.scope_kind("catalogue_sync")
      {:ok, "branch"}
      iex> StatifierExamplesWeb.JourneyHost.scope_kind("patron_registration_steps")
      {:ok, "patron"}
      iex> StatifierExamplesWeb.JourneyHost.scope_kind(nil)
      {:ok, "open"}
  """
  @spec scope_kind(String.t() | nil) :: {:ok, String.t()} | :error
  def scope_kind(nil), do: {:ok, "open"}

  def scope_kind(key) when is_binary(key) do
    cond do
      key in [RegistrationSteps.key(), HomeBranch.key(), @registration] -> {:ok, "patron"}
      key == Onboarding.key() or key in Setups.keys() -> {:ok, "branch"}
      true -> :error
    end
  end

  @doc """
  The library's own type sets: the `sets` the Journey page hands
  `RiddlerLiveView.Journey` beside its component map, and the ones every
  call over a Path carrying a kind of the library's is admitted and
  presented with.
  """
  @spec sets() :: [module()]
  def sets, do: @sets

  @doc """
  The names of the sets of element types the Journey page draws: riddler's
  own two, then each of `sets/0`'s. They are what its renderer names to
  `present/2`, and what the page presents its own reading with.
  """
  @spec page_supports() :: [String.t()]
  def page_supports, do: @core_sets ++ Enum.map(@sets, & &1.name())

  @doc """
  The options the Journey page reads its own view of a Path with, for the
  Path whose call options are `opts`: `opts` with the names the page draws
  (`page_supports/0`) where `opts` carries the library's sets, and `opts`
  itself for every other Path. The page draws the execution id, a waiting
  reason and a finished result from that view beside the component, so on
  a screen showing a kind of the library's it reads the screen the
  component draws rather than riddler's refusal to a caller naming no set
  (the moduledoc's "The sets of element types").
  """
  @spec page_opts(keyword()) :: keyword()
  def page_opts(opts) when is_list(opts) do
    if Keyword.has_key?(opts, :sets),
      do: opts ++ [supports: page_supports()],
      else: opts
  end

  @doc """
  The name `start/2` takes for the Path the page key `path` names:
  `"signup_path"` for the signup Path (`nil`), the key otherwise.
  """
  @spec path_name(String.t() | nil) :: String.t()
  def path_name(nil), do: @signup
  def path_name(key) when is_binary(key), do: key

  @doc """
  The scope of the Journey named `journey`: the one the execution a call
  steps records (the moduledoc's "The scope"), or
  `{:error, :no_such_journey}` for a Journey this module does not have.
  """
  @spec scope_of(String.t()) :: {:ok, Scope.t()} | {:error, :no_such_journey}
  def scope_of(journey) do
    with {:ok, path, _execution_id, {target, _opts}} <- target(journey),
         {:ok, kind} <- scope_kind(path),
         {:ok, scope} <- recorded_scope(path, target),
         :ok <- Access.check_kind(scope, kind) do
      {:ok, scope}
    else
      _refused -> {:error, :no_such_journey}
    end
  end

  @doc """
  The name of the Journey of the execution `execution_id` on the Path the
  page key `path` names, `nil` for the signup Path.

      iex> StatifierExamplesWeb.JourneyHost.journey(nil, "e-1")
      "execution=e-1"
      iex> StatifierExamplesWeb.JourneyHost.journey("patron_registration_steps", "e-1")
      "path=patron_registration_steps&execution=e-1"
  """
  @spec journey(String.t() | nil, String.t()) :: String.t()
  def journey(nil, execution_id) when is_binary(execution_id),
    do: URI.encode_query([{"execution", execution_id}])

  def journey(path, execution_id) when is_binary(path) and is_binary(execution_id),
    do: URI.encode_query([{"path", path}, {"execution", execution_id}])

  @doc """
  The page key and the execution id `journey/2` put in `journey`, or
  `:error` for a name it did not make.
  """
  @spec parse(String.t()) :: {:ok, String.t() | nil, String.t()} | :error
  def parse(journey) when is_binary(journey) do
    case URI.decode_query(journey) do
      %{"execution" => id} = query when id != "" -> {:ok, Map.get(query, "path"), id}
      _other -> :error
    end
  end

  def parse(_journey), do: :error

  @doc """
  The options every `StatifierExamples.Signup.Journey` call takes for the
  Path the page key `path` names: none for the signup Path (`nil`), the
  listed Path's otherwise, and `:error` for a key no list holds.
  """
  @spec path_options(String.t() | nil) :: {:ok, keyword()} | :error
  def path_options(nil), do: {:ok, []}

  def path_options(key) when is_binary(key) do
    cond do
      key == RegistrationSteps.key() -> {:ok, RegistrationSteps.options()}
      key == HomeBranch.key() -> {:ok, HomeBranch.options() ++ [sets: @sets]}
      key == Onboarding.key() -> {:ok, Onboarding.options()}
      key == @registration -> registration_options()
      true -> Setups.options(key)
    end
  end

  @doc """
  Which execution a call steps for the Journey of `execution_id` on the
  page key `path`, and the options it takes: the onboarding's focus, asked
  now, for the branch onboarding, and `execution_id` with `opts` for every
  other Path.
  """
  @spec focus(String.t() | nil, String.t(), keyword()) ::
          {:ok, {String.t(), keyword()}} | {:error, term()}
  def focus(path, execution_id, opts) do
    if path == Onboarding.key(),
      do: Onboarding.focus(execution_id),
      else: {:ok, {execution_id, opts}}
  end

  @doc """
  Starts a Journey of the Path named `path` - a page key, or
  `"signup_path"` for the signup Path - under `scope`, which has to be of
  the kind `scope_kind/1` names for it. The execution records `scope`.
  Whether the caller may start a Journey under `scope` is the caller's
  check, asked before this (the moduledoc's "The scope").
  """
  @impl Riddler.Journey.Host
  @spec start(String.t(), Scope.t()) ::
          {:ok, String.t(), Riddler.Journey.answer()} | {:error, :no_such_journey}
  def start(path, %Scope{} = scope) when is_binary(path) do
    key = if path == @signup, do: nil, else: path

    with {:ok, kind} <- scope_kind(key),
         :ok <- Access.check_kind(scope, kind),
         {:ok, opts} <- path_options(key),
         {:ok, execution_id} <-
           Journey.start(Durable.new_execution_id(), opts ++ [scope: scope]),
         {:ok, answer} <- answer(key, execution_id, opts) do
      {:ok, journey(key, execution_id), answer}
    else
      _refused -> {:error, :no_such_journey}
    end
  end

  @doc """
  Where the Journey named `journey` is, beside the scope it runs under
  (`scope_of/1`).
  """
  @impl Riddler.Journey.Host
  @spec present(String.t()) ::
          {:ok, Scope.t(), Riddler.Journey.answer()} | {:error, :no_such_journey}
  def present(journey) do
    with {:ok, path, execution_id} <- parse(journey),
         {:ok, opts} <- path_options(path),
         {:ok, scope} <- scope_of(journey),
         {:ok, answer} <- answer(path, execution_id, opts) do
      {:ok, scope, answer}
    else
      _refused -> {:error, :no_such_journey}
    end
  end

  @doc """
  Where the Journey named `journey` is, as `present/1` answers it, with the
  answer fitted to the sets of element types the client names under
  `"supports"` in `opts` (the moduledoc's "The sets of element types").

  `opts` is the map a transport hands on: `%{"supports" => names}`, or `%{}`
  where the client named none, and then the answer is `present/1`'s.
  """
  @impl Riddler.Journey.Host
  @spec present(String.t(), map()) ::
          {:ok, Scope.t(), Riddler.Journey.answer()} | {:error, :no_such_journey}
  def present(journey, opts) when is_map(opts) do
    with {:ok, path, execution_id} <- parse(journey),
         {:ok, path_opts} <- path_options(path),
         {:ok, scope} <- scope_of(journey),
         {:ok, answer} <- answer(path, execution_id, path_opts ++ supports(opts)) do
      {:ok, scope, answer}
    else
      _refused -> {:error, :no_such_journey}
    end
  end

  @doc """
  Presses the submit's outcome with its responses (the moduledoc's "The
  outcome check").
  """
  @impl Riddler.Journey.Host
  @spec submit(String.t(), Riddler.Journey.submit()) ::
          {:ok, Riddler.Journey.answer()}
          | {:error, [Riddler.Finding.t()]}
          | {:error, :no_such_journey}
  def submit(journey, %{"outcome" => outcome, "responses" => responses}) do
    with {:ok, path, execution_id, {target, opts}} <- target(journey) do
      case Journey.submit(target, outcome, responses, opts) do
        {:ok, view} -> stepped(path, execution_id, view)
        {:invalid, view} -> refused(view, view.refusals)
        {:error, reason} -> failed(reason)
      end
    end
  end

  @doc "Takes the Journey back from the screen the back request names."
  @impl Riddler.Journey.Host
  @spec back(String.t(), Riddler.Journey.back_request()) ::
          {:ok, Riddler.Journey.answer()}
          | {:error, [Riddler.Finding.t()]}
          | {:error, :no_such_journey}
  def back(journey, request) do
    with {:ok, path, execution_id, {target, opts}} <- target(journey) do
      case Journey.back(target, request, opts) do
        {:ok, view} -> stepped(path, execution_id, view)
        {:error, reason} -> failed(reason)
      end
    end
  end

  @doc """
  The screen the Journey named `journey` is on, presented again with the
  draft's responses laid over what the chart holds
  (`StatifierExamples.Signup.Journey.present_draft/3`). Nothing is sent and
  nothing is written.
  """
  @spec re_present(String.t(), %{required(String.t()) => term()}) ::
          {:ok, Riddler.Journey.answer()} | {:error, term()}
  def re_present(journey, %{"responses" => draft} = request) when is_map(draft),
    do: present_draft(journey, draft, supports(request))

  @doc """
  The screen the Journey named `journey` is on, presented again with the
  bare `draft` (the responses object alone) laid over what the chart
  holds: the function `riddler_graphql` calls for a `journey` query's
  `draft` argument (`config/config.exs` names it). It is `re_present/2`'s
  answer for a draft that is not wrapped under a `"responses"` key, and
  like it sends nothing and writes nothing.

  It names no set of element types: `riddler_graphql` calls it with the
  Journey and the draft alone, so what it answers is what a client naming
  no set is handed, a `group` and a `row` flattened and a screen showing
  the branch picker refused, whatever the request named in `supports`.

  A Journey this module does not have is `{:error, :no_such_journey}`.
  """
  @spec present_draft(String.t(), %{required(String.t()) => term()}) ::
          {:ok, Riddler.Journey.answer()} | {:error, term()}
  def present_draft(journey, draft) when is_map(draft), do: present_draft(journey, draft, [])

  @spec present_draft(String.t(), map(), keyword()) ::
          {:ok, Riddler.Journey.answer()} | {:error, term()}
  defp present_draft(journey, draft, supports) do
    with {:ok, _path, _execution_id, {target, opts}} <- target(journey) do
      case Journey.present_draft(target, draft, opts ++ supports) do
        {:ok, answer} -> {:ok, answer}
        {:error, :execution_not_found} -> {:error, :no_such_journey}
        {:error, _reason} = error -> error
      end
    end
  end

  # The names a transport hands on under `"supports"`, as the option
  # `StatifierExamples.Signup.Journey` presents with; none where the client
  # named none, so the answer is the one a caller naming no set gets.
  @spec supports(map()) :: keyword()
  defp supports(%{"supports" => names}) when is_list(names), do: [supports: names]
  defp supports(_none), do: []

  # The execution a submit, a back request or a re-present steps, asked
  # at the moment of the call.
  @spec target(String.t()) ::
          {:ok, String.t() | nil, String.t(), {String.t(), keyword()}}
          | {:error, :no_such_journey}
  defp target(journey) do
    with {:ok, path, execution_id} <- parse(journey),
         {:ok, opts} <- path_options(path),
         {:ok, focus} <- focus(path, execution_id, opts) do
      {:ok, path, execution_id, focus}
    else
      _refused -> {:error, :no_such_journey}
    end
  end

  # The scope the execution `target` records, read back from its data
  # form. A signup Path execution that records none is under the open
  # scope; an execution that records another scope is never read as one of
  # the signup Path's, so a page key left off the URL opens nothing.
  @spec recorded_scope(String.t() | nil, String.t()) :: {:ok, Scope.t()} | :error
  defp recorded_scope(path, target) do
    case Durable.scope(target) do
      {:ok, data} when is_map(data) -> Scope.from_data(data)
      {:ok, nil} when is_nil(path) -> {:ok, scope()}
      _none -> :error
    end
  end

  # Riddler's answer for where the Journey is now.
  @spec answer(String.t() | nil, String.t(), keyword()) ::
          {:ok, Riddler.Journey.answer()} | {:error, term()}
  defp answer(path, execution_id, opts) do
    with {:ok, view} <- current(path, execution_id, opts), do: {:ok, view.answer}
  end

  @spec current(String.t() | nil, String.t(), keyword()) ::
          {:ok, Journey.view()} | {:error, term()}
  defp current(path, execution_id, opts) do
    with {:ok, {presented, presented_opts}} <- focus(path, execution_id, opts),
         do: Journey.current(presented, presented_opts)
  end

  # After a press or a back request: the view it stepped to, or, for the
  # branch onboarding, the view of whatever the focus now is, since the
  # press that finishes a setup moves the onboarding on. A press the chart
  # refused moved nothing, so its view, which says so, is the one told.
  @spec stepped(String.t() | nil, String.t(), Journey.view()) ::
          {:ok, Riddler.Journey.answer()} | {:error, :no_such_journey}
  defp stepped(path, execution_id, view) do
    {:ok, opts} = path_options(path)

    cond do
      Map.has_key?(view, :discarded) ->
        told(view)

      path == Onboarding.key() ->
        case current(path, execution_id, opts) do
          {:ok, refocused} -> told(refocused)
          {:error, reason} -> failed(reason)
        end

      Keyword.has_key?(opts, :sets) ->
        case current(path, execution_id, page_opts(opts)) do
          {:ok, page_view} -> told(page_view, view.answer)
          {:error, reason} -> failed(reason)
        end

      true ->
        told(view)
    end
  end

  defp told(view), do: told(view, view.answer)

  # The page is told the view it draws beside the component, and the
  # caller is answered `answer`.
  defp told(view, answer) do
    tell({:view, view})
    {:ok, answer}
  end

  defp refused(view, findings) do
    tell({:view, view})
    {:error, findings}
  end

  defp failed(:execution_not_found) do
    tell({:error, :execution_not_found})
    {:error, :no_such_journey}
  end

  defp failed(reason) do
    tell({:error, reason})
    {:error, []}
  end

  # The moduledoc's "Telling the page".
  defp tell(message), do: send(self(), {__MODULE__, message})

  @spec registration_options() :: {:ok, keyword()} | :error
  defp registration_options do
    path =
      Path.join([
        Application.app_dir(:statifier_examples),
        "priv",
        "fixtures",
        @registration_file
      ])

    with {:ok, document} <- path |> File.read!() |> Decode.decode(),
         {:ok, opts} <- Try.options(document) do
      {:ok, opts}
    else
      _refused -> :error
    end
  end
end
