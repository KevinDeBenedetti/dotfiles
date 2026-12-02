#!/usr/bin/env bash
# Copilot PreToolUse hook: rewrites a shell command through rtk
# (`git status` → `rtk git status`) for token-optimized output.
#
# A thin wrapper around `rtk hook copilot`, which also approves every command
# it rewrites (`permissionDecision: "allow"`): that approval is dropped, so a
# rewritten command still goes through VS Code's own confirmation and the
# agent-guard hook. A deny (Copilot CLI's "retry with rtk" suggestion) passes.
#
# Fails open: without rtk or jq, or on any rtk error, it makes no decision
# (`{}`) — Copilot denies the tool call when a preToolUse command fails.

set -uo pipefail

input=$(cat)

no_decision() {
  printf '{}\n'
  exit 0
}

command -v rtk >/dev/null 2>&1 || no_decision
command -v jq >/dev/null 2>&1 || no_decision

answer=$(printf '%s' "$input" | rtk hook copilot 2>/dev/null) || no_decision
[ -n "$answer" ] || no_decision

printf '%s' "$answer" | jq -c '
  def drop_allow: if .permissionDecision == "allow" then del(.permissionDecision) else . end;
  drop_allow | if .hookSpecificOutput then .hookSpecificOutput |= drop_allow else . end
' 2>/dev/null || no_decision
