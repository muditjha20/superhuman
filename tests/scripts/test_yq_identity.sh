#!/usr/bin/env bash
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

bash "$CLAUDE_PLUGIN_ROOT/scripts/lib/yq_identity.sh" | grep -qi mikefarah \
  || { echo "FAIL: current yq is not mikefarah"; exit 1; }

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT
cat > "$tmpdir/yq" <<'EOF'
#!/usr/bin/env bash
echo "yq 0.0.0"
EOF
chmod +x "$tmpdir/yq"
if PATH="$tmpdir:$PATH" bash "$CLAUDE_PLUGIN_ROOT/scripts/lib/yq_identity.sh" >/dev/null 2>&1; then
  echo "FAIL: kislyuk-style yq was accepted"
  exit 1
fi

echo "OK test_yq_identity.sh"
