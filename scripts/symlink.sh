#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="$DOTFILES_DIR/config"

# shellcheck source=../os/helpers/links.sh
source "$DOTFILES_DIR/os/helpers/links.sh"

echo "🔗 Creating symlinks..."

# Everything shared with the OS init scripts (zsh, git, proto, shell, claude, ssh, …)
link_shared_configs "$CONFIG_DIR"

echo "✅ Symlinks created"
