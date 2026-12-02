defmodule StatifierExamples.MixProject do
  use Mix.Project

  def project do
    [
      app: :statifier_examples,
      version: "0.1.0",
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      compilers: [:phoenix_live_view] ++ Mix.compilers(),
      listeners: [Phoenix.CodeReloader],
      test_coverage: [tool: ExCoveralls],
      dialyzer: [plt_add_apps: [:ex_unit, :mix]],
      preferred_cli_env: [
        coveralls: :test,
        "coveralls.detail": :test,
        "coveralls.html": :test
      ]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {StatifierExamples.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      {:phoenix, "~> 1.8.13"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:phoenix_live_view, "~> 1.2.0"},
      {:lazy_html, ">= 0.1.0", only: :test},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:tailwind, "~> 0.5", runtime: Mix.env() == :dev},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},
      {:daisyui,
       github: "saadeghi/daisyui",
       tag: "v5.5.20",
       sparse: "packages/bundle",
       app: false,
       compile: false,
       depth: 1},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:gettext, "~> 1.0"},
      {:jason, "~> 1.2"},
      {:dns_cluster, "~> 0.2.0"},
      {:bandit, "~> 1.5"},

      # Persistence. SQLite keeps `mix setup` zero-service: the database is a
      # file under `priv/`, so a fresh clone needs no server to run the suite
      # or the dev app (se-cnv, ruled by the operator).
      {:ecto_sql, "~> 3.13"},
      {:ecto_sqlite3, "~> 0.22"},

      # The engine. 2.4.0 is the floor: the first release carrying
      # `Statifier.Session`'s `:inherit_invoke_handlers` option, without
      # which a child session starts with no `:invoke_handlers` at all and
      # the `signup_onboarding` wizard child cannot answer its own
      # `myapp:signup` call. 2.3.0 - the floor this arm held before it -
      # carries `Statifier.Invoke.SyncHandler` and its wrapping adapter,
      # which this app's handlers are written against (se-4dt.2), but not
      # the inherited handler map. The interim git pin this arm carried
      # between the two releases is retired (se-p22's pattern).
      #
      # No `override: true` remains: with every statifier-family dep on
      # Hex, `statifier_blocks`, `statifier_persistence` and
      # `statifier_oban` each state a requirement on `statifier` the
      # resolver satisfies at one version. The override existed only to
      # make a git ref win over requirements no git ref can satisfy.
      #
      # The requirement moves to the 2.5 line, and 2.5.0 is REQUIRED
      # rather than tidy: `statifier_oban` 0.6.0 states
      # `{:statifier, "~> 2.5"}` - the first release carrying
      # `%Statifier.Effect.Invoke{}.caller_context` and
      # `Statifier.Invoke.Answer.done/4` - so the 2.4 line no longer
      # resolves alongside the durable timers this app arms.
      #
      # The requirement moves to the 2.7 line, and 2.7.0 is REQUIRED:
      # `StatifierExamples.Publish.check/2` calls `Statifier.Chart.check_accepts/2`
      # and `Statifier.Send.Types.unsupported_sends/2`, and 2.7.0 is the first
      # release carrying the first of them; `statifier_router` 0.3.0 states
      # `{:statifier, "~> 2.7"}` as well.
      #
      # 2026-09-24: the requirement moves to the 2.8 line with se-1tro, to
      # keep the reference embedder on what is published:
      # `docs/guides/first-workflow.md` names the pins it runs on, and 2.8.1
      # is the one it names. statifier-ex's host upgrade page says NONE for
      # every release from 2.7.0 to 2.8.1; this app calls neither
      # `Statifier.Chart.diff/3` nor `Statifier.Position.compatible_at?/3`,
      # and no chart here spells the slash-less SCXML invoke type 2.8.1
      # starts a child for.
      #
      # 2026-09-25: the requirement moves to the 2.9 line with se-1pdf, and
      # 2.9.0 is REQUIRED: `statifier_router` 0.6.0, below, states
      # `{:statifier, "~> 2.9"}`. 2.9.0 adds `Statifier.Publish.findings/2`
      # and `MachineState.last_selection`, and this app reads neither.
      #
      # 2026-09-30: the requirement moves to the 2.10 line, and 2.10.0 is
      # REQUIRED: `statifier_router` 0.9.2, below, states
      # `{:statifier, "~> 2.10"}`. 2.10.0 ships `Statifier.Send.BasicHTTP`,
      # the Basic HTTP Event I/O Processor and its decoder, which
      # `StatifierExamples.HoldDesk` sends through and the router's front
      # decodes with.
      #
      # 2026-10-08: the requirement moves to the 2.12 line, and `mix.lock`
      # resolves 2.12.1, to keep the reference embedder on what is
      # published before the next recipe is written against it; nothing
      # here needs more than 2.10.0. 2.11.0 adds
      # `refresh_ioprocessors/1`, the optional `check_registration/2` and
      # `Statifier.Session.HaltNotice`, and changes what a Basic HTTP send
      # answers at its edges (a registration with no `:base_url`, a delayed
      # send, a list or map parameter written as JSON text); the one Basic
      # HTTP send this app makes, `StatifierExamples.HoldDesk`'s, is
      # planned with `StatifierRouter.BasicHTTP.deliver/3` from a durable
      # execution, and its tests pass unchanged. 2.12.0 raises the
      # `predicator` floor to `~> 9.4`, which the resolved 9.4.3 meets, and
      # refuses two `initial`/`<history>` shapes; every chart the suite
      # compiles compiles as before. 2.12.1 changes documentation only.
      # `docs/upgrading.md` there names each edge.
      #
      # 2026-10-10: `mix.lock` resolves 2.13.0 under the same `~> 2.12`
      # requirement, to keep the reference embedder on what is published.
      # 2.13.0 adds `Statifier.Session.replace_send_type/3`, which this app
      # does not call; refuses two `<state>` shapes with no `id` that used
      # to raise from `Statifier.compile/2`, and reports
      # `initial_not_descendant` beside a duplicate id, neither of which
      # any chart here carries; and drops a failed send to a session halted
      # `:budget_exhausted` without stepping it, which no execution here
      # reaches. Every chart the suite compiles compiles as before.
      #
      # 2026-11-20: `mix.lock` resolves 2.15.0 under the same `~> 2.12`
      # requirement, because `statifier_persistence` 0.26.0 (from 0.25.0
      # on) states `statifier ~> 2.15`; 2.15.0 is that floor, and the lock
      # goes no further. 2.14.0 refuses a document that writes one
      # attribute twice on one element, and changes two answers of a
      # session halted `:budget_exhausted`; 2.15.0 adds the
      # `:function_providers` option and refuses a chart whose expressions
      # call a function nothing declares. No chart here writes an attribute
      # twice or calls an undeclared function, and no execution here is
      # halted on its budget: every chart the suite compiles compiles as
      # before.
      {:statifier, "~> 2.12"},

      # A note on every `statifier_persistence` name below, added with
      # se-20j. These comments record why each floor moved, release by
      # release, and several of them describe releases that shipped before
      # ADR-0011 renamed the durable noun. They name every surface by its
      # CURRENT spelling all the same - `execution_status/0`,
      # `Executions.inputs/2`, `list_executions_by_metadata/2`,
      # `statifier_persistence:execution_status` - because a reader
      # following one of these names is looking it up in the package as it
      # is today. The old spellings resolve to nothing there, with one
      # exception: the donedata key `statifier_persistence:run_status` is
      # still READ, for one release, beside the new one
      # (`statifier_persistence` states that in `Executions`' moduledoc,
      # and the `statifier_blocks` arm below says the same). Read "0.9.0
      # carries `Executions.inputs/2`" as "0.9.0 is the release that added
      # the function now called `Executions.inputs/2`", which is what the
      # floor was moved for; the name is the pointer, not a claim about
      # the release's own vocabulary.
      #
      # The durable stepper, and `StatifierPersistence.Driver` - the
      # run-to-quiescence loop `StatifierExamples.Charts.Durable` used to
      # write for itself (se-4dt.3). 0.3.0 is the floor: the first release
      # carrying ADR-0007's asynchronous invocation seam - the dispatch
      # fun's `:pending` arm, and the
      # `StatifierPersistence.Driver.done_invocation/5` and
      # `failed_invocation/5` doors an answer arriving from an Oban job
      # re-enters through. On 0.2.0 a call cannot outlive the step that
      # made it, which is the whole of se-d74. The interim git pin this
      # arm carried before the release is retired (se-p22's pattern).
      #
      # The requirement moves to the 0.4 line to keep the reference
      # embedder on what is published, not because this app consumes
      # 0.4.0's durable subcharts (ADR-0008) yet - it does not. 0.4.0 is
      # breaking for a storage adapter that encodes `execution_status/0` by an
      # exhaustive match, since it gains a fourth terminal value
      # `:cancelled`. `StatifierExamples.Persistence` delegates every
      # status-bearing callback to the package's own Ecto adapter and
      # matches no status itself, so it rides the library's encoding and
      # needs no new clause.
      #
      # The requirement moves again, to the 0.5 line, and 0.5.0 is the
      # floor rather than a convenience. This app now DOES consume
      # ADR-0008's durable subcharts, and two pieces they need landed
      # after 0.4.0. sp-2yx widened
      # `StatifierPersistence.Driver.dispatch_context/0` to carry
      # `:invoke`, the whole `Statifier.Effect.Invoke` being dispatched:
      # without it a dispatch fun sees `type` and `params` only, cannot
      # reach `src` - the document id it resolves the child chart by -
      # and `StatifierBlocks.Runtime.DurableSubchart` raises rather than
      # guess. sp-i21 then landed ADR-0009's storage-phase telemetry, and
      # `[:statifier_persistence, :execution, :step, :start | :stop]` is the
      # one paired seam in the family - the span every macrostep of a
      # durable step nests inside, and what the capstone's trace graph is
      # built out of. On 0.4.0 the durable subchart cannot resolve its
      # child, and on the interim pin before the telemetry it ran
      # correctly and emitted nothing at all.
      #
      # Everything else the durable subchart needs (the dispatch fun's
      # `{:start_child, _, _}` arm, the `chart_resolver:` option,
      # `parent_link/2`, `answer_parent/3`, `Executions.cascade_cancel/3`,
      # `list_executions_by_metadata/2` on the storage behaviour) was already in
      # 0.4.0. The two interim git pins this arm carried
      # before are retired here (se-p22's pattern).
      #
      # The requirement moves to the 0.6 line to keep the reference embedder on
      # what is published. 0.6.0 emits statifier's own
      # `[:statifier, :session, ...]` telemetry from a durably-stepped
      # execution, tagged `driver: :persistence`, so the OTel bridge draws the
      # same macrostep spans and effect events for a durable execution as for a
      # session-hosted one. This app asks for nothing new to get that - it is
      # the bridge's doing, not the host's - and 0.5.0 remains what the durable
      # subchart and the capstone's trace graph actually need.
      #
      # The requirement moves to the 0.7 line, and getting there took two
      # releases. 0.7.0's V03 DDL could not apply to this app's SQLite
      # database: `Migrations.V03.up/1` created a GIN index over
      # `metadata jsonb_path_ops` unconditionally, ecto_sqlite3 raises
      # ArgumentError on any index carrying `using:`, and the whole
      # migration rolled back - while staying on V02 was no escape, since
      # `outcome_blob` is an unconditional field on the generated runs
      # schema from 0.7.0 on. se-eoj measured both ends and held this arm
      # alone at 0.6 while its three siblings moved; the defect went
      # upstream as sp-11w. 0.7.1 is the fix - the index is created only on
      # `Ecto.Adapters.Postgres`, the column on every adapter.
      #
      # The requirement below is `~> 0.7` and NOT `~> 0.7.1`, which means it
      # permits 0.7.0 - the one release on this line this app cannot migrate.
      # What keeps 0.7.0 out is `mix.lock`, and the guard test asserts that
      # directly rather than trusting the requirement to do it.
      #
      # Taking V03 is two migrations rather than one, and the pair is in
      # `priv/repo/migrations`: the migration that has already run on every
      # database this app has is capped at `version: 2`, and V03 arrives in
      # its own `from: 3` migration, so a fresh clone and an upgraded
      # database take the same steps in the same order.
      #
      # 0.7.1 also makes the Ecto adapter declare `supports_metadata?/1`
      # false off Postgres, which is a refusal at open for a durable
      # subchart rather than a raise from inside one.
      # `StatifierExamples.Persistence` answers that callback for itself now, on
      # the same grounds it already wrote `list_executions_by_metadata/2` in
      # Elixir on.
      #
      # The LOCK moves to 0.7.2 under that same `~> 0.7` requirement.
      # 0.7.2 fixes the fan-out this app runs: a settlement used to read a
      # sibling's status as terminal while that sibling's answer was still
      # in flight, and assembled a completed child with a `nil` donedata;
      # it now waits for every child's recorded answer rather than only
      # for every child's terminal status. The hybrid fan-out
      # `StatifierExamples.Charts.FanOut` drives is exactly the shape that
      # loses a child's result to it.
      #
      # The requirement moves to the 0.8 line. 0.8.0 is what lets a chart
      # fail its own execution: settling in a top-level `<final>` whose
      # `<donedata>` carries `statifier_persistence:execution_status` set to
      # `"failed"` persists the execution as `:failed` with the failure string
      # `"failed_final"`, so a `:first_error` fan-out cancels the failed
      # child's siblings with no host in the loop (ADR-0008's amendment,
      # accepted). The host-side translation this app writes for exactly
      # that case is deleted by that amendment's decision 6, and cannot be
      # yet: see `StatifierExamples.Charts.Durable`'s `fail_child/3` for
      # what is still missing on the block side.
      #
      # 0.8.0 also gives `Migrations.down/1` a `from:` ceiling, which the
      # capped migration in `priv/repo/migrations` now spells beside its
      # `up(version: 2)` - the rollback gap se-i4v measured on this app's
      # SQLite database is closed, and `mix ecto.rollback --all` runs
      # clean. Its V04 rebuilds V03's `metadata` GIN index with `CREATE
      # INDEX CONCURRENTLY`; that is a Postgres-only step and a no-op on
      # SQLite, so no migration here takes it. And the package's own
      # conformance suite now tags its four Postgres-only cases
      # `@tag :postgres`, which is the documented way to run the Ecto
      # adapter off Postgres - `docs/non-postgres-backends.md` there - and
      # what this app has been doing in Elixir all along.

      # The requirement moves to the 0.9 line, and this arm is a Hex requirement
      # again. The interim git pin `se-dh0` took on this package - the commit
      # carrying ADR-0010's durable per-execution input log (`sp-80g`), while
      # 0.9.0 was unpublished - is retired by `se-gty`, and the `refute` in
      # `StatifierExamples.MixDepsTest` is what says it did not come back. The
      # `override: true` that pin needed goes with it. This note used to say the
      # override was there because `statifier_oban` and `statifier_blocks` state
      # Hex requirements on this package; at 0.10.0 and 0.28.0 neither does -
      # `mix.lock` shows both stating one on `statifier` and neither naming
      # `statifier_persistence` at all (se-24p, 2026-09-13).
      #
      # 0.9.0 is REQUIRED rather than tidy. It carries the input log
      # itself - `supports_input_log?/1`, `append_input/3` and
      # `list_inputs/2` on the storage-adapter behaviour, with
      # `StatifierPersistence.Executions.inputs/2` and
      # `Storage.input_log_supported?/1` reading it back, and migration V05
      # as the table they write to. That log is the only door to the
      # ordered `%Statifier.Event{}` entries `StatifierExamples.Charts.Replay`
      # hands `StatifierUI.Trace.Replay` for the editor page's Run pane;
      # `StatifierExamples.Persistence` exports all three callbacks, and
      # without them the pane has no history to replay.
      #
      # Two of the release's other edges reach this app and neither costs
      # it anything. `[:statifier_persistence, :child, :answered]`'s
      # `outcome` is now the invocation's rather than the door's, so a
      # fan-out that failed reports `:failed` where it used to say `:done`;
      # this app asserts no `outcome` on that event. And `Storage.Ecto`'s
      # two metadata queries now refuse cleanly with
      # `{:error, :metadata_unsupported}` off Postgres instead of raising
      # from the driver - `StatifierExamples.Persistence` issues neither,
      # answering `supports_metadata?/1` for itself and writing
      # `list_executions_by_metadata/2` in Elixir, as it has since 0.7.1.
      #
      # The floor moves to `~> 0.10` for the outside-fail seam. A durable
      # subchart child failed from OUTSIDE the interpreter used to leave
      # its parent's `<invoke>` pending forever; `Executions.fail/4` now takes a
      # `driver:` option and answers the parent itself, with
      # `Driver.resolve_and_answer_parent/3` as the public form of that answer
      # for a caller holding no drive of the child. The option is OPT-IN and
      # this app does not take it: its one `Executions.fail/4` call is
      # `Charts.Durable.abandon/1`, which stops an execution the host owns and
      # then cascade-cancels that execution's children rather than answering a
      # parent of its own. Passing `driver:` there would change which word a
      # stopped execution's parent sees, which is a decision of its own and not
      # this re-pin's. The release's other addition,
      # `Ecto.Migrations.expected_version/0`, is for a host whose schema is
      # hand-written DDL; this app's migrations delegate to
      # `Ecto.Migrations.up/1` and `down/1`, so the version it is on is the one
      # the package wrote.
      #
      # The requirement moves to the 0.12 line, and back to a bare Hex
      # two-tuple. se-20j held a COMMITTED GIT PIN here for one release
      # because `execution` became the durable noun as of sp-ADR-0011 -
      # the modules (`StatifierPersistence.Execution`, `.Executions`,
      # `.Execution.Linkage`), the seven adapter callbacks
      # (`insert_execution/2` through `list_execution_states_by_metadata/2`),
      # the `Serialization.with_execution/3` callback, the telemetry
      # prefix `[:statifier_persistence, :execution, ...]`, the donedata
      # key `statifier_persistence:execution_status` and the
      # `statifier_executions` table all moved in one release, and this
      # app is the largest consumer of every one of them - and that rename
      # was on `main` and unpublished, so only a pin let the reference
      # embedder be written against it. 0.12.0 is published and carries
      # exactly what the pin took, so `se-h6v` retires the pin and the
      # `refute` in the deps test is what says it did not come back.
      #
      # The 0.12 floor is REQUIRED rather than tidy: on the 0.11 line
      # none of the names above exist under their execution spelling, so
      # this app's `Storage.Adapter` implementation, its `Charts.Execution`
      # and `execution_lock` callers and its telemetry assertions do not
      # compile against it, let alone pass.
      #
      # The requirement moves to the 0.13 line, and 0.13.0 is REQUIRED rather
      # than tidy: `statifier_router` 0.3.0, below, states
      # `{:statifier_persistence, "~> 0.13"}`. This app retires no chart, but
      # the release's generated chart schema reads the two columns its V07
      # adds, so V07 arrives in a migration of its own in
      # `priv/repo/migrations`, and a database left at V06 fails the first
      # read of a stored chart.
      #
      # 2026-09-24: the requirement moves to the 0.17 line with se-1tro, and
      # 0.17.0 is REQUIRED: the release's generated execution schema reads
      # `ended_at` on every query, so V08 arrives in a migration of its own
      # in `priv/repo/migrations`, and the first-workflow task reads the
      # stamp back (`StatifierPersistence.Executions.ended?/1`). The steps
      # between cost this app one line: 0.14.0 adds the `:needs_migration`
      # status, which `StatifierExamples.Persistence`'s status projection
      # reads with a clause of its own because it has no fall-through by
      # design. This app parks nothing, migrates nothing and passes no
      # option `create/4` stopped accepting. `StatifierExamples.Persistence`
      # delegates `update_execution/2` to the package's Ecto adapter, which
      # keeps the first `ended_at` stamp as 0.17.0's storage contract asks,
      # and exports neither optional pruning callback, so
      # `StatifierPersistence.Retention.prune/3` answers
      # `{:error, :execution_pruning_unsupported}` here.
      #
      # 2026-09-25: the requirement moves to the 0.19 line with se-1pdf, and
      # 0.18.0 is REQUIRED: `statifier_router` 0.6.0, below, states
      # `{:statifier_persistence, "~> 0.18"}`; 0.19.0 is the published
      # release on that line. Neither adds a migration. 0.18.0's `migrate/4`
      # refusal of a linked execution and 0.19.0's `prune_executions/4`
      # reach nothing here: this app migrates no execution and its adapter
      # exports no pruning callback, so `prune/3` still answers
      # `{:error, :execution_pruning_unsupported}`.
      #
      # 2026-09-26, se-rhk5: the floor stays at 0.19.0 although the router
      # forces only 0.18.0, because it follows the pin
      # `docs/guides/first-workflow-routed.md` names for
      # `statifier_persistence` (0.19.0), the release the routed recipe is
      # written and checked against. `~> 0.18` would resolve the same
      # `mix.lock` entry; the floor says which release the guide promises.
      #
      # 2026-09-27: the floor moves to 0.20.0, and this time the app asks
      # for it rather than a guide's pin: 0.20.0 adds
      # `Executions.migrate_batch/3`, its dry run, and the content-hash
      # listing behind it, which `mix statifier_examples.migrate_waiting`
      # and `docs/guides/migrating-waiting-executions.md` walk. `mix.lock`
      # resolves 0.21.0, the published release on that line, and the two
      # first-workflow guides' pin tables name it. Neither release adds a
      # migration. 0.21.0's one new refusal, a door of `Executions` called
      # from inside the executor of the execution being stepped, reaches
      # nothing here. `StatifierExamples.Persistence` now declares the
      # content-hash query the batch lists with, and still declares no
      # chart retirement: on this SQLite database `retire_chart/4` answers
      # `{:error, :chart_retirement_unsupported}`, as the guide shows.
      #
      # 2026-09-30: `mix.lock` moves to 0.24.0, which the update to
      # `statifier_router` 0.9.2 brought with it; the requirement stays. None
      # of 0.22.0, 0.23.0 and 0.24.0 adds a migration. 0.22.0 refuses a
      # migration plan that keeps a timer for an event the new chart no
      # longer handles, 0.23.0 closes a race with a chart retirement this
      # adapter does not offer, and 0.24.0 renames the conformance suite's
      # helpers, which this app reaches only through the case template.
      #
      # 2026-10-08: the floor moves to `~> 0.24`, and `mix.lock` resolves
      # 0.24.1, so the floor names the release the first-workflow guides'
      # pin tables name, as se-rhk5's floor did. 0.24.1 is a documentation
      # release: no migration, no library code, and the `statifier` floor
      # stays `~> 2.9`.
      #
      # 2026-10-11: `mix.lock` moves to 0.24.2 beside the router's move to
      # 0.13.0, and the requirement stays. 0.24.2 is a documentation
      # release as well: no migration, no library code, and the same
      # `statifier ~> 2.9`.
      #
      # 2026-11-20: the floor moves to `~> 0.26`, and `mix.lock` resolves
      # 0.26.0; `~> 0.24` admits it, so the floor names the release this
      # app now runs, as the 2026-10-08 floor did. 0.25.0 moves the
      # `statifier` requirement to `~> 2.15`, which is what moves the
      # `statifier` lock above, and adds `function_providers:`, which this
      # app does not pass; 0.25.1 is a documentation release. 0.26.0 adds
      # the `linkage_columns:` option and migration V09, so that a durable
      # subchart child runs on a backend that is not Postgres, and
      # `Executions.active_children/2`. `StatifierExamples.Persistence`
      # leaves the option off, so every answer it gets is 0.25.1's, apart
      # from a `:supports_linkage?` call in the adapter telemetry. This app
      # runs V09 all the same
      # (`priv/repo/migrations/20261120120001_add_statifier_persistence_linkage_columns.exs`),
      # which the package says a host with the option off may do: the
      # migration's moduledoc says why. `statifier_oban` 0.17.2
      # (`~> 0.13`) and `statifier_router` 0.13.0 (`~> 0.18`) both admit
      # 0.26.0.
      #
      # 2026-11-23: the floor moves to `~> 0.27`, and `mix.lock` resolves
      # 0.27.0; only its line moves, because 0.27.0 keeps the `statifier ~>
      # 2.15` requirement. 0.27.0 starts a durable subchart child for every
      # pass of a loop, where the second pass adopted the first pass's
      # finished child and the parent waited for good, which is what the
      # branch onboarding (`StatifierExamples.Library.Onboarding`, one
      # child per picked setup inside a `core.foreach`) needs. It adds no
      # migration. A later pass's child is stored under
      # `Linkage.child_execution_id/4`, and `StatifierExamples.Charts.Durable`
      # derives the id it says in the feed that way.
      # `statifier_oban` 0.17.2 and `statifier_router` 0.13.0 admit it.
      {:statifier_persistence, "~> 0.27"},

      # Durable timers. `statifier_oban` never owns an Oban instance
      # (its ADR-0002): this app supplies one, on Oban's SQLite engine, so
      # the wizard's abandonment reminder is a stored job rather than a
      # `Process.send_after/3` that dies with the node. Oban itself
      # arrives through this package rather than being named again here.
      #
      # The 0.3.1 floor this arm held was REQUIRED, not merely permitted:
      # 0.3.0's cancellation query matches the delivering job itself, so the
      # reminder job cancels its own delivery mid-flight and the live 90s
      # reminder never arrives. The 0.4 line carries that fix and cannot
      # resolve back to 0.3.0, so the pin-forward keeps the guarantee
      # without needing the patch-level spelling.
      #
      # Nothing here consumes 0.4.0's additions yet - an invoke handler's
      # `run/2` scope arm, and `StatifierOban.Timer.Delivery.fired_event/2`.
      #
      # The requirement moves to the 0.5 line, and that floor is REQUIRED
      # too: sob-43q landed ADR-0006's eleven telemetry events after
      # 0.4.0, and two of them are edges the one-trace-graph proof
      # asserts - `[:statifier_oban, :timer, :scheduled]`, the span event
      # that records the arming, and `[..., :timer, :fired]`, the
      # detached span that links back to the arming trace through
      # `caller_context`. On 0.4.0 a timer arms and fires and the trace
      # graph has no edge across the gap. The interim git pin this arm
      # carried for se-opg is retired here.
      #
      # The requirement moves to the 0.6 line. 0.6.0 stores an async
      # invocation's `caller_context` on its Oban job row and hands it
      # back at delivery, and adds the optional four-argument
      # `StatifierOban.Invoke.Delivery.deliver/4` and
      # `deliver_failure/4` a process-less host builds its own answer
      # event from. This app's delivery module defines the three-argument
      # doors and is called exactly as before. The release is also what
      # raises the engine requirement to `~> 2.5` above.
      #
      # The requirement moves to the 0.7 line to keep the reference
      # embedder on what is published. Everything 0.7.0 adds serves a
      # Tier A fan-out - `StatifierOban.Invoke.FanOut`, the
      # `StatifierOban.Invoke.ChildStarter` seam named by the new
      # `:child_starter` option, the `:max_fan_out` cap, and
      # `cancel_unstarted/3` - and all of it is additive. This app arms
      # timers and answers asynchronous invocations; it registers no
      # handler that returns `{:fan_out, items}` and wires no starter, so
      # nothing here changes until `core.map` is put to work (se-j87).
      #
      # The requirement moves to the 0.8 line. 0.8.0 adds no public
      # surface and changes what one existing arm does: a fan-out whose
      # `items` list comes back empty used to fail the invocation and now
      # completes it, answering immediately with `[]`, and the
      # `:empty_items` refusal reason is gone (`sb-ADR-0009` decision 8).
      # Nothing on this app's side has to change for that to take effect -
      # `StatifierExamples.Charts.FanOut` returns whatever the parent's
      # list holds and never named the retired reason - but the shape it
      # fans out over is exactly the one the ruling is about, so the move
      # is this app's to take rather than one it merely follows.
      #
      # The requirement moves to the 0.9 line. 0.9.0 makes a fan-out
      # visible in the telemetry stream: three events join
      # `StatifierOban.Telemetry.events/0` - `:fan_out` when an
      # invocation's child starts are stored, `:child_started` when the
      # `ChildStarter` seam creates one, and `:unstarted_cancelled` when
      # a `first_error` cancel sweeps the starts that had not run. A
      # fan-out delivers nothing, so no `:delivered` event ever fired for
      # one and a cancelled sibling was reported nowhere at all; this app
      # is the reference embedder for that seam, and its
      # `StatifierExamples.Charts.FanOut` implements
      # `StatifierOban.Invoke.ChildStarter`, so the events describe work
      # this app actually does. The release also changes
      # `StatifierOban.Invoke.FanOut.start/5` to return `{:ok, summary}`
      # where it returned a bare `:ok`, which reaches nothing here: this
      # app is called BY that function through the starter behaviour and
      # never calls it, and the three other return shapes are unchanged.
      #
      # The floor moves to `~> 0.10`, which is published. 0.10.0 renames
      # `StatifierOban.Invoke.ChildStarter`'s parent argument to the
      # execution noun; the callback is positional, so this app's
      # implementation compiles unchanged and takes the release for the
      # vocabulary rather than for a behaviour change.
      #
      # 2026-09-24: the requirement moves to the 0.13 line with se-1tro, and
      # 0.13.0 is REQUIRED: the first-workflow task builds its
      # `StatifierOban.Config` with `:invoke_timeout`, the run-time bound on
      # an invoke job, which no earlier release accepts. 0.11.0 and 0.12.0
      # are additive here - `StatifierOban.Timer.pending_for/2` and the
      # optional `StatifierOban.Timer.PinSource`, whose `statifier_persistence`
      # requirement of `~> 0.13` the 0.17 line satisfies - and every option
      # 0.13.0 adds defaults to what 0.12.0 did, `:unresolved_handler`
      # included at `:retry`.
      #
      # 2026-10-08: the requirement moves to the 0.17 line, and `mix.lock`
      # resolves 0.17.2, to keep the reference embedder on what is
      # published. Every release crossed is additive here: 0.14.0 lets an
      # invoke handler answer `:deferred`, 0.15.0 adds the
      # `[:statifier_oban, :invoke, :deferred]` event, 0.16.0 an optional
      # `max_attempts:` on `use StatifierOban.Invoke.Handler`, and 0.17.0
      # lets a timer delivery answer `{:snooze, seconds}`. No handler here
      # defers or declares a cap, no timer delivery here snoozes, and no
      # test here counts `StatifierOban.Telemetry.events/0`. 0.17.1 and
      # 0.17.2 change documentation only.
      {:statifier_oban, "~> 0.17"},

      # The OTel bridge for the family, and the app's telemetry consumer.
      # This app had no dependency on it before se-opg: nothing here
      # produced a trace, so there was nothing to bridge.
      #
      # 0.3.0 is the floor: the two SIBLING setup calls this app needs -
      # `OpentelemetryStatifier.Persistence.setup/1` and
      # `OpentelemetryStatifier.Oban.setup/1`, and with them the whole of
      # ots-ADR-0004's bridge-owned nesting - landed after 0.2.0. On
      # 0.2.0 only `OpentelemetryStatifier.setup/1` exists, which bridges
      # the interpreter's family alone: the macrostep spans would arrive
      # as unrelated roots with no step span to nest inside and no timer
      # seam at all, which is the proof's whole subject. The interim git
      # pin this arm was introduced on is retired here.
      #
      # The requirement moves to the 0.4 line. 0.4.0 adds
      # `OpentelemetryStatifier.Parent.register/2` and
      # `SpanContext.lookup/2`, neither of which this app uses: it steps
      # through `statifier_persistence`, whose own step span already
      # declares the parent the macrostep spans nest inside, and it has
      # no subscriber resolving an open span by key. What it does get for
      # free is `statifier.driver` on the macrostep span, which is how a
      # backend tells this app's durable macrosteps from session-hosted
      # ones. 0.3.0 remains the floor the capstone needs.
      #
      # The requirement moves to the 0.5 line, and this one this app does
      # use. 0.5.0's `OpentelemetryStatifier.Oban` bridges the three
      # fan-out events 0.9.0 added above: `invoke.fan_out` and
      # `invoke.child_started` become roots LINKED to the trace that
      # planned the invocation, so a chunk child's spans are reachable
      # from the dispatch that planned them by a link edge rather than
      # only by a shared `statifier.session_id`, and
      # `invoke.unstarted_cancelled` lands as a span event on whatever
      # span is open where the sweep ran. This app is the embedder those
      # events describe, so the bridge is what puts its fan-out in the
      # trace at all. The `statifier_oban` requirement 0.5.0 states is
      # test-only and reaches nothing here.
      #
      # It moves to the 0.6 line, and back to a bare Hex two-tuple.
      # se-20j pinned this one by COMMITTED GIT REF too, in lockstep with
      # `statifier_persistence`: the bridge names the persistence span
      # `statifier_persistence.execution.step` and carries the
      # `statifier_persistence.execution_id`, `.parent_execution_id` and
      # `.child_execution_id` attributes, and this app's trace assertions
      # read exactly those keys. Renaming the telemetry prefix with no
      # dual emit (sp-ADR-0011 decision 5) means a bridge one release
      # behind subscribes to events nobody emits, so the two arms move
      # together or neither does - and they do here: 0.6.0 is published
      # against the published 0.12 persistence, so `se-h6v` retires this
      # pin in the same commit as that one.
      #
      # 2026-10-10: the requirement moves to the 0.9 line, and `mix.lock`
      # resolves 0.9.2, to keep the reference embedder on what is
      # published; `~> 0.6` does not admit 0.9, so the requirement is the
      # move. Nothing here needs more than 0.6.0. 0.7.0 bridges four more
      # `statifier_persistence` events (a step that raised closes its span
      # with an error status, a re-entry and a migrated or unparked
      # execution land as span events or points). 0.8.0 bridges
      # `statifier_oban`'s deferred invoke event, records an `exception`
      # span event on a step that raises, and makes a migration's
      # `statifier_persistence.dropped` attribute a sorted string array,
      # absent when nothing is dropped; this app reads no such attribute.
      # 0.9.0 nests the spans of a `migrate_batch/3` call under one batch
      # span; `mix statifier_examples.migrate_waiting` makes that call,
      # and no test here asserts the shape of its trace. 0.9.1 and 0.9.2
      # change documentation only. The three setup calls
      # `StatifierExamples.Charts.Tracing` makes are unchanged.
      {:opentelemetry_statifier, "~> 0.9"},

      # The SDK behind that bridge. `opentelemetry_statifier` depends only
      # on `opentelemetry_api` on purpose - a bridge that dragged an SDK
      # into every host would choose the host's exporter for it - so the
      # host is where the SDK and the exporter are named. This app
      # configures a processor per environment rather than here; see
      # `config/config.exs` and `StatifierExamples.Charts.Tracing`.
      {:opentelemetry_api, "~> 1.5"},
      {:opentelemetry, "~> 1.5"},

      # The authoring layer this app is the reference embedder for.
      # `phoenix_live_view` is optional there and supplied by this app above.
      statifier_blocks_dep(),

      # The router, first for its two pure publish-time checks.
      # `StatifierExamples.Publish.check/2` calls
      # `StatifierRouter.Routes.unregistered/2` and
      # `StatifierRouter.Contracts.check/3` over the host's own route
      # registry and bindings; this app starts no router process and
      # configures no binding at runtime. The `.0` form is the one the
      # package recommends for its install snippet, and 0.3.0 is the first
      # release carrying `Contracts.check/3`. It states requirements on
      # `statifier ~> 2.7` and `statifier_persistence ~> 0.13`, which is
      # what moves both of those lines in `mix.lock` with it.
      #
      # 2026-09-24: the requirement moves to `~> 0.4.1` with se-1tro, the
      # form the package recommends for its install snippet. 0.4.0 changes
      # what `StatifierRouter.SendHandler` answers, and this app never calls
      # it. 0.4.1 reports a delayed `<send>` to the execution target as a
      # `Contracts.check/3` finding with reason `:delay`, which
      # `StatifierExamples.Publish` surfaces as one more contracts finding.
      #
      # 2026-09-25: the requirement moves to `~> 0.6.0` with se-1pdf, and
      # this app now routes through the package as well:
      # `StatifierExamples.RoutedWorkflow` configures one binding, a
      # resolver, one route and the two reapers, and runs the four router
      # tables with a `depot_id` column of its own
      # (`priv/repo/migrations/20260925120001_add_statifier_router.exs`).
      # 0.6.0 is REQUIRED: that recipe passes `:on_create` and `:on_step`,
      # and the migration `:leading_columns`, none of which 0.5 has. 0.5.0's
      # `:unmatched_event` drop and the `reason` on every
      # `:unregistered_routes` entry reach `StatifierExamples.Publish`
      # through a `%{route: _, location: _}` match that still holds.
      #
      # 2026-09-30: the requirement moves to `~> 0.9.2`, and 0.9.2 is
      # REQUIRED: it is the first release whose migrations and address
      # reaper both run on this app's SQLite database. 0.8.0 added V03,
      # which renames the subscription index with an `ALTER INDEX` SQLite
      # does not have, so the migration above failed on a fresh database
      # until 0.9.1 made V03 do nothing on SQLite; 0.8.0 also wrote
      # `Addresses.reap/3`'s stamp and delete with Postgres's `= ANY(...)`,
      # which failed `StatifierExamples.RoutedWorkflow.AddressReaper` until
      # 0.9.2 wrote them as an IN list. 0.9.0 ships what `StatifierExamples.HoldDesk`
      # uses: the `:basichttp` configuration key, a location for each
      # execution it creates, `StatifierRouter.BasicHTTP.Front` and the
      # location table, which
      # `priv/repo/migrations/20260930120001_add_statifier_router_locations.exs`
      # creates. 0.7.0's `:unchecked` entry for a `:bindings_resolver`
      # reaches nothing here, since no configuration sets one.
      #
      # 2026-10-02: the requirement moves to `~> 0.10.0`, the published
      # release after 0.9.2, to keep the reference embedder on what is
      # published; nothing above needs more than 0.9.2. 0.10.0 keeps the
      # location token out of the router's own debug query log on the
      # statements that bind it, adds the opt-in `:around_delivery` option,
      # which no configuration here sets, and on Postgres reaps with one
      # array statement, which this SQLite database never reaches.
      #
      # 2026-10-04: the requirement moves to `~> 0.11.0`, the published
      # release after 0.10.0, and the `mix.lock` line for the router is the
      # only one that moves: 0.11.0 states the same `statifier ~> 2.10` and
      # `statifier_persistence ~> 0.18` as 0.10.0, and its own lock resolves
      # statifier 2.10.0, the release this app's lock keeps. Nothing here
      # needs more than 0.9.2. 0.11.0's two new options, `:wrap_target`
      # beside `:around_delivery` and `run_in_scope:` in
      # `StatifierRouter.Delivery.deliver_event/4`'s envelope, are opt-in and
      # no configuration or call here sets either; its V03 change reaches a
      # repo whose adapter module wraps `Ecto.Adapters.SQLite3`, and this
      # app's repo uses the stock adapter, on which V03 already did nothing.
      #
      # 2026-10-08: the requirement moves to `~> 0.11.3`, the form the
      # package recommends for its install snippet, and the `mix.lock` line
      # for the router moves to 0.11.3. 0.11.1, 0.11.2 and 0.11.3 change the
      # package's documentation only; its code and its `statifier ~> 2.10`
      # requirement are 0.11.0's.
      #
      # 2026-10-09: the requirement moves to `~> 0.12.0`, and 0.12.0 is
      # REQUIRED: `StatifierExamples.FormPost.IntakeJob` hands the webhook
      # front the stored application's id as `:provider_id` and no
      # `:raw_body`, a request 0.12.0 is the first release to route; 0.11
      # refused it as invalid, so the job passed the id a second time as
      # the body. 0.12.0 states the same `statifier ~> 2.10` and
      # `statifier_persistence ~> 0.18` as 0.11.3, adds no option, event or
      # migration version, and changes `StatifierRouter.Webhook` alone, which
      # answers every request that carries `:raw_body` as 0.11 did; the hold
      # desk's BasicHTTP front and the routed recipe do not call it.
      #
      # 2026-10-11: the requirement moves to `~> 0.13.0`, the published
      # release after 0.12.0, to keep the reference embedder on what is
      # published; nothing here needs more than 0.12.0. `mix.lock` moves the
      # router to 0.13.0 and `statifier_persistence` to 0.24.2, and no other
      # line. 0.13.0 states the same `statifier ~> 2.10` and
      # `statifier_persistence ~> 0.18` as 0.12.0 and adds no option, event
      # or migration version. This app does not call its new
      # `StatifierRouter.BasicHTTP.rotate_location/3`. Its fix keeps a
      # route's mark after a nested
      # `StatifierRouter.Delivery.deliver_event/4`, and no route here makes
      # one: the hold desk calls `deliver_event/4` from
      # `StatifierExamples.HoldDesk.DeskPost`, an Oban job, with
      # `run_in_scope: true`, a boolean, which 0.13.0's newly named
      # `ArgumentError` for any other value does not reach.
      {:statifier_router, "~> 0.13.0"},

      # The observing/authoring component library, declared DIRECTLY rather
      # than taken transitively. `statifier_ui` is an OPTIONAL dependency of
      # `statifier_blocks` (0.18.0), exactly as `phoenix_live_view` is, so it
      # does not arrive with the editor: an optional dependency is a
      # requirement the resolver honours only if something else asks for the
      # package, and here nothing else does. Without this line the editor
      # renders every `:expression` as the plain source input and the
      # picklists never appear.
      #
      # 0.4.0 is the floor, as the release carrying both halves this app
      # needs: `StatifierUI.Live.ExpressionInput`'s picklist mode, and the
      # `StatifierUIExpressionPicklist` hook that writes the composed source
      # string back into the one named input the config form serializes. The
      # hook is registered in `assets/js/app.js`; the component without it
      # renders picklists that operate and change nothing (se-21f).
      #
      # The arm moves to the 0.5 line to keep the reference embedder on what
      # is published. 0.5.0 reads per-value-kind operator eligibility from
      # `Predicator.Simple.operators/1` rather than a table of its own, so a
      # picklist offers what the grammar offers, in the grammar's order; the
      # entries it returns gain `:lexeme` for the source spelling while
      # `:label` becomes the display phrase, which is a migration only for a
      # caller that builds source text from `:label`, and this app calls the
      # module by no name at all. It also fixes a picklist control that kept
      # showing the previous selection after an edit, which is exactly the
      # surface this app demonstrates. 0.4.0 remains the floor, as the
      # release carrying the picklist mode and its hook.
      #
      # The arm moves to the 0.6 line to keep the reference embedder on what
      # is published. 0.6.0 adds `StatifierUI.Trace.Replay.from_events/4`,
      # which builds the v1 trace wire format from a persisted event log with
      # no live session, and gives the wire `error` object a discriminated
      # reason arm, which is what lets an `error.execution` or
      # `error.communication` event reach a consumer instead of being dropped
      # in normalization. It removes
      # `StatifierUI.Live.ExpressionInput.display_label/1`, whose only work -
      # lowercasing a word-shaped lexeme for a dropdown - the grammar's own
      # display phrases had already taken over; this app called it by no name
      # at all, so the removal reaches nothing here. 0.4.0 remains the floor,
      # as the release carrying the picklist mode and its hook.
      #
      # The arm moves to the 0.7 line to keep the reference embedder on what
      # is published. The wire vocabulary grows to 25 types with
      # `trace.conds_evaluated`, a selection round's guard outcomes; the
      # format version stays 1, and only a consumer that ASSERTS the
      # vocabulary size rather than reading it has to move.
      # `session.start`'s `data` rows also stop falling back to the
      # element's own span for `value_location`, so the key is absent now
      # when a `<data>` element wrote no value. This app pins no vocabulary
      # count and reads no `value_location`: it names no `StatifierUI`
      # module at all, taking the package as the load-path presence that
      # turns the editor's expression fields into picklists plus the
      # `StatifierUIHooks` export `assets/js/app.js` registers. So neither
      # change reaches it. 0.7.0 also raises the `predicator` floor to
      # `~> 9.4`, which the resolved 9.4.0 already satisfies.
      #
      # The arm moves to the 0.8 line, and here the reference embedder
      # finally has a reason of its own rather than a tidiness one. 0.8.0
      # gives the expression editor's clause builder a `path_types`
      # assign: a clause's operator list and value control come from the
      # kind a host declares for the path rather than from whatever
      # literal the source happens to carry. This app still names no
      # `StatifierUI` module - `statifier_blocks` 0.20.0 is what projects
      # the datamodel document's declarations and hands the map across -
      # but the surface that appears when it does is this package's, and
      # the card-processing document's `types` key is what fills it. The
      # trace wire format is untouched at version 1 and 25 types, so the
      # trace half of this app re-pins nothing. 0.4.0 remains the floor,
      # as the release carrying the picklist mode and its hook.
      #
      # The arm moves to the 0.9 line. 0.9.0 is the release that gives
      # this package a required runtime dependency of its own,
      # `statifier_datamodel ~> 0.1`, so the expression editor takes a
      # decoded datamodel `:document` and projects the declared path types
      # itself instead of needing a host to assemble `:path_types` by
      # hand. This app assembles neither: `statifier_blocks` projects the
      # document and hands the map across, exactly as at 0.8.0. Beside
      # that, `StatifierUI.Live.State.configuration_ids/1` answers the
      # selected configuration as the chart's own state ids rather than
      # wire-format indexes, `StatifierUI.Kino.inspect_trace/3` becomes a
      # stepper over a persisted trace, and the diagram's
      # active-configuration highlight takes an `:active_style` - all of
      # it additive, and all of it reached through modules this app names
      # nowhere. The trace wire format is untouched at version 1 and 25
      # types, so the trace half of this app re-pins nothing.
      #
      # The arm moves to the 0.10 line, and it is a 0.9.1 the app passes
      # through on the way: that patch escapes the `:` in a transition
      # label, so a chart whose event descriptors carry a prefixed name
      # renders through any Mermaid client. 0.10.0 reads the inline shape
      # arm `statifier_datamodel` 0.4.0 added - a `:path_types` entry may
      # be `{:shape, members}` - which moves this package's floor for that
      # dependency to `~> 0.4` and is the same arm `statifier_blocks`
      # 0.23.0 grew above. It also documents
      # `StatifierUI.Trace.Normalizer.types/0` as the trace vocabulary's
      # public handle, and offers every value of a `{:one_of, _}` path
      # mixing integers and floats. One change is visible in output rather
      # than in surface: `StatifierUI.EventLog.Markdown.render/2` marks the
      # selected macrostep `- selected` where it said
      # `- shown in the diagram`, matching the LiveView renderer, so a
      # golden here that carried the old string carries the new one. The
      # trace wire format is untouched at version 1, so the trace half of
      # this app re-pins nothing.
      #
      # 2026-10-10: `mix.lock` resolves 0.10.2 under the same `~> 0.10`
      # arm. 0.10.2 changes documentation and the package's tarball only.
      statifier_ui_dep(),

      # The screen-document runtime. `StatifierExamples.Signup.Screens` and
      # `StatifierExamples.Signup.Validation` resolve and check the signup
      # screens through `Riddler.Screens`, and `StatifierExamples.Signup.Journey`
      # answers what a page draws through `Riddler.Journey`. Before this arm
      # the app carried a stand-in for both, a regex for the template slots
      # and a hand-written required/email check, which was a second
      # implementation of a contract riddler defines. 0.4.0 added
      # `Riddler.Journey`; 0.5.0 is the floor: it ships the JSON Schema of
      # the presented answer (`priv/schemas/presented-answer.schema.json`),
      # which the suite checks every answer the Journey draws against.
      #
      # 2026-11-20: the requirement moves to `~> 0.6.0`, the published
      # release after 0.5.0; `~> 0.5.0` does not admit it, so the
      # requirement is the move. 0.6.0 changes two answers.
      # `Riddler.Journey.decode_submit/1` decodes a back request,
      # `{"screen" => key, "back" => true}`, as its own shape where 0.5.0
      # answered a `submit.missing_field` finding; this app does not call
      # it yet. `Riddler.Screens.Document.validate/1` refuses a button whose
      # `outcome` is not a string, which 0.5.0 accepted; every button in
      # the signup screens carries a string `outcome`, so every document
      # here is admitted as before.
      #
      # 2026-11-27: the requirement moves to `~> 0.9.0`, and `mix.lock`
      # resolves 0.9.0. 0.8.0 renamed what riddler answers: the presented
      # answer and the resolved screen carry a screen's children under
      # `elements`, and a finding names its question by `element_key`, where
      # 0.7.0 said `nodes` and `node_key`; the call sites that read either
      # moved with it. Every screens document this app ships, and every one
      # the screen editor walks, is still a version 1 document, spelling
      # `nodes`, and 0.9.0 admits it and resolves it to the same content
      # under the new key (`StatifierExamples.ScreenDocumentsTest` asserts
      # it). 0.9.0 adds element types, formats and hints this app's
      # documents do not use, so they resolve and validate as on 0.8.0.
      #
      # 2026-12-02: the requirement moves to `~> 0.10.0`, and `mix.lock`
      # resolves 0.10.0; `predicator` and `solid` stay where they were
      # locked, since 0.10.0 asks for them as 0.9.0 did. 0.10.0 fits a
      # presented screen to the sets of element types a client names, and
      # reads a host's own type sets: `StatifierExamples.Library.Kinds` is
      # this app's, and `StatifierExamplesWeb.JourneyHost.present/2` hands
      # it on with the names each transport sends. Every document this app
      # shipped before is of 0.9.0's vocabulary, and presented to a caller
      # that names no set it answers as on 0.9.0.
      {:riddler, "~> 0.10.0"},

      # The Journey page's renderer: `RiddlerLiveView.Journey` draws what
      # `Riddler.Journey.present/3` answers and hands back what the reader
      # submits, through `StatifierExamplesWeb.JourneyHost`. 0.2.0 is the
      # floor: it is the release that presents a screen again for what the
      # reader has typed and not sent (its `re_present` assign), which the
      # signup Path's plan screen needs for its two plan buttons. It asks
      # for `riddler ~> 0.9` and `phoenix_live_view ~> 1.2`, which the
      # requirements here already admit.
      #
      # 2026-12-02: the requirement moves to `~> 0.3.0`, which draws a
      # `group` and a `row` and takes the host's own type sets in a `sets`
      # assign beside its component map; the Journey page passes this
      # app's, and the map draws its branch picker. It asks for
      # `riddler ~> 0.10`.
      {:riddler_live_view, "~> 0.3.0"},

      # The GraphQL endpoint: `StatifierExamplesWeb.Schema` is this app's
      # own Absinthe schema, and it imports the Journey types and fields
      # `riddler_graphql` ships into its own query and mutation, served by
      # the same `StatifierExamplesWeb.JourneyHost` and
      # `StatifierExamplesWeb.JourneyAccess` the Journey page uses.
      # 0.1.0 is its first release; it asks for `absinthe ~> 1.12` and
      # `riddler ~> 0.9`, which the requirements here admit. `absinthe` is
      # named here because the schema module uses it directly, and
      # `absinthe_plug` serves the schema at `/api/graphql`.
      #
      # 2026-12-02: the requirement moves to `~> 0.2.0`, past 0.1.1, which
      # hands the draft function only the keys of shown elements that are
      # not secret questions. 0.2.0 takes an optional `supports` argument
      # and hands it to the host's `present/2`; a request without it
      # answers as before. It asks for `riddler ~> 0.10`.
      {:riddler_graphql, "~> 0.2.0"},
      {:absinthe, "~> 1.12"},
      {:absinthe_plug, "~> 1.5"},

      # Dev / test. The gate is ex_quality's; see `.quality.exs`.
      {:ex_quality, "~> 0.15", only: :dev, runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:excoveralls, "~> 0.18", only: :test},

      # A draft-07 validator for the block-document schema test only; it
      # never reaches the running app.
      {:ex_json_schema, "~> 0.11", only: :test, runtime: false}
    ]
  end

  # The editor package. Setting `STATIFIER_BLOCKS_PATH` to a local
  # `statifier_blocks` checkout swaps in a path dep on that directory, which is
  # how a host-side change is tried against an unreleased editor. The arm is a
  # local convenience: the `mix.lock` (and `mix.exs`) changes it produces are
  # never committed, and CI sets no env, so CI resolves the default arm.
  #
  # The default arm is a Hex requirement on the 0.14 line, and 0.14.0 is
  # the floor: `StatifierBlocks.Runtime.DurableSubchart` - the handler
  # that answers `core.subchart` by starting the child as its own persisted
  # `statifier_persistence` execution - landed after 0.13.0 and is what this
  # app's durable subchart proof is written against. 0.13.0 carries only
  # the in-memory `StatifierBlocks.Runtime.Subchart`, whose
  # `{:start_child, _, _}` nothing but `Statifier.Session` executes. The
  # sixth interim git pin this arm carried is retired here.
  #
  # The Hex requirement this arm held before that pin was the 0.13 line.
  # 0.12.0 was the floor before that, as the first release carrying the
  # drafts shelf -
  # `core.drafts` and
  # `core.placeholder`, `StatifierBlocks.Shelf`, and the `.sb-slot--tray`
  # strip the editor draws a parked fragment in. On 0.11.0 the
  # `card_processing_sketch` fixture names two types no palette resolves,
  # so the reference embedder cannot show the tray it exists to show; that
  # release does carry the two earlier surfaces this app is written
  # against, ADR-0007's block-type defaults layer with
  # `StatifierBlocks.InvokeStep` (se-4dt.1) and `StatifierBlocks.Runtime`'s
  # `Subchart` handler (se-4dt.4). Five interim git pins served this arm
  # across the campaign era (se-p22's pattern); they are retired.
  #
  # 0.13.0 changes what the editor shows first: a non-empty drafts shelf
  # now opens folded, so a document with parked work opens showing its flow
  # rather than its shelf. The shelf's placement rules, its compile output
  # and the fold control itself are unchanged, so this app's tray coverage
  # holds as written.
  #
  # The arm moves to the 0.15 line to keep the reference embedder on what
  # is published. 0.15.0 adds two more drawer tabs - Fixtures, which
  # drives every attached fixture row through the compiled chart, and
  # Datamodel, a read-only grid of the declared paths - plus the
  # `core.resumable_group` deadline advisory, and polishes the drawer's
  # tab strip and the truth table. All of that is the editor's own
  # surface, reached through the drawer this app already renders, so no
  # host-side registration changes. 0.14.0 remains the floor, as the
  # release carrying `StatifierBlocks.Runtime.DurableSubchart`.
  #
  # The arm moves to the 0.16 line, and 0.16.0 is REQUIRED rather than
  # tidy: it is the release that fills the expression seam. A condition's
  # `:expression` field now renders statifier-ui's expression editor -
  # picklists of field, operator and value over the source that editor can
  # round-trip, and the plain source input over the rest - so a guard like
  # `amount >= 500` is composed rather than typed. That rendering is
  # conditional on `statifier_ui` being on the load path, which is why the
  # requirement below exists. On 0.15.0 an `:expression` is a text field
  # and the picklists this app demonstrates do not exist at all.
  #
  # The arm moves to the 0.17 line to keep the reference embedder on what is
  # published. 0.17.0 makes a stored duration mean one thing: a `:duration`
  # field reads the duration strings `Predicator.Duration` parses and
  # refuses every other spelling, which is what lets `500ms` and `1.5s`
  # through, and the intermediate canonical form between them and the engine
  # is gone along with the two public functions that served it. This app
  # calls neither, so the removal reaches nothing here. Alongside it the
  # editor grows an inspector Fixtures tab, a fixture-derived hint beside a
  # condition field, datamodel-derived value candidates, done-event chips
  # drawn as the block they name, and an `on_select` callback for a host
  # panel that follows the canvas - all of it the editor's own surface,
  # reached through what this app already renders, so no host-side
  # registration changes. 0.16.0 remains the floor, as the release that
  # fills the expression seam.
  #
  # The arm moves to the 0.18 line to keep the reference embedder on what is
  # published. 0.18.0 lets a palette put down more than one block at a time:
  # a palette may name recipes beside block types, and the core palette ships
  # one, `deadline`, whose single pick writes the `core.send` /
  # `core.on_event` pair that spells a clock interrupt - so this app's
  # palette browser gains an entry it registers nothing for. Alongside it a
  # palette entry may declare `singleton:`, `core.wait` and `core.send`
  # rewrite a duration stored in the retired spelling as the block resolves -
  # so a document saved before the 0.17 duration pivot opens clean - and the
  # editor toolbar's `:selected?` attribute is renamed `:fittable?`. This app
  # renders the editor whole and passes that attribute nowhere, and declares
  # `singleton:` on none of its own block types, so neither reaches it.
  # 0.16.0 remains the floor, as the release that fills the expression seam.
  #
  # The arm moves to the 0.19 line to keep the reference embedder on what is
  # published. 0.19.0 is about what a chart does with the world outside it:
  # `core.map` runs another chart once per item of a datamodel list,
  # `core.await` holds until a named event arrives, `core.on_event` gains a
  # `capture` map, and the editor learns the datamodel's shape through a new
  # `{:path, opts}` field type and a `chart_outcomes` assign. All of it is
  # additive and reached through the editor this app renders whole. Two are
  # worth naming because this app could have felt them and does not:
  # `core.map` compiles to one `<invoke>` of the constant type
  # `statifier_blocks:map`, a DIFFERENT string from
  # `statifier_blocks:subchart`, so the single-child handler this app
  # registers is not silently taken for a fan-out handler - the gap is
  # reported by `StatifierBlocks.Compiler.InvokeTypes` at deploy time, and
  # no chart here names `core.map` yet (se-j87 is where it will). And
  # `core.subchart`'s `assign_to` is redeclared `{:path, %{}}` rather than
  # `:string`, which changes the control the editor draws for it and not
  # what it accepts, so this app's stored documents are unaffected.
  #
  # The arm moves to the 0.20 line, and this is a release this app was
  # waiting for rather than one it follows. 0.20.0 makes the datamodel
  # document's declarations something the whole package reads:
  # `StatifierBlocks.Environment` carries the path-to-type map at any
  # position in a document, a field naming a datamodel path may declare
  # what it reads or writes there, and an unsatisfied read is a validation
  # error naming the block, the field and the path. The path/type index
  # itself is `statifier_datamodel`'s, which arrives TRANSITIVELY at
  # `~> 0.1`: this app names it nowhere and depends on it not at all,
  # because the `types` key its fixture writes is data the compiler reads
  # through the editor package's own dependency. Two breaking edges come
  # with it and neither reaches here - `StatifierBlocks.Predicates.Datamodel`
  # is gone, and this app called it by no name; and a type expression
  # spelled exactly `unknown` reads as the permissive `:unknown`, and this
  # app spells no such type. 0.16.0 remains the floor, as the release that
  # fills the expression seam.
  #
  # The arm moves to the 0.21 line, the release that makes the editor
  # a debugger and widens what a block can say. The drawer gains a
  # Source tab over the compiled SCXML, the canvas takes a seat in a
  # run pane, `core.branch` declares a third slot for a condition that
  # cannot be decided, a host can state a rule about a whole document
  # through `validate_document/1` and the palette's `:validators`
  # list, `core.map` names what a child sees its item and its position
  # under, and `core.invoke`'s `assign_to` takes any datamodel path
  # and declares the path it writes. All of it is additive: a
  # `core.branch` that leaves `undecided` empty and every type that
  # classes no outcome as a failure compile to the bytes they compiled
  # to at 0.20.0, so this app's stored documents are unaffected.
  #
  # The half this app was waiting for is the failure seam: a block type may
  # class one of its outcomes as a failure through the new `failure_outcomes/1`
  # callback, and the compiler stamps the reserved donedata param on that
  # outcome's top-level `<final>`. At 0.21.0 that param was spelled
  # `statifier_persistence:run_status`; the key is
  # `statifier_persistence:execution_status` from `statifier_blocks` 0.28.0, and
  # the old spelling is still read. At 0.21.0 `core.map` and `core.subchart`
  # classed their `error` outcome and every other type classed nothing -
  # `core.invoke` included - which is what kept the host-side translation in
  # `StatifierExamples.Charts.Durable` alive through that release; the paragraph
  # below is where it ends.
  # `statifier_ui`
  # becomes an optional dependency at `~> 0.9` with this release, and
  # is declared directly above at that line;
  # `statifier_datamodel` still arrives TRANSITIVELY - this app names it
  # nowhere, through this dependency or through `statifier_ui`'s own one,
  # because the `types` key its fixtures write is data the compiler reads
  # for it. The floor this package states on it moves to `~> 0.3` with
  # 0.22.0, and 0.3.0 resolves: a datamodel entry whose `type` names a
  # declaration now contributes that declaration's fields as declared
  # paths beneath its own, a `one_of` on a declaration field is a hint
  # that never breaks a read, and the required-to-optional row becomes
  # breaking. This app's datamodel documents declare no such row, and
  # `StatifierExamples.Charts.TypedEnvironmentTest` is what says so.
  #
  # The default arm moves to the 0.22 line, and it is a Hex requirement
  # again: the two interim git pins it carried while 0.22.0 was
  # unpublished - `se-dh0`'s and the forward move `se-cqr` made on it -
  # are retired by `se-gty`, and the `refute` in
  # `StatifierExamples.MixDepsTest` is what says neither came back.
  # `STATIFIER_BLOCKS_PATH` still wins over the requirement, so a local
  # checkout is unaffected either way.
  #
  # Both commits those pins bought are in the release, and both are
  # REQUIRED here. The first is the Run pane's `compile_options` assign
  # (`sb-hgjk`), because the editor page has to hand the pane the same
  # three compile options `StatifierExamples.Charts.Durable.compile/3`
  # passes - `terminate: true`, the known invoke types and the datamodel -
  # or the pane reads its marks off a differently compiled chart than the
  # one the execution ran on. The second is `sb-hxs5`: `core.invoke` classes
  # its `error` outcome as a failure like `core.map` and `core.subchart` do, and
  # an unhandled failure-classed completion is carried to the document's
  # top-level `<final>`, which is what stamps the reserved donedata param -
  # `statifier_persistence:run_status` at this release,
  # `statifier_persistence:execution_status` from 0.28.0 - on the chunk chart's
  # error final. That is what let `se-cqr` delete the host-side translation
  # `StatifierExamples.Charts.Durable` used to do instead.
  #
  # 0.22.0 is a minor with notes, and the notes reach this app in one
  # place only. Compiled bytes move for a document containing a
  # `core.invoke`, `core.map` or `core.subchart` with an empty failure
  # slot, for one with a failure-classed outcome left unhandled below its
  # root under `terminate: true` or `child_use: true`, and for one
  # containing a host type built on `StatifierBlocks.InvokeStep` - each of
  # those is a new chart revision. The chunk chart is the third case and
  # asked for it. Beside the failure seam, `core.on_event` takes an
  # optional `payload` declaration and `core.map`'s `collect` accepts any
  # datamodel path rather than only a bare identifier; both are additive,
  # and this app's documents declare neither.
  #
  # The default arm moves to the 0.23 line, and it is a Hex requirement
  # again: the interim git pin `se-obu` took while 0.23.0 was unpublished
  # is retired by `se-yag`, and the `refute` in
  # `StatifierExamples.MixDepsTest` is what says it did not come back.
  # `STATIFIER_BLOCKS_PATH` still wins over the requirement, so a local
  # checkout is unaffected either way.
  #
  # That pin bought the two behaviours this app's editor suite is here to
  # hold, neither of them reachable from 0.22.0, and 0.23.0 carries both:
  #
  #   * `sb-1c7g` builds the insert probe from `palette_entry/0`'s
  #     `default_config` rather than from `config_schema/1`'s `default:`
  #     values alone. A `{:path, _}` field defaulting to `""` names no
  #     path, so before this a block whose read is declared on that field
  #     asked nothing of any slot and every gap accepted it - the
  #     drop-time refusal ADR-0011 promises never fired for exactly the
  #     blocks whose reads are worth checking.
  #   * `sb-c9b6` carries BOTH the config and the structure stages'
  #     findings in one refusal: the structure stage runs past a
  #     config-stage error over what it can still resolve, so a config
  #     error on one block no longer hides another block's assignability
  #     finding.
  #
  # Beside them the release carries `sb-w08l` (`config_key` on the
  # `type_mismatch` finding, which is what names the field a refused read
  # was declared on), `sb-8mki` (a `{:path, opts}` field declared with no
  # `default:` is refused at declaration) and `sb-ym2w` (the armed palette
  # is filtered by what will land). None of those three changes anything
  # this app declares: every path field it ships states a `default:`, and
  # the palette filter is the same predicate the drop already used.
  #
  # 0.23.0 is a minor with notes, and what came beside the pinned pair is
  # additive here. `BlockType`'s field-type set gains `{:type_expr, opts}`
  # and `core.map`'s `collect_type` and `core.on_event`'s `payload` are
  # the first two fields to take it; this app declares no block type and
  # spells neither field. The typed environment now SEEDS the declared
  # path types the datamodel document carries, so a read at a declared
  # path meets the declared type rather than an advisory - the one note
  # that could refuse a document this app stores, and
  # `StatifierExamples.Charts.TypedEnvironmentTest` is what says none of
  # its documents leans on the looser reading. Compiled bytes move only
  # for a `child_use: true` compile whose ROOT block type declares a
  # `donedata_type/1`; no type this app compiles under declares one. The
  # other note - a host compiling with `terminate:`, `child_use:`,
  # `known_invoke_types:` or `datamodel:` must hand the editor its own
  # `compile_options` - is already how the editor page is wired, since
  # `sb-hgjk`. The `statifier_datamodel` floor moves to `~> 0.4` with the
  # release, and 0.4.0 resolves; this app still names that package
  # nowhere.
  #
  # The default arm moves to the 0.24 line, and it is a Hex requirement
  # again: the interim git pin `se-1cl` took while the Plan view's three
  # seams were unpublished is retired by `se-298`, and the `refute` in
  # `StatifierExamples.MixDepsTest` is what says it did not come back.
  # `STATIFIER_BLOCKS_PATH` still wins over the requirement, so a local
  # checkout is unaffected either way. The ledger entry
  # `se-1cl-statifier_blocks-sb-21gm+sb-w37s+sb-zjyv` is what carried the
  # pin until here.
  #
  # That pin bought the three seams the Plan view is built over, none of
  # them reachable from 0.23.0, and 0.24.0 carries all three:
  #
  #   * `sb-21gm` puts `hidden?` and `readonly?` on `ViewModel.Field`,
  #     which is how a second view drops the fields the package editor
  #     draws but a plain list has no room for.
  #   * `sb-w37s` adds the optional `sentence/1` block-type callback and
  #     the pure `ViewModel.outline/1`, which is the whole rendering
  #     input: a pre-order `{node, depth, kind}` walk with no editor
  #     state in it.
  #   * `sb-zjyv` makes `Palette.new_block/2` public, so a host inserts
  #     the same block the package editor's drop does rather than
  #     assembling one by hand.
  #
  # Beside them the pinned commit already carried `sb-gsg9`, `sb-vjjl`,
  # `sb-mt61` and `sb-m9eq`; none of the four is named here. What the
  # release adds ON TOP of the pinned commit is one change: the editor's
  # optional `profile` assign and its read-only mount (`sb-2bmk`), which
  # names which drawer tabs, inspector tabs, palette groups and toolbar
  # chips a mount draws. This app passes no `profile`, and a mount that
  # names none renders exactly what it rendered before - there is no
  # arrangement of the map, `%{}` included, that removes a surface a host
  # did not name - so the editor page draws what it drew on the pin.
  #
  # 0.24.0 is a minor and no compiled chart bytes move. Two of its notes
  # can refuse what 0.23.0 accepted, and both were already inside the
  # pinned commit this app has been running on: a config field declared
  # with no `default:` key is refused at compile whatever its field type,
  # where before only a `{:path, opts}` field was - and this app declares
  # no block type, so it spells no field declaration at all; and the
  # typed environment now puts an entry at every member beneath a record,
  # shape or inline-shape write, so a nested read that used to meet the
  # nothing-is-known advisory is checked against the written type, with
  # `StatifierExamples.Charts.TypedEnvironmentTest` saying none of this
  # app's documents leans on the looser reading.
  #
  # The default arm moves to the 0.25 line, and it is a Hex requirement
  # again: the interim git pin `se-2ox` took while the composite seams
  # were unpublished, and `se-avi` advanced, is retired by `se-k6q`, and
  # the `refute` in `StatifierExamples.MixDepsTest` is what says it did
  # not come back. `STATIFIER_BLOCKS_PATH` still wins over the
  # requirement, so a local checkout is unaffected either way. The ledger
  # entry `se-2ox-statifier_blocks-sb-xio9+sb-qxyh+sb-hgxl` is what
  # carried the pin until here, and it resolves with this arm.
  #
  # That pin bought six seams, none of them reachable from 0.24.0, and
  # 0.25.0 carries all six:
  #
  #   * `sb-xio9` adds the `use StatifierBlocks.Composite` declaration
  #     macro - params plus a pure `subtree/1` - and the
  #     `Composite.expand/2` that is the one expansion function every
  #     reader of "what does this composite stand for" goes through.
  #   * `sb-qxyh` makes the compiler splice that expansion in at Resolve
  #     and re-anchor a finding raised inside it against the composite
  #     block.
  #   * `sb-hgxl` adds the editor's Expand control, which commits the same
  #     expansion into the document.
  #   * `sb-0buo` promotes the reading half the Plan view stopped keeping
  #     its own copies of - `ViewModel.find_node/2`, `parent_of/2`,
  #     `positions/1`, `sentence/1`, `shown_fields/1`, `fields_for/2`,
  #     `overlay_draft/2`, `drafted_field/2`, and
  #     `Document.committed_config/2` and `effective_config/2`.
  #   * `sb-mcs8` promotes the writing half - `StatifierBlocks.Edit.Session`
  #     with `commit/2`, `change_config/3`, `step/2`, `update_list/4` and
  #     `apply_gesture/2`, plus `Edit.Targets.accepted_types/4` and
  #     `Assignability.context/1` for the fit filter.
  #   * `sb-gbxt` makes `selected_id` a host-written input assign on the
  #     editor component.
  #
  # What the release adds ON TOP of the pinned commit is one change:
  # `sb-5xqr`'s stateful data composite - `Palette.types` admitting a
  # `{module, state}` entry beside a bare module, the one `Palette.call/4`
  # seam every census site goes through, and
  # `StatifierBlocks.Composite.Data`. It is additive here: this app calls
  # `Palette.call/4` nowhere and registers no stateful entry - every
  # registration goes through `StatifierExamples.Charts.registrations/0`,
  # which flat-maps three `block_types/0` maps of bare modules, so
  # `Palette.fetch/2` answers a bare module at the one site that reads
  # one (`StatifierExamplesWeb.PlanLive`'s `draft_findings/3`, which then
  # calls `validate_config/1` on it). 0.25.0 is a minor and no compiled
  # chart bytes move.
  #
  # The default arm moves to the 0.26 line, and it is a Hex requirement
  # again: the interim git pin `se-gx4` took while the Collapse seams were
  # unpublished, and `se-6jn` and `se-1q8` advanced, is retired by
  # `se-c9l`, and the `refute` in `StatifierExamples.MixDepsTest` is what
  # says it did not come back. `STATIFIER_BLOCKS_PATH` still wins over the
  # requirement, so a local checkout is unaffected either way. The ledger
  # entry `se-gx4-statifier_blocks-sb-uzly` is what carried the pin across
  # all three advances, and it resolves with this arm.
  #
  # That pin bought four seams, none of them reachable from 0.25.0, and
  # 0.26.0 carries all four - the pinned commit is an ancestor of
  # `v0.26.0` (`f9b62c5`):
  #
  #   * `sb-uzly` adds `StatifierBlocks.Composite.Collapse` - `propose/3`,
  #     the pure proposer that reads a selection back as the
  #     `Composite.Data` declaration standing for it, and `replacement/4`,
  #     the compound a host commits itself - and the editor's "Save as a
  #     step" gesture with the `on_collapse` callback this app's editor
  #     page passes.
  #   * `sb-8fa8` keeps a refused `Edit.Session.change_config/3`'s
  #     per-field findings in the session's `draft_findings` and routes
  #     them with `ViewModel.overlay_findings/2`, which is what let the
  #     Plan view's `route_findings/3` and `draft_findings/3` go.
  #   * `sb-6xkf` adds the three transparent-container readers
  #     `ViewModel.transparent?/2`, `effective_parent/3` and
  #     `end_of_list_target/3`, with `ViewModel.core_containers/0` as the
  #     documented default type list. This app draws no container through,
  #     so it adopts none of the three - they are held here by a test that
  #     they agree with the page's own positions map.
  #   * `sb-q183` adds pass-through slots on a composite, for the module
  #     kind and the data kind alike - `Composite.pass_through/2`,
  #     `mapping_errors/2`, the splice in `expand/2`, the
  #     declaration-level `"slots"` key on `Composite.Data`, and the
  #     environment walk descending at the mapped inner position.
  #     `StatifierExamples.Signup.GuardedSection` is the reference
  #     composite written over them.
  #
  # What the release adds ON TOP of the pinned commit is nine commits, and
  # none of them reaches this app's own code:
  # `Edit.Targets.accepted_recipes/4` and `recipe_inserts/4`, the
  # declarative `"migrations"` chain on a data declaration, the profile's
  # honoured `palette_groups` order, an Expand that refuses a broken
  # declaration, a read-only mount that draws no gap `"+"`, a `debounce`
  # assign on the editor mount, four moduledoc corrections and the
  # campaign's record flips. This app names none of those functions,
  # passes no `profile` and no `debounce`, declares no `"migrations"` key,
  # and mounts the editor read-write, so every one of them is additive
  # here.
  #
  # Two things answer differently from 0.25.0 for a host that does
  # nothing, and neither reaches this app. `Palette.new/2` now runs the
  # duplicate-`order` refusal `from_modules/2` already ran, and this app
  # builds its palette through `from_modules/2`
  # (`StatifierExamples.Charts.palette/0`). And a composite's `slots/1`
  # answers its declared pass-through slots rather than always `[]`, which
  # is the seam `GuardedSection` was already written over on the pin.
  # 0.26.0 is a minor and no compiled chart bytes move.
  #
  # `se-7p1`: the arm is a GIT PIN again, and the ledger entry
  # `se-7p1-statifier_blocks-sb-ykkl` is what carries it. What it buys is
  # `sb-ykkl`: `StatifierBlocks.Editor.ConfigForm.config_form/1` promoted to
  # a call a host composes - an `event` attr naming what the form posts
  # under, an omittable `target`, and the hidden `block-id` input the form
  # posts so a host reads the block out of its own params.
  # `StatifierExamplesWeb.PlanLive` draws its field surface through it and
  # has deleted the read-only/editable pair it wrote around
  # `Editor.Field.field/1`, which is the one fragment the README's
  # measurement still named as the thing every embedder writes identically.
  # None of it is reachable from 0.26.0.
  #
  # A pin is exact where a Hex requirement is a range, and `mix.lock`
  # recording the same commit is what proves the tree is on the code the pin
  # names rather than on whatever `main` has become since;
  # `StatifierExamples.MixDepsTest` asserts both halves.
  # `STATIFIER_BLOCKS_PATH` still wins over the pin, so a local checkout is
  # unaffected either way.
  #
  # `se-t73` ADVANCES the same pin - the same ledger entry, not a second one -
  # to `6fa6a2a6d437521cfe3f8dda2b8eb31e268ead3e`, the
  # `main` commit carrying both card-face beads. `sb-hwlr` raised the summary
  # chip cap to 32, draws an over-cap chip clipped with an ellipsis instead of
  # dropping it, keeps the presentation-cap finding in the drawer's Findings
  # tab rather than on the card face, and makes a face finding a child of the
  # card that owns it. `sb-59rt` withholds the "Save as a step" control and
  # the tray it opens when a mount passes no `on_collapse`, and reserves the
  # control strip beside the title as a grid column so the title wraps beside
  # it and nothing truncates. This app mounts the editor with `on_collapse`
  # (`StatifierExamplesWeb.EditorLive`) and the Plan view without it, so it
  # exercises both halves of the withholding rule; neither bead changes an
  # API this app calls.
  #
  # `se-9nn`: 0.27.0 is published, so the arm is a Hex requirement again -
  # `~> 0.27` - and the ledger entry `se-7p1-statifier_blocks-sb-ykkl`
  # resolves here. Both commits the pin named, `6d54afe` and `6fa6a2a`, are
  # ancestors of `v0.27.0` (`4c63b1a`), so nothing the pin was taken or
  # advanced for is missing from the release: `config_form/1`'s promotion,
  # the chip cap of 32 with its ellipsis, the withheld Save gesture and the
  # reserved control strip are all in it.
  #
  # 0.27.0 is a minor with two breaking changes, and this app is already
  # written over both because the pin carried them. `Composite.expand/2`
  # answers `{:ok, {blocks, params}} | {:error, reason}` and no longer
  # raises, with `expand!/2` the raising spelling the compiler's Resolve and
  # the editor call; this app's thirteen call sites destructure the tuple as
  # of `se-7p1`. And a group's two interrupt transitions and the `<raise>`
  # of the interrupt pair inside its rail carry the group's own emitted
  # state id, so the compiled chart of any document holding an interruptible
  # group moved - `StatifierExamples.CardAuth.AuthorizeWithDeadline` builds
  # such a group, and its charts moved at the pin rather than here. The
  # authored spelling and the pair a host block type raises are unchanged.
  #
  # What the release adds ON TOP of the advanced pin is seventeen commits,
  # and one of them reaches this app's own tests:
  # `Composite.Collapse.replacement/4` gives the composite it inserts the
  # collapsed arrangement's own block id rather than a minted UXID, so the
  # id `StatifierExamples.CollapseWalkTest` substitutes in its round trip is
  # `blk_gs_step_call` rather than whatever the millisecond produced, and
  # that case asserts it now. The rest are additive here: a data composite
  # drawing summary chips, an edit gate refusing a non-arm type expression,
  # a malformed findings answer named by type, a read-only mount marking an
  # empty arm and refusing Expand, an expansion compiled at each member
  # type's current version, a param collision blamed on the first param
  # declared, a refused gesture drawn under the editor's toolbar, an unknown
  # `use` option refused, the `expression_component` seam handed the host's
  # own candidates and the field's debounce, a caller able to refuse an
  # untyped read, and a minted writer named by the composite that placed it.
  # This app overrides no `expression_component`, mounts the editor
  # read-write, and passes `use StatifierBlocks.Composite` no option it did
  # not already pass.
  # `se-20j`: the floor moves to `~> 0.28`, which is PUBLISHED, so this
  # arm stays a Hex requirement and takes no git pin and no ledger entry.
  # 0.28.0 carries two changes this app reads. The compiled chart of a
  # document whose final is failure-classed now emits the
  # `statifier_persistence:execution_status` `<donedata>` param rather
  # than the old key - `statifier_persistence` at the pin above reads
  # both for one release, so a chart compiled by either version is
  # persisted the same way. And a capture pair whose source is absent
  # from `_event.data` now leaves its destination UNWRITTEN rather than
  # writing `:undefined` into it (sb-ADR-0002's capture Note, N2), which
  # is what `StatifierExamples.Signup.JourneyTest` asserts by absence.
  #
  # Ruled by the operator, 2026-09-14: the floor moves to `~> 0.30.0`, which is
  # PUBLISHED, so this arm stays a Hex requirement and takes no git pin and
  # no ledger entry. The `.0` form is the one the package's own README
  # recommends for its install snippet. What 0.30.0 carries that this app
  # reads is sb `ADR-0002`'s `C6` and `C7`: a composite that declares
  # `outcomes` compiles to a state of its own with one `<final>` per
  # declared name, and the enclosing body routes its completion through a
  # derived `on_<name>` slot. This app's `myapp.screen` declares no
  # `outcomes`, so nothing it compiles today moves - the composite still
  # answers the single derived `done` its expansion root gives it, which is
  # what `StatifierExamples.Signup.ScreenTest` asserts and what the screen's
  # own moduledoc records. Beside those, 0.30.0 refuses a `core.on_event`
  # `capture` literal carrying a raw control character and refuses a
  # pass-through slot named after a declared outcome; this app authors
  # neither. Moving this floor also moves `predicator` in `mix.lock` from
  # 9.4.0 to 9.4.1, because 0.30.0 inherits 0.29.0's `~> 9.4.1`
  # requirement - this app pins no `predicator` of its own.
  #
  # 2026-09-18: the floor moves to `~> 0.32.0`, which is PUBLISHED, so this
  # arm stays a Hex requirement and takes no git pin and no ledger entry.
  # What 0.31.0 and 0.32.0 carry that this app reads is sb `ADR-0002`'s
  # `C8` and `C9`. `C8` (0.31.0) lets a `core.on_event` handler name the
  # outcome it finishes with under `finish_as`; `C9` (0.32.0) lets a
  # composite answer `declared_outcomes/1` from each block's own config.
  # `myapp.screen` now does both, so each screen block declares its own
  # buttons' outcomes and `timed_out`, compiles to a state of its own, and
  # opens one `on_<name>` slot per name - which is what lets the signup
  # Path hold a real back edge. The one breaking change, the arity of
  # `Composite.unraisable_outcomes`, reaches nothing here: this app does
  # not call it. The dependency update also took `phoenix_live_view` from
  # 1.2.11 to 1.2.12 in `mix.lock`, which the floor does not require: both
  # 0.30.0 and 0.32.0 ask for `~> 1.0` (optional), this app pins
  # `~> 1.2.0`, and 1.2.11 satisfies all three.
  #
  # 2026-09-22: the floor moves to `~> 0.33.0`, which is PUBLISHED, so this
  # arm stays a Hex requirement and takes no git pin and no ledger entry.
  # 0.33.0 is REQUIRED rather than tidy: it carries
  # `StatifierBlocks.Publish.findings/3` and `StatifierBlocks.Graph.check/2`,
  # the first and last stages of `StatifierExamples.Publish.check/2`, and the
  # `interface` field on the compiled artifact the second reads.
  #
  # 2026-09-24: the floor moves to `~> 0.35.0` with se-1tro, published, so
  # the arm stays a Hex requirement. statifier_blocks' host upgrade page
  # says NONE for 0.34.0, and 0.35.0 adds `StatifierBlocks.Plan.expressible/3`
  # and `expressible?/3`, which the first-workflow task calls against the
  # palette before it publishes; nothing else in the release reaches here.
  #
  # 2026-09-27: the floor moves to `~> 0.36.0`, published, so the arm stays
  # a Hex requirement. 0.36.0 ships the block document's JSON Schema, which
  # the suite validates every shipped block document against, and
  # `StatifierBlocks.Describe`, which the suite uses to outline the library
  # loan and patron registration. The release's one visible change is the
  # card line of `core.sequence`, `core.group` and `core.await`, which now
  # reads as a sentence rather than as the label; the view-model and Plan
  # map pins here carry the new lines.
  #
  # 2026-09-28: the floor moves to `~> 0.37.0`, published, so the arm stays
  # a Hex requirement; `mix.lock` moves only its `statifier_blocks` line.
  # 0.37.0 is REQUIRED rather than tidy: the Plan map's captions and the
  # description region read each type's explanation from
  # `StatifierBlocks.BlockType.explain/1`, which 0.37.0 adds, and the map
  # draws the `:timer` edges `StatifierBlocks.Describe` answers from it.
  # The release's one visible change is the card line of a `core.send`
  # with a delay, which now names the delay ("In 7 days, send ..."); the
  # pins here carry the new lines.
  #
  # 2026-09-28: the floor moves to `~> 0.38.0`, published, so the arm stays
  # a Hex requirement. 0.38.0 makes a block type's declared field types
  # bind: a config its declared field types refuse is refused before
  # `validate_config/1`, at compile, at the edit gate and in the view model.
  # The suite runs the package's pre-flight
  # (`StatifierBlocks.Palette.preflight/1` and `/2`) over every palette this
  # app mounts and every shipped block document, and validates each of
  # those documents against `StatifierBlocks.Schema.for_palette/1`; both
  # answer clean, so no type or fixture here changed. The dependency update
  # also took `phoenix` from 1.8.14 to 1.8.15 in `mix.lock`, which no floor
  # here requires.
  #
  # 2026-09-28: the floor moves to `~> 0.39.0`, published, so the arm stays
  # a Hex requirement; `mix.lock` moves only its `statifier_blocks` line.
  # 0.39.0 is REQUIRED rather than tidy: it ships the Map -
  # `StatifierBlocks.Map`, `StatifierBlocks.Map.Info`,
  # `StatifierBlocks.Editor.MapRegions` and the `StatifierBlocksMap` hook
  # with elkjs vendored beside it - which the Plan page now mounts in place
  # of its own.
  #
  # 2026-09-29: the floor moves to `~> 0.40.0`, published, so the arm stays
  # a Hex requirement; `mix.lock` moves only its `statifier_blocks` line.
  # 0.40.0 is REQUIRED rather than tidy: its description region announces
  # a selection only, and a hover over the map shows in an `aria-hidden`
  # layer beside the live region, which `description_region/1` renders and
  # `map_region/1` names in `data-info-hover`. The Plan page mounts both,
  # so it takes the rule without re-implementing it. The release's other
  # additions ask nothing of this app: the editor page gets the editor's
  # own description region and the inspector's Note field from the
  # package, the region's new `label` and `map` attrs default to what it
  # rendered before, and the `{:update_note, id, note}` edit needs no
  # handling here because no host code matches every member of the edit
  # union.
  #
  # 2026-09-29: the floor moves to `~> 0.41.0`, published, so the arm stays
  # a Hex requirement; `mix.lock` moves only its `statifier_blocks` line.
  # 0.41.0 changes what `StatifierBlocks.Describe.render/2` answers: an
  # edge line names a container by a noun ("the steps", "the group", "the
  # branch") rather than by its sentence, and sets a delayed send's
  # sentence in double quotation marks; the outline pins here carry the
  # new lines. The Map's other changes (the straight path through a group
  # whose body holds a container, the clock on a timed wait, the
  # how-to-read paragraph) ask nothing of this app, and the hook's new
  # console warning cannot fire here: the Plan page mounts `map_region/1`,
  # which renders the `data-map-canvas` child the hook draws into.
  #
  # 2026-10-08: the floor moves to `~> 0.42.1`, published, so the arm stays
  # a Hex requirement. 0.42.0 is a minor: `map_region/1` no longer stamps
  # `data-info-region` on the map's element, which the hook has not read
  # since 0.40.0, so the Plan page's hook test now says the attribute is
  # absent while the hover and the store keep their own attributes; the
  # editor stores a browser's CRLF note line breaks as LF; and a host's
  # `:phrase` words reword an event name only in event position, which
  # the Plan page's phrased boxes still read. Its fixes (a stored
  # note-free block, a composite that cannot expand, the host's `class` on
  # the hover layer) ask nothing of this app. 0.42.1 changes documentation
  # only.
  #
  # 2026-10-10: the floor moves to `~> 0.43.0`, published, so the arm stays
  # a Hex requirement; `~> 0.42.1` does not admit 0.43, so the requirement
  # is the move. 0.43.0 is a minor that changes what the Map draws and
  # says: the start dot comes first and carries the word Start, every end
  # mark carries End, the start caption reads "Starts when the system is
  # told to", a group deeper in the tail gains its abandon end, a legend
  # sits beside the drawing, and the drafts shelf moves into a drawer. The
  # idle description gains a "Finishes with" fact and a last "Legend"
  # fact, and its paragraph on how to read the map is shorter. The Plan
  # page mounts `description_region/1` and `map_region/1`, so it takes
  # every one of those from the package; its tests and the README's
  # account of the map read the new words. 0.43.0 also gives a
  # `{:list, {:path, _}}` field's rows what a single path field gets:
  # the editor offers the datamodel's paths for each row, and an
  # undeclared row draws the `:info` undeclared-path advisory, never a
  # refusal. `StatifierExamples.TypedSendStep`'s "Send along" field is
  # such a field, so its rows now get both; every row the card
  # application document carries names a declared root, so its
  # publish-time checks pass as before. The release's other changes (a
  # blank timer event reads "its event", the hook's first-layout
  # fallback) ask nothing of this app.
  #
  # 2026-11-20: the floor moves to `~> 0.46.0`, published, so the arm stays
  # a Hex requirement; `~> 0.43.0` does not admit it, so the requirement
  # is the move, through 0.44.0 and 0.45.0. 0.44.0 adds `core.await`'s
  # `capture` and the editor's `advisories` assign, answers an undeclared
  # datamodel path at `:error` from `Publish.findings/3` in a document
  # that declares its own roots, rewords the Map's reading paragraph and
  # abandon end, and renders a host's `class` on the read-only config form,
  # which the Plan page's read-only panel now carries beside the package's
  # own. 0.45.0 adds `core.await`'s `timeout_capture` and a composite's
  # `subtree/2`. 0.46.0 adds Back: the optional `returnable?/1` callback,
  # the trail and the reserved back event, `core.checkpoint` (placed last
  # in the palette's "Structure" group, after the `deadline` recipe), the
  # `chart_from` key on `core.subchart` and `Runtime.Back.offered?/3`. No
  # block type here declares `returnable?/1`, so every document this app
  # ships compiles to the same bytes it did on 0.43.0.
  defp statifier_blocks_dep do
    case System.get_env("STATIFIER_BLOCKS_PATH") do
      path when is_binary(path) and path != "" ->
        {:statifier_blocks, path: path}

      _ ->
        {:statifier_blocks, "~> 0.46.0"}
    end
  end

  # The authoring/observing package, and the one dependency whose
  # `assets/js` this app's bundle check exists to look at. Setting
  # `STATIFIER_UI_REF` to a git ref takes it from the statifier-ui
  # repository at that ref instead of from Hex, which is what the CI
  # bundle job's second matrix leg does: the Hex leg bundles the last
  # published release, the git leg bundles that repository's `main`, so
  # a bundler break lands on a statifier-ui merge rather than on its
  # next release. The override is the environment's alone - nothing is
  # pinned here, and `mix.lock` is committed at the Hex resolution - and
  # `override: true` is what lets it win over `statifier_blocks`'
  # optional `~> 0.9` requirement on the same package.
  #
  # The git arm's second line runs 86 columns and keeps its width
  # (se-br5, 2026-09-14): the formatter's `line_length` is 98 and it
  # rejoins any manual split of this tuple, so 80 columns here and a
  # clean `mix format --check-formatted` cannot both hold.
  defp statifier_ui_dep do
    case System.get_env("STATIFIER_UI_REF") do
      ref when is_binary(ref) and ref != "" ->
        {:statifier_ui,
         git: "https://github.com/riddler/statifier-ui.git", ref: ref, override: true}

      _ ->
        {:statifier_ui, "~> 0.10"}
    end
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup
  # tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "ecto.setup", "assets.setup", "assets.build"],
      "ecto.setup": ["ecto.create --quiet", "ecto.migrate --quiet"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "test"],
      "assets.setup": [
        "tailwind.install --if-missing",
        "esbuild.install --if-missing"
      ],
      "assets.build": [
        "compile",
        "tailwind statifier_examples",
        "esbuild statifier_examples"
      ],
      # The JavaScript half of assets.build, self-contained enough for CI to
      # run as one command. It is esbuild only on purpose: what CI is here to
      # catch is a dependency's assets/js that no longer bundles - a syntax
      # error or a bad import in statifier_ui or statifier_blocks - and the
      # Tailwind pass cannot fail for that reason. Skipping it also skips
      # downloading a second standalone binary and building the CSS, which is
      # what keeps this check cheap enough to run on every pull request.
      # `compile` stays: the bundle resolves colocated hooks out of
      # Mix.Project.build_path(), which exists only once the app has compiled.
      "assets.bundle": [
        "esbuild.install --if-missing",
        "compile",
        "esbuild statifier_examples"
      ],
      "assets.deploy": [
        "tailwind statifier_examples --minify",
        "esbuild statifier_examples --minify",
        "phx.digest"
      ],
      precommit: [
        "compile --warnings-as-errors",
        "deps.unlock --unused",
        "format",
        "test"
      ]
    ]
  end
end
