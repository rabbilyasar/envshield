# envshield/tests/test_ci_integration.py
"""V7-4 (#46): the GitHub Action (action.yml) and the pre-commit hooks
(.pre-commit-hooks.yaml) wrap the CLI with no logic of their own. These
tests run the exact commands those files declare, so a renamed command or
flag breaks here, not in a user's CI.

The action itself runs in .github/workflows/action.yml.
"""

import json
import os
import shlex
import subprocess
from pathlib import Path

import pytest
import yaml
from typer.testing import CliRunner

from envshield.cli import app

runner = CliRunner()

REPO = Path(__file__).resolve().parents[2]


def _git(*args):
    subprocess.run(["git", *args], check=True, capture_output=True)


def _write(path, content):
    with open(path, "w") as f:
        f.write(content)


def _hooks():
    with open(REPO / ".pre-commit-hooks.yaml") as f:
        return yaml.safe_load(f)


def _action():
    with open(REPO / "action.yml") as f:
        return yaml.safe_load(f)


def _cli_args(command):
    """'envshield check --x' -> ['check', '--x']."""
    words = shlex.split(command)
    assert words[0] == "envshield", command
    return words[1:]


@pytest.fixture
def project(tmp_path):
    """A committed project whose code reads only what the contract declares."""
    with runner.isolated_filesystem(temp_dir=tmp_path):
        _git("init", "-q")
        _git("config", "user.email", "t@example.com")
        _git("config", "user.name", "T")
        _git("config", "commit.gpgsign", "false")
        _write("envshield.yml", "services:\n  api:\n    schema: env.schema.toml\n")
        _write("env.schema.toml", '[PORT]\ndescription = "p"\n')
        _write(".env", "PORT=8000\n")
        _write(".gitignore", ".env\n")
        _write("app.py", 'import os\nPORT = os.environ["PORT"]\n')
        _git("add", "-A")
        _git("commit", "-q", "-m", "base")
        yield


def _seed_undeclared_read():
    _write("new.py", 'import os\nos.getenv("SEEDED_UNDECLARED")\n')
    _git("add", "new.py")


HOOK_IDS = ["envshield-check", "envshield-undeclared"]


def test_the_hooks_are_the_documented_two():
    assert [hook["id"] for hook in _hooks()] == HOOK_IDS


@pytest.mark.parametrize("hook", _hooks(), ids=lambda hook: hook["id"])
def test_each_hook_runs_once_per_commit_not_per_file(hook):
    """'check' takes one optional FILE: per-file arguments would be read as
    a local env file."""
    assert hook["language"] == "python"
    assert hook["pass_filenames"] is False
    assert hook["always_run"] is True


@pytest.mark.parametrize("hook", _hooks(), ids=lambda hook: hook["id"])
def test_each_hook_passes_a_clean_project(project, hook):
    result = runner.invoke(app, _cli_args(hook["entry"]))

    assert result.exit_code == 0, result.stdout


@pytest.mark.parametrize("hook", _hooks(), ids=lambda hook: hook["id"])
def test_each_hook_blocks_a_new_undeclared_read(project, hook):
    _seed_undeclared_read()

    result = runner.invoke(app, _cli_args(hook["entry"]))

    assert result.exit_code == 1, result.stdout
    assert "SEEDED_UNDECLARED" in result.stdout


def test_the_undeclared_hook_needs_no_local_file(project):
    os.remove(".env")
    (hook,) = [h for h in _hooks() if h["id"] == "envshield-undeclared"]

    assert runner.invoke(app, _cli_args(hook["entry"])).exit_code == 0


def test_the_undeclared_hook_ignores_an_old_read(project):
    """Only reads added since HEAD fail the commit."""
    _write("old.py", 'import os\nos.getenv("OLD_UNDECLARED")\n')
    _git("add", "-A")
    _git("commit", "-q", "-m", "old read")
    (hook,) = [h for h in _hooks() if h["id"] == "envshield-undeclared"]

    assert runner.invoke(app, _cli_args(hook["entry"])).exit_code == 0


def _default_args():
    return shlex.split(_action()["inputs"]["args"]["default"])


def test_the_actions_default_needs_no_local_file(project):
    os.remove(".env")

    result = runner.invoke(app, _default_args())

    assert result.exit_code == 0, result.stdout


def test_the_actions_default_fails_on_an_undeclared_read(project):
    os.remove(".env")
    _seed_undeclared_read()

    result = runner.invoke(app, _default_args())

    assert result.exit_code == 1, result.stdout
    assert "SEEDED_UNDECLARED" in result.stdout


def test_the_actions_sarif_command_is_a_real_check(project):
    """The SARIF step runs this exact command; it must print SARIF and
    still exit with the check's code."""
    steps = _action()["runs"]["steps"]
    (script,) = [s["run"] for s in steps if s.get("id") == "sarif"]
    assert 'envshield check --code-only --since "$SINCE" --sarif' in script
    os.remove(".env")
    _seed_undeclared_read()

    result = runner.invoke(app, ["check", "--code-only", "--since", "HEAD", "--sarif"])

    assert result.exit_code == 1
    log = json.loads(result.stdout)
    (finding,) = log["runs"][0]["results"]
    assert "SEEDED_UNDECLARED" in finding["message"]["text"]


def test_the_action_fixture_is_clean():
    """.github/workflows/action.yml expects the fixture to pass before it
    seeds a read."""
    cwd = os.getcwd()
    os.chdir(REPO / ".github" / "action-fixture")
    try:
        result = runner.invoke(app, _default_args())
    finally:
        os.chdir(cwd)

    assert result.exit_code == 0, result.stdout
