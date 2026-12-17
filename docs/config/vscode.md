---
title: VS Code
---

# VS Code

VS Code settings, recommended extensions, and MCP server configuration.

## Location

| File                            | Installed to                   | Method                               |
| ------------------------------- | ------------------------------ | ------------------------------------ |
| `config/vscode/settings.json`   | `<VS Code User>/settings.json` | symlink¹                             |
| `config/vscode/mcp.json`        | `<VS Code User>/mcp.json`      | symlink¹                             |
| `config/vscode/extensions.json` | —                              | read to install each recommendation¹ |

¹ By the init scripts when the `code` CLI is on `PATH` (they create the
directory), and by `scripts/symlink.sh` when the directory already exists; a
`settings.json` that was there is kept as `settings.json.bak.<date>`.
`<VS Code User>` is
`~/Library/Application Support/Code/User` on macOS and `~/.config/Code/User` on
Debian. Each extension listed in `extensions.json` is installed with
`code --install-extension` unless it already is.

## Settings

### Visuals

| Setting        | Value                                                     |
| -------------- | --------------------------------------------------------- |
| Color theme    | GitHub Dark Default (dark) / GitHub Light Default (light) |
| Icon theme     | Material Icon Theme                                       |
| Editor font    | Input Mono, Fira Code, monospace                          |
| Terminal font  | Hack Nerd Font Mono                                       |
| Font ligatures | `ss01`, `ss02`, `ss03`, `ss06`, `zero`                    |
| Cursor         | Phase blinking                                            |
| Minimap        | Disabled                                                  |
| Tab size       | 2                                                         |

### Editor behavior

| Setting                                  | Value        |
| ---------------------------------------- | ------------ |
| `files.autoSave`                         | `afterDelay` |
| `editor.wordWrap`                        | `on`         |
| `editor.bracketPairColorization.enabled` | `true`       |
| `git.autofetch`                          | `true`       |
| `git.addAICoAuthor`                      | `off`        |
| `telemetry.telemetryLevel`               | `off`        |

### Worktrees

