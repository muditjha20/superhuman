#!/usr/bin/env bash
# offline_proof_check.sh OUT_DIR
# Validate the specialist output and run the deterministic scorers.
set -euo pipefail

ROOT=$(CDPATH= cd "$(dirname "$0")/../.." && pwd)
OUT="${1:-}"
[ -n "$OUT" ] || { echo "offline_proof_check.sh: OUT_DIR required" >&2; exit 2; }

STATE="$OUT/home/.superhuman/repos/example-synth/issue_candidates.json"
[ -f "$STATE" ] || { echo "missing $STATE" >&2; exit 1; }

python3 - "$ROOT/schemas/issue_candidates.schema.json" "$STATE" <<'PY'
import json, sys, jsonschema
jsonschema.validate(json.load(open(sys.argv[2])), json.load(open(sys.argv[1])))
PY

jq -e '.repo == "example/synth" and (.candidates | length) >= 1 and .candidates[0].number == 12' "$STATE" >/dev/null

BLEND=$(bash "$ROOT/scripts/scorer/historical_blend.sh" \
  --rubric-01 0.72 \
  --merge-log "$OUT/home/.superhuman/global/merge_outcomes.jsonl" \
  --repo example/synth \
  --weight 0.3)

DIMS=$(jq -c . "$OUT/dimensions.json")
# historical_blend returns 0..10. The scorer dimension is that value.
HIST=$(printf '%s' "$BLEND" | jq -r .blended)
DIMS=$(printf '%s' "$DIMS" | jq -c --argjson h "$HIST" '.historical = $h')
SCORE=$(bash "$ROOT/scripts/scorer/compute_score.sh" --dimensions "$DIMS" --caps-applied '[]' --plateaued '[]')

jq -n --slurpfile cand "$STATE" --argjson blend "$BLEND" --argjson score "$SCORE" \
  '{candidates: $cand[0], historical_blend: $blend, score: $score}'
