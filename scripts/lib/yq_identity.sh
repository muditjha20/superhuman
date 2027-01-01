#!/usr/bin/env bash
# yq_identity.sh
# Exit 0 when `yq` on PATH is mikefarah/yq. Exit 1 otherwise.
# The Python kislyuk yq prints "yq 0.0.0" and rejects the filters in
# scripts/profiler/parse_workflows.sh.
set -euo pipefail

if ! command -v yq >/dev/null 2>&1; then
  echo "yq_identity.sh: yq not found" >&2
  exit 1
fi

ver=$(yq --version 2>/dev/null || true)
if printf '%s' "$ver" | grep -qi 'mikefarah'; then
  printf '%s\n' "$ver"
  exit 0
fi

echo "yq_identity.sh: expected mikefarah yq, got: ${ver:-unknown}" >&2
exit 1
