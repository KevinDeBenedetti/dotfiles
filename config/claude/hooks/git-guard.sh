#!/usr/bin/env bash
# PreToolUse guard of the git and GitHub steps an agent takes itself: it
# commits on a branch of its own, pushes that branch and opens the pull
# request; the owner reviews and merges. Shared by Claude Code
# (config/claude/settings.json) and VS Code Copilot (config/copilot/hooks/
# agent-guard.sh runs it; config/copilot/hooks/git-guard.sh links here).
#
# Denies, with the reason:
#   - a commit that skips the hooks (`--no-verify`, `-n`);
#   - a push that skips the hooks, forces (`--force`, `-f`, `+<refspec>`),
#     pushes every ref (`--all`, `--branches`, `--mirror`), tags (`--tags`,
#     `--follow-tags`, `refs/tags/…`, or a short name that is a tag of the
#     repository or one a `git tag` earlier in the command creates) or
#     deletes (`--delete`, `-d`, `--prune`, `:<branch>`); `--force-with-lease`
#     stays allowed, for a rebased branch;
#   - a push that does not name its remote and branch, or that targets a
#     shared branch (main, master, dev, develop) or HEAD;
#   - every merge of a pull request: `gh pr merge`, and the `gh api` merge
#     endpoints and mutations (`…/merge`, `…/merges`, auto-merge);
#   - every approval of a pull request: `gh pr review --approve` (`-a`), and
#     the `gh api` reviews that carry `APPROVE` (`…/pulls/<n>/reviews`,
#     `addPullRequestReview`, `submitPullRequestReview`); a review that
#     comments or requests changes stays allowed.
#
# Reads the tool call on stdin, prints the deny decision or nothing; always
# exits 0. Like the other hooks it catches the agent's own forms, wrapped ones
# included (`bash -c "…"`, `$(…)`, `git -C <dir>`), not a determined bypass:
# it reads the command line only (a review sent from a file with `gh api
# --input` passes), and the GitHub ruleset of the default branch is the
# server-side boundary.
# Runs under macOS /bin/bash 3.2: no mapfile, no associative array.

set -uo pipefail

SHARED_BRANCHES=" main master dev develop HEAD @ "

input=$(cat)
command -v jq >/dev/null 2>&1 || exit 0
cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // .tool_input.cmd // empty' 2>/dev/null)
[ -n "$cmd" ] || exit 0
# The session's directory, where a push without `git -C` runs.
cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
# Names a `git tag` earlier in the same command creates, and the `-C`
# directory of the git call being read.
NEW_TAGS=" "
gdir=""

deny() {
  jq -n --arg r "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse",
    permissionDecision: "deny", permissionDecisionReason: $r}}'
  exit 0
}

GH_API='(^|[^[:alnum:]_.-])gh[[:space:]]+api([[:space:]]|$)'

# Merges and approvals first: they are matched on the whole command line.
if grep -qE '(^|[^[:alnum:]_.-])gh[[:space:]]+pr[[:space:]]+merge([^[:alnum:]_-]|$)' <<<"$cmd"; then
  deny "merging a pull request is done by the owner (git-guard)"
fi
if grep -qE "$GH_API" <<<"$cmd" \
  && grep -qE '/merges?([^[:alnum:]_-]|$)|mergePullRequest|enablePullRequestAutoMerge|mergeBranch|auto_merge' <<<"$cmd"; then
  deny "merging a pull request is done by the owner (git-guard)"
fi
# A review through the API: its endpoint or mutation, and the APPROVE event
# (not APPROVED, a state read).
if grep -qE "$GH_API" <<<"$cmd" \
  && grep -qE '/reviews([^[:alnum:]_-]|$)|addPullRequestReview|submitPullRequestReview' <<<"$cmd" \
  && grep -qE '(^|[^[:alnum:]_])APPROVE([^[:alnum:]_]|$)' <<<"$cmd"; then
  deny "approving a pull request is done by the owner (git-guard)"
fi
# `gh pr review` approves with --approve, or -a alone or first in a cluster
# of short flags (-ab <body>, -aR <repo>). Searched from `gh pr review` to the
# end of the command, as one line with its quotes, separators and line
# continuations blanked: a body before the flag may hold `;`, `(`, line breaks
# or a heredoc. A body that spells such a flag out is refused too: pass it
# with --body-file.
flat=$(printf '%s\n' "$cmd" | tr '\n\t;&|()`"\\' '          ' | tr "'" ' ')
if grep -qE '(^|[^[:alnum:]_.-])gh[[:space:]]+pr[[:space:]]+((-R|--repo)[=[:space:]]?[^[:space:]]+[[:space:]]+)*review[[:space:]](.*[[:space:]])?(--approve(=[^[:space:]]*)?|-a[^[:space:]]*)([[:space:]]|$)' <<<"$flat"; then
  deny "approving a pull request is done by the owner (git-guard)"
fi

# One simple command per line: separators, subshells, substitutions and
# quotes become line breaks or spaces, so `bash -c "git push"` is a line too.
segments=$(printf '%s\n' "$cmd" | tr ';&|()`"' '\n\n\n\n\n\n ' | tr "'" ' ')

