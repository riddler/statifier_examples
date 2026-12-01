defmodule StatifierExamplesWeb.GraphQLTest do
  @moduledoc """
  The GraphQL endpoint, through `/api/graphql`: the app's own query, the
  Journey fields riddler_graphql imports into the same schema, who the
  Absinthe context names, and the guard against a cross-site post.
  """

  use StatifierExamplesWeb.ConnCase, async: false

  alias StatifierExamples.Library.Setups

  @branches "{ branches { id setups { key description screens } } }"

  @start """
  mutation Start($path: ID!, $kind: String!, $id: String!) {
    startJourney(path: $path, scope: {kind: $kind, id: $id}) {
      journey
      answer { ... on JourneyScreen { screen { key } } }
      findings { code }
    }
  }
  """

  @read """
  query Read($id: ID!, $draft: RiddlerJSON) {
    journey(id: $id, draft: $draft) { ... on JourneyScreen { screen { key } } }
  }
  """

  @scalars """
  { json: __type(name: "JSON") { kind name }
    riddler: __type(name: "RiddlerJSON") { kind name } }
  """

  defp librarian(branch, visitor),
    do: init_test_session(build_conn(), librarian_of: branch, visitor: visitor)

  defp patron(visitor), do: init_test_session(build_conn(), visitor: visitor)

  defp graphql(conn, query, variables \\ %{}) do
    conn
    |> put_req_header("content-type", "application/json")
    |> post("/api/graphql", Jason.encode!(%{query: query, variables: variables}))
    |> json_response(200)
  end

  defp start(conn, path, kind, id),
    do: graphql(conn, @start, %{"path" => path, "kind" => kind, "id" => id})

  describe "the app's own query" do
    # Mutation: GraphQLContext.put_context/1 puts an empty context, with no actor.
    test "answers the branches a librarian's session names, with their setups" do
      assert %{"data" => %{"branches" => [%{"id" => "riverside", "setups" => setups}]}} =
               graphql(librarian("riverside", "V-1"), @branches)

      assert Enum.map(setups, & &1["key"]) == Setups.keys()
      assert {:ok, screens} = Setups.screens("catalogue_sync")
      assert %{"key" => "catalogue_sync", "screens" => ^screens} = hd(setups)
    end

    # Mutation: Branches.list/3 keeps every scope the actor holds, not only branch scopes.
    test "answers no branch for a visitor who is no librarian" do
      assert %{"data" => %{"branches" => []}} = graphql(patron("P-1001"), @branches)
    end
  end

  describe "the Journey fields, through the unchanged host and access modules" do
    # Mutation: the schema's query does not import_fields :journey_queries.
    test "a visitor starts the signup Path under the open scope and reads it back" do
      conn = patron("P-1001")

      assert %{
               "data" => %{
                 "startJourney" => %{
                   "journey" => journey,
                   "answer" => %{"screen" => %{"key" => key}},
                   "findings" => []
                 }
               }
             } = start(conn, "signup_path", "open", "signup")

      assert %{"data" => %{"journey" => %{"screen" => %{"key" => ^key}}}} =
               graphql(conn, @read, %{"id" => journey})
    end

    # Mutation: GraphQLContext.put_context/1 builds the actor from an empty session.
    test "a visitor starts its own patron registration, and no other visitor's" do
      assert %{"data" => %{"startJourney" => %{"answer" => %{"screen" => %{"key" => _}}}}} =
               start(patron("P-1001"), "patron_registration_steps", "patron", "P-1001")

      assert %{"data" => %{"startJourney" => nil}, "errors" => [error]} =
               start(patron("P-1001"), "patron_registration_steps", "patron", "P-2002")

      assert %{"message" => "no such journey", "extensions" => %{"code" => "NO_SUCH_JOURNEY"}} =
               error
    end

    # Mutation: GraphQLContext.put_context/1 puts the actor under another key than riddler_graphql's.
    test "a librarian starts a setup under its branch, a plain visitor is refused it" do
      assert %{"data" => %{"startJourney" => %{"answer" => %{"screen" => %{"key" => _}}}}} =
               start(librarian("riverside", "V-1"), "catalogue_sync", "branch", "riverside")

      assert %{"errors" => [%{"extensions" => %{"code" => "NO_SUCH_JOURNEY"}}]} =
               start(patron("P-1001"), "catalogue_sync", "branch", "riverside")
    end

    # Mutation: the schema's query does not import_fields :journey_queries.
    test "a draft is answered by the host's draft function, so it is not an unsupported draft" do
      conn = patron("P-1001")

      %{"data" => %{"startJourney" => %{"journey" => journey}}} =
        start(conn, "signup_path", "open", "signup")

      assert %{"data" => %{"journey" => %{"screen" => %{"key" => "account"}}}} =
               graphql(conn, @read, %{"id" => journey, "draft" => %{}})
    end
  end

  describe "the guard against a cross-site post" do
    # Mutation: GraphQLContext.call/2's POST clause puts the context whatever the content type.
    test "refuses a form-encoded POST of a mutation" do
      conn =
        patron("P-1001")
        |> put_req_header("content-type", "application/x-www-form-urlencoded")
        |> post(
          "/api/graphql",
          URI.encode_query(%{
            "query" =>
              ~s|mutation { startJourney(path: "signup_path", scope: {kind: "open", id: "signup"}) { journey } }|
          })
        )

      assert conn.status == 415

      assert %{"errors" => [%{"message" => "a POST takes application/json"}]} =
               json_response(conn, 415)
    end

    # Mutation: GraphQLContext.call/2's GET clause puts the context without allow_get.
    test "refuses a GET" do
      conn = get(patron("P-1001"), "/api/graphql", %{"query" => "{ branches { id } }"})

      assert conn.status == 405
      assert %{"errors" => [%{"message" => "only POST is served"}]} = json_response(conn, 405)
    end
  end

  # Mutation: the router's GraphiQL scope is routed whatever :dev_routes says.
  test "GraphiQL is not routed outside dev" do
    assert :error ==
             Phoenix.Router.route_info(StatifierExamplesWeb.Router, "GET", "/api/graphiql", "")
  end

  # Mutation: the schema's own scalar is named "Json" rather than "JSON".
  test "the schema carries its own JSON scalar beside the package's RiddlerJSON" do
    assert %{
             "data" => %{
               "json" => %{"kind" => "SCALAR", "name" => "JSON"},
               "riddler" => %{"kind" => "SCALAR", "name" => "RiddlerJSON"}
             }
           } = graphql(patron("P-1001"), @scalars)
  end
end
