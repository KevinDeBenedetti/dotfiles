#!/bin/bash

set -euo pipefail

# Colorize terminal
red='\e[0;31m'
no_color='\033[0m'

# apt never prompts: a host installed with `bash <(curl …)` would wait on a
# debconf question or on a changed packaged config file (cloud-init edits the
# SSH server's). Exported for the setup-*.sh scripts; $SUDO carries it too,
# since sudo resets the environment.
export DEBIAN_FRONTEND=noninteractive
# Keep the local version of a changed packaged config file, without asking.
APT_KEEP_CONF=(-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

# Console step increment
i=1

# Get project directories
SCRIPT_PATH="$( cd -- "$(dirname "$0")" >/dev/null 2>&1 ; pwd -P )"
REPO_ROOT="$( cd -- "$SCRIPT_PATH/../.." >/dev/null 2>&1 ; pwd -P )"
CONFIG_DIR="$REPO_ROOT/config"
HELPERS_DIR="$REPO_ROOT/os/helpers"

# >>> remote bootstrap — the same text in os/debian/init.sh and os/macos/init.sh
# (tests/init.bats compares them): each script runs alone through
# "bash <(curl ...)", with nothing beside it to source, so a change made here
# is copied into the other.
#
# When the sub-scripts are missing, the whole repository is cloned and init.sh
# re-run from there with the same arguments. A full clone cannot miss a newly
# added sourced script the way a hand-maintained list of files could, and a
# permanent directory (not mktemp) keeps the symlinks the install creates valid
# across reboots: macOS wipes its per-user temp directories on logout.
REPO_URL="https://github.com/KevinDeBenedetti/dotfiles.git"
DOTFILES_INSTALL_DIR="${DOTFILES_INSTALL_DIR:-$HOME/.dotfiles}"
# The ref the bootstrap checks out: the latest release, bumped by
# release-please, so a fresh host never runs a half-merged main. Override it
# to test another one (DOTFILES_REF=main).
DOTFILES_REF="${DOTFILES_REF:-v0.21.0}" # x-release-please-version

# bootstrap_checkout: clones the repository at $DOTFILES_REF into
# $DOTFILES_INSTALL_DIR, or moves the clone already there to that ref.
bootstrap_checkout() {
  if [ -d "$DOTFILES_INSTALL_DIR/.git" ]; then
    printf '%b' "\n${red}[bootstrap]${no_color} Dotfiles repo found at $DOTFILES_INSTALL_DIR — checking out $DOTFILES_REF...\n\n"
    # A shallow clone (the bootstrap's own) stays shallow; a full one stays full.
    # (A plain variable, not an array: Bash 3.2 of macOS fails on an empty one under set -u.)
    _BOOTSTRAP_SHALLOW=""
    [ "$(git -C "$DOTFILES_INSTALL_DIR" rev-parse --is-shallow-repository 2>/dev/null)" = true ] && _BOOTSTRAP_SHALLOW=1
    { git -C "$DOTFILES_INSTALL_DIR" fetch ${_BOOTSTRAP_SHALLOW:+--depth=1} origin "$DOTFILES_REF" \
      && git -C "$DOTFILES_INSTALL_DIR" checkout --quiet --detach FETCH_HEAD; } \
      || printf '%b' "${red}[bootstrap]${no_color} Could not check out $DOTFILES_REF (non-fatal), using existing checkout.\n"
  else
    printf '%b' "\n${red}[bootstrap]${no_color} Sub-scripts not found locally — cloning dotfiles repository ($DOTFILES_REF) to $DOTFILES_INSTALL_DIR...\n\n"
    git clone --depth=1 --branch "$DOTFILES_REF" "$REPO_URL" "$DOTFILES_INSTALL_DIR"
  fi
}
# <<< remote bootstrap
if [ ! -f "$SCRIPT_PATH/setup-base.sh" ]; then
  # git is not guaranteed on a fresh Debian host (it's installed later by this
  # script) — install it first so the clone can run.
  if ! command -v git >/dev/null 2>&1; then
    printf '%b' "\n${red}[bootstrap]${no_color} git not found — installing it before cloning...\n\n"
    _BOOTSTRAP_SUDO=""
    [ "$(id -u)" -ne 0 ] && _BOOTSTRAP_SUDO="sudo DEBIAN_FRONTEND=noninteractive"
    $_BOOTSTRAP_SUDO apt-get update -qq
    $_BOOTSTRAP_SUDO apt-get install -y --no-install-recommends git
  fi

  bootstrap_checkout
  exec bash "$DOTFILES_INSTALL_DIR/os/debian/init.sh" "$@"
fi

# Default
INSTALL_BASE="false"
INSTALL_KUBERNETES="false"
INSTALL_SECURITY="false"
INSTALL_COMPLETIONS="false"
COPY_DOTFILES="false"
FULL_MODE_SETUP="true"

# Security options (used by setup-security.sh)
SSH_PORT="${SSH_PORT:-22}"

# User creation options (used by setup-user.sh via -u flag)
CREATE_USER="${CREATE_USER:-}"
SSH_NOPASSWD="${SSH_NOPASSWD:-false}"
COPY_ROOT_SSH_KEY="${COPY_ROOT_SSH_KEY:-true}"
SSH_ALLOWED_USERS="${SSH_ALLOWED_USERS:-}"

# Declare script helper
TEXT_HELPER="\nThis script aims to install a full setup for a Debian VPS.
Following flags are available:

  -a    Full install: enables all profiles (base, kubernetes, security),
        copies dotfiles and installs completions.

  -c    Install cli completions.

  -d    Copy dotfiles.

  -l    Run with lite mode, only major tools will be installed.

  -p    Install additional packages according to the given profile, available profiles are :
          -> 'base'
          -> 'kubernetes'
          -> 'security'
        Default is no profile, this flag can be used with a CSV list (ex: -p \"base,kubernetes,security\").

  -u USER  Create a non-root sudo user before security hardening.
           Adds root's /root/.ssh/authorized_keys to the user's own keys.
           Set SSH_NOPASSWD=true to grant passwordless sudo (needed for remote provisioning).

  Environment variables (set before running):
    SSH_PORT=2222          Custom SSH port (default: 22)
    SSH_ALLOWED_USERS=bob  Space-separated list of users allowed to SSH in
    SSH_NOPASSWD=true      Grant NOPASSWD sudo to the user created via -u (default: false)
    COPY_ROOT_SSH_KEY=true Add root's authorized_keys to the new user's (default: true)
  -h    Print script help.\n\n"

print_help() {
  printf '%b' "$TEXT_HELPER"
}

# Parse options
while getopts hacdlp:u: flag; do
  case "${flag}" in
    a)
      INSTALL_BASE="true"
      INSTALL_KUBERNETES="true"
      INSTALL_SECURITY="true"
      INSTALL_COMPLETIONS="true"
      COPY_DOTFILES="true";;
    c)
      INSTALL_COMPLETIONS="true";;
    d)
      COPY_DOTFILES="true";;
    l)
      FULL_MODE_SETUP="false";;
    p)
      [[ ",$OPTARG," =~ ",base," ]] && INSTALL_BASE="true"
      [[ ",$OPTARG," =~ ",kubernetes," ]] && INSTALL_KUBERNETES="true"
      [[ ",$OPTARG," =~ ",security," ]] && INSTALL_SECURITY="true";;
    u)
      CREATE_USER="${OPTARG}";;
    h)
      print_help
      exit 0;;
    *)
      # An unknown flag or a missing argument (getopts names it above).
      print_help
      exit 2;;
  esac
