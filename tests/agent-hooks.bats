#!/usr/bin/env bats
# Functional tests for the agent guard rails: the PreToolUse hook commands
# embedded in config/claude/{settings,managed-settings}.json and the Copilot
# guard config/copilot/hooks/agent-guard.sh. Each hook is fed a synthetic tool
# call on stdin, exactly as the agent would send it.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  CONFIG_DIR="$REPO_ROOT/config"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  # Built at runtime so this file never contains the literal blocked commands.
  G=git
  K=kubectl
  GH=gh
}

# run_hook <command-string> <tool command> — print the hook's decision JSON.
run_hook() {
  jq -n --arg c "$2" '{tool_name: "Bash", tool_input: {command: $c}}' | bash -c "$1"
}

hook_cmd() { # hook_cmd <settings file> <index in PreToolUse[0].hooks>
  jq -r ".hooks.PreToolUse[0].hooks[$2].command" "$CONFIG_DIR/claude/$1"
}

# The git steps the agent never takes: a push to a shared branch or HEAD, one
# that names no branch, forces, deletes or pushes tags, a commit or push that
# skips the hooks, and any merge or approval of a pull request. Wrapped forms
# included.
git_deny_cases() {
  printf '%s\n' \
    "$G push" \
    "$G push origin" \
    "cd x && $G push origin main" \
    "$G push -u origin master" \
    "$G push origin HEAD" \
    "$G push origin feat/x:main" \
    "$G push origin feat/x:refs/heads/dev" \
    "$G -C /tmp/r push origin develop" \
    "$G -c push.default=current push origin main" \
    "$G --git-dir .git push origin main" \
    "bash -c \"$G push origin main\"" \
    "sh -c '$G push origin main'" \
    "echo \$($G push origin main)" \
    "echo \`$G push origin main\`" \
    "/usr/bin/$G push origin main" \
    "$G push --force origin feat/x" \
    "$G push -f origin feat/x" \
    "$G push -uf origin feat/x" \
    "$G push origin +feat/x" \
    "$G push --mirror origin" \
    "$G push --all origin" \
    "$G push origin --tags" \
    "$G push origin v1:refs/tags/v1" \
    "$G push origin --delete feat/x" \
    "$G push origin :feat/x" \
    "$G push --no-verify origin feat/x" \
    "$G commit --no-verify -m x" \
    "$G commit -n -m x" \
    "$GH pr merge 12 --squash" \
    "$GH api -X PUT repos/o/r/pulls/12/merge" \
    "$GH api repos/o/r/merges -f base=main -f head=x" \
    "$GH api graphql -f query='mutation { mergePullRequest(input: {}) { clientMutationId } }'" \
    "$GH api graphql -f query='mutation { enablePullRequestAutoMerge(input: {}) { clientMutationId } }'" \
    "$GH pr review --approve" \
    "$GH pr review 12 --approve -b 'LGTM'" \
    "$GH pr review 12 -a" \
    "$GH pr review 12 -ab 'LGTM'" \
    "$GH pr review 12 --repo o/r --approve=true" \
    "$GH pr review 12 -aR o/r" \
    "$GH pr -R o/r review 12 --approve" \
    "$GH pr review 12 --body 'LGTM (CI green)' --approve" \
    "$GH pr review 12 -b 'LGTM; ship it' --approve" \
    "$GH pr review 12 -b 'Tests & docs look good' -a" \
    "bash -c \"$GH pr review 12 --approve\"" \
    "$GH api repos/o/r/pulls/12/reviews -f event=APPROVE" \
    "$GH api -X POST repos/o/r/pulls/12/reviews/5/events -f event=APPROVE" \
    "$GH api graphql -f query='mutation { addPullRequestReview(input: {event: APPROVE}) { clientMutationId } }'" \
    "$GH api graphql -f query='mutation { submitPullRequestReview(input: {event: APPROVE}) { clientMutationId } }'" \
    "$GH api graphql -F event=APPROVE -f query='mutation(\$e: PullRequestReviewEvent) { addPullRequestReview(input: {event: \$e}) { clientMutationId } }'"
}

