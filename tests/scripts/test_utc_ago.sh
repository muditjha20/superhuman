#!/usr/bin/env bash
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SCRIPT="$CLAUDE_PLUGIN_ROOT/scripts/lib/utc_ago.sh"

out=$(bash "$SCRIPT" 24h)
echo "$out" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$' \
  || { echo "FAIL 24h format: $out"; exit 1; }

out_d=$(bash "$SCRIPT" 180d)
echo "$out_d" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T' \
  || { echo "FAIL 180d format: $out_d"; exit 1; }

if bash "$SCRIPT" yesterday >/dev/null 2>&1; then
  echo "FAIL: invalid spec accepted"
  exit 1
fi

# The previous issue-selector cutoff used BSD-only date -v, which fails on GNU date.
if date -u -d '24 hours ago' +%s >/dev/null 2>&1; then
  if date -u -v-24H +%s >/dev/null 2>&1; then
    : # BSD date also accepted -d? unusual, ignore
  fi
fi

echo "OK test_utc_ago.sh"
