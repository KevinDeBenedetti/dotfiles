---
title: Shell
---

# Shell

Shell environment variables and utility functions sourced by `.zshrc`.

## Location

| File                           | Symlinked to                         | Description                                          |
| ------------------------------ | ------------------------------------ | ---------------------------------------------------- |
| `config/shell/env.sh`          | `~/.config/dotfiles/env.sh`          | Environment variables                                |
| `config/shell/functions.sh`    | `~/.config/dotfiles/functions.sh`    | Utility functions                                    |
| `config/shell/worktree-env.sh` | `~/.config/dotfiles/worktree-env.sh` | Links env files into a worktree (`wt env`, the hook) |

## env.sh

Defines environment variables for optional integrations. Machine-specific values
go in `~/.config/dotfiles/env.local.sh`, which is not tracked by git.

| Variable          | Set when                                        | Purpose                                                                                          |
| ----------------- | ----------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `OPENCODE_CONFIG` | `~/.config/opencode/opencode.local.json` exists | Loads the untracked OpenCode provider override on top of the tracked `opencode.json` (Anthropic) |

::: warning
Do not export API keys or tokens from `env.local.sh`: every process started from
the shell inherits them, AI agents included, which bypasses their file-level
secret rules. Give each secret only to the tool that needs it (for example, VS
Code prompts for the Context7 key, see [VS Code](./vscode.md)). OpenCode keeps
its Anthropic key in its own store (`/connect`): an exported `ANTHROPIC_API_KEY`
would also switch Claude Code to API billing, `claude -p` (used by `ai commit`)
included.
:::

## functions.sh

Color constants and utility functions available in every interactive shell session.

### Color constants

| Variable       | Color  |
| -------------- | ------ |
| `COLOR_OFF`    | Reset  |
| `COLOR_BLUE`   | Blue   |
| `COLOR_RED`    | Red    |
| `COLOR_GREEN`  | Green  |
| `COLOR_YELLOW` | Yellow |

### Functions

#### `lsfn`

List all available utility functions with their help text.

```sh
lsfn
```

#### `b64d`

Decode a base64 string.

```sh
b64d <string>
```

#### `b64e`

Encode a string to base64.

```sh
b64e <string>
```

#### `brewsuggest`

List a curated set of Homebrew CLI tools, marking those already installed (✓)
and missing (○), then print the `brew install` command for the missing ones.
Needs Homebrew.

```sh
brewsuggest
```

#### `browser`

Launch the [browsh](https://www.brow.sh) terminal web browser via Docker.

```sh
browser               # open browser
browser -- <url>      # open on a specific URL
```

#### `cheat_glow`

Render a [cheat](https://github.com/cheat/cheat) sheet through [glow](https://github.com/charmbracelet/glow) for better readability.

```sh
cheat_glow <sheet>
# Aliased as: cs <sheet>
```

#### `check_cert`

Print TLS certificate details for a domain.

```sh
check_cert <url>
```

#### `cleanmac`

Reclaim disk space on macOS. A dry run by default: it shows what each target
would free and deletes nothing until given `--yes`.

```sh
cleanmac                 # dry run: reclaimable space per target
cleanmac --yes           # clean every target
cleanmac --yes caches    # clean only the given target(s)
```

| Target   | Cleans                                                     |
| -------- | ---------------------------------------------------------- |
| `caches` | User cache files (`~/Library/Caches`)                      |
| `logs`   | User log files (`~/Library/Logs`)                          |
| `trash`  | ⚠️ Empties the Trash (`~/.Trash`)                          |
| `brew`   | Homebrew cache and outdated versions                       |
| `dns`    | Flushes the DNS resolver cache, purges stale VPN resolvers |

#### `dks`

Decode all values of a Kubernetes secret (base64 → plaintext).

```sh
dks <secret-name> [namespace]
```

#### `kbp`

Kill the process listening on a given port.

```sh
kbp <port>
```

#### `randompass`

Generate a random password containing uppercase, lowercase, digits, and special characters.

```sh
randompass [length]   # default length: 24
```

#### `timestampd`

Convert a Unix timestamp to a human-readable date.

```sh
timestampd <timestamp>
```

#### `timestampe`

Convert a human-readable date to a Unix timestamp.

```sh
timestampe <date>     # format: YYYY-mm-ddTHH:MM:ss  or  YYYY-mm-dd
```

#### `vpn`

Manage WireGuard VPN tunnels through `wg-quick`. Shortcut aliases `vup`, `vdown` and `vpns` map to the `up`, `down` and `status` subcommands.

```sh
vpn up <tunnel>       # bring a tunnel up   (sudo wg-quick up)
vpn down <tunnel>     # bring a tunnel down (sudo wg-quick down)
vpn status [tunnel]   # show active tunnels (sudo wg show)
vpn list              # list available tunnel configs
```

#### `wt`

Manage the worktrees of the current repository, from its main checkout or any
of its worktrees. `claude --worktree <name>` creates them under
`.claude/worktrees/<name>/`, on a `worktree-<name>` branch, from `origin/HEAD`.

```sh
wt env [<file>...]   # link the main checkout's env files into this worktree
wt base [<branch>]   # show, or set, the branch new worktrees start from
wt base --reset      # point origin/HEAD back at the remote's default branch
wt ls                # list the worktrees (git worktree list)
wt code <name>       # open .claude/worktrees/<name> in VS Code
wt rm [-f] <name>    # remove a worktree, then its branch if merged
```

`wt env` runs `~/.config/dotfiles/worktree-env.sh`, which links each env file
of the main checkout's root into the worktree's root. The files are the ones
given, else `git config dotfiles.worktreeEnv` (space-separated, set per
repository and never versioned), else `.env .env.local`, and only those that
exist. A regular file already there, such as a `.worktreeinclude` copy, is
kept and named on every run, never overwritten. A file already linked is
skipped silently, and a run in the main checkout does nothing. The files
themselves are never read.

`wt base dev` fetches `dev` and runs `git remote set-head origin dev`, so a
repository whose work starts from `dev` gets new worktrees from it
(`worktree.baseRef` takes no branch name). `wt rm` refuses a worktree with
changes unless given `-f`, removes one with checked-out submodules (which
`git worktree remove` alone refuses) only when none has a change, a stash or
an unpushed commit, names the `git worktree unlock` command for a locked one,
and deletes its `worktree-<name>` branch with `git branch -d` only, so
unmerged work stays. The links go with the worktree; their targets stay in the
main checkout.
See [Worktrees](./worktrees.md) for the workflow around it.
