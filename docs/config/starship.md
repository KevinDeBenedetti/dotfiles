---
title: Starship
---

# Starship

The [Starship](https://starship.rs) prompt: the layout of the
[Oh My Zsh theme](./oh-my-zsh.md), plus the current kube context.

## Installation

The `base` profile of `os/macos/setup-base.sh` installs the `starship`
formula. `.zshrc` starts it after Oh My Zsh, only when it is on `PATH`:

```zsh
(( $+commands[starship] )) && eval "$(starship init zsh)"
```

Without it (Debian, or a Mac before the `base` profile) the Oh My Zsh theme
stays the prompt.

## Location

| Source                          | Target                    |
| ------------------------------- | ------------------------- |
| `config/starship/starship.toml` | `~/.config/starship.toml` |

## Prompt layout

```text
<dir> (<branch>) [<git status>] ☸ <context> (<namespace>) <duration> ❯        HH:MM
```

| Module         | Shows                                                            |
| -------------- | ---------------------------------------------------------------- |
| `directory`    | The last three directories, from the repository root (bold cyan) |
| `git_branch`   | The branch, in parentheses (bold blue)                           |
| `git_status`   | Starship's status symbols, such as `!` modified, `?` untracked   |
| `kubernetes`   | The current context and its namespace (bold purple)              |
| `cmd_duration` | How long the last command took, from 2 seconds (yellow)          |
| `character`    | `❯`: green, red after a command that failed                      |
| `time`         | The time `HH:MM`, on the right (grey)                            |

The `kubernetes` module is on in every directory, not only in one holding
manifests: `kubectl` acts on the current context wherever it runs. It reads
the context from `KUBECONFIG`, or `~/.kube/config`.

::: warning
A context whose name holds `prod` is shown in bold red
(`[[kubernetes.contexts]]`, `context_pattern = ".*prod.*"`). A production
cluster named otherwise needs its own pattern there.
:::

## Usage

```sh
starship explain        # what each part of the current prompt is
starship print-config   # the config as starship reads it, warnings included
```

`tests/starship.bats` runs the config through the real binary, with a
throwaway kubeconfig; it skips where `starship` is not installed.
