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
import json, re, sys
from datetime import datetime
from jsonschema import Draft202012Validator, FormatChecker

schema = json.load(open(sys.argv[1], encoding="utf-8"))
data = json.load(open(sys.argv[2], encoding="utf-8"))

fmt = FormatChecker()

@fmt.checks("date-time")
def _is_datetime(value):
    if not isinstance(value, str):
        return False
    # Require the RFC 3339 shape before parsing the calendar date and
    # timezone. Python alone also accepts date-only and naive ISO values.
    # Fixture timestamps use ordinary seconds (00-59), not leap seconds.
    if not re.fullmatch(
        r"[0-9]{4}-[0-9]{2}-[0-9]{2}[Tt]"
        r"(?:[01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]"
        r"(?:\.[0-9]+)?(?:[Zz]|[+-](?:[01][0-9]|2[0-3]):[0-5][0-9])",
        value,
    ):
        return False
    text = value[:-1] + "+00:00" if value[-1] in "Zz" else value
    try:
        return datetime.fromisoformat(text).utcoffset() is not None
    except ValueError:
        return False

Draft202012Validator(schema, format_checker=fmt).validate(data)
PY

jq -e '
  .repo == "example/synth"
  and (.candidates | length) == 1
  and .candidates[0].number == 12
  and (.skipped | length) == 1
  and .skipped[0].number == 13
  and (.skipped[0].reason == "competing PR open or merged")
  and ([.candidates[].number] | index(4) | not)
  and ([.candidates[].number] | index(13) | not)
  and ([.skipped[].number] | index(4) | not)
  and ([.skipped[].number] | index(12) | not)
' "$STATE" >/dev/null

BLEND=$(bash "$ROOT/scripts/scorer/historical_blend.sh" \
  --rubric-01 0.72 \
  --merge-log "$OUT/home/.superhuman/global/merge_outcomes.jsonl" \
  --repo example/synth \
  --weight 0.3)

DIMS=$(jq -c . "$OUT/dimensions.json")
# historical_blend returns 0..10. The scorer dimension is that value.
HIST=$(printf '%s' "$BLEND" | jq -r .blended | tr -d '\r')
[ "$HIST" = "6.54" ] || { echo "historical blend $HIST != 6.54" >&2; exit 1; }
DIMS=$(printf '%s' "$DIMS" | jq -c --argjson h "$HIST" '.historical = $h')
SCORE=$(bash "$ROOT/scripts/scorer/compute_score.sh" --dimensions "$DIMS" --caps-applied '[]' --plateaued '[]')
FINAL=$(printf '%s' "$SCORE" | jq -r .final | tr -d '\r')
[ "$FINAL" = "76.14" ] || { echo "final score $FINAL != 76.14" >&2; exit 1; }

jq -n --slurpfile cand "$STATE" --argjson blend "$BLEND" --argjson score "$SCORE" \
  '{candidates: $cand[0], historical_blend: $blend, score: $score}'
