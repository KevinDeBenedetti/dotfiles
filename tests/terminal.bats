#!/usr/bin/env bats

# Tests for os/helpers/terminal.sh: the Terminal.app profiles of
# config/terminal/ are imported and one is made the default. The functions run
# for real, with `open` and `defaults` stubbed: they log their arguments, and
# `defaults read` answers with the profiles Terminal.app already has.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  CONFIG_DIR="$REPO_ROOT/config"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  export LOG="$BATS_TEST_TMPDIR/calls.log"
  export KNOWN_PROFILES=""
  export OPEN_STATUS=0
  : > "$LOG"

  open() { echo "open $*" >> "$LOG"; return "$OPEN_STATUS"; }
  defaults() {
    echo "defaults $*" >> "$LOG"
    if [ "$1" = read ]; then printf '{\n%s}\n' "$KNOWN_PROFILES"; fi
  }
  source "$REPO_ROOT/os/helpers/terminal.sh"
}

# profile_name <file>: the `name` of a .terminal profile.
profile_name() {
  awk '/<key>name<\/key>/ { getline; gsub(/^[ \t]*<string>|<\/string>[ \t]*$/, ""); print; exit }' "$1"
}

@test "install_terminal_profiles imports every profile of config/terminal" {
  run install_terminal_profiles "$CONFIG_DIR"
  assert_success
  run grep -c '^open -g ' "$LOG"
  assert_output "2"
  run grep -F "open -g $CONFIG_DIR/terminal/catppuccin-mocha.terminal" "$LOG"
  assert_success
  run grep -F "open -g $CONFIG_DIR/terminal/catppuccin-latte.terminal" "$LOG"
  assert_success
}

@test "install_terminal_profiles makes Catppuccin Mocha the default and startup profile" {
  run install_terminal_profiles "$CONFIG_DIR"
  assert_success
  run grep -Fx 'defaults write com.apple.Terminal Default Window Settings -string Catppuccin Mocha' "$LOG"
  assert_success
  run grep -Fx 'defaults write com.apple.Terminal Startup Window Settings -string Catppuccin Mocha' "$LOG"
  assert_success
}

@test "the default profile is the name of a profile of config/terminal" {
  # Terminal.app falls back to its own default for a name it does not have.
  local f names=""
  for f in "$CONFIG_DIR"/terminal/*.terminal; do names+="$(profile_name "$f")"$'\n'; done
  run grep -Fx "$TERMINAL_DEFAULT_PROFILE" <<< "$names"
  assert_success
}

@test "a profile Terminal.app already has is not imported again" {
  # Each import opens a window: a re-run of the install opens none for them.
  KNOWN_PROFILES='    "Catppuccin Mocha" =     {
        name = "Catppuccin Mocha";
    };
'
  run install_terminal_profiles "$CONFIG_DIR"
  assert_success
  run grep -c '^open -g ' "$LOG"
  assert_output "1"
  run grep -F "catppuccin-mocha.terminal" "$LOG"
  assert_failure
}

@test "a failed import warns and the install carries on" {
  # The macOS CI runner has no logged-in Terminal.app to import into.
  OPEN_STATUS=1
  run install_terminal_profiles "$CONFIG_DIR"
  assert_success
  assert_output --partial "[terminal]"
  run grep -c '^defaults write ' "$LOG"
  assert_output "2"
}

@test "os/macos/init.sh imports the profiles at the link dotfiles step, os/debian/init.sh does not" {
  run sed -n '/^if \[\[ "\$COPY_DOTFILES" = "true" \]\]; then/,/^fi/p' "$REPO_ROOT/os/macos/init.sh"
  assert_line --partial 'install_terminal_profiles "$CONFIG_DIR"'
  run grep -n 'terminal.sh\|install_terminal_profiles' "$REPO_ROOT/os/debian/init.sh"
  assert_failure
}
