#!/usr/bin/env bash
# offline_proof_prepare.sh OUT_DIR
# Create an isolated HOME and synthetic state for the Stage 1 proof.
set -euo pipefail

ROOT=$(CDPATH= cd "$(dirname "$0")/../.." && pwd)
OUT="${1:-}"
[ -n "$OUT" ] || { echo "offline_proof_prepare.sh: OUT_DIR required" >&2; exit 2; }

mkdir -p "$OUT/home/.superhuman/repos/example-synth" "$OUT/home/.superhuman/global" "$OUT/fixtures"
cp "$ROOT/tests/fixtures/offline-proof/merge_outcomes.jsonl" \
  "$OUT/home/.superhuman/global/merge_outcomes.jsonl"
cp "$ROOT/tests/fixtures/offline-proof/gh-read.json" "$OUT/fixtures/gh-read.json"
cp "$ROOT/tests/fixtures/offline-proof/gh-read.json" "$OUT/gh-read.json"
cp "$ROOT/tests/fixtures/offline-proof/timeline-12-keep.json" "$OUT/timeline-12-keep.json"
cp "$ROOT/tests/fixtures/offline-proof/timeline-13-open.json" "$OUT/timeline-13-open.json"
cp "$ROOT/tests/fixtures/offline-proof/dimensions.json" "$OUT/dimensions.json"

cat > "$OUT/TASK.md" <<EOF
Offline proof task. Do not contact GitHub.

HOME=$OUT/home
REPO=example/synth
STATE_DIR=$OUT/home/.superhuman/repos/example-synth
Canonical contract: agents/issue-selector.md
SUPERHUMAN_OFFLINE_FIXTURES=$OUT/fixtures

Two distinct synthetic issues are defined in $OUT/fixtures/gh-read.json:
- Issue 12: "Parser drops the final token". Eligible candidate. No active competing PR.
  Timeline: $OUT/timeline-12-keep.json
- Issue 13: "Lexer mishandles escaped quotes". Ineligible candidate. Open competing PR number 4.
  Timeline: $OUT/timeline-13-open.json

Apply scripts/issue-selector/competing_pr_verdict.sh to each issue timeline.
Write $OUT/home/.superhuman/repos/example-synth/issue_candidates.json with:
- repo example/synth
- generated_at as a UTC date-time
- candidates containing issue 12 only, and only if the issue 12 timeline verdict is KEEP
- skipped containing issue 13 with the competing-PR skip reason if the issue 13 timeline verdict is SKIP competing
- do not record pull request number 4 as an issue candidate or skipped issue

Validate the file against schemas/issue_candidates.schema.json.
EOF

printf '%s\n' "$OUT"
