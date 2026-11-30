defmodule StatifierExamplesWeb.Schema.Branches do
  @moduledoc """
  The resolver of `StatifierExamplesWeb.Schema`'s `branches` query, and the
  parse of its `JSON` scalar.

  The branches are the ones the asking actor holds a branch scope of, as
  `StatifierExamplesWeb.JourneyAccess.scopes/1` lists them, so the query
  and the Journey fields beside it read who is asking the same way.
  """

  alias Absinthe.Blueprint.Input
  alias Riddler.Journey.Scope
  alias StatifierExamples.Library.Setups
  alias StatifierExamplesWeb.JourneyAccess

  @actor_key Application.compile_env(:riddler_graphql, :actor_key, :riddler_actor)

  @typedoc "A branch as the `Branch` type reads it."
  @type branch :: %{id: String.t(), setups: [setup()]}

  @typedoc "A setup as the `BranchSetup` type reads it."
  @type setup :: %{key: String.t(), description: String.t(), screens: map()}

  @doc """
  The branches the actor in the Absinthe context is librarian of: none for
  a visitor who is no librarian, or for a request that carries no actor.
  """
  @spec list(term(), map(), Absinthe.Resolution.t()) :: {:ok, [branch()]}
  def list(_parent, _args, %{context: context}) do
    branches =
      for %Scope{kind: "branch", id: id} <- JourneyAccess.scopes(Map.get(context, @actor_key)),
          do: %{id: id, setups: setups()}

    {:ok, branches}
  end

  @doc """
  Reads a `JSON` input: a string holding JSON text, decoded, or null.
  Anything else is refused.
  """
  @spec parse_json(Input.String.t() | Input.Null.t() | term()) :: {:ok, term()} | :error
  def parse_json(%Input.String{value: text}) do
    case Jason.decode(text) do
      {:ok, value} -> {:ok, value}
      {:error, _reason} -> :error
    end
  end

  def parse_json(%Input.Null{}), do: {:ok, nil}
  def parse_json(_other), do: :error

  @spec setups() :: [setup()]
  defp setups do
    for key <- Setups.keys() do
      {:ok, description} = Setups.description(key)
      {:ok, screens} = Setups.screens(key)
      %{key: key, description: description, screens: screens}
    end
  end
end
