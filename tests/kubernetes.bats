#!/usr/bin/env bats

# Tests for setup-kubernetes.sh. The lite/full dispatch, the infra-node branch
# and the kubectl, helm and k9s installs run for real, with the commands they
# call stubbed and a temp directory as the install target, so nothing heavy
# runs on the host. They close the gap where only the lite path was exercised
# by the Docker stages.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  K8S_SCRIPT="$REPO_ROOT/os/debian/setup-kubernetes.sh"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'
  load 'test_helper/bats-file/load'
}

# --- Script existence & syntax ---

@test "setup-kubernetes.sh exists" {
  assert_file_exists "$K8S_SCRIPT"
}

@test "setup-kubernetes.sh has valid bash syntax" {
  run bash -n "$K8S_SCRIPT"
  assert_success
}

@test "setup-kubernetes.sh starts with shebang" {
  run head -1 "$K8S_SCRIPT"
  assert_output "#!/bin/bash"
}

@test "setup-kubernetes.sh runs in strict mode" {
  run grep -q 'set -euo pipefail' "$K8S_SCRIPT"
  assert_success
}

# --- Function definitions ---

@test "setup-kubernetes.sh defines load_kernel_modules" {
  run grep -c 'load_kernel_modules()' "$K8S_SCRIPT"
  assert_output "1"
}

@test "setup-kubernetes.sh defines install_lite_setup" {
  run grep -c 'install_lite_setup()' "$K8S_SCRIPT"
  assert_output "1"
}

@test "setup-kubernetes.sh defines install_additional_setup" {
  run grep -c 'install_additional_setup()' "$K8S_SCRIPT"
  assert_output "1"
}

# --- Lite vs full mode wiring ---

