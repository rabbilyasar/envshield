# Show the Problem Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A failure GIF and anonymized real-project evidence in the README, the website and a blog post.

**Architecture:** A recorded shell script (same pipeline as `scripts/demo/demo.sh`), a read-only re-run of v5.0.0 on nine trial projects reviewed by hand, and HTML/Markdown edits in two repositories.

**Tech Stack:** bash, `scripts/demo/record.py`, agg 1.9.0, envshield 5.0.0 (PyPI), static HTML site.

**Spec:** `docs/superpowers/specs/2026-12-04-show-the-problem-design.md`

## Global Constraints

- No trial project named or identifiable in anything public (no names, variable names, paths, exact counts tied to a description).
- Public numbers count only reads reviewed by hand; say what was counted.
- Every GIF frame is real output from a committed script; no EnvShield command in the problem GIF.
- Same agg settings as the solution GIF: `--theme monokai --font-size 14 --idle-time-limit 2.5`, 100x44.
- No secret value in any saved output (trial rule §4); evidence keeps names and file:line only.
- No contact with trial repositories. Merges need the maintainer's authorization.

## Review Focus

1. The GIF's `pytest` passing must be honest: the test sets the env in a fixture, visibly.
2. The deploy step must not imply Docker if Docker didn't run.
3. A category label plus a range must not identify one project (e.g. only one "analytics platform" with 900+): use ranges wide enough, or aggregate.
4. Evidence JSON must contain no values (grep every output for each repo's `.env`/`.env.example` values).
5. Website GIF must load from the site's own `public/gifs/` (no hotlink to GitHub raw).

---

### Task 1: Issue and branches

- [ ] Create envshield issue "Show the problem: failure GIF and evidence" linking the spec.
- [ ] Worktree `~/projects/envshield-problem/envshield` on branch `docs/<issue>-show-the-problem`; website branch `docs/show-the-problem` from `origin/main`.

### Task 2: Failure GIF

**Files:** Create `scripts/demo/problem.sh`; create `docs/assets/envshield-problem.gif`.

- [ ] Write `problem.sh`: same `shop` setup as `demo.sh` plus `api/test_app.py` whose fixture sets `DATABASE_URL`/`PORT`/`STRIPE_WEBHOOK_SECRET` via `monkeypatch`; recorded part per spec steps 1-6 (agent diff, `pytest -q` pass, `git merge`, teammate `python api/app.py` → `KeyError`, production start → exit 1, closing line).
- [ ] Deploy step: real `docker compose up api` if `docker info` succeeds on the recording machine, else `env -i` with exactly the Compose `environment:` values, the comment saying so.
- [ ] Run it unrecorded; check each step's output is the expected one.
- [ ] Record and render; view frames; under ~25 s.

### Task 3: Evidence re-run

- [ ] Fresh shallow clones of the nine projects into `~/envshield-trials/2026-12-04-problem-evidence`; record commit SHAs.
- [ ] Run envshield 5.0.0 `init --yes` and `check --json` per project; save outputs; time slow ones.
- [ ] Grep all outputs for every value in each repo's `.env*` files: none may appear (P0 otherwise).
- [ ] Hand-review each undeclared list into (a) all, (b) real app config, (c) of (b), no default. Save per project in `~/envshield-oss-evidence/2026-12-04-v5.0.0/` + README table.
- [ ] Any EnvShield bug: BACKLOG.md trial block, next BL is BL-234.

### Task 4: README

- [ ] In "The problem": the problem GIF after the opening paragraph (alt text describing each step), one anonymized evidence sentence linking to the blog post URL `https://www.envshield.dev/blog/the-variable-your-agent-added`.
- [ ] Commit spec, plan, script, GIF, README (and BACKLOG if any); push; PR closing the issue.

### Task 5: Website

**Files:** `public/gifs/envshield-problem.gif`, `public/index.html`, `public/blog/the-variable-your-agent-added.html`, `public/blog/index.html`, `public/sitemap.xml`.

- [ ] Landing "The problem": GIF (lightbox, like the demo GIF) and an evidence strip of 3-4 anonymized figures linking to the post.
- [ ] Blog post in the existing template, outline per spec; add to blog index and sitemap.
- [ ] Open locally (playwright screenshot) and check layout on desktop and mobile widths; commit; push; PR.
