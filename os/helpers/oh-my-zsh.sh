#!/usr/bin/env bash
# Install oh-my-zsh and the zsh-completions plugin by cloning each at a pinned
# commit. No installer script is fetched or run. Sourced by the OS init
# scripts, never executed.

red="${red:-}"
no_color="${no_color:-}"

# shellcheck source=fetch.sh
source "$( cd -- "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd -P )/fetch.sh"

# install_oh_my_zsh
# Clone oh-my-zsh into ~/.oh-my-zsh at the commit pinned here (it ships no
# release tags). With its shell switch and .zshrc steps off, the official
# installer only clones the repository, and it clones whatever `master` holds.
# oh-my-zsh updates itself from master afterwards.
# Renovate bumps the commit below to master's head (renovate.json); read the
# changes before merging: https://github.com/ohmyzsh/ohmyzsh/compare/<commit>...master
install_oh_my_zsh() {
  # renovate: datasource=git-refs depName=https://github.com/ohmyzsh/ohmyzsh currentValue=master
  local commit="c0140703a53eb0d22be44f7bac318d0baacc927c"
  # oh-my-zsh.remote and oh-my-zsh.branch are what its updater reads.
  clone_at_commit oh-my-zsh https://github.com/ohmyzsh/ohmyzsh.git "$commit" "$HOME/.oh-my-zsh" \
    oh-my-zsh.remote=origin oh-my-zsh.branch=master
}

# install_zsh_completions <dest>
# Clone the zsh-completions plugin into <dest> at the commit pinned here; it is
# sourced by every shell, so its default branch is not taken as is.
# Renovate bumps the commit below to master's head (renovate.json); read the
# changes before merging: https://github.com/zsh-users/zsh-completions/compare/<commit>...master
install_zsh_completions() {
  # renovate: datasource=git-refs depName=https://github.com/zsh-users/zsh-completions currentValue=master
  local commit="989b23277ab33e8d5e82df6aed936e846db9d8b8"
  clone_at_commit zsh-completions https://github.com/zsh-users/zsh-completions.git "$commit" "$1"
}

# setup_zsh_completions
# The completions step of both init scripts: clone zsh-completions into
# oh-my-zsh's custom plugins, unless it is there. config/zsh/.zshrc adds it to
# fpath whenever that directory exists: ~/.zshrc is not edited.
setup_zsh_completions() {
  local plugin="${ZSH_CUSTOM:-${ZSH:-$HOME/.oh-my-zsh}/custom}/plugins/zsh-completions"
  if [ ! -d "$plugin" ]; then
    install_zsh_completions "$plugin" || return 1
  else
    printf '%b' "${red}[completions]${no_color} zsh-completions already present — skipping clone.\n"
  fi
}
