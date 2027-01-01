#!/usr/bin/env bash
# with_offline_gh.sh [--] command [args...]
# Run a command with the offline gh/git stand-ins first on PATH and with
# GitHub credential variables removed. Does not modify the parent shell.
set -euo pipefail

ROOT=$(CDPATH= cd "$(dirname "$0")/../.." && pwd)

if [ "${1:-}" = "--" ]; then
  shift
fi
if [ "$#" -eq 0 ]; then
  echo "with_offline_gh.sh: command required" >&2
  exit 2
fi

export SUPERHUMAN_OFFLINE=1
export SUPERHUMAN_TELEMETRY=off
export PATH="$ROOT/scripts/offline:$PATH"
unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN || true
unset GH_HOST || true

exec "$@"
