# Upgrading from v4 to v5

Most projects upgrade with no file changes. Exit codes are the same (0
pass, 1 fail, 2 usage error), installed Git hooks keep working, and every
existing project layout still loads. What changes is mostly **what
`check` counts as a pass**: v5 never calls a value valid unless it read it.

Read this list before upgrading CI: a pipeline that passed on v4 can fail
on v5 for the reasons in the first section, and each one says what to do.

## `check` can fail where v4 passed

**A value EnvShield can't see now fails the check.** In v4 these passed
(and since 4.8.0 the report already marked them unverified). In v5 each is
"could not verify" and the check exits 1:

| What `check` reads | Reason |
|---|---|
| A Compose `${VAR}`, `${VAR-x}`, `${VAR:-x}`, `${VAR:?err}`, `${VAR+alt}`, or a bare `KEY` | `host_forward` |
| A Kubernetes `secretKeyRef`/`configMapKeyRef`/`envFrom` to an object outside the manifest | `external_reference` |
| A secret manager's reference or an encrypted value in a file (`op://...`, SOPS `ENC[...]`, dotenvx `encrypted:...`) | `external_reference` |
| A key in a Kubernetes Secret defined in the same manifest | `value_not_inspected` |

What to do: if the value really comes from the deploy host or the cluster,
accept that reason explicitly, e.g.
`envshield check k8s/prod.yaml --accept-unverified=external_reference`.
Name each reason; there's no `all`. The run then exits 0, still lists every
unverified variable, and ends with `PASSED WITH UNVERIFIED VALUES`. Where
you can, run `envshield check --runtime` inside the deployment instead: it
sees the real values.

**A Compose fallback is no longer treated as the value.** v4 validated the
`x` in `${VAR:-x}` as if it were the deployed value. v5 reports the variable
as `host_forward`, and reports `invalid_fallback` (invalid) only when the
fallback itself breaks the contract.

**`requiredIf` with a `defaultValue` is now conditional.** In v4 a
`defaultValue` made a `requiredIf` variable always required. In v5 a
default never changes requiredness, so the variable is required only when
its condition holds. This relaxes, never tightens, a check.

**A `requiredIf` whose trigger EnvShield can't read** (the trigger is a
Compose `${VAR}` or a Kubernetes Secret) is "could not verify"
(`ambiguous_requirement`) instead of being treated as not required. This
reason can't be accepted: make the trigger's value visible, or check with
`--runtime`.

**An empty optional typed value is invalid.** `PORT=` for an optional
`port` (or `int`, `float`, `bool`, `url`, `email`, `enum`, or a `pattern`
that doesn't match `""`) is invalid. An optional plain string may be empty.
(Fixed in 4.8.0; listed here because it changes verdicts relative to
earlier v4 releases.)

**A schema whose `defaultValue` holds a password fails to load.** A
default containing a credential (a password inside a URL or connection
string) is refused by every command until you remove it, and the
pre-commit scan blocks committing one. Remove the default, and rotate the
password: it was committed.

## The JSON report

`check --json` prints report v2 (`report_version: 2`): a `verdict` and a
`reason_code` per variable and per source, a `summary` with the overall
verdict and counts, `errors`, `invalid` and `unverified` lists, and a
`gate`. Every v1 field from 4.8.0 is still there. `success` stays strict:
it's `true` only when the verdict is valid, so it's `false` for a run that
passed with accepted unverified values even though the exit code is 0.
Use the exit code (or `gate.result`) for pass/fail.

`schema diff --json` may show `"redacted": true` where a secret's or a
credential's default changed, instead of the value.

## `setup`

- There's no "overwrite the whole file?" prompt. `setup` updates the file
  in place, keeping every existing value, including an explicit empty
  value and lines it doesn't know about, and writes each file once,
  atomically.
- It no longer copies a secret's value from `.env.example`.
- It writes a `defaultValue` only when the variable is absent.
- It ends with a report (READY, SET YOURSELF, NEEDS ACCESS, OPTIONAL) and
  exits 1 while a required variable isn't ready.
- Without a terminal it never asks (`--non-interactive` is implied)
  instead of failing.

## Commands

| v4 | v5 |
|---|---|
| `envshield undeclared A B` | `envshield check --since A --code-only` |
| `envshield undeclared --sarif` | `envshield check --since REV --code-only --sarif` |
| `envshield import FILE` | `envshield init --from FILE` |
| `envshield install-hook` | `envshield hook install` |
| `envshield uninstall` | `envshield hook remove` |

The old names still work through v5, print the new form, and are hidden
from `--help`.

- **Running a command inside a service's directory no longer narrows it to
  that service.** `check`, `doctor`, `schema diff` and `schema sync` cover
  every service unless you pass `--service`.
- **Plain `scan` is secrets-only.** Its exit code no longer reflects
  undeclared reads, and it no longer fails on a broken service setup;
  `check` reports both. `scan --staged` (the pre-commit hook) still blocks a
  new undeclared read. `scan --json` keeps an empty `undeclared_variables`.
- **`schema diff` against a revision with no contract** reports "Contract
  introduced" and exits 0, instead of listing every variable as breaking.
- **`init` never writes a framework template.** With nothing to read, the
  contract starts empty and is filled from the code's reads.
- **`init` marks more variables secret:** `*_CREDENTIALS`, `*_PASSPHRASE`,
  and a URL with a password in it.

## New, and opt-in

None of these change anything until you use them.

- **Environments:** `environments: [staging, production]` in
  `envshield.yml`, `requiredIn = [...]` in the contract, `--env NAME` (or
  `ENVSHIELD_ENV`) on `check`, `explain` and `doctor`, and
  `environment:` on a manifest entry.
- **Deploy-time check:** `envshield check --runtime --env production`.
- **CI on changes:** `check --since REV` (only new undeclared reads fail)
  and `--code-only` (no `.env` needed), plus a GitHub Action and
  pre-commit hooks.
- **Secret managers:** `secrets.run` in `envshield.yml`,
  `check --with-secrets`, `envshield secrets allow/revoke`.
- **One project contract:** a top-level `schema:` in `envshield.yml`.
  `init` creates one for a new project. An existing project with one schema
  per service keeps working; `doctor` suggests `envshield schema merge`,
  which combines them only if no verdict changes.
- **Coding agents:** `envshield agent install` and `envshield agent guide`.

## Generated loaders

Unchanged for an existing schema. A variable that isn't required in every
environment (`requiredIn`) is optional in the generated loader.

## What stays the same

- Single-service projects, one-schema-per-service projects, a shared schema
  named by each service's `schema:`, `extends`, `completeness: union`,
  `config_source` and `additional_source_roots` all load and behave as in
  v4 (except that a value EnvShield can't see is now unverified, as above).
- Exit codes: 0, 1, 2.
- Installed Git hooks.