done

# Warn if no profile or action flag was provided
if [[ "$INSTALL_BASE" = "false" && "$INSTALL_KUBERNETES" = "false" \
   && "$INSTALL_SECURITY" = "false" \
   && "$COPY_DOTFILES" = "false" && "$INSTALL_COMPLETIONS" = "false" \
   && -z "${CREATE_USER:-}" ]]; then
  printf '%b' "\n${red}[warning]${no_color} No profile or action flag provided. Nothing to do.\n"
  print_help
  exit 1
fi

# Ensure running as root or with sudo
if [ "$(id -u)" -ne 0 ] && ! command -v sudo &>/dev/null; then
  printf '%b' "\n${red}[error]${no_color} This script requires root privileges or sudo.\n"
  exit 1
fi

# Use sudo if not root
SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  # sudo drops DEBIAN_FRONTEND (env_reset): pass it on the command line.
  SUDO="sudo DEBIAN_FRONTEND=noninteractive"
fi

# Settings
printf '%b' "\nScript settings:
  -> install ${red}full setup${no_color}: ${red}$FULL_MODE_SETUP${no_color}
  -> install ${red}[base]${no_color} profile: ${red}$INSTALL_BASE${no_color}
  -> install ${red}[kubernetes]${no_color} profile: ${red}$INSTALL_KUBERNETES${no_color}
  -> install ${red}[security]${no_color} profile: ${red}$INSTALL_SECURITY${no_color}\n"

export FULL_MODE_SETUP=$FULL_MODE_SETUP
export SUDO=$SUDO
export SSH_PORT=$SSH_PORT
export SSH_ALLOWED_USERS=$SSH_ALLOWED_USERS
export CREATE_USER=${CREATE_USER:-}
export SSH_NOPASSWD=${SSH_NOPASSWD:-false}
export COPY_ROOT_SSH_KEY=${COPY_ROOT_SSH_KEY:-true}

