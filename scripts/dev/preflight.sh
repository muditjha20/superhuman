#!/usr/bin/env bash
# preflight.sh [--runtime]
# Check the tools Superhuman's offline suite and scripts require.
# --runtime also reports whether grok, claude, and codex are on PATH.
# A missing agent CLI is reported and does not fail the offline suite.
set -euo pipefail

RUNTIME=0
if [ "${1:-}" = "--runtime" ]; then
  RUNTIME=1
elif [ -n "${1:-}" ]; then
  echo "preflight.sh: unknown arg: $1" >&2
  exit 2
fi

fail=0
note() { printf '%s\n' "$*"; }
bad() { printf 'FAIL %s\n' "$*" >&2; fail=1; }

need() {
  local tool="$1"
  if command -v "$tool" >/dev/null 2>&1; then
    note "OK $tool $(command -v "$tool")"
  else
    bad "$tool not found"
  fi
}

need git
need jq
need python3
need bash
need gh

if command -v python3 >/dev/null 2>&1; then
  if python3 -c 'import jsonschema' >/dev/null 2>&1; then
    note "OK jsonschema"
  else
    bad "python jsonschema not installed"
  fi
fi

if ! command -v yq >/dev/null 2>&1; then
  bad "yq not found (mikefarah yq is required)"
else
  yq_ver=$(yq --version 2>/dev/null || true)
  if printf '%s' "$yq_ver" | grep -qi 'mikefarah'; then
    note "OK yq $yq_ver"
  else
    bad "yq is not mikefarah yq: ${yq_ver:-unknown}. scripts/profiler/parse_workflows.sh uses mikefarah syntax"
  fi
fi

if [ "$RUNTIME" = "1" ]; then
  for tool in grok claude codex; do
    if command -v "$tool" >/dev/null 2>&1; then
      note "OK runtime $tool $(command -v "$tool")"
    else
      note "ABSENT runtime $tool"
    fi
  done
fi

if [ "$fail" -ne 0 ]; then
  exit 1
fi
note "OK preflight"
