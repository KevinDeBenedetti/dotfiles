#!/usr/bin/env bash
# Install proto (https://moonrepo.dev/proto) from a pinned release and add its
# shell block to ~/.zshrc. Run by the OS init scripts; its functions can also
# be sourced (the main part at the bottom only runs when the file is executed).

# Colorize terminal
red="${red:-\e[0;31m}"
no_color="${no_color:-\033[0m}"

# shellcheck source=fetch.sh
source "$( cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P )/fetch.sh"

# proto_release_target
# Print the name of proto's release build for this machine, or fail when the
# platform has none pinned below.
proto_release_target() {
  case "$(uname -s)/$(uname -m)" in
    Linux/x86_64) echo "x86_64-unknown-linux-gnu" ;;
    Linux/aarch64 | Linux/arm64) echo "aarch64-unknown-linux-gnu" ;;
    Darwin/arm64) echo "aarch64-apple-darwin" ;;
    Darwin/x86_64) echo "x86_64-apple-darwin" ;;
    *) return 1 ;;
  esac
}

# install_proto <bin_dir>
# Install the pinned proto release. The SHA-256 of each platform's tarball is
# pinned here, so no installer script and no checksum fetched at install time
# is trusted. `proto upgrade` later moves to newer releases on its own.
# To bump: change the version, then copy the `digest` of each asset
# (read 2026-11-16 for the values below):
#   gh release view <version> -R moonrepo/proto --json assets -q '.assets[] | "\(.name) \(.digest)"'
install_proto() {
  local bin_dir="$1" target sha256
  # renovate: datasource=github-releases depName=moonrepo/proto
  local version="v0.65.0"
  if ! target=$(proto_release_target); then
    printf '%b' "${red}[error]${no_color} No pinned proto build for $(uname -s)/$(uname -m) — proto not installed.\n"
    return 1
  fi
  case "$target" in
    x86_64-unknown-linux-gnu) sha256="b0870c9ee2c896b292d58c41a9e0711950f4bf6d7e295b3ad2057862d9aef100" ;;
    aarch64-unknown-linux-gnu) sha256="6ce72991b58aa0c813afb24c56b05e52f63a3f27b9eec056431d5d3b27e5e662" ;;
    aarch64-apple-darwin) sha256="ac48f3342dcbc509baae3eefdc1c6f7fbf94f0b8dd898685fbbb89497e3a62cb" ;;
    x86_64-apple-darwin) sha256="4060aa007a33afa6c880ca16a535f635e9e0ed20a6fff33de47b048820f74205" ;;
    *)
      printf '%b' "${red}[error]${no_color} No pinned proto checksum for $target — proto not installed.\n"
      return 1 ;;
  esac
  install_from_tarball proto \
    "https://github.com/moonrepo/proto/releases/download/${version}/proto_cli-${target}.tar.xz" \
    "$sha256" "$bin_dir" "proto_cli-${target}/proto" "proto_cli-${target}/proto-shim"
}

# Add the minimal proto shell block to .zshrc if not already present.
# The block exports PROTO_HOME and prepends both shims/ (tool intercepts)
# and bin/ (proto itself) to PATH so that proto and managed tools are found.
configure_proto_shell() {
  local zshrc="$1"
  if ! grep -q 'PROTO_HOME' "$zshrc" 2>/dev/null; then
    # shellcheck disable=SC2016  # written literally: expanded by zsh, not here
    printf '\n# proto\nexport PROTO_HOME="$HOME/.proto"\nexport PATH="$PROTO_HOME/shims:$PROTO_HOME/bin:$PATH"\n' >> "$zshrc"
    printf '%b' "${red}[proto]${no_color} proto shell integration added to $zshrc\n"
  else
    printf '%b' "${red}[proto]${no_color} proto already configured in $zshrc — skipping.\n"
  fi
}

# Main part: only when executed, not when sourced.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  PROTO_HOME="${PROTO_HOME:-$HOME/.proto}"

  printf '%b' "\n\n${red}[proto] =>${no_color} Configure proto\n\n"

  if ! command -v proto &>/dev/null && [ ! -x "$PROTO_HOME/bin/proto" ]; then
    printf '%b' "${red}[proto]${no_color} Installing proto from its pinned release...\n"
    # A failed install fails this script (and the bootstrap that runs it),
    # but only after the shell block below is written, so PATH is already
    # right once proto is installed.
    proto_install_status=0
    install_proto "$PROTO_HOME/bin" || proto_install_status=1
  else
    proto_install_status=0
    printf '%b' "${red}[proto]${no_color} proto already installed — skipping.\n"
  fi

  configure_proto_shell "$HOME/.zshrc"
  exit "$proto_install_status"
fi
