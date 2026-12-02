defmodule StatifierExamplesWeb.GraphQLSetsTest do
  @moduledoc """
  The sets of element types over the GraphQL endpoint, against the patron
  home branch Path (`StatifierExamples.Library.HomeBranch`): every step is
  a request to `/api/graphql` with a patron's session, through the route,
  the schema, `StatifierExamplesWeb.JourneyHost.present/2` and the durable
  execution behind it.

  The name screen sets its two questions out in a `group` holding a `row`;
  the branch screen shows the library's own kind, the branch picker. What
  is asserted is what a client is handed for the sets it names in
  `supports`: no set, `riddler.screens/2`, and `library.kinds/1`.

  Not async: durable executions step through the application's named
  execution lock.
  """

  use StatifierExamplesWeb.ConnCase, async: false

  @visitor "P-2001"
  @flattened ["heading", "text_question", "text_question", "button"]

  @answer """
  fragment Answer on JourneyAnswer {
    __typename
    ... on JourneyScreen { screen { key } elements hash }
    ... on JourneyWaiting { reason retryAfterMs }
    ... on JourneyDone { result }
  }
  """

  @start """
  mutation Start($path: ID!, $kind: String!, $id: String!, $supports: [String!]) {
    startJourney(path: $path, scope: {kind: $kind, id: $id}, supports: $supports) {
      journey
      answer { ...Answer }
    }
  }
  #{@answer}
  """

  @read """
  query Read($id: ID!, $supports: [String!]) {
    journey(id: $id, supports: $supports) { ...Answer }
  }
  #{@answer}
  """

  @submit """
  mutation Submit($journey: ID!, $screen: String!, $outcome: String!, $details: RiddlerJSON!, $supports: [String!]) {
    submitJourney(journey: $journey, screen: $screen, outcome: $outcome, responses: $details, supports: $supports) {
      journey
      answer { ...Answer }
      findings { code elementKey }
    }
  }
  #{@answer}
  """

  defp patron, do: init_test_session(build_conn(), visitor: @visitor)

  defp graphql(query, variables) do
    patron()
    |> put_req_header("content-type", "application/json")
    |> post("/api/graphql", Jason.encode!(%{query: query, variables: variables}))
    |> json_response(200)
  end

  defp start(supports) do
    variables = %{"path" => "patron_home_branch", "kind" => "patron", "id" => @visitor}

    assert %{"data" => %{"startJourney" => %{"journey" => journey, "answer" => answer}}} =
             graphql(@start, Map.put(variables, "supports", supports))

    {journey, answer}
  end

  defp read(journey, supports) do
    assert %{"data" => %{"journey" => answer}} =
             graphql(@read, %{"id" => journey, "supports" => supports})

    answer
  end

  defp submit(journey, screen, outcome, responses, supports) do
    assert %{"data" => %{"submitJourney" => payload}} =
             graphql(@submit, %{
               "journey" => journey,
               "screen" => screen,
               "outcome" => outcome,
               "details" => responses,
               "supports" => supports
             })

    payload
  end

  # A Journey walked past the name screen, onto the branch picker's.
  defp on_branch_screen do
    {journey, _answer} = start(nil)

    assert %{"findings" => [], "answer" => %{"__typename" => "JourneyWaiting"}} =
             submit(
               journey,
               "home_branch_patron",
               "patron_given",
               %{"first_name" => "Rosa", "family_name" => "Okafor"},
               nil
             )

    journey
  end

  # Sabotage (run): made `JourneyHost.present/2` name every set this app draws
  # when the client named none; the start went red handed the tree and a
  # hash. Restored from a copy.
  test "a request naming no set is handed the name screen flattened" do
    {_journey, answer} = start(nil)

    assert %{
             "__typename" => "JourneyScreen",
             "screen" => %{"key" => "home_branch_patron"},
             "hash" => nil,
             "elements" => elements
           } = answer

    assert Enum.map(elements, & &1["type"]) == @flattened

    assert %{"type" => "heading", "key" => "patron_name_group", "text" => "Your name"} =
             hd(elements)

    assert Enum.map(elements, & &1["key"]) ==
             ["patron_name_group", "first_name", "family_name", "patron_continue"]
  end

  # Sabotage (run): made the start's step check stop counting a kind of the
  # host's sets as an answer; the Path's branch step disagreed with its
  # screen, the start was refused and this went red. Restored from a copy.
  test "a request naming the layout set is handed the group and its row" do
    {journey, _answer} = start(nil)

    assert %{
             "__typename" => "JourneyScreen",
             "screen" => %{"key" => "home_branch_patron"},
             "hash" => hash,
             "elements" => [group, button]
           } = read(journey, ["riddler.screens/2"])

    assert hash =~ ~r/\A[0-9a-f]{64}\z/
    assert %{"type" => "group", "key" => "patron_name_group", "title" => "Your name"} = group

    assert [%{"type" => "row", "key" => "patron_name_row", "elements" => questions}] =
             group["elements"]

    assert Enum.map(questions, & &1["key"]) == ["first_name", "family_name"]
    assert %{"type" => "button", "key" => "patron_continue"} = button
  end

  # Sabotage (run): made `JourneyHost.present/2` add `library.kinds/1` to
  # the names a client sent; the request naming only riddler's sets went
  # red handed the branch picker. Restored from a copy.
  test "a request not naming the library's set is refused the branch picker's screen" do
    journey = on_branch_screen()

    refused = %{
      "__typename" => "JourneyWaiting",
      "reason" => "unsupported_elements",
      "retryAfterMs" => nil
    }

    assert read(journey, nil) == refused
    assert read(journey, ["riddler.screens/2"]) == refused
    assert read(journey, ["riddler.screens/1", "riddler.screens/2"]) == refused
  end

  # Sabotage (run): made `StatifierExamples.Signup.Journey` leave the host's
  # sets out of what it hands riddler under `"sets"`; this went red handed
  # the `unsupported_elements` refusal. Restored from a copy.
  test "a request naming the library's set is handed the branch picker" do
    journey = on_branch_screen()

    assert %{
             "__typename" => "JourneyScreen",
             "screen" => %{"key" => "home_branch_pick"},
             "elements" => [intro, picker, register]
           } = read(journey, ["riddler.screens/2", "library.kinds/1"])

    assert %{"type" => "text", "text" => "A hold you place waits a week" <> _rest} = intro

    assert %{
             "type" => "branch_picker",
             "key" => "home_branch",
             "label" => "Which branch will you collect holds from?",
             "branches" => [%{"value" => "central"}, %{"value" => "eastside"}]
           } = picker

    assert %{"type" => "button", "key" => "home_branch_register"} = register
  end

  test "a submit naming the library's set picks a branch and the Journey finishes" do
    journey = on_branch_screen()
    supports = ["riddler.screens/2", "library.kinds/1"]

    assert %{"findings" => [], "answer" => %{"__typename" => "JourneyDone"}} =
             submit(
               journey,
               "home_branch_pick",
               "branch_picked",
               %{"home_branch" => "eastside"},
               supports
             )
  end
end
