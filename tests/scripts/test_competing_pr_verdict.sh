#!/usr/bin/env bash
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SCRIPT="$CLAUDE_PLUGIN_ROOT/scripts/issue-selector/competing_pr_verdict.sh"
FIX="$CLAUDE_PLUGIN_ROOT/tests/fixtures/competing-pr"
# 2026-06-02T00:00:00Z. closed-recent fixture closed 12h earlier.
NOW=1780358400

keep=$(bash "$SCRIPT" --timeline "$FIX/keep.json" --now "$NOW")
[ "$keep" = "KEEP" ] || { echo "FAIL keep: $keep"; exit 1; }

open=$(bash "$SCRIPT" --timeline "$FIX/open.json" --now "$NOW")
[ "$open" = "SKIP competing" ] || { echo "FAIL open: $open"; exit 1; }

merged=$(bash "$SCRIPT" --timeline "$FIX/merged.json" --now "$NOW")
[ "$merged" = "SKIP competing" ] || { echo "FAIL merged: $merged"; exit 1; }

recent=$(bash "$SCRIPT" --timeline "$FIX/closed-recent.json" --now "$NOW")
[ "$recent" = "SKIP closed_recent" ] || { echo "FAIL recent: $recent"; exit 1; }

# A closed-unmerged PR older than 24h must not skip.
old=$(bash "$SCRIPT" --timeline "$FIX/closed-recent.json" --now 1780531200)
[ "$old" = "KEEP" ] || { echo "FAIL old close: $old"; exit 1; }

# issue-selector must not keep the full-text search filters.
if grep -q 'gh pr list --repo .* --search' "$CLAUDE_PLUGIN_ROOT/agents/issue-selector.md"; then
  echo "FAIL: issue-selector still uses gh pr list --search"
  exit 1
fi
grep -q 'competing_pr_verdict.sh' "$CLAUDE_PLUGIN_ROOT/agents/issue-selector.md" \
  || { echo "FAIL: issue-selector does not call competing_pr_verdict.sh"; exit 1; }

echo "OK test_competing_pr_verdict.sh"
