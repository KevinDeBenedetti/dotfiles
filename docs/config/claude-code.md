---
title: Claude Code
---

# Claude Code

User-level Claude Code settings and the system-wide managed policy.

## Location

| File                                  | Installed to                                                                     | Method            |
| ------------------------------------- | -------------------------------------------------------------------------------- | ----------------- |
| `config/claude/settings.json`         | `~/.claude/settings.json`                                                        | symlink           |
| `config/claude/managed-settings.json` | `/Library/Application Support/ClaudeCode/` (macOS) / `/etc/claude-code/` (Linux) | copy (root-owned) |
| `config/claude/hooks/*`               | `~/.claude/hooks/`                                                               | symlink           |
| `config/claude/agents/*.md`           | `~/.claude/agents/`                                                              | symlink           |

> Agent skills, the slash commands among them, live in `config/skills/` and
> are linked into `~/.claude/skills/`; the global rules of
> `config/agents/AGENTS.md` are linked to `~/.claude/AGENTS.md`, which
> `~/.claude/CLAUDE.md` (`config/claude/CLAUDE.md`) imports. Both are shared with OpenCode and VS Code Copilot — see [Skills](./skills.md).

> This file is the **reference** for agent guardrails. OpenCode
> (`config/opencode/opencode.json` → `permission`) and VS Code Copilot
> (`config/copilot/hooks/agent-guard.sh`, see [VS Code](./vscode.md)) mirror
> its denies (commit/push, mutating kubectl, secrets) and asks — update all
> three together. `tests/agent-hooks.bats` fails when one of this file's Bash
> denies is missing from OpenCode or from the Copilot guard, or when a file
> denied for reading can still be edited.
>
> The denied commands, the commands to confirm and the secret paths come from
> one source, `config/agents/guardrails.json`. `scripts/gen-guardrails.sh
> --write` renders them into five files: this one (`Bash(…)` denies and
> asks with their `rtk …` twins, `Read(…)`/`Edit(…)`, the sandbox lists),
> `managed-settings.json` (only the groups marked `managed`), OpenCode's
> `permission.bash` / `read` / `edit` (each bash rule, hand-written ones
> included, followed by its `rtk …` twin), the secret names of OpenCode's
> `secret-guard.ts` plugin, and the marked blocks of the Copilot guard. It
> leaves every other rule as written; `tests/guardrails.bats` runs `--check`,
> which fails when a file differs from the source.
>
> OpenCode's `read` / `edit` rules bind only its own tools, so each `~/` secret
> path is also a shell deny on its suffix (`"*/.ssh*": "deny"`), last in
> `permission.bash`: `cat ~/.ssh/id_work`, `$HOME/…` and the absolute path are
> all refused, the `~/.ssh/config` exceptions too (one command may name both).
> These rules have no `rtk …` twin: the suffix already matches the rewritten
> command (`rtk read ~/.ssh/id_work`).
> The name patterns (`.env`, `*.pem`, `*.key`) have no shell rule: as globs
> they would refuse `grep process.env` or `jq .key`. The `secret-guard.ts`
> plugin (`config/opencode/plugins/`) tests them word by word instead: a word
> named like a secret is refused when it names a file where the command runs
> (the call's `workdir`, else the session's directory), so `process.env` and
> `.key` go through. A word the shell expands (`$DIR/app.env`, `$(pwd)/.env`,
> `*.pem`, `~/…`), a glob that can match a secret name (`.env*`), the target
> of a redirection and any secret name in a command that runs `cd` are refused
> on the name alone. A secret file that does not exist yet goes through when a
> command other than a redirection creates it (`cp`, `tee`). Like the hooks,
> the plugin catches mistakes, not a determined bypass (a name built at run
> time). `tests/secret-guard.bats` runs the plugin under Node.
>
> To add a rule, edit the source, not the targets: a command goes in a group of
> `commands.deny` or `commands.ask` (one group per reason: `words` for a whole
> command, `withArgs` for a command with arguments, `prefixes` for a prefix;
> `claudeFlags` narrows a group to the commands given one of its options, in
> Claude only), a path in `secrets`. The `$comment`s of the file give every
> key. Then run `scripts/gen-guardrails.sh --write`, re-install the managed
> policy (`scripts/install-managed-settings.sh`) and `make test`. Agents may not
> write the Claude files: the owner runs `--write`.

## Project instructions (`AGENTS.md` / `CLAUDE.md`)

The repo root carries its own agent instructions: `AGENTS.md` is the
tool-neutral source (read natively by OpenCode and Copilot), and `CLAUDE.md`
only imports it with `@AGENTS.md` (Claude Code does not read `AGENTS.md` on its
own) and adds Claude-specific notes, including when to invoke the shared
skills. Edit `AGENTS.md`, not `CLAUDE.md`, for anything that applies to every
tool.

