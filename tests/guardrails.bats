#!/usr/bin/env bats

# Tests for scripts/gen-guardrails.sh and the source it renders,
# config/agents/guardrails.json: the committed guardrail files match the
# source, and a rendering keeps every rule it does not own.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  GEN="$REPO_ROOT/scripts/gen-guardrails.sh"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  # A copy of the five targets and the source, for the renderings.
  COPY="$BATS_TEST_TMPDIR/root"
  mkdir -p "$COPY/config"
  cp -R "$REPO_ROOT/config/agents" "$REPO_ROOT/config/claude" "$REPO_ROOT/config/opencode" \
    "$REPO_ROOT/config/copilot" "$COPY/config/"
}

@test "the committed guardrails match config/agents/guardrails.json" {
  run "$GEN" --check
  assert_success
}

@test "--write then --check: a rendering is stable" {
  GUARDRAILS_ROOT="$COPY" run "$GEN" --write
  assert_success
  GUARDRAILS_ROOT="$COPY" run "$GEN" --check
  assert_success
  assert_output ""
}

@test "every secret of the source is denied for reading and writing in each target" {
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  local s="$COPY/config/agents/guardrails.json" f p
  for f in settings managed-settings; do
    while IFS= read -r p; do
      run jq -e --arg p "$p" '(.sandbox.filesystem.denyRead | index($p)) and (.sandbox.filesystem.denyWrite | index($p))' "$COPY/config/claude/$f.json"
      assert_success
    done < <(jq -r '.secrets.deny[]' "$s")
    # permissions.deny: Read and Edit of each path, .env.* as its variants.
    while IFS= read -r p; do
      run jq -e --arg p "$p" '(.permissions.deny | index("Read(\($p))")) and (.permissions.deny | index("Edit(\($p))"))' "$COPY/config/claude/$f.json"
      assert_success
    done < <(jq -r '.secrets as $s | $s.deny[] | if . == "**/.env.*" then $s.claudeEnvVariants[] else . end' "$s")
  done
  run jq -r '[.permission.read, .permission.edit][] | to_entries[] | select(.value == "deny") | .key' "$COPY/config/opencode/opencode.json"
  assert_line '*.env.*'
  assert_line '~/.netrc'
  # Writing: only .env.example is excepted, never the SSH client files.
  run jq -r '.permission.edit["~/.ssh/config"] // "unset"' "$COPY/config/opencode/opencode.json"
  assert_output unset
}

@test "a rendering keeps the rules it does not own, in place" {
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  local f
  for f in settings managed-settings; do
    # Commands and other directories are not secret paths.
    run jq -r '[.permissions.deny[] | select(startswith("Bash("))] == ([input.permissions.deny[] | select(startswith("Bash("))])' \
      "$COPY/config/claude/$f.json" "$REPO_ROOT/config/claude/$f.json"
    assert_output true
  done
  run jq -e '.sandbox.filesystem.denyWrite | index("~/.dotfiles/**")' "$COPY/config/claude/settings.json"
  assert_success
  run jq -r '.permission.bash == (input.permission.bash)' "$COPY/config/opencode/opencode.json" "$REPO_ROOT/config/opencode/opencode.json"
  assert_output true
  run bash -n "$COPY/config/copilot/hooks/agent-guard.sh"
  assert_success
}

@test "the Copilot guard denies the secrets and lets the exceptions through" {
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  eval "$(sed -n '/^is_sensitive_path() {/,/^}/p' "$COPY/config/copilot/hooks/agent-guard.sh")"
  local p
  for p in /p/.env /p/.env.production /p/app.env /p/tls.pem /p/tls.key /home/u/.ssh/id_work \
    /home/u/.aws/credentials /home/u/.gnupg/pubring.kbx /home/u/.netrc /home/u/.npmrc \
    /home/u/.kube/config /home/u/.claude/.credentials.json /home/u/.config/opencode/llm-api-key \
    /home/u/.local/share/opencode/auth.json; do
    is_sensitive_path "$p" || fail "$p is not denied"
  done
  for p in /p/.env.example /home/u/.ssh/id_work.pub /home/u/.ssh/config /home/u/.ssh/config.d/infra.conf \
    /home/u/.ssh/known_hosts /p/README.md; do
    ! is_sensitive_path "$p" || fail "$p is denied"
  done
}

# guard_decision <command> — the Copilot guard's decision on a shell command.
guard_decision() {
  jq -n --arg c "$1" '{tool_name: "Bash", tool_input: {command: $c}}' \
    | bash "$COPY/config/copilot/hooks/agent-guard.sh" \
    | jq -r '.hookSpecificOutput.permissionDecision // empty'
}

