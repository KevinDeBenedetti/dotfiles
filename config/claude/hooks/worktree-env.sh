#!/usr/bin/env bash
# Claude Code SessionStart hook — when a session starts in a linked worktree
# (`claude --worktree <name>`), link the main checkout's env files into it
# through ~/.config/dotfiles/worktree-env.sh (`wt env`, config/shell/). Claude
# cannot do it itself: the sandbox denies writing **/.env and **/.env.*, and a
# link is a write at that path.
#
# Returns one line of `additionalContext` naming the files it linked and, at
# startup only, those it kept (a regular file or another link already there),
# and nothing when there was nothing to do: in the main checkout, outside git,
# without the script, or on a second run (resume, /clear, compaction). Never
# reads a file's content, never blocks the session, always exits 0.

set -uo pipefail

input=$(cat)

command -v jq >/dev/null 2>&1 || exit 0
script="$HOME/.config/dotfiles/worktree-env.sh"
[ -x "$script" ] || exit 0

dir=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
start=$(printf '%s' "$input" | jq -r '.source // "startup"' 2>/dev/null)
[ -n "$dir" ] || dir=$PWD
git_dir=$(git -C "$dir" rev-parse --path-format=absolute --git-dir 2>/dev/null) || exit 0
common_dir=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || exit 0
[ "$git_dir" != "$common_dir" ] || exit 0

out=$(cd "$dir" && "$script" -q 2>/dev/null) || true

# names <word> — the files of the script's "<word> <file>" lines, as `a`, `b`.
names() { awk -v w="$1" '$1 == w { sub(/^[^ ]+ /, ""); printf "%s`%s`", (n++ ? ", " : ""), $0 }' <<<"$out"; }
linked=$(names linked)
kept=""
# A kept file stays kept: named once, when the session starts.
[ "$start" = startup ] && kept=$(names kept)
[ -n "$linked$kept" ] || exit 0

ctx="Worktree env (dotfiles hook):"
[ -n "$linked" ] && ctx+=" linked $linked from the main checkout into this worktree."
[ -n "$kept" ] && ctx+=" kept $kept: already there as a regular file or another link, not the main checkout's."
ctx+=" Never read, copy or write the env files, through the link either; a value specific to this worktree goes on the command line (\`PORT=<port> <dev command>\`)."
jq -n --arg c "$ctx" '{hookSpecificOutput: {hookEventName: "SessionStart", additionalContext: $c}}'
exit 0
