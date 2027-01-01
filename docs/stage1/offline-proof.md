# Stage 1 offline proof

This proof uses synthetic data only. It must not contact a live contribution target.

## What a passing run must show

1. The Grok runtime loaded the `issue-selector` adapter from `.cursor/agents/issue-selector.md` or `.grok/agents/issue-selector.md`.
2. That specialist read the canonical contract `agents/issue-selector.md`.
3. The specialist wrote `issue_candidates.json` through the shared-state layout.
4. The coordinator validated that file with `schemas/issue_candidates.schema.json`.
5. The coordinator ran `scripts/scorer/historical_blend.sh` and `scripts/scorer/compute_score.sh`.
6. The specialist result returned to the coordinator.

A session that only reads the markdown itself and writes the JSON has not shown native subagent dispatch.

## Commands

```bash
cd /path/to/superhuman
git checkout cursor/stage1-foundation-b87d
export CLAUDE_PLUGIN_ROOT="$PWD"
export SUPERHUMAN_TELEMETRY=off
export PATH="/path/to/mikefarah-yq-dir:$PATH"
bash scripts/dev/preflight.sh --runtime
bash scripts/dev/sync_grok_adapters.sh --check

PROOF=/tmp/superhuman-offline-proof
rm -rf "$PROOF"
bash scripts/dev/offline_proof_prepare.sh "$PROOF"
```

Then, in a **new** Grok Build session whose checkout already contains `.cursor/agents/`:

1. Confirm the session lists the `issue-selector` subagent.
2. Ask that session to follow `.cursor/skills/superhuman-offline-proof/SKILL.md`.
3. The coordinator dispatches `issue-selector` with the task in `/tmp/superhuman-offline-proof/TASK.md`.
4. After the specialist returns, run:

```bash
bash scripts/dev/offline_proof_check.sh /tmp/superhuman-offline-proof
```

## Session requirement

Hosted Cloud Agents load repository agent definitions from the checkout present when the session starts. A session that started before `.cursor/agents/` existed will not discover those definitions. Start a new session on this branch after the files are in that checkout.

Do not push this branch until a human authorizes the push.
