#!/usr/bin/env bash
#
# allowed-signers.sh — add the git signing key to ~/.ssh/allowed_signers, with
# the git email, as the install does (create_allowed_signers in
# os/helpers/dotfiles.sh). Run it again after setting user.email or
# user.signingkey in ~/.gitconfig.local: on a first install that file is still
# the empty stub.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../os/helpers/dotfiles.sh
source "$REPO_ROOT/os/helpers/dotfiles.sh"
create_allowed_signers
