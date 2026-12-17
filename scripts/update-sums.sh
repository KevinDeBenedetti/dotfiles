#!/usr/bin/env bash
#
# update-sums.sh — rewrite the SHA-256 pinned next to each pinned release or
# commit, from the version or commit pinned beside it. Renovate bumps the
# version (renovate.json) but not the sums, and the install refuses a download
# whose sum does not match: run it on the branch of Renovate's pull request
# and push the result as a new commit
# (docs/getting-started.md#pinned-sha-256-sums).
#
# Usage: scripts/update-sums.sh
#   Prints one line per sum it changed; exits non-zero, writing nothing for
#   that pin, when a sum cannot be read.
#
# Sources: the `digest` of each GitHub release asset (gh api), helm's
# .sha256sum files, and the Homebrew installer script itself.

set -euo pipefail

ROOT="${UPDATE_SUMS_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

# fn_body <file> <function>: the lines of <function>, from its name to its `}`.
fn_body() { sed -n "/^$2() {/,/^}/p" "$1"; }

# pinned <file> <function> <local name>: the value of `local <name>="…"`.
pinned() {
  fn_body "$1" "$2" | sed -n "s/^[[:space:]]*local $3=\"\([^\"]*\)\".*/\1/p" | head -n1
}

# release_digest <owner/repo> <tag> <asset>: the asset's SHA-256, as GitHub
# computed it on upload.
release_digest() {
  gh api "repos/$1/releases/tags/$2" \
    --jq ".assets[] | select(.name == \"$3\") | .digest" | sed 's/^sha256://'
}

sha256_of_stdin() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi | awk '{ print $1 }'
}

# set_sum <file> <function> <case label | -> <sum>: rewrite the sha256="…" of
# the `<label>)` line inside <function>, or its `local sha256="…"` with `-`.
set_sum() {
  local file="$1" fn="$2" label="$3" sum="$4" old new
  if ! [[ "$sum" =~ ^[0-9a-f]{64}$ ]]; then
    echo "update-sums: no SHA-256 for $fn ${label/#-/}: got '$sum'" >&2
    return 1
  fi
  # Rewritten in memory, no temp file: the file is replaced only by a
  # complete rendering of itself, never by an empty or partial one.
  old=$(cat "$file") || return 1
  [ -n "$old" ] || { echo "update-sums: $file is empty" >&2; return 1; }
  new=$(awk -v fn="$fn" -v label="$label" -v sum="$sum" '
    $0 ~ "^" fn "\\(\\) \\{" { inside = 1 }
    inside && ((label == "-" && $0 ~ /^[[:space:]]*local sha256="/) ||
               (label != "-" && $0 ~ "^[[:space:]]*" label "\\)")) {
      sub(/sha256="[0-9a-f]*"/, "sha256=\"" sum "\"")
    }
    inside && /^}/ { inside = 0 }
    { print }
  ' <<<"$old") || return 1
  [ "$(wc -l <<<"$new")" -eq "$(wc -l <<<"$old")" ] || return 1
  if [ "$new" != "$old" ]; then
    printf '%s\n' "$new" >"$file"
    echo "updated $fn ${label/#-/installer}: $sum"
  fi
}

update_helm() {
  local failed=0 f="$ROOT/os/debian/setup-kubernetes.sh" v arch
  v=$(pinned "$f" install_helm version)
  for arch in amd64 arm64; do
    set_sum "$f" install_helm "$arch" \
      "$(curl -fsSL "https://get.helm.sh/helm-${v}-linux-${arch}.tar.gz.sha256sum" | awk '{ print $1 }')" || failed=1
  done
  return "$failed"
}

update_k9s() {
  local failed=0 f="$ROOT/os/debian/setup-kubernetes.sh" v arch
  v=$(pinned "$f" install_k9s version)
  for arch in amd64 arm64; do
    set_sum "$f" install_k9s "$arch" "$(release_digest derailed/k9s "$v" "k9s_linux_${arch}.deb")" || failed=1
  done
  return "$failed"
}

update_gcm() {
  local failed=0 f="$ROOT/os/debian/setup-base.sh" v arch asset_arch
  v=$(pinned "$f" install_gcm version)
  for arch in amd64 arm64; do
    asset_arch=$arch
    [ "$arch" = amd64 ] && asset_arch=x64
    set_sum "$f" install_gcm "$arch" \
      "$(release_digest git-ecosystem/git-credential-manager "$v" "gcm-linux-${asset_arch}-${v#v}.deb")" || failed=1
  done
  return "$failed"
}

update_proto() {
  local failed=0 f="$ROOT/os/helpers/proto.sh" v target
  v=$(pinned "$f" install_proto version)
  for target in x86_64-unknown-linux-gnu aarch64-unknown-linux-gnu aarch64-apple-darwin x86_64-apple-darwin; do
    set_sum "$f" install_proto "$target" \
      "$(release_digest moonrepo/proto "$v" "proto_cli-${target}.tar.xz")" || failed=1
  done
  return "$failed"
}

update_homebrew() {
  local f="$ROOT/os/helpers/homebrew.sh" commit
  commit=$(pinned "$f" install_homebrew commit)
  set_sum "$f" install_homebrew - \
    "$(curl -fsSL "https://raw.githubusercontent.com/Homebrew/install/${commit}/install.sh" | sha256_of_stdin)"
}

# Called in an `||` list, a function runs without set -e: each records its
# own failures and returns them, so one bad sum fails the run.
rc=0
for pin in helm k9s gcm proto homebrew; do
  "update_$pin" || rc=1
done
exit "$rc"
