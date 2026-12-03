#!/usr/bin/env bash
#
# worktree-env.sh — link the env files of a repository's main checkout into
# the linked worktree it runs in, so every worktree shares one copy of them.
# Used by `wt env` (functions.sh) and by the Claude Code SessionStart hook
# config/claude/hooks/worktree-env.sh.
#
# Usage: worktree-env.sh [-q] [<file>...]
#
# The files, relative to the repository root: the arguments, else
# `git config dotfiles.worktreeEnv` (space-separated, per repository), else
# `.env .env.local`. Only those the main checkout has are linked. A file the
# worktree already has (a regular file, such as a .worktreeinclude copy, or a
# link elsewhere) is kept, never overwritten.
#
# Output, one line per file, for the hook to parse:
#   linked <file>   the link was created
#   kept <file>     something other than this link is already there
# A file already linked prints nothing, so a second run is silent. -q silences
# the other messages (not in a linked worktree, outside git). The files are
# never read: only their names are tested.

set -euo pipefail

quiet=false
case "${1:-}" in
  -h | --help)
    sed -n '3,/^$/s/^# \{0,1\}//p' "$0"
    exit 0
    ;;
  -q | --quiet)
    quiet=true
    shift
    ;;
esac

say() { [ "$quiet" = true ] || echo "worktree-env: $*" >&2; }

if ! top=$(git rev-parse --show-toplevel 2>/dev/null); then
  say "not in a git repository"
  [ "$quiet" = true ] && exit 0
  exit 1
fi
git_dir=$(git rev-parse --path-format=absolute --git-dir)
common_dir=$(git rev-parse --path-format=absolute --git-common-dir)
if [ "$git_dir" = "$common_dir" ]; then
  say "$top is the main checkout: nothing to link"
  exit 0
fi
# The main checkout holds the common directory as its .git; a bare repository
# has no checkout to link from.
if [ "$(basename "$common_dir")" != .git ]; then
  say "no main checkout for $common_dir: nothing to link"
  exit 0
fi
main=$(dirname "$common_dir")

files=("$@")
if [ "${#files[@]}" -eq 0 ]; then
  read -r -a files <<<"$(git config --get dotfiles.worktreeEnv || echo .env .env.local)"
fi

for f in "${files[@]}"; do
  src="$main/$f" dest="$top/$f"
  [ -f "$src" ] || continue
  # -L first: a dangling link is no -e, and must be kept all the same.
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    continue
  elif [ -L "$dest" ] || [ -e "$dest" ]; then
    echo "kept $f"
  elif ln -s "$src" "$dest"; then
    echo "linked $f"
  fi
done
