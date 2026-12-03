# Changelog

All notable changes to this project are documented in this file.

## [5.0.0] - 2026-12-03

Every service and every deploy gets the configuration it needs, and you find out before something breaks. `check` never calls a value valid unless it read it, a variable can be required in some environments only, a deploy can check its own environment before the application starts, one contract serves the whole project, `setup` works with your secret manager, and coding agents run the same check after every edit. Upgrading: [docs/migration-v5.md](docs/migration-v5.md).

### Behavior changes
These can make a `check` that passed on 4.x fail. Exit codes are unchanged (0 pass, 1 fail, 2 usage error).
- **A value EnvShield can't see fails the check.** A Compose `${VAR}` (with any operator) or bare `KEY` (`host_forward`), a Kubernetes Secret or ConfigMap outside the manifest or a reference or encrypted value in a file such as `op://...`, SOPS `ENC[...]`, dotenvx `encrypted:...` (`external_reference`), and a key in a Kubernetes Secret in the same manifest (`value_not_inspected`) are "could not verify" and exit 1. Accept a specific reason with `--accept-unverified=REASON`; there's no `all`.
- **A Compose fallback is not the value.** `${VAR:-x}` is `host_forward`; it's invalid (`invalid_fallback`) only when `x` itself breaks the contract.
- **`requiredIf` with a `defaultValue` is conditional.** A default no longer makes it always required.
- **A `requiredIf` trigger EnvShield can't read** makes the variable "could not verify" (`ambiguous_requirement`), which can't be accepted.
- **A schema `defaultValue` holding a credential** (a password in a URL or connection string) fails to load, and the pre-commit scan blocks committing one.
- **`check --json` is report v2** (`report_version: 2`): a verdict and reason code per variable and source, `summary`, `errors`/`invalid`/`unverified`, `findings` and `gate`. The v1 fields are kept. `success` is `true` only for a valid verdict.
- **`setup` updates files in place.** No whole-file overwrite prompt; it keeps every existing value including an explicit empty one, never copies a secret from `.env.example`, writes a default only for an absent variable, writes each file once atomically, and exits 1 while a required variable isn't ready.
- **Commands cover every service unless `--service`.** Running a command inside a service's directory no longer narrows it.
- **Plain `scan` is secrets-only.** Its exit code no longer reflects undeclared reads or a broken service setup; `scan --staged` (the hook) still blocks a new undeclared read.
- **`init` writes no framework template** and marks `*_CREDENTIALS`, `*_PASSPHRASE` and a URL with a password as secret.

