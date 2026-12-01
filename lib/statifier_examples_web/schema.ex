defmodule StatifierExamplesWeb.Schema do
  @moduledoc """
  This app's own GraphQL schema, served at `/api/graphql`: the library's
  branches, and the Journeys `riddler_graphql` serves, side by side in one
  schema.

  ## What is the app's own

  The `Branch` type, the `branches` query and the `JSON` scalar
  (`StatifierExamplesWeb.Schema.JSON`) are this app's. `branches` answers the branches the asking visitor is librarian
  of, each with the setups a branch can run
  (`StatifierExamples.Library.Setups`), read from what the app already
  ships; nothing is stored for it. A visitor who is no librarian gets an
  empty list.

  ## What is imported

  `riddler_graphql`'s five type modules are brought in with
  `import_types`, and its two root objects with `import_fields`: the
  `journey` query beside `branches`, and the `startJourney`,
  `submitJourney` and `goBack` mutations in a mutation type that holds
  nothing else. The package names its scalar `RiddlerJSON` and every type
  it adds `Journey...`, so it sits beside this schema's own `JSON` with no
  collision.

  The package calls `StatifierExamplesWeb.JourneyHost` and asks
  `StatifierExamplesWeb.JourneyAccess`, the two modules the Journey page
  uses, named in `config/config.exs`. Who is asking is the actor
  `StatifierExamplesWeb.GraphQLContext` puts in the Absinthe context, from
  the same session the Journey page reads. The draft function is the
  host's `present_draft/2`, named in `config/config.exs`: a `journey` query
  with a `draft` is answered the screen presented again with the draft's
  responses laid over what the chart holds, as the Journey page's
  `re_present/2` answers its own, which takes the draft under a
  `"responses"` key.
  """

  use Absinthe.Schema

  alias StatifierExamplesWeb.Schema.Branches

  import_types StatifierExamplesWeb.Schema.JSON

  import_types RiddlerGraphQL.Types.JSON
  import_types RiddlerGraphQL.Types.Answer
  import_types RiddlerGraphQL.Types.Finding
  import_types RiddlerGraphQL.Types.Scope
  import_types RiddlerGraphQL.Types.Journey

  @desc "A branch library of the network."
  object :branch do
    @desc "The branch's id, as a branch scope names it."
    field :id, non_null(:id)

    @desc "The setups the branch can run, in the order its settings page offers them."
    field :setups, non_null(list_of(non_null(:branch_setup)))
  end

  @desc "One setup a branch can run."
  object :branch_setup do
    @desc "The setup's key, the Path a start names."
    field :key, non_null(:string)

    @desc "What the setup does, in one sentence for a librarian."
    field :description, non_null(:string)

    @desc "The screens document the setup's steps name."
    field :screens, non_null(:json)
  end

  query do
    @desc "The branches the asking visitor is librarian of."
    field :branches, non_null(list_of(non_null(:branch))) do
      resolve &Branches.list/3
    end

    import_fields :journey_queries
  end

  mutation do
    import_fields :journey_mutations
  end
end
