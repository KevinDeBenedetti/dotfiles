#!/usr/bin/env bats

# Tests for scripts/update-sums.sh, run on a copy of os/ with gh and curl
# replaced by stubs: which line each sum lands on, and that a sum it cannot
# read leaves the file as it was.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  SCRIPT="$REPO_ROOT/scripts/update-sums.sh"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  export UPDATE_SUMS_ROOT="$BATS_TEST_TMPDIR/root"
  mkdir -p "$UPDATE_SUMS_ROOT"
  cp -R "$REPO_ROOT/os" "$UPDATE_SUMS_ROOT/"

  STUB="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB"
  # gh: every asset's digest is the SHA-256 of its name, unless GH_FAIL is set.
  cat >"$STUB/gh" <<'EOF'
#!/usr/bin/env bash
[ -n "${GH_FAIL:-}" ] && { echo '{"message":"Not Found"}'; exit 1; }
case "$*" in *k9s_linux_amd64*) [ -n "${GH_FAIL_AMD64:-}" ] && exit 1 ;; esac
jq_filter="${*: -1}"
asset=$(sed -n 's/.*select(.name == "\([^"]*\)").*/\1/p' <<<"$jq_filter")
printf 'sha256:%s\n' "$(printf '%s' "$asset" | { sha256sum 2>/dev/null || shasum -a 256; } | awk '{ print $1 }')"
EOF
  # curl: helm's .sha256sum files hold 64 × "c"; anything else is the body
  # "installer", whose SHA-256 the script computes.
  cat >"$STUB/curl" <<'EOF'
#!/usr/bin/env bash
case "${*: -1}" in
  *.sha256sum) printf '%s  helm.tar.gz\n' "$(printf 'c%.0s' $(seq 64))" ;;
  *) printf 'installer' ;;
esac
EOF
  chmod +x "$STUB/gh" "$STUB/curl"
  PATH="$STUB:$PATH"

  INSTALLER_SUM=$(sum_of installer)
}

sum_of() { printf '%s' "$1" | { sha256sum 2>/dev/null || shasum -a 256; } | awk '{ print $1 }'; }
rep() { printf "$1%.0s" $(seq 64); }

body() { sed -n "/^$2() {/,/^}/p" "$UPDATE_SUMS_ROOT/$1"; }

@test "each sum lands on its own architecture's line of its own function" {
  run "$SCRIPT"
  assert_success
  run body os/debian/setup-kubernetes.sh install_k9s
  assert_output --partial "amd64) sha256=\"$(sum_of k9s_linux_amd64.deb)\""
  assert_output --partial "arm64) sha256=\"$(sum_of k9s_linux_arm64.deb)\""
  run body os/debian/setup-kubernetes.sh install_helm
  assert_output --partial "amd64) sha256=\"$(rep c)\""
  refute_output --partial "$(sum_of k9s_linux_amd64.deb)"
  run body os/debian/setup-base.sh install_gcm
  # The version comes from the function: gcm-linux-x64-<version without v>.deb
  local v
  v=$(sed -n 's/^  local version="v\(.*\)"/\1/p' "$REPO_ROOT/os/debian/setup-base.sh" | head -n1)
  assert_output --partial "amd64) asset_arch=x64 sha256=\"$(sum_of "gcm-linux-x64-$v.deb")\""
  run body os/helpers/proto.sh install_proto
  assert_output --partial "aarch64-apple-darwin) sha256=\"$(sum_of proto_cli-aarch64-apple-darwin.tar.xz)\""
  run body os/helpers/homebrew.sh install_homebrew
  assert_output --partial "local sha256=\"$INSTALLER_SUM\""
}

@test "only the sums change: every other line of the files stays" {
  run "$SCRIPT"
  assert_success
  # Each changed line carries a sha256="…" on both sides.
  run bash -c "diff -r '$REPO_ROOT/os' '$UPDATE_SUMS_ROOT/os' | grep -E '^[<>]' | grep -vc 'sha256=\"'"
  assert_output 0
}

@test "a sum it cannot read fails the run and leaves the files as they were" {
  GH_FAIL=1 run "$SCRIPT"
  assert_failure
  assert_output --partial 'no SHA-256 for install_k9s amd64'
  # The k9s, gcm and proto lines are untouched; the files are whole.
  run body os/debian/setup-kubernetes.sh install_k9s
  refute_output --partial "$(sum_of k9s_linux_amd64.deb)"
  grep -v 'sha256="' "$REPO_ROOT/os/debian/setup-kubernetes.sh" >"$BATS_TEST_TMPDIR/before"
  grep -v 'sha256="' "$UPDATE_SUMS_ROOT/os/debian/setup-kubernetes.sh" >"$BATS_TEST_TMPDIR/after"
  run cmp "$BATS_TEST_TMPDIR/before" "$BATS_TEST_TMPDIR/after"
  assert_success
  run cmp "$REPO_ROOT/os/helpers/proto.sh" "$UPDATE_SUMS_ROOT/os/helpers/proto.sh"
  assert_success
}

@test "a second run changes nothing" {
  "$SCRIPT" >/dev/null
  run "$SCRIPT"
  assert_success
  assert_output ""
}

@test "one architecture's sum that cannot be read fails the run, even when the next one is read" {
  GH_FAIL_AMD64=1 run "$SCRIPT"
  assert_failure
  assert_output --partial 'no SHA-256 for install_k9s amd64'
  assert_output --partial 'updated install_k9s arm64'
}
