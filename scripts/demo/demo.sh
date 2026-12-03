#!/usr/bin/env bash
# The README/website demo, one change through the three stages: a coding
# agent adds a config read; EnvShield catches it in the code (development),
# in the local .env and the Compose container, in the deploy environment
# (deployment), and tells a new developer what to set (onboarding).
#
# Re-record (needs agg: a release binary from https://github.com/asciinema/agg/releases,
# or cargo install --git https://github.com/asciinema/agg):
#   python3 scripts/demo/record.py 100 44 /tmp/demo.cast bash scripts/demo/demo.sh
#   agg --theme monokai --font-size 14 --idle-time-limit 2.5 /tmp/demo.cast docs/assets/envshield-demo.gif
set -euo pipefail
ES=${ENVSHIELD:-envshield}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

# --- a two-service project with a registered Compose file ---
git init -q -b main && git config user.email demo@example.com && git config user.name demo
mkdir api worker
printf 'import os\n\nDATABASE_URL = os.environ["DATABASE_URL"]\nPORT = int(os.environ.get("PORT", "8000"))\n' > api/app.py
printf 'import os\n\nDATABASE_URL = os.environ["DATABASE_URL"]\n' > worker/jobs.py
cat > env.schema.toml <<'EOF'
[DATABASE_URL]
description = "Postgres connection string"
type = "url"
secret = true
services = ["api", "worker"]

[PORT]
description = "Port the API listens on"
type = "port"
defaultValue = "8000"
services = ["api"]
EOF
cat > envshield.yml <<'EOF'
project_name: shop
schema: env.schema.toml
environments: [production]
services:
  api:
    dir: api
  worker:
    dir: worker
manifests:
  - file: docker-compose.yml
    containers:
      api: api
      worker: worker
EOF
cat > docker-compose.yml <<'EOF'
services:
  api:
    build: ./api
    environment:
      DATABASE_URL: postgres://app@db/shop
      PORT: "8000"
  worker:
    build: ./worker
    environment:
      DATABASE_URL: postgres://app@db/shop
  db:
    image: postgres:16
EOF
printf 'DATABASE_URL=postgres://app@localhost/shop\nPORT=8000\n' > api/.env
printf 'DATABASE_URL=postgres://app@localhost/shop\n' > worker/.env
printf '.env\n' > .gitignore
git add -A && git commit -qm "shop: api + worker"
clear

# --- the recorded part ---
type_cmd() { printf '\033[1;32m$\033[0m '; for ((i = 0; i < ${#1}; i++)); do printf '%s' "${1:i:1}"; sleep 0.03; done; echo; sleep 0.4; }
say() { printf '\033[2m# %s\033[0m\n' "$1"; sleep 1.2; }

say "A coding agent just added a webhook endpoint to the api service."
printf '\n# webhook endpoint (added by agent)\nSTRIPE_WEBHOOK_SECRET = os.environ["STRIPE_WEBHOOK_SECRET"]\n' >> api/app.py
type_cmd "git diff --stat"; git --no-pager diff --stat; sleep 1.5
say "Development: the check the agent's hook and CI run catches the new read."
# stdin from /dev/null: run every service, as CI does (no service picker).
type_cmd "envshield check --since HEAD --code-only"; COLUMNS=100 "$ES" check --since HEAD --code-only </dev/null || true; sleep 3
say "Declare it once in the project contract, for the api service only:"
printf '\n[STRIPE_WEBHOOK_SECRET]\ndescription = "Signs Stripe webhook events"\nsecret = true\nservices = ["api"]\n' >> env.schema.toml
type_cmd "tail -4 env.schema.toml"; tail -4 env.schema.toml; sleep 2
say "Now every service, in the local .env and the Compose file:"
type_cmd "envshield check"; COLUMNS=100 "$ES" check </dev/null || true; sleep 3
say "Deployment: the last step before the api starts in production."
export DATABASE_URL=postgres://app@db/shop PORT=8000
type_cmd "envshield check --runtime --env production --service api"; COLUMNS=100 "$ES" check --runtime --env production --service api </dev/null || true; sleep 3
unset DATABASE_URL PORT
say "Onboarding: what a new developer on the api service still needs."
type_cmd "envshield setup --service api --non-interactive"; COLUMNS=100 "$ES" setup --service api --non-interactive </dev/null 2>&1 | sed -n '/READY\|SET YOURSELF\|NEEDS ACCESS\|OPTIONAL\|required variables/p' || true; sleep 3
say "One contract, checked in the code, the deploy and the onboarding."
sleep 2
