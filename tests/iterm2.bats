#!/usr/bin/env bats

# Tests for the iTerm2 profile (config/iterm2/catppuccin.json, a Dynamic
# Profile) and for os/helpers/iterm2.sh, which makes it iTerm2's default
# profile. It runs against a throwaway HOME where the profile is linked, as
# os/helpers/links.sh leaves it. `defaults` and `pgrep` are stubs on PATH:
# `defaults` logs its call (LOG) and `pgrep` says whether iTerm2 runs
# (ITERM2_RUNS).

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  CONFIG_DIR="$REPO_ROOT/config"
  PROFILE="$CONFIG_DIR/iterm2/catppuccin.json"
  GUID="6F2C1D3E-8A4B-4C5D-9E7F-1A2B3C4D5E6F"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'
  load 'test_helper/bats-file/load'

  export HOME="$BATS_TEST_TMPDIR/home"
  LINKED="$HOME/Library/Application Support/iTerm2/DynamicProfiles/catppuccin.json"
  mkdir -p "$(dirname "$LINKED")"
  ln -s "$PROFILE" "$LINKED"

  export LOG="$BATS_TEST_TMPDIR/calls.log"
  export ITERM2_RUNS=0
  : > "$LOG"

  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/defaults" <<'EOF'
#!/bin/bash
echo "defaults $*" >> "$LOG"
EOF
  cat > "$BATS_TEST_TMPDIR/bin/pgrep" <<'EOF'
#!/bin/bash
echo "pgrep $*" >> "$LOG"
[ "$ITERM2_RUNS" = 1 ]
EOF
  chmod +x "$BATS_TEST_TMPDIR/bin"/*
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

# setting <key>: a setting of the profile, as JSON.
setting() { jq -c --arg key "$1" '.Profiles[0][$key]' "$PROFILE"; }

# profile_colours <suffix>: the 16 ANSI colours, the background, the text and
# the cursor of the profile, as hex, one per line. <suffix> is "", " (Light)"
# or " (Dark)".
profile_colours() {
  jq -r --arg suffix "$1" '
    def hex2: (. * 255 | round) as $n
      | "0123456789abcdef" as $digits
      | $digits[($n / 16 | floor):($n / 16 | floor) + 1] + $digits[$n % 16:$n % 16 + 1];
    def hex: "#" + (."Red Component" | hex2) + (."Green Component" | hex2) + (."Blue Component" | hex2);
    .Profiles[0] as $p
    | ([range(0; 16) | "Ansi \(.) Color"] + ["Background Color", "Foreground Color", "Cursor Color"])[]
    | $p[. + $suffix] | hex' "$PROFILE"
}

# terminal_colours <name>: the same colours of a Terminal.app profile, read
# from the palette scripts/gen-terminal-profiles.swift writes it from.
terminal_colours() {
  awk -v name="name: \"$1\"" '
    index($0, name) { found = 1 }
    found { print }
    found && /cursor:/ { exit }' "$REPO_ROOT/scripts/gen-terminal-profiles.swift" \
    | grep -oE '#[0-9a-f]{6}'
}

run_install() {
  run bash -c "source '$REPO_ROOT/os/helpers/iterm2.sh' && install_iterm2_default_profile '$CONFIG_DIR'"
}

@test "config/iterm2/catppuccin.json is a Dynamic Profile file with one profile, Catppuccin" {
  run jq -r '.Profiles | length' "$PROFILE"
  assert_success
  assert_output "1"
  run setting Name
  assert_output '"Catppuccin"'
}

@test "the profile keeps its GUID" {
  # iTerm2 knows a profile by its GUID: a new one would be another profile,
  # and the default profile (os/helpers/iterm2.sh) would point nowhere.
  run setting Guid
  assert_output "\"$GUID\""
}

@test "the profile is Catppuccin Latte in light mode and Catppuccin Mocha in dark mode" {
  run setting "Use Separate Colors for Light and Dark Mode"
  assert_output "true"
  run profile_colours " (Light)"
  assert_success
  assert_output "$(terminal_colours 'Catppuccin Latte')"
  run profile_colours " (Dark)"
  assert_success
  assert_output "$(terminal_colours 'Catppuccin Mocha')"
}

@test "the colours iTerm2 uses without separate light and dark colours are Catppuccin Mocha" {
  run profile_colours ""
  assert_success
  assert_output "$(terminal_colours 'Catppuccin Mocha')"
  assert_line --index 16 "#1e1e2e"
  assert_line --index 17 "#cdd6f4"
}

@test "every colour of the profile is in sRGB" {
  # Without a colour space iTerm2 reads a calibrated colour, which shifts
  # every hex value.
  run jq -r '.Profiles[0][] | objects | ."Color Space"' "$PROFILE"
  assert_success
  # 24 colours, three times: the plain ones, light mode, dark mode.
  assert_equal "${#lines[@]}" 72
  run sort -u <<< "$output"
  assert_output "sRGB"
}

@test "the profile uses the font of the Terminal.app profiles" {
  local font size
  font=$(sed -n 's/^let fontName = "\([^"]*\)".*/\1/p' "$REPO_ROOT/scripts/gen-terminal-profiles.swift")
  size=$(sed -n 's/^let fontSize: CGFloat = \([0-9]*\).*/\1/p' "$REPO_ROOT/scripts/gen-terminal-profiles.swift")
  run setting "Normal Font"
  assert_output "\"$font $size\""
  assert_output '"JetBrainsMonoNFM-Regular 14"'
}

