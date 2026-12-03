# EnvShield — Engineering & Product Charter

This is the durable charter for EnvShield: identity, competitive positioning,
engineering/security principles, and target architecture. It changes rarely,
and only when reality (a shipped capability, a market shift, an audit)
requires it to.

For the current strategic direction, see [ROADMAP.md](ROADMAP.md). For the
itemized, evidence-tagged engineering backlog — confirmed bugs, security
findings, limitations, and their reproduction evidence — see
[BACKLOG.md](BACKLOG.md). This charter says what EnvShield *is* and *is
not*; ROADMAP.md says what's *done*, *in progress*, and *next*; BACKLOG.md
is the operational record behind both.

Last revised: 2026-12-03: §19 records the v5.0.0 release (#29). No
principle changed. Previous revision: 2026-10-27: the Engineering Task Workflow now requires a
real-repository trial for feature work (#80). No principle changed.
Previous revision: 2026-10-19: §1 and §2 now state the approved v5 product
definition (amendment A1), and §19 the current phase, per V0-1 (#14); the
v5 decisions are recorded in
[docs/architecture/v5-decisions.md](docs/architecture/v5-decisions.md). No
engineering principle changed. Previous revision: 2026-09-29: added the "Shared system schema (operational
rules)" subsection under Target architecture and a current-phase update
to §19; no principle changed. Previous revision: 2026-08-30 (third
same-day revision). Same-day follow-up:
added §3 principle 7 (a broad architectural expansion is a separate
decision from the narrow fix that surfaces it, not an automatic extension
of it) after a Zeus real-world dogfooding pass produced three validated,
narrow EnvShield fixes (`BL-109`/`BL-110`/`BL-112`, all implemented and
tested) plus one proposed, deliberately unimplemented architectural
direction (framework-aware Python configuration discovery — see
ROADMAP.md's Exploring section) — this principle names explicitly why the
second didn't ride along with the first. Prior same-day revision: fixed `BL-005` (a `.py`-local_file service's `schema
sync --check` no longer returns unconditional success without inspecting
real coverage — it now delegates to `_check_local_env_sync`'s existing
check) in the working tree, targeting `v4.6.2`; and corrected §23's release-
gate wording, which previously read Part 0's contents as coextensive with
"every open P0/P1 finding" — false, as `BL-005` itself proved by sitting in
Part 1 with an elevated P0 priority through `v4.6.1`'s entire release
process. The gate now says explicitly to scan the whole backlog, not just
Part 0. `v4.6.1`'s own release-status record is preserved unedited: it
shipped with `BL-005` open, and that fact is not rewritten to look like an
intentional waiver. Prior revision: 2026-08-30, a post-release reconciliation after `v4.6.1` was
published to PyPI and GitHub. §19's release-status note was rewritten
around the real, verified release state (it had accumulated three wrong
claims, each now recorded rather than silently deleted — see `BL-091`,
closed by that rewrite), `BL-001`-`BL-004`/`BL-104`/`BL-020` were marked
released rather than "committed locally, not yet released," and §19's
current-phase line now says the blockers are shipped and the next direction
is undecided. No principle, invariant, workflow, or architecture rule was
added or changed: `v4.6.1` was a defect-fix release and surfaced no durable
architectural lesson §3 principle 6 doesn't already cover. Prior revision:
2026-08-26, adding two durable architectural principles —
§3's new "domain-layer functions must remain caller-independent" (the
recurring root shape behind `BL-002`/`BL-004`/`BL-005`/`BL-095`) and an
addition to the Target Architecture section requiring a future cross-cutting
capability (e.g. a Configuration Graph) to depend on domain primitives
directly, never on another command's private helpers — plus a "static vs.
runtime boundary" paragraph in §7 recording that everything described there
validates repository artifacts, not running-process state, as a real, open,
currently-unclosed question rather than a settled non-goal. These follow a
final evidence-reconciliation pass this same day that also closed out
`BL-060` (the previously-unavailable "Comprehensive Technical Audit" source
document surfaced and was reconciled claim-by-claim — most of its
architecture/code claims describe a codebase that doesn't exist in this
repository) and recorded two new findings from that same pass, `BL-102`
(a real `undeclared` discovery gap for a wholesale environment spread) and
`BL-103` (a tracking record for this session's Configuration Graph
prototype, explicit that it establishes technical feasibility only, not
product-market validation). Prior same-day revision: updating §19 to record
that `BL-002` (the
`check --json`/`doctor --json` false-clean) is now fixed in code, per the
Engineering Task Workflow — see BACKLOG.md's `BL-002` entry for the full
account, including the two related findings (`BL-092` fixed, `BL-093`
left open) discovered alongside it. Prior same-day revision: adding a
"Versioning and Release Cadence" section between §22 and §23 — the
durable rule that an engineering task or backlog item being completed
must never, by itself, trigger a version bump or release — and correcting
§4's "Release blockers" subsection, which still pointed at ROADMAP.md's
non-existent per-finding table. Prior same-day revision: updating §19 to
record that `BL-001` (the
secret-plus-`defaultValue` leak) is now fixed in code, following the
first implementation pass done under this charter's own new Engineering
Task Workflow — see BACKLOG.md's `BL-001` entry for the full account.
Prior same-day revision: adding an explicit "Engineering Task Workflow"
index (read → understand → implement → test → self-review → finding
reconciliation → documentation consistency → final report → commit
boundary) ahead of the pre-existing "Finding and Evidence Management"
section, and correcting §22's commit-boundary diagram to include the
finding-reconciliation and documentation-consistency steps it previously
omitted. Prior same-day revision: reconciling this file against
[CLAUDE.md](CLAUDE.md) (its Claude-specific counterpart, which had received
several updates this one hadn't): a corrected §19 release-readiness claim
against live-verified findings (see BACKLOG.md's BL-001–BL-004), the §2
external secret-provider references direction, and this pointer to
BACKLOG.md itself. Prior revision: 2026-08-10, following a full-repository
audit. Anyone reading this charter should assume BACKLOG.md is the source
of truth for "is this bug still open," and ROADMAP.md's phase-status
framing is the source of truth for "does X actually exist," not this
document's prose.

---

## 1. Product identity

**Every service and every deploy gets the configuration it needs, and you
find out before something breaks.**

That is the v5 product definition (plan amendment A1; every v5 decision is
in [docs/architecture/v5-decisions.md](docs/architecture/v5-decisions.md)).
EnvShield does it from one schema file: `env.schema.toml` is the project's
configuration contract, the single place that says what configuration
exists, who needs it and where it is required. Underneath, EnvShield is
still **a configuration contract engine**: it enforces that contract across
code, Git, and deployments.

### Three stages, one schema

| Stage | What EnvShield does |
|---|---|
| **Development** | `check` compares local configuration with the contract. After a pull that adds a required variable, the next `check` or hook names it. |
| **Deployment** | The contract states what each environment requires. A manifest check (`check --env E`) says what a manifest supplies; `check --runtime --env E`, run as the last step before the application starts, fails a deploy that is missing a required variable. |
| **Onboarding** | `setup` builds a developer's local configuration and works *with* the team's existing secret tool rather than replacing it. Values the developer can't access are reported, never faked. `setup` is local-only (Q18), and provider references are `setup` inputs, never `check` sources. |

Development and deployment lead the story; onboarding works with the vault
rather than being the headline (A1, evidence in BACKLOG.md's `BL-174`). Each
stage can be adopted alone. Everything else (`init`/`import`, `schema diff`,
`explain`, `generate`, discovery, `scan`) supports these three.

### Principles

- **Never report VALID for something unchecked.** VALID requires a concrete
  value EnvShield actually read and validated (v5-decisions.md, plan §10).
- **One file to maintain.** If a second hand-kept copy of variable
  definitions is needed, the design has failed.
- **Keep existing tools.** `.env` files, config modules and manifests stay
  where they are.
- **Secret values never leave the place they belong.** EnvShield never
  stores, logs, prints or sends a secret value (§4). How `setup` obtains
  values from a provider is being redesigned (A2) so it validates or
  references what the provider supplies instead of copying values to disk.

### What EnvShield does not do

- It is not a vault or secret manager. It does not store, sync, rotate or
  share secret values.
- It does not replace `.env` files or config modules.
- It does not inject at runtime, wrap processes or launch applications.
  There is no `envshield run -- app`.
- It does not parse launch scripts, launchd plists, systemd units or other
  launcher configuration.
- It is not a secret scanner. `scan` stays as an opt-in supporting check;
  secret detection exists because a misconfigured secret is one visible
  symptom of a broken contract, and it must not become the product's
  center of gravity.
- It cannot prevent a deploy it is not part of.

It is also not trying to out-scan GitHub Secret Scanning, Gitleaks, or
GitGuardian, or to replace AWS Secrets Manager, Vault, Infisical, or
Doppler. See §2 for why, concretely.

---

## 2. Competitive positioning

Configuration contracts are **not an uncontested category.** Treat every
claim of differentiation as something to defend with evidence, not assert.

| Product | What it actually owns | Why EnvShield doesn't compete there |
|---|---|---|
| **Varlock** (dmno-dev) | Schema-driven, committed `.env.schema`; type-safe resolution; automatic secret redaction in logs/bundles; leak detection; GitHub Actions validation on push; provider plugins (1Password, AWS, Azure, Vault); explicitly "AI-safe .env files." | This is the closest thing to a direct competitor on EnvShield's own thesis. It is JS/TS-first (Next.js/Vite integrations) and, as far as evidence shows, does not validate Docker/Kubernetes deployment manifests and does not do git-revision content diffing of the contract. Do not describe "configuration contract" as EnvShield's unclaimed territory — it isn't. |
| **GitHub Secret Scanning / Push Protection** | Default-on, continuously expanding secret detection (28+ new detectors across 15 providers and counting in 2026 alone), validity checks, extended metadata — for free, on every repo. | Fully commoditized, moving faster than any small team can track. EnvShield must not compete on breadth of secret-pattern detection. |
| **GitGuardian / Gitleaks** | Dedicated secret-scanning depth and history-scanning. | Same reasoning as above — a deeper bench than EnvShield can build, in a category EnvShield doesn't want to own. |
| **Infisical / Doppler / Vault** | Secret storage, distribution, rotation, access control. | Answers "where does the value live and how does it reach runtime," not "does the contract hold." Genuinely complementary — EnvShield should validate that a manifest correctly *references* what these tools provide, and should never retrieve or store the values themselves. |
| **Typed config libraries** (pydantic-settings, zod, t3-env, envalid) | Typed loading and validation *inside one language, one app*. | Already solved well, widely adopted, and not worth out-building feature-for-feature. EnvShield's codegen is valuable specifically as an *output* of a schema that also drives cross-language, cross-service, cross-environment validation — not as a standalone typed-loader competitor. |

**v5 positioning (A1).** Pulling secrets from a vault into a local `.env`
is already shipped by 1Password Developer Environments and by Varlock's
1Password plugin (`BL-174`), so onboarding is not EnvShield's headline.
What those tools don't do is the development and deployment half: tell you,
before it breaks, that a service or a deploy is missing configuration the
contract requires. That is the story v5 leads with.

### Where EnvShield actually differentiates

All five of these hold *only* insofar as the code backs them — see
ROADMAP.md for what's real today versus aspirational:

1. **Configuration contract changes across Git revisions** — schema-vs-schema
   diff, classified breaking/non-breaking, surfaced on a PR.
2. **Source-code → configuration dependency analysis** — knowing what a
   codebase actually reads from the environment, not just what a schema
   declares.
3. **Configuration impact analysis** — what breaks, and for whom, when a
   variable changes.
4. **Docker/Kubernetes deployment-manifest correctness** — validating that a
   real deployment artifact satisfies the contract, not just a local `.env`.
5. **Configuration integrity across polyglot monorepos** — one contract,
   many languages, many services, one source of truth.
6. **Eventually, configuration-aware AI coding workflows** — an agent that
   can reason about the contract, discovery, and deployment impact together,
   not just avoid printing a secret value from a single repo's schema
   (Varlock already does that part).

None of Varlock, the secret managers, or GitHub touch #1, #3, #4, or #5 today.
That is the real white space. It is also, per the audit, the area with the
thinnest actual implementation — differentiation and technical debt currently
occupy the same ground. Close the gap there before investing anywhere else.

### What EnvShield should not build

- A larger secret-pattern library or vendor-detector bench — commoditized,
  GitHub is winning it for free.
- A hosted secret vault or broker.
- A generic AI chatbot for configuration.
- Deeper codegen polish for its own sake — the generated code is already
  correct; more languages/frameworks isn't where the leverage is.
- Any feature justified only by "a competitor has it." See §12.

### Future direction: external secret-provider references (exploratory, demand-gated)

**Status (2026-10-14):** this moved into v5 as provider support for `setup`
(ROADMAP.md's v5 step 8, [#22](https://github.com/rabbilyasar/envshield/issues/22)),
and amendment A2 sent its design back to planning: it should validate or
reference what the provider supplies against the schema, not copy secret
values into a plaintext `.env`. Provider references are `setup` inputs only,
never `check` sources. The boundary below is unchanged.
**Redesigned 2026-10-30:** EnvShield works with any secret manager through
the team's own run command (`bws run`, `op run`, `doppler run`, ...), which
runs EnvShield the way it runs the app; EnvShield checks what is injected
and never fetches, stores or copies a value
([docs/architecture/secret-managers.md](docs/architecture/secret-managers.md)).

EnvShield may eventually let a schema field describe *where* a secret is
expected to come from — a provider reference (1Password, HashiCorp Vault,
AWS Secrets Manager, a platform-native Kubernetes Secret, etc.) — without
EnvShield ever storing, retrieving, or transmitting the actual value. The
boundary is exact and permanent: **EnvShield owns the contract describing
the secret; an external system owns the secret value.** This is a natural
extension of this section's existing stance toward Infisical/Doppler/Vault
above — a provider reference is configuration-contract metadata, not a
secret value, and validating that a deployment manifest points at the
expected provider is the same category of work as validating any other
deployment reference (§7).

This is exploratory and demand-gated, not a committed feature: no schema
field, provider abstraction, or integration exists today, and none should
be added to production code merely because the concept has been discussed
— design the exact schema representation only after real use cases
validate the shape. See ROADMAP.md's "Post-v1 direction" for tracking.
Building this must never turn into building a secret vault, secret
storage, secret rotation, or credentials-management platform — that
boundary above is permanent, not something this direction is allowed to
erode.

---

## 3. Engineering principles

1. **Correctness over speed.** Optimize for correctness, reliability,
   security, predictable behavior, and maintainability — never for feature
   count.
2. **Small changes.** One coherent change → tests → review → merge, over a
   large architectural rewrite.
3. **Reuse existing architecture.** Before introducing a new abstraction,
   confirm the existing implementation can't be safely extended.
4. **Do not rewrite working code unnecessarily.** Refactor only when it
   fixes a real problem, reduces complexity, creates a necessary boundary,
   improves correctness, or enables a required capability.
5. **Domain logic must not depend on presentation.** This is not aspirational
   — it is already mostly true (`schema_types.py` is shared by `check`,
   `doctor`, and `setup` with no drift) and it is why the one place it broke
   down (a masking gap shared by all three callers) was a single-point fix.
   Keep it that way as new engines (discovery, deployment, graph) are added.
6. **Domain-layer functions must remain caller-independent.** A domain
   function's correctness must never silently depend on an assumption that
   only happens to be true for the caller it was originally written for.
   `BL-005` is the clearest instance: `_check_example_file_sync`'s
   unconditional pass for a `.py` local file was correct only inside
   `doctor`'s own multi-check composite, where a companion check catches
   real drift — and silently wrong the moment `schema sync --check` reused
   the same function standalone, with no companion check running alongside
   it. The same root shape — a function's local correctness was
   context-dependent, not universal — also produced `BL-002`, `BL-004`, and
   `BL-095`. When reusing a domain function from a new caller, ask
   explicitly whether its correctness depended on something only the
   original caller supplied. A function that was correct once is not
   thereby correct everywhere it's called from.
7. **A broad architectural expansion is a separate decision from the narrow
   fix that surfaced it.** Implementing a validated, narrow finding does
   not by itself authorize building the larger capability that finding
   happens to be an instance of. When fixing something reveals a case for
   a more general mechanism — a new abstraction layer, a pluggable
   provider model, support for another language or framework — implement
   only the narrow, validated fix in that pass, record the broader
   direction in ROADMAP.md (Next/Exploring, per its own evidence bar), and
   treat designing and implementing it as an explicitly separate,
   later-authorized phase. `BL-109` (a narrow, real bug: bare `getenv()`
   after `from os import getenv` was invisible to discovery) and the
   framework-aware configuration-discovery direction it surfaced (Flask/
   Django support, proposed but unimplemented) are the concrete precedent
   — the fix shipped in the same pass; the architecture did not, and must
   not, ride along with it.

## Engineering Task Workflow

Every engineering task — bug fix, feature, refactor, or architectural
change — runs under the delivery loop below, and its engineering steps
follow the loop after it. This is the index that makes the sequence itself
mandatory, not a restatement of rules that live elsewhere.

### Delivery loop

Work is delivered through GitHub Issues, in this order:

1. create the issue
2. create a dedicated branch
3. implement only the approved scope
4. add or update tests
5. run verification
6. commit
7. open a PR
8. review
9. merge only with explicit authorization
10. close the issue

**GitHub Issues are the execution tracker. BACKLOG.md remains the record of
findings and their evidence.**

**What an approved issue authorizes:** creating its dedicated branch,
implementing its scope, committing on that branch, pushing that branch, and
opening a PR. It authorizes nothing beyond that.

**What still needs explicit authorization each time:** merging, version
bumps (`bump2version`), tags, pushing tags, and publishing a release.
Approval of an issue, or of an earlier merge or release, does not carry over.

**Return to planning.** If implementation shows the approved architecture
is insufficient, stop work on the issue and return the question to planning.
Do not redesign it inside the issue or silently expand the issue's scope.

**Findings.** A finding discovered during an issue goes into BACKLOG.md. If
it needs work, it becomes a *proposed* issue for review; it does not expand
the current issue. A BL entry that has an issue links to it, and the issue
links back to the BL entry.

### Engineering steps

The loop below governs the engineering inside delivery steps 3-6. Each step
is already governed in full by the section named.

1. **Read.** Before changing anything: read the relevant BACKLOG.md
   item(s), the relevant ROADMAP.md phase/direction, the applicable rules
   in this document, and the existing implementation, adjacent code, and
   tests for the area being touched.
2. **Understand.** Identify the actual root cause, not the symptom named by
   the bug report — a fix that patches only the reported call site while
   leaving the same defect reachable through a sibling caller is not done
   (this is exactly why §4's security invariants require testing the
   *class* of failure, not the reported instance). Identify which product
   requirement, engineering principle (§3), and security invariant (§4) the
   work touches. Check whether it overlaps an existing BACKLOG.md item or
   ROADMAP.md phase. Per §3's "reuse existing architecture" principle,
   confirm the existing implementation can't be safely extended before
   introducing anything new.
3. **Implement.** Smallest coherent change (§3). Do not silently expand
   scope, and do not implement unrelated backlog findings encountered along
   the way — record them instead (§13), unless a fix is directly required
   for the correctness/security of the current change, the relationship is
   clear, and the change is small and safe.
4. **Test.** Per §15. For feature work, this includes the real-repository
   trial below.
5. **Self-review.** Per §20's Pass 1 (Engineering Review).
6. **Finding reconciliation.** Per "Finding and Evidence Management" below,
   including its Required review closeout.
7. **Documentation consistency.** Per "Finding and Evidence Management"'s
   Synchronization rules — update ROADMAP.md/CLAUDE.md/AGENTS.md only for
   what they respectively own; never move an individual finding into
   ROADMAP.md merely because it surfaced during implementation.
8. **Final report.** State what changed, why, the tests actually run and
   their results, security and architectural implications, documentation
   changed, BACKLOG.md items created or updated, new findings discovered,
   and anything intentionally deferred. Per §18: never claim a test passed
   unless it was run, never claim a bug is fixed without regression
   coverage where practical, never claim the working tree is clean without
   checking it.
9. **Commit.** Per §22 — commit on the issue's dedicated branch, then
   continue with delivery steps 7-10. Merging is never part of this step.

For feature work, also run §20's Pass 2 (Product Review) — user value,
competitive overlap, differentiation, adoption friction — and apply §14's
rule against building a feature merely because a competitor has it.

### Real-repository trial (feature work)

A feature is not done until it has run on real repositories. The test suite
misses what real projects expose: the 2026-10-14 trial on nine real
repositories found a P0 (`BL-182`) and `BL-175`–`BL-188`.

- **Targets.** Fresh throwaway clones, outside this repository, of:
  - the Kriyonix projects (GitHub org `kriyonix`);
  - open-source projects that could become EnvShield users: Cal.com,
    Plane, Twenty, Formbricks, Documenso, Langfuse, Dify, PostHog and n8n.
    Change this list as prospects change.
- **Read-only.** Never modify, push to, or open issues or PRs on a target
  repository without explicit authorization. Contacting a project is the
  maintainer's decision.
- **What to run.** The new feature, plus a regression pass: `init`,
  `check`, `check --json`, `undeclared`, `schema diff`, `scan` and the
  manifest checks. Record timings for slow commands.
- **Secret safety.** Compare every output against each repository's real
  `.env` values. Any value that appears in an output is a P0 (§4).
- **Record.** Findings go into BACKLOG.md as a dated real-repo trial block
  (the 2026-10-14 block above `BL-175` is the format). For each
  open-source repository, also note the specific configuration problem
  EnvShield found, as evidence for approaching that project.

Bug fixes and documentation-only changes do not need a full trial; re-run
the affected command on a real repository when the bug was found there.

**Scope discipline.** This loop does not mean "fix every problem
discovered." It means: discover → classify → record → decide separately. A
newly discovered problem normally becomes a BACKLOG.md item (and, if it
needs work, a proposed issue — see the delivery loop's Findings rule), not a
silent expansion of the current change.

---

## Finding and Evidence Management

BACKLOG.md is the single source of truth for engineering findings.

Whenever Claude/Codex discovers a bug, security issue, reliability problem,
incorrect documentation claim, compatibility issue, architectural limitation,
performance concern, user-feedback item, or other material finding:

1. Check BACKLOG.md for an existing finding before creating a new one.
2. If the finding already exists, update that item's evidence/status rather
   than creating a duplicate.
3. If it is new, create a stable BL-NNN entry with:
   - source/provenance
   - evidence status
   - priority
   - affected component
   - problem
   - current behavior
   - expected behavior
   - reproduction/evidence
   - impact
   - dependencies/relationships
   - decision/status
4. Preserve the original audit/report identifier as an alias where one exists.
5. Never silently discard a finding because it is inconvenient, low priority,
   already known, or outside the current implementation task.
6. Never promote NEEDS_EVIDENCE to CONFIRMED without recording the evidence
   that established it.
7. Never delete a historical finding. Mark it Fixed, Stale, Refuted, or
   otherwise appropriately resolved.
8. If a source report is unavailable, record the missing source explicitly
   rather than reconstructing or guessing its contents.
9. If a finding cannot be mapped confidently to its original source, preserve
   the ambiguity and record it as unresolved rather than inventing a mapping.

### Synchronization rules

- BACKLOG.md owns individual findings and their evidence/status.
- ROADMAP.md owns phase status, strategic prioritization, and release direction.
- CLAUDE.md and AGENTS.md own engineering principles and agent workflow.
- Do not duplicate detailed finding lists across these files.
- When a finding materially changes release status or current phase, update the
  relevant summary in ROADMAP.md and/or the current-phase section of the
  applicable agent charter, while keeping BACKLOG.md as the authoritative
  record.
- When fixing a finding, update BACKLOG.md as part of the same task. The
  finding must remain in the backlog with its resolution and evidence.
- Before declaring a task complete, reconcile any findings discovered during
  the task against BACKLOG.md.


### Required review closeout

At the end of every engineering investigation or implementation task, before
reporting completion:

1. Review all findings discovered during the task.
2. Search BACKLOG.md for each finding.
3. Add missing findings or update existing entries.
4. Update evidence/status for anything that was verified, refuted, or fixed.
5. Check whether ROADMAP.md or the current-phase section of CLAUDE.md/AGENTS.md
   is now materially stale because of the work.
6. Report the documentation reconciliation explicitly in the final response.

A task is not considered complete if a newly discovered material finding has
not been recorded or explicitly justified as already represented.

### Target architecture

```
CLI
  → application services (command orchestration, --service/--json plumbing)
    → domain: configuration contract (schema, validation, diff)
      → discovery & deployment engines (source discovery, Docker/K8s parsing)
        → shared, normalized results
          → presentation: CLI output / JSON / SARIF / GitHub PR annotations / MCP
```

Presentation layers (Rich tables, JSON serialization, SARIF, GitHub Actions
output, MCP responses) **consume** results from the domain and engine layers.
They do not compute anything the domain layer should own, and they never
duplicate a validation, diff, or classification rule that already exists
below them. When two presentation surfaces (e.g. `check`'s Rich table and
`check --json`) disagree on a result, the bug is almost always that one of
them reimplemented logic instead of consuming the shared computation — fix
it by removing the duplicate, not by reconciling the two copies.

This is a documentation of intent, not a mandate to rewrite what already
works. Apply it going forward, especially as discovery/deployment/graph
engines are built (§7).

A cross-cutting capability that composes results from more than one existing
command (a future Configuration Graph, or any similar join) must depend on
domain/discovery/deployment primitives directly — never on another
command's own private, presentation-adjacent helpers, even when those
helpers already do most of the needed work. `scripts/impact_prototype.py`'s
own design (a prototype only, not shipped — see `BL-103`) is the concrete
precedent: it deliberately calls `config_manager`, `discovery`, and
`parsers.factory` directly rather than importing `explain.py`'s private
`_discover_current_usages`/`_manifest_references`, because `explain.py` is
a peer consumer of the domain layer, not itself part of it.

### Shared system schema (operational rules)

Shared schema projection is the canonical schema architecture. A schema
with one registered user is its degenerate case and keeps legacy behavior.
Full model, scope rules, valid TOML, and directory semantics:
[docs/architecture/shared-system-schema.md](docs/architecture/shared-system-schema.md).
Phase status: [progress.md](progress.md).

- Keep three things distinct: the **system schema** (the merged file, i.e.
  what exists), the **service projection** (what one logical service
  receives, which is what `load_schema(service)` returns), and the
  **physical-file contract** (the union of the projections that
  materialize into one `.env`/`.env.example`; derived, never a separate
  schema).
- Do not reintroduce one-schema-one-service assumptions (e.g. keying by
  schema path, or deriving a service from its schema file).
- Do not write command-specific projection logic. `schema_scope.project()`
  is the only interpreter of `services`. Reach it through `load_schema` /
  `load_schema_view` (live) or `schema_snapshot.load_schema_for_diff` /
  `load_schema_view_for_diff` (revision).
- Resolve topology centrally: `get_service_dir()` for a service's
  directory, `get_schema_users()` for who shares a schema,
  `get_service_schema_path()` for which schema a service uses (its own
  `schema:`, else the top-level `schema:`, the project contract, #18).
  Never read a service entry's `schema` key directly.
- Hooks contain no project topology; coverage is resolved from the current
  project configuration when the hook runs (`envshield hook run`). A
  schema's coverage includes its `extends` chain
  (`config_manager.get_schema_files()`). Hooks choose which services to
  check; they never grant anything.
- Never broaden a secret's scope, whether silently, as a fallback, or for
  convenience. In a shared schema an unscoped secret is an error, and
  that stays fail-closed.
- Do not rewrite a shared or scoped hand-maintained schema. Writers go
  through `schema_manager.assert_schema_rewritable()`.
- Operations on a physical file shared by several services use the union
  contract: get it from `config_manager.load_file_contract()` (or
  `get_file_contract_vars()` for names only), never by merging projections
  yourself. It's for the file only, never a service's grants, which remain
  `load_schema()`.
- For one service a variable is `in_scope`, `out_of_scope` (defined,
  granted only to other services), or `undefined`
  (`ServiceSchemaView.status()`). Out-of-scope is a reporting distinction,
  not an authorization grant: never add it to `load_schema()` or treat it
  as valid, and never soften a failure because of it.
- A logical service is not a container or process.
- One directory of code is one logical service. Enforced for users of
  one shared schema: they never share a directory
  (`DuplicateServiceDirError`, BL-137). Not enforced for two separate
  schemas in one directory: that is a documented legacy limitation
  (BL-137 residual), kept for single-user compatibility, where scan
  routing breaks the tie by name order. Don't describe the ambiguity as
  universally rejected. Sharing a physical file is always explicit,
  through `local_file`/`example_file`.
- Preserve backward compatibility for unique (single-user) schemas.

---

## 4. Security principles

EnvShield handles security-sensitive information. The bar is unchanged from
before this audit, because the audit found real violations of it, not a
reason to weaken it:

1. Never expose secret values in normal output.
2. Never expose secret values in JSON.
3. Never expose secret values through exceptions or error messages.
4. Never expose secret values through MCP.
5. Never include secrets in telemetry.
6. Never store secret values in the configuration contract.
7. Never write secrets to logs.
8. Treat generated files as potentially sensitive.
9. Validate filesystem boundaries.
10. Consider symlink attacks.
11. Consider malicious repository contents.
12. Treat configuration files as untrusted input.
13. Fail safely.
14. Prefer explicit errors over silent assumptions.

**Any bug that can expose a secret is P0.**

### Security invariants

A patch that fixes one reported instance of a leak without naming the
invariant it protects will regress. Every security fix must be traced back to
one of these invariants, and the regression test must exercise the
invariant's *class* of failure, not just the reported case:

- **A secret value must never enter an output representation
  unintentionally** — not in a Rich table, not in `--json`, not in a
  validation-error message, not in an exception, not in a generated file's
  comment. (Violated three separate ways in the audit: unredacted scan
  findings, unmasked validation-error text, and — as a variant — arbitrary
  file content read via a followed symlink and then printed as if it were a
  legitimate finding.)
- **Untrusted configuration data must never become executable shell or
  code.** Anything sourced from a committed, PR-editable file (`envshield.yml`,
  `env.schema.toml`) — a schema path, a service name, a `description` field —
  is untrusted input the moment it's interpolated into a generated shell
  script or generated source file. It must be escaped or validated before
  interpolation, every time, in every generator.
- **Filesystem operations must remain within the intended trust boundary.**
  A path being *inside the project directory* is not the same claim as a path
  *resolving* inside it — a symlink can satisfy the first and violate the
  second. Any containment check must be tested against a symlink specifically,
  not just against `../` traversal.

### Release blockers

The six P0 findings (plus one P1 — secret-file permission handling, a
freshly-created local secrets file inheriting the process umask instead of
`chmod 0600`) from the 2026-08-10 audit were the original release
blockers; all closed 2026-08-11 (see §19). This paragraph is kept as the
historical record, not as the current mechanism — it doesn't name today's
blockers and its "see ROADMAP.md's Release Blockers table" pointer is
stale (ROADMAP.md doesn't itemize individual findings). **The durable,
general rule — what counts as a release blocker, and where the current
list lives — is the "Versioning and Release Cadence" section's own
"Release blockers" subsection below, which points at BACKLOG.md's Part 0
as the living list.**

---

## 5. Configuration Contract principles

The contract (`env.schema.toml`) should be:

- deterministic
- versionable
- diffable
- machine-readable
- human-readable
- testable
- backwards compatible where possible

The schema is executable configuration policy, not documentation.

### Schema model guidance

Today the loaded schema is a plain, transient `dict`, re-parsed from disk on
every command invocation, with field-level semantics (`resolve_field_type`,
`is_required_now`, `should_be_present`, `validate_value`) as pure functions
layered on top of it in `schema_types.py`. That design is sound and should
**not** be replaced with a large framework, an ORM-style model, or a generic
"configuration object" abstraction.

If a structured `ConfigurationContract` model is introduced, it must be
minimal, and justified by one of these — not by "it would be cleaner":

- **Revision-aware loading** — a schema (and its resolved `extends` chain)
  needs to be loadable at an arbitrary git revision, not just from the
  working tree.
- **Semantic comparison** — schema-vs-schema diffing (§7A) needs a stable
  shape to diff against.
- **Future graph relationships** — the Configuration Graph (Phase 3) needs
  something to attach source/consumer/deployment edges to.
- **Stable machine-readable output** — a diff or graph result needs a shape
  that won't silently change under downstream JSON/SARIF/MCP consumers.

Preserve TOML as the file format and as the schema's on-disk representation.
Any structured model is an in-memory convenience layered on top of TOML, not
a replacement for it.

---

## 6. Configuration Contract Diff — three distinct capabilities

The old framing ("build contract diff") conflated three capabilities that
have different dependencies, different implementation cost, and different
product value. Keep them distinct in planning, code, and CLI surface:

### A. Schema-to-schema Contract Diff

Compare the contract at revision A against the contract at revision B.
Detect: added variables, removed variables, changed types, changed defaults,
changed requiredness, changed enum/pattern, changed secret classification,
changed environment requirements. Classify breaking vs. non-breaking where
the semantics allow it.

**This does not require source discovery.** It only needs revision-aware
schema loading (§5) and a diff function over two resolved schema dicts. It
is buildable directly on today's `schema_types.py` primitives.

### B. Configuration Discovery

Understand configuration dependencies *in source code* — where a variable is
declared and where it's consumed. Initial languages: Python, then
JavaScript/TypeScript. Prefer AST/tree-sitter-based analysis over regex.
Produces normalized, source-location-aware results (variable, file, line,
language, access type, confidence) independent of the CLI.

This is a real engine, not a byproduct of the secret scanner. The scanner's
existing "undeclared variable" check is a 3-pattern regex compliance linter
with discovery as an accidental side effect — it is a reasonable stopgap, not
the foundation this capability is built on.

### C. Source-to-Contract Change Analysis

The capability that connects A and B, and matters more than either alone.
Example: a developer writes `os.environ["STRIPE_SECRET_KEY"]` where no such
call existed before. EnvShield should be able to say:

```
New source configuration dependency: STRIPE_SECRET_KEY
Contract status: missing declaration
```

The end-to-end pipeline this is building toward:

```
code change → configuration dependency change → contract change
            → deployment impact → developer/PR notification
```

**C is the actual product goal.** A generic `schema diff` command (A alone)
is useful and should ship first because it's cheapest, but it is not the
point — the point is that a developer cannot silently introduce a
configuration dependency that the contract, the deployment manifests, and
their teammates don't know about.

---

## 7. Source discovery, Configuration Graph, deployment integrity

**Source discovery** (Configuration Discovery, §6B) should be AST/tree-sitter
based wherever practical, not regex-driven. Python and JavaScript/TypeScript
first — support these two well before adding a third language. Discovery
must remain independent of the CLI and produce the normalized shape above.

**Configuration Graph** (Phase 3) connects schema, source, consumers,
services, environments, providers, and deployments. It should eventually
answer: what uses this variable, what provides it, what breaks if it
changes, which environments/services/developers are affected. It depends on
Discovery (§6B) being real, not on the current regex scan.

**Static vs. runtime boundary.** Everything in this section — schema,
source discovery, deployment-manifest parsing, and the eventual
Configuration Graph — validates repository *artifacts*: what's declared,
what's read, what a manifest references. None of it observes the state of
a running process. This is a real, currently open gap, not a settled
non-goal: a deployment manifest can be validated as correctly
*referencing* a required variable and still be wrong at apply-time (a
stale value, a typo'd Secret, a ConfigMap that never propagated) in a way
nothing described here can detect. Whether and how to close that gap is a
separate, unresolved question from everything else in this section — see
ROADMAP.md's Exploring section for the current, deliberately narrow bound
on it — and closing it must never turn into EnvShield becoming a runtime
configuration resolver, injector, proxy, or secret store. That boundary is
permanent, in the same sense §2's boundary against becoming a secret vault
is permanent.

**Deployment integrity** (Docker Compose, Kubernetes, and eventually CI
configuration) is **strategically important, not incidental** — it is one of
the clearest places EnvShield can differentiate from schema/runtime-focused
competitors like Varlock, which do not validate deployment manifests at all.
The corollary: false positives and false negatives here cost more trust than
almost anywhere else in the product, precisely because this is the pillar
carrying the most differentiation weight. Treat correctness bugs in this area
as high-priority even when they aren't security bugs.

Relationship validation only — EnvShield does not retrieve or store secret
values from a provider. It validates that a manifest correctly *references*
what the contract requires.

---

## 8. Environments

Support local, test, preview, staging, production. A variable's
requiredness and policy may differ per environment (e.g. optional locally,
required in staging and production).

---

## 9. Delivery mechanisms (hooks, CI, CLI, MCP)

**Git hooks are not a product phase.** Pre-commit, post-merge, and any future
post-checkout hook are one *delivery mechanism* — among the CLI, CI, a
GitHub PR bot, and MCP — for surfacing the contract-change intelligence that
Phase 2A–2C actually produces. Do not scope hook work as its own roadmap
phase; scope it under whichever phase produces the underlying capability
(2A/2C for the intelligence, Phase 5 for CI/PR surfacing).

The product capability that matters is: **a developer cannot silently miss a
configuration contract change** — whether they learn about it from a
pre-commit hook, a post-checkout hook, a CI check, or a PR comment is an
implementation choice, not the goal itself.

---

## 10. AI

AI is a consumer of EnvShield's configuration model, not the product. Future
integration should let agents inspect configuration, explain it, detect
missing/unused variables, validate deployments, analyze changes, and suggest
contract changes — never see secret values.

Note the competitive distinction from Varlock's "AI-safe .env files"
framing (§2): hiding secret values from an agent reading one repo's schema is
necessary but not differentiated — Varlock already does it. EnvShield's AI
angle is differentiated only if it reasons across discovery, deployment
impact, and polyglot services together, not just presence/absence of a
value in one schema.

---

## 11. Commercial strategy

Core CLI stays open source. Potential future paid capabilities: configuration
inventory, team visibility, drift monitoring, org-wide policy, ownership,
audit history, environment comparison, notifications, approvals, RBAC, SSO,
enterprise integrations.

**Do not charge for the developer workflow that creates adoption. Charge for
organizational visibility, governance, and control.** Do not build Cloud
before real users demonstrate demand for team-level functionality.

---

## 12. Roadmap (summary — see ROADMAP.md for detail and status)

| Phase | Scope |
|---|---|
| 0 | Security and Foundation Hardening |
| 1 | Configuration Contract v1 |
| 2A | Schema-to-Schema Contract Diff |
| 2B | Configuration Discovery |
| 2C | Source-to-Contract Change Analysis |
| 3 | Configuration Graph and Impact Analysis |
| 4 | Environment and Deployment Integrity |
| 5 | CI / GitHub / PR Integration |
| 6 | AI-Agent Configuration Safety |
| 7 | Product-Market Validation |
| 8 | EnvShield Cloud |
| 9 | Team / Enterprise |

Do not implement future phases while working on the current phase, without
explicit reasoning documented in ROADMAP.md. Phase status (done / reopened /
not started) is tracked in ROADMAP.md, not here — this table only fixes the
sequence and scope.

---

## 13. Bug-finding requirement

Whenever you touch an area of the codebase: inspect adjacent code, existing
tests, and look for related bugs, security issues, edge cases, backwards
compatibility problems, inconsistent behavior, and documentation that no
longer matches reality. Classify anything found (P0–P3). Do not silently fix
unrelated issues — record them in [BACKLOG.md](BACKLOG.md) (see "Finding
and Evidence Management" above) unless fixing them is directly related to
the current change and clearly safe.

---

## 14. Product Gap Review & Market Gap Review

At the end of every major phase, perform both reviews (see the original
question sets — still valid, unchanged by this revision) and answer them
honestly, including "has the product direction changed based on evidence?"

Two hard rules, made explicit by this audit's findings:

- **Do not add a feature merely because a competitor has it.** Evaluate
  whether it strengthens Configuration Contract as the core product first.
- **Do not expand secret scanning unless it directly supports configuration
  integrity.** Secret-pattern breadth is GitHub's game to win, not ours (§2).

---

## 15. Testing requirements

Every feature requires unit, integration, CLI, regression, security, and
malformed-input tests as appropriate. Parsers need valid/malformed/ambiguous/
edge-case/large-input tests. Contract changes need add/remove/modify/
breaking/environment-specific/policy-change tests.

**For every security fix specifically:** identify the underlying invariant
it protects (§4) and add a regression test for the *class* of vulnerability,
not just the specific reported instance. A test that only reproduces the
exact reported case will pass again the next time the same class of bug is
introduced through a different code path.

---

## 16. PR requirements

Every PR: one change, independently understandable, testable, reversible
where practical.

Keep the description short and about the changes, in the shape of
[.github/pull_request_template.md](.github/pull_request_template.md):

- the issue it closes or belongs to;
- a one- or two-line summary;
- Before/After: the command and its output before and after, as text;
  a screenshot only for something visual;
- the changes;
- how it was verified.

The reasoning (problem, alternatives, security, product and market
impact) belongs in the issue and its BACKLOG.md entry; link them instead
of repeating them. No AI attribution in a PR description (§22).

---

## 17. Definition of done

Not done on the happy path alone. Done when: implementation complete, tests
exist, edge cases addressed, security implications reviewed, backwards
compatibility considered, documentation updated, CLI behavior coherent,
errors useful, machine-readable output correct, architecture clean, no
obvious related bug remains, product value is clear, and finding
reconciliation is complete (see "Finding and Evidence Management" above —
every material finding discovered during the task is in BACKLOG.md, updated,
or explicitly justified as already represented).

---

## 18. Codex behavior

Act as a senior engineer, not a code-generation assistant. Do not blindly
agree. If a proposed implementation is bad, say so. If a feature doesn't fit
EnvShield, say so. If the architecture is over-engineering, say so. If a
competitor already solves something better, say so. If a feature nobody will
pay for is being proposed, say so. If a small feature reveals a deeper
architectural issue, stop and explain it.

Never claim a feature exists unless it does. Never claim tests pass unless
they were run. Never claim a bug is fixed without a regression test where
practical. Never claim market differentiation without examining competing
products — this charter's §2 is itself only as good as its last evidence
check; revisit it when the competitive landscape moves.

---

## 19. Current phase

**Phase 0 (all six P0 release blockers, P0-1 through P0-6, plus P1-1)
closed 2026-08-11. Phase 2A, Phase 2B, and Phase 2C are all complete.**

Phase 2C — Source-to-Contract Change Analysis — shipped across Milestone 1
(`envshield schema check-usages [REV_A] [REV_B] [--service] [--json]` at
the time of commit `68eeff2` — later renamed to the top-level `envshield
undeclared`, same argument/option surface, JSON shape, and exit codes; do
not invoke it as `schema check-usages`, that name no longer exists), a
symlink trust-boundary hardening pass (commit
`d7e3a8c`), Milestone 2 (multi-service parity via `resolve_targets`, plus
deliberate single-target JSON compatibility with Milestone 1's flat
contract, commit `6b37939`), and a regression-test fast-follow closing the
multi-service partial-failure gap (commit `3ebeb36`). Final verification:
full suite 711/711, `ruff check .` clean, working tree clean. Three
accepted, low-priority hardening items remain deferred in ROADMAP.md's
backlog (revision-aware service-directory resolution for the explicit
two-revision form, discovered-file size cap, `DEFAULT_EXCLUDED_DIRS`-style
pruning) — none are blockers, and none require another Phase 2C milestone.

**Current phase (updated 2026-12-03): v5.0.0 released; the next direction is open.**
V1-1 ([#15](https://github.com/rabbilyasar/envshield/issues/15)) is merged
(`b30e793`, PR #65): parsers report typed value states, and every output is
unchanged except two recorded fixes (`BL-193`, `BL-194`). V0-1
([#14](https://github.com/rabbilyasar/envshield/issues/14)) records the v5
decisions in
[docs/architecture/v5-decisions.md](docs/architecture/v5-decisions.md)
(merged `24a53b8`, PR #66). V1-2
([#16](https://github.com/rabbilyasar/envshield/issues/16)) is merged
(`c3f3bcf`, PR #67): five verdicts, reason codes and report v2. V1-3
([#17](https://github.com/rabbilyasar/envshield/issues/17)) is merged
(`c5aa9f5`, PR #69): the exit code is the gate on those verdicts, with
`--accept-unverified`. [#68](https://github.com/rabbilyasar/envshield/issues/68)
(`BL-199`) closes Phase 1: a Compose value with an embedded reference is
never judged on its text. V4-1 ([#23](https://github.com/rabbilyasar/envshield/issues/23),
merged `578af57`) adds environments and `requiredIn`; V4-2
([#24](https://github.com/rabbilyasar/envshield/issues/24)) makes `schema diff`, `explain` and
`generate` environment-aware (merged `6335c13`). V5-1
([#25](https://github.com/rabbilyasar/envshield/issues/25)) adds
`check --runtime`, which checks the process environment alone (merged
`0e6f7bf`, PR #75). Agent setup ships in v5.0.0 (decision recorded by PR
#76, `372db16`). [#77](https://github.com/rabbilyasar/envshield/issues/77)
fixes `BL-095` (merged `e4986b7`, PR #78). V0-2b
([#42](https://github.com/rabbilyasar/envshield/issues/42)) folds
`undeclared` into `check --since REV` and `import` into `init --from FILE`,
and makes plain `scan` secrets-only (merged `227b368`, PR #84; D-13 in
evaluator-decisions.md). V6-2
([#45](https://github.com/rabbilyasar/envshield/issues/45)) makes every
whole-project command cover all services unless `--service` narrows, and
fixes truncated CI output and "breaking" adoption diffs (merged
`f8106f2`, PR #86; D-14). [#85](https://github.com/rabbilyasar/envshield/issues/85)
makes `check --since` read only the files changed since REV, so the CI form
is as fast as `undeclared` was (`BL-205`; merged `c017110`, PR #87). V6-3
([#63](https://github.com/rabbilyasar/envshield/issues/63)) adds agent
setup: `agent install`, `agent guide` and a Claude Code/Codex hook that
checks each edit (`BL-192`; merged `2474744`, PR #88).
[#89](https://github.com/rabbilyasar/envshield/issues/89) lets Claude Code
run those commands without asking once the folder is trusted (`BL-206`;
merged `cefca6c`, PR #91). [#90](https://github.com/rabbilyasar/envshield/issues/90)
adds deployment and onboarding sections to `agent guide` (`BL-207`;
merged `6929753`, PR #92). Phase 2 has started: V2-1
([#18](https://github.com/rabbilyasar/envshield/issues/18)) adds the
project contract, a top-level `schema:` in `envshield.yml` (merged
`0f2be72`, PR #95). `BL-208` (P0,
[#94](https://github.com/rabbilyasar/envshield/issues/94)): `init` wrote
credentials (a password inside a URL, `*_PASSPHRASE`/`*_CREDENTIALS`
values) into the schema as defaults (merged `c6b6c30`, PR #97). `BL-209`
(P1, [#96](https://github.com/rabbilyasar/envshield/issues/96)): a schema
whose default holds a password now fails to load, the pre-commit scan
blocks it, and `schema diff` never prints it (merged `a046624`, PR #98).
V2-2 ([#19](https://github.com/rabbilyasar/envshield/issues/19)): `init`,
`service add`, `service discover` and `init --from` append to the project
contract through one append-only writer and never rewrite it (merged
`9fa5c40`, PR #99). V2-3
([#44](https://github.com/rabbilyasar/envshield/issues/44)): `init` seeds
the first contract from the code's reads and proposes manifest
registrations; no framework template (merged `cae7b25`, PR #100), which
completes Phase 2. V3-1
([#20](https://github.com/rabbilyasar/envshield/issues/20)): `setup`
resolves every variable first, keeps explicit empty values, never copies a
secret from the template, and writes each file once, atomically, in place
(`BL-211`; merged `6377218`, PR #101). V3-2
([#21](https://github.com/rabbilyasar/envshield/issues/21)): `setup`
reports READY / SET YOURSELF / OPTIONAL per variable, never prompts
without a terminal (`--non-interactive`), and exits 1 while a required
variable isn't ready (`BL-212`; merged `c83d386`, PR #102). #22's design is
approved ([secret-managers.md](docs/architecture/secret-managers.md)); it
found `BL-213` (#103) and `BL-214` (#104), both P1. #103: a reference
or an encrypted value (`op://…`, SOPS `ENC[…]`, …) is COULD NOT VERIFY
`external_reference`, never VALID (merged `db27b73`, PR #108). #104: a
`.env` that is a named pipe nobody serves (a locked secret manager's
mount) no longer hangs `check` or `doctor`; it is read with a 10 s
deadline, and its variables are COULD NOT VERIFY `value_not_inspected`
(merged `1b36c90`, PR #109). #22 part 1 adds the `check` half of working
with a secret manager: `secrets:`, `source =`, the per-developer approval,
`check --with-secrets` and `doctor`'s report (merged `1ee7ac1`, PR #110).
Part 2: `setup` reports vault variables READY / NEEDS ACCESS / SET
YOURSELF and never asks for or writes them (merged `3c3bfef`, PR #111),
which completes #22 and Phase 3; a real Bitwarden trial passed (PR #122).
Follow-ups merged: a `{command}` placeholder in `secrets.run` (#112, PR
#117), `schema diff` reports a changed `source` (#113, PR #115), and an
unserved Compose `env_file` pipe is COULD NOT VERIFY (#114, PR #116).
The trial's bugs are fixed: #118–#121 (`BL-218`–`BL-221`; PRs #124,
#129, #132, #133), with `BL-222` (#123, PR #125), `BL-223` (#126, PR
#131), `BL-224` (P0, #127, PR #130) and `BL-225` (#128, PR #134). V6-1
([#26](https://github.com/rabbilyasar/envshield/issues/26)) adds
`schema merge`, which turns several schemas into one project contract and
refuses any merge that changes a verdict, and `doctor`'s legacy-layout
notices (merged `09af34a`, PR #135). Phase 7 has started: V7-1
([#27](https://github.com/rabbilyasar/envshield/issues/27)) adds the
16-scenario v5 acceptance suite and records the real-project runs
(`BL-227`); it found `BL-228`–`BL-230` (#136–#138). #137 (`BL-229`):
`init` no longer marks a read inside `try: … except KeyError` required.
V7-4 ([#46](https://github.com/rabbilyasar/envshield/issues/46),
`BL-179`) adds a GitHub Action (`action.yml`) and pre-commit hooks
(`.pre-commit-hooks.yaml`) that wrap `check`; it found `BL-231` (#143)
and `BL-232` (#144) (merged `b0a16cc`, PR #145). V7-2
([#28](https://github.com/rabbilyasar/envshield/issues/28)): the README
leads with `init` → `setup` → `check`, and
[docs/migration-v5.md](docs/migration-v5.md) lists every v4 → v5
change; the website follows in `envshield_website`. V7-3
([#29](https://github.com/rabbilyasar/envshield/issues/29)) released
v5.0.0 (below). The full order is ROADMAP.md's "v5 — released".

**Release status (2026-12-03): `v5.0.0` released.** Release commit
`14fbcad` (`v5.0.0^{commit}`), published by `publish.yml` run
`47162082826` with every job green (tests on 3.10-3.12, PyPI trusted
publishing, GitHub Release created). PyPI lists `5.0.0` (wheel and sdist,
provenance HTTP 200), and a clean-venv `pip install envshield==5.0.0`
reports `envshield 5.0.0` on Python 3.12 and 3.14: verified, not assumed.
`main` now requires a pull request (ruleset "Protect main", 2026-10-19), so
the `bump2version major` commit was merged through PR #148 (squash) and the
annotated `v5.0.0` tag was placed on the merged commit before it was
pushed; the release prep (CHANGELOG, canary leak test) was PR #147.

**Previous phase (updated 2026-10-15): `v4.9.1` released; v5 V1 next.**
`v4.9.1` is the current released version: release commit `da53321`
(`v4.9.1^{commit}`; the annotated tag object is `9814727`), published by
`publish.yml` run `38779892934` with every job green. PyPI lists `4.9.1`
(wheel and sdist, provenance HTTP 200) requiring `typer<1.0,>=0.16`, and a
clean-venv `pip install envshield==4.9.1` succeeds with no extras warning:
verified, not assumed. It ships only `BL-189` (#58), released with the user's
explicit, v4.9.1-only overrides for `BL-095` and `BL-166`'s gate half.

**Previous release (v4.9.0):**
`v4.9.0` is the current released version: release commit `8223619`
(`v4.9.0^{commit}`; the annotated tag object is `2394909`), published by
`publish.yml` run `38769779651` with every job green (tests on 3.10-3.12,
PyPI trusted publishing, GitHub Release created). PyPI lists `4.9.0` with a
wheel and sdist, the wheel's provenance attestation resolves (HTTP 200), and
a clean-venv `pip install envshield==4.9.0` shows the stage-grouped `--help`
and the `install-hook` deprecation warning: all verified, not assumed. It
ships V0-2a (#50: `install-hook`/`uninstall` deprecated and hidden, `--help`
by stage, `hook remove` reports) and the README rewrite with a recorded demo
(#43, envshield repository half). Released with the user's explicit,
v4.9.0-only overrides for `BL-095` and `BL-166`'s gate half. The website
half of #43 (envshield_website#1) merges after this release. Next: V1
(#15, #16, #17). V0-1 (#14) still needs the original v5 plan text.

**Previous release (v4.8.1):**
`v4.8.1` is the current released version: release commit `ac61961`
(`v4.8.1^{commit}`; the annotated tag object is `6eee1b3`), published by
`publish.yml` run `38600613745` with every job green (tests on 3.10-3.12,
PyPI trusted publishing, GitHub Release created). PyPI lists `4.8.1` with a
wheel and sdist, the wheel's provenance attestation resolves (HTTP 200), and
a clean-venv `pip install envshield` yields `4.8.1`, which no longer echoes a
warning-triggering source line from `check`, `scan` or `undeclared`: all
verified, not assumed. It ships only the `BL-182` (P0) fix, released with the
user's explicit, v4.8.1-only overrides for the same two open P1s as v4.8.0
(`BL-095`, `BL-166`'s gate half). Next: V0-2a (#50), then V0-1 (#14) and
V0-3 (#43), released together as v4.9.0.

**Previous release (v4.8.0):**
`v4.8.0` is the current released version: release commit `3483705`
(`v4.8.0^{commit}`; the annotated tag object is `0d1c956`), published by
`publish.yml` run `38571673133` with every job green (tests on 3.10-3.12,
PyPI trusted publishing with attestations generated, GitHub Release
created). `pip index versions envshield` lists `4.8.0` as latest, and a
clean-venv `pip install envshield` yields `4.8.0`: both verified, not
assumed. It ships `BL-154` (P0) and `BL-162`, the evaluator-backed `check`,
shared-schema Phases 1-6, and R0-1 to R0-7 (`BL-165`, `BL-167`, `BL-168`,
`BL-170`, and the report halves of `BL-163`/`BL-164`/`BL-166`/`BL-169`). It
was released with the user's explicit, v4.8.0-only overrides for two open
P1s: `BL-095` and `BL-166`'s gate half (recorded in BACKLOG.md).

**v5 plan amended 2026-10-14** (maintainer-approved A1–A4: development and
deployment lead the story, provider support returns to planning, a new
build order, CLI consolidation by stage), after a v4.8.0 trial on nine real
repositories (BACKLOG.md `BL-175`–`BL-188`). That trial found a P0,
`BL-182`: Python `SyntaxWarning`s echo user source lines, including secret
literals, past `scan`'s redaction. Fixed by V0-4 (#47, PR #49) and released
alone as v4.8.1 (see above). The full ordered v5 sequence is in ROADMAP.md's "v5 —
in progress" section; the amendment's text is on #14.

**Previous phase (updated 2026-10-01; commit status corrected 2026-10-14): Evaluator migration.** `check` now
runs on one evaluator (`envshield/core/evaluator.py`) with a versioned,
value-free report; decisions are in
[docs/architecture/evaluator-decisions.md](docs/architecture/evaluator-decisions.md),
step status in [progress.md](progress.md), findings in BACKLOG.md Part 5c.
It is committed (`bcf2133`) and unreleased. `BL-154` (P0, writes through
repository-controlled symlinks) is fixed and committed as `987acdd`, and its
regression `BL-162` as `e31c8f5`; both shipped in `v4.8.0`. Shared System Schema Phase 6 is committed (`26b821b`); the
paragraph below is its record.

**Previous phase (updated 2026-09-30): Shared System Schema.** Latest
release tag is `v4.7.4`. Phase 1 (shared schema projection) is committed as
`f34bfb9`, Phase 2 (explicit service `dir`) as `a2be864`, Phase 3
(physical-file contracts) as `e336812`, Phase 4 (out-of-scope
reporting) as `5a2c61e`, and Phase 5 (hooks) as `50720ad`, all
unreleased. Phase 6 (lifecycle acceptance) is committed as `26b821b`;
1639 tests passing. See
[progress.md](progress.md) for phase status. The
paragraphs below are the post-`v4.6.1` record, kept as history.

**Current phase: post-`v4.6.1`. Every release blocker in BACKLOG.md's Part 0
is fixed and shipped; the next implementation direction is an open decision.**
A 2026-08-21 release-readiness and marketing-claim audit reviewed the full
shipped surface (Phases 0-2C) end-to-end against live CLI reproductions.
This section previously summarized that audit as having returned "GO WITH
QUALIFICATIONS: no P0/P1 findings (no secret leakage, no false-clean on a
genuinely missing required variable)." **That summary was inaccurate and
was corrected on 2026-08-26** after a live-verification pass reproduced,
against current code, exactly the class of issue it claimed didn't exist:

- A P0 — a schema field with `secret = true` plus a real `defaultValue` was
  accepted and propagated into `.env.example`, generated Python, and
  generated TypeScript (`BACKLOG.md`'s `BL-001`). This was secret leakage.
  **Fixed 2026-08-26; released in `v4.6.1` on 2026-08-30** — see
  `BL-001`'s own entry for the full root-cause/fix account, including two
  further manifestations of the same root cause found and fixed in the
  same pass, in `explain` and `check`'s Rich table, that the original
  report and this section's prior wording didn't name).
- Three P1s — malformed Python config breaks the `check --json`/
  `doctor --json` machine-readable contract and can produce
  `"success": true` (`BL-002`, a false-clean). **Fixed 2026-08-26;
  released in `v4.6.1`** (see `BL-002`'s own entry;
  the same investigation also found and fixed `BL-092`, an uncaught crash
  on a binary/non-UTF-8 `.py` file in the same function, and left
  `BL-093`, a lower-confidence sibling gap in the Kubernetes parser, open
  as `NEEDS_EVIDENCE`). Generated TypeScript's `z.coerce.boolean()` turned
  the string `"false"` into `true` at runtime (`BL-003`); `scan`/
  `scan --staged` failed open on files over 1MB, reporting `clean: true`
  while silently skipping the one file that mattered (`BL-004`). **Both
  fixed 2026-08-26; both released in `v4.6.1`** (see each
  item's own `BACKLOG.md` entry).

Per this section's own release philosophy below, each independently
answered "yes" to "can this produce secret leakage" or "can this produce a
silent false-clean." **All four of `BL-001` through `BL-004` were fixed
in code** (commits `63d6581`, `77be1e5`, `f478f9f`, `134ef7e`) **and
released in `v4.6.1` on 2026-08-30**, together with `BL-104` (a fifth
blocker, the only one discovered after `v4.6.0` shipped) and `BL-020`.
`v4.6.1` is the latest released/tagged version. Note that the release did
not follow from the fixes being complete: per the "Versioning and Release
Cadence" section below, the blockers being closed did not by itself make a
release appropriate — that section's own evaluation ran first, and the user
authorized it. The documentation/
positioning pass this section previously described as having "closed out"
the audit — README's `secret`-field wording and new Known Limitations
section, the CLI tagline, CHANGELOG's Python-vs-JS/TS discovery wording,
ROADMAP.md's reconciliation against shipped code — did happen and remains
accurate; it addressed the audit's documentation/marketing-claim findings
only. The error being corrected here is that this section then described
the *entire* audit as closed out, when its P0/P1 code-correctness findings
were not addressed and, per direct re-verification, still aren't. Phase
0C's DI-1, DI-2, hook-scoping, and CI-lint items remain shipped; only
`pytest-cov`/coverage tooling remains open there (P3, non-blocking,
tracked as `BL-015`). The same audit's three P2 deployment-parser gaps
(Kubernetes `secretKeyRef`/`configMapKeyRef` key-vs-name matching,
Kubernetes `envFrom.prefix`, Docker Compose `${VAR-default}`) are tracked
in **[BACKLOG.md](BACKLOG.md)** as `BL-011` — not "filed in ROADMAP.md's
backlog" as previously stated; ROADMAP.md does not itemize individual
findings and never did. 3.8 (secret-keyword semantic classification) and
3.10 (batch/all-container check) remain explicitly deferred; their exact
original content could not be located during the 2026-08-26 reconciliation
pass and is not represented in BACKLOG.md — this numbering is a loose end,
not a resolved cross-reference, until someone locates what it originally
referred to. The next implementation direction past resolving `BL-001`
through `BL-004` is still an open decision.

**Release philosophy — optimize for a trustworthy v1, not zero known
bugs.** A known, bounded, honestly-documented P2/P3 limitation is
acceptable to ship with. A P0/P1 secret-safety or correctness issue is not
— see ROADMAP.md's severity scheme. Before proposing a new pre-release
engineering task, ask:

1. Does this break a core v1 promise?
2. Can it produce secret leakage?
3. Can it produce a silent false-clean on genuinely missing/invalid
   required configuration?
4. Can it corrupt generated schemas or cause destructive behavior?
5. Does it affect a common workflow EnvShield explicitly claims to
   support?

If every answer is no and the behavior can be honestly documented, it
belongs in [BACKLOG.md](BACKLOG.md) as post-v1 work, not immediate
implementation — do not fix a P2/P3 finding just because it was found (see
BACKLOG.md's Part 2/3 for current examples of exactly this).

**Release status (rewritten 2026-08-30, after `v4.6.1` published).**
`v4.6.1` is the current released version: tagged `dd26c25`, published to
PyPI, GitHub Release created, all stages of `publish.yml` green including
the Sigstore attestation. `pip install envshield` into a clean venv yields
`4.6.1`, and `pip index versions envshield` reports it as LATEST — both
verified directly, not assumed. It shipped `BL-001` through `BL-004`,
`BL-104`, and `BL-020`.

The tag is annotated and points at `dd26c25`; note that `git rev-parse
v4.6.1` returns the *tag object*, so use `v4.6.1^{commit}` when comparing
against a commit SHA. `dd26c25` is a parent of `main`'s tip rather than the
tip itself: `main` had diverged from `origin/main` by one documentation-only
commit, which was merged in after the tag was created. Deliberate, and
harmless — the merged commit touches only `CONTRIBUTING.md`, which ships in
neither the wheel nor the sdist.

This paragraph previously carried three claims that were all wrong, kept
here as a record of what drifted rather than silently deleted:
- *"PyPI's currently published version is therefore still `4.5.1`."* False
  by 2026-08-30 — `v4.6.0` had in fact reached PyPI.
- *"the publish job failed at the Sigstore attestation step
  (`RekorClientError` ... HTTP 502)"* — true of the 2026-08-19 run, but it
  was never the whole story: **a second `v4.6.0` publish run succeeded on
  2026-08-23** (workflow run `32629882893`, versus the failed
  `32244573871`). That is how `4.6.0` reached PyPI; the earlier note's
  "exactly how is unrecorded" is now resolved.
- *"`v4.6.0` was tagged ... 2026-08-19"* and *"five further engineering
  fixes (3.2/3.3/3.5, 3.4, 3.6, 3.7, 3.9) are committed locally on top of
  `v4.6.0`."* Both false, exactly as `BL-091` recorded: `v4.6.0` is a
  **lightweight** tag on commit `332e692`, dated **2026-08-23**, and the
  "five fixes" labels match nothing in `git log`. `BL-091` is closed by
  this rewrite.

Do not recreate or modify either the `v4.6.0` or `v4.6.1` tag, bump the
version, or run the publish workflow without explicit instruction.

**Post-v1 direction (2026-08-23 pass).** ROADMAP.md's post-release backlog
was reconciled against the actual shipped code and reorganized into
committed/exploratory/demand-gated tiers (see ROADMAP.md's "Post-v1
direction" section). One new durable architectural boundary came out of
this pass and is captured in §2 above: external secret-provider
references. Everything else discussed in that pass — broader
source-language discovery beyond Python/JS-TS, a runtime leak-defense
wrapper, and deployment targets beyond Compose/Kubernetes — stays
exploratory/demand-gated backlog in ROADMAP.md, not a charter-level
commitment; do not treat any of it as already decided or scoped. A
separate marketing/SEO strategy was also developed in that pass; it is
deliberately not reflected here or in ROADMAP.md — this charter and
ROADMAP.md describe product/engineering direction only.

**Relevant existing modules:** `envshield/core/scanner.py`,
`envshield/core/schema_types.py`, `envshield/core/schema_manager.py`,
`envshield/config/manager.py`, `envshield/core/setup_manager.py`,
`envshield/core/generator.py`, `envshield/parsers/_kubernetes.py`,
`envshield/parsers/_docker_compose.py`, `envshield/core/dependency_snapshot.py`,
`envshield/core/dependency_diff.py`, `envshield/utils/git_utils.py`,
`envshield/core/schema_scope.py`, `envshield/core/schema_snapshot.py`.

See ROADMAP.md for the full phase-status table, release-blocker history,
and Phase 2C backlog.

---

## 20. Two-pass workflow

After implementation: **Pass 1 — Engineering Review** (correctness,
security, architecture, tests, compatibility, performance, error handling,
CLI UX). **Pass 2 — Product Review** (user value, real-world usefulness,
market overlap, differentiation, adoption friction, future commercial
value). Report findings first; do not auto-modify code during review.

---

## 21. Final principle

Every EnvShield feature should reinforce: **EnvShield enforces configuration
contracts across code, Git, and deployments.** When choosing between two
implementations, prefer the one that makes configuration explicit,
understandable, verifiable, diffable, enforceable, observable, and safe.

Do not optimize for feature count. Optimize for trust — and remember that
trust is exactly what the six P0 findings in this audit spent.

---

## 22. Git, Commit, and Release Policy

### Commit authorship

All commits created for EnvShield must be authored solely under the
repository owner's configured Git identity.

Codex must NOT:

- add `Co-authored-by:` trailers
- add Codex/Anthropic as a co-author
- add AI attribution to commit messages or PR descriptions
- change the repository owner's Git identity
- configure a different global or local Git user
- amend commits authored by the repository owner unless explicitly instructed

When Codex creates a commit, use the repository's existing Git identity.
Before committing, verify (and do not change these values):

```bash
git config user.name
git config user.email
```

Commit messages should follow the repository's existing conventional style.

### Normal development commits

Commits follow the delivery loop (see "Engineering Task Workflow"). An
approved issue authorizes Codex to create its dedicated branch, commit on
that branch, push that branch, and open a PR. Codex must NOT commit to
`main`, and must NOT merge, bump versions, tag, push tags, or publish
without explicit authorization (§23).

```
approved issue → dedicated branch → implementation → tests → verification
  → self-review → finding reconciliation → documentation consistency
  → commit → push branch → PR → review
  → merge (explicit authorization only) → close issue
```

Work with no approved issue still requires an explicit instruction to
commit. Never include unrelated changes in a commit.

Before committing:

1. Inspect `git status`.
2. Inspect `git diff`.
3. Inspect `git diff --cached` if applicable.
4. Confirm only intended files are included.
5. Run the relevant tests.
6. Confirm the commit contains only the intended change.

---

## Versioning and Release Cadence

The pipeline, in order, with a hard boundary in the middle:

```
engineering commits → accumulated changes → release candidate / release review
  → version bump → tag + push → CI publication
```

Everything left of "release candidate / release review" is §22's territory
(normal development). Everything from "version bump" onward is §23's
territory (the mechanical publish steps, run only after explicit
authorization). This section owns the boundary itself — the judgment call
of *whether* accumulated commits currently constitute something worth
proposing as a release. **An engineering task or backlog item being
completed must never, by itself, trigger a version bump or a release.**
Closing `BL-001` did not, by itself, make v4.6.1 happen; nothing does,
until this section's own process runs and the user authorizes it. `v4.6.1`
did eventually ship (2026-08-30) — but only after that evaluation was
performed and explicitly approved, which is the point, not a counterexample.

### Development commits

- Bug fixes, features, documentation changes, refactors, and backlog work
  may be committed during normal development, per §22.
- A commit does not imply a release.
- Do not bump the application version for every commit.
- Do not create release tags for normal development commits.
- Do not push automatically (§22).
- Do not publish automatically (§23).

### Release decision

A release should happen only when there is a coherent, user-facing set of
changes appropriate to publish — not on a schedule and not because a task
finished. Before proposing one, evaluate:

1. What user-facing changes have accumulated since the previous release
   (the most recent tag — `git log <last-tag>..HEAD`, the same tracking
   §19's own release-status note keeps for what is committed but not yet
   part of a released version)?
2. Do the accumulated fixes/features form a coherent release, or is this
   an arbitrary midpoint?
3. Are there open release blockers (see below)?
4. Is the current state actually safe to publish?
5. Do `CHANGELOG.md` and any other release-facing documentation accurately
   describe what's included?
6. Per `.bumpversion.cfg`'s existing patch/minor/major convention (§23),
   which increment does this set of changes actually call for?
7. Is there an actual reason to publish *now*, rather than continuing to
   accumulate changes?

Do not adopt an arbitrary "release every N commits" or "release every N
days" cadence — question 7 above exists specifically to rule that out.

### Release triggers

A release *may* be appropriate when, for example:

- one or more important user-facing features are complete,
- important bug or security fixes form a meaningful release,
- a milestone or phase reaches a coherent shipped state,
- compatibility or behavior changes need to be distributed, or
- accumulated changes have reached a meaningful release boundary.

These are illustrative, not automatic triggers — each one still has to
clear the full "Release decision" evaluation above before it turns into a
proposal, and even then only into a *proposal*, not an action.

### Release blockers

Before proposing or performing a release, check **every open P0/P1
finding in BACKLOG.md, not only those currently listed under Part 0** — and
this charter's §4 release principles. Do not recommend or perform a release
while a release-blocking finding remains open, unless this policy is
explicitly overridden by the user for that specific release.

**Corrected 2026-08-30, after `v4.6.1` shipped with an open P0 (`BL-005`)
that this section's own prior wording let slip through.** This section
previously said to check "BACKLOG.md's Part 0 ... for open P0/P1 findings,"
phrasing that reads Part 0's contents as coextensive with "every open P0/P1
finding" — false the moment a finding's priority is elevated after it was
already filed elsewhere: BACKLOG.md's Parts are organized by a finding's
provenance (which report or pass surfaced it), not by its current severity,
and nothing relocates a finding when its priority changes. `BL-005` sat in
Part 1 (whose own header reads "not P0/P1 in the original report") with a
live `Priority: P0` line for days before `v4.6.1`'s release-readiness
review — a review that checked Part 0's contents, found it empty, and
never surfaced `BL-005` because the check only ever looked there. A release
gate that can be satisfied by a Part being empty, while an equally-severe
finding sits one Part over, is not a real gate. Part 0 remains useful as a
**curated, already-triaged view** of the findings that were release-blockers
at the time they were filed — it does not relieve anyone performing a
release-readiness review of scanning the full file (`grep -n 'Priority:.*P[01]' BACKLOG.md` or
equivalent) for every currently-open P0/P1, wherever it lives.
BACKLOG.md's Part 0 is a starting point, not the current, complete, living
list — not §4's "Release blockers" subsection, which is historical (see its
own note), and not ROADMAP.md, which does not itemize individual findings.

---

## 23. Release and Publishing Policy

EnvShield uses the repository's existing `bump2version` release workflow.
Do NOT invent or substitute a different release process.

Publishing is a privileged operation. Codex must NOT:

- publish a release automatically
- run `bump2version` unless explicitly instructed
- create release tags unless explicitly instructed
- push commits automatically
- push tags automatically
- publish to PyPI manually
- create GitHub releases manually
- modify release configuration without explicit instruction

Normal development work must never trigger a release.

### Required EnvShield release workflow

When the user explicitly asks to publish a release, follow this process
exactly.

**1. Verify the working tree is clean.**

```bash
git status --short
```

`bump2version` requires a clean working tree. Do not proceed if there are
uncommitted changes — stop and report them. Do not automatically commit
unrelated changes merely to make the tree clean.

**2. Update `CHANGELOG.md` separately.**

Before running `bump2version`, update `CHANGELOG.md` (new `## [X.Y.Z] -
<date>` section, or whatever the existing changelog format calls for), then
commit it on its own:

```bash
git add CHANGELOG.md
git commit -m "docs: update changelog for vX.Y.Z"
```

Do not combine the changelog commit with the version bump.

**3. Bump the version.**

```bash
bump2version patch   # bug fixes
bump2version minor   # new backwards-compatible features
bump2version major   # breaking changes
```

The repository's existing bump2version configuration is authoritative. Do
not manually edit the version files instead of using `bump2version`. It is
expected to update the version in `pyproject.toml`, update `.bumpversion.cfg`,
create the release commit, and create the corresponding `vX.Y.Z` Git tag.

**4. Push the commit and tag** — only after the user explicitly authorizes
publishing:

```bash
git push
git push --tags
```

Do not push automatically as part of normal development.

**5. GitHub Actions performs publishing.** The tag push triggers
`publish.yml`, which runs tests, builds the sdist/wheel, publishes to PyPI
through trusted publishing, and creates the corresponding GitHub Release. Do
not manually upload packages to PyPI. Do not manually create a GitHub
Release unless the workflow fails and the user explicitly asks for manual
recovery.

**6. Verify the release.** After an authorized release: inspect the GitHub
Actions workflow, confirm the test job succeeds, confirm the publish job
succeeds, verify the PyPI package version, verify the GitHub Release, and
report any failure clearly. Do not claim a release succeeded without
verifying the relevant workflow result.

### Special case: existing version without a tag

If the repository already contains a committed version (e.g. `4.0.1`) but
the corresponding `v4.0.1` tag does not exist, do NOT run `bump2version`
blindly. First determine:

```bash
git describe --tags --always
git tag --list
git log -1 --oneline
```

Then report the state and ask the user whether to create and push the
missing existing-version tag, or proceed with the next version bump. Do not
accidentally skip a release version.

### Release safety rule

A release is always an explicit user-authorized operation. Even if tests
pass, the working tree is clean, the changelog is ready, the version
appears correct, and CI appears ready — Codex must still wait for explicit
authorization before running `bump2version`, creating a release tag, pushing
release commits, pushing tags, or triggering publication.

### Release review

When the "Versioning and Release Cadence" section's Release decision
evaluation concludes a release is worth proposing, do NOT immediately run
`bump2version`. First provide a release-readiness report — this is the
"release candidate / release review" step in that section's pipeline —
containing:

- current version and proposed version
- proposed release type (patch/minor/major) and why
- user-facing changes included since the previous release (commits and,
  where relevant, the backlog items they close)
- remaining open release blockers, if any (BACKLOG.md's Part 0)
- tests and lint status (actually run, not assumed)
- `CHANGELOG.md` status (updated and accurate, or what's missing)
- website and hosted docs status (www.envshield.dev and docs.envshield.dev,
  source in the separate `envshield_website` repository): do they describe
  this release? A user-visible change ships with its website update or a
  recorded reason why not
- working-tree status
- the expected tag and the publishing workflow that will be triggered
- the reason this is a meaningful release boundary, not merely "a task
  finished" (see Release decision, question 7)

Then wait for explicit authorization to execute the release. Never publish
merely because an engineering task or backlog item is complete.

### Important

Never add a `Co-authored-by` trailer to any EnvShield commit. All EnvShield
commits must remain authored by the repository owner. Do not modify Git
identity configuration. Do not publish anything unless explicitly instructed
by the user.
