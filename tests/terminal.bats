#!/usr/bin/env bats

# Tests for os/helpers/terminal.sh: the Terminal.app profiles of
# config/terminal/ are merged into Terminal.app's preferences and one is made
# the default. PlistBuddy runs for real (macOS only); `defaults` and `pgrep`
# are stubs on PATH: `defaults export` writes the preferences Terminal.app
# "has" (PREFS), `defaults import` keeps what it was given (IMPORTED), and
# `pgrep` says whether Terminal.app runs (TERMINAL_RUNS).

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  CONFIG_DIR="$REPO_ROOT/config"
  PLISTBUDDY=/usr/libexec/PlistBuddy

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'
  load 'test_helper/bats-file/load'

  export TMPDIR="$BATS_TEST_TMPDIR"
  export PREFS="$BATS_TEST_TMPDIR/prefs.plist"
  export IMPORTED="$BATS_TEST_TMPDIR/imported.plist"
  export LOG="$BATS_TEST_TMPDIR/calls.log"
  export TERMINAL_RUNS=0
  : > "$LOG"

  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/defaults" <<'EOF'
#!/bin/bash
echo "defaults $*" >> "$LOG"
case "$1" in
  export) [ -f "$PREFS" ] || exit 1; cp "$PREFS" "$3" ;;
  import) cp "$3" "$IMPORTED" ;;
esac
EOF
  cat > "$BATS_TEST_TMPDIR/bin/pgrep" <<'EOF'
#!/bin/bash
echo "pgrep $*" >> "$LOG"
[ "$TERMINAL_RUNS" = 1 ]
EOF
  cat > "$BATS_TEST_TMPDIR/bin/open" <<'EOF'
#!/bin/bash
echo "open $*" >> "$LOG"
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin"/*
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"

  # Terminal.app's own preferences: one profile of its own, and other keys.
  cat > "$PREFS" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Default Window Settings</key><string>Clear Dark</string>
  <key>Startup Window Settings</key><string>Clear Dark</string>
  <key>SecureKeyboardEntry</key><false/>
  <key>Window Settings</key>
  <dict>
    <key>Clear Dark</key>
    <dict><key>name</key><string>Clear Dark</string></dict>
  </dict>
</dict>
</plist>
EOF
}

# profile_name <file>: the `name` of a .terminal profile.
profile_name() {
  awk '/<key>name<\/key>/ { getline; gsub(/^[ \t]*<string>|<\/string>[ \t]*$/, ""); print; exit }' "$1"
}

# imported <entry>: an entry of the imported preferences (PlistBuddy syntax).
imported() { "$PLISTBUDDY" -c "Print ':$1'" "$IMPORTED"; }

run_install() {
  run bash -c "source '$REPO_ROOT/os/helpers/terminal.sh' && install_terminal_profiles '$CONFIG_DIR'"
}

@test "install_terminal_profiles merges every profile of config/terminal into Terminal.app's preferences" {
  [ -x "$PLISTBUDDY" ] || skip "PlistBuddy is macOS-only"
  run_install
  assert_success
  assert_file_exists "$IMPORTED"
  run imported "Window Settings:Catppuccin Mocha:name"
  assert_output "Catppuccin Mocha"
  run imported "Window Settings:Catppuccin Latte:name"
  assert_output "Catppuccin Latte"
  # The whole profile, its archived colours and font included.
  "$PLISTBUDDY" -x -c "Print ':Window Settings:Catppuccin Mocha'" "$IMPORTED" > "$BATS_TEST_TMPDIR/mocha.xml"
  plutil -convert xml1 -o "$BATS_TEST_TMPDIR/want.xml" "$CONFIG_DIR/terminal/catppuccin-mocha.terminal"
  plutil -convert xml1 -o "$BATS_TEST_TMPDIR/got.xml" "$BATS_TEST_TMPDIR/mocha.xml"
  run diff "$BATS_TEST_TMPDIR/want.xml" "$BATS_TEST_TMPDIR/got.xml"
  assert_success
}

