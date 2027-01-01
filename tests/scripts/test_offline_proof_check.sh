#!/usr/bin/env bash
# tests/scripts/test_offline_proof_check.sh
# The Stage 1 proof checker must accept the corrected issue identities and
# reject wrong numbers, missing skips, extra candidates, invalid schemas,
# and incorrect competing-PR reasons.
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PREP="$CLAUDE_PLUGIN_ROOT/scripts/dev/offline_proof_prepare.sh"
CHECK="$CLAUDE_PLUGIN_ROOT/scripts/dev/offline_proof_check.sh"

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

fail() { echo "FAIL: $*"; exit 1; }

write_state() {
  local dest="$1"
  cat > "$dest"
}

expect_reject() {
  local label="$1"
  if bash "$CHECK" "$PROOF" >/dev/null 2>&1; then
    fail "$label was accepted"
  fi
}

PROOF="$tmpdir/proof"
bash "$PREP" "$PROOF" >/dev/null
STATE="$PROOF/home/.superhuman/repos/example-synth/issue_candidates.json"

write_valid() {
  write_state "$STATE" <<'EOF'
{
  "repo": "example/synth",
  "generated_at": "2027-01-01T16:41:11Z",
  "candidates": [
    {
      "number": 12,
      "title": "Parser drops the final token",
      "score": 2,
      "type": "bug",
      "labels": ["bug"],
      "skip_reason": null,
      "notes": "Issue 12 keep timeline verdict KEEP."
    }
  ],
  "skipped": [
    {
      "number": 13,
      "reason": "competing PR open or merged",
      "notes": "Issue 13 open timeline verdict SKIP competing; PR 4 is the competing pull request."
    }
  ]
}
EOF
}

write_valid
bash "$CHECK" "$PROOF" >/dev/null || fail "valid proof output was rejected"

# Wrong retained issue number.
write_valid
jq '.candidates[0].number = 11' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "wrong retained issue number"

# PR number recorded as the retained candidate.
write_valid
jq '.candidates[0].number = 4' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "PR number recorded as candidate"

# Missing skipped issue.
write_valid
jq '.skipped = []' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "missing skipped issue"

# PR number recorded as the skipped issue.
write_valid
jq '.skipped[0].number = 4' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "PR number recorded as skipped issue"

# Unrelated skipped issue number.
write_valid
jq '.skipped[0].number = 99' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "unrelated skipped issue number"

# Extra candidate.
write_valid
jq '.candidates += [{"number":13,"title":"Lexer mishandles escaped quotes","score":2}]' \
  "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "extra candidate"

# Incorrect rejection reason.
write_valid
jq '.skipped[0].reason = "docs-only"' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "incorrect rejection reason"

# Invalid schema: missing required repo.
write_valid
jq 'del(.repo)' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "invalid schema missing repo"

# Invalid schema: generated_at is not a date-time.
write_valid
jq '.generated_at = "yesterday"' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "invalid date-time format"

# A reason containing the expected substring is not necessarily correct.
write_valid
jq '.skipped[0].reason = "not a competing PR open or merged"' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
expect_reject "non-exact rejection reason"

# ISO dates and naive timestamps are not RFC 3339 date-times.
for bad_ts in '2027-01-01' '2027-01-01T16:41:11' \
              '2027-01-01 16:41:11Z' '2027-01-01T16:41:11+01:99' \
              '2027-02-30T16:41:11Z'; do
  write_valid
  jq --arg ts "$bad_ts" '.generated_at = $ts' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
  expect_reject "invalid date-time: $bad_ts"
done

# A valid explicit timezone offset is accepted as well as UTC Z.
write_valid
jq '.generated_at = "2027-01-01T16:41:11.123+05:30"' "$STATE" > "$STATE.tmp" && mv "$STATE.tmp" "$STATE"
bash "$CHECK" "$PROOF" >/dev/null || fail "valid offset date-time was rejected"

echo "OK test_offline_proof_check.sh"
