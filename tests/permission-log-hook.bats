#!/usr/bin/env bats
# Functional tests for the Claude Code hook config/claude/hooks/permission-log.sh:
# fed a synthetic PermissionRequest or PermissionDenied payload, it appends one
# JSON line to the permission log, prints nothing and never decides the
# request.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  HOOK="$DIR/../config/claude/hooks/permission-log.sh"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME/.claude"
  LOG="$HOME/.claude/permission-log.jsonl"
  unset DOTFILES_PERMISSION_LOG
}

request() { # request <command> — a PermissionRequest for a Bash command
  jq -n --arg c "$1" '{
    hook_event_name: "PermissionRequest", session_id: "s1", cwd: "/work/repo",
    permission_mode: "auto", tool_name: "Bash", tool_input: {command: $c}
  }' | bash "$HOOK"
}

denied() { # denied <url> <reason> — a classifier denial of a WebFetch
  jq -n --arg u "$1" --arg r "$2" '{
    hook_event_name: "PermissionDenied", session_id: "s1", cwd: "/work/repo",
    permission_mode: "auto", tool_name: "WebFetch", tool_input: {url: $u, prompt: "read it"},
    reason: $r
  }' | bash "$HOOK"
}

@test "a permission request is logged as one line with the tool, its command and the session's mode" {
  run request 'pip install -r requirements.txt'
  assert_success
  assert_output ''
  run jq -c '{event, tool, input, cwd, mode}' "$LOG"
  assert_output '{"event":"PermissionRequest","tool":"Bash","input":"pip install -r requirements.txt","cwd":"/work/repo","mode":"auto"}'
  run jq -r '.time | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$")' "$LOG"
  assert_output 'true'
}

@test "a denial is logged with its reason, the URL standing for the input" {
  run denied 'https://pypi.org/simple/requests/' 'Fetches from a host the task did not name'
  assert_success
  assert_output ''
  run jq -c '{event, tool, input, reason}' "$LOG"
  assert_output '{"event":"PermissionDenied","tool":"WebFetch","input":"https://pypi.org/simple/requests/","reason":"Fetches from a host the task did not name"}'
}

@test "an edit is logged by its path" {
  jq -n '{hook_event_name: "PermissionRequest", cwd: "/w", permission_mode: "auto",
    tool_name: "Edit", tool_input: {file_path: "/w/src/a.ts", old_string: "x", new_string: "y"}}' \
    | bash "$HOOK"
  run jq -r '.input' "$LOG"
  assert_output '/w/src/a.ts'
}

@test "events append, one line each" {
  request 'cargo build'
  denied 'https://crates.io' 'no'
  request 'go mod download'
  run wc -l <"$LOG"
  assert_output --regexp '^ *3$'
  run jq -r '.input' "$LOG"
  assert_line --index 2 'go mod download'
}

@test "a long input is cut to 300 characters" {
  local long
  long=$(printf 'x%.0s' {1..1000})
  request "echo $long"
  run jq -r '.input | length' "$LOG"
  assert_output '300'
}

@test "the log is readable by its owner only" {
  request 'ls'
  # ls, not stat: its options differ between macOS and Linux.
  run ls -l "$LOG"
  assert_output --regexp '^-rw-------[@+.]? '
}

@test "DOTFILES_PERMISSION_LOG=off logs nothing" {
  DOTFILES_PERMISSION_LOG=off run request 'ls'
  assert_success
  assert_output ''
  [ ! -e "$LOG" ]
}

@test "a payload it cannot read still exits 0, silently" {
  run bash "$HOOK" <<<'not json'
  assert_success
  assert_output ''
}