@test "install_terminal_profiles makes Catppuccin Mocha the default and startup profile" {
  [ -x "$PLISTBUDDY" ] || skip "PlistBuddy is macOS-only"
  run_install
  assert_success
  run imported "Default Window Settings"
  assert_output "Catppuccin Mocha"
  run imported "Startup Window Settings"
  assert_output "Catppuccin Mocha"
}

@test "install_terminal_profiles keeps Terminal.app's other profiles and settings" {
  [ -x "$PLISTBUDDY" ] || skip "PlistBuddy is macOS-only"
  run_install
  assert_success
  run imported "Window Settings:Clear Dark:name"
  assert_output "Clear Dark"
  run imported "SecureKeyboardEntry"
  assert_output "false"
}

@test "a profile Terminal.app already has is left as is" {
  # Its manual settings (cursor, Option as Meta) survive a re-run.
  [ -x "$PLISTBUDDY" ] || skip "PlistBuddy is macOS-only"
  "$PLISTBUDDY" -c "Add ':Window Settings:Catppuccin Mocha' dict" \
    -c "Add ':Window Settings:Catppuccin Mocha:name' string 'Catppuccin Mocha'" \
    -c "Add ':Window Settings:Catppuccin Mocha:CursorType' integer 2" "$PREFS"
  run_install
  assert_success
  run imported "Window Settings:Catppuccin Mocha:CursorType"
  assert_output "2"
  run imported "Window Settings:Catppuccin Latte:name"
  assert_output "Catppuccin Latte"
}

@test "Terminal.app with no preferences yet gets the profiles too" {
  [ -x "$PLISTBUDDY" ] || skip "PlistBuddy is macOS-only"
  rm "$PREFS"
  run_install
  assert_success
  run imported "Window Settings:Catppuccin Mocha:name"
  assert_output "Catppuccin Mocha"
  run imported "Default Window Settings"
  assert_output "Catppuccin Mocha"
}

@test "while Terminal.app runs nothing is imported, and the command to run once it is quit is printed" {
  # Terminal.app writes its preferences back when it quits: an import made
  # meanwhile would be lost.
  TERMINAL_RUNS=1
  run_install
  assert_success
  assert_output --partial "bash $REPO_ROOT/os/helpers/terminal.sh $CONFIG_DIR"
  assert_file_not_exists "$IMPORTED"
  run grep -E '^defaults (import|write)|^open ' "$LOG"
  assert_failure
}

@test "os/helpers/terminal.sh run on its own installs the profiles of the config dir it is given" {
  [ -x "$PLISTBUDDY" ] || skip "PlistBuddy is macOS-only"
  run bash "$REPO_ROOT/os/helpers/terminal.sh" "$CONFIG_DIR"
  assert_success
  run imported "Default Window Settings"
  assert_output "Catppuccin Mocha"
}

@test "the default profile is the name of a profile of config/terminal" {
  # Terminal.app falls back to its own default for a name it does not have.
  source "$REPO_ROOT/os/helpers/terminal.sh"
  local f names=""
  for f in "$CONFIG_DIR"/terminal/*.terminal; do names+="$(profile_name "$f")"$'\n'; done
  run grep -Fx "$TERMINAL_DEFAULT_PROFILE" <<< "$names"
  assert_success
}

@test "os/macos/init.sh imports the profiles at the link dotfiles step, os/debian/init.sh does not" {
  run sed -n '/^if \[\[ "\$COPY_DOTFILES" = "true" \]\]; then/,/^fi/p' "$REPO_ROOT/os/macos/init.sh"
  assert_line --partial 'install_terminal_profiles "$CONFIG_DIR"'
  run grep -n 'terminal.sh\|install_terminal_profiles' "$REPO_ROOT/os/debian/init.sh"
  assert_failure
}