# The git steps the agent takes itself: commit, push its own branch (forced
# with a lease after a rebase), open and edit the pull request, and review one
# without approving it (comment, request changes).
git_allow_cases() {
  printf '%s\n' \
    "$G status" \
    "$G log --grep commit" \
    "$G-aicommit --yes" \
    "echo legit commit" \
    "${G}leaks detect" \
    "$G commit -m 'fix(upload): retry on 503'" \
    "$G add a b && $G commit -m 'feat: x' -m 'Fixes #4'" \
    "$G commit -m 'docs: explain $G push origin main'" \
    "$G push -u origin feat/42-retry" \
    "$G push origin fix/main-menu" \
    "$G -C /tmp/r push origin feat/x" \
    "$G push --force-with-lease origin feat/x" \
    "$G push -o ci.skip origin feat/x" \
    "$GH pr create --base main --title x --body-file f" \
    "$GH pr edit 12 --body-file f" \
    "$GH api repos/o/r/pulls/12" \
    "$GH pr review 12 --comment -b 'nit: rename'" \
    "$GH pr review 12 -c -b x" \
    "$GH pr review 12 --request-changes --body-file f" \
    "$GH pr review 12 -r -b x" \
    "$GH api repos/o/r/pulls/12/reviews" \
    "$GH api repos/o/r/pulls/12/reviews --jq '.[] | select(.state == \"APPROVED\")'" \
    "$GH api repos/o/r/pulls/12/reviews -f event=COMMENT -f body=x" \
    "$GH api repos/o/r/pulls/12/reviews -f event=REQUEST_CHANGES -f body=x" \
    "$GH api graphql -f query='mutation { addPullRequestReview(input: {event: COMMENT}) { clientMutationId } }'"
}

assert_hook_guards_git() {
  local hook="$1" c
  while IFS= read -r c; do
    run run_hook "$hook" "$c"
    assert_output --partial '"deny"' || { echo "not denied: $c" >&2; return 1; }
  done < <(git_deny_cases)
  while IFS= read -r c; do
    run run_hook "$hook" "$c"
    refute_output --partial '"deny"' || { echo "wrongly denied: $c" >&2; return 1; }
  done < <(git_allow_cases)
}

@test "settings.json runs git-guard as its first PreToolUse hook" {
  run hook_cmd settings.json 0
  assert_output '"$HOME/.claude/hooks/git-guard.sh"'
}

@test "git-guard lets the agent commit, push its branch and open a pull request, never merge or approve" {
  assert_hook_guards_git "bash '$CONFIG_DIR/claude/hooks/git-guard.sh'"
}

@test "git-guard refuses an approval spread over several lines" {
  local hook="bash '$CONFIG_DIR/claude/hooks/git-guard.sh'" c
  for c in "$GH pr review 12 \\"$'\n'"  --approve" \
    "$GH pr \\"$'\n'"  review 12 -a" \
    "$GH pr review 12 --body \"\$(cat <<'EOF'"$'\n'"Looks good."$'\n'"EOF"$'\n'")\" --approve"; do
    run run_hook "$hook" "$c"
    assert_output --partial '"deny"' || { echo "not denied: $c" >&2; return 1; }
  done
  run run_hook "$hook" "$GH pr review 12 --comment \\"$'\n'"  --body-file f"
  refute_output --partial '"deny"'
}

