# Stage 1 Windows setup

This is the working native Windows path for Stage 1. It uses Git Bash, not WSL.

## Requirements

| Tool | Working source on this setup |
|---|---|
| Git Bash | `C:\Program Files\Git\bin\bash.exe` |
| `jq` | Scoop `jq` 1.8.2 |
| mikefarah `yq` | Scoop `yq` 4.55.1 |
| `python3` + `jsonschema` | Existing Python 3.13 or Miniconda interpreter |
| `gh` | GitHub CLI already on PATH |

Install the user-level Scoop packages if they are missing:

```powershell
scoop install jq yq
```

Confirm `yq --version` reports mikefarah yq. Do not use the Python `yq` wrapper.

## Why a session setup is required

Git for Windows ships system `core.autocrlf=true`, which checks text files out as CRLF. Superhuman scripts, adapter identity checks, JSON fixtures, and markdown contracts need LF. The repository `.gitattributes` file forces LF for those paths.

Two additional Windows runtime behaviors remain even after an LF checkout:

1. Scoop/Windows `jq -r` writes CRLF. Raw jq strings then fail exact comparisons such as allowlist tokens and topic names.
2. Git `grep -qiF` aborts unless `LC_ALL=C.UTF-8`.

`scripts/dev/windows_stage1_setup.sh` creates a session-local shim directory. It does not change global Git config, system PATH, or WSL.

## One reusable command

From Git Bash, in the repository root:

```bash
bash scripts/dev/windows_stage1_setup.sh --check
```

That command:

- selects Git Bash tools ahead of the WSL bash launcher
- finds Python and Scoop dynamically (using the user profile, environment variables and executable discovery); set `SUPERHUMAN_PYTHON` to a specific interpreter if needed
- creates a `python3` shim to an existing interpreter that imports `jsonschema`
- wraps native Windows `jq` with `--binary` (`-b`) for LF output without deleting embedded carriage returns; verifies output and exit status
- preserves the offline Git/GitHub stand-ins ahead of real executables when `SUPERHUMAN_OFFLINE=1`
- sets `LC_ALL=C.UTF-8`
- runs `scripts/dev/preflight.sh --runtime`
- runs `scripts/dev/sync_grok_adapters.sh --check`

Run any later Stage 1 command through the same environment:

```bash
bash scripts/dev/windows_stage1_setup.sh -- bash scripts/dev/preflight.sh --runtime
bash scripts/dev/windows_stage1_setup.sh -- bash tests/scripts/test_offline_proof_check.sh
```

To load the environment into the current Git Bash session:

```bash
setup=$(bash scripts/dev/windows_stage1_setup.sh --export) && eval "$setup"
```

## LF checkout

`.gitattributes` is the durable rule. A fresh clone will apply it. If an existing checkout still has CRLF, first check `git status --short` and stop if any changes are listed. Preserve your work before refreshing; `git checkout -- .` can discard uncommitted changes. For a clean checkout only, force tracked files to be rewritten with the configured attributes:

```bash
# Run only when git status --short is empty.
git checkout-index --force --all
```

Do not set global Git config for this. A repository-local `core.autocrlf=false` is optional once `.gitattributes` is present.

## Offline proof

For offline checks, run `SUPERHUMAN_OFFLINE=1 bash scripts/dev/windows_stage1_setup.sh --check` to verify the wrapper order. This is still a test guard, not a security sandbox.

See `docs/stage1/offline-proof.md`. The synthetic fixture defines issue 12 as the eligible candidate and issue 13 as the competing-PR skip. Pull request 4 is the competing PR for issue 13, not an issue number.
