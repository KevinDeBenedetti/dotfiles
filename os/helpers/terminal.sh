#!/usr/bin/env bash
# Terminal.app profiles (macOS only). Sourced by os/macos/init.sh at the
# "link dotfiles" step.
#
# Terminal.app keeps its profiles inside its own preferences
# (com.apple.Terminal), not in a file it reads: a profile cannot be symlinked
# like the other configs. Each profile of config/terminal/ is imported the way
# Finder does it, by opening the .terminal file, which also opens a window
# with it. Regenerate the profiles with scripts/gen-terminal-profiles.swift.

# The profile new windows and Terminal.app's first window open with: the
# `name` of one of config/terminal/*.terminal.
TERMINAL_DEFAULT_PROFILE="Catppuccin Mocha"

# terminal_profile_name <file>: the `name` of a .terminal profile.
terminal_profile_name() {
  awk '/<key>name<\/key>/ { getline; gsub(/^[ \t]*<string>|<\/string>[ \t]*$/, ""); print; exit }' "$1"
}

# terminal_has_profile <name>: whether Terminal.app already has the profile.
terminal_has_profile() {
  local known
  known=$(defaults read com.apple.Terminal "Window Settings" 2>/dev/null) || return 1
  grep -qF -e "    \"$1\" = " -e "    $1 = " <<< "$known"
}

# install_terminal_profiles <config dir>: import the profiles Terminal.app does
# not have yet, then make $TERMINAL_DEFAULT_PROFILE the default one. A profile
# it has is left as is: to take a regenerated one, delete it in Terminal >
# Settings > Profiles first. A failed import only warns.
install_terminal_profiles() {
  local config_dir="$1" profile name
  for profile in "$config_dir"/terminal/*.terminal; do
    [ -f "$profile" ] || continue
    name=$(terminal_profile_name "$profile")
    if terminal_has_profile "$name"; then
      printf '[terminal] Profile "%s" already in Terminal.app — skipping.\n' "$name"
      continue
    fi
    open -g "$profile" \
      || printf '[terminal] Could not import %s (non-fatal): open it from Finder.\n' "$profile"
  done
  defaults write com.apple.Terminal "Default Window Settings" -string "$TERMINAL_DEFAULT_PROFILE"
  defaults write com.apple.Terminal "Startup Window Settings" -string "$TERMINAL_DEFAULT_PROFILE"
}