@test "a denied command added to the source is denied in every target, rtk twin included" {
  # Built at runtime: the agent's own hooks block a command line naming a
  # guarded command literally.
  local GH=gh s="$COPY/config/agents/guardrails.json"
  jq --arg p "$GH secret delete" '.commands.deny += [{reason: "deleting a secret is blocked", prefixes: [$p]}]' \
    "$s" >"$s.new" && mv "$s.new" "$s"
  GUARDRAILS_ROOT="$COPY" run "$GEN" --write
  assert_success
  run jq -e --arg r "Bash($GH secret delete*)" --arg t "Bash(rtk $GH secret delete*)" \
    '(.permissions.deny | index($r)) and (.permissions.deny | index($t))' "$COPY/config/claude/settings.json"
  assert_success
  run jq -r --arg r "$GH secret delete*" '.permission.bash[$r] // "unset"' "$COPY/config/opencode/opencode.json"
  assert_output deny
  assert_equal "$(guard_decision "$GH secret delete TOKEN -R o/r")" deny
  assert_equal "$(guard_decision "$GH secret list -R o/r")" ""
  # Not marked managed: the managed policy stays as it was.
  run jq -e --arg r "Bash($GH secret delete*)" '.permissions.deny | index($r) | not' "$COPY/config/claude/managed-settings.json"
  assert_success
}

@test "a command to confirm added to the source asks in every target, after OpenCode's allows" {
  local s="$COPY/config/agents/guardrails.json"
  jq '.commands.ask += [{reason: "a release needs confirmation", prefixes: ["gh release create"]}]' \
    "$s" >"$s.new" && mv "$s.new" "$s"
  GUARDRAILS_ROOT="$COPY" run "$GEN" --write
  assert_success
  run jq -e '(.permissions.ask | index("Bash(gh release create*)")) and (.permissions.ask | index("Bash(rtk gh release create*)"))' \
    "$COPY/config/claude/settings.json"
  assert_success
  # OpenCode keeps the last matching rule: the ask must come after `terraform *`'s allow.
  run jq -r '.permission.bash | keys_unsorted | (index("gh release create*") > index("terraform *"))
    and (index("terraform apply*") > index("terraform *"))' "$COPY/config/opencode/opencode.json"
  assert_output true
  run jq -r '.permission.bash["gh release create*"]' "$COPY/config/opencode/opencode.json"
  assert_output ask
  assert_equal "$(guard_decision "gh release create v1")" ask
  assert_equal "$(guard_decision "gh release view v1")" ""
}

# claude_asks <settings file> <command line>: "true" when a Bash ask rule of
# the file matches the line, read as Claude Code reads it (a `*` stands for
# any text, the rest is literal).
claude_asks() {
  jq -r --arg c "$2" '[.permissions.ask[] | capture("^Bash\\((?<p>.*)\\)$").p
    | "^" + (gsub("(?<x>[.+?^${}()|\\[\\]\\\\])"; "\\\(.x)") | gsub("\\*"; ".*")) + "$"]
    | any(.[]; . as $re | $c | test($re))' "$1"
}

@test "Claude asks before gh api only with a write option, OpenCode and Copilot on every call" {
  # Claude's classifier reviews a gh api without one (a GET); OpenCode and
  # Copilot have none behind their rules. Built at runtime, as above.
  local GH=gh c f="$COPY/config/claude/settings.json"
  GUARDRAILS_ROOT="$COPY" run "$GEN" --write
  assert_success
  # The blanket rule goes, rtk twin included: an ask beats every allow.
  run jq -e --arg r "Bash($GH api *)" --arg t "Bash(rtk $GH api *)" \
    '.permissions.ask | (index($r) | not) and (index($t) | not)' "$f"
  assert_success
  for c in "$GH api -X DELETE repos/o/r" "$GH api repos/o/r/pulls/1/merge -X PUT" \
    "$GH api repos/o/r -XDELETE" "$GH api --method=PATCH repos/o/r" "$GH api repos/o/r --method POST" \
    "$GH api repos/o/r/issues -f title=x" "$GH api graphql -fquery=x" "$GH api repos/o/r -F n=1" \
    "$GH api repos/o/r --field n=1" "$GH api repos/o/r --raw-field t=x" "$GH api repos/o/r --input body.json" \
    "$GH api -iX DELETE repos/o/r" "$GH api repos/o/r -if t=x" "rtk $GH api repos/o/r -X DELETE"; do
    assert_equal "$c: $(claude_asks "$f" "$c")" "$c: true"
  done
  for c in "$GH api repos/o/r" "$GH api repos/o/r/pulls/1/comments --paginate" \
    "$GH api repos/o/dot-files/contents/x" "$GH api repos/o/r -H 'Accept: application/vnd.github.raw'" \
    "$GH api repos/o/r --jq .full_name" "rtk $GH api repos/o/r/actions/runs -q .total_count"; do
    assert_equal "$c: $(claude_asks "$f" "$c")" "$c: false"
  done
  run jq -r --arg r "$GH api *" '.permission.bash[$r]' "$COPY/config/opencode/opencode.json"
  assert_output ask
  assert_equal "$(guard_decision "$GH api repos/o/r")" ask
}

