#!/usr/bin/env bash
# iTerm2 default profile (macOS only). Sourced by os/macos/init.sh at the
# "link dotfiles" step; run on its own as
#   bash os/helpers/iterm2.sh <config dir>
#
# The profile itself is a Dynamic Profile, a file iTerm2 reads from its
# DynamicProfiles folder: os/helpers/links.sh links it there. Which profile is
# the default is one of iTerm2's own preferences (com.googlecode.iterm2), the
# GUID of that profile: it is written here. At startup iTerm2 looks the GUID
# up again once its dynamic profiles are loaded, so it need not have run yet.
# Without the link (a Mac without iTerm2) nothing is written.
# iTerm2 reads that preference when it starts only: it is written while
# iTerm2 is quit.

# The profile new windows open with: a file of config/iterm2/.
ITERM2_DEFAULT_PROFILE="catppuccin.json"

# iterm2_profile_guid <file>: the `Guid` of the profile of a Dynamic Profile
# file.
iterm2_profile_guid() {
  sed -n 's/.*"Guid"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" | head -n 1
}

# install_iterm2_default_profile <config dir>: make $ITERM2_DEFAULT_PROFILE
# iTerm2's default profile, when it is linked into iTerm2's DynamicProfiles
# folder. While iTerm2 runs, only the command to run once it is quit is
# printed.
install_iterm2_default_profile() {
  local config_dir="$1" helper guid
  if [ ! -L "$HOME/Library/Application Support/iTerm2/DynamicProfiles/$ITERM2_DEFAULT_PROFILE" ]; then
    printf '[iterm2] %s is not linked into iTerm2: its default profile is not set.\n' "$ITERM2_DEFAULT_PROFILE"
    return 0
  fi
  helper="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
  if pgrep -xq iTerm2; then
    printf '[iterm2] iTerm2 is running: its default profile is not set. Quit it (cmd+Q), then run from another terminal:\n  bash %q %q\n' \
      "$helper" "$config_dir"
    return 0
  fi

  guid=$(iterm2_profile_guid "$config_dir/iterm2/$ITERM2_DEFAULT_PROFILE")
  if [ -z "$guid" ]; then
    printf '[iterm2] No Guid in %s: the default profile is not set.\n' \
      "$config_dir/iterm2/$ITERM2_DEFAULT_PROFILE" >&2
    return 1
  fi
  defaults write com.googlecode.iterm2 "Default Bookmark Guid" -string "$guid"
  printf '[iterm2] Default profile set to %s.\n' "$ITERM2_DEFAULT_PROFILE"
}

# Run on its own (not sourced): set the default profile from the given config dir.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  set -euo pipefail
  install_iterm2_default_profile "${1:?usage: $0 <config dir>}"
fi
