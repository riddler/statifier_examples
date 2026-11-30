defmodule StatifierExamplesWeb.GraphQLContext do
  @moduledoc """
  The plug in front of `/api/graphql`: it refuses a request a cross-site
  page could send, and puts who is asking in the Absinthe context.

  ## Who is asking

  The actor is `StatifierExamplesWeb.JourneyAccess.actor/1` of the session
  `StatifierExamplesWeb.Visitor` fills, the plug before this one, so the
  GraphQL endpoint names exactly the visitor the Journey page names. It
  goes in the context under the key `riddler_graphql` reads it from
  (`:riddler_actor` unless the configuration names another).

  ## What it refuses

  The session cookie names the actor, so a request a cross-site page makes
  carries it. A cross-site HTML form can post urlencoded, multipart or
  plain text, and never `application/json`; a page's script can send JSON
  to another origin only after a CORS preflight, which this app never
  grants. So the endpoint takes a POST whose content type is
  `application/json` and nothing else: any other POST is answered 415 and
  any other method 405, before Absinthe sees it.

  The GraphiQL page, routed in dev only, is passed `allow_get: true` so a
  browser can load it; Absinthe answers a mutation over GET with a refusal
  of its own.
  """

  @behaviour Plug

  import Plug.Conn

  alias Plug.Conn.Utils
  alias StatifierExamplesWeb.JourneyAccess

  @actor_key Application.compile_env(:riddler_graphql, :actor_key, :riddler_actor)

  @impl Plug
  def init(opts), do: Keyword.validate!(opts, allow_get: false)

  @impl Plug
  def call(%Plug.Conn{method: "POST"} = conn, _opts) do
    if json?(conn),
      do: put_context(conn),
      else: refuse(conn, 415, "a POST takes application/json")
  end

  def call(%Plug.Conn{method: "GET"} = conn, opts) do
    if opts[:allow_get], do: put_context(conn), else: refuse(conn, 405, "only POST is served")
  end

  def call(conn, _opts), do: refuse(conn, 405, "only POST is served")

  @spec put_context(Plug.Conn.t()) :: Plug.Conn.t()
  defp put_context(conn) do
    actor = conn |> get_session() |> JourneyAccess.actor()
    Absinthe.Plug.put_options(conn, context: %{@actor_key => actor})
  end

  @spec json?(Plug.Conn.t()) :: boolean()
  defp json?(conn) do
    case get_req_header(conn, "content-type") do
      [type | _rest] ->
        match?({:ok, "application", "json", _params}, Utils.media_type(type))

      [] ->
        false
    end
  end

  @spec refuse(Plug.Conn.t(), 405 | 415, String.t()) :: Plug.Conn.t()
  defp refuse(conn, status, message) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(status, Jason.encode!(%{errors: [%{message: message}]}))
    |> halt()
  end
end
