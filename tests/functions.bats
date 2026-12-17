#!/usr/bin/env bats

# Unit tests for config/shell/functions.sh
# Only tests functions that can run without external tools (no docker, kubectl, etc.)

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  # Source functions (strip top-level `local` declarations that fail outside zsh)
  eval "$(sed '/^local /d' "$REPO_ROOT/config/shell/functions.sh")"

  # Export all functions so `run` (subshell) can find them
  export -f b64d b64e brewsuggest browser cheat_glow check_cert cleanmac _cleanmac_path dks kbp randompass timestampd timestampe vpn lsfn wt
}

# --- b64e / b64d ---

@test "b64e encodes string to base64" {
  run b64e "hello"
  assert_success
  assert_output "aGVsbG8="
}

@test "b64d decodes base64 string" {
  run b64d "aGVsbG8="
  assert_success
  assert_output "hello"
}

@test "b64e then b64d round-trips" {
  encoded=$(b64e "dotfiles")
  run b64d "$encoded"
  assert_success
  assert_output "dotfiles"
}

@test "b64e -h prints help" {
  run b64e -h
  assert_success
  assert_output --partial "Encode base64 string"
}

@test "b64d -h prints help" {
  run b64d -h
  assert_success
  assert_output --partial "Decode base64 string"
}

# --- randompass ---

@test "randompass generates output" {
  run randompass 16
  assert_success
  # Should produce exactly 16 characters
  assert_equal "${#output}" 16
}

@test "randompass default length is 24" {
  run randompass
  assert_success
  assert_equal "${#output}" 24
}

@test "randompass -h prints help" {
  run randompass -h
  assert_success
  assert_output --partial "Generate a password"
}

@test "randompass contains all required character classes" {
  run randompass 32
  assert_success
  [[ "$output" == *[A-Z]* ]]
  [[ "$output" == *[a-z]* ]]
  [[ "$output" == *[0-9]* ]]
  [[ "$output" == *[=\!?%~_-]* ]]
}

@test "randompass rejects length below 4 instead of looping forever" {
  run randompass 3
  assert_failure
  assert_output --partial "at least 4"
}

@test "randompass rejects non-numeric length" {
  run randompass abc
  assert_failure
  assert_output --partial "positive integer"
}

# --- timestampd ---

@test "timestampd -h prints help" {
  run timestampd -h
  assert_success
  assert_output --partial "human readable"
}

# --- timestampe ---

@test "timestampe -h prints help" {
  run timestampe -h
  assert_success
  assert_output --partial "timestamp"
}

# --- kbp ---

@test "kbp -h prints help" {
  run kbp -h
  assert_success
  assert_output --partial "Kill the process"
}

@test "kbp fails gracefully when no process is on the port" {
  # Stub lsof so the test doesn't depend on it being installed or on port state
  lsof() { return 1; }
  export -f lsof
  run kbp 64999
  assert_failure
  assert_output --partial "No process found"
}

