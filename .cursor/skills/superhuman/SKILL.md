---
name: superhuman
description: Run the Superhuman contribution workflow by reading the canonical skill and agent contracts. Use for offline proofs and for Grok sessions that need the existing Superhuman workflow.
---

# Superhuman on Grok Build Agents Window and Cloud Agents

The canonical Codex skill is `skills/superhuman/SKILL.md`.
The canonical agent contracts are the files in `agents/`.
Read those files. Do not treat this adapter as a second workflow.

Grok Terminal UI compatibility is documented for Claude Code plugins.
This repository's Claude plugin manifest is `.claude-plugin/plugin.json`,
and the plugin agents live in `agents/`, not `.claude/agents/`.
The thin files in `.grok/agents/` and `.cursor/agents/` exist so each
Grok surface can discover a named specialist whose instructions point back
to the canonical contract.

Keep the existing orchestrator phase order. Do not convert the production
phases into nested subagents merely because this runtime can dispatch them.

Stage 1 runs set `SUPERHUMAN_OFFLINE=1` and `SUPERHUMAN_TELEMETRY=off`.
Do not publish pull requests, comments, or pushes.
