---
name: worktree
description: Work in a git worktree of the owner's - a `claude --worktree <name>` session under .claude/worktrees/, or one opened with OpenCode or git worktree add - from its base branch and env files to running the app, its port, and cleanup. Use when the session's directory is a linked worktree, or when the owner asks to start, run, set up or remove a worktree.
---

# Worktree

A linked worktree is a second checkout of a repository, on its own branch,
sharing the repository's history with the **main checkout**. The owner opens
one per task: `claude --worktree <name>` (`-w`) creates
`.claude/worktrees/<name>/` on a `worktree-<name>` branch. `wt` (a shell
function of the owner's) manages them: `wt -h` lists its subcommands.

## Tell where you are

Compare the two directories git reports:

```bash
git rev-parse --path-format=absolute --git-dir --git-common-dir
```

Two different paths: a linked worktree, and the main checkout is the
directory holding the second (`<main>/.git`). The same path twice: the main
checkout, and nothing below applies.

## Base branch

`claude --worktree` starts the branch from `origin/HEAD`. A repository whose
work starts from `dev` has its `origin/HEAD` pointed there once, by the owner:
`wt base dev`. `wt base` prints the current base. Compare a change against
that base, not against `main`, when they differ.

## Branch name

`worktree-<name>` is a session branch: rename it to `<type>/<slug>` before the
first change, as the `git-workflow` skill's "Session branch" says.

## Env files

The main checkout's gitignored env files (`.env`, `.env.local`, or the list in
`git config dotfiles.worktreeEnv`) are **linked** into the worktree, never
copied, so every worktree uses the one set:

- in Claude Code, a SessionStart hook links them and names them in the
  session's context;
- anywhere else (OpenCode, `git worktree add`), the owner runs `wt env` in the
  worktree: hand them the command when the app needs one and it is missing.

Read, copy or write none of them, through the link either: a write lands in
the main checkout's file. A value specific to this worktree goes on the
command line, for this run only: `PORT=<port> <dev command>`. A regular file
the hook reports as kept is a copy that blocks the link: tell the owner, who
removes it and runs `wt env`.

## Run the app

Install the dependencies in the worktree (`node_modules`, `.venv`, … are per
checkout), with the project's own install command. Then find which of two
setups the project has: search its docs and `Makefile` for "worktree".

**Its own stack per worktree**, when the project documents one (portfolio-next:
`make dev`, `docs/getting-started.md` "Git worktrees"): follow its docs, which
replace the points below. Its tooling writes the worktree's own values (ports,
URLs) into a file of the worktree (`.env.worktree` there), never into a linked
env file; the worktree's data is its own, so a migration or a reset needs no
go-ahead.

**The main checkout's stack**, otherwise:

- Run the app from the worktree, on the main checkout's services: its
  databases and containers are already up, and the env files point to them.
  Start no second stack.
- The services are shared with every other worktree: a schema migration or a
  data reset needs the owner's go-ahead first.
- Port: pick the app's port as `~/.claude/dev-ports.md` says, one the main
  checkout and the other worktrees do not use, and pass it on the command
  line as above.

## Clean up

When the work is committed and pushed, the owner removes the worktree:
`wt rm <name>` from any checkout of the repository. It refuses a worktree
with changes (`-f` forces) and keeps a branch that is not merged. Claude Code
offers the same removal at exit. Either way every gitignored file of the
worktree is deleted: nothing worth keeping lives only there. A worktree with
its own stack keeps its containers and volumes past that: hand the owner the
project's teardown first (portfolio-next: `make nuke`, in the worktree).
