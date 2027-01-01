#!/usr/bin/env bash
# utc_ago.sh <N>h|<N>d
# Print a UTC ISO-8601 timestamp N hours or days before now.
# GNU date uses -d; BSD/macOS date uses -v. issue-selector and other
# Linux runs must not depend on the BSD-only form.
set -euo pipefail

spec="${1:-}"
if [[ ! "$spec" =~ ^[0-9]+[hd]$ ]]; then
  echo "utc_ago.sh: expected <N>h or <N>d, got: ${spec:-<empty>}" >&2
  exit 2
fi

n="${spec%[hd]}"
unit="${spec: -1}"

if [ "$unit" = "h" ]; then
  gnu="${n} hours ago"
  bsd="-${n}H"
else
  gnu="${n} days ago"
  bsd="-${n}d"
fi

date -u -d "$gnu" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null \
  || date -u -v"$bsd" +%Y-%m-%dT%H:%M:%SZ
