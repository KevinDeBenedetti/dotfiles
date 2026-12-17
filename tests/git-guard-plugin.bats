#!/usr/bin/env bats

# Tests for the OpenCode git-guard plugin (config/opencode/plugins/
# git-guard.ts): it runs the shared guard, config/claude/hooks/git-guard.sh,
# on every shell command, and refuses what the guard denies (a push to a
# shared branch, a forced one, a merge, an approval) through both of OpenCode's
# entrypoints. The guard's own cases are in tests/agent-hooks.bats.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  PLUGIN="$REPO_ROOT/config/opencode/plugins/git-guard.ts"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  command -v node >/dev/null || skip "node is not installed"
  node -e 'process.exit(process.features.typescript ? 0 : 1)' || skip "node does not strip TypeScript types"

  # Built at runtime so this file never contains the literal blocked commands.
  G=git
  GH=gh
}

# verdict COMMAND [ENTRYPOINT] [PLUGIN]: "allowed", or the message the plugin
# refuses that shell command with, through setup() (OpenCode 2.x, the
# default) or server() (1.x). HOME is empty, so only the checkout's guard,
# found next to the plugin, can answer.
verdict() {
  (cd "$BATS_TEST_TMPDIR" && HOME="$BATS_TEST_TMPDIR" node --no-warnings --input-type=module -e '
    const [plugin, command, entry] = process.argv.slice(1)
    const { default: guard } = await import(plugin)
    let call
    if (entry === "server") {
      const hooks = await guard.server()
      call = () => hooks["tool.execute.before"]({ tool: "bash" }, { args: { command } })
    } else {
      const hook = async (name, fn) => {
        if (name === "execute.before") call = () => fn({ tool: "shell", input: { command } })
      }
      await guard.setup({ tool: { hook } })
    }
    try {
      await call()
      console.log("allowed")
    } catch (e) {
      console.log(e.message)
    }
  ' "${3:-$PLUGIN}" "$1" "${2:-setup}")
}

@test "the plugin refuses what git-guard denies, through both entrypoints" {
  local entry c
  for entry in setup server; do
    for c in "$G push origin main" "$G push --force origin feat/x" "$GH pr merge 3" \
      "$GH pr review 3 --approve" "$GH pr review 3 -a" \
      "$GH api repos/o/r/pulls/3/reviews -f event=APPROVE" \
      "$GH api graphql -f query='mutation { addPullRequestReview(input: {event: APPROVE}) { clientMutationId } }'" \
      "$GH api graphql -f query='mutation { submitPullRequestReview(input: {event: APPROVE}) { clientMutationId } }'"; do
      run verdict "$c" "$entry"
      assert_output --partial "git-guard" || { echo "not refused ($entry): $c" >&2; return 1; }
    done
    for c in "$G push -u origin feat/x" "$G commit -m 'fix: x'" "$GH pr create --title x --body-file f" "ls" \
      "$GH pr review 3 --comment -b x" "$GH pr review 3 --request-changes -b x"; do
      run verdict "$c" "$entry"
      assert_output allowed || { echo "wrongly refused ($entry): $c" >&2; return 1; }
    done
  done
}

@test "without the guard, the plugin refuses git and gh commands, not the others" {
  cp "$PLUGIN" "$BATS_TEST_TMPDIR/git-guard.ts"
  run verdict "$G status" setup "$BATS_TEST_TMPDIR/git-guard.ts"
  assert_output --partial "not installed"
  run verdict "ls" setup "$BATS_TEST_TMPDIR/git-guard.ts"
  assert_output allowed
}
