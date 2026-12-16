---
title: Getting Started
---

# Getting Started

Personal macOS and Debian dotfiles with setup scripts for fast developer environment provisioning.

## Prerequisites

| Tool                  | macOS                       | Debian / Ubuntu         |
| --------------------- | --------------------------- | ----------------------- |
| `bash`                | built-in                    | `apt install bash`      |
| `git`                 | `xcode-select --install`    | `apt install git`       |
| `curl`                | built-in                    | `apt install curl`      |
| `make`                | `xcode-select --install`    | `apt install make`      |
| `bats`                | `brew install bats-core`    | `apt install bats`      |
| `parallel` (optional) | `brew install parallel`     | `apt install parallel`  |
| Homebrew              | [brew.sh](https://brew.sh)  | —                       |
| Docker                | [Docker Desktop][docker-dl] | `apt install docker.io` |

[docker-dl]: https://www.docker.com/products/docker-desktop/

> The init scripts check for required prerequisites at startup and offer to install them automatically.

## Quick install

### macOS

<!-- x-release-please-start-version -->
```sh
bash <(curl -fsSL https://raw.githubusercontent.com/KevinDeBenedetti/dotfiles/v0.24.0/os/macos/init.sh) -a
```
<!-- x-release-please-end -->

### Debian

<!-- x-release-please-start-version -->
```sh
bash <(curl -fsSL https://raw.githubusercontent.com/KevinDeBenedetti/dotfiles/v0.24.0/os/debian/init.sh) -a
```
<!-- x-release-please-end -->

The script clones the latest release of the repository to `~/.dotfiles` (or checks that release out in an existing clone), then re-executes from there so that symlinks remain valid after reboot. Set `DOTFILES_REF` to run another tag or branch (`DOTFILES_REF=main`).

## Local install

```sh
# Clone
git clone https://github.com/KevinDeBenedetti/dotfiles.git ~/.dotfiles
cd ~/.dotfiles

# Full install (all profiles + dotfiles + completions)
./os/macos/init.sh -a        # macOS
./os/debian/init.sh -a       # Debian
```

## Flags

| Flag            | Description                                                                      |
| --------------- | -------------------------------------------------------------------------------- |
| `-a`            | Full install: all profiles + dotfiles + completions + cleanup                    |
| `-p <profiles>` | Comma-separated list of profiles (e.g. `base,python`)                            |
| `-d`            | Link dotfiles into `$HOME` only                                                  |
| `-c`            | Install zsh CLI completions                                                      |
| `-l`            | Lite mode — skip optional/heavy packages                                         |
| `-u <user>`     | Debian only: create a non-root sudo user (see [Debian](./setup/debian.md#flags)) |
| `-h`            | Print help                                                                       |

## What gets installed

- **Oh My Zsh** with custom theme and plugins
- **proto** — version manager for Node.js, Bun, and other runtimes
- **Shell config** — `.zshrc`, aliases, environment variables
- **Git config** — SSH commit signing, rebase-by-default, HTTPS auth through Git Credential Manager (see [Git](./config/git.md))
- **SSH config** — host aliases and key references
- **VS Code** — settings and extension list
- **Agent skills** — shared AI assistant skills (see [Skills](./config/skills.md)), `/next-task` to work a project's `TODO.md` (see [TODO Workflow](./config/todo-workflow.md)) `/next-issue` to work its GitHub issues and `/audit` to file a repository audit as issues (see [Issue Workflow](./config/issue-workflow.md)), `/commit` to turn changes into Conventional Commits that close their GitHub issues, and `/pr` to take a branch to an up-to-date pull request: the agent commits, pushes its own branch and opens the pull request, you review and merge (see [Git Workflow](./config/git-workflow.md))
- **AI agent guardrails** — Claude Code settings and managed policy, OpenCode permissions, Copilot guard hook (see [Claude Code](./config/claude-code.md))

## Local overrides

Three stub files are created automatically on first run with `-d`. They are **gitignored** and never committed:

| File                              | Purpose                                                          |
| --------------------------------- | ---------------------------------------------------------------- |
| `~/.zshrc.local`                  | Aliases, exports, path additions — sourced last in `.zshrc`      |
| `~/.gitconfig.local`              | Override `[user]` email, signing key — loaded via `[include]`    |
| `~/.config/dotfiles/env.local.sh` | Machine-specific env vars, no API keys — sourced after `env.sh`  |

::: warning
Do not export API keys or tokens from `env.local.sh`: every process started from
the shell inherits them, AI agents included. See [Shell](./config/shell.md).
:::

## Testing

Run the same checks as CI locally (run `make submodules` once on a fresh clone):

```sh
make ci     # ShellCheck + yamllint + Bats
make test   # Bats only
```

Run full integration tests in Docker (Debian):

```sh
make docker-test-full
```

The macOS path has no Docker image: the `macOS` workflow
(`.github/workflows/macos.yml`) runs it on a GitHub macOS runner, on every
change to `os/macos/` or `os/helpers/` and every Monday. It first checks that
every formula and cask the scripts install still exists and is neither
disabled nor deprecated (`scripts/brew-audit.sh`, also runnable on a Mac),
then runs `os/macos/init.sh -l -p base,javascript,python -d`.

See [Setup — macOS](./setup/macos.md) and [Setup — Debian](./setup/debian.md) for platform-specific details.

## Dependency updates

Renovate does not run in this repository: the scheduled workflow of
`KevinDeBenedetti/renovate-config` runs it for every repository listed in its
`global.json`, as the release GitHub App, so its pull requests are opened by
`release-please-global[bot]`.

Renovate (`renovate.json`) bumps the pinned versions on Monday mornings:

- the proto toolchain and the prek hooks;
- the GitHub Actions `uses:` pins: the `KevinDeBenedetti/github-workflows`
  reusable workflows that `ci-cd.yml` calls, with no release age, and
  `actions/checkout` and `actions/create-github-app-token` in `macos.yml` and
  `renovate-sums.yml`;
- the releases installed from a checksum-pinned download (helm, proto, k9s,
  Git Credential Manager);
- the Kubernetes apt channel kubectl is installed from, moved to each new
  minor (see [Debian Setup](./setup/debian.md#kubernetes));
- the commits the Homebrew installer, oh-my-zsh and zsh-completions are cloned
  at.

The shared preset (`KevinDeBenedetti/renovate-config`) gathers them in two
weekly pull requests: every non-major update in one, automerged once its checks
pass, and every major in one to review. The checksum-pinned releases (helm,
proto, k9s, Git Credential Manager, the Homebrew installer) keep one pull
request each, never automerged: it is not mergeable until its sums are
refreshed (below).

### Renovate sums

A version or commit bump alone makes the install refuse the new download: the
SHA-256 pinned next to it no longer matches. On each Renovate pull request (a
`renovate/` branch of this repository opened by `release-please-global[bot]`),
the `Renovate sums` workflow (`.github/workflows/renovate-sums.yml`) runs
`scripts/update-sums.sh`, which reads the sums from the release assets'
digests (and from the Homebrew installer script itself), and pushes them as a
`chore(deps)` commit. Run the script locally to check the pins:

```sh
scripts/update-sums.sh   # prints each sum it changed; nothing when all match
```

The push uses a GitHub App, so that CI runs again on the new commit:
`kevindebenedetti-sums`, with the **Contents: read and write** repository
permission, installed on this repository. Its client ID is the
`SUMS_APP_CLIENT_ID` repository variable and its private key the
`SUMS_APP_PRIVATE_KEY` secret. The CI/CD `bot-check` job allows its bot.
