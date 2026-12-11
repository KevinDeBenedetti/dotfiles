#!/usr/bin/env bats

# Tests for the Starship prompt (config/starship/starship.toml), run through
# the real binary: `starship` on PATH, or the one STARSHIP_BIN names. Without
# it they skip (the Linux CI runner has none). The kube context comes from a
# throwaway kubeconfig, never from ~/.kube/config.

setup() {
  DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
  REPO_ROOT="$(cd "$DIR/.." && pwd)"
  CONFIG_DIR="$REPO_ROOT/config"

  load 'test_helper/bats-support/load'
  load 'test_helper/bats-assert/load'

  STARSHIP="${STARSHIP_BIN:-$(command -v starship || true)}"
  [ -n "$STARSHIP" ] && [ -x "$STARSHIP" ] || skip "starship is not installed"

  export STARSHIP_CONFIG="$CONFIG_DIR/starship/starship.toml"
  export STARSHIP_CACHE="$BATS_TEST_TMPDIR/cache"
  export HOME="$BATS_TEST_TMPDIR/home"
  export KUBECONFIG="$BATS_TEST_TMPDIR/kubeconfig"
  mkdir -p "$HOME" "$STARSHIP_CACHE"
  unset STARSHIP_SHELL
}

# kube_context <context> [namespace]: make <context> the current one.
kube_context() {
  cat > "$KUBECONFIG" <<EOF
apiVersion: v1
kind: Config
current-context: $1
contexts:
  - name: $1
    context:
      cluster: $1
      user: $1
      namespace: ${2:-default}
clusters:
  - name: $1
    cluster:
      server: https://127.0.0.1:6443
users:
  - name: $1
    user: {}
EOF
}

@test "the Starship config loads without a warning" {
  run "$STARSHIP" print-config
  assert_success
  refute_output --partial "WARN"
  refute_output --partial "Error"
}

@test "the prompt shows the current kube context and its namespace" {
  kube_context dev-cluster apps
  run "$STARSHIP" module kubernetes
  assert_success
  assert_output --partial "dev-cluster (apps)"
}

@test "the prompt shows the kube context outside any Kubernetes project" {
  # Not only in a directory with manifests: the context matters everywhere.
  kube_context dev-cluster
  cd "$BATS_TEST_TMPDIR"
  run "$STARSHIP" prompt
  assert_success
  assert_output --partial "dev-cluster"
}

@test "a production kube context is styled apart from the others" {
  kube_context dev-cluster
  local dev
  dev=$("$STARSHIP" module kubernetes | sed 's/dev-cluster/CONTEXT/')
  kube_context my-prod-cluster
  run "$STARSHIP" module kubernetes
  assert_success
  assert_output --partial "my-prod-cluster"
  [ "$(sed 's/my-prod-cluster/CONTEXT/' <<< "$output")" != "$dev" ]
}

@test "the prompt character turns red after a failed command" {
  local ok
  ok=$("$STARSHIP" module character --status 0)
  run "$STARSHIP" module character --status 1
  assert_success
  assert_output --partial "❯"
  assert_output --partial $'\e[1;31m'
  [ "$output" != "$ok" ]
}