### Added
- **Five verdicts:** valid, invalid, could not verify, not required, error, each with a reason code, and the exit code as the gate on them. `--accept-unverified=REASON[,REASON]`, with "PASSED WITH UNVERIFIED VALUES" in the output.
- **Environments:** `environments:` in `envshield.yml`, `requiredIn = [...]` in the contract, `--env NAME`/`ENVSHIELD_ENV` on `check`, `explain` and `doctor`, and `environment:` on a manifest entry. `schema diff`, `explain` and `generate` say which environment a requirement applies to.
- **`check --runtime`:** checks the environment it runs in and nothing else, for the last step before an application starts (`--project DIR`, `ENVSHIELD_SERVICE`).
- **`check --since REV`:** only reads added since `REV` fail, and only the files changed since `REV` are read. `--code-only` needs no `.env`; `--sarif` prints SARIF 2.1.0 for Code Scanning.
- **One project contract:** a top-level `schema:` in `envshield.yml`. `init` creates one, seeded from your config, the code's reads, the services it finds and their manifests; `service add`, `service discover`, `init --from` and `init --force` only append to it.
- **`schema merge`:** turns one-schema-per-service into one contract, refusing conflicts and any merge that changes a verdict. `doctor` suggests it.
- **Secret managers:** `secrets.run` (any tool's run command, with a `{command}` placeholder), `source =` per variable, `check --with-secrets`, `envshield secrets allow/revoke`. EnvShield never fetches, stores or copies a value.
- **`setup` report:** READY, SET YOURSELF, NEEDS ACCESS, OPTIONAL per variable; `--non-interactive`, implied without a terminal.
- **Coding agents:** `envshield agent install` (an `AGENTS.md`/`CLAUDE.md` section, a Claude Code and Codex hook that runs `check --since HEAD --code-only` after each edit, and Claude Code allow rules) and `envshield agent guide`.
- **GitHub Action** (`uses: rabbilyasar/envshield@v5.0.0`) and **pre-commit hooks** (`envshield-check`, `envshield-undeclared`).
- `scan` lists every file it skipped, with a reason (`skipped`, `symlinks_not_followed`), and a skip makes the result incomplete.

### Deprecated
- **`envshield undeclared`** (use `check --since REV --code-only`) and **`envshield import`** (use `init --from FILE`). Both still work, are hidden from `--help`, print the new form, and will be removed in v6.

### Fixed
- `init` and `init --from` never write a credential into the schema as a default (BL-208, P0), and `init --from FILE --interactive` never shows a value it reads (BL-224, P0).
- A mounted `.env` (a named pipe) that nobody serves no longer hangs `check` or `doctor` (BL-214); as a Compose `env_file` it's "could not verify".
- `schema diff` never prints a secret's or credential's default (`redacted: true`), reports a changed `source`, names each environment's reason, and reports "Contract introduced" (exit 0) for the pull request that adopts EnvShield.
- Project text (descriptions, names) is printed as written, never as Rich markup.
- `init` no longer marks a read inside `try: ... except KeyError` as required.
- `setup --non-interactive`, `init --yes` and `service discover --yes` never offer the Git hooks.
- Output tables wrap instead of truncating in CI logs.

### Documentation
- The README and website open with the problem EnvShield solves, then the solution and its three stages. New: [docs/migration-v5.md](docs/migration-v5.md). The demo is re-recorded.

### Known limitations
- SARIF locations are relative to the EnvShield project, so Code Scanning places them correctly only when `envshield.yml` is at the repository root (#143).

## [4.9.1] - 2026-10-15

### Fixed
- **No more warning on install.** EnvShield required `typer[all]`, an extra current Typer no longer has, so `pip install envshield` warned about it. It now requires `typer>=0.16`.
- **No more broken installs with an old Typer.** The previous minimum (Typer 0.9) doesn't work with current Click, so a project that already pinned an older Typer could end up with a broken EnvShield. 0.16 is the oldest version that passes the full test suite.

## [4.9.0] - 2026-10-15

A shorter, stage-grouped command list, and documentation that leads with what EnvShield catches.

### Changed
- **`--help` groups commands by stage:** Onboarding (`init`, `setup`), Development & deployment (`check`, `undeclared`, `hook`) and Supporting (everything else).
- **`hook remove` reports what it did:** the hook paths it removed, any hook it left alone and why, and the project files it preserved, as `uninstall` did. Its "nothing to remove" message changed accordingly. It still exits 1 outside a Git repository.

### Deprecated
- **`envshield install-hook`** (use `envshield hook install`) and **`envshield uninstall`** (use `envshield hook remove`). Both still work unchanged, are hidden from `--help`, and print a one-line warning to stderr. They will be removed in v6.

### Documentation
- The README now leads with what EnvShield catches at each stage, with a recorded demo and a section for AI coding agents, and documents shared schemas. The demo can be re-recorded from `scripts/demo/`.

## [4.8.1] - 2026-10-14

A security fix for 4.8.0 and earlier.

### Security
- **Parsing your Python files no longer prints their source lines (BL-182, P0).** A Python file containing an invalid escape such as `"\d"` made Python print a `SyntaxWarning` quoting the line. `check`, `check --json`, `scan`, `scan --json`, `undeclared` and `explain` let it through, so a hardcoded secret on that line was printed in full to the terminal and CI logs, bypassing `scan`'s redaction. Warnings are now suppressed while EnvShield parses user code. **Affects 4.8.0 and earlier.**

### Fixed
- **`PYTHONWARNINGS=error` no longer hides a file's environment reads.** The same warning, turned into an error, made discovery treat the file as reading nothing, so `check` could pass a file that reads an undeclared variable.

### Known limitations
- **Correction to 4.8.0's notes:** unverified manifest values are named in the human `check` output only when nothing else in that source fails; `--json` always lists them in `summary.unverified` (BL-178, fixed in v5).

## [4.8.0] - 2026-10-14

One schema shared by several services, `check` on a single evaluator with a versioned JSON report, and a set of fixes so that `check` no longer reports confidence it doesn't have. Includes a security fix (BL-154) for every version up to 4.7.4.

### Added
- **Shared system schema.** One hand-maintained `env.schema.toml` can serve several registered services. A variable can be granted to specific services (`services = ["api", "worker"]`) with per-service overrides (`[PORT.services.api]`); each service is checked against its own projection. An unscoped secret in a shared schema is an error. Services sharing a schema need an explicit `dir:` (`service add` writes it); `import` and `init --force` refuse to rewrite a shared or scoped schema. See `docs/architecture/shared-system-schema.md`.
- **Shared physical files.** Services that write the same `.env`/`.env.example` (via `local_file`/`example_file`) are checked against the union of their contracts for that file.
- **Out-of-scope reporting.** A variable defined in the shared schema but granted only to other services is reported as out of scope, distinct from an undeclared extra. It still fails as an extra; nothing is granted by it.
- **Runtime hook coverage.** Installed hooks no longer embed service names or paths; the current `envshield.yml` is resolved when the hook runs, a change to any file in a schema's `extends` chain checks every service on that schema, and `hook status` reports live coverage. Pre-commit fails closed if it can't resolve the topology.
- **`check --json` report.** A versioned, value-free `reports` entry per service (`report_version: 1`): sources, per-variable status and validity, code references, and a summary. Existing `success`/`results`/`combined` keys are unchanged.
- **`summary.unverified` and the `not_visible` status (F1, F2, F4, F7).** A value EnvShield never saw — a Kubernetes `secretKeyRef`/`configMapKeyRef` to an object outside the manifest, a Secret key in the same manifest, a Compose `${VAR}` or bare `KEY`, or a Compose `${VAR-x}`/`${VAR:-x}` fallback — is reported `valid: null` with source status `not_visible` and listed in `summary.unverified`, instead of `valid: true`. The human output names these variables instead of saying "perfectly in sync". The exit code is unchanged (see Known limitations).
- **`required = false`** declares an unconditionally optional variable.

### Behavior changes
- **Schema keys and types are validated (D-2).** Unknown field keys (including typos), unknown `type` values, invalid variable names (`BAD-NAME`) and `required` combined with `requiredIf` were silently accepted; loading such a schema now fails with a `SchemaValidationError` naming the key. `schema diff` at a past revision is not validated, so history stays readable.
- **`check` fails on an undeclared variable the code reads (D-7).** Without an explicit file, `check` now scans the service's own source files (the same set the pre-commit `scan` checks) and fails on a high-confidence read of a variable the schema doesn't declare. A project with such reads that passed `check` before now fails it. Medium-confidence and dynamic reads are reported, never failures.
- **An unseen `requiredIf` trigger no longer drops the requirement (F3).** When the trigger's value is one EnvShield can't see (see `not_visible` above), a dependent variable that is absent or blank is now `unresolved` and fails (exit 1), naming the trigger. Before, it was silently not required and `check` passed. An empty, absent or concrete trigger behaves as before.
- **An empty optional value is validated (F6).** `PORT=` with `type = "port"` and `required = false` used to pass; it is now invalid. An empty unconstrained string is still valid, and a `pattern` that matches `""` still passes. A required empty value is reported `blank` as before.
- **Generated TypeScript rejects an empty number (F8).** `int`, `float` and `port` fields used `z.coerce.number()`, which turns `""` into `0`. They now reject an empty string before coercion, so code that relied on an empty value parsing as `0` gets a validation error. Defaults and numeric strings are unchanged; works on zod 3 and 4.

### Fixed
- **The JSON report no longer says `valid: true` for a blank value (F5).**
- **A failed permission change no longer empties an existing secrets file (BL-162).** A regression introduced by the BL-154 fix and never released: if setting `0600` on an existing file failed, its content had already been truncated. Truncation now happens only after the permission change succeeds, and a failed read or write in `setup`/`schema sync` raises instead of reporting success. Hook installation works where `os.fchmod` is unavailable.
- **`scan --service` scopes files by ownership.** A nested service's files are no longer checked against the parent's schema, and a root service is scoped.
- **Schema loading:** `defaultValue` now means the same thing in `explain` and `schema diff` as in `check` (BL-149); accepting the enforcement override no longer passes findings that can't be overridden (BL-151); `service discover` no longer silently repoints an existing service (BL-152); `setup` no longer falls back to an empty schema when the schema fails to load (BL-153).
- **Discovery:** JS/TS matches inside comments and strings are no longer reported (BL-155); dynamic reads are reported instead of disappearing (BL-156); pydantic `BaseSettings` fields are visible to `check`/`explain` (BL-157).
- **`service add --schema` no longer discards the `DIRECTORY` argument (BL-135).**

### Security
- **EnvShield no longer writes through repository-controlled symlinks (BL-154, P0).** A repository could commit `.env` (or any file EnvShield writes) as a symlink to a file outside the project; `setup`, after an "Overwrite?" prompt, then wrote every collected value — secrets included — into that outside file. Every writer (`setup`, `schema sync`, `generate`, `import`, `init`, `service add`/`remove`, hook install) now refuses a symlinked target, a symlinked parent directory, a non-regular file, or a path outside the project, and sets `0600` on the open file rather than by path. **Affects 4.7.4 and earlier.** A project that keeps a written file as a deliberate symlink must replace it with a regular file; an explicit output path outside the project is refused.

### Known limitations
- **Unverified manifest values pass the v4 gate.** When a deployment manifest only *points* at a value — a Kubernetes `secretKeyRef`/`configMapKeyRef` to an object outside the file, a Secret key in the same file, a Compose `${VAR}` or bare `KEY`, or a `${VAR-x}`/`${VAR:-x}` fallback — EnvShield can't see the deployed value. `check` reports these variables as unverified (`valid: null`, status `not_visible`, listed in `summary.unverified`, and named in the human output), but they still pass: exit code and `success` are unchanged. A fallback that itself violates the contract still fails. Making the gate act on unverified values is planned for v5.
- **The BL-162 fix has not been run on Windows.** Where `os.fchmod` is missing (Windows before Python 3.13) the code skips it; this path is tested on Linux by simulation only.
- **CI runs on Ubuntu only** (Python 3.10–3.12).

## [4.7.4] - 2026-09-17

UX and multi-service correctness fixes found while dogfooding EnvShield on a real multi-service project.

### Fixed
- **Undeclared-variable suggestions now give a concrete next step.** `envshield scan`, its `--staged --enforce` commit-abort path, and the dedicated `envshield undeclared` subcommand's missing-declaration message all ended with a vague "add these to your schema" suggestion (or, for `undeclared`, no suggestion at all). They now point at manual review and edit of `env.schema.toml` (hand-edited, not generated) followed by re-running the same command to confirm — and deliberately never suggest `schema sync`, which only ever propagates an already-declared schema variable outward, not a newly-discovered undeclared one inward.
- **`example_file` is now paired with a non-`.env` local file when found (BL-133).** Service auto-detection (`envshield service discover`) could find a real local file under a non-`.env` name (e.g. Next.js's `.env.local`) without ever checking for its matching `<name>.example` template, leaving Template Sync (`doctor`, `schema sync --check`, the pre-commit hook) pointed at a default `.env.example` that didn't exist. `service add`/manual `envshield.yml` registration also now warns when `local_file` is overridden without a paired `example_file`.
- **`envshield hook status` now detects a stale installed hook (BL-134).** A hook installed before a service was added to `envshield.yml` (and therefore missing that service's block) previously reported as a plain installed checkmark with no indication anything was out of date. It's now reported as stale, with a pointer to `hook install --yes` to refresh it — informational only; `hook install`/`hook remove`'s own exact-match ownership safety checks (BL-119/BL-120) are unchanged.

## [4.7.3] - 2026-09-16

CI hardening release. Fixes test failures in CI environments and adds classifier module to secret-scanning exclusions.

### Fixed
- **Test suite compatibility with narrow terminal environments.** The `test_import_help_lists_as_local_values_option` test assertion was fragile to terminal width variations — in narrow terminals (like CI), Rich's help rendering would truncate or wrap `--as-local-values` across lines, causing the substring assertion to fail. The test now normalizes output (strips ANSI codes, removes box-drawing characters, collapses whitespace) and checks for a distinctive phrase from the option's help text that survives even aggressive truncation.
- **CI self-scan now excludes the classifier module.** EnvShield's context classifier contains documented example API keys in docstrings (e.g., `'sk_live_abc123'`) for illustration purposes. The CI secret-scanning step was correctly detecting these as potential secrets. The classifier module is now added to `.github/envshield.ci.yml`'s exclusion list alongside other pattern-definition modules.

### CI
- All formatting and lint issues in the classifier, tests, and scanner modules have been resolved for CI compatibility.

## [4.7.2] - 2026-09-16

Major feature release: Git hook enforcement with context-aware classification.

### Added
- **Git hook enforcement with interactive override (M7).** `envshield scan --staged --enforce` now applies a classification-based enforcement policy:
  - **Clearly code-shaped** patterns (type annotations, function keyword arguments, identifier references) are suppressed by the classifier.
  - **Ambiguous** findings (insufficient syntactic context) block without override.
  - **High-confidence secrets** (string literals matching secret patterns) block by default but offer an interactive override for local commits with explicit `COMMIT ANYWAY` confirmation.
  - In non-interactive environments (CI), high-confidence findings block with no prompt.
  - Raw secret values are never displayed in enforcement output.

- **Context-aware classifier for Generic API Key detection.** Python secret candidates are now analyzed for syntactic context using a lightweight tokenizer. Patterns like `key=CONSTANT`, `api_key: str`, or `func(token=CONFIG_VAR)` are classified as code rather than secrets, while `key="sk_live_..."` string literals remain detectable. This reduces false positives on ordinary code patterns without broadly suppressing secret-shaped values.

### Fixed
- **Function-local `from os import getenv`/`environ` discovery (BL-132).** The Python discovery engine now recognizes environment access through locally-imported names (`from os import getenv` followed by bare `getenv()` calls), not only module-qualified forms (`os.getenv()`).

## [4.7.1] - 2026-09-08

A correctness patch for Git hook installation and removal, a new command
for safely stepping back out of a project, and a hardening pass on the
release pipeline itself.

### Added
- **`envshield uninstall`** — a project-level command that removes
  EnvShield's Git hook integration while preserving your project
  configuration. It never deletes `envshield.yml`, any `env.schema.toml`,
  `.env.example`, or any registered local configuration file, regardless
  of whether EnvShield originally created them. The only thing it ever
  deletes is a Git hook whose content exactly matches what EnvShield
  would generate right now — the same ownership rule `hook remove`
  already uses, reused directly rather than reimplemented. A
  hand-modified hook, a foreign hook (including one that happens to
  contain EnvShield's marker comment), or a hook that's gone stale
  relative to the current `envshield.yml` is left in place and reported,
  never deleted. `--yes` skips the confirmation prompt only — it never
  overrides the ownership check. There is no `--force` and no `--purge`;
  `uninstall` is deliberately not a "delete everything EnvShield ever
  created" command.

### Fixed
- **Implicit hook installation (`init`, `setup`, `service discover`) could
  re-touch and re-prompt for an already-present hook merely because the
  *other* hook was missing** — installing pre-commit while only post-merge
  was missing, for example, and vice versa. It now installs only whichever
  hook is actually missing.
- **A hook's ownership was decided by whether it merely contained
  EnvShield's marker comment, not by whether its content actually matched
  what EnvShield would generate.** A hand-modified EnvShield hook, or a
  hand-written hook that happened to contain the same marker comment, was
  treated as safely owned on that basis alone. `hook install --yes` could
  therefore silently overwrite it with no warning. Overwrite decisions now
  require an exact match against the hook content EnvShield would generate
  right now; anything else is treated the same as a genuinely foreign hook
  (protected, with a warning in non-interactive mode).
- **`hook remove` used the same marker-only check to decide what to
  delete**, with the same risk on the deletion path — a modified or
  coincidentally-marked hook could be silently removed. It now applies the
  identical exact-content check before deleting a hook.

### Known limitation
An EnvShield-generated hook that has gone stale relative to a
since-changed `envshield.yml` (for example, after registering a new
service) will no longer be recognized as an exact match, so it will not be
silently regenerated or removed — it is left in place, and must be
refreshed manually (`hook install --yes --force`, or delete and
reinstall). This is a deliberate, conservative tradeoff: an automatic
stale-hook refresh is not implemented in this release.

### CI
- **The tag-triggered PyPI publish workflow now runs the same
  release-quality checks as the main CI pipeline, across the same
  supported Python versions (3.10, 3.11, 3.12), before a release is
  eligible to publish.** Previously, the publish workflow's own test job
  only ran the unit test suite on a single Python version — a real
  regression in linting, formatting, or EnvShield's own repository
  self-scan on the tagged commit could reach PyPI without being caught by
  the publish workflow itself. Publishing is unchanged in every other
  respect: it remains a separate workflow from the main CI pipeline, not
  merged into it, and no branch protection rule or external status check
  was added — this only closes the gap in what the publish workflow's own
  pre-publish check actually verifies.
- **`.github/envshield.ci.yml`'s secret-scanning exclusions now also cover
  `BACKLOG.md`.** It quotes illustrative secret-shaped and connection-
  string-shaped example text as part of documenting real findings — the
  same category of false positive already excluded for `README.md` — and
  was tripping the CI pipeline's own EnvShield self-scan step.

## [4.7.0] - 2026-09-03

A feature and correctness release. Adds multi-source schema completeness for
services whose configuration is genuinely split across more than one
registered source, shared-library visibility for source discovery, and
Flask configuration-object recognition — alongside a security fix and a set
of Docker Compose / Kubernetes deployment-manifest correctness fixes found
through real-world adoption dogfooding.

### Security
- **A malformed Docker Compose file's YAML parse-error message could echo a
  fragment of the offending line's real content**, including a secret-shaped
  value, into the raised error message — surfaced wherever that error reaches
  the user (`check`, `doctor`, `explain`, `--json`). The message is now built
  only from the parser's structural failure description and line/column
  numbers, never from the raw exception text.
- **A Docker Compose `env_file:` reference could read a file outside the
  project boundary** (`env_file: ../../outside.env`, or a symlink resolving
  outside the project) with no containment check. Now validated the same way
  every other path in `envshield.yml` already is, symlink-safe.
- **A self-referencing `extends` chain built from a symlink was not detected
  as a cycle** — the existing cycle check compared paths lexically, which a
  symlink can satisfy while its real target still points back at an ancestor.
  Now resolved via `os.path.realpath`, so the cycle is caught immediately
  with a clear error instead of eventually failing on the operating system's
  own symlink-depth limit.

### Added
- **`completeness: union`** — an opt-in, per-service `envshield.yml` setting
  for a service whose real configuration is split across more than one
  registered source (e.g. some variables set in a local config file, others
  in a deployment manifest). `check`/`doctor` validate the *combined*
  presence of all registered sources instead of expecting each one to be
  independently self-sufficient. See
  [Multiple sources per service](README.md#multiple-sources-per-service-completeness-union).
- **`additional_source_roots`** — an opt-in, per-service `envshield.yml`
  setting that widens `undeclared`/`explain`'s discovery scope to cover
  extra directories outside a service's own — for a shared internal library
  imported by several services, whose environment reads were previously
  invisible to every one of them. See
  [Discovering reads in a shared library](README.md#discovering-reads-in-a-shared-library-additional_source_roots).
- **`explain` recognizes Flask's `current_app.config[...]`/`.get(...)`
  reads** (including the common `from flask import current_app as <alias>`
  import form), reported at medium confidence. `explain`-only by design —
  never affects `undeclared`'s or `scan`'s pass/fail signal.

### Fixed
- **Docker Compose's no-colon `${VAR-default}` interpolation form was not
  recognized at all** — only `${VAR:-default}` (with a colon) resolved
  correctly; the no-colon form fell through to the literal, un-interpolated
  template text, which could then fail schema validation on syntactically
  valid Compose.
- **Kubernetes `envFrom.prefix` was ignored** — a key pulled from a same-file
  ConfigMap/Secret was reported under its own unprefixed name (which the
  container never actually receives) instead of the prefixed name it's
  actually injected as.
- **Kubernetes `secretKeyRef`/`configMapKeyRef` were never checked against
  the referenced Secret/ConfigMap's actual keys** when that object is
  defined in the same manifest — a broken key reference (which fails the
  pod at apply-time in real Kubernetes) was reported identically to a
  genuinely-satisfied one. Now cross-checked when the referenced object is
  local to the manifest; a reference to an object outside the manifest is
  unchanged, since its keys aren't knowable.
- **Kubernetes `initContainers` were invisible entirely** — not inspected,
  and not even selectable via `--container`. An init container's own
  required configuration can now be checked by explicitly targeting it with
  `--container <name>`; default (no-flag) selection is unaffected and still
  resolves to the pod's main container(s) exactly as before.
- **`service add` silently dropped previously-set fields** (`description`,
  `local_file`, `example_file`, `config_source`) when called again for an
  already-registered service with a different subset of flags. Now merges
  into the existing entry, matching `add_manifest`'s already-additive
  behavior.
- **`explain` on an undeclared variable failed with a bare error** instead of
  showing what it could — source-code usages and manifest references are
  now reported for an undeclared variable the same way they are for a
  declared one, with the report explicitly noting it isn't in the schema
  yet.
- **Secret-keyword classification missed the `_PASS` abbreviation**
  (`DB_PASS`, `REDIS_PASS`, and similar) — `import`/`service discover` now
  classify these as secrets automatically, matching the existing
  `_PASSWORD` recognition.
- **Python source discovery missed `from os import getenv` / `environ` plus
  a bare `getenv(...)`/`environ[...]` call** — only the qualified
  `os.getenv(...)`/`os.environ[...]` forms were recognized. Both import
  styles are now recognized identically by `scan`, `undeclared`, `explain`,
  and `import`.

### Performance
- **`scan`'s secret-pattern matching now compiles its regular expressions
  once**, at import time, instead of on every line of every scanned file —
  roughly a 22% reduction in repo-wide `scan` time on a large monorepo.
  Scan results are unchanged; this is purely an internal hot-path fix.

### Packaging
- **The built wheel no longer includes the `envshield.tests` package.**
  Purely a size/hygiene fix — no secret or sensitive content was ever
  present in the excluded test files.

## [4.6.2] - 2026-08-30

A correctness patch. Fixes a silent false-clean in `schema sync --check` —
and, because the installed pre-commit hook calls nothing else for this
check, in the hook itself — for any service whose local configuration file
is a Python module.

### Upgrade impact
`schema sync --check` and the pre-commit hook now actually inspect whether
a Python-based local configuration file (`local_file` ending in `.py`)
covers the schema's declared variables, instead of always reporting
success. A project that was relying on this check passing, rather than on
the file genuinely being in sync, will now see it correctly fail until the
file is updated — this is the fix, not a regression.

### Fixed
- **`schema sync --check` reported a Python-based local configuration file
  as in sync with the schema regardless of whether it actually was, and the
  installed pre-commit hook inherited the same false-clean.**
  `_check_example_file_sync`'s `.py` branch returned success unconditionally,
  without ever loading the schema or the file's declared variables. That
  was true only inside `doctor`'s own multi-check suite, where a companion
  "Local Environment Sync" check already caught real drift — and false the
  moment the same function was reused standalone by `schema sync --check`,
  which runs no companion check. Proven live: an ordinary schema edit adding
  a new required variable, with the `.py` local file deliberately left
  un-updated, committed cleanly through a real installed hook and a real
  `git commit`. The `.py` branch now delegates to the same coverage check
  `doctor`'s "Local Environment Sync" already performs, so `schema sync
  --check` and the pre-commit hook now correctly fail exactly when `doctor`
  already would. Plain `schema sync` (write mode, without `--check`) was
  never affected — it already wrote missing variables correctly. Non-`.py`
  local files (`.env`/`.env.example`) were never affected.

## [4.6.1] - 2026-08-30

A security and correctness patch. It carries the first release of four fixes
that were committed after 4.6.0 was tagged but never published, plus two found
by a production-repository adoption audit — most importantly, `envshield
schema diff` with no arguments reported the contract diff backwards in 4.6.0,
classifying a newly added *required* variable as a non-breaking removal and
letting `--fail-on` exit `0` on it.

### Security
- **A schema field marked `secret = true` with a real `defaultValue` no longer
  loads.** That value was previously written verbatim into `.env.example`,
  generated Python (`pydantic-settings`), generated TypeScript (`zod`),
  `explain`'s output, and `check`'s "Missing in Local" table — every one of
  them a surface `secret` exists to keep values out of, and the first three
  committed to the repository. Such a schema is now refused at load, naming the
  offending fields but never their values. To upgrade: remove the
  `defaultValue`, or unset `secret` if the value genuinely isn't sensitive.

### Upgrade impact
Every change below fixes a defect, and none removes a command, flag, or output
field. But four of them necessarily make EnvShield refuse or fail something it
previously accepted, because accepting it was the bug. Read these before
upgrading a green pipeline:
- A schema with `secret = true` **and** a real `defaultValue` no longer loads
  (see Security above). Every command that reads that schema will now fail
  until it is corrected.
- `scan --staged` and `scan --json` now **exit non-zero when coverage was
  incomplete**, even with zero findings. A pre-commit hook or CI job that was
  passing over silently-skipped large files will now fail — which is the point,
  but it is a behavior change on upgrade.
- `scan`'s JSON gains a `complete` field alongside `clean`. Additive; a
  consumer asserting exact-dict equality on the result would need updating.
- Regenerated TypeScript config now **rejects** values outside
  `true`/`false`, where `z.coerce.boolean()` previously coerced anything
  non-empty to `true`. Already-generated files are untouched until you re-run
  `envshield generate`.
- A malformed or unreadable Python config file is now a hard error rather than
  a warning plus an empty result.

### Fixed
- **`envshield schema diff` with no arguments compared the wrong way round.**
  It passed the working tree as the baseline and `HEAD` as the target, so every
  uncommitted change was reported inverted: a newly added variable came back as
  `removed` / `informational`, and a deleted one as `added`. Because a required
  addition is the change this command most needs to classify as breaking, the
  inversion also made `has_breaking_changes` report `false` and let `--fail-on`
  exit `0` on a genuinely breaking uncommitted change — a silent false-clean in
  exactly the pre-commit position the no-argument form exists for. It now means
  `HEAD` -> working tree, matching the explicit two-revision form and
  `envshield undeclared`'s identical default. The explicit
  `schema diff REV_A REV_B` form was never affected.
- **Seeding a service's schema from a Python config module used a different
  definition of that file than `check` did.** When `envshield service discover`
  or `service add --import` seeded a schema from the same file it was
  registering as that service's `local_file`, the importer read it for
  environment *reads* while `check`/`doctor`/`setup`/`schema sync` subsequently
  read it for top-level *assignments*. On a real config-as-code module — many
  literal assignments plus a couple of `os.environ` reads guarding local
  overrides — the two disagreed completely, and the first `check` after
  adoption reported nearly every variable as both extra and missing. The
  reading is now chosen by the file's role, so a file registered as a local
  values file is seeded the same way every command that consumes it reads it.
  Standalone `envshield import` on a settings module that genuinely resolves
  its config from the environment is unchanged, and only *newly* seeded
  schemas are affected — an existing schema file is never rewritten.
- **A malformed or non-UTF-8 Python config file could produce a false clean.**
  `PythonParser` swallowed the parse failure, printed a warning to stdout, and
  returned an empty result — so `check --json` / `doctor --json` emitted a
  warning line *before* the JSON document (breaking `json.loads` on the output
  entirely) and, against a schema whose fields all have defaults, could report
  `"success": true` for a local file that could not be read at all. A parse
  failure is now a structured error with a non-zero exit, and a binary file no
  longer crashes with an uncaught `UnicodeDecodeError`.
- **`scan` reported `clean: true` while silently skipping files it never
  read.** Files over 1 MB were skipped without being counted, so a secret in a
  large file passed the pre-commit hook. Scan results now carry a `complete`
  flag alongside `clean`, incomplete coverage is reported explicitly, and it is
  fatal for `--staged` and `--json`.
- **Generated TypeScript turned the string `"false"` into `true`.**
  `z.coerce.boolean()` is JavaScript's truthiness coercion, so every non-empty
  string — including `"false"` and `"no"` — became `true` at runtime, inverting
  the declared intent of a boolean variable. A `bool` field now generates a
  parser accepting only a case-insensitive `"true"`/`"false"` and rejecting
  anything else, matching `schema_types.validate_value` exactly — so a value
  that was previously coerced to `true` is now a validation error. A bool
  field's default is emitted on the inner `z.string()` rather than appended
  to the chain, because zod 3 re-parses a default through the inner schema
  while zod 4 returns it as-is; the generated output is verified identical on
  zod 3.25.76 and zod 4.5.4. Generated Python was unaffected.

### Known limitations
Unchanged in this release, and documented here so they aren't mistaken for
regressions:
- A schema may still declare a `defaultValue` that its own `type` rejects
  (e.g. `type = "bool"` with `defaultValue = "no"`); `check` will report the
  schema's own default as invalid. Model `yes`/`no` flags as
  `enum = ["yes", "no"]`. A fix is written and held for the next minor
  release, since rejecting such a schema would break projects that currently
  load.
- `docker-compose.override.yml` and other Compose *delta* files cannot be
  registered as manifests — EnvShield validates each registered manifest as a
  complete deployment, so an override file reports the base file's variables
  as missing. Register only standalone manifests.
- `undeclared` and `explain` walk a registered service's own directory only,
  so environment reads inside a shared library that lives outside every
  service directory are invisible to them. `scan` is repo-wide and does see
  them. Registering the library as its own service closes the gap.

## [4.6.0] - 2026-08-19

This release completes the EnvShield **V1** product milestone: the schema-to-schema
contract diff, source-code configuration discovery, and source-to-contract change
analysis capabilities described in the project charter (Phases 2A, 2B, and 2C) are
now all implemented, alongside a full security-hardening pass and a set of
release-readiness fixes found during end-to-end validation.

### Added
- **`envshield schema diff [REV_A] [REV_B] [--service] [--json]`** — compares a
  service's schema contract between two Git revisions (or the working tree against
  `HEAD` with no arguments), classifying every added/removed/changed variable as
  breaking, security-sensitive, or informational. See
  [Contract diffing and CI enforcement](README.md#contract-diffing-and-ci-enforcement).
- **`envshield undeclared [REV_A] [REV_B] [--service] [--json]`** — reports
  environment-variable reads newly introduced in source code since a given revision
  that aren't declared in the schema, so a new configuration dependency can be
  caught before it's committed. Distinct from `scan`, which inventories every
  currently-undeclared read across the whole codebase regardless of when it was
  introduced.
- **Source-code configuration discovery for Python and JavaScript/TypeScript** —
  AST-based analysis for Python and pattern-based analysis for JavaScript/TypeScript,
  of where a variable is actually read in source (`os.environ`, `os.getenv`,
  `process.env`), independent of the CLI, powering `undeclared` and
  `explain`. Correctly scopes to a service's own directory in a multi-service
  project, with no cross-service attribution.
- **`envshield explain VARIABLE [--service]`** — reports everything EnvShield
  currently knows about one variable in one place: its contract, where it's
  declared (including through `extends`), what source code reads it, which other
  variables' `requiredIf` conditions reference it, and which registered deployment
  manifests declare it.
- **`doctor` diagnoses a per-service `manifests:` key** — this key was never valid
  at any version (deployment manifests are only ever read from a top-level
  `manifests:` list in `envshield.yml`), and was previously ignored silently
  instead of flagged.

### Fixed
- **Six security hardening fixes, closing the P0 release blockers from the
  2026-08-10 audit**, plus one related P1: `scan` no longer prints an unredacted
  secret value in a finding; a validation error message no longer leaks the value
  it's rejecting; `scan` no longer follows a symlink into arbitrary file content
  and reports it as a legitimate finding; a schema-sourced path (service name,
  description, schema path) can no longer be interpolated unescaped into a
  generated hook script or generated source file; a configured schema/local-file/
  deployment-manifest path is now checked for containment after resolving
  symlinks, not just lexically; a freshly-created local secrets file now gets
  `chmod 0600` instead of inheriting the process umask.
- **A Kubernetes manifest's unresolved `envFrom` reference (an external ConfigMap
  or Secret EnvShield can't read from the manifest alone) is now reported as
  unresolved** — distinct from both "missing" and "satisfied" — consistently
  across `check`, `doctor`, `explain`, and their `--json` output, instead of being
  misreported as a plain missing declaration.
- **`schema diff`'s two-revision form no longer hard-fails when the older revision
  predates EnvShield's adoption in the project** (no `envshield.yml`/schema existed
  yet at that revision) — it's treated as an empty contract so the diff still runs
  and reports every variable as newly added, instead of erroring. The default
  (no-arguments) form is unchanged and still errors, since there's no "older
  revision" to be lenient about.
- **`scan --service` no longer reports a false positive from another service's
  files.** Its default scan path now scopes to the named service's own directory
  (an explicitly-supplied path is never altered), closing a gap where the
  single-schema-for-every-file resolver used with `--service` could flag an
  unrelated service's variables against the wrong schema.
- **`setup` no longer reports "Configuration complete!" after a declined
  overwrite.** `run_setup` now reports whether it actually ran to completion, and
  the CLI checks that result before printing success.
- **A generated Python config module no longer duplicates its `pydantic` import
  line** when more than one extra import shares that module — all imports from
  the same module are now merged onto a single `from module import ...` line.
- **`scan` and `undeclared` always report a scanned file's path relative to the
  current working directory**, regardless of whether an absolute or relative path
  argument was given, instead of sometimes showing an absolute path.
- A deployment manifest failing `check` now suggests fixing the manifest itself,
  not running `envshield setup` (which only ever writes a local config file, never
  a deployment manifest).
- Multi-document Compose YAML and the long-form `env_file` mapping are now parsed
  correctly; a `.env`-style file with non-UTF-8 bytes no longer crashes parsing.
- Pre-commit/post-merge hook checks use exact-line matching instead of a loose
  grep, closing a gap where one service's change could spuriously trigger
  another's hook.
- A service's legacy `path:` key (pre-4.5.0, moved to `schema:`) is now
  distinguished from a genuinely nonexistent service instead of being reported
  identically.

## [4.5.1] - 2026-08-10

### Fixed
- **A schema variable with a `defaultValue` must now be explicitly present and non-blank** in the local file, Python `local_file`, and deployment manifests alike — a default only ever changed whether `setup` prompts for a value, never whether the file's own copy could be absent or blank. `check`/`doctor` flag it the same as a truly required variable, with the default named inline so the fix is obvious. See [Every field a variable can have](README.md#every-field-a-variable-can-have).
- **`init --force` no longer risks silently regressing a shared schema.** The real config source a schema was built from is now recorded and reused on re-runs instead of being re-detected from scratch (a real `.env` created later would otherwise always outrank the actual source, even drifted); re-scans only ever add to an existing schema, never drop or reclassify a variable it already declares. `doctor` gains a "Config Source Drift" check for a variable added to a sibling config file after the pin, detection skips a dotenv file EnvShield itself generated, and a config source with no recognizable environment-reading call at all is flagged. See [Maintaining EnvShield over time](README.md#maintaining-envshield-over-time).
- **Pre-commit and post-merge hooks now scope every check to the service actually touched**, not every registered service whenever any one schema changed — staging or merging only one service's schema could previously fail (or silently pass) another service's check that nothing in the change affected. Pre-commit also catches a template with unstaged changes when its schema is staged, closing a gap where running `schema sync` and forgetting to `git add` the result let a commit land with a stale, mismatched template anyway.
- **`scan` skips git-ignored files by default** — a real `.env` was being reported as "DANGER" even though it can never be committed; `--staged` is unaffected, since a force-staged ignored file is a real risk. `scan` also rejects a nonexistent path instead of silently reporting a clean scan, and tolerates a broken schema in one service without crashing the scan for every other service.
- `hook install --yes` now actually reaches the second, foreign-hook-overwrite confirmation instead of leaving it ungated (a real terminal got an unexpected extra prompt anyway; no terminal hit undefined input instead of the safe "warn and skip" path).
- `service add` rejects a nonexistent directory instead of registering a service pointing at nothing; `service remove` names any leftover files and points at what to run next when it was the last registered service.
- `generate` refuses to shadow an existing same-named package directory instead of silently breaking its imports.
- `setup` no longer accepts a blank answer for a variable that has to be present, and `schema sync` distinguishes a real change from an already-in-sync no-op instead of always claiming success.

## [4.5.0] - 2026-08-08

### Added
- **`envshield.yml` always registers at least one service.** A single-service project is now just the one-entry case of the same `services` map a multi-service project has, instead of a separate "rootless" shape — growing from 1 to N services is appending an entry, not a structural migration. A service's schema path moves from `path:` to `schema:` in `envshield.yml` (no backward-compat shim — an existing multi-service config needs updating), and deployment manifests move from a per-service `deployment_manifest` field to a top-level `manifests:` list, so one manifest naming several services isn't duplicated per entry and a service can validate against more than one manifest at once. Also adds `service remove` and schema `extends` composition. See [Command reference](README.md#command-reference).
- **Directory-context inference.** A command run from inside a registered service's own directory (e.g. `services/api/`) now scopes to that service automatically — no `--service`, no prompt. `envshield.yml` lookup also walks upward from the current directory looking for it, the way Git finds `.git`, instead of requiring you to stand at the exact project root. See [Monorepo: managing multiple services](README.md#monorepo-managing-multiple-services).
- **`envshield hook install` / `hook status` / `hook remove`.** A proper noun/verb group for git hooks, alongside the existing `service`/`schema` groups. The old flat `envshield install-hook` still works, identically to `hook install`. `hook status` reports which hooks are currently installed; `hook remove` deletes only hooks EnvShield itself installed, leaving anything else (Husky, a hand-written script) untouched. See [Git hooks](README.md#git-hooks).

### Fixed
- A command run without `--service` on a multi-service project, with no terminal attached (CI, a script, a piped invocation), used to either hang waiting for input that would never arrive or crash with a raw `EOFError` from the interactive "Which service?" picker. It now runs against every configured service automatically (for `check`/`doctor`/`setup`/`schema sync`) or fails with a clear "pass `--service` explicitly" error (for `generate`/`import`, which can't run against more than one target).
- `init`, `setup`, and `service discover --yes` could fully succeed — registering services, seeding schemas — and then exit 1 with a bare `Aborted.` anyway, because the hook-install offer that runs right after has its own confirmation prompt with no equivalent TTY guard. It now silently declines the offer instead of aborting when there's no terminal to ask on.

## [4.4.0] - 2026-08-07

### Added
- **`--json` on `check`, `doctor`, and `scan`.** Suppresses every Rich table/panel/progress-bar and prints exactly one JSON object to stdout instead, with exit codes unchanged (non-zero on any issue) — a drop-in for a CI gate, a dashboard, or an agent loop that needs to branch on the result instead of parsing colored text. Runs every configured service automatically (instead of the interactive "Which service?" picker) when multiple services exist and `--service` isn't given. `doctor` rejects `--json` combined with `--fix`, since an interactive confirm prompt has no place in a machine-readable mode. See [Machine-readable output](README.md#machine-readable-output---json).

### Fixed
- `generate` silently fell back to Python codegen for any detected project type with no TypeScript mapping — including Go, which has nothing to do with `pydantic-settings`. A detected ecosystem with no codegen target now errors and asks for `--lang` explicitly instead of guessing.
- CI's `ruff check .`/`ruff format --check .` ran with zero project configuration, at the mercy of whatever rule set and default line-formatting ruff's own (much broader, and steadily expanding) defaults happened to enable on that run's installed version — the actual reason CI's lint step had been silently red on every push since 2026-08-04, including the 4.2.0 and 4.3.0 releases. Pinned an explicit, deliberate rule selection and ruff version range, and applied a first-ever repo-wide `ruff format` pass (style only, no behavior change).
- envshield's own CI self-scan (`envshield scan . --config .github/envshield.ci.yml`) never actually ran either, for the same reason (a later step in the same job, aborted before reaching it). Running it for the first time surfaced real gaps in the exclude list — README's own documented example output, the `.gif/` demo-recording scripts, and envshield's own secret-detection source code (which will always self-trigger the generic-API-key pattern on its own implementation) are now excluded; none were real leaks.

## [4.3.0] - 2026-08-07

### Added
- **`init` now builds the schema from your real config, not just a template.** It looks for an existing `.env`, `.env.example`, or a recognizable Python config module first and runs the same real-variable analysis `import` does, classifying each as secret or not with a suggested default and inferred type. Only a genuinely fresh project with nothing to read yet falls back to the old fixed per-framework template.

### Fixed
- A malformed `envshield.yml` produced an unhandled traceback instead of a clean error — unlike a malformed `env.schema.toml`, which already got one. Added `ConfigParseError` to match.
- `generate`, `scan`, and `import --service` each had their own inline check for an unknown `--service` name, with inconsistent (or missing) "Available: ..." listings compared to `check`/`doctor`/`setup`/`schema sync`. All six commands now resolve `--service` the same way.
- `import` never resynced `.env.example` after writing a new/changed schema, so the tracked template could silently drift out of date. `import` now syncs it automatically when writing to the project's/service's real schema path.
- `service discover`/`service add` auto-attached a nearby `docker-compose.yml` to a service directory without checking that the service was actually declared in it — a shared root compose file with exactly one container was silently wired up to every discovered service regardless of whether it belonged there. Auto-attachment now requires a name match; an explicit `--deployment-manifest` is unaffected.

## [4.2.0] - 2026-08-06

### Added
- **Richer schema types.** A variable in `env.schema.toml` can now declare `type` (`string`, `int`, `float`, `bool`, `port`, `url`, `email`), `enum` (a list of allowed values), and `pattern` (a regex constraint) — enforced by `check`, `doctor`, and `setup`, and reflected in generated Python (`AnyUrl`, `EmailStr`, `Literal[...]`, `Field(pattern=..., ge=1, le=65535)`) and TypeScript (`z.string().url()`, `z.string().email()`, `z.enum([...])`, `.regex(...)`) config code. A variable can also declare `requiredIf = { var = "OTHER_VAR", equals = "true" }` to be required only when another variable currently has a specific value, instead of unconditionally.
- **Deployment-manifest validation.** `envshield check` now accepts a docker-compose file or a Kubernetes manifest (Deployment/StatefulSet/DaemonSet/Job/CronJob/Pod, including multi-document files) in addition to a plain `.env` file, auto-detected by content. A new `--container` flag picks which service/container to validate when a manifest declares more than one — auto-resolved from `--service`'s name first, so it's rarely needed explicitly.
- **Schema composition.** A schema can declare `extends = "path/to/base.schema.toml"` (or a list, for multiple bases) to inherit variables from a shared base schema — for common variables (`LOG_LEVEL`, `SENTRY_DSN`, ...) duplicated across every service in a monorepo. Chained and multiple `extends` are supported; a variable defined in more than one place is fully overridden by whichever definition is closest to the schema actually being loaded.
- `service discover`/`service add`/`init` now auto-detect a docker-compose file (in the service's own directory, or the project root) and register it as that service's/project's deployment manifest automatically — no separate opt-in step.
- Once a deployment manifest is registered, `envshield check` validates it automatically alongside the local `.env` file in the same invocation (when no explicit file argument is given), and `doctor` gains a "Deployment Manifest" health check that's only shown at all when one is actually registered.
- `import` now infers a variable's `type` (`int`/`port`/`bool`/`url`/`email`) from its sample value wherever the shape is unambiguous, so a freshly-imported schema starts with real constraints instead of every variable defaulting to an unconstrained string. Never applied to a variable already classified as a secret.
- `setup` now re-validates a variable's *existing* value (not just whether it's present) — a value hand-edited into something the schema no longer allows (an enum typo, a bad URL) is re-prompted for, while everything already correct is left untouched. Enum fields are now selected from a picker instead of typed freehand, so an invalid enum value can no longer be entered in the first place.
- `doctor --fix` for "Local Environment Sync" now does something: it delegates to `setup`, which fills in whatever's missing, blank, or invalid.

### Fixed
- `check`'s and `doctor`'s missing/blank/invalid/extra comparisons were two separately-maintained implementations that could in principle drift out of agreement; they now share one function (`schema_manager.diff_against_schema`).

## [4.1.1] - 2026-08-06

### Fixed
- **Critical:** the "Generic API Key" and "AWS Secret Access Key" scan patterns required the value to be quoted (`KEY = "value"`), so they were completely blind to plain, unquoted `KEY=value` assignments — the conventional `.env` format this tool exists to protect, and the format most real secrets are actually committed in. Both patterns now also match the unquoted form, bounded so they can't start or stop mid-token.
- **Critical:** a service's `path` / `local_file` / `example_file` in `envshield.yml` was used verbatim, with no check that it stayed inside the project. Since `envshield.yml` is normally committed to the repo, a malicious or mistaken entry (an absolute path, or `../../../.ssh/authorized_keys`) could make ordinary commands like `setup` or `schema sync` read or overwrite an arbitrary file outside the project for any teammate who cloned it. These paths are now validated to resolve within the project directory, raising a clear error otherwise.
- `scan` silently skipped any file over 1MB, with no indication that coverage was incomplete — a real secret padded past the size threshold would pass the pre-commit hook unnoticed. Skipped files are now listed in a warning.
- The diff-aware scanning exclusion matched "new" lines by comparing line *text* against the full set of lines in HEAD, so a genuinely new line was treated as pre-existing whenever some unrelated line elsewhere in the file happened to have identical text (e.g. a repeated comment or template block). It now uses a proper positional diff.
- Generated TypeScript config's `Secret<T>` wrapper used TypeScript's `private` keyword, which is compile-time-only and still emits a plain, enumerable runtime property — so a bare `console.log(secret)` printed the real value in full, directly contradicting the wrapper's own doc comment. It now uses a true EcmaScript private field (`#value`) plus an explicit Node inspect hook, so default object inspection can no longer see it.
- Git hook install/checks (`install-hook`, `scan`'s hook installer, `doctor`'s hook check) hardcoded `.git/hooks`, ignoring a configured `core.hooksPath` (e.g. Husky) — silently installing or checking a hook Git never actually runs, with `doctor` falsely reporting it as active. They now resolve the real hooks directory via `git config core.hooksPath`.
- Overwriting an existing pre-commit/post-merge hook no longer just asks a generic yes/no — it now says whether the existing hook was installed by EnvShield or is foreign, and how many lines of unrelated logic would be deleted, before confirming.
- `file_updater.update_variables_in_file` (used by `schema sync`/`setup` when patching a non-dotenv local file) wrote dotenv values with no escaping at all, so a value containing a literal newline would split into extra physical lines — potentially injecting an unintended new assignment into the file. `setup`'s own dotenv writer had the same gap for embedded newlines despite already quoting other special characters. Both now escape embedded newlines/carriage returns.
- `doctor --fix`'s "Configuration Files" fix shelled out to a bare `envshield init` via `os.system`, which silently did nothing if the console script wasn't on `PATH` in whatever shell/venv `doctor` was run from, with no error surfaced either way. It now runs `init` via the current Python interpreter and reports a non-zero exit instead of swallowing it.
- Private-key detection only matched the `-----BEGIN ... PRIVATE KEY-----` header; it now also matches the `-----END-----` footer, in case one was stripped from a leaked key blob.
- Removed a stale, unused `[tool.bumpversion]` block from `pyproject.toml` that had drifted to a different version than the actual release config in `.bumpversion.cfg`.

## [4.0.1] - 2026-08-03

### Fixed
- `envshield check` and `envshield doctor` reported a required variable (no schema `defaultValue`) as in sync even when it was declared only as a blank placeholder — e.g. `SECRETS_ENCRYPTION_KEY = ""` checked into a Python config module ahead of a real per-developer secret. Both checks only looked at whether the key was *present*, never at its actual value, so a developer only found out it was unset when the app raised at runtime. Both now flag a required-but-blank variable distinctly (`Blank in Local`), the same way `setup` already treats it.

## [4.0.0] - 2026-08-03

### Fixed
- **Critical for multi-service projects:** `envshield schema sync` and `envshield setup` now resolve `.env.example`/`.env` inside each service's own directory (via `--service`), instead of always reading/writing a single root-level `.env.example`/`.env` regardless of which service was targeted. Previously, syncing or setting up two services from a monorepo root would silently overwrite the same file.
- `envshield doctor --service <name>` now actually checks that service's own schema path and env files. Previously it always checked the root `env.schema.toml`/`.env`/`.env.example`, so a healthy service could be reported as completely misconfigured.
- `envshield schema sync` / `setup` / `doctor` / `check` now actually implement the "Which service? (api / web / all)" selection the README already advertised: omitting `--service` on a multi-service project prompts you to pick one or run against `All services`, instead of silently defaulting to a single root-level file and ignoring every configured service. (`resolve_service()`/`resolve_targets()` in `service_manager.py` existed to do exactly this but were never wired into any command.) With only one service configured, it's now selected automatically -- no prompt needed.

### Added
- Per-service `local_file` / `example_file` overrides in `envshield.yml`, for projects whose local config isn't a dotenv file at all — e.g. a Python module like Flask's `config/env_config.local.py`. `schema sync` and `setup` detect the target format from its extension: a `.py` local file is never rewritten wholesale (it may contain real logic beyond simple assignments) — only missing or blank variables are patched or appended in place, and everything else in the file is left untouched.
- `envshield service discover [root]` — scans for service-like directories not already in `envshield.yml` (a dotenv file, or a recognizable Python config module like `config/env_config.local.py`/`config/settings.py`), and registers whichever ones you confirm, seeding each one's schema from its real current config (the same logic as `import`). Bootstraps a fresh multi-service `envshield.yml` from nothing, or extends an existing one — already-configured services are never re-suggested or touched. Deliberately requires an actual env-config signal, not just a generic project marker (`pyproject.toml`/`package.json`/`go.mod`), so a shared library package sitting next to your real services doesn't get mistaken for one.
- `envshield service add <name> <directory>` — registers one service by hand (with `--local-file`, `--example-file`, `--description`, and an optional `--import <file>` to seed its schema), for when you'd rather be explicit than rely on detection.
- `envshield service list` — prints every service currently configured, with its schema and local file paths.

### Fixed
- `envshield import`'s default-value suggestion was limited to a small hardcoded whitelist of variable names (`DEBUG`, `PORT`, `HOST`, ...) — importing a real project's config, whose non-secret variables are almost all project-specific, suggested defaults for essentially nothing (0 out of 59 variables on one real Flask config). Any non-secret variable with a concrete value now gets that value suggested as its default.
- `envshield scan` (and the pre-commit hook it powers, which always runs without `--service`) used to look for a single root `env.schema.toml` on a multi-service project, found none, and silently skipped the undeclared-variable check entirely — for every service, all the time. Each scanned file is now checked against whichever service's schema its own directory belongs to.
- `envshield import`/`scan` no longer misclassify frontend "intentionally public" env vars as secrets. `NEXT_PUBLIC_*`/`VITE_*`/`REACT_APP_*`/`NUXT_PUBLIC_*`/`GATSBY_*`-prefixed vars (and dotenvx's own `DOTENV_PUBLIC_KEY`) are inlined straight into the client-side bundle by design — e.g. `NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY` was getting `secret = true` purely because its name contains "key", which would wrap it in a masking `Secret<T>` in generated code and break the app. A real secret-shaped *value* still overrides this — only the naming convention's false-positive-by-keyword is suppressed. Also split the scanner's Stripe pattern to only match the `sk_` (secret) prefix, not `pk_` (publishable, meant to be public) — a publishable key sitting in committed frontend source was triggering a false "secret found" alarm.
- `envshield service discover`'s dotenv detection matched only a short fixed list of filenames (`.env`, `.env.local`, `.env.development`, `.env.dev`) and missed real, documented project conventions entirely: Mastodon's actual production file is `.env.production` (not on the list), Nx's per-target convention is multi-segment (`.env.<target>.<configuration>`, e.g. `.env.serve.development`). Detection now matches any `.env.*` file, and separately recognizes checked-in templates (`.env.example`, `.env.sample`, `.env.template`, `.env.dist`) as evidence when no real local file exists yet, seeding the schema from whichever was actually found.

## [3.1.1] - 2026-08-03

### Fixed
- **Critical:** `envshield scan --staged` (the pre-commit hook) now reads each file's actual staged content via the Git index, instead of the working-tree copy on disk. Previously, staging a secret and then editing it out on disk *without* re-staging would let the commit through — the hook scanned the clean working-tree file while the secret still shipped in the index.
- `envshield doctor` now exits with a non-zero status when any health check fails, matching `envshield check`. Previously it always exited `0`, so a broken setup couldn't fail a CI job.
- `envshield init`'s `.gitignore` update now adds `.env` itself, not just the `.env.local`/`.env.*.local` override variants — the actual secrets file was previously left untracked-but-unprotected. Fixed alongside a related bug where the update would skip *all* patterns (including the new `.env` one) if *any* single pattern was already present, which would have silently prevented existing projects from ever getting the new `.env` entry.
- `envshield doctor`'s "Example File Sync" check now actually compares `.env.example`'s variables against the schema, instead of only checking that the file exists. It previously reported success even when the schema and `.env.example` had drifted apart.
- `envshield setup` now uses `env.schema.toml`'s `secret` flag (and shows its `description`) when prompting for a value, instead of re-deriving secrecy from its own hardcoded keyword list. The two heuristics could previously disagree with each other and with the schema, undermining the "one source of truth" premise.
- The dotenv parser (used by `import`, `check`, `setup`, `doctor`) now strips matching surrounding quotes from values, strips inline `# comments` from unquoted values, and correctly handles `export KEY=value`-style lines. Previously these could corrupt values on import or misparse shell-style `.env` files.
- The secret-keyword heuristic (`import`, `setup`) now matches whole `_`-delimited tokens instead of raw substrings, fixing false positives like `MONKEY_PATCH_ENABLED` or `AUTHOR_NAME` being flagged as secrets just because they contain "key" or "auth" as a substring.

## [3.1.0] - 2026-07-31

### Added
- `envshield generate` — compiles `env.schema.toml` directly into a typed, validated config module: `pydantic-settings` for Python, or a `zod`-based module for TypeScript. Secret variables are masked by default in the generated code's runtime representation (`SecretStr` in Python, a local `Secret<T>` wrapper in TypeScript), so a secret can't accidentally leak into a log line, a `console.log`, or a stack trace.
- `--lang` option on `generate` (`python` or `typescript`), auto-detected from your project when omitted — Next.js/Vite/Node.js projects default to TypeScript, everything else defaults to Python.

### Fixed
- `envshield check` now exits with a non-zero status when the local env file is missing required variables or has undeclared extras, so it can be used as a CI gate. Previously it always exited `0` regardless of drift.
- `envshield import` no longer fails silently on Python config files (e.g. Django/Flask `settings.py`). `PythonParser.get_vars()` had a signature mismatch with the parser interface that caused a `TypeError`, which was misreported as "Import cancelled by user." with a success exit code.
- `envshield scan` no longer walks into `.git`, `node_modules`, `venv`/`.venv`, `__pycache__`, `dist`, `build`, and similar directories by default. Previously these had to be manually excluded per-project via `envshield.yml`, causing noisy false positives and slow scans on any real project.

## [3.0.0] - 2025-10-28
### Added
- `envshield import <file>` — converts an existing `.env` file into a new `env.schema.toml`, with an `--interactive` mode to confirm secret/default classification per variable.

## [2.1.0] - 2025-09-22
### Added
- Support for validating/checking custom, non-default env file names.

## [2.0.1] - 2025-09-15
- Packaging and documentation fixes following the 2.0.0 redesign.

## [2.0.0] - 2025-09-13
### Added
- Project redesign around the `env.schema.toml` schema-first workflow.
- `envshield doctor` health-check command.
- `envshield setup` interactive onboarding wizard.
- Framework detection (Next.js, Django, Flask, etc.) for `envshield init`.

## [1.4.0] - 2025-09-03
- Earlier release predating the schema-first redesign. Detailed changes were not tracked in a changelog at this point in the project's history.

[3.1.1]: https://github.com/rabbilyasar/envshield/compare/v3.1.0...v3.1.1
[3.1.0]: https://github.com/rabbilyasar/envshield/compare/v3.0.0...v3.1.0
[3.0.0]: https://github.com/rabbilyasar/envshield/compare/v2.1.0...v3.0.0
[2.1.0]: https://github.com/rabbilyasar/envshield/compare/v2.0.1...v2.1.0
[2.0.1]: https://github.com/rabbilyasar/envshield/compare/v2.0.0...v2.0.1
[2.0.0]: https://github.com/rabbilyasar/envshield/compare/v1.4.0...v2.0.0
