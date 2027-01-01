# Stage 1 offline proof

This proof uses synthetic data only. It must not contact a live contribution target.

## What a passing run must show

1. The Grok runtime loaded the `issue-selector` adapter from `.cursor/agents/issue-selector.md` or `.grok/agents/issue-selector.md`.
2. That specialist read the canonical contract `agents/issue-selector.md`.
3. The specialist wrote `issue_candidates.json` through the shared-state layout.
4. The coordinator validated that file with `schemas/issue_candidates.schema.json`, including `generated_at` date-time format.
5. The coordinator ran `scripts/scorer/historical_blend.sh` and `scripts/scorer/compute_score.sh`.
6. The specialist result returned to the coordinator.

A session that only reads the markdown itself and writes the JSON has not shown native subagent dispatch.

## Synthetic issues

The prepared fixture defines two issues:

| Issue | Role | Timeline | Expected verdict |
|---|---|---|---|
| 12 | Eligible candidate. Parser drops the final token. | `timeline-12-keep.json` | `KEEP` |
| 13 | Ineligible candidate. Lexer mishandles escaped quotes. | `timeline-13-open.json` | `SKIP competing` |

Issue 13 has an open competing pull request numbered 4. The skipped record must use issue number 13 and the reason `competing PR open or merged`. Pull request 4 is not an issue number.

The checker also requires historical blend `6.54` and final fixture score `76.14`.

## Commands

On Windows, start with `docs/stage1/windows-setup.md` and run commands through `scripts/dev/windows_stage1_setup.sh`.

```bash
cd /path/to/superhuman
git checkout cursor/stage1-foundation-b87d
export CLAUDE_PLUGIN_ROOT="$PWD"
export SUPERHUMAN_TELEMETRY=off
bash scripts/dev/preflight.sh --runtime
bash scripts/dev/sync_grok_adapters.sh --check

PROOF=/tmp/superhuman-offline-proof
rm -rf "$PROOF"
bash scripts/dev/offline_proof_prepare.sh "$PROOF"
```

Then, in a **new** Grok Build session whose checkout already contains `.cursor/agents/`:

1. Confirm the session lists the `issue-selector` subagent.
2. Ask that session to follow `.cursor/skills/superhuman-offline-proof/SKILL.md`.
3. The coordinator dispatches `issue-selector` with the task in the prepared `TASK.md`.
4. After the specialist returns, run:

```bash
bash scripts/dev/offline_proof_check.sh /tmp/superhuman-offline-proof
```

## Session requirement

Hosted Cloud Agents load repository agent definitions from the checkout present when the session starts. A session that started before `.cursor/agents/` existed will not discover those definitions. Start a new session on this branch after the files are in that checkout.

Do not push this branch until a human authorizes the push.
