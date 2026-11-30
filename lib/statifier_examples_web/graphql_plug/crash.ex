defmodule StatifierExamplesWeb.GraphQLPlug.Crash do
  @moduledoc """
  What `StatifierExamplesWeb.GraphQLPlug` raises in place of a crash: the
  kind, the original exception's module where there was one, and the HTTP
  status it answers, and nothing of the original's message.
  """

  defexception [:kind, :module, plug_status: 500]

  @type t :: %__MODULE__{
          kind: :error | :throw | :exit,
          module: module() | nil,
          plug_status: Plug.Conn.status()
        }

  @doc "The crash raised in place of `kind` with `reason`."
  @spec of(:error | :throw | :exit, term()) :: t()
  def of(:error, %module{__exception__: true} = exception),
    do: %__MODULE__{kind: :error, module: module, plug_status: Plug.Exception.status(exception)}

  def of(kind, _reason), do: %__MODULE__{kind: kind}

  @impl Exception
  def message(%__MODULE__{kind: :error, module: module}) when module != nil,
    do: "#{inspect(module)} raised serving a GraphQL request" <> left_out()

  def message(%__MODULE__{kind: kind}),
    do: "a GraphQL request ended in #{kind}" <> left_out()

  defp left_out,
    do:
      "; its message and the call's arguments are not logged, since a request may carry a secret answer"
end
