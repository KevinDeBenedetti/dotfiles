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
bash <(curl -fsSL https://raw.githubusercontent.com/KevinDeBenedetti/dotfiles/v0.25.2/os/macos/init.sh) -a
```
<!-- x-release-please-end -->

### Debian

<!-- x-release-please-start-version -->
```sh
bash <(curl -fsSL https://raw.githubusercontent.com/KevinDeBenedetti/dotfiles/v0.25.2/os/debian/init.sh) -a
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
  `actions/checkout` in `macos.yml`;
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

### Pinned SHA-256 sums

A version or commit bump alone makes the install refuse the new download: the
SHA-256 pinned next to it no longer matches. The sums are refreshed by hand on
the pull request of each checksum-pinned tool, as its note says:
`scripts/update-sums.sh` reads them from the release assets' digests (and from
the Homebrew installer script itself) and rewrites the pins.

```sh
gh pr checkout <number>   # Renovate's renovate/ branch
scripts/update-sums.sh    # prints each sum it changed; nothing when all match
git commit -am "chore(deps): update the pinned SHA-256 sums"
git push
```

When the script prints nothing, the sums already match: there is nothing to
commit. Otherwise commit them as a new commit, never amend Renovate's, then
merge once the checks pass. Do not apply the rebase label afterwards: Renovate
then regenerates its commit, even on a modified branch, and drops the sums.
Renovate stops updating a branch someone else pushed to
([Updating and rebasing branches](https://docs.renovatebot.com/updating-rebasing/)):
a newer release of the same tool waits until this pull request is merged or
closed.
