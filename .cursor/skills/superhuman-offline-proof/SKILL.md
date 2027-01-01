---
name: superhuman-offline-proof
description: Run the Stage 1 offline Superhuman proof with synthetic fixtures. Use when validating Grok loading of a canonical agent contract without contacting GitHub.
---

# Superhuman offline proof

Use this skill only for the Stage 1 offline proof.

1. Set `SUPERHUMAN_OFFLINE=1`, `SUPERHUMAN_TELEMETRY=off`, and `CLAUDE_PLUGIN_ROOT` to the repository root.
2. Run commands through `scripts/dev/with_offline_gh.sh`.
3. Prepare fixtures with `scripts/dev/offline_proof_prepare.sh`.
4. Dispatch the `issue-selector` subagent. That subagent must read `agents/issue-selector.md` and `.cursor/agents/issue-selector.md`, apply `scripts/issue-selector/competing_pr_verdict.sh` to the fixture timelines, and write `issue_candidates.json` under the prepared state directory.
5. The coordinator validates that file with `schemas/issue_candidates.schema.json`, runs `scripts/scorer/historical_blend.sh` and `scripts/scorer/compute_score.sh` on the fixture dimensions, and writes the returned summary with `scripts/dev/offline_proof_check.sh`.
6. Do not fork, push, open a pull request, or comment on GitHub.

A coordinator that reads the agent file itself and writes the outputs has not demonstrated independent subagent execution.