@test "the profile has a bar cursor, Esc+ on the left Option key and a 10000-line scrollback" {
  run setting "Cursor Type"
  assert_output "1"
  run setting "Option Key Sends"
  assert_output "2"
  # The right Option key still types the characters of the keyboard layout.
  run setting "Right Option Key Sends"
  assert_output "0"
  run setting "Scrollback Lines"
  assert_output "10000"
  run setting "Unlimited Scrollback"
  assert_output "false"
}

@test "install_iterm2_default_profile makes the profile iTerm2's default" {
  run_install
  assert_success
  run cat "$LOG"
  assert_line "defaults write com.googlecode.iterm2 Default Bookmark Guid -string $GUID"
}

@test "the GUID is read whatever the layout of the file" {
  local config="$BATS_TEST_TMPDIR/config"
  mkdir -p "$config/iterm2"
  jq -c . "$PROFILE" > "$config/iterm2/catppuccin.json"
  ln -sf "$config/iterm2/catppuccin.json" "$LINKED"
  run bash -c "source '$REPO_ROOT/os/helpers/iterm2.sh' && install_iterm2_default_profile '$config'"
  assert_success
  run cat "$LOG"
  assert_line "defaults write com.googlecode.iterm2 Default Bookmark Guid -string $GUID"
}

@test "a profile without a GUID fails, and nothing is written" {
  local config="$BATS_TEST_TMPDIR/config"
  mkdir -p "$config/iterm2"
  echo '{"Profiles": [{"Name": "Catppuccin"}]}' > "$config/iterm2/catppuccin.json"
  run bash -c "source '$REPO_ROOT/os/helpers/iterm2.sh' && install_iterm2_default_profile '$config'"
  assert_failure
  assert_output --partial "No Guid in $config/iterm2/catppuccin.json"
  run grep -E '^defaults ' "$LOG"
  assert_failure
}

@test "without the profile linked nothing is written: iTerm2 would not find its default profile" {
  # A Mac without iTerm2, where os/helpers/links.sh links no profile.
  rm "$LINKED"
  run_install
  assert_success
  assert_output --partial "not linked"
  run grep -E '^defaults ' "$LOG"
  assert_failure
}

@test "the command to run once iTerm2 is quit is quoted for a path with a space" {
  ITERM2_RUNS=1
  cp -R "$REPO_ROOT/os/helpers" "$BATS_TEST_TMPDIR/my helpers"
  run bash -c "source '$BATS_TEST_TMPDIR/my helpers/iterm2.sh' && install_iterm2_default_profile '$CONFIG_DIR'"
  assert_success
  assert_output --partial "bash $(printf '%q' "$BATS_TEST_TMPDIR/my helpers/iterm2.sh") $CONFIG_DIR"
}

@test "while iTerm2 runs nothing is written, and the command to run once it is quit is printed" {
  # iTerm2 reads its default profile when it starts only.
  ITERM2_RUNS=1
  run_install
  assert_success
  assert_output --partial "bash $REPO_ROOT/os/helpers/iterm2.sh $CONFIG_DIR"
  run grep -E '^defaults ' "$LOG"
  assert_failure
}

@test "os/helpers/iterm2.sh run on its own makes the profile of the config dir it is given the default" {
  run bash "$REPO_ROOT/os/helpers/iterm2.sh" "$CONFIG_DIR"
  assert_success
  run cat "$LOG"
  assert_line "defaults write com.googlecode.iterm2 Default Bookmark Guid -string $GUID"
}

@test "os/macos/init.sh sets the default profile at the link dotfiles step, os/debian/init.sh does not" {
  run sed -n '/^if \[\[ "\$COPY_DOTFILES" = "true" \]\]; then/,/^fi/p' "$REPO_ROOT/os/macos/init.sh"
  assert_line --partial 'install_iterm2_default_profile "$CONFIG_DIR"'
  run grep -n 'iterm2' "$REPO_ROOT/os/debian/init.sh"
  assert_failure
}

@test "the macOS base profile installs iTerm2" {
  run grep -nE '^\s+install_cask iterm2$' "$REPO_ROOT/os/macos/setup-base.sh"
  assert_success
}
