# Global agent rules

Rules of the owner of this machine, for every project and every AI coding
agent (Claude Code, OpenCode, VS Code Copilot). A project's own `AGENTS.md` /
`CLAUDE.md` adds to them and wins on what is specific to that project.

<!-- Single source: config/agents/AGENTS.md in the dotfiles repository, linked
     by os/helpers/links.sh to ~/.claude/AGENTS.md (imported by CLAUDE.md),
     ~/.config/opencode/AGENTS.md and ~/.copilot/copilot-instructions.md.
     Edit it there only. Every line is read on every turn: keep it short. -->

## Git

- Work that ends in a commit goes on a branch of its own, `<type>/<slug>` off
  `main` / `dev`, and its pull request targets `main` / `dev`. A generated
  session branch (`claude/<words>-<6 hex>`, `worktree-<name>`) is never
  committed on, pushed or used as a base: rename it first
  (`git branch -m <type>/<slug>`). Commit there in Conventional Commits (`commit-types` skill),
  push it and open its pull request (`git-workflow` skill): the owner reviews
  and merges.
- Push only that branch: never a shared one (`main`, `master`, `dev`,
  `develop`), never a force push but `--force-with-lease` on your own branch,
  never `--no-verify`. Never merge, approve or enable auto-merge.

## Writing

- Everything written into a project or onto GitHub (code, comments, docs,
  commit messages, pull requests, issues) is in English and reads as the
  owner's own work: no AI attribution, no `Co-Authored-By` naming an AI, and
  no AI tool named in a commit (scope included), a branch name, a pull
  request or an issue.
- Talk with the owner in the language they write in.
- State only what you read in the repository or ran: commands, paths, options
  and links are verified, never written from memory.

## Secrets and infrastructure

- Secrets stay unread and unwritten: `.env*`, `*.pem`, `*.key`, `~/.ssh`,
  `~/.aws`, `~/.gnupg`. Hand over the concrete values to paste.
- A public repository holds no real IP address, host name or account name:
  use placeholders (`<host>`, `example.com`).
- `kubectl` is read-only for agents. Hand mutating commands to the owner.
- A project that publishes host ports follows `~/.claude/dev-ports.md`.

## Skills

Personal skills are installed for every tool. Load the matching skill before
the work it covers instead of improvising: `diagnosing-bugs` before fixing
something broken, `tdd` where the project has tests, `code-review` before a
commit, `grilling` when a request leaves decisions open, `worktree` when
the session runs in a linked worktree. A denied command is a guardrail: hand
the command to the owner rather than working around it.
