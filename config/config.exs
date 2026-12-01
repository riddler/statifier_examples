# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :statifier_examples,
  ecto_repos: [StatifierExamples.Repo],
  generators: [timestamp_type: :utc_datetime]

# The repo is SQLite so that `mix setup` starts no service: the database is
# a file, created on demand, and a fresh clone runs the suite and the dev
# app with nothing installed alongside. Each environment names its own file
# in its own config; there is no shared default to accidentally share.
config :statifier_examples, StatifierExamples.Repo,
  pool_size: 5,
  # SQLite serializes writers at the database, so a busy write waits rather
  # than failing outright.
  busy_timeout: 5_000

# Durable timers and asynchronous invocations, on the same SQLite file
# everything else lives in.
#
# `statifier_oban` never owns an Oban instance (its ADR-0002), so this is
# the host's own: `Oban.Engines.Lite` is the SQLite engine, and the
# notifier has to be named with it because the default one is Postgres'
# `LISTEN/NOTIFY`, which SQLite has no equivalent of. Both queues are
# named here rather than defaulted, because the package refuses a queue it
# was not given.
#
# Two queues and not one, because the two job kinds fail differently. A
# timer job delivers an event and is over in milliseconds; an invoke job
# runs the host's actual work, which is the thing that is slow, retries,
# and can pile up. Sharing one queue would let a backlog of slow calls
# delay every reminder behind it, and it would make a paused or drained
# queue mean two things at once during an incident (se-d74).
#
# The routed first-workflow recipe adds two queues of its own and the
# cron entries that schedule `statifier_router`'s two reapers, which the
# package leaves to the host: `parcel_notices` carries the hand-off its
# one route makes, and `router_maintenance` the reapers. The recipe
# checks that both reapers are on this crontab.
#
# `card_application_intake` carries the job that takes a stored card
# application into the library's workflow
# (`StatifierExamples.FormPost.IntakeJob`); its arguments are the stored
# row's id and nothing else.
#
# `retention` carries the card application recipe's two retention jobs,
# which this crontab schedules daily: `StatifierExamples.FormPost.PurgeJob`
# clears the personal fields of the host's stored applications once their
# outcome is old enough, and `StatifierExamples.FormPost.PruneJob` clears
# what a finished execution leaves in the engine's store. The router's two
# reapers above already sweep the router's tables the card application's
# deliveries write to; the address reaper reads the card application's
# binding as well as the parcel route's, so each row keeps its own
# horizon. The two retention jobs' ages are below, after this block.
#
# `desk_posts` carries the hold desk's BasicHTTP POSTs, each made after the
# delivery that planned it has committed (`StatifierExamples.HoldDesk.DeskPost`).
#
# The pruner deletes a job seven days after it completed, was cancelled or
# was discarded, in every queue: Oban's pruner keeps one age for the whole
# table. The age is stated rather than left to Oban's default, which is
# sixty seconds. It is a retention decision. A desk post job's arguments
# carry the hold's location, so seven days is how long a location stays at
# rest in the jobs table after its POST is done; it is also how long a
# cancelled desk post stays readable as a dead letter, and how long a
# completed job unique on a key keeps refusing a second job with that key.
# A host sets its own age.
config :statifier_examples, Oban,
  repo: StatifierExamples.Repo,
  engine: Oban.Engines.Lite,
  notifier: Oban.Notifiers.PG,
  queues: [
    statifier_timers: 5,
    statifier_invocations: 5,
    parcel_notices: 1,
    router_maintenance: 1,
    desk_posts: 1,
    card_application_intake: 1,
    retention: 1
  ],
  plugins: [
    {Oban.Plugins.Cron,
     crontab: [
       {"@hourly", StatifierExamples.RoutedWorkflow.DedupeReaper},
       {"@hourly", StatifierExamples.RoutedWorkflow.AddressReaper},
       {"@daily", StatifierExamples.FormPost.PurgeJob},
       {"@daily", StatifierExamples.FormPost.PruneJob}
     ]}
  ],
  pruner: [max_age: {7, :days}]