@test "git-guard refuses a tag pushed by its short name, existing or created in the same command" {
  local hook="$CONFIG_DIR/claude/hooks/git-guard.sh" r="$BATS_TEST_TMPDIR/r" c
  # A repository with a tag v1.0.0 and a branch named like a version, built
  # without the machine's git config (it may sign tags and commits).
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  "$G" init -q "$r"
  "$G" -C "$r" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init
  "$G" -C "$r" tag v1.0.0
  "$G" -C "$r" branch release-1.0
  # guard_in <cwd> <command>: the hook input carries the session's directory.
  guard_in() { jq -n --arg d "$1" --arg c "$2" '{tool_name: "Bash", cwd: $d, tool_input: {command: $c}}' | bash "$hook"; }
  for c in "$G push origin v1.0.0" "$G push -u origin v1.0.0" "$G push origin v1.0.0:v1.0.0" \
    "$G push origin feat:v1.0.0" "$G push origin refs/tags/v1.0.0:x" "$G push origin tags/v1.0.0" \
    "$G tag v2 && $G push origin v2" "$G tag -a v3 -m 'v3' && $G push origin v3" \
    "$G tag -a v4 -m '-v' && $G push origin v4" "$G tag -a v5 -m 'see -d' && $G push origin v5"; do
    run guard_in "$r" "$c"
    assert_output --partial '"deny"' || { echo "not denied: $c" >&2; return 1; }
  done
  # From elsewhere, through -C: absolute, relative to the session's
  # directory, chained as git chains them.
  for c in "$G -C $r push origin v1.0.0" "$G -C r push origin v1.0.0" "$G -C $BATS_TEST_TMPDIR -C r push origin v1.0.0"; do
    run guard_in "$BATS_TEST_TMPDIR" "$c"
    assert_output --partial '"deny"' || { echo "not denied: $c" >&2; return 1; }
  done
  # An input without a working directory: the hook's own directory.
  run bash -c "cd '$r' && jq -n --arg c '$G push origin v1.0.0' '{tool_input: {command: \$c}}' | bash '$hook'"
  assert_output --partial '"deny"'
  # Copilot's guard runs the same script.
  run bash -c "jq -n --arg d '$r' --arg c '$G push origin v1.0.0' '{tool_name: \"Bash\", cwd: \$d, tool_input: {command: \$c}}' | bash '$CONFIG_DIR/copilot/hooks/agent-guard.sh'"
  assert_output --partial '"deny"'
  # Branch pushes stay allowed: a version-like branch, a message or a listing
  # naming the branch, a revision of a tag pushed to a branch.
  for c in "$G push origin release-1.0" "$G push -u origin fix/42-retry" "$G tag -l && $G push origin release-1.0" \
    "$G tag -a v9 -m 'notes for feat' && $G push -u origin feat" "$G tag --contains feat && $G push origin feat" \
    "$G push origin v1.0.0~0:refs/heads/v1b"; do
    run guard_in "$r" "$c"
    refute_output --partial '"deny"' || { echo "wrongly denied: $c" >&2; return 1; }
  done
}

@test "agent-guard runs git-guard, linked next to it" {
  assert_equal "$(readlink "$CONFIG_DIR/copilot/hooks/git-guard.sh")" ../../claude/hooks/git-guard.sh
  assert_hook_guards_git "bash '$CONFIG_DIR/copilot/hooks/agent-guard.sh'"
}

@test "agent-guard without git-guard refuses git and gh commands" {
  mkdir -p "$BATS_TEST_TMPDIR/alone"
  cp "$CONFIG_DIR/copilot/hooks/agent-guard.sh" "$BATS_TEST_TMPDIR/alone/"
  run run_hook "bash '$BATS_TEST_TMPDIR/alone/agent-guard.sh'" "$G status"
  assert_output --partial '"deny"'
  run run_hook "bash '$BATS_TEST_TMPDIR/alone/agent-guard.sh'" "ls"
  refute_output --partial '"deny"'
}

@test "managed-settings.json hook blocks every merge of a pull request, and nothing else" {
  local hook c
  hook="$(hook_cmd managed-settings.json 0)"
  for c in "$GH pr merge 12" "bash -c \"$GH pr merge 12\"" "$GH api -X PUT repos/o/r/pulls/12/merge" \
    "$GH api graphql -f query='mutation { mergePullRequest(input: {}) { clientMutationId } }'"; do
    run run_hook "$hook" "$c"
    assert_output --partial '"deny"' || { echo "not denied: $c" >&2; return 1; }
  done
  for c in "$G push origin feat/x" "$G commit -m x" "$GH pr create --title x --body-file f" "$GH api repos/o/r/pulls/12"; do
    run run_hook "$hook" "$c"
    refute_output --partial '"deny"' || { echo "wrongly denied: $c" >&2; return 1; }
  done
}

@test "kubectl hooks block mutating verbs, including wrapped forms" {
  local hook
  for hook in "$(hook_cmd settings.json 1)" "bash '$CONFIG_DIR/copilot/hooks/agent-guard.sh'"; do
    run run_hook "$hook" "$K --context prod delete pod x"
    assert_output --partial '"deny"'
    run run_hook "$hook" "bash -c \"$K delete pod x\""
    assert_output --partial '"deny"'
    run run_hook "$hook" "$K get pods -l app=run-x"
    refute_output --partial '"deny"'
  done
}

# run_path_hook <path> — feed the guard a read tool call on <path>.
run_path_hook() {
  jq -n --arg p "$1" '{tool_name: "read_file", tool_input: {filePath: $p}}' \
    | bash "$CONFIG_DIR/copilot/hooks/agent-guard.sh"
}

