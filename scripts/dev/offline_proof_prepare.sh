#!/usr/bin/env bash
# offline_proof_prepare.sh OUT_DIR
# Create an isolated HOME and synthetic state for the Stage 1 proof.
set -euo pipefail

ROOT=$(CDPATH= cd "$(dirname "$0")/../.." && pwd)
OUT="${1:-}"
[ -n "$OUT" ] || { echo "offline_proof_prepare.sh: OUT_DIR required" >&2; exit 2; }

mkdir -p "$OUT/home/.superhuman/repos/example-synth" "$OUT/home/.superhuman/global"
cp "$ROOT/tests/fixtures/offline-proof/merge_outcomes.jsonl" \
  "$OUT/home/.superhuman/global/merge_outcomes.jsonl"
cp "$ROOT/tests/fixtures/competing-pr/keep.json" "$OUT/timeline-keep.json"
cp "$ROOT/tests/fixtures/competing-pr/open.json" "$OUT/timeline-open.json"
cp "$ROOT/tests/fixtures/offline-proof/dimensions.json" "$OUT/dimensions.json"

cat > "$OUT/TASK.md" <<EOF
Offline proof task. Do not contact GitHub.

HOME=$OUT/home
REPO=example/synth
STATE_DIR=$OUT/home/.superhuman/repos/example-synth
Canonical contract: agents/issue-selector.md
Keep timeline: $OUT/timeline-keep.json
Open competing timeline: $OUT/timeline-open.json

Write $OUT/home/.superhuman/repos/example-synth/issue_candidates.json with:
- repo example/synth
- generated_at as a UTC date-time
- candidates containing issue 12 only if the keep timeline verdict is KEEP
- skipped containing the open-timeline issue with its skip reason

Validate the file against schemas/issue_candidates.schema.json.
EOF

printf '%s\n' "$OUT"
