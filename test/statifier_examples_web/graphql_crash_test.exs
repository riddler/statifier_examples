defmodule StatifierExamplesWeb.GraphQLCrashTest.Raising do
  @moduledoc false
  # An Absinthe phase that raises a function-clause error on the request's
  # variables, the way a resolver or a host callback handed a submit's
  # arguments would if no clause took them. The test puts it in the
  # request's pipeline through Absinthe.Plug's per-request `:pipeline`
  # option, so the request goes through the real route, its plugs and
  # `StatifierExamplesWeb.GraphQLPlug` unchanged.
  use Absinthe.Phase

  @spec pipeline(map(), keyword()) :: Absinthe.Pipeline.t()
  def pipeline(config, options) do
    config
    |> Absinthe.Plug.default_pipeline(options)
    |> Absinthe.Pipeline.insert_before(
      Absinthe.Phase.Document.Execution.Resolution,
      {__MODULE__, variables: Keyword.get(options, :variables)}
    )
  end

  @impl Absinthe.Phase
  def run(blueprint, options) do
    :ok = only_without_responses(Keyword.fetch!(options, :variables))
    {:ok, blueprint}
  end

  defp only_without_responses(variables) when not is_map_key(variables, "responses"), do: :ok
end

defmodule StatifierExamplesWeb.GraphQLCrashTest do
  @moduledoc """
  A crash while `/api/graphql` serves a `submitJourney` is reported without
  the visitor's responses: the report the server logs for it, formatted as
  the HTTP server formats it, and every log line at debug.
  """

  use StatifierExamplesWeb.ConnCase, async: false

  import ExUnit.CaptureLog

  alias StatifierExamplesWeb.GraphQLCrashTest.Raising
  alias StatifierExamplesWeb.GraphQLPlug.Crash

  @secret "PIN-4417-SENTINEL"

  @submit """
  mutation Submit($journey: ID!, $responses: RiddlerJSON!) {
    submitJourney(journey: $journey, screen: "details", outcome: "details_submitted",
                  responses: $responses) { journey }
  }
  """

  # What the HTTP server logs for a request that raised: it unwraps a
  # Plug.Conn.WrapperError and logs Exception.format/3 of what it held.
  defp server_report(
         :error,
         %Plug.Conn.WrapperError{kind: kind, reason: reason, stack: stack},
         _
       ),
       do: Exception.format(kind, reason, stack)

  defp server_report(kind, reason, stacktrace), do: Exception.format(kind, reason, stacktrace)

  # Mutation: the router forwards /graphql to Absinthe.Plug rather than GraphQLPlug.
  test "the report of a crash in a submit carries no response" do
    conn =
      build_conn()
      |> init_test_session(visitor: "P-1001")
      |> put_private(:absinthe, %{pipeline: {Raising, :pipeline}})
      |> put_req_header("content-type", "application/json")

    body =
      Jason.encode!(%{
        query: @submit,
        variables: %{"journey" => "execution=e-1", "responses" => %{"library_pin" => @secret}}
      })

    log =
      capture_log([level: :debug], fn ->
        {kind, reason, stacktrace} =
          try do
            post(conn, "/api/graphql", body)
            flunk("the request did not raise")
          catch
            kind, reason -> {kind, reason, __STACKTRACE__}
          end

        send(self(), {:report, server_report(kind, reason, stacktrace), reason})
      end)

    assert_received {:report, report, reason}
    refute report =~ @secret
    refute log =~ @secret
    assert report =~ "FunctionClauseError raised serving a GraphQL request"
    assert %Crash{module: FunctionClauseError, plug_status: 500} = unwrapped(reason)
  end

  # Mutation: without_arguments/1 hands the stacktrace back unchanged.
  test "a frame's arguments are replaced by their count" do
    frames = [
      {Raising, :only_without_responses, [%{"responses" => @secret}], [line: 1]},
      {fn -> :ok end, [@secret], []},
      {Raising, :run, 2, []}
    ]

    stripped = StatifierExamplesWeb.GraphQLPlug.without_arguments(frames)

    assert [{Raising, :only_without_responses, 1, _}, {_fun, 1, []}, {Raising, :run, 2, []}] =
             stripped

    refute Exception.format_stacktrace(stripped) =~ @secret
  end

  # Mutation: Crash.of/2 records :error as the kind of a throw and an exit.
  test "a throw and an exit are named by their kind alone" do
    assert Exception.message(Crash.of(:throw, @secret)) =~ "a GraphQL request ended in throw"
    assert Exception.message(Crash.of(:exit, @secret)) =~ "a GraphQL request ended in exit"
    refute Exception.message(Crash.of(:exit, @secret)) =~ @secret
  end

  defp unwrapped(%Plug.Conn.WrapperError{reason: reason}), do: reason
  defp unwrapped(reason), do: reason
end