@test "agent-guard protects every private key under ~/.ssh, not only id_*" {
  local p
  for p in /home/u/.ssh/id_rsa /home/u/.ssh/github_pro /home/u/.ssh/argocd_deploy_key \
    /home/u/.kube/config /home/u/.config/dotfiles/env.local.sh; do
    run run_path_hook "$p"
    assert_output --partial '"deny"' || { echo "not denied: $p" >&2; return 1; }
  done
  for p in /home/u/.ssh/github_pro.pub /home/u/.ssh/config /home/u/.ssh/config.d/x.conf \
    /home/u/.ssh/known_hosts; do
    run run_path_hook "$p"
    refute_output --partial '"deny"' || { echo "wrongly denied: $p" >&2; return 1; }
  done
}

@test "agent-guard blocks credential dumps and Kubernetes Secret reads" {
  local guard="bash '$CONFIG_DIR/copilot/hooks/agent-guard.sh'" GH=gh c
  for c in "$GH auth token" "$G credential fill" "$K get secrets -A -o yaml" \
    "$K -n x get secret db" "$K get secret/db -o json" "$K get all,secrets"; do
    run run_hook "$guard" "$c"
    assert_output --partial '"deny"' || { echo "not denied: $c" >&2; return 1; }
  done
  for c in "$GH auth status" "$K get secretstores" "$K describe secret db"; do
    run run_hook "$guard" "$c"
    refute_output --partial '"deny"' || { echo "wrongly denied: $c" >&2; return 1; }
  done
}

@test "kubectl Secret reads are denied by the settings and managed hooks, whatever the flags" {
  # The deny rules only match the plain `kubectl get secret…` form; the hook
  # covers namespaced, rtk-rewritten and comma-list forms too.
  local hook c
  for hook in "$(hook_cmd settings.json 2)" "$(hook_cmd managed-settings.json 1)"; do
    for c in "$K get secrets -A -o yaml" "$K -n x get secret db" "rtk $K get secret/db -o json" "$K get all,secrets"; do
      run run_hook "$hook" "$c"
      assert_output --partial '"deny"' || { echo "not denied: $c" >&2; return 1; }
    done
    for c in "$K get secretstores" "$K describe secret db" "$K -n x get pods"; do
      run run_hook "$hook" "$c"
      refute_output --partial '"deny"' || { echo "wrongly denied: $c" >&2; return 1; }
    done
  done
}

@test "agent-guard asks before gh api, gh auth status and kubectl config view" {
  local guard="bash '$CONFIG_DIR/copilot/hooks/agent-guard.sh'" GH=gh
  run run_hook "$guard" "$GH api repos/o/r"
  assert_output --partial '"ask"'
  # --show-token prints the token, wherever it stands among the options.
  run run_hook "$guard" "$GH auth status -h github.com --show-token"
  assert_output --partial '"ask"'
  run run_hook "$guard" "$K config view"
  assert_output --partial '"ask"'
}

# --- agent-guard: every secret path, command form and decision ---
# Copilot has no sandbox: this guard is its only protection.

# guard_decision <json tool call> — the guard's decision, or "" for none.
guard_decision() {
  bash "$CONFIG_DIR/copilot/hooks/agent-guard.sh" <<<"$1" | jq -r '.hookSpecificOutput.permissionDecision // empty'
}

@test "agent-guard denies every secret path, whatever the tool and its argument name" {
  local p
  for p in /p/.env /p/.env.production /p/app.env /p/server.pem /p/tls.key file:///p/.env \
    /home/u/.aws/credentials /home/u/.gnupg/pubring.kbx /home/u/.netrc /home/u/.npmrc \
    /home/u/.claude/.credentials.json /home/u/.config/opencode/llm-api-key \
    /home/u/.local/share/opencode/auth.json; do
    # A read, a write under another key name, and a list of paths.
    assert_equal "$(guard_decision "$(jq -n --arg p "$p" '{tool_name: "read_file", tool_input: {filePath: $p}}')")" deny
    assert_equal "$(guard_decision "$(jq -n --arg p "$p" '{tool_name: "create_file", tool_input: {path: $p, content: "x"}}')")" deny
    assert_equal "$(guard_decision "$(jq -n --arg p "$p" '{tool_name: "edit_files", tool_input: {files: ["/p/ok.md", $p]}}')")" deny
  done
  for p in /p/.env.example /p/README.md /p/environment.md /p/keys.txt; do
    assert_equal "$(guard_decision "$(jq -n --arg p "$p" '{tool_name: "read_file", tool_input: {filePath: $p}}')")" ""
  done
}