# How long the card application recipe keeps what it stores, in days.
# Retention is the host's: these are this example's own numbers, not a
# recommendation, and a host sets its own.
#
# `StatifierExamples.FormPost.PurgeJob` clears a stored application's
# personal fields this long after it was screened out, or after it was
# sent; the row, its id and its idempotency key stay, so a repeat post
# is still matched.
config :statifier_examples, StatifierExamples.FormPost.PurgeJob,
  screened_out_after_days: 10,
  sent_after_days: 45

# `StatifierExamples.FormPost.PruneJob` clears the position blob and the
# input log of every execution that ended this long ago, through
# `StatifierPersistence.Retention.prune/3`.
config :statifier_examples, StatifierExamples.FormPost.PruneJob, ended_after_days: 90

# How long an unverified signup waits before the wizard nudges it.
#
# Host configuration rather than a fact about the chart, and that is the
# point: a real product waits a day or two, and a demo cannot. The
# fixture ships the production framing (`2d`) and this value is what a
# running app arms - see `StatifierExamples.Signup`, which applies it to
# the reminder block when the document is loaded. Any duration
# `StatifierBlocks.Core.Duration` accepts.
config :statifier_examples, :signup_reminder_delay, "90s"

# Configure the endpoint
config :statifier_examples, StatifierExamplesWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: StatifierExamplesWeb.ErrorHTML, json: StatifierExamplesWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: StatifierExamples.PubSub,
  live_view: [signing_salt: "Sn4xKi9p"]

# Configure LiveView
config :phoenix_live_view,
  # the attribute set on all root tags. Used for Phoenix.LiveView.ColocatedCSS.
  root_tag_attribute: "phx-r"

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  statifier_examples: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "4.3.0",
  statifier_examples: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),
    cd: Path.expand("..", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# A BasicHTTP location's token is a bearer capability, so a params log
# names it filtered, beside Phoenix's own default. Phoenix filters every
# param whose key contains a listed string, so "token" also redacts any
# other token-named param in those logs, the CSRF token (`_csrf_token`)
# among them.
#
# "responses" is the param every screen's form posts its answers under,
# and a screen may ask a secret question - a library card's PIN - whose
# typed text a LiveView's debug log of the form's events would otherwise
# print. Filtering the whole responses map, rather than naming the secret
# questions' keys, means a secret question added later under any key is
# filtered too; what it costs is the other answers in that log line.
config :phoenix, :filter_parameters, ["password", "token", "responses"]

# The GraphQL endpoint (`StatifierExamplesWeb.Schema`). riddler_graphql
# reads these when it compiles: the Journeys it serves are stepped by the
# host module and checked by the access module the Journey page uses, and
# the actor is read from the Absinthe context under its default key,
# `:riddler_actor`. The `journey` query's `draft` is answered by the host's
# `present_draft/2`, which takes the Journey and the bare responses object.
config :riddler_graphql,
  host: StatifierExamplesWeb.JourneyHost,
  access: StatifierExamplesWeb.JourneyAccess,
  draft: {StatifierExamplesWeb.JourneyHost, :present_draft}

# Absinthe logs every document it runs with its variables, at debug. A
# `submitJourney` carries the visitor's responses as a variable, and one
# of them may answer a secret question, so Absinthe's own log is off;
# the route's dispatch log is off too (the router's `log: false`).
config :absinthe, log: false

# OpenTelemetry. `opentelemetry_statifier` brings only the API, so the SDK's
# exporter is this app's choice - and the default choice is none. An example
# app that shipped an OTLP exporter on by default would spend every boot
# retrying a connection to a collector nobody asked it to run.
#
# The bridge itself is attached in `StatifierExamples.Charts.Tracing`, which
# is where the three setup calls and the `caller_context` stamp are
# explained. Attaching it with no exporter configured costs a span table and
# nothing else, and keeps the dev app's behaviour identical to production's
# in the way that matters: the events fire either way.
config :opentelemetry, traces_exporter: :none

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
