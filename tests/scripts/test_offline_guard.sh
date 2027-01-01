#!/usr/bin/env bash
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WRAP="$CLAUDE_PLUGIN_ROOT/scripts/dev/with_offline_gh.sh"
FIX="$CLAUDE_PLUGIN_ROOT/tests/fixtures/offline-proof"

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT
export SUPERHUMAN_OFFLINE_FIXTURES="$FIX"
export SUPERHUMAN_OFFLINE_LOG="$tmpdir/offline.log"

reject() {
  local label="$1"
  shift
  if out=$(bash "$WRAP" "$@" 2>&1); then
    echo "FAIL: $label was allowed: $out"
    exit 1
  fi
  echo "$out" | grep -q 'OFFLINE_REJECT' \
    || { echo "FAIL: $label did not report OFFLINE_REJECT: $out"; exit 1; }
}

reject "fork" gh repo fork example/synth --clone=false
reject "pr create" gh pr create --repo example/synth --title t --body b --draft
reject "pr ready" gh pr ready https://example.invalid/example/synth/pull/1
reject "pr comment" gh pr comment 1 --repo example/synth --body hi
reject "issue comment" gh issue comment 12 --repo example/synth --body hi
reject "api post" gh api -X POST repos/example/synth/issues/12/comments -f body=hi
reject "git push" git push origin HEAD

# Credential variables must not survive into the child.
export GH_TOKEN="should-not-leak"
export GITHUB_TOKEN="should-not-leak"
seen=$(bash "$WRAP" bash -c 'printf "GH_TOKEN=%s GITHUB_TOKEN=%s" "${GH_TOKEN-}" "${GITHUB_TOKEN-}"')
[ "$seen" = "GH_TOKEN= GITHUB_TOKEN=" ] || { echo "FAIL: credentials leaked: $seen"; exit 1; }

read_out=$(bash "$WRAP" gh pr view 1 --repo example/synth)
echo "$read_out" | grep -q 'example/synth' \
  || { echo "FAIL: fixture read failed: $read_out"; exit 1; }

# The orchestrator must refuse to start a mutating run in offline mode.
grep -q 'SUPERHUMAN_OFFLINE' "$CLAUDE_PLUGIN_ROOT/agents/opensource-contributor.md" \
  || { echo "FAIL: orchestrator has no offline abort"; exit 1; }

echo "OK test_offline_guard.sh"
