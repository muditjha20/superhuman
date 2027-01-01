#!/usr/bin/env bash
# windows_stage1_setup.sh [--check] [--export] [-- command...]
# Session-local Windows environment for Stage 1 Git Bash runs.
# Does not change global Git config, system PATH, or WSL.
set -euo pipefail

ROOT=$(CDPATH= cd "$(dirname "$0")/../.." && pwd)
MODE="check"
if [ "${1:-}" = "--export" ]; then
  MODE="export"
  shift
elif [ "${1:-}" = "--check" ]; then
  MODE="check"
  shift
elif [ "${1:-}" = "--" ]; then
  MODE="run"
  shift
elif [ "${1:-}" = "--run" ]; then
  MODE="run"
  shift
  [ "${1:-}" = "--" ] && shift
fi

GIT_BASH="/c/Program Files/Git/bin/bash.exe"
if [ ! -x "$GIT_BASH" ] && [ ! -x "/usr/bin/bash" ]; then
  echo "windows_stage1_setup.sh: Git Bash not found" >&2
  exit 1
fi

SHIM_DIR="${SUPERHUMAN_WINDOWS_SHIM_DIR:-${TMPDIR:-/tmp}/superhuman-windows-shims}"
mkdir -p "$SHIM_DIR"

find_python() {
  local candidate
  for candidate in \
    "/c/Users/${USER:-}/AppData/Local/Programs/Python/Python313/python.exe" \
    "/c/Users/mudit/AppData/Local/Programs/Python/Python313/python.exe" \
    "/c/Users/mudit/Miniconda3/python.exe" \
    "$(command -v python 2>/dev/null || true)" \
    "$(command -v python3 2>/dev/null || true)"; do
    [ -n "$candidate" ] && [ -x "$candidate" ] || continue
    if "$candidate" -c 'import jsonschema' >/dev/null 2>&1; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

PYTHON_BIN=$(find_python) || {
  echo "windows_stage1_setup.sh: no python interpreter with jsonschema found" >&2
  exit 1
}

cat > "$SHIM_DIR/python3" <<EOF
#!/usr/bin/env bash
exec "$PYTHON_BIN" "\$@"
EOF
chmod +x "$SHIM_DIR/python3"

REAL_JQ=""
for candidate in \
  "/c/Users/mudit/scoop/apps/jq/current/jq.exe" \
  "$(command -v jq.exe 2>/dev/null || true)" \
  "$(command -v jq 2>/dev/null || true)"; do
  [ -n "$candidate" ] && [ -x "$candidate" ] || continue
  case "$candidate" in
    "$SHIM_DIR"/*) continue ;;
  esac
  REAL_JQ="$candidate"
  break
done
[ -n "$REAL_JQ" ] || { echo "windows_stage1_setup.sh: jq not found" >&2; exit 1; }

# Windows jq writes CRLF. Strip CR so jq -r values compare equal to LF tokens.
cat > "$SHIM_DIR/jq" <<EOF
#!/usr/bin/env bash
set -o pipefail
"$REAL_JQ" "\$@" | tr -d '\r'
exit \$?
EOF
chmod +x "$SHIM_DIR/jq"

export LC_ALL=C.UTF-8
export PATH="$SHIM_DIR:/usr/bin:/mingw64/bin:/c/Program Files/Git/bin:/c/Users/mudit/scoop/shims:$PATH"
export CLAUDE_PLUGIN_ROOT="$ROOT"
export SUPERHUMAN_TELEMETRY="${SUPERHUMAN_TELEMETRY:-off}"

if [ "$MODE" = "export" ]; then
  printf 'export LC_ALL=C.UTF-8\n'
  printf 'export PATH=%q\n' "$PATH"
  printf 'export CLAUDE_PLUGIN_ROOT=%q\n' "$ROOT"
  exit 0
fi

if [ "$MODE" = "run" ]; then
  [ "$#" -gt 0 ] || { echo "windows_stage1_setup.sh: command required after --" >&2; exit 2; }
  exec "$@"
fi

echo "shim_dir=$SHIM_DIR"
echo "python3=$(command -v python3) -> $PYTHON_BIN"
echo "jq=$(command -v jq) -> $REAL_JQ"
echo "yq=$(command -v yq)"
echo "bash=$(command -v bash)"
bash "$ROOT/scripts/dev/preflight.sh" --runtime
bash "$ROOT/scripts/dev/sync_grok_adapters.sh" --check
printf 'hello\n' | grep -qiF hello
printf '%s\n' '{"ok":["echo"]}' | jq -r '.ok[]' | grep -qx echo
echo "OK windows_stage1_setup.sh"
