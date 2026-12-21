---
title: iTerm2
---

# iTerm2

The profile of [iTerm2](https://iterm2.com/): Catppuccin colours that follow
the macOS light and dark appearance, and JetBrains Mono Nerd Font. It sits
next to the [Terminal.app profiles](./terminal.md), with the same colours and
font.

## Installation

The `base` profile of `os/macos/setup-base.sh` installs both, as casks:

| Cask                            | Purpose                                    |
| ------------------------------- | ------------------------------------------ |
| `iterm2`                        | iTerm2                                     |
| `font-jetbrains-mono-nerd-font` | JetBrains Mono with the Nerd Font icon set |

## Location

| Source                          | Target                                                                 |
| ------------------------------- | ---------------------------------------------------------------------- |
| `config/iterm2/catppuccin.json` | `~/Library/Application Support/iTerm2/DynamicProfiles/catppuccin.json` |

The file is a
[Dynamic Profile](https://iterm2.com/documentation-dynamic-profiles.html):
iTerm2 loads the files of that folder, a link included, and reloads them when
they change. The `-d` step of `os/macos/init.sh` links it
(`link_shared_configs`), on a Mac where iTerm2 is installed
(`/Applications/iTerm.app` or `~/Applications/iTerm.app`), and creates the
folder when iTerm2 has not run yet. The profile shows up in
iTerm2 > Settings > Profiles as `Catppuccin`.

A regular file of that name already in the folder is moved to
`~/.local/state/dotfiles/backup/`, not backed up beside the link: iTerm2
would load the backup as a second profile.

## Default profile

Which profile new windows open with is a preference of iTerm2
(`Default Bookmark Guid` of `com.googlecode.iterm2`), not a file. The same
`-d` step calls `install_iterm2_default_profile` (`os/helpers/iterm2.sh`),
which writes the `Guid` of the profile there, once the profile is linked.

::: warning
iTerm2 reads that preference when it starts only. While it runs, the step
writes nothing and prints the command to run once it is quit (cmd+Q), from
another terminal such as Terminal.app:

```sh
bash os/helpers/iterm2.sh "$PWD/config"
```

:::

The `Guid` of the profile is its identity for iTerm2: keep it when editing
the file.

## Settings

| Setting        | Value                                                          |
| -------------- | -------------------------------------------------------------- |
| Colours        | Catppuccin Latte in light mode, Catppuccin Mocha in dark mode  |
| Font           | `JetBrainsMonoNFM-Regular`, 14 pt                              |
| Bold text      | The bold font, in the text colour                              |
| Cursor         | Vertical bar, not blinking, Rosewater                          |
| Selection      | Surface 2 (ANSI bright black), the text in the text colour     |
| Links          | Blue (ANSI blue)                                               |
| Left Option    | `Esc+`, for the `Alt` shortcuts of the shell and of fzf        |
| Right Option   | Normal: it types the characters of the keyboard layout         |
| Scrollback     | 10000 lines                                                    |
| Window         | 120 columns, 32 rows                                           |
| New session    | Opens in the directory of the previous session                 |
| Bell           | Silenced                                                       |

A setting the file does not name comes from the profile that is iTerm2's
default when the file is loaded: it can differ from one machine to another.

The colours follow the macOS appearance while iTerm2's own theme
(Settings > Appearance > General > Theme) follows it too: with a theme forced
to `Light` or `Dark`, iTerm2 uses the colours of that mode only.

## Edit

The profile is plain JSON, edited by hand. A colour is its red, green and
blue components in sRGB, each the hex value divided by 255, and is written
three times: under its own key (`Background Color`), for light mode
(`Background Color (Light)`) and for dark mode (`Background Color (Dark)`).
`tests/iterm2.bats` compares them with the palettes of
`scripts/gen-terminal-profiles.swift`, so both terminals keep the same
colours.

iTerm2 writes a change made in its settings back to a Dynamic Profile only
when the profile carries a `Rewritable` key, which this one does not: make
the change in the file.
