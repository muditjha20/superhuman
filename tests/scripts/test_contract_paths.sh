#!/usr/bin/env bash
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

if grep -q 'state/_global/merge_outcomes.jsonl' "$CLAUDE_PLUGIN_ROOT/agents/merge-probability-scorer.md"; then
  echo "FAIL: scorer still cites state/_global/merge_outcomes.jsonl"
  exit 1
fi
grep -q '.superhuman/global/merge_outcomes.jsonl' "$CLAUDE_PLUGIN_ROOT/agents/merge-probability-scorer.md" \
  || { echo "FAIL: scorer does not cite the live merge corpus path"; exit 1; }

grep -q 'plan.md' "$CLAUDE_PLUGIN_ROOT/agents/SHARED_STATE.md" \
  || { echo "FAIL: SHARED_STATE lost plan.md"; exit 1; }
if grep -q 'not persisted as JSON' "$CLAUDE_PLUGIN_ROOT/agents/SHARED_STATE.md"; then
  echo "FAIL: SHARED_STATE still says the plan is not persisted"
  exit 1
fi
grep -q 'run_summary.json' "$CLAUDE_PLUGIN_ROOT/agents/SHARED_STATE.md" \
  || { echo "FAIL: SHARED_STATE omits run_summary.json"; exit 1; }
grep -q 'impact_audit.json' "$CLAUDE_PLUGIN_ROOT/agents/SHARED_STATE.md" \
  || { echo "FAIL: SHARED_STATE omits impact_audit.json"; exit 1; }

echo "OK test_contract_paths.sh"