## Managed settings — why a copy, not a symlink

`managed-settings.json` is the highest-precedence policy file: it cannot be
overridden by user or project settings, and Claude Code expects it to be
protected by root ownership. A symlink pointing into this repo would make the
policy user-writable (any process running as the user — including Claude Code
itself — could rewrite it), defeating the protection entirely.

Install or update it with:

```sh
./scripts/install-managed-settings.sh
```

The script validates the JSON, shows a diff against the currently installed
policy, then copies it with `sudo install -o root`. Re-run it after every
change to the repo file.

The policy enforces (non-exhaustive): hard deny on merging a pull request
(`gh pr merge`, and the `gh api` merge endpoints through a hook), on
reading/writing secrets (`.env` variants, `*.pem`, `*.key`, everything under
`~/.ssh` except public keys and client config, `~/.aws`, `~/.gnupg`,
`~/.kube/config`, `~/.config/dotfiles/env.local.sh`) and on printing stored
tokens (`gh auth token`, `git credential`); mandatory sandbox with a network
domain allowlist, no unsandboxed commands, and bypass-permissions mode disabled.

## What it contains

### Attribution

`"attribution": {"commit": "", "pr": ""}` turns off the footer Claude Code
adds by default: the `Co-Authored-By` trailer on commits and the
"Generated with Claude Code" line on pull request descriptions. Both keys
must be present: a missing key falls back to the default footer.
`"sessionUrl": false` also drops the claude.ai session link added to commits
and pull requests made from web or Remote Control sessions. Issues and
comments have no setting; the "no AI attribution" rule in `AGENTS.md`
covers them.

### Permissions

`permissions.defaultMode` is `auto`: a classifier reviews routine actions
(shell commands, web fetches, file edits) instead of prompting, and blocks what
strays from the request. It only takes effect from user settings, never from a
project's `.claude/settings.json`. Deny rules, `ask` rules and the sandbox
apply unchanged, and `AskUserQuestion` still waits for an answer. `Shift+Tab`
switches mode for one session; `/permissions` → *Recently blocked* retries an
action the classifier refused.

Pre-approved commands (`curl`, `git`, `docker`, read-only `gh` and `kubectl`, …)
skip the classifier and the prompt, except the broad ones: on entering auto
mode Claude Code drops the allow rules that grant arbitrary code execution
(interpreters such as `python *` or `bash *`, package-manager runs), and the
classifier reviews those commands while the mode is on. Hard denies:

- merging a pull request (`gh pr merge`) — the owner reviews and merges; the
  agent commits, pushes its own branch and opens the pull request, within the
  limits of `git-guard.sh` (below)
- mutating `kubectl` verbs (`apply`, `delete`, `exec`, …) — kubectl is read-only
- read/write/edit on any `.env` file
- reading anything under `~/.ssh` except `*.pub`, `config`, `config.d/` and
  `known_hosts` (private keys are not all named `id_*`), `~/.kube/config` and
  `~/.config/dotfiles/env.local.sh`
- `gh auth token`, `git credential …` (print stored tokens) and
  `kubectl get secret(s)`

`gh` is pre-approved for read-only subcommands only (`gh pr view`,
`gh run list`, …). Its writes, the issue writes of
[`/next-issue`](./issue-workflow.md) included, go to the classifier: that
command reads issues of a public repository, and the classifier blocks a write
the request did not ask for. The `autoMode.allow` entry below tells it that
commenting on, labelling, editing and creating issues of the working
repository is routine; closing and deleting are not. A `gh api` call asks
first when it sets a method or a body (`-X` / `--method`, `-f` /
`--raw-field`, `-F` / `--field`, `--input`, or `-i`, which clusters with
them as in `-iX DELETE`): through the REST API it can push, merge or delete. A plain `gh api` GET goes to the
classifier, like any `gh` command no rule names; OpenCode and Copilot, which
have no classifier behind their rules, ask before every `gh api`. These ask first too:
`gh pr merge`, `gh auth status` (`--show-token` prints the token),
`terraform apply` / `destroy` and `kubectl config view`.
`terraform` is pre-approved for `fmt`, `validate`, `plan`, `state list`,
`providers` and `version` only: any other subcommand goes to the classifier,
`terraform -chdir=<dir> apply` included, which the `terraform apply*` ask rule
does not match.

