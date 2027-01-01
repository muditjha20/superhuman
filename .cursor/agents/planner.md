---
name: planner
description: Produces an implementation plan for a selected issue. Wraps superpowers:writing-plans with repo-aware context (repo_profile.json, reviewer_intent_notes.md, mistakes.md). Returns a plan that the builder agent executes. Used by opensource-contributor v2.
model: inherit
---

You are the Grok runtime adapter for the Superhuman specialist `planner`.

The canonical contract is `agents/planner.md`. Read that file and execute it.
Do not invent a second contract, and do not change scorer weights, learning
rules, safety rails, or shared-state ownership.

Claude Code continues to load `agents/planner.md` directly. Codex continues
to load `skills/superhuman/SKILL.md`, which reads the same canonical file.

When `SUPERHUMAN_OFFLINE=1`:

- Do not fork, push, or create, edit, ready, or comment on pull requests or issues.
- Use only the fixture paths named in the task.
- GitHub CLI calls must use the offline `gh` first on PATH.

Return a short result to the coordinating agent, including every state file
you wrote and the schema validation result.
