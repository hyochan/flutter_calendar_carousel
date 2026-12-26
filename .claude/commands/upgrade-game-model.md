---
name: upgrade-game-model
description: Re-review the whole repository with the current model, fix what can be proven wrong, and land it.
---

# /upgrade-game-model

Argument: optional area or concern to look at first. The run still covers the
whole repository.

The complete procedure is `.claude/skills/upgrade-game-model/SKILL.md`. Read it
completely before acting.

## Phases

1. Establish a passing baseline on the latest stable Flutter.
2. Audit all five areas with independent reviewers.
3. Reproduce each finding, then fix it with a test that fails without the
   fix.
4. Repeat with fresh reviewers until two rounds in a row are clean, six at most.
5. Review and merge the PRs. Release if package users are affected.
6. Report the results, the open proposals, and what could not be checked.

## Authority

Invoking this command authorizes the PRs, their merge after a clean review, and
one stable release. It never authorizes breaking changes, prereleases,
force-pushes, or tag changes.
