#!/usr/bin/env bash
# windows_stage1_setup.sh [--check] [--export] [-- command...]
# Session-local Windows environment for Stage 1 Git Bash runs.
# Does not change global Git config, system PATH, or WSL.
set -euo pipefail

ROOT=$(CDPATH= cd "$(dirname "$0")/../.." && pwd)
MODE=check
case "${1:-}" in
  --export) MODE=export; shift ;;
  --check) shift ;;
  --) MODE=run; shift ;;
  --run) MODE=run; shift; [ "${1:-}" != "--" ] || shift ;;
  "") ;;
  *) echo "windows_stage1_setup.sh: unknown option: $1" >&2; exit 2 ;;
esac

# Run from Git Bash. Translate Windows-form environment paths before using
# them in PATH or shell commands.
posix_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -u "$1"
  else
    printf '%s\n' "$1"
  fi
}

USER_HOME=$(posix_path "${USERPROFILE:-$HOME}")
LOCAL_APPDATA=$(posix_path "${LOCALAPPDATA:-$USER_HOME/AppData/Local}")
SCOOP_ROOT=$(posix_path "${SCOOP:-$USER_HOME/scoop}")
SHIM_DIR=$(posix_path "${SUPERHUMAN_WINDOWS_SHIM_DIR:-${TMPDIR:-/tmp}/superhuman-windows-shims}")
mkdir -p "$SHIM_DIR"
SHIM_DIR=$(CDPATH= cd "$SHIM_DIR" && pwd)
OFFLINE_DIR="$ROOT/scripts/offline"

export PATH="/usr/bin:/mingw64/bin:$SCOOP_ROOT/shims:$PATH"
if [ "${SUPERHUMAN_OFFLINE:-0}" = 1 ]; then
  export PATH="$OFFLINE_DIR:$PATH"
  unset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN GH_HOST
fi

find_python() {
  local candidate
  local conda_python=""
  if [ -n "${CONDA_PREFIX:-}" ]; then
    conda_python="$(posix_path "$CONDA_PREFIX")/python.exe"
  fi
  # Prefer an explicit override, then existing Conda and user installations,
  # then real executables found on PATH (never our own previously made shim).
  {
    if [ -n "${SUPERHUMAN_PYTHON:-}" ]; then
      posix_path "$SUPERHUMAN_PYTHON"
    fi
    printf '%s\n' "$conda_python" \
      "$USER_HOME/miniconda3/python.exe" \
      "$USER_HOME/Miniconda3/python.exe" \
      "$USER_HOME/anaconda3/python.exe" \
      "$LOCAL_APPDATA"/Programs/Python/Python*/python.exe
    type -aP python python3 2>/dev/null || true
  } | while IFS= read -r candidate; do
    [ -n "$candidate" ] && [ -x "$candidate" ] || continue
    case "$candidate" in "$SHIM_DIR"/*|*/Microsoft/WindowsApps/*) continue ;; esac
    if "$candidate" -c 'import jsonschema' >/dev/null 2>&1; then
      printf '%s\n' "$candidate"
      exit 0
    fi
  done
}

PYTHON_BIN=$(find_python)
[ -n "$PYTHON_BIN" ] || {
  echo "windows_stage1_setup.sh: no python interpreter with jsonschema found; set SUPERHUMAN_PYTHON to its path" >&2
  exit 1
}

find_jq() {
  local candidate
  {
    printf '%s\n' "$SCOOP_ROOT/apps/jq/current/jq.exe"
    type -aP jq.exe jq 2>/dev/null || true
  } | while IFS= read -r candidate; do
    [ -n "$candidate" ] && [ -x "$candidate" ] || continue
    case "$candidate" in "$SHIM_DIR"/*) continue ;; esac
    printf '%s\n' "$candidate"
    break
  done
}

REAL_JQ=$(find_jq)
[ -n "$REAL_JQ" ] || {
  echo "windows_stage1_setup.sh: jq not found" >&2
  exit 1
}

# Native Windows jq >= 1.7 supports binary mode for LF output. Confirm that
# it preserves an embedded CR and emits LF (not CRLF), rather than deleting
# all carriage returns from application data.
if ! jq_probe=$("$REAL_JQ" --binary -nr '"a\rb\nc"') ||
   [ "$jq_probe" != $'a\rb\nc' ]; then
  echo "windows_stage1_setup.sh: jq --binary did not preserve raw output; install a supported native jq" >&2
  exit 1
fi

printf '#!/usr/bin/env bash\nexec %q "$@"\n' "$PYTHON_BIN" > "$SHIM_DIR/python3"
printf '#!/usr/bin/env bash\nexec %q --binary "$@"\n' "$REAL_JQ" > "$SHIM_DIR/jq"
chmod +x "$SHIM_DIR/python3" "$SHIM_DIR/jq"

export LC_ALL=C.UTF-8
export PATH="$SHIM_DIR:$PATH"
export CLAUDE_PLUGIN_ROOT="$ROOT"
export SUPERHUMAN_TELEMETRY="${SUPERHUMAN_TELEMETRY:-off}"

# Preserve the offline stand-ins ahead of real Git/GitHub executables even
# when the Windows setup is invoked inside with_offline_gh.sh.
if [ "${SUPERHUMAN_OFFLINE:-0}" = 1 ]; then
  export PATH="$OFFLINE_DIR:$PATH"
  export SUPERHUMAN_TELEMETRY=off
  if [ "$(command -v git)" != "$OFFLINE_DIR/git" ] ||
     [ "$(command -v gh)" != "$OFFLINE_DIR/gh" ]; then
    echo "windows_stage1_setup.sh: offline guard precedence check failed" >&2
    exit 1
  fi
fi

if [ "$MODE" = export ]; then
  printf 'export LC_ALL=C.UTF-8\n'
  printf 'export PATH=%q\n' "$PATH"
  printf 'export CLAUDE_PLUGIN_ROOT=%q\n' "$ROOT"
  printf 'export SUPERHUMAN_TELEMETRY=%q\n' "$SUPERHUMAN_TELEMETRY"
  if [ "${SUPERHUMAN_OFFLINE:-0}" = 1 ]; then
    printf 'export SUPERHUMAN_OFFLINE=1\nunset GH_TOKEN GITHUB_TOKEN GH_ENTERPRISE_TOKEN GITHUB_ENTERPRISE_TOKEN GH_HOST\n'
  fi
  exit 0
fi

if [ "$MODE" = run ]; then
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
[ "$(jq -nr '"a\rb\nc"')" = $'a\rb\nc' ]
rc=0
jq -ne false >/dev/null || rc=$?
[ "$rc" = 1 ]
echo "OK windows_stage1_setup.sh"
