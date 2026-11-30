defmodule StatifierExamplesWeb.GraphQLPlug do
  @moduledoc """
  What `/api/graphql` forwards to: `Absinthe.Plug`, with a crash's
  arguments kept out of the report the server logs.

  A request that raises is logged by the HTTP server with the exception and
  its stacktrace, formatted. A function-clause error's top frame carries the
  call's arguments, and other exceptions carry the value they choked on in
  their message (a match error's term, a key error's map), so a crash while
  a `submitJourney` was served could print the visitor's responses, a
  secret answer among them. `StatifierExamplesWeb.CrashReportFilter` does
  not reach this: it rewrites the reports OTP logs for a crashed process,
  and the server logs a formatted string.

  So `call/2` runs `Absinthe.Plug` and, on a raise, a throw or an exit,
  raises `StatifierExamplesWeb.GraphQLPlug.Crash` in its place: it names
  the kind and the exception's module, and keeps the HTTP status the
  original would have answered, and nothing of its message. The
  stacktrace is raised again with every frame's arguments replaced by
  their count, so where it happened is still logged.
  """

  @behaviour Plug

  alias __MODULE__.Crash

  @impl Plug
  def init(opts), do: Absinthe.Plug.init(opts)

  @impl Plug
  def call(conn, config) do
    Absinthe.Plug.call(conn, config)
  catch
    kind, reason ->
      stacktrace = __STACKTRACE__
      crash = Crash.of(kind, Exception.normalize(kind, reason, stacktrace))
      reraise crash, without_arguments(stacktrace)
  end

  @doc """
  `stacktrace` with each frame's argument list replaced by its length, the
  arity a frame carries when it has no arguments.
  """
  @spec without_arguments(Exception.stacktrace()) :: Exception.stacktrace()
  def without_arguments(stacktrace), do: Enum.map(stacktrace, &frame/1)

  defp frame({module, function, args, location}) when is_list(args),
    do: {module, function, length(args), location}

  defp frame({fun, args, location}) when is_list(args), do: {fun, length(args), location}
  defp frame(frame), do: frame
end
