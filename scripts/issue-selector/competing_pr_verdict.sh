#!/usr/bin/env bash
# competing_pr_verdict.sh --timeline FILE [--now EPOCH]
# Classify one issue's timeline with the same rule as agents/repo-finder.md
# Stage B. Full-text `gh pr list --search` is intentionally not used: it
# matches any PR whose body or diff merely contains the issue digits.
#
# FILE may be a JSON array of timeline nodes, {nodes:[...]}, or
# {timelineItems:{nodes:[...]}}.
#
# stdout: KEEP | SKIP competing | SKIP closed_recent
set -euo pipefail

TIMELINE=""
NOW=""

while [ $# -gt 0 ]; do
  case "$1" in
    --timeline) TIMELINE="$2"; shift 2 ;;
    --now) NOW="$2"; shift 2 ;;
    *) echo "competing_pr_verdict.sh: unknown arg: $1" >&2; exit 2 ;;
  esac
done

[ -n "$TIMELINE" ] && [ -f "$TIMELINE" ] || {
  echo "competing_pr_verdict.sh: --timeline FILE required" >&2
  exit 2
}

if [ -z "$NOW" ]; then
  NOW=$(date -u +%s)
fi

jq -r --argjson now "$NOW" '
  def nodes:
    if type == "array" then .
    elif .timelineItems.nodes then .timelineItems.nodes
    elif .nodes then .nodes
    else error("timeline JSON must be an array or contain nodes")
    end;
  (nodes) as $ev
  | ([$ev[] | select(.__typename == "CrossReferencedEvent")
            | .source | select(.number != null)]) as $refpr
  | ([$refpr[] | select(.state == "OPEN" or .merged == true)] | length) as $competing
  | ([$refpr[] | select(.merged == false and .closedAt != null)
               | select((.closedAt | fromdateiso8601) > ($now - 86400))] | length) as $just_closed
  | if $competing > 0 then "SKIP competing"
    elif $just_closed > 0 then "SKIP closed_recent"
    else "KEEP"
    end
' "$TIMELINE"
