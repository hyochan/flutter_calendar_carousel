---
name: upgrade-game-model
description: Re-review and improve the whole flutter_calendar_carousel repository with a newly released model, repeating until two rounds find nothing, then merge and release when package users are affected. Use when a new model comes out or for a request to bring the whole repository to its best state.
---

# Upgrade Game Model (Claude Code)

Read and follow `.codex/skills/upgrade-game-model/SKILL.md` completely. Its
authority, evidence, repetition, landing, and stop rules are canonical for Claude
Code too.

- Run the reviewers of one round as parallel subagents, each in its own detached
  worktree. Start new ones each round instead of continuing old ones.
- `review-pr` owns the review of each PR, including its five-minute polling.
