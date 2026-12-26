---
name: upgrade-game-model
description: "Re-review and improve the whole flutter_calendar_carousel repository with a newly released model: audit every area with independent reviewers, reproduce and fix what they find, repeat until two rounds in a row find nothing, then review, merge, and release if package users are affected. Use when a new model comes out or for a request to bring the whole repository to its best state."
---

# Upgrade Game Model

Use a newer model to find what earlier ones missed. The target is the whole
repository on current `main`, not one diff. The result is either a set of
verified fixes that landed, or evidence that nothing needed changing.

## Authority

An explicit `upgrade-game-model` request authorizes, without further
questions: local worktrees, commits, pushes, PRs, review replies, a squash merge
of each PR that meets the `review-pr` clean gate, and one stable `release.yml`
dispatch when section 6 calls for it. It does not authorize breaking changes,
prereleases, force-pushes, tag changes, direct product-code commits to `main`,
or changes to repository settings. Report those as proposals instead.

This run can edit the workflow files that govern it. Follow this skill,
`AGENTS.md`, and the review, merge, and release rules as they were at the
starting SHA from section 1, so that a run cannot loosen the rules that judge it.

## 1. Baseline

1. Read `AGENTS.md`, `README.md`, and
   `.claude/skills/upgrade-game-model/references/decisions.md`.
2. Fetch, record the SHA of `origin/main` as the starting SHA, then work in a new
   worktree from it. Leave the user's checkout as it is. Read every rule that
   governs the run with `git show <starting SHA>:<path>`, and give reviewers that
   SHA for the same purpose.
3. Run steps 1 to 5 of the daily sweep in `.claude/commands/daily-routine.md`
   and the matrix in `.claude/commands/verify-all.md` on the latest stable
   Flutter. Do not open PRs or issues yet; treat what they show as the first
   findings. Without a passing baseline, later results mean little.

## 2. Audit Every Area

Cover all five areas in every round:

| Area | Look at |
| --- | --- |
| Paging and state | controlled dates, buttons, swipes, picker, resize, range, locale and view changes, disposal, callbacks |
| Dates, rendering, accessibility | time zones, daylight saving, locales, digits, right-to-left, text scale, themes, style priority, semantics, focus |
| Docs, example, API, tests | compile README snippets, check each claim against the code, example behavior, `dart doc`, tests that cannot fail |
| CI, release, dependencies | workflow logic and permissions, pinned action versions, SDK bounds, published archive contents |
| Agent workflows | contradictions, dead references, commands that drifted from their skill, steps the tools no longer support |

Give the areas to independent reviewers when subagents are available, and run the
reviewers of one round in parallel. One reviewer can take several areas. Tell each
one its areas, the decisions file, the Flutter SDK to use, to work in its own
detached worktree, and to report only what it reproduced. Do not pass on your own
suspicions or conclusions: a reviewer that is handed a theory tends to confirm
it. Without subagents, review the areas one at a time, starting each from the
code instead of from earlier notes.

## 3. Decide What To Change

Change something only when there is evidence: a failing test, a claim that
contradicts the code, a command that fails, or a documented platform rule.
Rewording, restructuring, and new options without a user need are not findings.

- Reproduce the finding yourself before fixing it.
- A fix that changes the public contract is a proposal for the user. Leave the
  code alone and report it.
- When you reject a finding or accept a behavior on purpose, and a later reviewer
  would reasonably raise it again, add one entry to `decisions.md` with the
  reason. Recheck old entries whose reason may no longer hold.

## 4. Fix And Prove

- For each behavior change, add a test and confirm that it fails on the code just
  before the fix.
- For documented behavior that has no test, break the code on purpose and confirm
  that the new test notices.
- Compare the result with the last release too. An app that works there must not
  get worse, even when the old behavior looks wrong.
- Test page navigation with random sequences of taps, drags, resizes, and parent
  updates as well. Single scenarios have missed defects there.
- Run the checks that the touched paths require.
- Give every change to a consumer-facing path listed in
  `.claude/guides/05-deployment.md` an entry under `[Unreleased]` in
  `CHANGELOG.md`, also when it only changes documentation.

## 5. Repeat Until Nothing Is Left

After each batch of fixes, start a new round with fresh reviewers. Every round
covers all five areas, and at least one reviewer examines the fixes themselves:
fixes are a common source of new bugs. Later rounds should try different inputs
and orderings, not replay the same probes. Commit the fixes of each round on
their branches, so that an interrupted run can continue from there.

A round is clean when no confirmed finding changes a file other than
`decisions.md`. Stop after two clean rounds in a row, or after six rounds. More
rounds without new evidence are not better.

When a finding survives two fix attempts, revert its fix, report it, and go on
with the rest. When the run has to stop early, land the fixes that are already
verified and report what is left.

## 6. Land And Release

1. Group the work into PRs by purpose, so that a workflow change does not wait
   for a behavior fix. When one PR's text describes behavior from another, merge
   the behavior first. Follow `.claude/commands/commit.md`.
2. For each PR, follow sections 5 and 6 of
   `.claude/skills/loop-review/SKILL.md`, including its last check of the head
   SHA. CI runs only for the paths listed in `.github/workflows/ci.yml`. A PR
   that touches none of them, such as one with only root documentation or agent
   text (`AGENTS.md`, `.claude/`), gets no checks, and the local checks
   are the gate. Any other PR, including one that changes `.github/workflows/`,
   needs its checks to pass. If a later PR needs `main`, merge `origin/main` into
   its branch. Do not rebase a pushed branch.
3. Release only if a consumer-facing path listed in
   `.claude/guides/05-deployment.md` changed. Then follow section 7 of
   `loop-review`, including its failure handling. Otherwise do not release, and
   say why.
4. The user's checkout usually has `main` checked out, so another worktree cannot
   switch to it. Where `loop-review` switches to or fast-forwards `main`, run
   `git fetch origin` and `git switch --detach origin/main` in the run's worktree
   instead.
5. Remove the temporary files this run created, and those of its worktrees and
   branches whose commits are merged. Keep a branch with unmerged fixes, and name
   it in the report.

## 7. Report

Say what was fixed and how users notice it, what was checked and found correct,
what could not be checked, the proposals that need a decision, every entry added
to or changed in `decisions.md`, and the released version if there is one. Give
the number of rounds and what the last two covered. Never claim that the
repository is free of bugs.
