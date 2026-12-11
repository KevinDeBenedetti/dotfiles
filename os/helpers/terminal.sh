#!/usr/bin/env bash
# Terminal.app profiles (macOS only). Sourced by os/macos/init.sh at the
# "link dotfiles" step; run on its own as
#   bash os/helpers/terminal.sh <config dir>
#
# Terminal.app keeps its profiles inside its own preferences
# (com.apple.Terminal), not in a file it reads: a profile cannot be symlinked
# like the other configs. Opening a .terminal file does not save it either: it
# only opens a window with it. The profiles are merged into an export of the
# preferences, which is imported back. Terminal.app must not run meanwhile: it
# writes its preferences back when it quits, over the import. Regenerate the
# profiles with scripts/gen-terminal-profiles.swift.

# The profile new windows and Terminal.app's first window open with: the
# `name` of one of config/terminal/*.terminal.
TERMINAL_DEFAULT_PROFILE="Catppuccin Mocha"

# terminal_profile_name <file>: the `name` of a .terminal profile.
terminal_profile_name() {
  awk '/<key>name<\/key>/ { getline; gsub(/^[ \t]*<string>|<\/string>[ \t]*$/, ""); print; exit }' "$1"
}

# plist_set_string <plist> <key> <value>: set a top-level string key.
plist_set_string() {
  /usr/libexec/PlistBuddy -c "Set ':$2' '$3'" "$1" 2>/dev/null \
    || /usr/libexec/PlistBuddy -c "Add ':$2' string '$3'" "$1"
}

# install_terminal_profiles <config dir>: add the profiles Terminal.app does
# not have yet, then make $TERMINAL_DEFAULT_PROFILE the default one. A profile
# it has is left as is, with the settings changed in it: to take a
# regenerated one, delete it in Terminal > Settings > Profiles first. While
# Terminal.app runs, only the command to run once it is quit is printed.
install_terminal_profiles() {
  local config_dir="$1" helper tmp prefs profile name
  helper="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
  if pgrep -xq Terminal; then
    printf '[terminal] Terminal.app is running: its profiles are not installed. Quit it (cmd+Q), then run from another terminal:\n  bash %s %s\n' \
      "$helper" "$config_dir"
    return 0
  fi

  tmp=$(mktemp -d "${TMPDIR:-/tmp}/terminal-profiles.XXXXXX") || return 1
  prefs="$tmp/com.apple.Terminal.plist"
  # No preferences yet (Terminal.app never ran): start from an empty dict.
  defaults export com.apple.Terminal "$prefs" 2>/dev/null \
    || printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict/></plist>\n' > "$prefs"
  /usr/libexec/PlistBuddy -c "Print ':Window Settings'" "$prefs" >/dev/null 2>&1 \
    || /usr/libexec/PlistBuddy -c "Add ':Window Settings' dict" "$prefs"

  for profile in "$config_dir"/terminal/*.terminal; do
    [ -f "$profile" ] || continue
    name=$(terminal_profile_name "$profile")
    if /usr/libexec/PlistBuddy -c "Print ':Window Settings:$name'" "$prefs" >/dev/null 2>&1; then
      printf '[terminal] Profile "%s" already in Terminal.app — skipping.\n' "$name"
      continue
    fi
    /usr/libexec/PlistBuddy -c "Add ':Window Settings:$name' dict" \
      -c "Merge '$profile' ':Window Settings:$name'" "$prefs"
    printf '[terminal] Added profile "%s".\n' "$name"
  done
  plist_set_string "$prefs" "Default Window Settings" "$TERMINAL_DEFAULT_PROFILE"
  plist_set_string "$prefs" "Startup Window Settings" "$TERMINAL_DEFAULT_PROFILE"

  defaults import com.apple.Terminal "$prefs"
  rm -rf "$tmp"
}

# Run on its own (not sourced): install the profiles of the given config dir.
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  set -euo pipefail
  install_terminal_profiles "${1:?usage: $0 <config dir>}"
fi
