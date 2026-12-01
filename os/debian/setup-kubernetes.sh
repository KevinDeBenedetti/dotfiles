#!/bin/bash

set -euo pipefail

# Colorize terminal
red='\e[0;31m'
no_color='\033[0m'

SUDO="${SUDO:-}"
# Default so `set -u` doesn't trip when run standalone (init.sh exports it)
FULL_MODE_SETUP="${FULL_MODE_SETUP:-false}"

load_kernel_modules() {
  printf '%b' "\n\n${red}[kubernetes] =>${no_color} Load required kernel modules (overlay, br_netfilter)\n\n"

  # Persist modules across reboots
  $SUDO mkdir -p /etc/modules-load.d
  $SUDO tee /etc/modules-load.d/k8s.conf > /dev/null <<'EOF'
overlay
br_netfilter
EOF

  # Best-effort: module loading needs a real (privileged) kernel; tolerated in
  # containers / minimal kernels where modprobe can't load these.
  $SUDO modprobe overlay || true
  $SUDO modprobe br_netfilter || true

  # CRI sysctl requirements. The file must sort AFTER 99-security.conf, which
  # sets ip_forward = 0: systemd-sysctl orders names as text, so the former
  # 100-kubernetes-cri.conf came BEFORE 99-… and lost at every boot (found on
  # an infra-managed node on 2026-11-04). 99-zz-… sorts after it.
  # A minimal system has no /etc/sysctl.d until procps is installed.
  $SUDO mkdir -p /etc/sysctl.d
  $SUDO rm -f /etc/sysctl.d/100-kubernetes-cri.conf
  $SUDO tee /etc/sysctl.d/99-zz-kubernetes-cri.conf > /dev/null <<'EOF'
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

  $SUDO sysctl --system > /dev/null 2>&1 || true

  printf '%b' "${red}[kubernetes]${no_color} Kernel modules loaded and sysctl applied.\n"
}

# install_kubectl [<list>]
# Install kubectl from the pkgs.k8s.io repository of the Kubernetes minor
# pinned here. A kubectl installed from another minor's repository is moved to
# this one (apt then upgrades it), so a pin bump reaches machines set up
# before it; a kubectl installed some other way (no <list>) is left alone.
# <list> defaults to /etc/apt/sources.list.d/kubernetes.list; only the tests
# pass another one (hence SC2120, which ShellCheck 0.10 raises).
# shellcheck disable=SC2120
install_kubectl() {
  local list="${1:-/etc/apt/sources.list.d/kubernetes.list}"
  # pkgs.k8s.io has one repository per Kubernetes minor, which stops getting
  # fixes at that minor's end of life (about 14 months after its release).
  # kubectl works against clusters one minor older or newer. Renovate moves
  # this pin to each new minor (renovate.json maps v1.37.2 to v1.37).
  # renovate: datasource=github-releases depName=kubernetes/kubernetes
  local version="v1.37"
  # pkgs.k8s.io only redirects here, and served an expired certificate
  # (2026-11-30): apt and the key go to the package CDN itself. The key is
  # still checked against its pinned fingerprint, and apt every package
  # against the key.
  local repo="https://prod-cdn.packages.k8s.io/repositories/isv:/kubernetes:/core:/stable:/${version}/deb"
  local entry="deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] ${repo}/ /"
  if command -v kubectl &>/dev/null; then
    if [[ ! -f "$list" ]]; then
      printf '%b' "${red}[kubernetes]${no_color} kubectl installed outside pkgs.k8s.io — skipping.\n"
      return 0
    fi
    if [[ "$(cat "$list")" == "$entry" ]]; then
      printf '%b' "${red}[kubernetes]${no_color} kubectl already installed from the ${version} repository — skipping.\n"
      return 0
    fi
    printf '%b' "${red}[kubernetes]${no_color} Moving kubectl to the ${version} repository.\n"
  fi
  # install_apt_key checks the key with gpg. init.sh installs gnupg first; run
  # on its own on a bare Debian, this script failed the fingerprint check.
  if ! command -v gpg &>/dev/null; then
    { $SUDO apt-get update -qq \
      && apt_install -qq gnupg; } || return 1
  fi
  # The key of pkgs.k8s.io (the "isv:kubernetes OBS Project" key): one key
  # for every minor's repository, v1.32, v1.36 and v1.37 served the same one
  # (2026-11-12, 2026-11-18). Its expiry (2026-12-29 then) is extended on the
  # same key, so the fingerprint outlives it.
  install_apt_key "$repo/Release.key" \
    "DE15B14486CD377B9E876E1A234654DA9A296436" /etc/apt/keyrings/kubernetes-apt-keyring.gpg || return 1
  echo "$entry" | $SUDO tee "$list" > /dev/null
  $SUDO chmod 644 "$list"
  $SUDO apt-get update -qq
  apt_install kubectl
}

