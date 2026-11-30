#!/usr/bin/env bash
#
# brew-audit.sh — check that every Homebrew formula and cask the macOS scripts
# install still exists and is neither disabled nor deprecated. homebrew-core
# disables a formula without any change in this repository (terraform did), and
# `brew install` then stops the `set -e` profile on the next fresh install.
#
# Usage:
#   scripts/brew-audit.sh          query `brew info` and fail on a bad name
#   scripts/brew-audit.sh --list   print the names found ("formula <name>" or
#                                  "cask <name>"), without calling brew
#
# Names are read from os/macos/*.sh: the `brew install --formula|--cask` lists
# (backslash-continued), `for pkg|cask in …` loops and literal `install_cask` /
# `install_formula` calls. A name built from a variable is not followed.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MACOS_DIR="${BREW_AUDIT_DIR:-$REPO_ROOT/os/macos}"

# list_names: one "<kind> <name>" line per name, sorted and unique.
list_names() {
  awk '
    function emit(kind, start,   n, k) {
      for (k = start; k <= NF; k++) {
        if ($k == "\\") continue
        if ($k ~ /^[-$"]/ || $k ~ /^(;|do|done)$/) return
        print kind, $k
      }
    }
    # Continuation of a `brew install` list.
    cont != "" { emit(cont, 1); cont = ($NF == "\\") ? cont : ""; next }
    /brew install --(formula|cask)/ {
      kind = ($0 ~ /--cask/) ? "cask" : "formula"
      for (f = 1; f <= NF; f++) if ($f ~ /^--(formula|cask)$/) break
      start = f + 1
      while (start <= NF && $start ~ /^--/) start++
      emit(kind, start)
      cont = ($NF == "\\") ? kind : ""
      next
    }
    # for pkg in a b c; do install_formula "$pkg" / for cask in …
    /^[[:space:]]*for (pkg|cask) in / {
      kind = ($2 == "cask") ? "cask" : "formula"
      line = $0; sub(/^[[:space:]]*for [a-z]+ in /, "", line); sub(/;.*/, "", line)
      n = split(line, w, /[[:space:]]+/)
      for (k = 1; k <= n; k++) if (w[k] != "") print kind, w[k]
      next
    }
    /^[[:space:]]*install_(cask|formula) [a-z]/ {
      kind = ($1 == "install_cask") ? "cask" : "formula"
      print kind, $2
    }
  ' "$MACOS_DIR"/*.sh | sort -u
}

audit() {
  local names formulae=() casks=() taps=() kind name bad

  names=$(list_names)
  while read -r kind name; do
    [ -n "$name" ] || continue
    if [ "$kind" = cask ]; then casks+=("$name"); else formulae+=("$name"); fi
    # A qualified name (user/tap/formula) needs its tap first.
    case "$name" in */*/*) taps+=("${name%/*}") ;; esac
  done <<<"$names"

  if [ "${#taps[@]}" -gt 0 ]; then
    printf '%s\n' "${taps[@]}" | sort -u | while read -r tap; do brew tap "$tap"; done
  fi

  # `brew info` fails on an unknown (removed or renamed) name.
  bad=$(
    {
      # Bash 3.2 (macOS) fails on an empty array under set -u: test the length.
      if [ "${#formulae[@]}" -gt 0 ]; then brew info --json=v2 --formula "${formulae[@]}"; fi
      if [ "${#casks[@]}" -gt 0 ]; then brew info --json=v2 --cask "${casks[@]}"; fi
    } | jq -r '
      (.formulae[]? | select(.disabled or .deprecated) | "formula \(.full_name): \(if .disabled then "disabled" else "deprecated" end)"),
      (.casks[]? | select(.disabled or .deprecated) | "cask \(.token): \(if .disabled then "disabled" else "deprecated" end)")'
  )

  if [ -n "$bad" ]; then
    printf '%s\n' "$bad" | sed 's/^/::error::/'
    return 1
  fi
  printf 'brew-audit: %d formulae and %d casks are available.\n' "${#formulae[@]}" "${#casks[@]}"
}

case "${1:-}" in
  --list) list_names ;;
  "") audit ;;
  *) echo "usage: $0 [--list]" >&2; exit 2 ;;
esac
