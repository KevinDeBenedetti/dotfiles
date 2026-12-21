#!/usr/bin/env bash

set -euo pipefail

# Colorize terminal
red='\e[0;31m'
no_color='\033[0m'

# Default so `set -u` doesn't trip when run standalone (init.sh exports it)
FULL_MODE_SETUP="${FULL_MODE_SETUP:-false}"

# Install a cask, adopting any existing manually-installed app into Homebrew management
install_cask() {
  if brew list --cask "$1" &>/dev/null; then
    printf '%b' "${red}[base]${no_color} $1 already managed by Homebrew — skipping.\n"
  else
    # --adopt takes ownership of apps already present in /Applications
    # without re-downloading or reinstalling them
    brew install --cask --adopt "$1"
  fi
}


install_lite_setup() {
  # Install homebrew cli packages
  printf '%b' "\n\n${red}[base] =>${no_color} Install homebrew packages (cli)\n\n"
  brew install --formula \
    ansible \
    cheat \
    direnv \
    fzf \
    gettext \
    gh \
    helm \
    kubectl \
    rtk \
    sshs \
    starship \
    tree \
    watch \
    yq \
    rsync

  # Terraform comes from HashiCorp's own tap: homebrew-core disabled its
  # formula when the licence changed to BUSL. The qualified name taps it.
  brew install --formula hashicorp/tap/terraform

  # Git Credential Manager: config/git/.gitconfig sets `credential.helper =
  # manager`. Its installer runs `git-credential-manager configure`, which
  # writes to ~/.gitconfig: harmless on a fresh machine (profiles run before
  # the dotfiles are linked); on a machine already linked, `git diff` the
  # linked config/git/.gitconfig afterwards.
  install_cask git-credential-manager

  # The Nerd Font of the Terminal.app profiles (config/terminal/) and of the
  # iTerm2 profile (config/iterm2/)
  install_cask font-jetbrains-mono-nerd-font

  # iTerm2: its profile is config/iterm2/catppuccin.json
  install_cask iterm2
}

install_additional_setup() {
  # Install homebrew cli packages
  printf '%b' "\n\n${red}[base] =>${no_color} Install homebrew packages (cli)\n\n"
  brew install --formula \
    k9s \
    lazydocker \
    lazygit \
    nmap

  # Install homebrew graphic app packages
  printf '%b' "\n\n${red}[base] =>${no_color} Install homebrew packages (graphic)\n\n"
  for cask in brave-browser firefox insomnia mattermost openvpn-connect docker-desktop; do
    install_cask "$cask"
  done
}


# Install lite setup
install_lite_setup

# Install full setup
if [ "$FULL_MODE_SETUP" = "true" ]; then
  install_additional_setup
fi
