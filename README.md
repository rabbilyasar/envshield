# EnvShield

**Every service and every deploy gets the configuration it needs, and you find out before something breaks.**

[Website](https://www.envshield.dev) · [Documentation](https://docs.envshield.dev) · [GitHub](https://github.com/rabbilyasar/envshield) · [PyPI](https://pypi.org/project/envshield/)

## The problem

An application's configuration is described in many places at once: the code that reads each variable, a `.env.example`, each developer's `.env`, a secret manager, a Docker Compose file, a Kubernetes manifest, a hosting platform's settings page, and people's memory. Nothing keeps them in step, so they drift apart, and the drift is found only when something breaks.

Coding agents have made this worse. Code is now written faster than anyone reads it, and a new `os.environ["X"]` or `process.env.X` is one line in a large diff. This is how it goes wrong today, with no EnvShield anywhere:

![A coding agent is asked to add Stripe webhook support. Its diff adds one line to api/app.py, STRIPE_WEBHOOK_SECRET = os.environ["STRIPE_WEBHOOK_SECRET"], and sets the same variable in the test fixture. pytest passes. The change is merged. A teammate pulls and runs python api/app.py: KeyError: 'STRIPE_WEBHOOK_SECRET'. Production deploys the same commit with docker compose up api: the same KeyError, and the api container exits with code 1.](https://raw.githubusercontent.com/rabbilyasar/envshield/main/docs/assets/envshield-problem.gif)

*Every step looked fine: the diff was one line, the tests passed, the review approved it. The variable existed only in the code and in the test fixture, so the first places to find out were a teammate's laptop and production. Real output, recorded from [a script in this repository](https://github.com/rabbilyasar/envshield/blob/main/scripts/demo/problem.sh).*

**It isn't rare.** We ran EnvShield 5.0.0 on nine popular open-source projects (scheduling, analytics, CRM, workflow automation, LLM tooling and more). In every one, the application code reads configuration that no committed `.env` template, Compose file or typed settings class lists: 7 variables in the best-documented project, 39 in the median one, hundreds in the largest. In 8 of the 9, that includes credentials: 101 API keys, passwords, OAuth secrets and signing secrets in total, each one a value a new developer or a new deployment has to discover by reading the code. [How we counted](https://www.envshield.dev/blog/the-variable-your-agent-added).

What goes wrong, in general:

- **An agent (or a person) adds a variable to the code** and nothing else. The pull request looks fine. Teammates pull it, and their app fails with an error that doesn't say what's missing.
- **A deploy goes out without a variable** the new code needs. It fails at startup, or worse, runs with a feature quietly broken until someone notices.
- **A variable is renamed or removed** in one place and still expected in another.
- **A new developer, or a new agent session, has to work out** which variables exist, which ones it needs, and where each value comes from.
- **Every place that holds configuration is a different file in a different tool,** and no one place says what the right answer is.

The more services, environments, people and agents a project has, the more places there are to drift.

### Why not just ask an AI to keep the files in sync?

An agent can write a `.env.example` or add a line to a manifest. It can't replace a check, for four reasons:

- **It isn't a gate.** An agent's "looks complete" is a judgment that can miss a read and won't give the same answer twice. A team needs a check that gives the same answer every time and fails a commit, a pull request or a deploy.
- **It shouldn't see the values.** To check your `.env` or a deploy's environment, an agent would have to read secrets into its context. EnvShield reads them on your machine and reports only names and verdicts.
- **It isn't there at the moment that matters.** The deploy step right before your application starts, a teammate's laptop after a pull, the CI job on someone else's pull request: an agent session isn't running in any of them. EnvShield runs in all of them.
- **It needs something to keep in sync with.** Without a written-down contract, "in sync" means whatever the last agent assumed. The contract gives the agent one file to update, and EnvShield tells it, after every edit, whether it did.

So agents and EnvShield work together: the agent changes the code and the contract, and EnvShield is the deterministic check that its change is complete.

## The solution

Write down, in one committed file, what configuration the project needs, and check every other place against it.

That file is `env.schema.toml`, the configuration **contract**: every variable, its type, whether it's a secret, which services need it, and in which environments it's required. It never holds a secret value. EnvShield checks the contract against the code, each developer's `.env`, deployment manifests (Docker Compose, Kubernetes), the environment a deploy is about to start in, and the contract's own history. It never says a value is fine unless it actually read it, and it doesn't replace your `.env` files or your secret manager.

### Three stages, one contract

| Stage | The question | What EnvShield does |
|---|---|---|
| **Development** | Does my change, and my local setup, match the contract? | `check` names every variable the code reads that the contract doesn't declare, and every value your `.env` is missing or gets wrong. `check --since main` lists only what your change added. A Git hook, a pull-request check and an agent hook run the same check. `schema diff` shows how a pull request changes the contract itself. |
| **Deployment** | Will this deploy start with everything it needs? | `check --env production` checks what a Compose file or Kubernetes manifest supplies. `check --runtime --env production`, run as the last step before the application starts, checks the environment the application will inherit, and fails the deploy step if a required variable is missing. |
| **Onboarding** | What does a new developer need, and where does it come from? | `setup` builds their `.env` from the contract and says, variable by variable, what's ready and what they must set themselves. It works with the team's secret manager without copying secrets out of it. |

Each stage can be adopted alone.

### Built for coding agents

`envshield agent install` gives Claude Code and Codex the contract and the check. It adds a short section to `AGENTS.md` and `CLAUDE.md`, and a hook that runs `envshield check --since HEAD --code-only` after every file edit: silent when the change is complete, and when it isn't, the agent is told which variable it read without declaring, at which file and line. `envshield agent guide` tells the agent how to declare a new variable correctly (type, `secret`, where it's required) without ever writing a secret value, and when to stop and ask a person, for example to add a value to the production secret store. Output is value-free, so it's safe to show an agent.

Free, open source (MIT), and fully local. EnvShield never sends your configuration anywhere and never prints a secret value.

![One change through the three stages. A coding agent adds a read of STRIPE_WEBHOOK_SECRET to the api service; envshield check --since HEAD --code-only names api/app.py line 7. After it is declared for api only, envshield check shows api's .env and its Compose container both lack it while worker is valid; envshield check --runtime --env production fails the deploy step; envshield setup tells a new developer it is the one value they must set.](https://raw.githubusercontent.com/rabbilyasar/envshield/main/docs/assets/envshield-demo.gif)

*One change, three stages. A coding agent adds a webhook that reads `STRIPE_WEBHOOK_SECRET`. **Development:** `envshield check --since HEAD --code-only`, the check the agent's hook and CI run, names the file and line. Once the variable is declared for the `api` service, `envshield check` shows that `api`'s `.env` and its Compose container both lack it, while `worker` is unaffected. **Deployment:** `envshield check --runtime --env production` fails the step before the `api` starts. **Onboarding:** `envshield setup` tells a new developer it's the one value they must set.*

---

## Quick Start

```bash
pipx install envshield        # or: pip install envshield
```

In an existing project, three commands take you from nothing to a checked local setup:

```bash
envshield init     # build the contract (env.schema.toml) from what the project already has
envshield setup    # fill in your local .env from it, and report what you still need to set
envshield check    # validate the .env, and the code's reads, against the contract
```

**`init`** reads your real configuration (a `.env`, `.env.example`, a Python config module) and the variables your code reads, and writes them into `env.schema.toml`, the one file that says what configuration the project needs. It never invents a variable: with nothing to read, the contract starts empty. Review it before committing: descriptions start as `TODO` and the `secret`/`type` guesses are yours to confirm.

**`setup`** builds or completes your local `.env`, then reports every variable:

```console
$ envshield setup
  READY         PORT               default
  SET YOURSELF  DATABASE_URL       no shared source
  SET YOURSELF  STRIPE_SECRET_KEY  no shared source

1 of 3 required variables ready. .env created (1 added).
```

It keeps whatever is already in the file (including an explicit empty value), never copies a secret out of `.env.example`, and exits 1 while a required variable isn't ready. In a terminal it asks for the missing values (masked for secrets); without one, or with `--non-interactive`, it never asks. If your team keeps secrets in a secret manager, see [Secret managers](#secret-managers).

**`check`** says whether the local configuration satisfies the contract:

```console
$ envshield check
Validating .env against schema...
Invalid
  ✗ DATABASE_URL        missing (required)
  ✗ STRIPE_SECRET_KEY   missing (required)
  ✓ PORT                valid

INVALID: 2 invalid, 1 valid.
```

That's the loop for one service. Everything after this is opt-in: Git hooks (`envshield hook install`), CI (`check --since`, the [GitHub Action](#github-action)), deployment manifests, per-environment requirements, and several services sharing one contract.

Upgrading from v4? Read the [v5 migration notes](docs/migration-v5.md).

---

## What it checks, in detail

**While you develop**

- **A variable the code reads but nobody declared.** `envshield check` names every such read by file and line, and `envshield check --since REV` says which ones are new since a Git revision (your working tree, or a pull request). Python discovery is AST-based; JavaScript/TypeScript is pattern-based.
- **A local setup that no longer matches.** `envshield check` validates your `.env` against the contract: missing, blank, wrongly typed or extra variables, and code that reads something the contract doesn't declare.
- **A contract change in review.** `envshield schema diff` classifies each change between two revisions as breaking, security-relevant or informational, so a configuration change is reviewed like any other code change.
- **What a pull just changed.** After a pull that touches a service's configuration, the post-merge hook runs `doctor` for it, which names any variable your local file is now missing.

**Before you deploy**

- **A deployment that doesn't provide what its service needs.** `envshield check` validates a Docker Compose file or Kubernetes manifest against the same contract, and `check --env production` judges it by production's requirements. Register the manifest with a `containers:` map and every container is checked against its own service.
- **Values EnvShield can't see** (a Kubernetes Secret reference, a Compose `${VAR}`) are reported as "could not verify", never as valid, and they fail the check until you accept that specific reason (see [Values EnvShield can't see](#values-envshield-cant-see)).
- **A deploy that starts without its configuration.** `envshield check --runtime --env production`, run as the last step before the application starts, checks the environment the application will inherit (see [Deploy-time check](#deploy-time-check)).

**When someone joins**

- `envshield init` builds the contract from the configuration you already have, and `envshield setup` builds a new developer's local `.env` from it and says what they still need to set. It works with the team's secret manager instead of copying secrets out of it.

**Supporting tools:** `explain` (everything EnvShield knows about one variable), `generate` (typed `pydantic-settings` or `zod` config from the contract), `scan` (hardcoded secrets before they're committed) and `doctor` (a health check of the whole setup).

### For AI coding agents

See [Built for coding agents](#built-for-coding-agents) for what `envshield agent install` sets up. Details: `envshield check --since HEAD --json` is the same check as one machine-readable, value-free list of findings, each naming the variable, file and line and saying whether an agent or a person must act. Claude Code also gets permission to run the guide, the checks, `setup --non-interactive` and `schema sync` without asking, once you trust the project folder; for an unattended run (`claude -p`, CI), `agent install` prints the `--allowedTools` flag that does the same. Codex asks each user to trust the hook once (`/hooks`).

---

## The Schema

`env.schema.toml` is plain TOML, meant to be committed to git and hand-edited. It declares *shape*, never secret *values*:

```toml
[DATABASE_URL]
description = "PostgreSQL connection string"
type = "url"
secret = true

[APP_ENV]
description = "Deployment environment"
enum = ["local", "staging", "production"]
defaultValue = "local"

[PORT]
description = "Port the API listens on"
type = "port"
defaultValue = "8000"

[DEBUG]
description = "Enable debug mode"
type = "bool"
defaultValue = "false"

[ADMIN_EMAIL]
description = "Where alerts get sent"
type = "email"

[STRIPE_SECRET_KEY]
description = "Stripe secret key"
secret = true
requiredIf = { var = "PAYMENTS_ENABLED", equals = "true" }
```

What each field actually means:

| Field | Meaning |
|---|---|
| `type` | `string` (default), `int`, `float`, `bool`, `port` (1–65535), `url`, `email`. Enforced by `check`/`doctor`/`setup`. |
| `enum` | Value must be one of this list. Implies an enum type regardless of `type`. |
| `pattern` | A regex the value must also match, e.g. `pattern = "^v\\d+\\.\\d+\\.\\d+$"`. |
| `secret` | Marks the variable sensitive: masked input in `setup`, never printed, never given a `defaultValue`, and in a shared contract always granted to named services. `init` suggests it from the variable's name and value; it never overwrites a `secret` value you've already committed. |
| `defaultValue` | A fallback for local configuration: `setup` writes it when the variable is absent from your `.env`, and `.env.example` and generated code show it. It never makes a variable optional and is never evidence that a value exists (see below). Secrets can't have one. |
| `required` | Optional. `required = false` makes a variable optional: it may be absent or blank, but a value that is set must still be valid. `required = true` is the default. |
| `requiredIn` | Optional. A list of environments where the variable is required, e.g. `["staging", "production"]`; it's optional everywhere else (see Environments, below). |
| `description` | Shown in `setup`, copied into generated code. |

Requiredness: every variable is required unless `required = false`, `requiredIn` limits it to some environments, or `requiredIf` makes it conditional (see below). A variable sets at most one of the three. A `defaultValue` never changes whether a variable is required. Any other key, or an unknown `type`, is an error — a typo like `default = "8000"` is reported (`did you mean 'defaultValue'?`) instead of silently ignored.

### Absent, empty and default values

EnvShield tells three states apart, the way dotenv loaders do:

| State | In `.env` | In the process environment | In a Python config module |
|---|---|---|---|
| Absent | no line (or a bare `PORT` line, which is ignored) | not set | no assignment |
| Empty | `PORT=` or `PORT=""` | `PORT=""` | `PORT = ""` |
| Value | `PORT=8000` | `PORT=8000` | `PORT = "8000"` |

How `check` judges each one, in every environment:

| State | Required here | Optional here |
|---|---|---|
| Absent | invalid (`missing`) | not required |
| Empty | invalid (`blank`), whatever its `defaultValue` | a typed field (`port`, `int`, `float`, `bool`, `url`, `email`, `enum`) is invalid; with a `pattern`, invalid unless the pattern matches `""`; a plain `string` is valid |
| Value | validated against `type`, `enum` and `pattern` | the same |

`defaultValue` is never applied by `check`: a required variable that's absent from your `.env` is `missing` even if it has a default (the line says "has a default; run `envshield setup`"). `setup` writes the default only when the variable is absent, and never replaces a value that's there, empty or not. In `.env.example`, `KEY=` means "no example value", so `setup` treats it as absent, not as an explicit empty. A loader made by `generate` applies the default at application startup; that's your application's behavior, which `check` doesn't count as evidence. If your application supplies its own default somewhere, say so in the contract by not requiring the variable there (`required = false`, or a `requiredIn` that leaves that environment out).

### Conditional requirements (`requiredIf`)

A variable that's only relevant behind a feature flag doesn't need to be required unconditionally. `requiredIf = { var = "OTHER_VAR", equals = "some value" }` makes a field required only when that condition holds, with or without a `defaultValue` (in v4 a default made it always required). Without `requiredIf`, a variable stays required unconditionally:

```toml
[PAYMENTS_ENABLED]
type = "bool"
defaultValue = "false"

[STRIPE_SECRET_KEY]
secret = true
requiredIf = { var = "PAYMENTS_ENABLED", equals = "true" }
```

With `PAYMENTS_ENABLED=false`, `STRIPE_SECRET_KEY` is optional. Flip the flag in any environment, and `check`/`doctor`/`setup` immediately start requiring it there. If EnvShield can't read the trigger's value (a Compose `${PAYMENTS_ENABLED}` or a Kubernetes Secret), it can't tell whether the variable is required, so the variable is "could not verify" (`ambiguous_requirement`), which no flag can accept.

### Composing schemas (`extends`)

`extends` is the older way to share variables between per-service schemas; it still loads, unchanged, but a new project uses one contract (see [Monorepos](#monorepos--services)), and `envshield schema merge` flattens an `extends` chain into it. The child's own definition always wins on a conflict, no per-field merging:

```toml
# services/api/env.schema.toml
extends = "../../shared/base.schema.toml"

[DATABASE_URL]
secret = true
```

---

## Commands

`envshield --help` groups commands by stage: **Onboarding** (`init`, `setup`), **Development & deployment** (`check`, `hook`) and **Supporting** (everything else). This section walks through them in the order you'd use them: define the contract, validate against it, discover what code depends on, and review how the contract changes.

### Define

`env.schema.toml` (see [The Schema](#the-schema) above) is what you define. `envshield init` (or `envshield init --from <file>`) builds it from your real, existing configuration — see [Existing projects](#existing-projects).

### Validate

**`envshield check`** validates local configuration, and commonly used Docker Compose and Kubernetes manifest patterns, against the contract (see [Known limitations](#known-limitations)). It also scans each service's own source code and fails on a variable the code reads but the contract doesn't declare. With no `--service`, it checks every service. `--process-env` also counts variables set in your shell (for a name the contract declares, the shell's value wins over the file's). `--json` prints a versioned, value-free report (`report_version: 2`).

```bash
$ envshield check
Validating .env against schema...
Invalid
  ✗ DATABASE_URL   missing (required)
  ✗ PORT           invalid value (must be a port number from 1-65535)
  ✓ LOG_LEVEL      valid

INVALID: 2 invalid, 1 valid.
```

Every variable gets one verdict:

| Verdict | Meaning |
|---|---|
| ✓ valid | EnvShield read a value and it satisfies the contract here. |
| ✗ invalid | What EnvShield read breaks the contract: missing, blank, wrong type, a missing file, an extra or undeclared variable. |
| ? could not verify | The value (or whether it's required) is outside what EnvShield can read. |
| · not required | Optional here, and not set. |
| error | EnvShield couldn't evaluate: a contract or file that doesn't parse, an unreadable file. Says nothing about the configuration. |

**A value is never called valid unless EnvShield read it.** The exit code is the gate: 0 when every variable is valid or not required, 1 otherwise (any invalid, unverified or error), 2 for a usage error.

#### Values EnvShield can't see

A manifest often only *points* at a value, and a `.env` can hold a reference instead of a value, so `check` reports those variables as "could not verify", with a reason:

| Reason | What EnvShield saw |
|---|---|
| `host_forward` | A Compose `${VAR}` (with or without a fallback), or a bare `KEY`: the deploy host's environment supplies it. |
| `external_reference` | A Kubernetes Secret or ConfigMap defined outside the manifest, or a secret manager's reference or an encrypted value in a file (`op://...`, SOPS `ENC[...]`, dotenvx `encrypted:...`). |
| `value_not_inspected` | A key in a Kubernetes Secret in the same manifest (the key exists; EnvShield doesn't decode the value), or a mounted `.env` nobody served. |
| `secret_manager` | A variable your secret manager supplies, which a plain `check` doesn't fetch (see [Secret managers](#secret-managers)). |

These fail the check, because a deploy can't be called ready on a value nobody looked at. When that's expected, accept the specific reason:

```console
$ envshield check --env production --accept-unverified=external_reference
...
PASSED WITH UNVERIFIED VALUES (accepted: external_reference)
```

The run exits 0 but still lists every unverified variable, and never prints VALID for it; in `--json`, the verdict is unchanged and `success` stays `false`, with `gate.result: "pass"` naming what was accepted. A few rules:

- **Name each reason.** There's no `all`: accepting `host_forward` for Compose doesn't also accept a Kubernetes Secret you never meant to trust.
- **Some things can't be accepted:** an invalid value, an error, and `ambiguous_requirement` (a `requiredIf` whose trigger EnvShield can't read, so it doesn't know whether the variable is required).
- **Prefer `--runtime` where you can.** A manifest check can only say a value is referenced. `check --runtime` inside the deploy sees the real value, so nothing is unverified there, and `--accept-unverified` isn't allowed with it.
- `secret_manager` is accepted by default for a local check (your vault is the source of truth for those), unless you ask for `--with-secrets`.

#### Secret managers

EnvShield works with whatever secret manager the team uses (Bitwarden, 1Password, Doppler, Infisical, Vault, SOPS, dotenvx, ...) without fetching from it. Name the command that starts a process with your secrets, and every `secret = true` variable is expected from it (`source = "local"` on a field opts it out; `source = "secret-manager"` opts a non-secret in):

```yaml
# envshield.yml
secrets:
  run: "bws run --project-id 1234 --"
```

A plain `check` doesn't contact the vault: those variables are "could not verify" (`secret_manager`), accepted by default locally, with a line telling you how to check them. `envshield check --with-secrets` runs that command (after you approve it once; a changed command asks again, and it never runs without a terminal) with EnvShield as the child process, which checks the injected values and reports only names and verdicts back: values never reach the output, and the command's own output is never shown. For a tool that takes the command as one argument, put `{command}` where it goes: `run: "sops exec-env secrets.env '{command}'"`. Running EnvShield inside the command by hand (`bws run -- envshield check`) reads the injected values directly. `envshield setup` runs the same approved command and never asks for or writes a value the secret manager supplies: each is READY "from your secret manager", NEEDS ACCESS (not supplied: you may lack access, or it hasn't been added), or SET YOURSELF (its value there is invalid); it asks only for the rest. `envshield secrets allow` / `revoke` manage the approval; `doctor` reports it. In CI and at deploy, wrap the check yourself: `bws run -- envshield check --runtime --env staging`.

#### Environments

A variable can be optional on a laptop and required in production. Declare the environments in `envshield.yml` and say where each variable is required:

```yaml
# envshield.yml
environments: [staging, production]   # `local` is built in
manifests:
  - file: k8s/production.yaml
    environment: production
    containers: {api: api}
```

```toml
# env.schema.toml
[GIT_SHA]
description = "Set by the deploy script; never in .env."
requiredIn = ["staging", "production"]
```

Plain `envshield check` judges your local file (and untagged manifests) by `local`'s requirements, so `GIT_SHA` isn't needed there. `envshield explain GIT_SHA` lists where it's required, `schema diff` says which environment a requiredness change affects (a variable added with `requiredIn = ["production"]` is breaking for production only), and `generate` makes it optional in the generated loader, since that loader runs in every environment. `envshield check --env production` (or `ENVSHIELD_ENV=production`) checks the manifests tagged `production` against production's requirements. `envshield check deploy/production.env --env production` checks one env file the same way. A variable sets at most one of `required`, `requiredIn` or `requiredIf`.

#### Deploy-time check

`envshield check --runtime --env production` checks the environment it runs in, and nothing else: no `.env` or manifest is read or needed, only the names the service's schema declares are read, and values are never printed. A `defaultValue` is never evidence: a required variable that's absent is invalid. It exits 0 only when every variable required in `production` is set and valid, and 1 otherwise. It reads `envshield.yml` and the schema from the working directory (or `--project DIR`). With several services, name one with `--service` or `ENVSHIELD_SERVICE`; it never guesses from the directory. `--process-env`, `--accept-unverified`, a file argument and `--container` can't be combined with it.

Where you put it decides what it proves. It checks *its own* environment, so it must run after every step that changes the environment, immediately before the application starts:

```bash
# Covered: the check sees exactly what the app inherits
export PORT="${PORT:-8000}"                      # wrapper substitutions first
envshield check --runtime --env production && exec app

# Not covered: the environment changes after the check
envshield check --runtime --env production
export PORT="${PORT:-8000}"                      # changed after the check
exec app
```

- **Container entrypoint**, as the last step before `exec`, as above. An inline `VAR=… app` prefix, or a wrapper that changes variables after the check, isn't covered.
- **Platform release command** (Railway, Heroku `release:` in a `Procfile`, Fly `release_command`): `envshield check --runtime --env production`. It fails the release before traffic moves. The release phase runs in its own process; this holds only if the platform gives the release and the app the same configuration.
- **Kubernetes init container** using the app's image and the same `env`/`envFrom` as the app container. The check sees the init container's environment, so it proves nothing about the app container if the two differ.

Not guaranteed: that the step runs at all, that a later process gets the same environment, or that a valid value is the right one (a valid URL to the wrong database). EnvShield doesn't read launch scripts or systemd units, and doesn't start your application. It needs Python and EnvShield in the deploy environment.

If the application loads its own env file instead (Next.js and many Node apps read `.env` at startup; a systemd unit may set only `NODE_ENV`), the process environment doesn't hold the configuration, so check the file the application reads instead. In a deploy script, once the release's `.env` is in place and before traffic switches:

```bash
(cd "$REL" && envshield check .env --env production) || die "configuration incomplete for production"
```

#### Setup and the rest

**`envshield setup`** builds or completes your local file and reports each variable as READY, SET YOURSELF, NEEDS ACCESS (a secret manager didn't supply it) or OPTIONAL. It keeps every existing value, writes a `defaultValue` only for an absent variable, never copies a secret from `.env.example`, and writes each file once, atomically. It asks only in a terminal; `--non-interactive` (implied without one) never asks. It exits 1 while a required variable isn't ready.

**`envshield doctor`** — a full health check on your project's EnvShield setup at once (config files present, schema/template in sync and committable, deployment manifests registered and valid, hooks, agent setup, secret-manager approval, and more). `--fix` offers to fix what it can.

Want typed, validated config code instead of raw `os.getenv()` calls? **`envshield generate`** compiles the schema into a Python (`pydantic-settings`) or TypeScript (`zod`) module — a secondary, opt-in convenience once the contract exists, not a separate thing to learn. A variable not required in every environment is optional in the generated loader, and its `defaultValue` becomes the loader's fallback.

### Discover

**`envshield check --since REV`** — catch a new environment-variable read that isn't in the schema yet, before you commit it. It runs the normal check and also compares your working tree with a Git revision: which undeclared reads are new, and how the contract changed.

```bash
$ envshield check --since HEAD
...
Code references (1 file(s) scanned)
┏━━━━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━┓
┃ Status             ┃ Variable Name ┃ Referenced At ┃
┡━━━━━━━━━━━━━━━━━━━━╇━━━━━━━━━━━━━━━╇━━━━━━━━━━━━━━━┩
│ Not Declared (new) │ ANALYTICS_KEY │ app/main.py:5 │
└────────────────────┴───────────────┴───────────────┘
...
Contract unchanged since HEAD.

INVALID: 1 invalid, 1 valid.
```

Only a *new* undeclared read fails it: one that was already there at `REV` is listed as `(before REV)` and doesn't, so an older project can block new ones without fixing every old one first (plain `check` still fails on all of them). Contract changes are listed but never fail it; `schema diff` is the gate for those. With no `.env` (CI), add `--code-only`: it reads no local file or manifest, only the code and the contract. `envshield undeclared` still works through v5 and prints the `check --since` form to use instead.

**`envshield explain VARIABLE`** — everything EnvShield knows about one variable: its contract, where it's declared, what source code reads it, and which deployment manifests reference it.

### Review / govern

**`envshield schema diff`** — compare the schema contract between two git revisions, classified by impact:

```bash
$ envshield schema diff origin/main HEAD
┌───────────────────────┬──────────┬───────────────────────────────────────────┐
│ Variable              │ Category │ Description                               │
├───────────────────────┼──────────┼───────────────────────────────────────────┤
│ STRIPE_WEBHOOK_SECRET │ BREAKING │ 'STRIPE_WEBHOOK_SECRET' was added and     │
│                       │          │ must always be present (no requiredIf, so │
│                       │          │ nothing exempts an existing config from   │
│                       │          │ now needing it).                          │
│ STRIPE_KEY            │ SECURITY │ 'STRIPE_KEY' secret classification        │
│                       │          │ WEAKENED (true -> false) -- it will no    │
│                       │          │ longer be masked in generated code, scan  │
│                       │          │ output, or validation-error messages.     │
└───────────────────────┴──────────┴───────────────────────────────────────────┘
```

This is the schema functioning as a real contract: a change to it is reviewable on a PR, the same way an API contract change would be — not just a local file that happens to agree with itself.

---

**`envshield service discover` / `service add`** register services in a multi-service project — see [Monorepos](#monorepos--services). A supporting safety check, `scan`, exists alongside all of this — see [Secret safety](#secret-safety).

Every command above documents its own options with `--help`; the full reference is in the [docs](https://docs.envshield.dev).

---

## Git / CI workflow

This is where the schema stops being documentation and starts being enforcement. Three concrete things EnvShield catches before a change reaches production:

**A new environment variable used in code but missing from the schema:**

```bash
envshield check --since origin/main --code-only --service api
```

**A schema contract change:**

```bash
envshield schema diff origin/main HEAD --service api
```

**A secret accidentally introduced into a commit:**

```bash
envshield hook install
```

The pre-commit hook runs `scan --staged --enforce`, applying classification-based enforcement with interactive override for high-confidence findings on local commits, and strict blocking in CI. See [Secret safety](#secret-safety) for enforcement behavior details.

In CI, diff against the merge-base, not the base branch's current tip (which can move while the PR is open):

```yaml
# .github/workflows/envshield.yml
on: pull_request
jobs:
  contract-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with: { fetch-depth: 0 }
      - run: pipx install envshield
      - run: |
          BASE=$(git merge-base "origin/${{ github.base_ref }}" HEAD)
          envshield schema diff "$BASE" HEAD
          envshield check --since "$BASE" --code-only
```

Both commands exit non-zero on a real finding (for `check --since`, a new undeclared read), and also on an error that prevented evaluation (a bad revision, a schema that failed to parse) — never a silent "clean" for something it couldn't actually check. Add `--json` if you want to post a custom summary instead.

### GitHub Action

The same check in one step. The action installs the EnvShield version of the ref you pin (`@v5.0.0` runs 5.0.0) and runs `envshield check --code-only`, which needs no `.env`:

```yaml
      - uses: actions/checkout@v4
      - uses: rabbilyasar/envshield@v5.0.0
```

| Input | Default | What it does |
|---|---|---|
| `args` | `check --code-only` | The `envshield` arguments, split on whitespace. |
| `sarif-since` | empty | A revision. Also runs `check --code-only --since REV --sarif` and uploads the new undeclared reads to Code Scanning; the step fails on any. Needs `permissions: security-events: write`, the revision fetched, and `envshield.yml` at the repository root (SARIF paths are relative to the project). |
| `upload-sarif` | `true` | `false` writes the SARIF file (output `sarif-file`) without uploading it. |
| `version` | empty | Install this PyPI version instead of the action's own. |
| `working-directory` | `.` | The directory holding `envshield.yml`. |
| `python-version` | `3.12` | The Python EnvShield runs on. |

On a pull request, gate only the reads the PR adds:

```yaml
    permissions:
      contents: read
      security-events: write
    steps:
      - uses: actions/checkout@v4
        with: { fetch-depth: 0 }
      - run: echo "BASE=$(git merge-base origin/${{ github.base_ref }} HEAD)" >> "$GITHUB_ENV"
      - uses: rabbilyasar/envshield@v5.0.0
        with:
          args: schema diff ${{ env.BASE }} HEAD
          sarif-since: ${{ env.BASE }}
```

### pre-commit framework

If your repository uses [pre-commit](https://pre-commit.com), add EnvShield to `.pre-commit-config.yaml` instead of running `envshield hook install` (both want the same Git hook):

```yaml
repos:
  - repo: https://github.com/rabbilyasar/envshield
    rev: v5.0.0
    hooks:
      - id: envshield-check        # your .env against the contract (also flags undeclared reads)
      # or, without a .env:
      # - id: envshield-undeclared # fails only on reads added since HEAD
```

| Hook | Runs | Needs a `.env` |
|---|---|---|
| `envshield-check` | `envshield check` | yes |
| `envshield-undeclared` | `envshield check --code-only --since HEAD` | no |

Both run once per commit over the whole project. `envshield-undeclared` also reads untracked files, so a scratch file with a new read blocks the commit. The secret scan (`scan --staged`) isn't one of these hooks.

### SARIF output (`check --since --sarif`)

`envshield check --since` also supports `--sarif` — a standard [SARIF 2.1.0](https://docs.oasis-open.org/sarif/sarif/v2.1.0/) log, for GitHub Code Scanning or any other SARIF-consuming CI tool, so a missing declaration is annotated on its exact file and line rather than only appearing in a CI log:

```yaml
      - run: |
          BASE=$(git merge-base "origin/${{ github.base_ref }}" HEAD)
          envshield check --since "$BASE" --code-only --sarif > envshield.sarif
        continue-on-error: true   # upload the report even when it found something
      - uses: github/codeql-action/upload-sarif@v4
        with:
          sarif_file: envshield.sarif
```

`--sarif` lists only the new undeclared reads, deliberately: each one has a real file and line to point at. `schema diff` findings describe the *contract* (a variable added, removed, or changed) rather than a source location, so forcing them into SARIF would mean inventing a line number that isn't real — use its `--json`/exit-code output instead, or annotate it yourself (e.g. a `jq` step over the JSON, emitting `::error::` workflow commands).

An error that prevents evaluating a service (a bad revision, a schema that fails to parse) is never turned into a fabricated SARIF result — it's reported as a SARIF `invocation` with `executionSuccessful: false`, so a consumer can't mistake "couldn't check" for "checked and clean."

---

## Existing projects

Adopting EnvShield into a project that already has configuration doesn't require rewriting anything:

```
.env / .env.example / config module (existing)
    ↓
envshield init               (or: envshield init --from FILE)
    ↓
review env.schema.toml       (fix classifications, add descriptions)
    ↓
envshield check              (your local file satisfies it, and the code
                              reads nothing it doesn't declare)
    ↓
CI: schema diff + check --since --code-only   (governance from here on)
```

`init` finds a config source by itself and adds the variables the code reads; `init --from FILE` names the source. It does most of the schema-writing for you, but leaves a `"TODO: Add description."` marker on each variable as a nudge to review, and its secret/type classification is a starting point, not a final answer. A value it observed in your local file becomes a `defaultValue` only after you confirm it, and a credential (a password inside a URL, a `*_CREDENTIALS` value) never does. Not using a `.env` file? `envshield init --from config/settings.py` reads a Python config module via its AST (never executes the file). In a repository of service directories, `init` registers each one on the same contract and proposes your Compose and Kubernetes manifests.

Once the contract exists, EnvShield only ever **appends** to it: `service add`, `service discover`, `init --from` and `init --force` add new `[VAR]` tables at the end, each block headed by a comment naming the command and date, and never rewrite or reorder what you wrote by hand. A secret appended this way is always granted to the service that reads it.

---

## Monorepos / services

One schema can serve every service in a repository. Grant each variable to the services that use it, and each service is checked against only its own variables:

```toml
[LOG_LEVEL]                  # no services: every service gets it
defaultValue = "info"

[DATABASE_URL]
secret = true
services = ["api", "worker"]

[PORT]                       # per-service values
type = "port"
[PORT.services.api]
defaultValue = "8000"
[PORT.services.worker]
defaultValue = "9000"
```

```yaml
# envshield.yml
schema: env.schema.toml    # the project contract, used by every service
services:
  api:
    dir: api                # api/.env is its local file
  worker:
    dir: worker
manifests:
  - file: docker-compose.yml
    containers:       # Compose service -> EnvShield service
      api: api
      worker: worker
```

A few rules keep this safe:

- **A secret in a shared contract must name its services.** An unscoped secret is an error, so a secret never reaches a service by accident.
- **Each service sharing a contract has its own `dir:`.** Two services can't claim the same directory (`service add` writes `dir:` for you).
- **A registered manifest maps containers to services.** `check` then validates every mapped container against its own service's variables.

The full model is in [docs/architecture/shared-system-schema.md](docs/architecture/shared-system-schema.md).

```bash
envshield service discover     # finds service-like directories and registers each on the contract
envshield service list
envshield check                # every service
envshield check --service api  # just one
```

Every command that looks at the whole project (`check`, `doctor`, `schema diff`, `schema sync`) covers every service unless `--service` narrows it; where you run it from doesn't matter. `setup` asks which service to set up, with "All services" first.

**Several schemas already?** One schema per service (each service entry with its own `schema:`, often sharing variables through `extends`) still works unchanged, and `doctor` suggests moving to one contract. `envshield schema merge` does it: it reads every service's schema, writes one `env.schema.toml` (a secret is granted only to the services that had it; differing descriptions or non-secret defaults become per-service values), and refuses, listing the conflicts, when two schemas disagree on a variable's type, secrecy, `enum`, `pattern` or requiredness. Before switching `envshield.yml` over (after you confirm, or with `--yes`), it runs `check` for every service under both layouts, and applies nothing if any verdict would change. It never deletes or edits your old schema files; comments aren't carried over.

### Discovering reads in a shared library (`additional_source_roots`)

`check`'s code references and `explain` only walk a service's own directory by default. If part of a service's real configuration is read from a shared internal library that lives outside that directory — a common-utilities package imported by several services, say — those reads are invisible to both commands, for every service that imports the library.

`additional_source_roots` widens a service's discovery scope to cover extra directories:

```yaml
services:
  api:
    schema: services/api/env.schema.toml
    additional_source_roots:
      - libs/shared
```

`check --service api` and `explain --service api` now also look inside `libs/shared` — a variable read there counts toward `api`'s own discovery results exactly as if it lived in `services/api/` itself. The same directory can be listed by more than one service; each one independently sees the reads it contains. A path that doesn't exist yet contributes nothing (no error); a path resolving outside the project is refused, the same protection every other path in `envshield.yml` already has. The pre-commit `scan --staged` is unaffected: it already checks every staged file.

---

## Multiple sources per service (`completeness: union`)

By default, every registered source for a service — its `local_file`, each registered deployment manifest — is validated independently against the *whole* schema: `check`/`doctor` expect any one of them to be self-sufficient on its own. Some services genuinely don't work that way: part of the configuration lives in a local config file, the rest is supplied by a deployment manifest. Under the default model, a variable that only ever lives in one of them shows up as "missing" everywhere else, even though nothing is actually wrong.

Set `completeness: union` on a service to validate against the *combined* presence of all its registered sources instead — a variable satisfied by any one of them satisfies the service as a whole:

```yaml
services:
  api:
    schema: services/api/env.schema.toml
    local_file: services/api/config/settings.py
    completeness: union
manifests:
  - file: docker-compose.yml
    containers:
      api: api
```

```toml
[DB_HOST]
description = "set in config/settings.py"

[FEATURE_MODE]
description = "set via docker-compose.yml"
```

With `completeness: union`, `check`/`doctor` stop expecting `config/settings.py` to declare `FEATURE_MODE`, or `docker-compose.yml` to set `DB_HOST` — the schema is satisfied as long as every variable is present *somewhere* among the registered sources. `envshield schema sync` respects this too: it only ever appends a variable to a Python `local_file` that's genuinely missing from every registered source, never one that another source already covers.

A few things worth knowing:

- **Opt-in, per service.** Unset (the default) means every source must be independently self-sufficient, exactly as before this existed — nothing changes unless you set the key.
- **Union means presence, not values.** Whether an ordinary variable is satisfied depends only on whether it's present (and valid) somewhere — never on merging, comparing, or picking between its values across sources. A blank or invalid value is still reported, wherever it occurs. **The one deliberate exception** is a `requiredIf` trigger's own value (see next) — deciding whether a condition currently holds has always meant reading one specific value, even before `completeness: union` existed; union only extends *where* that one value may come from, it doesn't turn this into general value merging.
- **A `requiredIf` condition (see [Conditional requirements](#conditional-requirements-requiredif) above) is resolved against the union too** — if the variable a condition depends on lives in a different source than the one being checked, `completeness: union` still finds it. Sources that agree on the trigger's value resolve normally; if two sources genuinely disagree, EnvShield reports it as an explicit conflict rather than guessing which one wins — registration order is never used as a tiebreaker.
- **A source that fails to load is always a failure**, even if the sources that did load happen to satisfy the schema between them. `doctor` reports this as two separate signals for a union-mode service — source health (does this file exist and parse) and registered-source completeness (does the union satisfy the schema) — so one can never quietly hide behind the other. `check --json` reflects the same split: each source's own result is still reported individually, plus one `combined` entry per union-mode service carrying the aggregate verdict.

---

## Docker Compose base + override layers (`files:`)

A manifest registration normally points at one file:

```yaml
manifests:
  - file: docker-compose.yml
    containers:
      api: api
```

A real Compose project commonly splits its configuration across a base file plus an override that Compose applies automatically (`docker-compose.yml` + `docker-compose.override.yml`, or any other `-f a -f b` combination). Registering only the base misses whatever the override adds; registering the override alone reports the base's own variables as falsely missing, since an override file is deliberately just a delta. `files:` registers the whole ordered layer set as **one** logical manifest instead:

```yaml
manifests:
  - files:
      - docker-compose.yml
      - docker-compose.override.yml
    containers:
      api: api
```

Order matters — later files override earlier ones, exactly like `docker compose -f docker-compose.yml -f docker-compose.override.yml` itself. `check`/`doctor`/`explain` all validate the merged result as a single source, under one combined label (`"docker-compose.yml + docker-compose.override.yml"`).

This is Compose-specific merge behavior for the fields EnvShield already understands (`environment:`, `env_file:`) — **not** a general YAML merge engine. Volumes, networks, ports, build, and every other Compose field are never inspected or merged. `files:` is unrelated to `completeness: union` above: union combines *presence across different kinds of source* (a local file and a manifest); `files:` merges *values across ordered layers of one Compose source*. A manifest entry can declare `file:` or `files:`, never both.

---

## Supported languages / discovery

Source-code discovery (what powers `check`'s code references and `explain`'s "used in source" section) is AST-based for **Python** (`os.environ.get`, `os.getenv`, `os.environ[...]`) and pattern-based for **JavaScript/TypeScript** (`process.env.X`, `process.env["X"]`, `import.meta.env.X`, including single-level destructuring). No other language is discovered yet — the schema and validation commands work with any stack, but `check` and `explain` can only see what's read from these two.

`explain` additionally recognizes Flask's `current_app.config[...]`/`.get(...)` in Python — including the common `from flask import current_app as <alias>` import form — and reports it at **medium confidence**, shown inline as `(medium confidence)`: it's one level of indirection through a config object whose contents could come from anywhere, not a direct environment read. This recognition is deliberately `explain`-only — it never affects `check`'s or `scan`'s pass/fail signal, so a Flask-config read can never quietly satisfy (or break) a completeness check the way a direct `os.environ`/`os.getenv` read does.

---

## Secret safety

A supporting check alongside the contract, not the product itself. `secret = true` on a field tells EnvShield (and `setup`, and code generation) that it's sensitive — the schema records that fact, never the actual value.

### Secret scanning

**`envshield scan`** looks for hardcoded secrets by pattern (Stripe, AWS, GitHub tokens, and more). With `--staged` (what the pre-commit hook runs) it also blocks a commit that adds an env-var read the schema doesn't declare; outside the hook, `check` reports those. Values are always redacted in output — a Stripe *publishable* key (`pk_...`) is never flagged, since detection matches the secret-key pattern (`sk_...`) by shape, not the variable's name.

### Context-aware classification

Python candidates are analyzed for syntactic context to distinguish code patterns from secret values:

```python
# Classified as code (suppressed):
client(key=CONFIG_CONSTANT)


def handler(api_key: str): ...


# Classified as likely secret (detected):
client(key="sk_live_abc123...")
```

This reduces false positives on ordinary code patterns without broadly suppressing secret-shaped values. Classification is lightweight and syntactic — it recognizes type annotations, function arguments, and identifier references, but doesn't perform semantic analysis beyond what the tokenizer can see.

### Git hook enforcement

**`envshield hook install`** wires secret scanning into your Git workflow with classification-based enforcement:

```bash
envshield hook install
```

The pre-commit hook runs `scan --staged --enforce`, which scans only staged content and applies an enforcement policy based on classification confidence.

#### Enforcement behavior

| Finding type | Interactive (local commit) | Non-interactive (CI) |
|---|---|---|
| No findings | Allow | Allow |
| Clearly code-shaped | Suppressed | Suppressed |
| Ambiguous | Block | Block |
| High-confidence secret | Block + explicit override | Block |

**Clearly code-shaped** candidates (type annotations, function keyword arguments, etc.) are suppressed by the classifier and don't produce findings.

**Ambiguous** findings — insufficient context to confidently classify — block without override in both modes.

**High-confidence secrets** (string literals matching secret patterns) block by default but offer an interactive override for local commits:

```
⚠ EnvShield found potential secrets

HIGH CONFIDENCE
  src/config.py:42    Generic API Key    [REDACTED (30 chars)]

[1] Abort commit
[2] Commit anyway

Choice: 2

Type COMMIT ANYWAY to confirm: COMMIT ANYWAY

Proceeding with commit. The finding remains in the repository history.
```

The override requires exact confirmation text — `yes` or `Y` won't work. EOF (Ctrl+D) or Ctrl+C aborts. Raw secret values are never displayed in enforcement output.

In CI or other non-interactive contexts, high-confidence findings block with no prompt — the commit is refused, and the scan exits non-zero.

#### Scanning modes

```bash
envshield scan                      # Audit entire codebase
envshield scan --staged             # Scan only staged Git content
envshield scan --staged --enforce   # Staged scan + enforcement policy
```

The pre-commit hook uses the third form. `scan` without flags is for repository-wide audits, not commit-time enforcement.

---

## Removing EnvShield

```bash
envshield hook remove
```

Removes EnvShield's Git hook integration while preserving your project configuration — it does not delete `envshield.yml`, any `env.schema.toml`, `.env.example`, any registered local configuration file (`.env`, a Python config module, etc.), `.gitignore`, or any code `envshield generate` has produced, regardless of whether EnvShield originally created any of it. Those are your project's own configuration contract and application config, not disposable installation artifacts. It lists what it removed and what it preserved.

The only thing it ever deletes is a Git hook whose content exactly matches what EnvShield would generate right now. A hand-modified hook, a foreign hook (even one that happens to contain EnvShield's marker comment), or an EnvShield hook that's gone stale relative to your current `envshield.yml` (e.g. after registering a new service) is left in place and reported, never deleted or silently regenerated.

```bash
envshield hook remove --yes    # skip the confirmation prompt
```

`--yes` only skips the prompt — it never overrides the ownership check; a modified, foreign, or stale hook is preserved with `--yes` exactly as it is interactively. There is no `--force` and no `--purge`: this is intentionally not a "delete everything EnvShield ever created" command. To remove EnvShield's configuration from a project entirely, delete `envshield.yml` and the schema files yourself once you're sure you no longer need them.

`envshield uninstall` (and `envshield install-hook`, for `hook install`) still work but are deprecated and will be removed in v6.

---

## Known limitations

EnvShield is built around the patterns real projects actually use. A few narrower cases aren't handled yet. None of them let a secret leak, and none of them is ever reported as valid:

- **Docker Compose:** a value with any `${VAR}` or `$VAR` reference in it, with or without an operator (`-`, `:-`, `?`, `:?`, `+`, `:+`), comes from the deploy host, which a static check can't see, so `check` reports it as could not verify (`host_forward`). A `${VAR-x}`/`${VAR:-x}` fallback that itself breaks the contract is still invalid. Interpolation inside an `env_file` isn't evaluated.
- **Kubernetes:** `env[].valueFrom.secretKeyRef`/`configMapKeyRef` are matched by the container's environment-variable name (`env[].name`) — name your schema variable after the env var, not the key — and, when the referenced Secret/ConfigMap is defined in the same manifest, the referenced key is validated to actually exist there. `envFrom.prefix` is applied. `initContainers` are selectable via `--container` but never auto-selected by default.
- **Source discovery:** Python is AST-based; JavaScript/TypeScript is pattern-based. No other language is discovered yet.
- **.env:** multiline quoted values aren't supported.
- **Windows:** the write-safety fix for a failed permission change (BL-162) hasn't been run on Windows; where `os.fchmod` is missing (Windows before Python 3.13) it's skipped, which is tested on Linux by simulation only.
- **CI:** runs on Ubuntu only (Python 3.10–3.12).
- **SARIF:** locations are relative to the EnvShield project, so Code Scanning places them correctly only when `envshield.yml` is at the repository root ([#143](https://github.com/rabbilyasar/envshield/issues/143)).
- **`check --runtime`** needs Python and EnvShield in the deploy environment, and proves only what its own process sees (see [Deploy-time check](#deploy-time-check)). Compose interpolation isn't resolved against the deploy host's environment, so a Compose `${VAR}` stays "could not verify"; run `check --runtime` inside the container to see the value.
- **Kubernetes Secret values** in the same manifest aren't decoded: an existing key is "could not verify" (`value_not_inspected`), a missing key is invalid.

These are bounded, tracked engineering work — see the [roadmap](ROADMAP.md) for what's next and what EnvShield deliberately isn't building.

---

## Documentation

This README is enough to get real value out of EnvShield. For the full command reference, every schema field, `envshield.yml` structure, exit codes, and JSON output shapes, see the [documentation](https://docs.envshield.dev).

---

## License

MIT — see [LICENSE.md](LICENSE.md).
