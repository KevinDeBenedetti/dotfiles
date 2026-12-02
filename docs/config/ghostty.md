---
title: Ghostty
---

# Ghostty

Configuration of the [Ghostty](https://ghostty.org) terminal.

## Installation

The `base` profile of `os/macos/setup-base.sh` installs two casks:

| Cask                            | Purpose                                     |
| ------------------------------- | ------------------------------------------- |
| `ghostty`                       | The terminal                                |
| `font-jetbrains-mono-nerd-font` | JetBrains Mono with the Nerd Font icon set  |

## Location

| Source                          | Target                             |
| ------------------------------- | ---------------------------------- |
| `config/ghostty/config.ghostty` | `~/.config/ghostty/config.ghostty` |

The link is made on macOS and Debian alike: Ghostty reads the same XDG path on
both.

## Settings

| Key                       | Value                                              |
| ------------------------- | -------------------------------------------------- |
| `font-family`             | `JetBrainsMono Nerd Font`                          |
| `font-size`               | `14`                                               |
| `theme`                   | `light:Catppuccin Latte,dark:Catppuccin Mocha`     |
| `window-padding-x` / `-y` | `12` / `10`                                        |
| `macos-titlebar-style`    | `tabs`                                             |
| `cursor-style`            | `bar`                                              |
| `mouse-hide-while-typing` | `true`                                             |
| `copy-on-select`          | `clipboard`                                        |

The `light:…,dark:…` form of `theme` follows the macOS appearance.

## Usage

```sh
ghostty +list-themes      # browse the bundled themes, with a preview
ghostty +validate-config  # check the linked config
```

Reload a running Ghostty with `cmd+shift+,` after an edit.
