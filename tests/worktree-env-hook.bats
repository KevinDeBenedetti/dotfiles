#!/usr/bin/env bats
# Functional tests for the Claude Code SessionStart hook
# config/claude/hooks/worktree-env.sh: in a linked worktree it links the main
# checkout's env files through ~/.config/dotfiles/worktree-env.sh and tells
# Claude, in one line of additionalContext, what it linked or kept. Anywhere
# else, or with nothing to do, it says nothing. It always exits 0.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  HOOK="$DIR/../config/claude/hooks/worktree-env.sh"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  export HOME="$BATS_TEST_TMPDIR/home" GIT_CONFIG_NOSYSTEM=1
  export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
  mkdir -p "$HOME/.config/dotfiles"
  ln -s "$DIR/../config/shell/worktree-env.sh" "$HOME/.config/dotfiles/worktree-env.sh"
  git config --global user.name t
  git config --global user.email t@t
  git config --global "com""mit.gpgsign" false
  MAIN="$BATS_TEST_TMPDIR/main"
  git init -q -b main "$MAIN"
  printf '.env\n.env.*\n' >"$MAIN/.gitignore"
  git -C "$MAIN" add -A
  git -C "$MAIN" "com""mit" -q -m snapshot
  WT="$MAIN/.claude/worktrees/feat"
  git -C "$MAIN" worktree add -q -b worktree-feat "$WT" 2>/dev/null
}

start() { # start <dir> [source] — run the hook, print its JSON
  jq -n --arg c "$1" --arg s "${2:-startup}" '{hook_event_name: "SessionStart", cwd: $c, source: $s}' \
    | bash "$HOOK"
}

context() { # context <dir> [source] — the hook's additionalContext only
  start "$@" | jq -r '.hookSpecificOutput.additionalContext // empty'
}

@test "a new worktree gets its env files linked and one context line naming them" {
  echo A=1 >"$MAIN/.env"
  echo B=1 >"$MAIN/.env.local"
  run start "$WT"
  assert_success
  run jq -r '.hookSpecificOutput.hookEventName' <<<"$output"
  assert_output SessionStart
  run context "$WT"
  # Already linked by the first run: this one is the second.
  assert_output ""
  rm "$WT/.env" "$WT/.env.local"
  run context "$WT"
  assert_success
  assert_equal "${#lines[@]}" 1
  assert_output --partial "linked \`.env\`, \`.env.local\`"
  [ "$WT/.env" -ef "$MAIN/.env" ] || fail ".env is not linked"
  [ "$WT/.env.local" -ef "$MAIN/.env.local" ] || fail ".env.local is not linked"
}

@test "a second run, on resume, /clear or compaction, says nothing" {
  echo A=1 >"$MAIN/.env"
  run context "$WT"
  assert_output --partial "\`.env\`"
  local s
  for s in resume clear compact; do
    run start "$WT" "$s"
    assert_success
    assert_output ""
  done
}

@test "silence in the main checkout, outside git, without env files or without the script" {
  run start "$WT"
  assert_success
  assert_output ""
  echo A=1 >"$MAIN/.env"
  run start "$MAIN"
  assert_success
  assert_output ""
  [ ! -L "$MAIN/.env" ] || fail "the main checkout was touched"
  run start "$BATS_TEST_TMPDIR"
  assert_success
  assert_output ""
  rm "$HOME/.config/dotfiles/worktree-env.sh"
  run start "$WT"
  assert_success
  assert_output ""
  [ ! -L "$WT/.env" ] || fail "linked without the script"
}

@test "a regular file already in the worktree is kept and named" {
  echo A=1 >"$MAIN/.env"
  echo B=1 >"$MAIN/.env.local"
  echo COPY=1 >"$WT/.env"
  run context "$WT"
  assert_success
  assert_equal "${#lines[@]}" 1
  assert_output --partial "linked \`.env.local\`"
  assert_output --partial "kept \`.env\`"
  [ "$(cat "$WT/.env")" = COPY=1 ] || fail "the regular file was replaced"
  # Named once, at startup: a resume, /clear or compaction says nothing more.
  local s
  for s in resume clear compact; do
    run start "$WT" "$s"
    assert_success
    assert_output ""
  done
}
