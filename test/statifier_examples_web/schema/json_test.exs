defmodule StatifierExamplesWeb.Schema.JSONTest.Echo do
  @moduledoc false
  # A schema that only echoes a `JSON` argument back as a `JSON` field, so
  # a value can be sent through the scalar's `parse` and read back through
  # its `serialize`.
  use Absinthe.Schema

  import_types StatifierExamplesWeb.Schema.JSON

  query do
    field :echo, :json do
      arg :value, :json
      resolve fn _parent, args, _resolution -> {:ok, Map.get(args, :value)} end
    end
  end
end

defmodule StatifierExamplesWeb.Schema.JSONTest do
  @moduledoc """
  The app's own `JSON` scalar reads back what it writes: a value read from
  `/api/graphql` goes back in as a variable unchanged, and an object, a
  list inside it and each kind of leaf go in as literals.
  """

  use StatifierExamplesWeb.ConnCase, async: false

  alias StatifierExamplesWeb.Schema.JSONTest.Echo

  @echo "query Echo($value: JSON) { echo(value: $value) }"

  defp echo(variables), do: Absinthe.run(@echo, Echo, variables: variables)

  # Mutation: the scalar is declared without `open_ended: true`.
  test "a client sends back, as a variable, the screens document it read" do
    conn =
      build_conn()
      |> init_test_session(librarian_of: "riverside", visitor: "V-1")
      |> put_req_header("content-type", "application/json")
      |> post("/api/graphql", Jason.encode!(%{query: "{ branches { setups { screens } } }"}))

    assert %{"data" => %{"branches" => [%{"setups" => [%{"screens" => screens} | _]}]}} =
             json_response(conn, 200)

    assert is_map(screens) and map_size(screens) > 0
    assert {:ok, %{data: %{"echo" => ^screens}}} = echo(%{"value" => screens})
  end

  # Mutation: parse/1's leaf clause answers :error.
  test "each leaf, and null, goes in as a variable and comes back" do
    for value <- ["a string", 7, 2.5, true, nil] do
      assert {:ok, %{data: %{"echo" => ^value}}} = echo(%{"value" => value})
    end
  end

  # Mutation: json?/1 answers false for a list.
  test "an object literal with a list and every leaf in it comes back" do
    assert {:ok, %{data: %{"echo" => echoed}}} =
             Absinthe.run(~s|{ echo(value: {a: [1, "x", true, null], b: 2.5}) }|, Echo)

    assert echoed == %{"a" => [1, "x", true, nil], "b" => 2.5}
  end

  # Mutation: json?/1 answers true for anything.
  test "an enum literal inside an object is refused" do
    assert {:ok, %{errors: [%{message: message}]}} =
             Absinthe.run(~s|{ echo(value: {a: RED}) }|, Echo)

    assert message =~ "Argument \"value\" has invalid value"
  end
end
