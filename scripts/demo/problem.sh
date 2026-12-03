#!/usr/bin/env bash
# The README/website problem GIF: how a missing configuration variable gets
# through today, with no EnvShield anywhere. A coding agent adds one config
# read (and sets it in the test fixture), the tests pass, the change is
# merged, a teammate's app crashes on start, and the production container
# exits. Every frame is real output; the deploy is a real `docker compose up`.
#
# Needs: docker with compose, python3 with pytest (PY=/path/to/python).
# Re-record (agg: see scripts/demo/demo.sh):
#   docker pull python:3.12-slim
#   python3 scripts/demo/record.py 100 38 /tmp/problem.cast bash scripts/demo/problem.sh
#   agg --theme monokai --font-size 14 --idle-time-limit 2.5 /tmp/problem.cast docs/assets/envshield-problem.gif
set -euo pipefail
PY=${PY:-python3}
work=$(mktemp -d)
cleanup() { (cd "$work/server" 2>/dev/null && docker compose down -t 0 >/dev/null 2>&1) || true; rm -rf "$work"; }
trap cleanup EXIT
g() { git -c commit.gpgsign=false -c user.email=dev@example.com -c user.name=dev "$@"; }

# --- the shop project: an api service, its tests and its Compose file ---
mkdir -p "$work/origin/api" && cd "$work/origin"
g init -q -b main
cat > api/app.py <<'EOF'
import os
from pathlib import Path

# Local development: load api/.env if there is one.
env_file = Path(__file__).with_name(".env")
if env_file.exists():
    for line in env_file.read_text().splitlines():
        key, _, value = line.partition("=")
        os.environ.setdefault(key, value)

DATABASE_URL = os.environ["DATABASE_URL"]
PORT = int(os.environ.get("PORT", "8000"))

if __name__ == "__main__":
    print(f"api listening on :{PORT}")
EOF
cat > api/test_app.py <<'EOF'
import importlib

import pytest


@pytest.fixture(autouse=True)
def env(monkeypatch):
    monkeypatch.setenv("DATABASE_URL", "postgres://test@localhost/test")


def test_app_loads():
    import app

    importlib.reload(app)
    assert app.PORT == 8000
EOF
cat > docker-compose.yml <<'EOF'
name: shop
services:
  api:
    image: python:3.12-slim
    command: python /app/app.py
    volumes: ["./api:/app:ro"]
    environment:
      DATABASE_URL: postgres://app@db/shop
      PORT: "8000"
EOF
printf '.env\n__pycache__/\n.pytest_cache/\n' > .gitignore
g add -A && g commit -qm "shop api"
g clone -q "$work/origin" "$work/teammate"
printf 'DATABASE_URL=postgres://app@localhost/shop\nPORT=8000\n' > "$work/teammate/api/.env"
g clone -q "$work/origin" "$work/server"
g switch -q -c agent/stripe-webhook
clear

# --- the recorded part ---
type_cmd() { printf '\033[1;32m$\033[0m '; for ((i = 0; i < ${#1}; i++)); do printf '%s' "${1:i:1}"; sleep 0.03; done; echo; sleep 0.4; }
say() { printf '\033[2m# %s\033[0m\n' "$1"; sleep 1.2; }

say "A coding agent's task: \"add Stripe webhook support to the api\"."
sed -i 's|^PORT = .*|&\nSTRIPE_WEBHOOK_SECRET = os.environ["STRIPE_WEBHOOK_SECRET"]  # Stripe webhooks|' api/app.py
sed -i 's|^    monkeypatch.setenv("DATABASE_URL".*|&\n    monkeypatch.setenv("STRIPE_WEBHOOK_SECRET", "whsec_test")|' api/test_app.py
type_cmd "git diff"; git --no-pager diff -U1 --color=always | grep -v -E $'^(\e\\[1m)?(index|---|\\+\\+\\+) '; sleep 2.5
echo
say "Its tests pass: the fixture sets the new variable too."
type_cmd "pytest -q api"; (cd api && "$PY" -m pytest -q -p no:cacheprovider 2>&1 | tail -1); sleep 2
g commit -qam "Add Stripe webhook support"
echo
say "The pull request looks fine. It's approved and merged."
g switch -q main
type_cmd "git merge agent/stripe-webhook"; g merge -q --no-ff -m "Merge pull request: Stripe webhooks" agent/stripe-webhook && git --no-pager log --oneline -1; sleep 2
echo
say "A teammate pulls and starts the api."
cd "$work/teammate" && g pull -q
type_cmd "python api/app.py"; "$PY" api/app.py 2>&1 | grep -E 'app.py|STRIPE|Error' | sed "s|$work/teammate/||" || true; sleep 2.5
echo
say "Production deploys the same commit."
cd "$work/server" && g pull -q
type_cmd "docker compose up api"; docker compose up api --no-color 2>&1 | grep -v 'Network\|Container\|Attaching\|^\s*$' | sed -e 's/\x1b\[K//g' -e 's/^api-1  | //' | grep -E 'app.py|STRIPE|Error|exited' || true; sleep 3
echo
say "Nothing failed until something broke."
sleep 2
