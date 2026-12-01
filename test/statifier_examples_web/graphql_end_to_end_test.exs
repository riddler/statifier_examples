defmodule StatifierExamplesWeb.GraphQLEndToEndTest do
  @moduledoc """
  The GraphQL endpoint end to end, against this app's own Paths and its
  SQLite store: every step a test asserts is a request to `/api/graphql`,
  posted as `application/json` with the session a browser page would
  carry, so it goes through the route, its plugs, the schema, the
  unchanged host and access modules and the durable execution behind them.

  What is asserted here is what the transport adds over the pages and
  modules already under test: the branch onboarding walked and refused
  as `StatifierExamplesWeb.OnboardingJourneyLiveTest` walks and refuses it
  on its page, a waiting Journey read until it moves on, an authored
  check's finding and a secret answer, each answered over GraphQL.

  The one step not taken over the endpoint is the one nothing a client
  sends can take: the signup Path's business arm waits on an asynchronous
  call, and the call's job is run by draining its queue, as the signup
  tests do.

  Not async: durable executions step through the application's named
  execution lock, and the secret's test lowers the Logger level.
  """

  use StatifierExamplesWeb.ConnCase, async: false

  import ExUnit.CaptureLog

  alias StatifierExamples.Charts.AsyncCalls

  @riverside %{"kind" => "branch", "id" => "riverside"}
  @picked ["bdoc_catalogue_sync", "bdoc_card_reader_setup"]

  @secret "PIN-7731-SENTINEL"

  @answer """
  fragment Answer on JourneyAnswer {
    __typename
    ... on JourneyScreen { screen { key } moves { back } }
    ... on JourneyWaiting { reason retryAfterMs }
    ... on JourneyDone { result }
  }
  """

  @start """
  mutation Start($path: ID!, $kind: String!, $id: String!) {
    startJourney(path: $path, scope: {kind: $kind, id: $id}) {
      journey
      answer { ...Answer }
      findings { code }
    }
  }
  #{@answer}
  """

  @read """
  query Read($id: ID!) { journey(id: $id) { ...Answer } }
  #{@answer}
  """

  @draft """
  query Draft($id: ID!, $draft: RiddlerJSON) {
    journey(id: $id, draft: $draft) {
      __typename
      ... on JourneyScreen { screen { key } elements }
    }
  }
  """

  # The responses travel as a variable named `details`, which the filtered
  # parameters (`config :phoenix, :filter_parameters`) do not name, so a
  # log line of the request's parameters would not hide them.
  @submit """
  mutation Submit($journey: ID!, $screen: String!, $outcome: String!, $details: RiddlerJSON!) {
    submitJourney(journey: $journey, screen: $screen, outcome: $outcome, responses: $details) {
      journey
      answer { ...Answer }
      findings { code message elementKey authorMessage }
    }
  }
  #{@answer}
  """

  @back """
  mutation Back($journey: ID!, $screen: String!) {
    goBack(journey: $journey, screen: $screen) {
      journey
      answer { ...Answer }
      findings { code }
    }
  }
  #{@answer}
  """

  @together """
  query Together($id: ID!) {
    branches { id setups { key } }
    journey(id: $id) { ...Answer }
  }
  #{@answer}
  """

  defp librarian(branch, visitor),
    do: init_test_session(build_conn(), librarian_of: branch, visitor: visitor)

  defp patron(visitor), do: init_test_session(build_conn(), visitor: visitor)

  # The response body as sent, and decoded.
  defp post_graphql(conn, query, variables) do
    conn =
      conn
      |> put_req_header("content-type", "application/json")
      |> post("/api/graphql", Jason.encode!(%{query: query, variables: variables}))

    {conn.resp_body, json_response(conn, 200)}
  end

  defp graphql(conn, query, variables), do: conn |> post_graphql(query, variables) |> elem(1)

  defp start(conn, path, scope),
    do: graphql(conn, @start, %{"path" => path, "kind" => scope["kind"], "id" => scope["id"]})

  defp read(conn, journey), do: graphql(conn, @read, %{"id" => journey})

  defp submit(conn, journey, screen, outcome, responses) do
    graphql(conn, @submit, %{
      "journey" => journey,
      "screen" => screen,
      "outcome" => outcome,
      "details" => responses
    })
  end

  defp draft(conn, journey, responses),
    do: graphql(conn, @draft, %{"id" => journey, "draft" => responses})

  defp back(conn, journey, screen),
    do: graphql(conn, @back, %{"journey" => journey, "screen" => screen})

  # The key of the screen a payload's answer is on.
  defp on(%{"data" => %{"submitJourney" => %{"answer" => answer, "findings" => []}}}),
    do: screen_key(answer)

  defp on(%{"data" => %{"goBack" => %{"answer" => answer, "findings" => []}}}),
    do: screen_key(answer)

  defp on(%{"data" => %{"journey" => answer}}), do: screen_key(answer)
  defp on(payload), do: flunk("not a payload on a screen: #{inspect(payload)}")

  defp screen_key(%{"__typename" => "JourneyScreen", "screen" => %{"key" => key}}), do: key
  defp screen_key(answer), do: flunk("not on a screen: #{inspect(answer)}")

  # Reads the Journey until it no longer answers waiting, running the
  # asynchronous call's job between reads: the job is what releases the
  # wait, and nothing a client sends does. Each waiting answer carries its
  # retry hint, which is asserted and never slept on: the job has run
  # before the next read, so no read waits on a clock.
  defp polled(conn, journey, reads \\ 5)

  defp polled(_conn, _journey, 0), do: flunk("the Journey was still waiting after five reads")

  defp polled(conn, journey, reads) do
    case read(conn, journey) do
      %{"data" => %{"journey" => %{"__typename" => "JourneyWaiting"} = waiting}} ->
        assert %{"reason" => "company_details_pending", "retryAfterMs" => 5_000} = waiting
        Oban.drain_queue(queue: AsyncCalls.queue())
        polled(conn, journey, reads - 1)

      %{"data" => %{"journey" => answer}} ->
        answer
    end
  end

  setup do
    # The endpoint is served on the app's one store, SQLite.
    assert StatifierExamples.Repo.__adapter__() == Ecto.Adapters.SQLite3
    :ok
  end

  # Sabotage: made `JourneyHost.stepped/3` tell the press's own view for the
  # onboarding too, so the focus was not asked again after a press. The
  # pick answered the onboarding resting between screens rather than the
  # first setup's screen and this went red. Reverted from a copy.
  test "a librarian walks the branch onboarding and a waiting Journey to done" do
    conn = librarian("riverside", "V-1")

    assert %{
             "data" => %{
               "startJourney" => %{
                 "journey" => journey,
                 "answer" => %{
                   "screen" => %{"key" => "onboarding_branch"},
                   "moves" => %{"back" => false}
                 },
                 "findings" => []
               }
             }
           } = start(conn, "branch_onboarding", @riverside)

    assert on(read(conn, journey)) == "onboarding_branch"

    branch = %{"branch_name" => "Riverside branch"}

    assert %{"data" => %{"submitJourney" => %{"answer" => moved, "findings" => []}}} =
             submit(conn, journey, "onboarding_branch", "branch_named", branch)

    assert %{"screen" => %{"key" => "onboarding_integrations"}, "moves" => %{"back" => true}} =
             moved

    assert on(back(conn, journey, "onboarding_integrations")) == "onboarding_branch"

    assert on(submit(conn, journey, "onboarding_branch", "branch_named", branch)) ==
             "onboarding_integrations"

    picked = %{"integrations" => @picked}

    assert on(submit(conn, journey, "onboarding_integrations", "integrations_chosen", picked)) ==
             "catalogue_source"

    # The setup children, each answered through the onboarding's own id.
    for {screen, outcome, responses, next} <- [
          {"catalogue_source", "feed_chosen", %{"catalogue_feed" => "union_catalogue"},
           "catalogue_schedule"},
          {"catalogue_schedule", "schedule_chosen", %{"sync_schedule" => "nightly"},
           "catalogue_contact"},
          {"catalogue_contact", "sync_confirmed", %{"sync_contact_email" => "desk@example.com"},
           "reader_model"},
          {"reader_model", "model_chosen", %{"reader_kind" => "desk_reader"}, "reader_place"},
          {"reader_place", "location_given", %{"reader_location" => "Front desk"}, "reader_test"},
          {"reader_test", "test_reported", %{"reader_test_result" => "card_read"},
           "onboarding_finished"}
        ] do
      assert on(submit(conn, journey, screen, outcome, responses)) == next
    end

    assert %{"data" => %{"submitJourney" => %{"answer" => %{"__typename" => "JourneyDone"}}}} =
             submit(conn, journey, "onboarding_finished", "onboarding_confirmed", %{})

    assert %{"data" => %{"journey" => %{"__typename" => "JourneyDone"}}} = read(conn, journey)

    # The one Path of this app that waits: the signup Path's business arm,
    # on its asynchronous company-details call. The librarian holds the
    # open scope every visitor holds.
    assert %{"data" => %{"startJourney" => %{"journey" => signup}}} =
             start(conn, "signup_path", %{"kind" => "open", "id" => "signup"})

    account = %{"first_name" => "Ada", "email" => "ada@example.com"}
    assert on(submit(conn, signup, "account", "account_submitted", account)) == "plan"

    assert %{
             "data" => %{
               "submitJourney" => %{
                 "answer" => %{"__typename" => "JourneyWaiting", "retryAfterMs" => 5_000}
               }
             }
           } = submit(conn, signup, "plan", "business_chosen", %{"seats" => "5"})

    assert %{"screen" => %{"key" => "confirm"}} = polled(conn, signup)

    assert %{
             "data" => %{
               "submitJourney" => %{
                 "answer" => %{
                   "__typename" => "JourneyDone",
                   "result" => %{"created" => %{"email" => "ada@example.com"}}
                 }
               }
             }
           } = submit(conn, signup, "confirm", "signup_confirmed", %{"referral" => "A colleague"})

    assert %{"data" => %{"journey" => %{"__typename" => "JourneyDone"}}} = read(conn, signup)
  end

  # Sabotage: made `JourneyAccess.member?/2` answer `true` for every scope.
  # The outsiders were answered the onboarding's screen and this went red
  # on the refusal. Reverted from a copy.
  test "a person outside the branch's scope gets the one error a missing Journey gets" do
    owner = librarian("riverside", "V-1")

    assert %{"data" => %{"startJourney" => %{"journey" => journey}}} =
             start(owner, "branch_onboarding", @riverside)

    {:ok, path, _execution_id} = StatifierExamplesWeb.JourneyHost.parse(journey)
    missing = StatifierExamplesWeb.JourneyHost.journey(path, "no-such-execution")
    branch = %{"branch_name" => "Hillside branch"}

    requests = [
      {"journey", &read(&1, &2)},
      {"submitJourney", &submit(&1, &2, "onboarding_branch", "branch_named", branch)},
      {"goBack", &back(&1, &2, "onboarding_branch")}
    ]

    for outsider <- [patron("P-1001"), librarian("hillside", "V-2")],
        {field, request} <- requests do
      assert %{"data" => %{^field => nil}, "errors" => [error]} = request.(outsider, journey)

      assert %{"message" => "no such journey", "extensions" => %{"code" => "NO_SUCH_JOURNEY"}} =
               error

      assert %{"data" => %{^field => nil}, "errors" => [^error]} = request.(owner, missing)
    end

    # Nothing an outsider sent stepped the Journey.
    assert on(read(owner, journey)) == "onboarding_branch"
  end

  # Sabotage: set `config :absinthe, log: true` in `config/config.exs`.
  # Absinthe logged the document with its variables at debug, the secret
  # among them, and this went red on the log. Reverted from a copy.
  #
  # Sabotage: removed `log: false` from the router's `/api/graphql`
  # forward. The dispatch was logged at debug with the request's
  # parameters, the secret among them under a variable name the filtered
  # parameters do not name, and this went red on the log. Reverted from a
  # copy.
  test "a secret answer is in no response body and no log line" do
    previous = Logger.level()
    Logger.configure(level: :debug)
    on_exit(fn -> Logger.configure(level: previous) end)

    conn = patron("P-1001")
    patron_scope = %{"kind" => "patron", "id" => "P-1001"}

    details = %{
      "first_name" => "Rosa",
      "email" => "rosa@example.com",
      "age" => "34",
      "birth_date" => "1990-04-02",
      "library_pin" => @secret
    }

    log =
      capture_log([level: :debug], fn ->
        {started, %{"data" => %{"startJourney" => %{"journey" => journey}}}} =
          post_graphql(conn, @start, %{
            "path" => "patron_registration",
            "kind" => "patron",
            "id" => patron_scope["id"]
          })

        submit = fn responses ->
          post_graphql(conn, @submit, %{
            "journey" => journey,
            "screen" => "patron_details",
            "outcome" => "details_submitted",
            "details" => responses
          })
        end

        # A refused submit carrying the secret, then the one that is taken.
        {refused, %{"data" => %{"submitJourney" => %{"findings" => [_ | _]}}}} =
          submit.(Map.put(details, "birth_date", "2999-01-01"))

        {taken, taken_json} = submit.(details)
        assert on(taken_json) == "card_choice"

        {read, _json} = post_graphql(conn, @read, %{"id" => journey})

        for body <- [started, refused, taken, read], do: refute(body =~ @secret)
      end)

    assert log =~ "/api/graphql"
    refute log =~ @secret
  end

  # Sabotage: made `Signup.Journey`'s `checked/4` validate the shown nodes
  # without putting their checks back. The future date was taken and this
  # went red on the findings. Reverted from a copy.
  test "an authored check refuses a submit with its finding, and nothing steps" do
    conn = patron("P-1001")

    assert %{"data" => %{"startJourney" => %{"journey" => journey}}} =
             start(conn, "patron_registration", %{"kind" => "patron", "id" => "P-1001"})

    details = %{
      "first_name" => "Rosa",
      "email" => "rosa@example.com",
      "age" => "34",
      "birth_date" => "2999-01-01",
      "library_pin" => "1234"
    }

    assert %{
             "data" => %{
               "submitJourney" => %{
                 "journey" => ^journey,
                 "answer" => nil,
                 "findings" => [finding]
               }
             }
           } = submit(conn, journey, "patron_details", "details_submitted", details)

    assert %{
             "code" => "check.birth_date_in_future",
             "elementKey" => "birth_date",
             "authorMessage" => "A date of birth cannot be in the future.",
             "message" => ~s("Date of birth" fails the check "check.birth_date_in_future")
           } = finding

    assert on(read(conn, journey)) == "patron_details"
  end

  # The draft the `journey` query carries is the visitor's unsent responses,
  # laid over what the chart holds: the plan screen shows the personal plan's
  # button for one seat and the business plan's for more, a condition on the
  # same screen, so a draft of one seat answers the personal button alone.
  # Reading with a draft steps and stores nothing.
  #
  # Sabotage: made `JourneyHost.present_draft/2` answer the screen without
  # the draft. The personal button was not drawn and this went red on it.
  test "a draft answers the screen's same-screen condition over the endpoint, and steps nothing" do
    conn = patron("P-1001")

    assert %{"data" => %{"startJourney" => %{"journey" => journey}}} =
             start(conn, "signup_path", %{"kind" => "open", "id" => "signup"})

    account = %{"first_name" => "Ada", "email" => "ada@example.com"}
    assert on(submit(conn, journey, "account", "account_submitted", account)) == "plan"

    keys = fn payload ->
      assert %{"data" => %{"journey" => %{"__typename" => "JourneyScreen"} = answer}} = payload
      assert %{"screen" => %{"key" => "plan"}, "elements" => elements} = answer
      Enum.map(elements, & &1["key"])
    end

    assert keys.(draft(conn, journey, %{"seats" => "1"})) |> Enum.member?("plan_personal")
    refute keys.(draft(conn, journey, %{"seats" => "1"})) |> Enum.member?("plan_business")

    assert keys.(draft(conn, journey, %{"seats" => "5"})) |> Enum.member?("plan_business")
    refute keys.(draft(conn, journey, %{"seats" => "5"})) |> Enum.member?("plan_personal")

    assert on(read(conn, journey)) == "plan"
  end

  # Sabotage: made the schema's query stop importing `:journey_queries`.
  # The document no longer validated, the request answered errors and no
  # data, and this went red. Reverted from a copy.
  test "one request selects a library field and a Journey field together" do
    conn = librarian("riverside", "V-1")

    assert %{"data" => %{"startJourney" => %{"journey" => journey}}} =
             start(conn, "branch_onboarding", @riverside)

    assert %{
             "data" => %{
               "branches" => [%{"id" => "riverside", "setups" => [_ | _]}],
               "journey" => %{"screen" => %{"key" => "onboarding_branch"}}
             }
           } = graphql(conn, @together, %{"id" => journey})
  end
end