@test "agent-guard denies a secret file named anywhere on a command line" {
  local c
  for c in "cat .env" "source .env.production" "cp id.key /tmp" "x=\$(cat ~/.aws/credentials)" \
    "grep TOKEN <.env" "less ~/.netrc"; do
    assert_equal "$(guard_decision "$(jq -n --arg c "$c" '{tool_name: "run_in_terminal", tool_input: {command: $c}}')")" deny
  done
  for c in "cat .env.example" "ls -la" "echo environment"; do
    assert_equal "$(guard_decision "$(jq -n --arg c "$c" '{tool_name: "run_in_terminal", tool_input: {command: $c}}')")" ""
  done
}

@test "agent-guard denies deleting a repository or merging, and asks before applying infrastructure" {
  # Built at runtime, like G and K in setup: the agent's own hooks would block a
  # command line holding the guarded words literally.
  local GH=gh TF=terraform c
  assert_equal "$(guard_decision "$(jq -n --arg c "$GH repo delete o/r --yes" '{tool_input: {command: $c}}')")" deny
  assert_equal "$(guard_decision "$(jq -n --arg c "$GH pr merge 12 --squash" '{tool_input: {command: $c}}')")" deny
  # Options may come before the verb: `-chdir` runs a plan or an apply elsewhere.
  for c in "$TF apply" "$TF destroy -auto-approve" "$TF -chdir=infra apply"; do
    assert_equal "$(guard_decision "$(jq -n --arg c "$c" '{tool_input: {command: $c}}')")" ask
  done
  for c in "$TF plan" "$TF -chdir=infra plan -destroy" "$GH pr view 12"; do
    assert_equal "$(guard_decision "$(jq -n --arg c "$c" '{tool_input: {command: $c}}')")" ""
  done
}

@test "agent-guard fails closed when jq is missing" {
  mkdir -p "$BATS_TEST_TMPDIR/nojq"
  run env PATH="$BATS_TEST_TMPDIR/nojq" /bin/bash "$CONFIG_DIR/copilot/hooks/agent-guard.sh" <<<'{"tool_input":{"command":"ls"}}'
  assert_failure 2
  assert_output --partial "fail closed"
}

# --- The three guardrail files stay in step (AGENTS.md) ---
# config/claude/settings.json is the reference: each of its Bash denies must
# be denied by OpenCode and by the Copilot guard, and each file denied for
# reading must be denied for editing too.

# The reference's Bash deny patterns, without their `rtk ` twins.
reference_bash_denies() {
  jq -r '.permissions.deny[] | select(startswith("Bash(")) | ltrimstr("Bash(") | rtrimstr(")")
    | select(startswith("rtk ") | not)' "$CONFIG_DIR/claude/settings.json"
}

@test "every Bash deny of the reference settings is a deny in OpenCode" {
  local rule missing=()
  while IFS= read -r rule; do
    [ "$(jq -r --arg r "$rule" '.permission.bash[$r] // empty' "$CONFIG_DIR/opencode/opencode.json")" = deny ] \
      || missing+=("$rule")
  done < <(reference_bash_denies)
  [ "${#missing[@]}" -eq 0 ] || fail "denied in settings.json, not in opencode.json: ${missing[*]}"
}

@test "every Bash deny of the reference settings is denied by the Copilot guard" {
  # One command per pattern: each `*` stands for an argument (or nothing).
  local rule cmd decision missing=()
  while IFS= read -r rule; do
    cmd=$(sed -e 's#/\*#/x#g' -e 's# \*# x#g' -e 's#\*##g' <<<"$rule")
    decision=$(run_hook "bash '$CONFIG_DIR/copilot/hooks/agent-guard.sh'" "$cmd" \
      | jq -r '.hookSpecificOutput.permissionDecision // empty')
    [ "$decision" = deny ] || missing+=("$cmd")
  done < <(reference_bash_denies)
  [ "${#missing[@]}" -eq 0 ] || fail "not denied by agent-guard.sh: ${missing[*]}"
}