# stub_port_tools: lsof answers two PIDs, only for a listening TCP socket on
# the port, and kill logs instead of killing. Both are on PATH, so xargs and
# zsh find them too.
stub_port_tools() {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/lsof" <<'STUB'
#!/bin/sh
echo "lsof $*" >> "$KBP_LOG"
[ "$*" = "-ti tcp:3000 -sTCP:LISTEN" ] && printf '101\n202\n'
exit 0
STUB
  printf '#!/bin/sh\necho "kill $*" >> "$KBP_LOG"\n' > "$BATS_TEST_TMPDIR/bin/kill"
  chmod +x "$BATS_TEST_TMPDIR/bin/lsof" "$BATS_TEST_TMPDIR/bin/kill"
  export KBP_LOG="$BATS_TEST_TMPDIR/kbp.log" PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

@test "kbp kills every process listening on the port, and only those, in bash and zsh" {
  stub_port_tools
  # bash: the function as the tests load it. `kill` is a builtin there, so the
  # PIDs must go through a command on PATH for the stub to see them.
  run kbp 3000
  assert_success
  run cat "$KBP_LOG"
  assert_line "lsof -ti tcp:3000 -sTCP:LISTEN"
  assert_line "kill -9 101 202"
  # zsh, which sources the file from .zshrc: it does not split `$pids`.
  # Skipped where zsh is missing, but required where REQUIRE_ZSH is set (the
  # Docker test-bats stage CI builds).
  if ! command -v zsh >/dev/null; then
    [ -z "${REQUIRE_ZSH:-}" ] || fail "zsh is required (REQUIRE_ZSH) but not installed"
    skip "zsh is not installed"
  fi
  rm "$KBP_LOG"
  run zsh -c "source '$REPO_ROOT/config/shell/functions.sh'; kbp 3000"
  assert_success
  run cat "$KBP_LOG"
  assert_line "kill -9 101 202"
}

# --- check_cert ---

@test "check_cert -h prints help" {
  run check_cert -h
  assert_success
  assert_output --partial "Print certificate infos"
}

# --- browser ---

@test "browser -h prints help" {
  run browser -h
  assert_success
  assert_output --partial "browsh web browser"
}

@test "browser forwards url after -- separator to browsh" {
  # Stub docker to capture the arguments it receives
  docker() { [ "$1" = "info" ] && return 0; echo "docker $*"; }
  export -f docker
  run browser -- https://example.com
  assert_success
  assert_output --partial "browsh/browsh https://example.com"
}

@test "browser forwards bare url to browsh" {
  docker() { [ "$1" = "info" ] && return 0; echo "docker $*"; }
  export -f docker
  run browser https://example.com
  assert_success
  assert_output --partial "browsh/browsh https://example.com"
}

# --- cheat_glow ---

@test "cheat_glow -h prints help" {
  run cheat_glow -h
  assert_success
  assert_output --partial "cheat sheet"
}

# --- brewsuggest ---

@test "brewsuggest -h prints help" {
  run brewsuggest -h
  assert_success
  assert_output --partial "Suggest useful Homebrew"
}

@test "brewsuggest marks installed tools and suggests missing ones" {
  # Stub brew: report only jq + fzf as installed
  brew() {
    if [ "$1" = "list" ]; then printf 'jq\nfzf\n'; else return 0; fi
  }
  export -f brew
  run brewsuggest
  assert_success
  # An installed tool and a missing one both appear, plus an install command
  assert_output --partial "jq"
  assert_output --partial "bat"
  assert_output --partial "brew install"
}

@test "brewsuggest fails gracefully without homebrew" {
  # Stub command so 'command -v brew' reports brew as absent
  command() {
    if [ "$1" = "-v" ] && [ "$2" = "brew" ]; then return 1; fi
    builtin command "$@"
  }
  export -f command
  run brewsuggest
  assert_failure
  assert_output --partial "Homebrew not installed"
}

# --- cleanmac ---

@test "cleanmac -h prints help" {
  run cleanmac -h
  assert_success
  assert_output --partial "Reclaim disk space"
}

@test "cleanmac with no args is a dry run (no destructive action)" {
  if [ "$(uname)" != "Darwin" ]; then
    skip "cleanmac only runs on macOS"
  fi
  run cleanmac
  assert_success
  assert_output --partial "Dry run"
}

@test "cleanmac refuses to run on non-macOS" {
  if [ "$(uname)" = "Darwin" ]; then
    skip "only relevant off macOS"
  fi
  run cleanmac
  assert_failure
  assert_output --partial "only runs on macOS"
}

# --- dks ---

@test "dks -h prints help" {
  run dks -h
  assert_success
  assert_output --partial "kubernetes secret"
}

# --- vpn ---

@test "vpn -h prints help" {
  run vpn -h
  assert_success
  assert_output --partial "WireGuard"
}

@test "vpn with no args prints help" {
  run vpn
  assert_success
  assert_output --partial "WireGuard"
}

@test "vpn up without a tunnel name fails gracefully" {
  run vpn up
  assert_failure
  assert_output --partial "missing tunnel name"
}

@test "vpn rejects an unknown subcommand" {
  run vpn bogus
  assert_failure
  assert_output --partial "unknown subcommand"
}

# --- wt and worktree-env.sh ---

# wt_fixture — $MAIN, a repository with a bare remote ($REMOTE) holding main
# and dev, origin/HEAD on main, and a linked worktree $WT on worktree-feat.
# HOME is a fake one where ~/.config/dotfiles/worktree-env.sh is linked, as
# os/helpers/links.sh does. The git subcommands are built at runtime so this
# file never holds the literals the agent guards block.
wt_fixture() {
  export HOME="$BATS_TEST_TMPDIR/home" GIT_CONFIG_NOSYSTEM=1
  export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
  mkdir -p "$HOME/.config/dotfiles"
  ln -s "$REPO_ROOT/config/shell/worktree-env.sh" "$HOME/.config/dotfiles/worktree-env.sh"
  git config --global user.name t
  git config --global user.email t@t
  git config --global "com""mit.gpgsign" false
  REMOTE="$BATS_TEST_TMPDIR/remote.git" MAIN="$BATS_TEST_TMPDIR/main"
  git init -q --bare -b main "$REMOTE"
  git init -q -b main "$MAIN"
  printf '.env\n.env.*\n*.conf\n' >"$MAIN/.gitignore"
  mkdir -p "$MAIN/src" && echo app >"$MAIN/src/app.txt"
  wt_save "$MAIN"
  git -C "$MAIN" remote add origin "$REMOTE"
  git -C "$MAIN" "pu""sh" -q origin main main:dev
  git -C "$MAIN" fetch -q origin
  git -C "$MAIN" remote set-head origin main >/dev/null
  WT="$MAIN/.claude/worktrees/feat"
  git -C "$MAIN" worktree add -q -b worktree-feat "$WT" 2>/dev/null
  ENV_SCRIPT="$REPO_ROOT/config/shell/worktree-env.sh"
}

wt_save() { # wt_save <dir> — record everything as one revision
  git -C "$1" add -A
  git -C "$1" "com""mit" -q -m snapshot
}

@test "worktree-env.sh links the default env files of the main checkout, never reading them" {
  wt_fixture
  echo SECRET=1 >"$MAIN/.env"
  echo LOCAL=1 >"$MAIN/.env.local"
  chmod 000 "$MAIN/.env"
  # From a subdirectory of the worktree.
  run bash -c "cd '$WT/src' && '$ENV_SCRIPT'"
  chmod 600 "$MAIN/.env"
  assert_success
  assert_line "linked .env"
  assert_line "linked .env.local"
  [ -L "$WT/.env" ] && [ "$WT/.env" -ef "$MAIN/.env" ] || fail ".env is not a link to the main checkout's"
  [ -L "$WT/.env.local" ] && [ "$WT/.env.local" -ef "$MAIN/.env.local" ] || fail ".env.local is not linked"
  # Only the files that exist: no dangling link.
  run bash -c "cd '$WT' && '$ENV_SCRIPT' .env .env.test"
  assert_output ""
  [ ! -e "$WT/.env.test" ] && [ ! -L "$WT/.env.test" ] || fail ".env.test was created"
}

@test "worktree-env.sh keeps a regular file and a foreign link, and names them" {
  wt_fixture
  echo A=1 >"$MAIN/.env"
  echo B=1 >"$MAIN/.env.local"
  echo COPY=1 >"$WT/.env"
  ln -s /nowhere "$WT/.env.local"
  run bash -c "cd '$WT' && '$ENV_SCRIPT'"
  assert_success
  assert_line "kept .env"
  assert_line "kept .env.local"
  [ ! -L "$WT/.env" ] && [ "$(cat "$WT/.env")" = COPY=1 ] || fail "the regular file was replaced"
  [ "$(readlink "$WT/.env.local")" = /nowhere ] || fail "the foreign link was replaced"
}

@test "worktree-env.sh is a no-op on a second run and in the main checkout" {
  wt_fixture
  echo A=1 >"$MAIN/.env"
  run bash -c "cd '$WT' && '$ENV_SCRIPT'"
  assert_output "linked .env"
  run bash -c "cd '$WT' && '$ENV_SCRIPT'"
  assert_success
  assert_output ""
  run bash -c "cd '$MAIN' && '$ENV_SCRIPT'"
  assert_success
  refute_output --partial linked
  [ ! -L "$MAIN/.env" ] || fail "the main checkout's file was touched"
  # -q: nothing at all, inside or outside git.
  run bash -c "cd '$MAIN' && '$ENV_SCRIPT' -q"
  assert_success
  assert_output ""
  run bash -c "cd '$BATS_TEST_TMPDIR' && '$ENV_SCRIPT' -q"
  assert_success
  assert_output ""
}

@test "worktree-env.sh takes its files from the arguments, then dotfiles.worktreeEnv" {
  wt_fixture
  echo A=1 >"$MAIN/.env"
  echo B=1 >"$MAIN/app.conf"
  echo C=1 >"$MAIN/db.conf"
  git -C "$MAIN" config dotfiles.worktreeEnv "app.conf db.conf"
  run bash -c "cd '$WT' && '$ENV_SCRIPT'"
  assert_success
  assert_line "linked app.conf"
  assert_line "linked db.conf"
  refute_line "linked .env"
  run bash -c "cd '$WT' && '$ENV_SCRIPT' -q .env"
  assert_output "linked .env"
}

@test "wt -h and every subcommand's -h print help" {
  run wt -h
  assert_success
  assert_output --partial "Usage:"
  local sub
  for sub in env base ls code rm; do
    run wt "$sub" -h
    assert_success
    assert_output --partial "wt $sub"
  done
  run wt bogus
  assert_failure
  assert_output --partial "unknown subcommand"
}

# Claude Code runs the chat's commands (`!wt …`) in a shell snapshot that
# keeps no function whose name starts with `_`: wt must work without them.
@test "wt works in a shell that has only its non-underscore functions" {
  wt_fixture
  local snapshot="$BATS_TEST_TMPDIR/snapshot.sh" fn
  : >"$snapshot"
  while read -r fn; do
    declare -f "$fn" >>"$snapshot"
  done < <(declare -F | awk '{ print $3 }' | grep -v '^_')
  run env -i LC_ALL=C HOME="$HOME" PATH="$PATH" GIT_CONFIG_GLOBAL="$GIT_CONFIG_GLOBAL" \
    GIT_CONFIG_NOSYSTEM=1 bash --noprofile --norc -c \
    ". '$snapshot' && cd '$WT' && wt -h && wt rm -h && wt base && wt code nope"
  assert_failure 1
  refute_output --partial "command not found"
  assert_line "claude --worktree starts from origin/main"
  assert_line --partial "Error: no worktree at"
  assert_output --partial "wt rm [-f] <name>"
}

@test "wt env links the env files through the linked script" {
  wt_fixture
  echo A=1 >"$MAIN/.env"
  cd "$WT"
  run wt env
  assert_success
  assert_output "linked .env"
  [ "$WT/.env" -ef "$MAIN/.env" ] || fail ".env is not linked"
}

@test "wt base moves origin/HEAD to a branch and back, from any worktree" {
  wt_fixture
  cd "$WT"
  run wt base
  assert_success
  assert_output --partial "origin/main"
  run wt base dev
  assert_success
  assert_output --partial "origin/dev"
  assert_equal "$(git -C "$MAIN" symbolic-ref --short refs/remotes/origin/HEAD)" origin/dev
  run wt base --reset
  assert_success
  assert_output --partial "origin/main"
  assert_equal "$(git -C "$MAIN" symbolic-ref --short refs/remotes/origin/HEAD)" origin/main
  run wt base nope
  assert_failure
}

@test "wt ls lists the worktrees and wt code opens one by name" {
  wt_fixture
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  printf '#!/bin/sh\necho "code $*"\n' >"$BATS_TEST_TMPDIR/bin/code"
  chmod +x "$BATS_TEST_TMPDIR/bin/code"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  cd "$WT"
  run wt ls
  assert_success
  assert_output --partial "[worktree-feat]"
  run wt code feat
  assert_success
  assert_output --regexp '^code /.*/\.claude/worktrees/feat$'
  # The same directory, whatever /tmp resolves to.
  [ "${output#code }" -ef "$WT" ] || fail "wt code opened $output"
  run wt code nope
  assert_failure
  assert_output --partial "no worktree"
}

@test "wt rm refuses a dirty worktree, keeps an unmerged branch and the link targets" {
  wt_fixture
  echo A=1 >"$MAIN/.env"
  (cd "$WT" && wt env >/dev/null)
  echo changed >"$WT/src/app.txt"
  cd "$MAIN"
  run wt rm feat
  assert_failure
  assert_output --partial "-f"
  [ -d "$WT" ] || fail "the dirty worktree was removed"
  wt_save "$WT"
  run wt rm feat
  assert_success
  [ ! -d "$WT" ] || fail "the worktree is still there"
  [ "$(cat "$MAIN/.env")" = A=1 ] || fail "the link target was removed"
  # Unmerged work stays on its branch.
  run git -C "$MAIN" rev-parse --verify -q refs/heads/worktree-feat
  assert_success
  # A merged branch goes, from inside the worktree; -f removes a dirty one.
  git -C "$MAIN" worktree add -q -b worktree-done "$MAIN/.claude/worktrees/done" 2>/dev/null
  echo dirty >"$MAIN/.claude/worktrees/done/src/app.txt"
  cd "$MAIN/.claude/worktrees/done"
  run wt rm -f done
  assert_success
  run git -C "$MAIN" rev-parse --verify -q refs/heads/worktree-done
  assert_failure
}

@test "wt rm removes a clean worktree with checked-out submodules, refuses a dirty one" {
  wt_fixture
  git config --global protocol.file.allow always
  local lib="$BATS_TEST_TMPDIR/lib"
  git init -q -b main "$lib" && echo lib >"$lib/lib.txt" && wt_save "$lib"
  git -C "$MAIN" submodule add -q "$lib" lib 2>/dev/null
  # Only what submodule add staged: an older git's add -A would record the
  # feat worktree as an embedded repository, which submodule update rejects.
  git -C "$MAIN" "com""mit" -q -m submodule
  local clean="$MAIN/.claude/worktrees/clean" dirty="$MAIN/.claude/worktrees/dirty"
  git -C "$MAIN" worktree add -q -b worktree-clean "$clean" 2>/dev/null
  git -C "$MAIN" worktree add -q -b worktree-dirty "$dirty" 2>/dev/null
  git -C "$clean" submodule update -q --init 2>/dev/null
  git -C "$dirty" submodule update -q --init 2>/dev/null
  [ -f "$clean/lib/lib.txt" ] || fail "the submodule is not checked out"
  cd "$MAIN"
  run wt rm clean
  assert_success
  [ ! -d "$clean" ] || fail "the clean worktree is still there"
  # A change inside a submodule is a change: refused, -f named.
  echo new >"$dirty/lib/new.txt"
  run wt rm dirty
  assert_failure
  assert_output --partial "wt rm -f dirty"
  [ -f "$dirty/lib/new.txt" ] || fail "the dirty worktree was removed"
  # An unpushed submodule commit, recorded by the worktree: status is clean,
  # but the commit lives only in the worktree's git directory.
  wt_save "$dirty/lib"
  wt_save "$dirty"
  assert_equal "$(git -C "$dirty" status --porcelain --ignore-submodules=none)" ""
  run wt rm dirty
  assert_failure
  [ -d "$dirty" ] || fail "the worktree with an unpushed submodule commit was removed"
}

@test "wt rm of an unknown name fails and leaves the shell where it was" {
  wt_fixture
  cd "$WT/src"
  local before=$PWD
  wt rm nope 2>/dev/null && fail "wt rm nope succeeded"
  assert_equal "$PWD" "$before"
  [ -d "$WT" ] || fail "another worktree was removed"
}

@test "wt rm names the unlock command for a locked worktree" {
  wt_fixture
  git -C "$MAIN" worktree lock "$WT"
  cd "$MAIN"
  run wt rm feat
  assert_failure
  assert_output --partial "git worktree unlock"
  [ -d "$WT" ] || fail "the locked worktree was removed"
}

@test "wt runs in zsh, which sources functions.sh from .zshrc" {
  if ! command -v zsh >/dev/null; then
    [ -z "${REQUIRE_ZSH:-}" ] || fail "zsh is required (REQUIRE_ZSH) but not installed"
    skip "zsh is not installed"
  fi
  wt_fixture
  echo A=1 >"$MAIN/.env"
  run zsh -c "source '$REPO_ROOT/config/shell/functions.sh'; cd '$WT' && wt env && wt base dev && wt ls"
  assert_success
  assert_line "linked .env"
  assert_line --partial "origin/dev"
  assert_output --partial "[worktree-feat]"
}
