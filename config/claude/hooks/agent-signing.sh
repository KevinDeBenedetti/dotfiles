#!/usr/bin/env bash
# Claude Code SessionStart hook — make the session's git sign with the agent
# signing key. The sandbox blocks the ssh-agent socket and denies reading
# ~/.ssh/**, so the owner's key cannot sign there; a signing-only key at
# ~/.config/git/agent_signing_ed25519 can (docs/config/git.md).
#
# Appends `export GIT_CONFIG_GLOBAL=<home>/.config/git/agent.gitconfig` to
# $CLAUDE_ENV_FILE, which Claude Code runs before each later shell command.
# GIT_CONFIG_GLOBAL, not GIT_CONFIG_COUNT/KEY/VALUE: the sandbox sets those
# itself (safe.directory). The path is computed here because settings.json
# `env` values are copied as written, `~` and `$HOME` included.
#
# Writes nothing when the key, the agent gitconfig or $CLAUDE_ENV_FILE is
# missing: git then signs as it does outside the session. Prints nothing,
# never blocks the session, always exits 0.

set -uo pipefail

cat >/dev/null # the event's JSON: nothing in it is needed

[ -n "${CLAUDE_ENV_FILE:-}" ] || exit 0
agent_config="$HOME/.config/git/agent.gitconfig"
[ -f "$agent_config" ] || exit 0
[ -f "$HOME/.config/git/agent_signing_ed25519" ] || exit 0

printf "export GIT_CONFIG_GLOBAL='%s'\n" "$agent_config" >>"$CLAUDE_ENV_FILE"
exit 0