@test "OpenCode denies editing every file it denies reading" {
  run jq -r '.permission as $p | $p.read | to_entries[] | select(.value == "deny") | .key
    | select(($p.edit[.] // "") != "deny")' "$CONFIG_DIR/opencode/opencode.json"
  assert_success
  assert_output ""
}

@test "the reference settings deny editing every file they deny reading" {
  run jq -r '.permissions.deny as $d
    | $d[] | select(startswith("Read(")) | ltrimstr("Read(") | rtrimstr(")")
    | select(("Edit(" + . + ")") as $e | ($d | index($e)) | not)' "$CONFIG_DIR/claude/settings.json"
  assert_success
  assert_output ""
}

# --- Copilot rtk rewrite: config/copilot/hooks/rtk-rewrite.sh ---
# A stub `rtk` on PATH stands for the real one: it prints $RTK_STUB_OUT and
# exits $RTK_STUB_RC.

stub_rtk() {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  printf '#!/bin/sh\ncat >/dev/null\nprintf "%%s" "$RTK_STUB_OUT"\nexit "${RTK_STUB_RC:-0}"\n' >"$BATS_TEST_TMPDIR/bin/rtk"
  chmod +x "$BATS_TEST_TMPDIR/bin/rtk"
}

# rtk_rewrite <stub output> [stub exit code] — the wrapper's output.
rtk_rewrite() {
  jq -n '{tool_name: "run_in_terminal", tool_input: {command: "ls"}}' \
    | RTK_STUB_OUT="$1" RTK_STUB_RC="${2:-0}" PATH="$BATS_TEST_TMPDIR/bin:$PATH" \
      bash "$CONFIG_DIR/copilot/hooks/rtk-rewrite.sh"
}

@test "rtk-rewrite keeps the rewrite but never approves it" {
  stub_rtk
  run rtk_rewrite '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecisionReason":"RTK auto-rewrite","updatedInput":{"command":"rtk ls"},"permissionDecision":"allow"}}'
  assert_success
  assert_equal "$(jq -r '.hookSpecificOutput.updatedInput.command' <<<"$output")" "rtk ls"
  assert_equal "$(jq -r '.hookSpecificOutput.permissionDecision // "none"' <<<"$output")" none
  run rtk_rewrite '{"permissionDecisionReason":"RTK auto-rewrite","modifiedArgs":{"command":"rtk ls"},"permissionDecision":"allow"}'
  assert_success
  assert_equal "$(jq -r '.permissionDecision // "none"' <<<"$output")" none
}

@test "rtk-rewrite passes a deny through (Copilot CLI's retry suggestion)" {
  stub_rtk
  run rtk_rewrite '{"permissionDecision":"deny","permissionDecisionReason":"use rtk ls"}'
  assert_success
  assert_equal "$(jq -r '.permissionDecision' <<<"$output")" deny
}

@test "rtk-rewrite makes no decision when rtk is missing, fails or prints nothing" {
  run bash -c "jq -n '{tool_input: {command: \"ls\"}}' | PATH=/usr/bin:/bin bash '$CONFIG_DIR/copilot/hooks/rtk-rewrite.sh'"
  assert_success
  assert_output '{}'
  stub_rtk
  run rtk_rewrite 'garbage' 1
  assert_success
  assert_output '{}'
  run rtk_rewrite ''
  assert_success
  assert_output '{}'
}

@test "agent-guard still blocks the rtk-rewritten forms" {
  local GH=gh c
  for c in "rtk $G push origin main" "rtk $K delete pod x" "rtk read .env" "rtk $GH repo delete o/r"; do
    assert_equal "$(guard_decision "$(jq -n --arg c "$c" '{tool_name: "run_in_terminal", tool_input: {command: $c}}')")" deny
  done
  assert_equal "$(guard_decision "$(jq -n --arg c "rtk $GH api repos/o/r" '{tool_input: {command: $c}}')")" ask
}

# --- Sandbox network: kept by hand in both Claude files ---

@test "the sandbox network reaches the npm, Python, Go and Rust registries in both Claude files" {
  local f d
  for f in settings managed-settings; do
    for d in registry.npmjs.org pypi.org files.pythonhosted.org proxy.golang.org sum.golang.org \
      crates.io index.crates.io static.crates.io; do
      run jq -e --arg d "$d" '.sandbox.network.allowedDomains | index($d)' "$CONFIG_DIR/claude/$f.json"
      assert_success
    done
  done
}
