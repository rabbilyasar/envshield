# EnvShield Roadmap

EnvShield's job: every service and every deploy gets the configuration it
needs, and you find out before something breaks. It does that from one
committed contract, `env.schema.toml`, checked against your code, your local
files and your deployment manifests. Development and deployment are where it
leads; onboarding works with the secret tool your team already uses.

This page describes direction, not a schedule. Items under **Now** are
released (v4.9.1) and in real use today; v5 changes several of them, as
listed in [docs/migration-v5.md](docs/migration-v5.md). **v5** is the release in progress, in the
order it is being built. Items under **After v5** are directions we
intend to pursue, but not on committed dates — sequencing can shift based
on what we learn from real usage. Items under **Exploring** depend on
actual user demand showing up before we'd build them at all. For the exact
history of what shipped in which release, see [CHANGELOG.md](CHANGELOG.md).

---

## Now

What you can already do with EnvShield:

- **Define a configuration contract** (`env.schema.toml`) — types,
  descriptions, defaults, conditional requirements (`requiredIf`), and
  per-field secret classification, in plain committed TOML.
- **Build that contract from a real project** (`init`, `import`) — from an
  existing `.env`, a Python config module, or a deployment manifest,
  instead of writing one from scratch.
- **Validate configuration against the contract** (`check`, `doctor`,
  `setup`) — for a local file, and for Docker Compose or Kubernetes
  deployment manifests. `check` also reports code that reads a variable
  the contract doesn't declare, and `check --process-env` counts variables
  set in the shell. `check --json` includes a versioned, value-free report
  per service.
- **Discover configuration usage in source code** (`undeclared`) — catch a
  variable your code just started reading that the contract doesn't know
  about yet. Python is AST-based; JavaScript/TypeScript is pattern-based.
  `undeclared --sarif` annotates each finding on its file and line in GitHub
  Code Scanning or any other SARIF consumer.
- **Review how the contract itself changes** (`schema diff`) — compare two
  git revisions and classify what changed (breaking, security-sensitive,
  informational), so a configuration change is reviewable like any other
  code change.
- **Generate typed configuration code from the contract** (`generate`) — a
  Python (`pydantic-settings`) or TypeScript (`zod`) module, once the
  contract exists.
- **Catch a hardcoded secret before it's committed** (`scan`, git hooks) —
  a supporting safety check alongside the contract, not the product's main
  job.
- **Run this across a monorepo** — one schema shared by several services,
  with each variable scoped to the services that use it (`services = [...]`),
  or one schema per service composed via `extends`. Every command is
  service-aware, and registered Compose files map each container to its
  service.

---

## v5 — in progress

v5 makes EnvShield trustworthy on real projects and gives it one clear job:
**every service and every deploy gets the configuration it needs, and you
find out before something breaks.** It was shaped by running v4.8.0 on nine
real repositories (2026-10-14), which showed both what works (real drift
caught in production code) and what doesn't yet (first-run setup, CI output,
multi-container deployments, per-environment requirements).

The steps below are built in this order and merged as they finish. Two
early releases ship before v5.0.0, because they don't break anything: a
security patch (v4.8.1) and the cleaned-up command list with the new docs
(v4.9.0). Everything else ships in v5.0.0. Each step links to its tracking
issue.