# run_setup [FULL_MODE_SETUP]: the script's top level (its default and the
# lite/full dispatch), with every install step stubbed to log its name.
run_setup() {
  local dispatch
  dispatch=$(sed -n '/^# Install lite setup$/,$p' "$K8S_SCRIPT")
  [ -n "$dispatch" ] || fail "the lite/full dispatch was not found in $K8S_SCRIPT"
  run bash -c "set -euo pipefail
    $(grep '^FULL_MODE_SETUP=' "$K8S_SCRIPT")
    $(sed -n '/^install_lite_setup()/,/^}$/p;/^install_additional_setup()/,/^}$/p' "$K8S_SCRIPT")
    load_kernel_modules() { echo load_kernel_modules; }
    install_kubectl() { echo install_kubectl; }
    install_helm() { echo install_helm; }
    install_k9s() { echo install_k9s; }
    is_infra_managed() { [ -n \"\${INFRA:-}\" ]; }
    command() { return 1; }
    red= no_color= INFRA_MARKER=marker
    $dispatch" -- "$@"
}

@test "lite setup loads kernel modules and installs kubectl, and stops there by default" {
  run_setup
  assert_success
  assert_line load_kernel_modules
  assert_line install_kubectl
  refute_line install_helm
  refute_line install_k9s
}

@test "full mode (FULL_MODE_SETUP=true) installs helm and k9s on top" {
  FULL_MODE_SETUP=true run_setup
  assert_success
  assert_line install_kubectl
  assert_line install_helm
  assert_line install_k9s
}

@test "FULL_MODE_SETUP has a default so set -u does not trip standalone" {
  run grep -q 'FULL_MODE_SETUP="${FULL_MODE_SETUP:-false}"' "$K8S_SCRIPT"
  assert_success
}

# --- Regressions: guards that keep full mode robust ---

@test "no helm installer script is fetched" {
  run grep -c 'get-helm' "$K8S_SCRIPT"
  assert_output "0"
}

@test "the Kubernetes apt key is trusted only after its pinned fingerprint check" {
  # The key no longer goes from curl straight into the keyring (2026-11-12).
  # (The old form put the pipe on a continuation line: match the pipe itself.)
  run grep -E '\|[[:space:]]*\$SUDO gpg --dearmor' "$K8S_SCRIPT"
  assert_failure
  # The check itself is install_apt_key (os/helpers/fetch.sh, tested in fetch.bats).
  run grep -E 'gpg --dearmor' "$K8S_SCRIPT"
  assert_failure
  run bash -c "grep -A1 'install_apt_key \"\$repo/Release.key' '$K8S_SCRIPT'"
  assert_success
  assert_output --regexp '"[0-9A-F]{40}" /etc/apt/keyrings/kubernetes-apt-keyring\.gpg'
}

@test "the Kubernetes apt repository and its key come from the package CDN, over a valid certificate" {
  # pkgs.k8s.io only redirects to prod-cdn.packages.k8s.io, and served an
  # expired certificate (2026-11-30): the install went straight to the CDN.
  run grep -E '^  local repo="https://prod-cdn\.packages\.k8s\.io/repositories/isv:/kubernetes:/core:/stable:/\$\{version\}/deb"$' "$K8S_SCRIPT"
  assert_success
  run grep -nE 'https://pkgs\.k8s\.io' "$K8S_SCRIPT"
  assert_failure
}

# load_install_kubectl — source install_kubectl with apt, sudo and the key
# check stubbed; every call lands in $LOG. HAS_KUBECTL=1 makes kubectl present,
# NO_GPG=1 makes gpg missing.
load_install_kubectl() {
  SUDO="" red="" no_color=""
  LOG="$BATS_TEST_TMPDIR/calls.log" LIST="$BATS_TEST_TMPDIR/kubernetes.list"
  : > "$LOG"
  install_apt_key() { echo "key $*" >> "$LOG"; return "${KEY_FAILS:-0}"; }
  apt-get() { echo "apt-get $*" >> "$LOG"; return "${APT_FAILS:-0}"; }
  command() {
    if [ "$1" = -v ] && [ "$2" = kubectl ]; then [ -n "${HAS_KUBECTL:-}" ]; return; fi
    if [ "$1" = -v ] && [ "$2" = gpg ]; then [ -z "${NO_GPG:-}" ]; return; fi
    builtin command "$@"
  }
  # shellcheck source=../os/helpers/apt.sh
  source "$REPO_ROOT/os/helpers/apt.sh"
  eval "$(sed -n '/^install_kubectl()/,/^}/p' "$K8S_SCRIPT")"
  declare -F install_kubectl >/dev/null || fail "install_kubectl not found in $K8S_SCRIPT"
}

@test "the kubectl apt channel is one pinned, supported minor, used for both the key and the repo" {
  local body
  body=$(sed -n '/^install_kubectl()/,/^}/p' "$K8S_SCRIPT")
  # v1.32 reached end of life on 2026-02-28: no security fixes since.
  run grep -cE '^[[:space:]]*local version="v1\.[0-9]+"$' <<<"$body"
  assert_output "1"
  run grep -E '^[[:space:]]*local version="v1\.(2[0-9]|3[0-2])"$' <<<"$body"
  assert_failure
  # One repository URL, used for both the key and the apt source.
  run grep -cE '^[[:space:]]*local repo=".*/stable:/\$\{version\}/deb"$' <<<"$body"
  assert_output "1"
  run grep -cE '\$\{?repo\}?/' <<<"$body"
  assert_output "2"
  run grep -B1 -E '^[[:space:]]*local version="v1\.[0-9]+"$' <<<"$body"
  assert_output --partial '# renovate: datasource=github-releases depName=kubernetes/kubernetes'
}

@test "install_kubectl adds the pinned channel's key and repository, then installs kubectl" {
  load_install_kubectl
  run install_kubectl "$LIST"
  assert_success
  run cat "$LIST"
  assert_output --regexp '^deb \[signed-by=/etc/apt/keyrings/kubernetes-apt-keyring\.gpg\] https://prod-cdn\.packages\.k8s\.io/repositories/isv:/kubernetes:/core:/stable:/v1\.[0-9]+/deb/ /$'
  run cat "$LOG"
  assert_line --index 0 --regexp '^key https://prod-cdn\.packages\.k8s\.io/repositories/isv:/kubernetes:/core:/stable:/v1\.[0-9]+/deb/Release\.key [0-9A-F]{40} '
  assert_line --index 1 'apt-get update -qq'
  assert_line --index 2 'apt-get install -y --no-install-recommends -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold kubectl'
}

@test "install_kubectl installs gnupg first on a system without gpg" {
  # Run on its own (not through init.sh, which installs gnupg) on a bare
  # Debian, the script failed the key check with a misleading fingerprint error.
  load_install_kubectl
  NO_GPG=1 run install_kubectl "$LIST"
  assert_success
  run cat "$LOG"
  assert_line --index 0 'apt-get update -qq'
  assert_line --index 1 'apt-get install -y --no-install-recommends -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold -qq gnupg'
  assert_line --index 2 --regexp '^key https://prod-cdn\.packages\.k8s\.io/'
}

@test "install_kubectl stops before the key when gnupg cannot be installed" {
  load_install_kubectl
  APT_FAILS=1 NO_GPG=1 run install_kubectl "$LIST"
  assert_failure
  run grep -c '^key ' "$LOG"
  assert_output "0"
  [ ! -e "$LIST" ]
}

@test "install_kubectl moves a kubectl installed from an older channel to the pinned one" {
  load_install_kubectl
  echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.32/deb/ /' > "$LIST"
  HAS_KUBECTL=1 run install_kubectl "$LIST"
  assert_success
  assert_output --partial 'Moving'
  run grep -c 'v1.32' "$LIST"
  assert_output "0"
  run cat "$LOG"
  assert_line 'apt-get install -y --no-install-recommends -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold kubectl'
}

@test "install_kubectl leaves kubectl alone when it is current, or not installed from pkgs.k8s.io" {
  load_install_kubectl
  install_kubectl "$LIST"
  : > "$LOG"
  HAS_KUBECTL=1 run install_kubectl "$LIST"
  assert_success
  assert_output --partial 'skipping'
  rm "$LIST"
  HAS_KUBECTL=1 run install_kubectl "$LIST"
  assert_success
  assert_output --partial 'skipping'
  run cat "$LOG"
  assert_output ""
  [ ! -e "$LIST" ]
}

@test "install_kubectl writes no repository when the key does not match" {
  load_install_kubectl
  echo old > "$LIST"
  KEY_FAILS=1 HAS_KUBECTL=1 run install_kubectl "$LIST"
  assert_failure
  run cat "$LIST"
  assert_output "old"
  run grep -c apt-get "$LOG"
  assert_output "0"
}

@test "Renovate moves the Kubernetes apt channel by minor only, never to a pre-release" {
  command -v perl >/dev/null || skip "perl not installed"
  run jq -r '.packageRules[] | select(.matchPackageNames | index("kubernetes/kubernetes")) | .extractVersion' "$REPO_ROOT/renovate.json"
  assert_success
  local re=${output//'(?<version>'/(}
  # Renovate applies extractVersion to each release tag; perl uses the same regex.
  run perl -e 'for (@ARGV) { print "$1\n" if /'"$re"'/ }' v1.37.2 v1.38.0 v1.38.0-alpha.1 v1.38.0-rc.0
  assert_output $'v1.37\nv1.38'
}

@test "the lite setup leaves kubectl and its apt repository off a node managed by the infra repo" {
  # Same marker as the Docker step of setup-base.sh: the infra `common` role
  # removes both on every run, a re-run must not put them back.
  INFRA=1 run_setup
  assert_success
  assert_line load_kernel_modules
  refute_line install_kubectl
  assert_output --partial "skipping kubectl"
}

@test "load_kernel_modules writes its config on a system with no /etc/sysctl.d yet" {
  # The slim debian image ships neither /etc/sysctl.d nor /etc/modules-load.d
  # (procps and kmod create them): the sysctl write stopped the whole script.
  ROOT="$BATS_TEST_TMPDIR/root" red="" no_color=""
  mkdir -p "$ROOT/etc"
  # Every command run through $SUDO acts under $ROOT instead of /.
  in_root() { local a=() x; for x in "$@"; do a+=("${x//\/etc\//$ROOT/etc/}"); done; "${a[@]}"; }
  modprobe() { return 1; }
  sysctl() { return 1; }
  eval "$(sed -n '/^load_kernel_modules()/,/^}/p' "$K8S_SCRIPT")"
  # Under the script's own `set -euo pipefail`: a failing write must fail the test.
  run bash -c "set -euo pipefail; $(declare -f in_root modprobe sysctl load_kernel_modules); ROOT='$ROOT' SUDO=in_root red= no_color= load_kernel_modules"
  assert_success
  run cat "$ROOT/etc/sysctl.d/99-zz-kubernetes-cri.conf"
  assert_output --partial 'net.ipv4.ip_forward                 = 1'
  run cat "$ROOT/etc/modules-load.d/k8s.conf"
  assert_output $'overlay\nbr_netfilter'
}

@test "kernel module + sysctl calls are best-effort (container-safe)" {
  run grep -q 'modprobe overlay || true' "$K8S_SCRIPT"
  assert_success
  run grep -q 'modprobe br_netfilter || true' "$K8S_SCRIPT"
  assert_success
  run grep -q 'sysctl --system > /dev/null 2>&1 || true' "$K8S_SCRIPT"
  assert_success
}

# --- Verified downloads (behaviour: the functions run, curl is stubbed) ---

# Defines the download functions from the script without running it, with
# curl stubbed to "download" $FAKE_DOWNLOAD (or to fail after a partial write
# when CURL_FAILS is set) and dpkg reporting $FAKE_ARCH.
stub_downloads_and_load_helm_functions() {
  SUDO="" red="" no_color=""
  curl() {
    local out="" prev="" arg
    for arg in "$@"; do [ "$prev" = "-o" ] && out="$arg"; prev="$arg"; done
    echo "$*" >> "$BATS_TEST_TMPDIR/curl.log"
    if [ -n "${CURL_FAILS:-}" ]; then echo partial > "$out"; return 22; fi
    cp "$FAKE_DOWNLOAD" "$out"
  }
  dpkg() { echo "${FAKE_ARCH:-amd64}"; }
  # The installed helm and k9s report $HELM_VERSION and $K9S_VERSION; none by
  # default, whatever the host has.
  helm() { [ -n "${HELM_VERSION:-}" ] && [ "$1" = version ] && echo "$HELM_VERSION"; }
  k9s() { [ -n "${K9S_VERSION:-}" ] && [ "$1 $2" = "version -s" ] && printf 'Version  %s\nCommit   abc\n' "$K9S_VERSION"; }
  # Keep the functions' temp dirs inside the test's own directory.
  export TMPDIR="$BATS_TEST_TMPDIR"
  source "$REPO_ROOT/os/helpers/fetch.sh"
  local fn
  for fn in install_helm install_k9s; do
    eval "$(sed -n "/^$fn()/,/^}/p" "$K8S_SCRIPT")"
    declare -F "$fn" >/dev/null || fail "$fn not found in $K8S_SCRIPT"
  done
}

# A well-formed helm tarball for amd64 whose helm prints "fake helm".
fake_helm_tarball() {
  mkdir -p "$BATS_TEST_TMPDIR/pkg/linux-amd64" "$BATS_TEST_TMPDIR/bin"
  printf '#!/bin/sh\necho fake helm\n' > "$BATS_TEST_TMPDIR/pkg/linux-amd64/helm"
  tar -czf "$BATS_TEST_TMPDIR/helm.tar.gz" -C "$BATS_TEST_TMPDIR/pkg" linux-amd64
  FAKE_DOWNLOAD="$BATS_TEST_TMPDIR/helm.tar.gz"
}

@test "install_helm installs linux-<arch>/helm from the tarball into /usr/local/bin, through sudo" {
  stub_downloads_and_load_helm_functions
  install_from_tarball() { echo "$*"; }
  FAKE_ARCH=arm64 run install_helm
  assert_success
  assert_output --regexp '^--sudo helm https://get\.helm\.sh/helm-v[0-9.]+-linux-arm64\.tar\.gz [0-9a-f]{64} /usr/local/bin linux-arm64/helm$'
}

@test "install_helm requests one pinned release from get.helm.sh and rejects other bytes" {
  fake_helm_tarball
  stub_downloads_and_load_helm_functions
  run install_helm
  assert_failure
  assert_output --partial "pinned SHA-256"
  run cat "$BATS_TEST_TMPDIR/curl.log"
  assert_output --regexp 'https://get\.helm\.sh/helm-v[0-9]+\.[0-9]+\.[0-9]+-linux-amd64\.tar\.gz$'
}

@test "install_helm fails clearly on an architecture with no pinned checksum" {
  FAKE_ARCH=riscv64
  stub_downloads_and_load_helm_functions
  run install_helm
  assert_failure
  assert_output --partial "riscv64"
  assert_file_not_exists "$BATS_TEST_TMPDIR/curl.log"
}

@test "install_k9s installs one pinned k9s release .deb, checked against its pinned SHA-256" {
  stub_downloads_and_load_helm_functions
  install_deb_verified() { echo "$*"; }
  FAKE_ARCH=arm64 run install_k9s
  assert_success
  assert_output --regexp '^k9s https://github\.com/derailed/k9s/releases/download/v[0-9.]+/k9s_linux_arm64\.deb [0-9a-f]{64}$'
}

@test "install_k9s fails clearly on an architecture with no pinned checksum" {
  FAKE_ARCH=armhf
  stub_downloads_and_load_helm_functions
  run install_k9s
  assert_failure
  assert_output --partial "armhf"
  assert_file_not_exists "$BATS_TEST_TMPDIR/curl.log"
}

@test "helm and k9s are reinstalled when the pin moves, and left alone at the pinned version" {
  # A Renovate bump must reach the machines already set up.
  stub_downloads_and_load_helm_functions
  install_from_tarball() { echo "install_from_tarball $*"; }
  install_deb_verified() { echo "install_deb_verified $*"; }
  local helm_pin k9s_pin
  helm_pin=$(sed -n '/^install_helm()/,/^}$/s/^  local version="\(.*\)"$/\1/p' "$K8S_SCRIPT")
  k9s_pin=$(sed -n '/^install_k9s()/,/^}$/s/^  local version="\(.*\)"$/\1/p' "$K8S_SCRIPT")
  HELM_VERSION=v0.0.1 run install_helm
  assert_line --partial "install_from_tarball --sudo helm https://get.helm.sh/helm-$helm_pin-"
  HELM_VERSION=$helm_pin run install_helm
  assert_success
  refute_line --partial "install_from_tarball"
  assert_output --partial "already installed"
  K9S_VERSION=v0.0.1 run install_k9s
  assert_line --partial "install_deb_verified k9s"
  K9S_VERSION=$k9s_pin run install_k9s
  assert_success
  refute_line --partial "install_deb_verified"
}

@test "k9s no longer follows the latest release" {
  run grep -c 'derailed/k9s/releases/latest' "$K8S_SCRIPT"
  assert_output "0"
}