# is_tag <name>: a tag the same command creates, or one of the repository the
# push runs in (`git -C`, else the session's directory). show-ref reads one
# exact ref: no revision syntax (`v1~0`), and it runs nothing of the
# repository's config. A lookup that fails (no repository) finds no tag.
is_tag() {
  local dir="${gdir:-${cwd:-.}}"
  case "$NEW_TAGS" in *" $1 "*) return 0 ;; esac
  case "$dir" in /*) ;; *) [ -n "$cwd" ] && dir="$cwd/$dir" ;; esac
  git -C "$dir" show-ref --verify -q "refs/tags/$1" 2>/dev/null
}

# add_gdir <dir>: a `git -C <dir>`, `~` and `$HOME` expanded; a relative one
# chains on the one before, as git does.
add_gdir() {
  local d="$1"
  case "$d" in
    \~ | \~/*) d="$HOME${d#\~}" ;;
    '$HOME' | '$HOME/'*) d="$HOME${d#\$HOME}" ;;
    '${HOME}' | '${HOME}/'*) d="$HOME${d#\$\{HOME\}}" ;;
  esac
  case "$d" in
    /*) gdir="$d" ;;
    *) gdir="${gdir:+$gdir/}$d" ;;
  esac
}

# note_tags <args…>: the arguments after `tag`. The name is the first word
# that is neither an option nor an option's value; a listing, deletion or
# check before it creates nothing. A message split on its spaces is skipped
# as the -m value's first word only: a message before the name may yield a
# wrong name, never hide the real one when it comes first.
note_tags() {
  local a skip=0
  for a in "$@"; do
    if [ "$skip" = 1 ]; then skip=0; continue; fi
    case "$a" in
      -l | --list | -d | --delete | -v | --verify | --contains | --no-contains | --merged | --no-merged | --points-at) return ;;
      -m | -F | -u | --message | --file | --local-user | --cleanup | --sort | --format) skip=1 ;;
      -*) ;;
      *) NEW_TAGS="$NEW_TAGS$a "; return ;;
    esac
  done
}

# check_push <args…>: the arguments after `push`.
check_push() {
  local a n dst src npos=0 skip=0 refs=""
  for a in "$@"; do
    if [ "$skip" = 1 ]; then skip=0; continue; fi
    case "$a" in
      --force-with-lease | --force-with-lease=* | --force-if-includes) ;;
      --no-verify) deny "a push runs the repository's hooks: --no-verify is blocked (git-guard)" ;;
      --force | --mirror | --all | --branches | --tags | --follow-tags | --delete | --prune)
        deny "git push $a is done by the owner (git-guard)" ;;
      -o | --push-option | --repo | --receive-pack | --exec) skip=1 ;;
      --*) ;;
      -*[fd]*) deny "git push $a (force or delete) is done by the owner (git-guard)" ;;
      -*) ;;
      *)
        npos=$((npos + 1))
        [ "$npos" -gt 1 ] && refs="$refs $a"
        ;;
    esac
  done
  [ -n "$refs" ] || deny "name the remote and the branch of your own: git push -u origin <branch> (git-guard)"
  for a in $refs; do
    case "$a" in
      +*) deny "a forced refspec ($a) is done by the owner (git-guard)" ;;
    esac
    dst="${a##*:}"
    src="$a"
    case "$a" in
      *:*)
        src="${a%%:*}"
        [ -n "$src" ] || deny "deleting a remote branch ($a) is done by the owner (git-guard)"
        ;;
    esac
    # A tag as the source or the destination: by its full ref
    # (refs/tags/v1:x), its `tags/` form, or its short name (v1.0.0).
    for n in "$src" "$dst"; do
      case "$n" in
        refs/tags/* | tags/*) deny "pushing a tag ($n) is done by the owner (git-guard)" ;;
        refs/* | HEAD | @) continue ;;
      esac
      is_tag "$n" && deny "pushing a tag ($n) is done by the owner (git-guard)"
      [ "$src" = "$dst" ] && break
    done
    case "$dst" in
      refs/tags/*) deny "pushing a tag ($a) is done by the owner (git-guard)" ;;
      refs/heads/*) dst="${dst#refs/heads/}" ;;
      refs/*) deny "pushing $a is done by the owner (git-guard)" ;;
    esac
    case "$SHARED_BRANCHES" in
      *" $dst "*) deny "pushing to $dst is done by the owner: push a branch of your own and open a pull request (git-guard)" ;;
    esac
  done
}

# check_commit <args…>: the arguments after `commit`.
check_commit() {
  local a
  for a in "$@"; do
    case "$a" in
      --no-verify | -n) deny "a commit runs the repository's hooks: --no-verify is blocked (git-guard)" ;;
    esac
  done
}

while IFS= read -r line; do
  # Word splitting on purpose: one word per argument (quotes are gone).
  # shellcheck disable=SC2086
  set -f; set -- $line; set +f
  while [ "$#" -gt 0 ]; do
    case "$1" in
      git | */git) ;;
      *) shift; continue ;;
    esac
    shift
    gdir=""
    # git's global options, the value-taking ones with their argument.
    while [ "$#" -gt 0 ]; do
      case "$1" in
        -C) shift; [ "$#" -gt 0 ] && { add_gdir "$1"; shift; } ;;
        -c | --git-dir | --work-tree | --namespace | --exec-path | --config-env) shift; [ "$#" -gt 0 ] && shift ;;
        -*) shift ;;
        *) break ;;
      esac
    done
    [ "$#" -gt 0 ] || break
    case "$1" in
      push) shift; check_push "$@"; break ;;
      commit) shift; check_commit "$@"; break ;;
      tag) shift; note_tags "$@"; break ;;
    esac
  done
done <<<"$segments"

exit 0
