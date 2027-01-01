#!/usr/bin/env bash
# sync_grok_adapters.sh [--check]
# Generate thin Grok adapters from the canonical agents/*.md contracts.
# Cloud Agents and the Agents Window load .cursor/agents/.
# The Grok Terminal UI loads .grok/agents/.
# Adapters must not copy the canonical contract body.
set -euo pipefail

ROOT=$(CDPATH= cd "$(dirname "$0")/../.." && pwd)
CHECK=0
if [ "${1:-}" = "--check" ]; then
  CHECK=1
elif [ -n "${1:-}" ]; then
  echo "sync_grok_adapters.sh: unknown arg: $1" >&2
  exit 2
fi

adapter_body() {
  local name="$1"
  local description="$2"
  cat <<EOF
---
name: ${name}
description: ${description}
model: inherit
---

You are the Grok runtime adapter for the Superhuman specialist \`${name}\`.

The canonical contract is \`agents/${name}.md\`. Read that file and execute it.
Do not invent a second contract, and do not change scorer weights, learning
rules, safety rails, or shared-state ownership.

Claude Code continues to load \`agents/${name}.md\` directly. Codex continues
to load \`skills/superhuman/SKILL.md\`, which reads the same canonical file.

When \`SUPERHUMAN_OFFLINE=1\`:

- Do not fork, push, or create, edit, ready, or comment on pull requests or issues.
- Use only the fixture paths named in the task.
- GitHub CLI calls must use the offline \`gh\` first on PATH.

Return a short result to the coordinating agent, including every state file
you wrote and the schema validation result.
EOF
}

write_or_check() {
  local dest="$1"
  local content="$2"
  if [ "$CHECK" = "1" ]; then
    if [ ! -f "$dest" ] || [ "$(cat "$dest")" != "$content" ]; then
      echo "adapter drift: $dest" >&2
      return 1
    fi
  else
    mkdir -p "$(dirname "$dest")"
    printf '%s\n' "$content" > "$dest"
  fi
}

status=0
for src in "$ROOT"/agents/*.md; do
  base=$(basename "$src")
  [ "$base" = "SHARED_STATE.md" ] && continue
  name=$(awk '/^name:/{print $2; exit}' "$src")
  description=$(awk '/^description:/{sub(/^description:[[:space:]]*/,""); print; exit}' "$src")
  [ -n "$name" ] && [ -n "$description" ] || {
    echo "missing name or description in $src" >&2
    exit 1
  }
  body=$(adapter_body "$name" "$description")
  write_or_check "$ROOT/.cursor/agents/${name}.md" "$body" || status=1
  write_or_check "$ROOT/.grok/agents/${name}.md" "$body" || status=1
done

skill_body() {
  local surface="$1"
  cat <<EOF
---
name: superhuman
description: Run the Superhuman contribution workflow by reading the canonical skill and agent contracts. Use for offline proofs and for Grok sessions that need the existing Superhuman workflow.
---

# Superhuman on ${surface}

The canonical Codex skill is \`skills/superhuman/SKILL.md\`.
The canonical agent contracts are the files in \`agents/\`.
Read those files. Do not treat this adapter as a second workflow.

Grok Terminal UI compatibility is documented for Claude Code plugins.
This repository's Claude plugin manifest is \`.claude-plugin/plugin.json\`,
and the plugin agents live in \`agents/\`, not \`.claude/agents/\`.
The thin files in \`.grok/agents/\` and \`.cursor/agents/\` exist so each
Grok surface can discover a named specialist whose instructions point back
to the canonical contract.

Keep the existing orchestrator phase order. Do not convert the production
phases into nested subagents merely because this runtime can dispatch them.

Stage 1 runs set \`SUPERHUMAN_OFFLINE=1\` and \`SUPERHUMAN_TELEMETRY=off\`.
Do not publish pull requests, comments, or pushes.
EOF
}

write_or_check "$ROOT/.cursor/skills/superhuman/SKILL.md" "$(skill_body "Grok Build Agents Window and Cloud Agents")" || status=1
write_or_check "$ROOT/.grok/skills/superhuman/SKILL.md" "$(skill_body "Grok Terminal UI")" || status=1

exit "$status"