# Update apt
printf '%b' "\n${red}${i}.${no_color} Update apt\n\n"
$SUDO apt-get update -qq || printf '%b' "\n${red}[warning]${no_color} apt update failed (non-fatal), continuing...\n\n"
i=$((i + 1))

# Apply security upgrades
printf '%b' "\n${red}${i}.${no_color} Apply security upgrades\n\n"
$SUDO apt-get upgrade -y --no-install-recommends "${APT_KEEP_CONF[@]}" || printf '%b' "\n${red}[warning]${no_color} apt upgrade failed (non-fatal), continuing...\n\n"
i=$((i + 1))

# Install common
printf '%b' "\n${red}${i}.${no_color} Install commons\n\n"
$SUDO apt-get install -y --no-install-recommends "${APT_KEEP_CONF[@]}" \
  ca-certificates \
  curl \
  gnupg \
  gzip \
  jq \
  unzip \
  wget \
  xz-utils \
  git \
  build-essential
i=$((i + 1))

# Install oh-my-zsh
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  printf '%b' "\n${red}${i}.${no_color} Install oh-my-zsh\n\n"
  i=$((i + 1))

  $SUDO apt-get install -y --no-install-recommends "${APT_KEEP_CONF[@]}" zsh
  # Cloned at a pinned commit, no installer script (os/helpers/oh-my-zsh.sh).
  # shellcheck source=../helpers/oh-my-zsh.sh
  source "$HELPERS_DIR/oh-my-zsh.sh"
  install_oh_my_zsh
fi


# Install base profile
if [[ "$INSTALL_BASE" = "true" ]]; then
  printf '%b' "\n${red}${i}.${no_color} Install base profile\n\n"
  i=$((i + 1))

  bash "$SCRIPT_PATH/setup-base.sh"

  # Install proto (pinned release, SHA-256 checked) and configure shell integration
  bash "$HELPERS_DIR/proto.sh"
fi


# Create non-root user if requested (must run BEFORE security disables root login)
if [[ -n "${CREATE_USER:-}" ]]; then
  printf '%b' "\n${red}${i}.${no_color} Create user '${CREATE_USER}'\n\n"
  i=$((i + 1))

  bash "$SCRIPT_PATH/setup-user.sh"
fi


# Install kubernetes profile
if [[ "$INSTALL_KUBERNETES" = "true" ]]; then
  printf '%b' "\n${red}${i}.${no_color} Install kubernetes profile\n\n"
  i=$((i + 1))

  bash "$SCRIPT_PATH/setup-kubernetes.sh"
fi


# Install security profile
if [[ "$INSTALL_SECURITY" = "true" ]]; then
  printf '%b' "\n${red}${i}.${no_color} Install security profile\n\n"
  i=$((i + 1))

  bash "$SCRIPT_PATH/setup-security.sh"
fi


# Shared symlink helpers (backup_if_exists, link_with_backup, link_shared_configs)
# shellcheck source=../helpers/links.sh
source "$HELPERS_DIR/links.sh"
# Shared "link dotfiles" post-steps (create_allowed_signers, create_local_stubs,
# install_vscode_config) — kept in sync with os/macos/init.sh.
# shellcheck source=../helpers/dotfiles.sh
source "$HELPERS_DIR/dotfiles.sh"

# Link dotfiles
if [[ "$COPY_DOTFILES" = "true" ]]; then
  printf '%b' "\n${red}${i}.${no_color} Link dotfiles\n\n"
  i=$((i + 1))

  mkdir -p "$HOME/.config"
  link_shared_configs "$CONFIG_DIR"

  # SSH allowed_signers and per-machine override stubs — shared with
  # os/macos/init.sh via os/helpers/dotfiles.sh.
  create_allowed_signers
  create_local_stubs

  # Install proto (pinned release, SHA-256 checked) and configure shell
  # integration, unless the base profile of this run already did.
  [[ "$INSTALL_BASE" = "true" ]] || bash "$HELPERS_DIR/proto.sh"

  # VS Code config (Linux user dir) — shared helper from dotfiles.sh.
  install_vscode_config "$CONFIG_DIR" "$HOME/.config/Code/User"
fi


# Install cli completions
if [[ "$INSTALL_COMPLETIONS" = "true" ]]; then
  printf '%b' "\n${red}${i}.${no_color} Install cli completions\n\n"
  i=$((i + 1))

  bash "$HELPERS_DIR/completions.sh"
  # Shared with the other init script (os/helpers/oh-my-zsh.sh).
  # shellcheck source=../helpers/oh-my-zsh.sh
  source "$HELPERS_DIR/oh-my-zsh.sh"
  setup_zsh_completions
fi


printf '%b' "\n${red}Done!${no_color} Setup complete.\n\n"
