# Show the problem: a failure GIF and real evidence

Date: 2026-12-04. Status: proposed.

## Why

Before approaching the open-source projects EnvShield was trialed on, the
README and the website must *show* the problem EnvShield solves, not only
describe it, and show why it matters now that coding agents write much of
the code. Today both pages describe the problem in text; the only GIF shows
the solution.

## Goals

1. A GIF of the failure as it happens today, with no EnvShield: an agent
   adds one config read, tests pass, the PR merges, a teammate's app
   crashes, the deploy fails.
2. Real, anonymized evidence that this happens in well-known projects,
   from re-running v5.0.0 on the nine trial projects.
3. Both on the README and the website, in "The problem" section, ahead of
   the solution.
4. A blog post on the website, "The variable your agent added", that joins
   the two and links to the solution.

## Non-goals

- No new EnvShield feature or CLI change.
- No contact with, issues on, or PRs to the trial projects (separate,
  later, maintainer-approved outreach).
- No diagram of "config in eight places" (approach C, dropped).

## Anti-goals (a failure even if it ships)

- **Naming or identifying a trial project** in anything public: no name,
  no repo-specific variable names, no file paths, no counts precise enough
  to identify one project together with a description ("a popular
  analytics platform with 946"). Describe them by category at most, and
  round or range numbers.
- **Overclaiming.** A raw "reads not in `.env.example`" count includes
  legitimate reads (`NODE_ENV`, `CI`, framework internals, optional reads
  with a default). Public numbers count only reads reviewed by hand as
  real configuration, and say exactly what was counted.
- **Faked output.** Every frame of the GIF is real output from a script in
  the repository, as with the existing demo.
- **The problem section turns into a feature list** (feedback:
  problem-first docs). No EnvShield command appears in the problem GIF.

## Approaches

- **A. Failure GIF** (chosen): visceral, shows the agent angle; staged.
- **B. Real evidence, anonymized** (chosen): proves it is common; numbers
  alone don't show what breaks.
- **C. Drift diagram** (dropped): abstract; every competitor has one.

The maintainer chose A and B together (2026-12-04): A shows how it breaks,
B shows it is real.

## Design

### A. The failure GIF

`scripts/demo/problem.sh`, recorded with the existing `record.py` + `agg`
(same theme and size as `envshield-demo.gif`), output
`docs/assets/envshield-problem.gif`, under ~25 s. Same `shop` project as
the solution demo, so the two GIFs read as before/after.

1. `# The agent's task: "add Stripe webhook support"` — the diff: one new
   line, `os.environ["STRIPE_WEBHOOK_SECRET"]`.
2. `pytest` — passes (the test fixture sets the environment, as real test
   suites do).
3. The change is merged (a real `git merge` into `main`).
4. `# A teammate pulls and starts the api` — `python api/app.py` fails with
   `KeyError: 'STRIPE_WEBHOOK_SECRET'`.
5. `# Production deploy` — the api starts with the environment its Compose
   file gives it and exits 1. Real Docker if the recording machine runs it;
   otherwise the same process started with exactly the Compose
   `environment:` values, labeled honestly as such (builder's call, stated
   in the script header).
6. Closing line: `# Nothing failed until something broke.`

### B. The evidence

1. Re-run `envshield` 5.0.0 (`init --yes`, then `check --json`) on fresh
   clones of the nine projects' current default branches, under
   `~/envshield-trials/2026-12-04-problem-evidence` (read-only, §
   real-repository trial rules).
2. For each project, review the "read by code, declared in no config file"
   list by hand. Count separately: (a) all such reads, (b) reads reviewed
   as real application configuration, (c) of those, reads with no default
   (a missing value fails or breaks a feature).
3. Save per-project results (names and file:line only, never values) as
   `~/envshield-oss-evidence/2026-12-04-v5.0.0/`, kept private for the
   outreach issues. Any EnvShield bug found goes in BACKLOG.md as a dated
   trial block.
4. Public summary: anonymized, by category ("an analytics platform", "a
   scheduling app"), with ranges, plus the method in one paragraph. Final
   wording follows the numbers; if (b)/(c) are small, the claim is made
   smaller, not the method looser.

### Placement

- **README** "The problem": the failure GIF right after the opening
  paragraph, then one evidence sentence with a link to the blog post. The
  existing bullets and "Why not just ask an AI?" stay.
- **Website** landing "The problem": the same GIF (through the existing
  `gif-lightbox.js`), and a small evidence strip (three or four anonymized
  figures with a "how we counted" link to the post).
- **Blog post** `public/blog/the-variable-your-agent-added.html`, in the
  existing blog template; added to the blog index and `sitemap.xml`.
  Outline: the failure (GIF) → why agents make it more frequent → what we
  found in nine open-source projects (anonymized, method) → why the agent
  can't be the check → a contract and a check (solution GIF) → try it.

### Delivery

- One envshield issue ("Show the problem: failure GIF and evidence"),
  branch, PR: `problem.sh`, the GIF, README changes, BACKLOG trial block if
  any. One envshield_website PR: landing changes and the post.
- Merges need the maintainer's authorization, as always.

## Left to the builder

The GIF's exact pacing and comments, the evidence strip's visual style
(within the site's existing styles), and the blog post's prose.
