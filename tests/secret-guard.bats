#!/usr/bin/env bats

# Tests for the OpenCode secret-guard plugin
# (config/opencode/plugins/secret-guard.ts): a shell command naming a file
# called like a secret (the name patterns of config/agents/guardrails.json:
# .env, *.pem, *.key, …) is refused, and an expression that only looks like
# one (`process.env`, `jq .key`) is not. The plugin runs under Node, through
# the hooks OpenCode calls.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  PLUGIN="$REPO_ROOT/config/opencode/plugins/secret-guard.ts"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  # The Docker test image has no Node; CI's runner and the owner's Mac do. The
  # plugin is TypeScript, which Node runs when it strips types itself.
  command -v node >/dev/null || skip "node is not installed"
  node -e 'process.exit(process.features.typescript ? 0 : 1)' || skip "node does not strip TypeScript types"

  # The session's directory, with the files its commands name.
  WORK="$BATS_TEST_TMPDIR/work"
  mkdir -p "$WORK/certs"
  touch "$WORK/.env" "$WORK/.env.example" "$WORK/.env.production" "$WORK/certs/tls.key" "$WORK/README.md"
}

# verdict COMMAND [TOOL] [ENTRYPOINT]: what the plugin does with that command
# of the shell tool (TOOL, `shell` by default) in a session at $WORK, through
# the entrypoint OpenCode 2.x calls (`setup`, the default) or 1.x calls
# (`server`): "allowed", or the message it refuses the call with. $WORKDIR,
# when set, is the call's workdir.
#
# OpenCode 2.x reports a session's directory as a location and a subpath
# (ctx.session.get): $WORK is split that way, and the plugin instance's own
# location and Node's directory are elsewhere, so a look-up anywhere but the
# session's directory finds nothing. 1.x gives the directory to server().
verdict() {
  mkdir -p "$BATS_TEST_TMPDIR/instance"
  # --no-warnings: a Node that still calls type stripping experimental says
  # so on stderr, which `run` would mix into the verdict.
  (cd "$BATS_TEST_TMPDIR" && node --no-warnings --input-type=module -e '
    const [plugin, command, tool, entry, session, instance, workdir] = process.argv.slice(1)
    const { default: guard } = await import(plugin)
    const input = workdir ? { command, workdir } : { command }
    let call
    if (entry === "server") {
      const hooks = await guard.server({ directory: session })
      call = () => hooks["tool.execute.before"]({ tool, sessionID: "ses_1" }, { args: input })
    } else {
      const sessions = {
        get: async ({ sessionID }) =>
          sessionID === "ses_1" ? { location: { directory: session.replace(/\/[^/]+$/, "") }, subpath: "work" } : undefined,
      }
      const hook = async (name, fn) => {
        if (name === "execute.before") call = () => fn({ tool, sessionID: "ses_1", input })
      }
      await guard.setup({ location: { directory: instance }, session: sessions, tool: { hook } })
    }
    try {
      await call()
      console.log("allowed")
    } catch (e) {
      console.log(e.message)
    }
  ' "$PLUGIN" "$1" "${2:-shell}" "${3:-setup}" "$WORK" "$BATS_TEST_TMPDIR/instance" "${WORKDIR:-}")
}

@test "a shell command reading a secret file is refused" {
  run verdict 'cat .env'
  assert_output "access to secret file '.env' is blocked by secret-guard"
}

@test "an expression named like a secret goes through when no such file exists" {
  run verdict 'grep -rn process.env src'
  assert_output allowed
  run verdict 'jq .key file.json'
  assert_output allowed
  run verdict "jq '.items[0].key' file.json"
  assert_output allowed
  run verdict 'cat README.md'
  assert_output allowed
}

@test "the name exceptions of the source go through" {
  run verdict 'cat .env.example'
  assert_output allowed
}

@test "a secret file in a sub-directory, or by its absolute path, is refused" {
  run verdict 'cat certs/tls.key'
  assert_output "access to secret file 'certs/tls.key' is blocked by secret-guard"
  run verdict "head -1 $WORK/.env.production"
  assert_output "access to secret file '$WORK/.env.production' is blocked by secret-guard"
}

@test "a call's workdir, relative to the session's directory, is where the words are looked up" {
  WORKDIR=certs run verdict 'cat tls.key'
  assert_output "access to secret file 'tls.key' is blocked by secret-guard"
  WORKDIR=certs run verdict 'cat .env'
  assert_output allowed
}

@test "a word the shell expands is refused on its name alone" {
  local c
  # Not paths the plugin can look up: a variable, ~, a glob, a brace
  # expansion, a substitution, a quoted variable followed by a path.
  for c in 'cat "$APP_DIR/app.env"' 'cat ~/notes/app.env' 'cat certs/*.pem' 'cat {prod,dev}.key' \
    'cat $(pwd)/.env' 'cat `pwd`/.env' 'cat "$PWD"/.env'; do
    run verdict "$c"
    assert_output --partial "is blocked by secret-guard"
  done
}

@test "a glob that can match a secret name is refused; one that cannot goes through" {
  local c
  for c in 'cat .env*' 'grep KEY .env.???' 'head certs/*.pem*'; do
    run verdict "$c"
    assert_output --partial "is blocked by secret-guard"
  done
  for c in 'grep -rn KEY src/*' 'cat *.json' 'grep KEY *.env.example' "jq '.env?' f.json"; do
    run verdict "$c"
    assert_output allowed
  done
}

@test "a secret name inside code or another shell's command is refused" {
  run verdict "node -e \"require('fs').readFileSync('.env')\""
  assert_output "access to secret file '.env' is blocked by secret-guard"
  run verdict "bash -c 'cat .env'"
  assert_output "access to secret file '.env' is blocked by secret-guard"
}

@test "in a command that changes directory, a secret name is refused without a look-up" {
  run verdict 'cd certs && cat tls.key'
  assert_output "access to secret file 'tls.key' is blocked by secret-guard"
  run verdict 'pushd certs; cat tls.key'
  assert_output "access to secret file 'tls.key' is blocked by secret-guard"
  run verdict 'sh -c "cd certs && cat tls.key"'
  assert_output "access to secret file 'tls.key' is blocked by secret-guard"
}

@test "a redirection into a secret file is refused before the file exists" {
  run verdict 'echo API_KEY=1 > .env.local'
  assert_output "access to secret file '.env.local' is blocked by secret-guard"
  run verdict 'openssl genrsa 2048 >>server.key'
  assert_output "access to secret file 'server.key' is blocked by secret-guard"
}

@test "only the shell tool is checked, under either of its names" {
  run verdict 'cat .env' bash
  assert_output "access to secret file '.env' is blocked by secret-guard"
  # The read and edit tools have their own rules in opencode.json.
  run verdict 'cat .env' read
  assert_output allowed
}

@test "the OpenCode 1.x entrypoint refuses the same commands" {
  run verdict 'cat .env' bash server
  assert_output "access to secret file '.env' is blocked by secret-guard"
  run verdict 'grep -rn process.env src' bash server
  assert_output allowed
}

@test "every secret name of config/agents/guardrails.json is refused, its exceptions go through" {
  local src="$REPO_ROOT/config/agents/guardrails.json" name
  # A file named after each `**/` pattern of the source, its `*` filled in.
  while IFS= read -r name; do
    touch "$WORK/$name"
    run verdict "cat $name"
    assert_output "access to secret file '$name' is blocked by secret-guard"
  done < <(jq -r '.secrets.deny[] | select(startswith("**/")) | .[3:] | gsub("\\*"; "x")' "$src")
  while IFS= read -r name; do
    touch "$WORK/$name"
    run verdict "cat $name"
    assert_output allowed
  done < <(jq -r '.secrets.allow[] | select(startswith("**/")) | .[3:] | gsub("\\*"; "x")' "$src")
}
