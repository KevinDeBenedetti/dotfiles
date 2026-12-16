---
title: Git
---

# Git

Global Git configuration symlinked to `~/.gitconfig`.

## Location

| File                         | Symlinked to                    |
| ---------------------------- | ------------------------------- |
| `config/git/.gitconfig`      | `~/.gitconfig`                  |
| `config/git/ignore`          | `~/.config/git/ignore`          |
| `config/git/agent.gitconfig` | `~/.config/git/agent.gitconfig` |

## Global ignore

`~/.config/git/ignore` is git's default global excludes file (XDG location, no
`core.excludesfile` entry needed). It ignores files across **all** repositories:

| Pattern                          | Reason                                                   |
| -------------------------------- | -------------------------------------------------------- |
| `**/.claude/settings.local.json` | Claude Code per-project local overrides, never committed |
| `**/.claude/.cc-writes/`         | Claude Code internal state, never committed              |
| `**/.claude/worktrees/`          | Checkouts made by `claude --worktree`, never committed   |

## Key settings

### Identity

`user.useConfigOnly = true`: Git never guesses `user.name` / `user.email` from
the host. Set them in `~/.gitconfig.local` (see
[Machine-specific overrides](#machine-specific-overrides)), otherwise
`git commit` stops and asks for an identity.

### Push & pull

| Setting                  | Value    | Description                                            |
| ------------------------ | -------- | ------------------------------------------------------ |
| `push.default`           | `simple` | Push current branch to its upstream                    |
| `push.autoSetupRemote`   | `true`   | First push of a new branch sets its upstream           |
| `pull.rebase`            | `true`   | Rebase instead of merge on pull                        |
| `branch.autosetuprebase` | `always` | Auto-rebase on new tracking branches                   |
| `branch.autoSetupMerge`  | `simple` | Track a remote branch of the same name only            |
| `rebase.autoStash`       | `true`   | Stash local changes around a rebase, then reapply them |

### Signing

Commits and tags are signed with an SSH key.

| Setting                      | Value                    |
| ---------------------------- | ------------------------ |
| `commit.gpgsign`             | `true`                   |
| `tag.gpgSign`                | `true`                   |
| `gpg.format`                 | `ssh`                    |
| `gpg.ssh.allowedSignersFile` | `~/.ssh/allowed_signers` |

The signing key itself (`user.signingkey`) is not in the tracked file: set it in
`~/.gitconfig.local`, then run `scripts/allowed-signers.sh` so that
`~/.ssh/allowed_signers` pairs it with your email and `git log --show-signature`
trusts it.

#### Agents' signing key

A Claude Code session runs git in a sandbox that blocks the ssh-agent socket
and denies reading `~/.ssh/**`, so it cannot sign with your own key. It signs
with a key of its own instead, `~/.config/git/agent_signing_ed25519`: at
session start, the `agent-signing.sh` hook (see
[Claude Code](./claude-code.md#agent-signing-hook)) points the session's
`GIT_CONFIG_GLOBAL` at `~/.config/git/agent.gitconfig`
(`config/git/agent.gitconfig`). That file includes `~/.gitconfig`, then sets
`user.signingkey` to the agent key. Your own terminal keeps `user.signingkey`
from `~/.gitconfig.local`.

That key has no passphrase, since a session cannot type one. It is readable
by every command of the sandbox, and by the agents' file tools (Claude Code,
OpenCode, Copilot), since no secret pattern covers its path: register it on
GitHub as a **signing** key only, never for authentication, and revoke it
there if it leaks. Set it up once per machine, in your own terminal (the
sandbox denies writing `~/.ssh`), then run `scripts/symlink.sh` so that
`~/.config/git/agent.gitconfig` exists:

```sh
mkdir -p ~/.config/git && ssh-keygen -t ed25519 -N '' -C 'agent signing' -f ~/.config/git/agent_signing_ed25519
gh ssh-key add ~/.config/git/agent_signing_ed25519.pub --type signing --title 'Agent signing'
grep -qF "$(cut -d' ' -f2 ~/.config/git/agent_signing_ed25519.pub)" ~/.ssh/allowed_signers || printf '%s %s\n' "$(git config user.email)" "$(cat ~/.config/git/agent_signing_ed25519.pub)" >> ~/.ssh/allowed_signers
```

Without the key or the link, the hook does nothing and a session signs as
your terminal does, which fails in the sandbox. A session cannot verify a
signature either (`git log --show-signature`, `git verify-commit`): the
sandbox denies reading `~/.ssh/allowed_signers`. GitHub shows the agent's
commits as Verified once the key is registered there.

`gh ssh-key add --type signing` needs the `write:ssh_signing_key` scope:
`gh auth refresh -h github.com -s write:ssh_signing_key` adds it.

### Credentials & connection

| Setting                                        | Value             | Description                                                        |
| ---------------------------------------------- | ----------------- | ------------------------------------------------------------------ |
| `credential.helper`                            | `manager`         | Git Credential Manager handles HTTPS auth¹                         |
| `credential.https://dev.azure.com.useHttpPath` | `true`            | One credential per Azure DevOps repository path                    |
| `url.https://github.com/.insteadOf`            | `git@github.com:` | GitHub SSH remotes are rewritten to HTTPS, so GCM handles them too |
| `rerere.enabled`                               | `true`            | Remember resolved conflicts                                        |
| `color.ui`                                     | `true`            | Color terminal output                                              |

¹ Git Credential Manager (`git-credential-manager`) is installed by the `base`
profile — see [macOS](../setup/macos.md) and [Debian](../setup/debian.md). The
empty `helper =` line written before it clears any helper inherited from a
system-level config.

### Defaults

| Setting                     | Value                                   |
| --------------------------- | --------------------------------------- |
| `init.defaultBranch`        | `main`                                  |
| `status.showUntrackedFiles` | `all`                                   |
| `diff.wordRegex`            | `.`                                     |
| `diff.tool`                 | `vscode`                                |
| `difftool.vscode.cmd`       | `code --wait --diff "$LOCAL" "$REMOTE"` |

`git difftool` opens VS Code, which needs its `code` command on the `PATH`.

## Machine-specific overrides

Settings that differ per machine (identity, signing key, etc.) go in `~/.gitconfig.local`, which is not tracked by git.

```ini
# ~/.gitconfig.local
[user]
  name = Your Name
  email = you@example.com
  signingkey = ~/.ssh/id_ed25519.pub
```

This file is included at the bottom of `.gitconfig`, after every setting, so it can override any of them (git keeps the last value it reads):

```ini
[include]
  path = ~/.gitconfig.local
```

## Commit messages in this repository

The dotfiles repository checks its own commit messages: the `check-commit-msg`
hook of [`prek.toml`](https://github.com/KevinDeBenedetti/dotfiles/blob/main/prek.toml),
taken from `KevinDeBenedetti/github-workflows`, rejects a message that is not
a Conventional Commit with one of the types of the
[`commit-types` skill](https://github.com/KevinDeBenedetti/dotfiles/blob/main/config/skills/commit-types/SKILL.md),
a `refactor` one, or a header over 100 characters. It runs at the
`commit-msg` stage, which `prek install` sets up; run it again in a clone that
installed the hooks before this stage was added. Run it in the main checkout:
its linked worktrees share its `.git/hooks`, and prek refuses to install there
from a worktree.
