#!/usr/bin/env bats
# Functional tests for the Claude Code SessionStart hook
# config/claude/hooks/agent-signing.sh: when the agent signing key and
# ~/.config/git/agent.gitconfig exist, it appends an export of
# GIT_CONFIG_GLOBAL to $CLAUDE_ENV_FILE, so that the session's git commands
# sign with the agent key. Otherwise it writes nothing. It prints nothing and
# always exits 0.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  HOOK="$DIR/../config/claude/hooks/agent-signing.sh"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  export HOME="$BATS_TEST_TMPDIR/home" GIT_CONFIG_NOSYSTEM=1
  unset GIT_CONFIG_GLOBAL
  mkdir -p "$HOME/.config/git"
  printf '[user]\n\tname = t\n\temail = t@t\n[gpg]\n\tformat = ssh\n' >"$HOME/.gitconfig"
  ln -s "$DIR/../config/git/agent.gitconfig" "$HOME/.config/git/agent.gitconfig"
  ssh-keygen -q -t ed25519 -N '' -C test -f "$HOME/.config/git/agent_signing_ed25519"
  export CLAUDE_ENV_FILE="$BATS_TEST_TMPDIR/env.sh"
  : >"$CLAUDE_ENV_FILE"
}

start() { # run the hook as Claude Code does at session start
  jq -n '{hook_event_name: "SessionStart", source: "startup"}' | bash "$HOOK"
}

@test "exports GIT_CONFIG_GLOBAL to the agent gitconfig, keeping what other hooks wrote" {
  echo 'export OTHER=1' >"$CLAUDE_ENV_FILE"
  run start
  assert_success
  assert_output ""
  run cat "$CLAUDE_ENV_FILE"
  assert_line --index 0 'export OTHER=1'
  assert_line --index 1 "export GIT_CONFIG_GLOBAL='$HOME/.config/git/agent.gitconfig'"
}

@test "with the export sourced, git signs with the agent key and keeps the owner's settings" {
  start
  # shellcheck disable=SC1090
  source "$CLAUDE_ENV_FILE"
  run git config --get user.signingkey
  assert_output "~/.config/git/agent_signing_ed25519"
  run git config --get user.email
  assert_output "t@t"
  git init -q "$BATS_TEST_TMPDIR/repo"
  cd "$BATS_TEST_TMPDIR/repo"
  sha=$(git commit-tree -S -m signed "$(git mktree </dev/null)")
  run git cat-file -p "$sha"
  assert_output --partial "BEGIN SSH SIGNATURE"
}

@test "writes nothing without the agent key, the agent gitconfig or CLAUDE_ENV_FILE" {
  rm "$HOME/.config/git/agent_signing_ed25519"
  run start
  assert_success
  assert_output ""
  run cat "$CLAUDE_ENV_FILE"
  assert_output ""

  ssh-keygen -q -t ed25519 -N '' -C test -f "$HOME/.config/git/agent_signing_ed25519" <<<y >/dev/null
  rm "$HOME/.config/git/agent.gitconfig"
  run start
  assert_success
  run cat "$CLAUDE_ENV_FILE"
  assert_output ""

  ln -s "$DIR/../config/git/agent.gitconfig" "$HOME/.config/git/agent.gitconfig"
  unset CLAUDE_ENV_FILE
  run start
  assert_success
  assert_output ""
}
