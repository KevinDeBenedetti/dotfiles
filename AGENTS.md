# AGENTS.md

Personal macOS / Debian dotfiles and bootstrap scripts. The single guide
for every AI coding agent: keep it tool-neutral, and add no `CLAUDE.md` beside
it (Claude Code would then skip this file).

## Commands

Run `make ci` before declaring a change done (`make submodules` first on a
fresh clone or in a new worktree; `make help` lists every target). Docker targets
(`docker-test-*`) are slow integration runs: only on request.

## Conventions

- Shell scripts are Bash and must pass ShellCheck at `warning`; keep the style
  of the surrounding file (helpers are sourced, not executed).
- Every config added under `config/` must be wired in `os/helpers/links.sh` and
  covered by a test in `tests/` (`configs.bats` for existence, `links.bats` for
  symlinks).
- Agent guardrails come from `config/agents/guardrails.json`: add a denied
  command, a command to confirm or a secret path there, then
  `scripts/gen-guardrails.sh --write` renders it into
  `config/claude/settings.json`, `managed-settings.json`,
  `config/opencode/opencode.json`, `config/opencode/plugins/secret-guard.ts`
  and `config/copilot/hooks/agent-guard.sh` (the owner runs it: the Claude
  files are write-denied). A rule outside the
  source (hooks, sandbox network, the Kubernetes Secret reads) is changed by
  hand in all of them together, with `tests/agent-hooks.bats`.
- `config/claude/settings.json` is write-denied to agents: propose the exact
  edit to the owner instead of working around it.
- `managed-settings.json` is installed as a root-owned **copy**
  (`scripts/install-managed-settings.sh`), never a symlink. Mention that it
  must be re-installed after editing it.
- Documentation lives in `docs/` and is the source of truth; keep `README.md`
  short and link to it.
- The Conventional Commits rules exist in three places and must change
  together: `config/skills/commit-types/SKILL.md` (reference), the prompt of
  `scripts/ai/git-aicommit`, and
  `github.copilot.chat.commitMessageGeneration.instructions` in
  `config/vscode/settings.json`. Update them too when the release-please
  config (`.github/release/release-please-config.json`) changes.

## Skills

Every skill lives in `config/skills/<name>/` and is linked into the three
tools by `os/helpers/links.sh`. Use them instead of improvising.

**Model-invoked** (load the one that matches the work):

- owner's conventions: `commit-types`, `git-workflow`, `readme`, `docs-hub`,
  `todo-md`, `manual-steps`, `debug-action`, `worktree`;
- engineering, adapted from mattpocock/skills (`config/skills/NOTICE.md`):
  `diagnosing-bugs`, `tdd`, `code-review`, `grilling`, `codebase-design`,
  `domain-modeling`, `prototype`, `research`, `writing-for-agents`. In
  Claude Code, `/next-issue` runs `code-review` in the `diff-reviewer`
  subagent (`config/claude/agents/`), a context that did not write the change.

**User-invoked** (the owner types `/<name>`; never load one on your own):
`next-task`, `next-issue`, `new-issue`, `audit`, `commit`, `pr`, `explain`.
`/next-task` works a project's `TODO.md` with `todo-md`, and
`/next-task manual` guides the owner through its manual steps with
`manual-steps`. `/next-issue` is its twin over GitHub issues, and the one this
repository uses. `/audit` inspects the whole repository, read-only, and files
its findings as `needs-triage` issues. `/new-issue` files the owner's own
requests as issues, grouped by change. `/commit` commits the uncommitted changes
as Conventional Commits, each tied to the issue it closes. `/pr` pushes the
current branch and opens its pull request, or brings it up to date.

Rules for editing skills: edit them in `config/skills/<name>/` only (never in
`~/.claude/skills/`), no tool-specific syntax, `SKILL.md` under ~500 lines.
Frontmatter is `name` + `description`, plus `argument-hint` when the skill
takes one; a user-invoked skill adds `disable-model-invocation: true` and the
two `opencode/*` metadata keys (`tests/configs.bats` checks the set). See
`docs/config/skills.md`; update its "Existing skills" table and the lists
above when adding one.

## Guardrails (hard rules)

- **Commit and push your own branch, never merge.** Work goes on a
  `<type>/<slug>` branch off `main`, committed as `commit-types` says, pushed
  with `git push -u origin <branch>` and opened as a pull request
  (`git-workflow`): the owner reviews and merges.
  `config/claude/hooks/git-guard.sh` refuses a push
  to `main` or another shared branch, a force push (`--force-with-lease` on
  your branch stays allowed), `--no-verify` and every merge; approving a pull
  request or enabling auto-merge is the owner's too.
- **Write as the owner**: commit messages, pull requests, issues and comments
  read as the owner's own work, with no AI attribution: no "Generated with …"
  line, no `Co-Authored-By` naming an AI, and no AI tool named in them, a
  commit scope or a branch name.
- **Never read or write secrets**: `.env*`, `*.pem`, `*.key`, `~/.ssh`,
  `~/.aws`, `~/.gnupg`. Hand over the values to paste instead.
- **Never commit infrastructure details** (real IPs, host names): SSH hosts go
  in the local, unversioned `~/.ssh/config.d/`. This repository is public.
- **No local LLM inference**: do not run `ollama run/generate`, `git aicommit`
  or other `scripts/ai/` commands that call a model. Give the command to the
  owner.
- `kubectl` is read-only for agents; mutating verbs are denied.
- **Dev ports**: follow the slot convention in `~/.claude/dev-ports.md`
  when a project publishes host ports.

## Agent skills

### Issue tracker

Tickets are GitHub issues of this public repository, worked by `/next-issue`; write there only what could go in a commit. See `.agents/issue-tracker.md`.

### Triage labels

The five default labels (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`), plus `urgent` and `done` (finished by an agent, waiting for the owner's merge). See `.agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root, created only when needed. See `.agents/domain.md`.
