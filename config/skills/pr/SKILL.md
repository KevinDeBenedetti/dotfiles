---
name: pr
description: Take the current branch to an up-to-date pull request - branch off main or dev, commit, push, open it with gh pr create (a draft while a check fails), or bring an open one's title and description up to date from the branch's commits.
argument-hint: "[base branch]"
disable-model-invocation: true
metadata:
  opencode/slash: "false"
  opencode/autoinvoke: "false"
---

Take the current branch to an up-to-date pull request, following the
`git-workflow` skill (`~/.claude/skills/git-workflow/SKILL.md`): load it first.
You run every step; the owner reviews and merges. The title and the body
read as the owner's own work: no AI attribution, no AI tool named.

<!-- Single source shared by Claude Code, OpenCode and VS Code Copilot
     (linked by os/helpers/links.sh). Keep it tool-neutral. -->

The argument is `$ARGUMENTS`. If that placeholder was left as-is (the tool did
not substitute it), the argument is whatever the user typed after the `/pr`
command instead. A branch name is the base of a new pull request; none lets
the skill pick it.

## 1. State

Read it, without changing anything:

```sh
git status --short --branch
git log --format='%h %s' '@{upstream}..HEAD'
gh pr view --json number,state,title,body,url,baseRefName,mergeable
```

A `git log` that fails on `@{upstream}` means the branch was never pushed; a
`gh pr view` that finds nothing means it has no pull request yet.

## 2. Next step

Take the first case that holds, then carry the sequence to the end:

| State                                             | Do                                                                |
| ------------------------------------------------- | ----------------------------------------------------------------- |
| on a shared branch (`main`, `dev`, …)             | branch off it, named after the changes, then the rows below       |
| uncommitted changes                               | commit them, then push and the pull request step                  |
| commits not pushed                                | push them, then the pull request step                             |
| an open pull request that conflicts with its base | rebase it on its base, resolve, continue and push with a lease    |
| pushed, with an open pull request                 | sync it with `gh pr edit`                                         |
| pushed, without one                               | open it with `gh pr create`, `--draft` while a check fails        |

A step the guard or the sandbox refuses is handed over (`git-workflow`,
Hand-over); the others are yours.

Uncommitted changes that do not all belong to one piece of work: list them,
commit the ones that do, and ask about the rest. The commit
message follows `commit-types`; the pull request title and body follow the
skill's "Write it".

## 3. Report

One line of state (branch, commits pushed, pull request number and whether it
is a draft), the pull request body you wrote and its URL, then what is left to
the owner: the review and the merge, plus any step handed over. Nothing to do:
say so, with the URL.