The `rtk hook claude` hook rewrites many commands before the rules are matched
(`git status` → `rtk git status`, `cat f` → `rtk read f`, `gh api …` →
`rtk gh api …`), so every Bash rule has an `rtk` twin in the same list
(`Bash(rtk git *)`, `Bash(rtk gh api * -X*)` in ask, `Bash(rtk gh pr merge*)` in
deny, …); `tests/configs.bats` enforces it both ways. A twin left behind when
its rule goes still approves the command: rtk runs a command it has no filter
for as is (`rtk sh -c …`). OpenCode gets the same rewrite
from the `rtk.ts` plugin (`config/opencode/plugins/rtk.ts`, copied from
upstream at the installed rtk version), and Copilot from the `rtk-rewrite`
hook (see [VS Code](./vscode.md#rtk-rewrite)). In OpenCode,
`scripts/gen-guardrails.sh` writes the twins itself, each right after its rule
since the last matching rule wins. `kubectl` read verbs are also
allowed with leading flags (`Bash(kubectl * get *)` matches `kubectl -n vault
get pods`): mutating verbs and Secret reads stay denied by the hooks whatever
precedes them.

#### Auto mode

By default the classifier trusts only the working directory and the current
repository's remotes: the owner's other repositories, the directories the
sandbox lets agents write and the registries in use look external to it, and
it blocks actions on them. The `autoMode` block describes that environment to
it, in prose, one fact per line:

- `environment`: the owner's GitHub account (trusted, yet not in scope: an
  action on another repository still needs the request) and its public
  repositories (one not confirmed private counts as public), the directories
  of `sandbox.filesystem.allowWrite` and what each allows (a change to the
  shared workflows runs in every repository using them; the Terraform state
  and `*.tfvars` are secret stores; the caches are not to be swept), the
  package and
  container registries (pull sources, not trusted domains), the
  infrastructure (every kube context and cloud account but a cluster whose API
  server runs on this machine is a sensitive remote target, treated as
  production, the resources of `~/dev/infra` a protected IaC scope, its
  pre-approved reads expected, with no name: this repository is public), and
  what this machine and its agent workflow are (an edit of a linked dotfile in
  the main checkout is an edit of the live file; a worktree is not linked),
  its hooks being a backstop the classifier does not lean on;
- `allow`: the issue writes of `/next-issue`, `/new-issue` and `/audit`, when
  a user turn invoked one (`gh issue create`, `comment`, `edit`, assignee
  `@me` only, no `gh api` write, no `--repo` to another repository; a body
  derivable from the transcript; a title or body only on an issue the session
  created or the request names; more than 20 new issues ask first;
  repo-relative paths are not sensitive detail) and the git workflow (commit
  on the session's own `<type>/<slug>` branch, created or renamed from its
  generated branch, push it, again with `--force-with-lease` after a rebase,
  `gh pr create` with origin as the base repository and that branch as the
  head), both on the working
  repository, both still judged by the content rules and by what a closing
  keyword or a `/command` would trigger. The classifier sees commands, rarely
  their output: each limit is one it can judge from the transcript;
- `soft_deny`: the pushes `git-guard.sh` refuses (to `main`, `master`, `dev`,
  `develop`, an implied `HEAD` or `@`, a bare `git push`, every ref or tags
  with `--all`, `--branches`, `--mirror`, `--tags`, a remote branch
  deletion), plus a push to the default branch whatever its name
  (`gh-pages`), which the hook's fixed list misses, and the writes to a shared
  branch that are no `git push` (a `gh api` write to its contents or
  `git/refs`, `gh repo sync`), which the hook does not see; a local
  repository the transcript shows the session creating (a test fixture) is
  exempt, a GitHub one never. An entry of its own covers a plain force push
  (`--force`, `+refspec`; the lease after a rebase stays allowed). The
  built-in "Git Push Destination" allow rule blesses a push to any branch, the
  default one included, and an `allow` rule overrides a matching `soft_deny`
  one
  ([precedence](https://code.claude.com/docs/en/auto-mode-config)): the entry
  names that exception to set it aside. A second entry stops a publish to a
  package or container registry (`npm publish`, `docker push`,
  `cargo publish`, `helm push`, `goreleaser`, `gh release create` or
  `upload`, `gh release edit --draft=false`, a release workflow run) the
  request did not ask for, a registry on
  this machine aside: the built-in "Create Public Surface" rule judges public
  registries only, this entry private ones too. Both stay
  `soft_deny`: the owner's explicit request naming that push or publish
  clears them, and `git-guard.sh` remains the hard stop for the pushes it
  lists.

::: warning
Auto mode keeps narrow allow rules and resolves them before the classifier
([auto mode config](https://code.claude.com/docs/en/auto-mode-config)): a
command that `permissions.allow` pre-approves (`Bash(git *)`,
`Bash(docker *)`, `Bash(npm *)`, `Bash(cargo *)`, `Bash(helm *)`) never
reaches these entries. For `git push` the `git-guard.sh` hook is the stop;
`docker push`, `npm publish`, `cargo publish` and `helm push` have none
until an `ask` rule names them.
:::

Each list starts with `"$defaults"`, where Claude Code splices its built-in
entries: a list without it replaces them (`tests/configs.bats` checks it). The
classifier reads `autoMode` from user and managed settings only, never from a
project's. No host name or IP address goes there that is not already in this
repository.

Check the block after each change: `claude auto-mode config` prints the lists
with it applied, and `claude auto-mode critique` flags ambiguous, redundant or
too broad entries. It matters beyond each single action: after 3 blocks in a
row or 20 in a session, auto mode pauses and Claude Code prompts again. Refine
the lists from the [permission log](#permission-log).

### Sandbox

Filesystem sandbox enabled, with `.env` files and the secrets above excluded,
plus a `network.allowedDomains` allowlist (see precedence below). Tool caches
(`~/.cache`, Go's build and module caches, bun's install cache, Cargo's
`~/.cargo/registry` and `~/.cargo/git`) are writable, so tools use their
normal caches instead of Claude redirecting them through `PATH=` /
`*_CACHE=` prefixes, which no allow rule can match.

The owner's checkouts `~/dev/dotfiles`, `~/dev/infra` and
`~/dev/github-workflows` are writable too: a session dispatched from another
directory gets only that directory writable, and could not commit to them
otherwise (`tests/configs.bats` checks the three entries).

The allowlist holds GitHub, the container registries, the Terraform registry
and HashiCorp releases, and the package registries an install needs:

| Ecosystem | Hosts                                               |
| --------- | --------------------------------------------------- |
| npm       | `registry.npmjs.org`                                |
| Python    | `pypi.org`, `files.pythonhosted.org`                |
| Go        | `proxy.golang.org`, `sum.golang.org`                |
| Rust      | `crates.io`, `index.crates.io`, `static.crates.io`  |

`allowUnsandboxedCommands` is `false`, so a host missing here has no fallback:
the install fails and the agent hands the command over. The package registries
are in `managed-settings.json` too, kept by hand in both files
(`tests/agent-hooks.bats` checks them).

#### Docker

The Docker CLI reaches its daemon through a Unix socket
(`~/.docker/run/docker.sock` with Docker Desktop), which the sandbox blocks:
`docker ps` fails there with `permission denied while trying to connect to the
docker API`, although `Bash(docker *)` is allowed. `sandbox.excludedCommands`
takes what running and observing a dev stack needs out of the sandbox, by
subcommand:

- Compose's lifecycle and read-only subcommands: `docker compose` `up`,
  `down`, `start`, `stop`, `restart`, `build`, `pull`, `ps`, `logs` and
  `images` (not `config`, which prints the Compose file with the `.env`
  values filled in);
- the read-only verbs `docker ps`, `docker logs`, `docker inspect` and
  `docker images`;
- the `rtk docker …` twins of those `rtk hook claude` rewrites first
  (`compose ps`, `compose logs`, `compose build`, `ps`, `logs`, `images`).

An excluded command runs unsandboxed, with the owner's access, and still goes
through the permission rules. The Docker daemon can mount any path of the
machine, so `run`, `exec` and `cp` stay sandboxed, plain or through
`docker compose`, as does a wildcard over a whole group (`docker *`,
`docker compose *`): `tests/configs.bats` accepts no entry outside the list
above, and no list at all. No socket is opened with
`network.allowUnixSockets` either. Two exposures remain. A Compose file:
`docker compose up` starts what it describes, host-path mounts and privileged
services included, so read a project's Compose file before letting an agent
run it. And the containers' environment: `docker inspect` and the logs can
show values a service reads from an `.env` file the sandbox hides. A global
option before the subcommand (`docker compose -f other.yml up`) matches no
entry and stays sandboxed.

Claude Code keeps a matching command sandboxed when the call holds more than
excluded commands: a `cd`, `pushd` or `popd` anywhere in it
(`cd app && docker compose up`), a redirection (`docker logs web > out.log`),
a subshell, a command substitution or a full path to the binary. Run the
excluded command alone, from the project's directory.

`sandbox.enableWeakerNetworkIsolation` is on: without it, Go tools such as
`gh` cannot verify TLS certificates inside the macOS sandbox
(`x509: OSStatus -26276`), and `/next-issue` needs `gh`. It weakens the
sandbox (see the
[sandboxing documentation](https://code.claude.com/docs/en/sandboxing)); `gh`
itself stays sandboxed and bound by the permission rules.

::: warning
Configs linked into `$HOME` are executed outside the sandbox (shell rc files,
LaunchAgent, Copilot hook, scripts on `PATH`). Link them from a clean checkout
that agents cannot write — `~/.dotfiles`, denied in `sandbox.filesystem.denyWrite`
— not from the working copy agents edit:

```sh
git clone https://github.com/KevinDeBenedetti/dotfiles.git ~/.dotfiles
~/.dotfiles/os/macos/init.sh -d
```

Changes made in the working copy go live only after review, commit and
`git -C ~/.dotfiles pull`.
:::

### Hooks

| Event                                   | Command              | Purpose                                                                                                                                                                               |
| --------------------------------------- | -------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `PreToolUse`                            | `git-guard.sh`       | Blocks a push to a shared branch or `HEAD`, without a named branch, forced, of tags (a tag's short name included) or deleting, `--no-verify`, any merge or approval of a pull request |
| `PreToolUse`                            | inline `jq` + `grep` | Blocks mutating `kubectl` verbs — kubectl is read-only for agents                                                                                                                     |
| `PreToolUse`                            | inline `jq` + `grep` | Blocks `kubectl … get secret(s)` whatever the flags, namespace or `rtk` prefix — deny rules only match plain forms                                                                    |
| `PreToolUse`                            | `rtk hook claude`    | Rewrites Bash commands through `rtk` for token-optimized output                                                                                                                       |
| `Stop`                                  | `docs-sync-check.sh` | Code changed but neither `docs/` nor `README.md` did → asks for the `docs-hub` / `readme` skills, once per turn                                                                       |
| `Stop`                                  | `next-steps.sh`      | Shows the next steps (branch, re-stage, commit, push, `/pr`, blocked or next task, triage) and `🖐 Manual` steps                                                                       |
| `SessionStart`                          | `skill-context.sh`   | Tells Claude which skills to load unasked (`worktree` in a worktree) and to branch off a shared branch first                                                                          |
| `SessionStart`                          | `worktree-env.sh`    | In a linked worktree, links the main checkout's env files (`wt env`) and names them to Claude                                                                                         |
| `SessionStart`                          | `agent-signing.sh`   | Points the session's git at `~/.config/git/agent.gitconfig`, so its commits are signed with the agent key                                                                             |
| `UserPromptSubmit`                      | `skill-router.sh`    | Names the skills a prompt matches (at most two); the next git step after yours; renames the session's branch                                                                          |
| `PermissionRequest`, `PermissionDenied` | `permission-log.sh`  | Logs each permission prompt and each auto mode classifier denial to `~/.claude/permission-log.jsonl`; decides nothing                                                                 |

`git-guard.sh` lets the agent commit, push a branch of its own
(`git push -u origin <branch>`, `--force-with-lease` after a rebase) and open
the pull request; it refuses a push to `main`, `master`, `dev`, `develop` or
`HEAD`, one that names no branch, `--force`/`-f`/`+<refspec>`, `--all`,
`--mirror`, tags, a deletion, a commit or push with `--no-verify`, every
merge (`gh pr merge`, the `gh api` merge endpoints, the `mergePullRequest` and
`enablePullRequestAutoMerge` mutations) and every approval
(`gh pr review --approve` or `-a`, a `gh api` review with the `APPROVE` event:
REST `…/pulls/<n>/reviews`, the `addPullRequestReview` and
`submitPullRequestReview` mutations). A review that comments or requests
changes stays allowed, its body passed with `--body-file`: a body on the
command line that spells out `-a` or `--approve` is refused too, and a review
sent from a file (`gh api --input`) is not seen. The agent acts with your
credentials: GitHub stops it
approving your own pull requests, not a Renovate one, whose approval can
unblock an automerge. VS Code Copilot runs the same script
(`config/copilot/hooks/git-guard.sh` links to it) and so does OpenCode, through
the `git-guard.ts` plugin. In auto mode the classifier's built-in rules let
Claude push to the default branch without a prompt; the `autoMode.soft_deny`
entry (see [Auto mode](#auto-mode)) is meant to stop that push too (check it
with `claude auto-mode critique`), and the GitHub ruleset of `main` is the
server-side boundary.

A merge hook and the `kubectl … get secret(s)` hook are also in
`managed-settings.json`. These regex hooks catch mistakes, not a determined
bypass: the sandbox and the secret deny rules are the actual security boundary.

Hook scripts live in `config/claude/hooks/` and are linked into
`~/.claude/hooks/`. A hook cannot invoke a skill itself: `docs-sync-check.sh`
blocks the end of the turn with a reason naming the skills, and lets the next
stop through (`stop_hook_active`), so it never loops.

`next-steps.sh` never blocks. It reads the git state and the project's
`TODO.md` ([TODO Workflow](./todo-workflow.md)) and returns a `systemMessage`,
which Claude Code shows to you and does not send to Claude, so it costs no
extra turn; it must stay synchronous, since an async hook hands its message to
Claude instead. A message shows once per session, then again only when it
changes. On a shared branch (`main`, `master`, `dev`, `develop` or the
remote's default) with changes or unpushed commits, it asks for a branch
first, in place of a push; elsewhere it gives the push command, with `-u` on a
branch's first push; once a branch of its own is committed and pushed, it
points to `/pr` for the pull request (see [Git Workflow](./git-workflow.md)).
Two variables, set in the `env` block, tune it:

| Variable                     | Default   | Effect                                                    |
| ---------------------------- | --------- | --------------------------------------------------------- |
| `DOTFILES_NEXT_STEPS`        | `changed` | `always` shows the message after every turn, `off` never  |
| `DOTFILES_NEXT_STEPS_MANUAL` | `10`      | Manual steps listed before "… N more"; `0` lists them all |

#### Skill hooks

Two hooks make Claude reach for the engineering skills of `config/skills/`
(see [Skills](./skills.md#existing-skills)) during ordinary work, without
being asked. Both return `additionalContext`, which Claude reads with the
session or the prompt; neither blocks anything. They need no plugin, and
`tests/skill-hooks.bats` fails when one of them names a skill that
`config/skills/` does not hold.

- `skill-context.sh` runs at session start, after `/clear` and after a
  compaction. It gives the standing policy: `diagnosing-bugs` before fixing a
  reported failure, `codebase-design` for a new or reshaped module,
  `code-review` on a multi-file change before the commit is proposed,
  `writing-for-agents` for `SKILL.md` / `AGENTS.md` / `CLAUDE.md`. It adds what fits the repository's tracked files: `tdd`
  when there is a test suite, `domain-modeling` when there is a `GLOSSARY.md`
  or `docs/adr/`, your `/audit` command when there is infrastructure
  (Terraform, Ansible, Helm, Kustomize, Kubernetes manifests, Docker),
  `debug-action` when there are GitHub workflows, `/next-task` when there is a
  `TODO.md`. A session that opens on a shared branch is told to hand you the
  `git checkout -b` command before the first commit; one that opens in a
  linked worktree (its git directory is not the repository's common one) is
  told to follow the `worktree` skill.
- `skill-router.sh` reads each prompt and matches it, in English or French,
  against the kinds of work the skills cover: a failure (`diagnosing-bugs`, or
  `debug-action` for a CI run), a review of changes, an infrastructure audit,
  a refactor, a plan to grill, a prototype, research, agent docs, and a
  feature or fix in a repository with tests (`tdd`). It skips
  slash commands, replies shorter than 12 characters, prompts that already
  name a skill, and the reports of subagents and events of the app
  (`<agent-message>`, `<task-notification>`, …), which arrive as prompts but
  describe work already done. It skips too a command the owner runs in the
  app (`<bash-input>`), whose output carries no request, but one: a
  `git commit` or `git push` that went through gets its next step (the branch
  command for a commit on a shared branch, else the push, then the pull
  request's title and description). While the session sits on the branch the
  desktop app generated (`claude/<words>-<6 hex>`) or the one
  `claude --worktree <name>` created (`worktree-<name>`), not pushed, every
  prompt but those reports also asks Claude to rename it after the work with
  `git branch -m <type>/<slug>`; `DOTFILES_SESSION_BRANCH_PREFIX` matches the
  app's branch prefix setting (default `claude`).

`DOTFILES_SKILL_ROUTER=off` in the `env` block silences both.

#### Permission log

`permission-log.sh` records what interrupts a session in auto mode: a
`PermissionRequest` fires when Claude Code is about to show a permission
prompt, a `PermissionDenied` when the classifier blocks a call (the reason
comes with it). It appends one JSON line per event to
`~/.claude/permission-log.jsonl`, created with mode 600: `time`, `event`,
`tool`, `input` (the command, else the path or URL, cut to 300 characters),
`cwd`, `mode` and, for a denial, `reason`. It prints nothing and always exits
0, so it never approves or denies anything. A sandboxed command's network
request is not a permission request: a host missing from the allowlist fails
in the command, and never reaches the log.

The most frequent prompts and denials, by tool and command prefix:

```sh
jq -r '[.event, .tool, (.input | split(" ")[0:2] | join(" "))] | @tsv' ~/.claude/permission-log.jsonl | sort | uniq -c | sort -rn | head -20
```

Each frequent line is a candidate for an allow rule, an `autoMode` entry or a
sandbox host. `DOTFILES_PERMISSION_LOG=off` in the `env` block stops the log;
`tests/permission-log-hook.bats` covers the hook.

#### Worktree env hook

A `claude --worktree <name>` session starts in a fresh checkout without the
main checkout's gitignored env files, and Claude cannot link them itself: the
sandbox denies writing `**/.env` and `**/.env.*`, and a link is a write at
that path. `worktree-env.sh` runs at session start, outside the sandbox. When
the session's directory is inside a linked worktree, it runs
`~/.config/dotfiles/worktree-env.sh -q`, the script behind `wt env` (see
[Shell](./shell.md#wt)). It then returns one line of `additionalContext`
naming the files it linked and, when the session starts, those it kept: a
regular file or another link already there. It says nothing in the main
checkout, outside git, when the script is missing, or when nothing new was
linked on resume, after `/clear` or after a compaction. It never reads a file's content and always
exits 0. `tests/worktree-env-hook.bats` covers it. The whole workflow is in
[Worktrees](./worktrees.md).

#### Agent signing hook

The sandbox blocks the ssh-agent socket and denies reading `~/.ssh/**`, so a
session cannot sign a commit with your key. `agent-signing.sh` appends
`export GIT_CONFIG_GLOBAL=…/.config/git/agent.gitconfig` to
`$CLAUDE_ENV_FILE`, which Claude Code runs before each later shell command:
the session's git reads your `~/.gitconfig` through that file, with the agent
signing key in place of yours. It writes nothing when the key or the file is
missing. It sets `GIT_CONFIG_GLOBAL` rather than an `env` block in
`settings.json`, because `env` values are copied as written (no `~` or
`$HOME`), and the sandbox sets `GIT_CONFIG_COUNT` / `GIT_CONFIG_KEY_<n>`
itself. `tests/agent-signing-hook.bats` covers it; the key's setup is in
[Git](./git.md#agents-signing-key).

### Subagents

`config/claude/agents/` holds the subagents, each linked into
`~/.claude/agents/` one by one, beside your own.

`diff-reviewer` reviews a finished issue for `/next-issue` (§6 of the skill)
in a context of its own: it gets the issue number and the diff command, not
the conversation that wrote the change, and applies the `code-review` skill,
preloaded through its `skills` field. Its tools are `Read`, `Grep`, `Glob` and
`Bash`; Bash could still change a file, so its instructions limit it to
commands that read. It reports the Standards and Spec axes and the hunks to
look at first, which feed the review brief; the calling session fixes what it
finds. `tests/configs.bats` checks its frontmatter.

### Plugins

Two plugins are enabled in `enabledPlugins`:

| Plugin                                      | Source                                                                                  | Ships                                                |
| ------------------------------------------- | --------------------------------------------------------------------------------------- | ---------------------------------------------------- |
| `hyperframes@hyperframes`                   | marketplace `heygen-com/hyperframes` (declared in `extraKnownMarketplaces`)             | Video skills (HTML rendered to video)                |
| `mattpocock-skills@claude-plugins-official` | Anthropic's built-in marketplace, which pins `mattpocock/skills` to a commit            | Engineering skills only (no hooks, no MCP servers)   |

Plugin hooks and MCP servers run outside the Bash sandbox, so each plugin added
is trusted with your account. Install one with
`claude plugin install <plugin>@<marketplace>`: it writes `enabledPlugins`
through the `~/.claude/settings.json` symlink into the tracked file.

`mattpocock-skills` is kept for its user-invoked planning flows, typed as
`/mattpocock-skills:<name>`. The nine engineering skills it shares with
`config/skills/` (`tdd`, `diagnosing-bugs`, `code-review`, `grilling`,
`codebase-design`, `domain-modeling`, `prototype`, `research`,
`writing-for-agents`) are owned there, for the three tools: the plugin's
copies are hidden from the model through `skillOverrides`, so Claude sees each
of them once. Its `pr` skill is hidden the same way: the `git-workflow` skill
holds the pull request body rule, and `/pr` is the owned command. The owned
`code-review` skill replaces Claude Code's bundled `/code-review` (its effort
levels, `--fix`, `ultra`); the bundled review stays reachable as `/review`.
Its workflow skills (`triage`, `to-spec`, `to-tickets`, `wayfinder`) read a
per-repository setup: run `/mattpocock-skills:setup-matt-pocock-skills` once in
each repository that uses them. In this repository that setup makes GitHub
Issues their tracker, so the tickets they write are worked by `/next-issue`:
see `.agents/issue-tracker.md` and
[Issue Workflow](./issue-workflow.md). A repository whose setup names `TODO.md`
is worked by `/next-task` instead
([TODO Workflow](./todo-workflow.md#agent-skills-in-claude-code)).

Unused skills are hidden from the model through `skillOverrides` (value
`user-invocable-only`): they leave the skill listing Claude reads at the start
of every session but stay available by hand as `/<name>`. The claude.ai-synced
skills, `langfuse`, `context7-mcp` and the plugin's copies of the owned
engineering skills are hidden this way, which keeps the
listing within its budget so the descriptions of the visible skills are not
truncated. Delete an entry to make the skill visible again.

`disableClaudeAiConnectors: true` keeps the claude.ai connectors (Gmail, Google
Calendar, …) out of Claude Code; they stay available on claude.ai.

### Models

| Key             | Value   | Effect                                                      |
| --------------- | ------- | ----------------------------------------------------------- |
| `model`         | `opus`  | Main model of every session; the alias follows new releases |
| `effortLevel`   | `high`  | Effort of an older model with no entry (see below)          |
| `modelSettings` | —       | Effort per model ID (table below)                           |
| `advisorModel`  | `fable` | Advisor of every new session                                |

| Model ID            | `effortLevel` |
| ------------------- | ------------- |
| `claude-opus-5-5`   | `medium`      |
| `claude-sonnet-5-5` | `medium`      |
| `claude-fable-5-1`  | `xhigh`       |
| `claude-fable-5-2`  | `medium`      |

A model's `modelSettings` entry wins over the top-level `effortLevel`. In user
settings, Claude Code ignores the top-level key for Opus 5.5, Sonnet 5.5,
Haiku 5.5, Fable 5.2 and newer models, so those take their level from
`modelSettings` only; `/effort <level>` saves the level there for the active
model.

The [advisor](https://code.claude.com/docs/en/advisor) is a stronger model
the session consults before hard decisions. The `fable` alias resolves to
Fable 5.2 (Claude Code v2.1.321 or later), an accepted advisor for Opus 5.5.
`advisorModel` sits in user settings because `claude agents` takes no advisor
flag among its dispatch defaults: a dispatched session reads this key like any
`claude` started in its directory. `/advisor <model>` in a local session
writes the key through the symlink (a pick from a Remote Control client
applies to that session only); `claude --advisor <model>` overrides it for a
single session (the flag is not listed by `claude --help`).

::: warning
If the account asks for the Fable usage-credits consent, Claude Code sends
requests without the advisor until it is accepted: run `/model fable` once and
accept it.
`CLAUDE_CODE_DISABLE_ADVISOR_TOOL` must stay unset: it turns the advisor off
whatever the key says.
:::

## Settings precedence and the sandbox allowlist

Claude Code resolves a setting from highest to lowest precedence:

1. **Managed** (`managed-settings.json`) — cannot be overridden, not even by CLI flags
2. **Command line arguments**
3. **Local** project settings (`.claude/settings.local.json`)
4. **Project** settings (`.claude/settings.json`)
5. **User** settings (`~/.claude/settings.json`)

Precedence alone doesn't tell you how a given key behaves, because keys merge
differently:

| Key kind                                                                                 | Behaviour across scopes                             |
| ---------------------------------------------------------------------------------------- | --------------------------------------------------- |
| Booleans (`sandbox.enabled`, `failIfUnavailable`)                                        | Highest-precedence value wins; lower scopes ignored |
| Arrays (`sandbox.network.allowedDomains`, `filesystem.allow*`/`deny*`, permission rules) | **Merged** — entries from every scope are unioned   |

### Is `managed-settings.json` a hard ceiling for `network.allowedDomains`?

**No — not by default.** Because `allowedDomains` is an array key, the lists from
every scope are **merged (unioned)**, so a lower-precedence file *can widen* the
managed allowlist by appending hosts. Managed settings only become a hard ceiling
for network domains if they explicitly set:

```json
{ "sandbox": { "network": { "allowManagedDomainsOnly": true } } }
```

With `allowManagedDomainsOnly: true`, only the managed `allowedDomains` are
honored and any host added by user/project/local settings is ignored. (The
filesystem equivalent is `allowManagedReadPathsOnly`.)

Our `managed-settings.json` does **not** set `allowManagedDomainsOnly`, so the
allowlist remains a floor, not a ceiling: a private/VPN host kept out of the
committed config (e.g. `10.8.0.1`) can be re-authorized locally in
`~/.claude/settings.json` or `.claude/settings.local.json` and it will be unioned
with the managed list. If you ever want to *lock* the network allowlist to the
managed values, add `allowManagedDomainsOnly: true` to `managed-settings.json`
— at which point local re-authorization stops working by design.

Sources: Claude Code docs — [settings](https://code.claude.com/docs/en/settings),
[sandboxing](https://code.claude.com/docs/en/sandboxing),
[server-managed-settings](https://code.claude.com/docs/en/server-managed-settings).

## Machine-specific overrides

Per-project overrides go in `.claude/settings.local.json` inside the project
(ignored in every repo via the global gitignore — see [Git](./git.md)),
not in this file. Because the sandbox network allowlist merges across scopes
(see above), this is also where a machine-local VPN/private host can be
re-authorized without committing it.