Each worktree under `.claude/worktrees/` is a full checkout, dependencies
included. `files.watcherExclude` and `search.exclude` both list
`**/.claude/worktrees/**`, so a window on the main checkout neither watches
nor searches them. Several open worktrees would otherwise keep the file
watcher busy, and every search hit would show up once per worktree. Open a
worktree in its own window to review it: `wt code <name>` (see
[Shell](./shell.md#wt)).

### Formatters

| Language   | Formatter           |
| ---------- | ------------------- |
| TypeScript | ESLint              |
| JavaScript | ESLint              |
| HTML       | ESLint              |
| Markdown   | Markdown All in One |
| YAML       | Red Hat YAML        |

### Shell environment and toolchain

| Setting                                         | Value                             | Why                                                                                                                                                                |
| ----------------------------------------------- | --------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `application.shellEnvironmentResolutionTimeout` | `30`                              | Launched from the Dock, VS Code reads PATH from a login zsh; past the 10 s default it gives up, and every proto shim (`node`, `python`) then fails to find `proto` |
| `python.defaultInterpreterPath`                 | `${userHome}/.proto/shims/python` | The Python extension expands `${userHome}`, not `~`                                                                                                                |

proto is installed from its pinned release into `~/.proto/bin`
(`os/helpers/proto.sh`), where the shims look for it (`$PROTO_HOME/bin`) even
when the shell environment is not resolved. A `proto` installed another way,
such as with Homebrew, sits outside that directory: the shims then fail with
`proto-shim: Failed to execute proto`, until a link puts it there:

```sh
ln -s "$(command -v proto)" ~/.proto/bin/proto
```

### Commit messages

`github.copilot.chat.commitMessageGeneration.instructions` makes the
**Generate commit message** button of the Source Control view write
Conventional Commits only, in English: a type from the release-please set (never
`refactor`), a header of at most 100 characters, an imperative summary, a body
of `- ` bullets, and `!` for a breaking change. The rules mirror the
`commit-types` skill (see [Skills](./skills.md)); `tests/configs.bats` keeps the
two in sync.

### Security

| Setting                                           | Value    | Effect                                                          |
| ------------------------------------------------- | -------- | --------------------------------------------------------------- |
| `security.workspace.trust.untrustedFiles`         | `prompt` | Ask before opening an untrusted file in a trusted window        |
| `terminal.integrated.enableMultiLinePasteWarning` | `auto`   | Warn before a multi-line paste the shell would run line by line |
| `chat.tools.global.autoApprove`                   | `false`  | No blanket auto-approval of agent tools                         |

### Copilot agent guardrails

Copilot follows the same hard rules as Claude Code (`config/claude/settings.json`
is the reference) and OpenCode (`config/opencode/opencode.json`):

| Rule                                                                                        | Copilot mechanism                                       |
| ------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| `gh pr merge`, `gh pr review --approve`, `gh repo delete` blocked; pushes limited (`git-guard.sh`) | `agent-guard` hook → `deny`                             |
| `gh auth token`, `git credential`, `kubectl get secret`                                     | `agent-guard` hook → `deny`                             |
| `kubectl` read-only (mutating verbs blocked)                                                | `agent-guard` hook → `deny`; read verbs auto-approved   |
| `terraform apply/destroy`, `gh api`, `gh auth status`, `kubectl config view`                | `agent-guard` hook → `ask`                              |
| Secrets never read/written (`.env.example` allowed)                                         | `agent-guard` hook → `deny` + edits never auto-approved |

The command checks and the secret paths between the `# >>>` / `# <<<` markers
of `agent-guard.sh` are generated from `config/agents/guardrails.json`: add a
rule there and run `scripts/gen-guardrails.sh --write` (see
[Claude Code](./claude-code.md)). A group marked `flagsBeforeVerb` also
matches options before the verb (`kubectl -n x delete`,
`terraform -chdir=infra apply`). The git checks, which run the shared
`git-guard.sh` (linked next to `agent-guard.sh`, see [Claude Code](./claude-code.md)),
and the Secret reads stay hand-written.

Secrets = `.env`, `.env.*`, `*.env`, `*.pem`, `*.key`, everything under
`~/.ssh` except `*.pub` / `config` / `config.d/` / `known_hosts`, `~/.aws`,
`~/.gnupg`, `~/.kube/config`, `~/.config/dotfiles/env.local.sh`, `~/.netrc`,
`~/.npmrc`, `~/.claude/.credentials.json`.

Terminal auto-approval never covers universal prefixes (`command`, `npx`,
`bunx`, bare `docker` or `go`), and edits to the guardrail and live config
folders (`config/claude`, `config/copilot`, `config/vscode`, `config/shell`, …)
always ask, since Copilot has no sandbox.

| File                                    | Installed to                        | Method  |
| --------------------------------------- | ----------------------------------- | ------- |
| `config/copilot/hooks/agent-guard.json` | `~/.copilot/hooks/agent-guard.json` | symlink |
| `config/copilot/hooks/agent-guard.sh`   | `~/.copilot/hooks/agent-guard.sh`   | symlink |
| `config/copilot/hooks/rtk-rewrite.json` | `~/.copilot/hooks/rtk-rewrite.json` | symlink |
| `config/copilot/hooks/rtk-rewrite.sh`   | `~/.copilot/hooks/rtk-rewrite.sh`   | symlink |

Copilot has no OS sandbox and its tool names differ from Claude Code's, so the
hook is tool-agnostic: it inspects `tool_input.command` and every path-like
argument. It needs `jq` and fails closed without it. Hooks are enabled by
`chat.useHooks`. Keep the three configs in sync when changing a rule.

### rtk rewrite

The `rtk-rewrite` hook runs `rtk hook copilot`, which rewrites a shell command
for token-optimized output (`git status` → `rtk git status`, `cat f` →
`rtk read f`). It is the same file `rtk init -g --copilot` would install, with
two changes:

- **No approval.** `rtk hook copilot` approves every command it rewrites
  (`permissionDecision: "allow"`). The wrapper drops that decision, so a
  rewritten command still goes through VS Code's confirmation, and
  `agent-guard` still matches it: its patterns accept the `rtk` prefix
  (`rtk gh pr merge`, `rtk read .env`).
- **No instructions file.** `rtk init` would append to
  `~/.copilot/copilot-instructions.md`, which is a link to the shared
  `config/agents/AGENTS.md`. The hook works without it.

The wrapper fails open: without `rtk` or `jq`, or when `rtk` fails, it makes
no decision and the command runs as typed. The Copilot CLI cannot rewrite a
command, so there `rtk` denies it with an `rtk …` suggestion and the agent
runs it again.

## Extensions

| Extension                                     | Category       |
| --------------------------------------------- | -------------- |
| `mechatroner.rainbow-csv`                     | CSV            |
| `ms-vscode-remote.remote-containers`          | Remote         |
| `coder.coder-remote`                          | Remote         |
| `ms-vsliveshare.vsliveshare`                  | Collaboration  |
| `oderwat.indent-rainbow`                      | General        |
| `pflannery.vscode-versionlens`                | General        |
| `wmaurer.change-case`                         | General        |
| `rangav.vscode-thunder-client`                | API            |
| `gruntfuggly.todo-tree`                       | General        |
| `github.vscode-github-actions`                | GitHub Actions |
| `GitHub.vscode-pull-request-github`           | Git            |
| `vivaxy.vscode-conventional-commits`          | Git            |
| `ms-kubernetes-tools.vscode-kubernetes-tools` | Kubernetes     |
| `shd101wyy.markdown-preview-enhanced`         | Markdown       |
| `yzhang.markdown-all-in-one`                  | Markdown       |
| `tomoki1207.pdf`                              | PDF            |
| `prisma.prisma`                               | ORM            |
| `GitHub.github-vscode-theme`                  | Theme          |
| `pkief.material-icon-theme`                   | Theme          |

## MCP servers

| Server     | Type  | Description                                                 |
| ---------- | ----- | ----------------------------------------------------------- |
| `context7` | HTTP  | Context7 documentation API (`https://mcp.context7.com/mcp`) |

The `CONTEXT7_API_KEY` header comes from the `context7-api-key` input (`password: true`):
VS Code prompts for it once and keeps it in its secret storage, so it is never
exported to the shell environment.
