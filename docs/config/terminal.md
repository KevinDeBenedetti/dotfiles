---
title: Terminal
---

# Terminal

Profiles of the macOS Terminal.app: Catppuccin colours and JetBrains Mono Nerd
Font. [iTerm2](./iterm2.md) has a profile with the same colours and font.

## Installation

The `base` profile of `os/macos/setup-base.sh` installs the font, as a cask:

| Cask                            | Purpose                                    |
| ------------------------------- | ------------------------------------------ |
| `font-jetbrains-mono-nerd-font` | JetBrains Mono with the Nerd Font icon set |

## Profiles

| Source                                      | Profile            |
| ------------------------------------------- | ------------------ |
| `config/terminal/catppuccin-latte.terminal` | `Catppuccin Latte` |
| `config/terminal/catppuccin-mocha.terminal` | `Catppuccin Mocha` |

Terminal.app keeps its profiles in its own preferences (`com.apple.Terminal`),
so they are imported, not linked. The `-d` step of `os/macos/init.sh` calls
`install_terminal_profiles` (`os/helpers/terminal.sh`):

- the preferences are exported (`defaults export`), each profile
  Terminal.app does not have yet is merged into them with PlistBuddy, and they
  are imported back (`defaults import`);
- `Catppuccin Mocha` becomes the default and the startup profile
  (`Default Window Settings` and `Startup Window Settings`).

Opening a `.terminal` file is no import: Terminal.app opens a window with the
profile and does not keep it.

::: warning
Terminal.app writes its preferences back when it quits, over anything written
meanwhile. While it runs, the step installs nothing and prints the command to
run once it is quit (cmd+Q), from another terminal such as VS Code's:

```sh
bash os/helpers/terminal.sh "$PWD/config"
```

:::

A profile Terminal.app already has is left as is, with the settings changed in
it. To take a regenerated one, delete it in Terminal > Settings > Profiles,
then run the step again.

::: tip
Terminal.app cannot follow the macOS light and dark appearance by itself: pick
`Catppuccin Latte` in Terminal > Settings > Profiles (Default) for a light
terminal. The [iTerm2](./iterm2.md) profile follows it.
:::

## Settings

| Setting        | Value                                                    |
| -------------- | -------------------------------------------------------- |
| Font           | `JetBrainsMonoNFM-Regular`, 14 pt                        |
| Colours        | The 16 ANSI colours, text and background of the flavour  |
| Bold text      | The text colour                                          |
| Cursor colour  | Rosewater                                                |
| Selection      | Surface 2 (ANSI bright black)                            |

The font is the Mono variant of the Nerd Font, whose icons are one cell wide
like its letters. The colours are stored in sRGB, so they are Catppuccin's hex
values exactly.

Two settings stay manual, once, in Terminal > Settings > Profiles, on each
profile:

- Text > Cursor: Vertical Bar;
- Keyboard > Use Option as Meta Key, for the `Alt` shortcuts of the shell and
  of fzf.

## Regenerate

Each colour and the font of a profile are archived AppKit objects, which only
AppKit writes: `scripts/gen-terminal-profiles.swift` holds the palettes and
writes both files. After an edit there:

```sh
swift scripts/gen-terminal-profiles.swift
```

It reads every colour and the font back from the files it wrote and fails on
a difference. Commit the rewritten `.terminal` files with it.