@test "the managed policy denies only the commands marked managed" {
  local G=git K=kubectl
  run jq -e --arg c "Bash(gh pr merge*)" --arg r "Bash(rtk $G credential*)" \
    '(.permissions.deny | index($c)) and (.permissions.deny | index($r))' "$REPO_ROOT/config/claude/managed-settings.json"
  assert_success
  run jq -e --arg k "Bash($K apply*)" '.permissions.deny | index($k) | not' "$REPO_ROOT/config/claude/managed-settings.json"
  assert_success
}

@test "a rendering keeps the hand-written command rules, in place" {
  local G=git K=kubectl
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  # The Secret reads match flags anywhere: written by hand, kept as they are.
  run jq -r --arg k "Bash($K get secret)" '.permissions.deny | index($k) != null' "$COPY/config/claude/settings.json"
  assert_output true
  run jq -r --arg k "$K * get secrets *" '.permission.bash[$k]' "$COPY/config/opencode/opencode.json"
  assert_output deny
  assert_equal "$(guard_decision "$K -n x get secret db")" deny
  # The git steps run git-guard.sh, whose match skips git's options: hand-written too.
  assert_equal "$(guard_decision "$G -C /tmp/r push origin main")" deny
}

@test "a target without the Copilot markers gets them, once" {
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  run grep -c '# >>> secret paths' "$COPY/config/copilot/hooks/agent-guard.sh"
  assert_output 1
  run grep -c '# <<< secret paths' "$COPY/config/copilot/hooks/agent-guard.sh"
  assert_output 1
}

# oc_bash_decision <command> — OpenCode's decision on one shell command: the
# value of the last permission.bash rule it matches, `*` spanning any text
# (the port of OpenCode's Wildcard.match: a pattern ending in ` *` also
# matches the bare command).
oc_bash_decision() {
  jq -r --arg c "$1" '
    def re: gsub("(?<m>[.+^${}()|\\[\\]\\\\])"; "\\\(.m)") | gsub("\\*"; ".*") | gsub("\\?"; ".")
      | if endswith(" .*") then .[:-3] + "( .*)?" else . end | "^" + . + "$";
    [.permission.bash | to_entries[] | select(. as $e | $c | test($e.key | re; "s"))] | last | .value // "unset"
  ' "$COPY/config/opencode/opencode.json"
}

@test "OpenCode's shell denies a command naming a secret home path, in every spelling" {
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  local c
  for c in 'cat ~/.config/dotfiles/env.local.sh' 'cat $HOME/.config/dotfiles/env.local.sh' \
    'cat "$HOME/.config/dotfiles/env.local.sh"' 'head /home/u/.config/dotfiles/env.local.sh' \
    'grep -r token ~/.ssh' 'cat /home/u/.ssh/id_work' 'cp ~/.aws/credentials /tmp/x' \
    'tail ~/.kube/config' 'less ~/.netrc' 'cat ~/.claude/.credentials.json' \
    'cat ~/.ssh/config' 'rtk read ~/.ssh/id_work' 'rtk grep -r token $HOME/.aws'; do
    assert_equal "$c → $(oc_bash_decision "$c")" "$c → deny"
  done
  # Not a secret path: the usual rules decide.
  assert_equal "$(oc_bash_decision 'cat README.md')" allow
  # The name patterns (.env, *.pem…) stay out of the shell rules: as globs they
  # would deny `process.env` or `jq .key`. The read and edit tools keep them.
  assert_equal "$(oc_bash_decision 'grep -rn process.env src')" allow
}

@test "the shell denies of the secret paths come last, once" {
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  GUARDRAILS_ROOT="$COPY" "$GEN" --write >/dev/null
  run jq -r '.permission.bash | to_entries | map(select(.key == "*/.ssh*")) | length' "$COPY/config/opencode/opencode.json"
  assert_output 1
  run jq -r '.permission.bash | to_entries | last | "\(.key) \(.value)"' "$COPY/config/opencode/opencode.json"
  assert_output '*/.local/share/opencode* deny'
}

@test "a secret name added to the source reaches the OpenCode plugin's list" {
  local s="$COPY/config/agents/guardrails.json"
  jq '.secrets.deny += ["**/*.p12"]' "$s" >"$s.new" && mv "$s.new" "$s"
  GUARDRAILS_ROOT="$COPY" run "$GEN" --write
  assert_success
  run cat "$COPY/config/opencode/plugins/secret-guard.ts"
  assert_line 'const SECRET_NAMES = [".env", ".env.*", "*.env", "*.pem", "*.key", "*.p12"]'
  assert_line 'const NAME_EXCEPTIONS = [".env.example"]'
}
