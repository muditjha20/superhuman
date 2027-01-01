---
name: superhuman-offline-proof
description: Run the Stage 1 offline Superhuman proof with synthetic fixtures. Use when validating Grok loading of a canonical agent contract without contacting GitHub.
---

# Superhuman offline proof

Use this skill only for the Stage 1 offline proof.

1. Set `SUPERHUMAN_OFFLINE=1`, `SUPERHUMAN_TELEMETRY=off`, and `CLAUDE_PLUGIN_ROOT` to the repository root.
2. On Windows, enter the Git Bash environment with `bash scripts/dev/windows_stage1_setup.sh --check`.
3. Run commands through `scripts/dev/with_offline_gh.sh`.
4. Prepare fixtures with `scripts/dev/offline_proof_prepare.sh`.
5. Dispatch the `issue-selector` subagent. That subagent must read `agents/issue-selector.md` and `.cursor/agents/issue-selector.md`, read the generated `TASK.md`, apply `scripts/issue-selector/competing_pr_verdict.sh` to the issue 12 and issue 13 fixture timelines, and write `issue_candidates.json` under the prepared state directory.
6. The coordinator validates that file with `scripts/dev/offline_proof_check.sh`. The checker requires issue 12 as the only candidate, issue 13 as the only skipped issue with reason `competing PR open or merged`, schema and date-time validation, historical blend `6.54`, and final score `76.14`.
7. Do not fork, push, open a pull request, or comment on GitHub.

A coordinator that reads the agent file itself and writes the outputs has not demonstrated independent subagent execution.
