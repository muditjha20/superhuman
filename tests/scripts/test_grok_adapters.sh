#!/usr/bin/env bash
set -euo pipefail
export CLAUDE_PLUGIN_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

bash "$CLAUDE_PLUGIN_ROOT/scripts/dev/sync_grok_adapters.sh" --check

for src in "$CLAUDE_PLUGIN_ROOT"/agents/*.md; do
  base=$(basename "$src")
  [ "$base" = "SHARED_STATE.md" ] && continue
  name=$(awk '/^name:/{print $2; exit}' "$src")
  for adapter in \
    "$CLAUDE_PLUGIN_ROOT/.cursor/agents/${name}.md" \
    "$CLAUDE_PLUGIN_ROOT/.grok/agents/${name}.md"; do
    [ -f "$adapter" ] || { echo "FAIL missing $adapter"; exit 1; }
    grep -q "agents/${name}.md" "$adapter" \
      || { echo "FAIL $adapter does not point at the canonical contract"; exit 1; }
    canon_lines=$(wc -l < "$src")
    adapter_lines=$(wc -l < "$adapter")
    if [ "$adapter_lines" -ge "$canon_lines" ]; then
      echo "FAIL $adapter is not a thin pointer ($adapter_lines >= $canon_lines)"
      exit 1
    fi
  done
done

grep -q 'skills/superhuman/SKILL.md' "$CLAUDE_PLUGIN_ROOT/.cursor/skills/superhuman/SKILL.md" \
  || { echo "FAIL: Cloud skill adapter does not point at the canonical skill"; exit 1; }
grep -q 'skills/superhuman/SKILL.md' "$CLAUDE_PLUGIN_ROOT/.grok/skills/superhuman/SKILL.md" \
  || { echo "FAIL: TUI skill adapter does not point at the canonical skill"; exit 1; }

# Production entry points stay in place.
[ -f "$CLAUDE_PLUGIN_ROOT/.claude-plugin/plugin.json" ]
[ -f "$CLAUDE_PLUGIN_ROOT/.codex-plugin/plugin.json" ]
[ -f "$CLAUDE_PLUGIN_ROOT/skills/superhuman/SKILL.md" ]

echo "OK test_grok_adapters.sh"