install_lite_setup() {
  # Load kernel modules required for Kubernetes
  load_kernel_modules

  # Install kubectl via official Kubernetes apt repository
  printf '%b' "\n\n${red}[kubernetes] =>${no_color} Install kubectl\n\n"
  # On a node the infra repo manages, its Ansible `common` role removes the
  # pkgs.k8s.io repository and kubectl on every run (k3s ships its own). A
  # re-run here would put both back until the next Ansible run. The infra sshd
  # drop-in means the node is theirs (is_infra_managed, os/helpers/infra.sh).
  if is_infra_managed; then
    printf '%b' "${red}[kubernetes]${no_color} Node managed by the infra repo ($INFRA_MARKER) — skipping kubectl.\n"
  else
    install_kubectl
  fi
}

# fetch_verified, install_from_tarball and install_apt_key: downloads kept only
# if their SHA-256 matches, apt keys trusted only with their pinned fingerprint.
# shellcheck source=../helpers/fetch.sh
source "$( cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P )/../helpers/fetch.sh"

# is_infra_managed: the steps the infra repo owns on its nodes step aside.
# shellcheck source=../helpers/infra.sh
source "$( cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P )/../helpers/infra.sh"

# apt_install: installs that keep a changed packaged config file, without a prompt.
# shellcheck source=../helpers/apt.sh
source "$( cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P )/../helpers/apt.sh"

# Install helm from a pinned release. The SHA-256 of each architecture's
# tarball is pinned here, so neither a script nor a checksum fetched at install
# time is trusted (helm's own installer script installs whatever release is
# latest, checked against a sum from the same host).
# To bump: change the version, then copy the sums published next to the
# tarballs (read 2026-11-16 for the values below):
#   curl -fsSL https://get.helm.sh/helm-<version>-linux-<arch>.tar.gz.sha256sum
install_helm() {
  # renovate: datasource=github-releases depName=helm/helm
  local version="v4.3.2"
  local arch sha256
  # Already at the pinned version: nothing to do. At another one (the pin
  # moved since), the release below replaces it.
  if [ "$(helm version --template '{{.Version}}' 2>/dev/null)" = "$version" ]; then
    printf '%b' "${red}[kubernetes]${no_color} helm $version already installed — skipping.\n"
    return 0
  fi
  arch=$(dpkg --print-architecture)
  case "$arch" in
    amd64) sha256="d1c0278d46beab79582d7e50f5b3dc206944ba8e577cde618513fd07daa53983" ;;
    arm64) sha256="df31cb61680ef728f82c770e5280dd565617bee6b039d37e85c677288be4bbb0" ;;
    *)
      printf '%b' "${red}[error]${no_color} No pinned helm checksum for architecture '$arch' — helm not installed.\n"
      return 1 ;;
  esac
  install_from_tarball --sudo helm "https://get.helm.sh/helm-${version}-linux-${arch}.tar.gz" \
    "$sha256" /usr/local/bin "linux-${arch}/helm"
}

# Install k9s from a pinned release .deb. The SHA-256 of each architecture's
# .deb is pinned here: following `latest` and checking it against the
# checksums file of the same release let a compromised release through.
# To bump: change the version, then copy the digest of each .deb asset:
#   gh release view <version> -R derailed/k9s --json assets -q '.assets[] | "\(.name) \(.digest)"'
install_k9s() {
  local arch sha256
  # renovate: datasource=github-releases depName=derailed/k9s
  local version="v0.51.0"
  # Already at the pinned version: nothing to do. At another one (the pin
  # moved since), the release below replaces it.
  if [ "$(k9s version -s 2>/dev/null | awk '$1 == "Version" { print $2 }')" = "$version" ]; then
    printf '%b' "${red}[kubernetes]${no_color} k9s $version already installed — skipping.\n"
    return 0
  fi
  arch=$(dpkg --print-architecture)
  case "$arch" in
    amd64) sha256="56b539a509eb2d6357cf4f575ed38c089f0e4880c95f79a70196b54f14954908" ;;
    arm64) sha256="9dbc652cb3a6ede7279216e49c638ac2d5dfb701edd4e407e89dc42cb9920423" ;;
    *)
      printf '%b' "${red}[error]${no_color} No pinned k9s checksum for architecture '$arch' — k9s not installed.\n"
      return 1 ;;
  esac
  install_deb_verified k9s \
    "https://github.com/derailed/k9s/releases/download/${version}/k9s_linux_${arch}.deb" "$sha256"
}

install_additional_setup() {
  # Each skips itself when already at its pinned version.
  printf '%b' "\n\n${red}[kubernetes] =>${no_color} Install helm\n\n"
  install_helm

  printf '%b' "\n\n${red}[kubernetes] =>${no_color} Install k9s\n\n"
  install_k9s
}


# Install lite setup
install_lite_setup

# Install full setup
if [ "$FULL_MODE_SETUP" = "true" ]; then
  install_additional_setup
fi
