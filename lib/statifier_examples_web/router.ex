defmodule StatifierExamplesWeb.Router do
  use StatifierExamplesWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {StatifierExamplesWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug StatifierExamplesWeb.Visitor
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  # The GraphQL endpoint's: the session the browser pages use, so the
  # Absinthe context names the visitor they name, and the guard against a
  # cross-site post (`StatifierExamplesWeb.GraphQLContext`).
  pipeline :graphql do
    plug :accepts, ["json"]
    plug :fetch_session
    plug StatifierExamplesWeb.Visitor
    plug StatifierExamplesWeb.GraphQLContext
  end

  scope "/", StatifierExamplesWeb do
    pipe_through :browser

    get "/", PageController, :home
    live "/editor", EditorLive
    live "/plan", PlanLive
    live "/signup-screens", SignupScreensLive
    live "/signup-journey", SignupJourneyLive
    live "/screen-editor", ScreenEditorLive
    live "/settings", SettingsLive
  end

  # The BasicHTTP front: a location of a durable execution. No pipeline:
  # the request is a machine's POST, not a browser's, and every method
  # reaches the action so the front can answer 405 itself. The dispatch is
  # not logged: its path and params carry the location's token.
  scope "/basichttp", StatifierExamplesWeb do
    match :*, "/:token", BasicHTTPController, :event, log: false
  end

  # The card application form's front: a public form a visitor's browser
  # posts, urlencoded or JSON, on the JSON pipeline. No session and no
  # CSRF token: there is no signed-in visitor to protect, and the controller's
  # moduledoc says how a host guards the endpoint instead. The dispatch is
  # not logged: its params carry the visitor's name, email address, phone
  # number and street address.
  scope "/form-post", StatifierExamplesWeb do
    pipe_through :api

    post "/card-applications", CardApplicationController, :create, log: false
  end

  # This app's own GraphQL schema, with the Journeys riddler_graphql
  # serves imported into it (`StatifierExamplesWeb.Schema`), served by
  # `StatifierExamplesWeb.GraphQLPlug`. The dispatch is not logged: a
  # submit's variables may carry a secret answer.
  scope "/api" do
    pipe_through :graphql

    forward "/graphql", StatifierExamplesWeb.GraphQLPlug, [schema: StatifierExamplesWeb.Schema],
      log: false
  end

  # GraphiQL over the same schema and the same session, in dev only.
  if Application.compile_env(:statifier_examples, :dev_routes) do
    pipeline :graphiql do
      plug :fetch_session
      plug StatifierExamplesWeb.Visitor
      plug StatifierExamplesWeb.GraphQLContext, allow_get: true
    end

    scope "/api" do
      pipe_through :graphiql

      forward "/graphiql", Absinthe.Plug.GraphiQL, [schema: StatifierExamplesWeb.Schema],
        log: false
    end
  end
end
