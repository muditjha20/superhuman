# Stage 1 offline mode

Offline mode exists so Stage 1 tests can exercise Superhuman without mutating GitHub.

## How to enter it

```bash
export SUPERHUMAN_OFFLINE=1
export SUPERHUMAN_TELEMETRY=off
export CLAUDE_PLUGIN_ROOT=/path/to/superhuman
scripts/dev/with_offline_gh.sh -- your-command
```

`with_offline_gh.sh` puts `scripts/offline/` first on `PATH`, sets `SUPERHUMAN_OFFLINE=1`, turns telemetry off, and unsets `GH_TOKEN`, `GITHUB_TOKEN`, and the enterprise token variables for the child process.

## What the stand-ins reject

`scripts/offline/gh` rejects fork, repository creation, pull-request create/ready/comment/edit/merge/close/review, issue create/comment/edit/close, and GitHub API methods other than read-only `GET`/`HEAD`. A GraphQL POST is allowed only when the document does not contain a mutation.

`scripts/offline/git` rejects `git push` and otherwise runs the real `git`.

When `SUPERHUMAN_OFFLINE=1`, `agents/opensource-contributor.md` stops in Phase 0 before fork or pull-request work. The default production flow is unchanged when that variable is unset.

## Enforcement boundary

These controls bind only processes that use the modified `PATH` or that honor `SUPERHUMAN_OFFLINE`. They do not sandbox the machine.

Remaining bypasses:

- Calling the real `gh` or `git` by absolute path, for example `/usr/bin/gh` or `/usr/bin/git`.
- Invoking `curl`, a library, or another client against `api.github.com`.
- Unsetting `SUPERHUMAN_OFFLINE` or restoring the original `PATH`.
- An agent that ignores the orchestrator abort and runs a mutating command anyway.
- SSH remotes and credential helpers outside this `PATH`.

A shell wrapper is not a complete mutation barrier. The tests prove that the documented commands are rejected when the wrapper is in force. They do not prove that every possible external mutation is impossible.

Stage 4 still owns the human approval workflow for the production publisher.
