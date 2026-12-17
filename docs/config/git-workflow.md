---
title: Git Workflow
---

# Git Workflow

Agents commit, push and open the pull request; you review and merge. The
shared `git-workflow` skill (`config/skills/git-workflow/`) runs the sequence
below on a branch of the agent's own, then gives you the pull request's URL.
`/next-issue`, `/next-task`, `/commit` and `/pr` all end this way.
`git-guard.sh` keeps the agent's pushes to that branch, and every merge and
approval yours ([Guardrails](#guardrails)).

## Runnable commands

Every command the agent still leaves to you (a manual step, a "Try it" line,
a step its session cannot run) is a one-line `bash` block, complete (real
paths, branch, issue and PR numbers, the whole message), in the order to run:

| Where              | How to run it                     |
| ------------------ | --------------------------------- |
| Claude desktop app | the **Run** button on the block   |
| Claude Code CLI    | `!` followed by the command       |
| any terminal       | paste it at the repository's root |

Text is quoted with single quotes, or `$'…'` when it holds a newline, so
neither bash nor zsh expands anything in a commit message or a title. A command
that prompts (`git add -p`, `git rebase -i`) cannot run from the chat: the
agent marks it *in a terminal*.

## The sequence

1. **Branch** (agent), when the work sits on a shared branch — `main`,
   `master`, `dev`, `develop` or the remote's default:

   ```bash
   git checkout -b fix/42-retry-uploads
   ```

   Commits already made there and not pushed move along; the agent then runs
   `git branch -f main origin/main`, which puts the shared branch back where
   the remote has it (the commits stay on the new branch). A branch a session
   was opened on (`claude/<words>-<6 hex>` from the desktop app,
   `worktree-<name>` from `claude --worktree`) is renamed after the work with
   `git branch -m` before its first commit: a generated branch is never
   committed on, pushed or used as a base.

2. **Commit** (agent), naming the exact paths of the piece of work, one `-m`
   per paragraph of the message:

   ```bash
   git add src/upload.ts tests/upload.test.ts && git commit -m 'fix(upload): retry on 503' -m $'- retry three times with backoff\n- log each retry' -m 'Fixes #42'
   ```

3. **Push** (agent): `git push -u origin fix/42-retry-uploads`, every time:
   the guard refuses a push that does not name its remote and branch.

4. **Pull request** (agent): opened after the first push, as a draft while a
   check fails, or synced with `gh pr edit` when one is open. The agent gives
   its URL.

   ```bash
   gh pr create --base main --title 'fix(upload): retry on 503' --body-file "$(git rev-parse --absolute-git-dir)/PR_BODY.md"
   ```

5. **Review and merge** (you): read the change in the pull request
   (`gh pr diff <number>` or on GitHub), ask the agent for fixes in the chat,
   which commits and pushes them to the same branch, then merge. The
   `Fixes #<number>` lines close the issues.

- **Branch**: `<type>/<slug>`, the type the commit will take (`commit-types`
  skill), or `<type>/<number>-<slug>` for an issue. `git checkout -b` takes the
  uncommitted changes along, so the agent branches as soon as it knows what
  the work is.
- **Title**: a Conventional Commit header covering the whole branch. A title
  GitHub cut at 72 characters (it ends in `…`) is put back whole.
- **Description**: the repository's or the account's pull request template
  when there is one, its sections filled in place, with its comments and a
  `pr-description` block left as they are; otherwise a summary and the
  evidence (checks run). Then one `Fixes #<number>` line per issue the branch
  closes, and no AI attribution. The agent writes it to `PR_BODY.md` in the
  git directory (`git rev-parse --absolute-git-dir`): out of the working tree,
  never committed, one per worktree. In a linked worktree whose git directory
  it may not write, the file goes under `$TMPDIR` instead, named after the
  repository and the worktree (`$TMPDIR/<repo>-<worktree>-PR_BODY.md`).
- **Base**: the open pull request's, the one you name, or the branch the work
  was cut from among the default branch and `dev` / `develop`; never a
  generated session branch, not even another pull request's. Work that needs
  an unmerged pull request waits for its merge, or names it in the
  description, and still targets `main`.

## `/commit`

| Invocation    | Effect                                                                  |
| ------------- | ----------------------------------------------------------------------- |
| `/commit`     | Commits this conversation's work (else every change)                    |
| `/commit 42`  | Only the changes that resolve issue #42                                 |
| `/commit all` | Every uncommitted change, split into one commit per piece of work       |

The agent groups the changes into pieces of work and finds the GitHub issue
each one resolves: the argument, the branch name (`<type>/<number>-<slug>`),
the issue the conversation worked, then the open issues, `done` and
`ready-for-agent` first. It writes each Conventional Commit with a
`Fixes #<number>` footer (`Refs #<number>` for partial work) and offers to file
an issue with `/new-issue` for work that has none, so every job stays tracked.
It runs the commits itself, on a branch of its own; a commit that closes the
last open task of a user story or a feature closes that parent too. The push
and the pull request follow, its body listing every `Fixes #<number>`, so the
issues close when you merge. You review the change in the pull request.

## `/pr`

| Invocation | Effect                                                                  |
| ---------- | ----------------------------------------------------------------------- |
| `/pr`      | Runs the first missing step (branch, commit, push), then the PR step    |
| `/pr dev`  | The same, with `dev` as the base of a new pull request                  |

The pull request step opens the pull request, a draft while a check fails, or
syncs an open one.

An open pull request already in step with the branch is left alone: the agent
gives its URL. When it does not match, the agent keeps what you added by hand
(screenshots, links, notes) and rewrites the rest.

A pull request that conflicts with its base runs no check until it is rebased.
The agent rebases its branch (`git rebase origin/main`), resolves the
conflicts, runs the checks, and pushes with
`git push --force-with-lease origin <branch>`, the only force push the guard
lets through. A rebase step it cannot run from the chat
is handed to you, *in a terminal*:

```bash
git add AGENTS.md README.md && GIT_EDITOR=true git rebase --continue
```

## Automatic nudges

In Claude Code, three hooks (see [Claude Code](./claude-code.md#hooks)) keep
the sequence going:

- a session that opens on a shared branch is told to branch before the first
  commit (`skill-context.sh`);
- a session the desktop app opens on its generated branch
  (`claude/<words>-<6 hex>`), or `claude --worktree <name>` on
  `worktree-<name>`, renames it after the work, `<type>/<slug>`,
  with `git branch -m`, while it is not pushed (`skill-router.sh`, on every
  prompt until then). Set `DOTFILES_SESSION_BRANCH_PREFIX` in the `env` block
  when the app's branch prefix setting is not `claude`;
- a `git commit` or `git push` that goes through gets its next step
  (`skill-router.sh`): the branch when the commit landed on a shared branch,
  otherwise the push, then the pull request sync. A failed one, or another
  command that only names them (`git stash push`), gets none;
- the end of each turn shows what is left (`next-steps.sh`): `Branch first`
  on a shared branch with changes or unpushed commits (never a push there,
  unless the remote has no branch yet), the push with `-u` on a branch's
  first push, and `Pull request: /pr` once everything is committed and
  pushed.

## Guardrails

`git-guard.sh` (see [Claude Code](./claude-code.md#hooks)) runs in Claude Code,
Copilot and OpenCode. It lets the agent commit, push a branch of its own and
open its pull request, and refuses a push to `main`, `master`, `dev`,
`develop` or `HEAD`, a force push but `--force-with-lease`, `--no-verify`,
tags, deletions and every merge: `gh pr merge` is denied too, so you merge.
It refuses approvals as well (`gh pr review --approve`, an `APPROVE` review
through `gh api`), and enabling auto-merge stays yours.

`git commit`, `git push`, `gh pr create` and `gh pr edit` have no allow rule:
whether the agent runs them at once depends on the session's permission mode.
When it cannot, it hands you the same command.
