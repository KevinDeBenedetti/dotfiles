#!/usr/bin/env bats

# Tests for scripts/brew-audit.sh: the names it reads from os/macos/*.sh, and
# its verdict on what `brew info` reports (brew is replaced by a stub).

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  AUDIT="$REPO_ROOT/scripts/brew-audit.sh"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'
}

# stub_brew <formulae json> <casks json>: a fake brew on PATH that records its
# arguments and answers `brew info --json=v2` with the given arrays.
stub_brew() {
  STUB="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB"
  cat >"$STUB/brew" <<EOF
#!/usr/bin/env bash
echo "\$*" >>"$BATS_TEST_TMPDIR/brew.log"
case "\$*" in
  tap\ *) exit 0 ;;
  *--formula*) echo '{"formulae":$1,"casks":[]}' ;;
  *--cask*) echo '{"formulae":[],"casks":$2}' ;;
esac
EOF
  chmod +x "$STUB/brew"
  PATH="$STUB:$PATH"
}

@test "--list finds the names of every install form in the macOS scripts" {
  run "$AUDIT" --list
  assert_success
  # brew install --formula list, continued over several lines
  assert_line 'formula ansible'
  assert_line 'formula rsync'
  # qualified tap name
  assert_line 'formula hashicorp/tap/terraform'
  # for pkg in …; do install_formula
  assert_line 'formula gsed'
  # literal install_cask, for cask in … loop, brew install --cask list
  assert_line 'cask git-credential-manager'
  assert_line 'cask docker-desktop'
  assert_line 'cask vlc'
  # nothing built from a variable or a flag
  refute_output --regexp ' [-$"]'
}

@test "the audit passes when brew reports every name as available" {
  stub_brew '[{"full_name":"jq","disabled":false,"deprecated":false}]' \
            '[{"token":"vlc","disabled":false,"deprecated":false}]'
  run "$AUDIT"
  assert_success
  assert_output --partial 'are available'
  # The tap of a qualified name is added before the query.
  run grep -x 'tap hashicorp/tap' "$BATS_TEST_TMPDIR/brew.log"
  assert_success
}

@test "the audit fails on a disabled formula or a deprecated cask, naming them" {
  stub_brew '[{"full_name":"terraform","disabled":true,"deprecated":true}]' \
            '[{"token":"insomnia","disabled":false,"deprecated":true}]'
  run "$AUDIT"
  assert_failure
  assert_output --partial '::error::formula terraform: disabled'
  assert_output --partial '::error::cask insomnia: deprecated'
}

@test "the audit fails when brew does not know a name" {
  STUB="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB"
  printf '#!/usr/bin/env bash\ncase "$*" in tap\\ *) exit 0 ;; esac\necho "Error: No available formula" >&2\nexit 1\n' >"$STUB/brew"
  chmod +x "$STUB/brew"
  PATH="$STUB:$PATH" run "$AUDIT"
  assert_failure
}
