#!/usr/bin/env bash
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PREFLIGHT="$CLAUDE_PLUGIN_ROOT/scripts/dev/preflight.sh"

bash "$PREFLIGHT" >/tmp/superhuman-preflight.out
grep -q 'OK preflight' /tmp/superhuman-preflight.out \
  || { echo "FAIL: preflight did not pass on this toolchain"; cat /tmp/superhuman-preflight.out; exit 1; }
grep -q 'mikefarah' /tmp/superhuman-preflight.out \
  || { echo "FAIL: preflight did not confirm mikefarah yq"; cat /tmp/superhuman-preflight.out; exit 1; }

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT
mkdir -p "$tmpdir/bin"
cat > "$tmpdir/bin/yq" <<'EOF'
#!/usr/bin/env bash
echo "yq 0.0.0"
EOF
chmod +x "$tmpdir/bin/yq"

if PATH="$tmpdir/bin:$PATH" bash "$PREFLIGHT" >/tmp/superhuman-preflight-bad.out 2>&1; then
  echo "FAIL: preflight accepted non-mikefarah yq"
  exit 1
fi
grep -q 'not mikefarah' /tmp/superhuman-preflight-bad.out \
  || { echo "FAIL: preflight did not explain the yq mismatch"; cat /tmp/superhuman-preflight-bad.out; exit 1; }

echo "OK test_preflight.sh"