1. **Secret-safety fix first** — no command ever prints a line of your
   source code because Python warned while parsing it. Today a warning can
   echo a hardcoded secret past `scan`'s redaction. **Released alone as
   v4.8.1.**
   ([#47](https://github.com/rabbilyasar/envshield/issues/47))
2. **A shorter command list and the public story** — duplicate commands
   (`install-hook`, `uninstall`) keep working but are deprecated and hidden,
   and `--help` groups commands by stage, and the README, website and docs
   are rewritten around the story above, with a recorded demo. **Released
   together as v4.9.0.**
   ([#50](https://github.com/rabbilyasar/envshield/issues/50),
   [#43](https://github.com/rabbilyasar/envshield/issues/43)) The v5
   decisions were recorded in the repository afterwards, on 2026-10-19, in
   [docs/architecture/v5-decisions.md](docs/architecture/v5-decisions.md)
   ([#14](https://github.com/rabbilyasar/envshield/issues/14)).
3. **Honest verdicts** — `check` reports one of five verdicts per variable
   and never calls a value valid unless it actually read and validated it.
   Values EnvShield can't see (a Kubernetes Secret, a Compose `${VAR}`)
   fail the gate unless you accept that specific reason explicitly with
   `--accept-unverified`. Every finding has one documented shape, the same
   in every command, and says what to do next and whether an agent or a
   person must do it (never a secret value).
   ([#15](https://github.com/rabbilyasar/envshield/issues/15),
   [#16](https://github.com/rabbilyasar/envshield/issues/16),
   [#17](https://github.com/rabbilyasar/envshield/issues/17))
4. **Environments** — a variable can be optional on a laptop and required
   in production (`requiredIn`, `--env`), and `schema diff`, `explain` and
   `generate` show which environment a requirement applies to.
   ([#23](https://github.com/rabbilyasar/envshield/issues/23),
   [#24](https://github.com/rabbilyasar/envshield/issues/24))
5. **Deploy-time check** — `check --runtime --env production` checks the
   environment it runs in, so a deploy that runs it as its last step before
   starting the application fails there, instead of at startup, when a
   required variable is missing.
   ([#25](https://github.com/rabbilyasar/envshield/issues/25))
6. **A smaller, consistent CLI** — overlapping commands folded into
   `check` (`undeclared` becomes `check --since`, `import` becomes
   `init --from`; outside the pre-commit hook `scan` keeps only secret
   detection), with the old forms kept working through v5; the same answer
   in a terminal and in CI; output that stays readable in CI logs; the
   pull request that adopts EnvShield doesn't fail its own check. One
   command checks a change and returns one finding list. Agent setup:
   `init` writes a short `AGENTS.md` section and the Claude Code/Codex hook
   that runs that command after each edit, and `envshield agent guide`
   tells an agent how to run the check and keep the schema up to date.
   ([#42](https://github.com/rabbilyasar/envshield/issues/42),
   [#45](https://github.com/rabbilyasar/envshield/issues/45),
   [#63](https://github.com/rabbilyasar/envshield/issues/63))
7. **One project contract** — one schema for the whole project by default,
   which `init` and the service commands add to. `init` builds the first
   contract from what the code actually reads, the manifests that deploy
   it and the services it finds, and never invents a requirement.
   ([#18](https://github.com/rabbilyasar/envshield/issues/18),
   [#19](https://github.com/rabbilyasar/envshield/issues/19),
   [#44](https://github.com/rabbilyasar/envshield/issues/44))
8. **Onboarding that works with your vault** — `setup` reports exactly what
   is ready, what needs access and what you must set yourself, never hangs
   without a terminal, and never overwrites a value without asking. It works
   with whatever secret manager the team uses (Bitwarden, 1Password, Doppler,
   Infisical, Vault, SOPS, ...): their own run command supplies the secrets
   and EnvShield checks them against the contract, never copying a value to
   disk ([design](docs/architecture/secret-managers.md)).
   ([#20](https://github.com/rabbilyasar/envshield/issues/20),
   [#21](https://github.com/rabbilyasar/envshield/issues/21),
   [#22](https://github.com/rabbilyasar/envshield/issues/22))
9. **Moving existing projects** — `schema merge` turns several schemas into
   one project contract and refuses any merge that would change a result.
   ([#26](https://github.com/rabbilyasar/envshield/issues/26))
10. **Verify and release** — an end-to-end lifecycle suite, a re-run of the
    real-repository trial, a GitHub Action and pre-commit hooks for one-line
    CI adoption, v5 documentation with a migration guide, then v5.0.0. (A
    beta with teams outside the project was dropped by the maintainer on
    2026-12-03.)
    ([#27](https://github.com/rabbilyasar/envshield/issues/27),
    [#46](https://github.com/rabbilyasar/envshield/issues/46),
    [#28](https://github.com/rabbilyasar/envshield/issues/28),
    [#29](https://github.com/rabbilyasar/envshield/issues/29))

**Plan phases.** The approved plan names seven implementation phases. The
steps above build them in this order (amendment A3; ROADMAP is the
authoritative order):

| Order | Plan phase | Issues | Depends on |
|---|---|---|---|
| 1 | Phase 1: trustworthy verdicts | #15, #16, #17 (done), #68 | V0-1 (#14, done) |
| 2 | Phase 4: environment-aware contracts | #23, #24 | Phase 1 |
| 3 | Phase 5: runtime verification | #25 | Phase 4 |
| 3a | Scanner fix: every skipped file is reported (BL-095, P1) | #77 | none |
| 4 | CLI consolidation (V0-2b, V6-2, V6-3) | #42, #45, #85 (done), #63 | Phase 1; #63 after #42 |
| 5 | Phase 2: one project contract | #18, #19, #44 | V0-1 (#14) |
| 6 | Phase 3: onboarding with your vault | #20, #21, #22 (done) | Phase 2 (soft) |
| 7 | Phase 6: migration | #26 | Phase 2 |
| 8 | Phase 7: acceptance, documentation, release | #27, #46, #28, #29 | all of the above |

**Order changed 2026-10-21** (maintainer decision, amending A3's order):
CLI consolidation and the agent recipe moved ahead of the one project
contract. Running EnvShield on the maintainer's own product repositories
showed that their agents can't yet follow the documented "run `check --json`
before a PR" loop: per-environment requirements (Phase 4) and one command
with a hook recipe (#42, #63) are what that loop needs first. The repos
deploy with scripts and env files rather than manifests, which also puts
the runtime check (Phase 5) ahead of more manifest work. `BL-201` records
the evidence.

Intermediate phases merge to `main` and aren't released alone; v5.0.0 ships
after Phase 7. Decisions behind each phase:
[docs/architecture/v5-decisions.md](docs/architecture/v5-decisions.md).

**For AI coding agents:** v5 positions EnvShield as the deterministic
configuration check in an agent's loop, and ships the setup that puts it
there (#63, decided 2026-10-26): after `init`, a project's coding agent
knows when to run the check, how to act on its findings, and how to
maintain the schema when its code needs a new variable. No MCP server is
planned for v5.

**Compatibility:** v5.0.0 is a major release. Verdicts, the gate, `setup`
behavior and the JSON report change; exit codes (0/1/2) don't. Existing
layouts (one schema per service, `extends`) keep working, and v5.0.0 ships
with a migration guide.

---

## After v5

Directions we intend to pursue after v5.0.0, roughly in this order. None
of them is scheduled.

1. **Configuration Graph & Impact Analysis** — connect the schema to where
   variables are actually used in source, which services depend on them,
   and what's affected when one changes.
2. **Deployment Integrity** — continue closing gaps in how EnvShield
   validates real deployment manifests (Docker Compose, Kubernetes) as
   they're found.
3. **CI / PR Integration beyond v5** — v4.7.2 shipped `undeclared --sarif`
   and v5 adds a GitHub Action and pre-commit hooks. A PR bot, hosted
   dashboard or GitHub API integration would come only from real demand.
4. **AI-agent interfaces** — a direct interface for agents (for example
   MCP), once the questions about what an agent may safely ask are
   answered.
5. **Product-Market Validation** — continue learning from real adoption:
   which capability creates the strongest "this is useful" moment, and what
   real users ask for next.

---

## Exploring

Ideas we're open to, but won't build until real usage demonstrates the
need. None of these exist in any form today, and none are committed
(except where an item says it moved into v5):

- **External secret providers** — moved out of Exploring into v5 (step 8),
  where provider support is being redesigned to work with what providers
  such as 1Password already offer. The boundary is permanent: **EnvShield
  owns the contract describing a secret; the provider owns the value.**
  EnvShield never stores, caches, logs or prints a secret value, and never
  sends one anywhere but the developer's own machine. Vault, AWS Secrets
  Manager and platform-native Kubernetes Secrets remain exploratory.
- **Deployment targets beyond Docker Compose and Kubernetes** — nothing
  specific is planned; we'd add one when real usage asks for it, held to
  the same accuracy bar as the two we already support.
- **Source-language discovery beyond Python and JavaScript/TypeScript** —
  more languages, only if they can be added without sacrificing accuracy.
- **Framework-aware configuration discovery within Python, beyond Flask's
  `current_app` (`BL-113`)** — Flask's `current_app.config[...]`/`.get(...)`
  reads (including the common `from flask import current_app as <alias>`
  import form) are now recognized by `discover_python_usages`, surfaced only
  through `explain` at "medium" confidence, and validated against two
  independent real Flask codebases before shipping (see `BACKLOG.md`'s
  `BL-113` entry for the full evidence and false-positive analysis). Still
  open, deliberately unimplemented, and not the same claim as the shipped
  Flask work: a locally constructed `Flask()`/subclass instance's own
  `app.config`/`self.config` reads (evidence found this catches almost no
  real reads on its own, once `current_app`-alias tracking exists), Django's
  `settings.X` (attribute access, not a call/subscript — structurally
  different, and still zero real-world evidence behind it, ever), and
  framework configuration *population* (Flask's `app.config.from_pyfile`/
  `from_object`/`from_envvar`, Django's settings-module loading) — a
  separate, harder, cross-file problem, not bundled into this direction.
  Any of these would need its own evidence-gathering pass before
  authorization, the same way the shipped Flask work did.
- **Team and organizational features** (shared visibility, drift
  monitoring, policy, audit history) and a **hosted offering** — only if
  real teams demonstrate they need them. The CLI itself stays open source
  regardless of what happens here.
- **Optional runtime attestation** — a possible future signal from an
  already-running process confirming which resolved contract version it
  actually started with, purely as an observation layer. Everything
  EnvShield validates today is a repository artifact (schema, source,
  deployment manifests) — never the state of a running process, which is a
  real, currently open gap this direction would address, not a settled
  non-goal. Unexplored, not designed, and not committed: no attestation
  mechanism, SDK, or wrapper exists today. The boundary is permanent,
  matching the external-secret-provider boundary above: this must never
  become a runtime config resolver, injector, proxy, secret store, or a
  dependency any EnvShield-managed application needs at runtime to
  function.

---

## What We're Deliberately Not Building

A few boundaries that aren't going to move, regardless of what else changes
above:

- **Not a secret vault or secrets manager.** EnvShield does not store,
  retrieve, or rotate secret values — not today, and not as part of the
  external-provider direction above. If you need one of those, use
  1Password, HashiCorp Vault, AWS Secrets Manager, Infisical, or Doppler —
  EnvShield is a natural complement to any of them, not a replacement.
- **Not trying to out-detect dedicated secret-scanning tools.** GitHub
  Secret Scanning, Gitleaks, and GitGuardian specialize in detection
  breadth and depth. EnvShield's built-in `scan` is a supporting safety
  check alongside the configuration contract — not a competing product.
- **Not a generic `.env` editor, and not a generic AI chatbot for
  configuration.**
- **Not trying to replace typed config libraries** (`pydantic-settings`,
  `zod`, `t3-env`, `envalid`, and similar) inside a single language and
  framework — those already solve that problem well. EnvShield's schema is
  valuable specifically because it also drives validation, discovery, and
  review across languages, services, and environments — not as a
  standalone typed-loader replacement.

---

Have a use case that doesn't fit anywhere above, or a direction you'd like
to see prioritized differently? Open a
[discussion](https://github.com/rabbilyasar/envshield/discussions) or an
[issue](https://github.com/rabbilyasar/envshield/issues) — real usage is
exactly what moves an item from Exploring to After v5.
