---
title: Worktrees
---

# Worktrees

Every task runs in a git worktree of its own: a second checkout of the
repository, on its own branch, next to the main checkout. Several agents then
work in parallel, one terminal each, without touching each other's files.

## Start a worktree

From the repository's main checkout, one terminal per worktree:

```sh
claude -w <name>
```

`claude -w` (`--worktree`) creates `.claude/worktrees/<name>/` on a
`worktree-<name>` branch, started from `origin/HEAD`, and opens Claude Code
in it. The same command reopens that worktree later. Claude renames the
branch to `<type>/<slug>` before its first change (see
[Git Workflow](./git-workflow.md)).

`.claude/worktrees/` is ignored in every repository by the global git ignore
(see [Git](./git.md#global-ignore)), and VS Code neither watches nor searches
it (see [VS Code](./vscode.md#worktrees)).

### Base branch

A repository whose pull requests target `dev` points its `origin/HEAD` there
once, from its main checkout:

```sh
wt base dev
```

`wt base` alone prints the branch new worktrees start from, and
`wt base --reset` points it back at the remote's default branch (see
[Shell](./shell.md#wt)).

### OpenCode

OpenCode runs in an existing worktree, after linking its env files:

```sh
cd .claude/worktrees/<name> && wt env && opencode
```

## Env files

A worktree gets the main checkout's gitignored env files as links, not
copies: one set for every worktree, and nothing lost when a worktree is
removed.

- In Claude Code, the `worktree-env.sh` SessionStart hook links them when the
  session starts (see [Claude Code](./claude-code.md#worktree-env-hook)).
- Elsewhere (OpenCode, `git worktree add`), `wt env` does the same.

Both link `.env` and `.env.local`, or the list set for the repository:

```sh
git config dotfiles.worktreeEnv ".env .env.local apps/web/.env"
```

A value that must differ in one worktree goes on the command line, for that
run only, never into the linked file, which is the main checkout's. Here,
the web app of a project in slot 3, run from its second worktree (see below):

```sh
PORT=20302 npm run dev
```

## Run the app

Install the dependencies in the worktree: `node_modules`, `.venv` and the
like belong to each checkout. So do git submodules: a new worktree starts
with them uninitialized (`git submodule status` prefixes each with `-`) until
`git submodule update --init --recursive` checks them out. In this
repository, run `make submodules` before `make ci`: the Bats helpers are
submodules, which every test file loads.

Run the app from the worktree, on the main checkout's services (databases,
containers): the linked env files point to them, so no second stack is
started. Since every worktree shares them, a schema migration waits for your
go-ahead. The app's port follows the dev-ports convention
(`config/agents/dev-ports.md`, linked to `~/.claude/dev-ports.md`).

The `worktree` agent skill gives the agents these rules (see
[Skills](./skills.md#existing-skills)).

## Remove a worktree

Once its branch is pushed, from any checkout of the repository:

```sh
wt rm <name>
```

It refuses a worktree with changes (`wt rm -f <name>` forces). Checked-out
submodules do not stop it as long as none has a change, a stash or a commit
that no remote has: their git directories go with the worktree. Then it
deletes the `worktree-<name>` branch only if it is merged. Claude Code offers
the same removal when the session exits. Either way, every gitignored file of
the worktree goes with it; the env links go, their targets stay.

## Pitfalls

- With the sandbox on, `git commit` fails on `index.lock` when Claude was
  started in a subdirectory of the worktree: start or reopen Claude Code at
  the worktree's root.
- Sessions started with `-p` are never cleaned up: remove their worktrees
  with `wt rm`.
- Under the sandbox, reusing a worktree name does not reset the worktree: it
  reopens as it was left. Pick a new name for new work.
- Do not list env files in `.worktreeinclude`: the copy it makes is a regular
  file, which blocks the link (the hook and `wt env` keep it and name it).
