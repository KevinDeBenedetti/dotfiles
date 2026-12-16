#!/usr/bin/env bash
# Claude Code PermissionRequest / PermissionDenied hook — record each
# permission prompt and each auto mode classifier denial, so the rules can be
# tuned from what actually interrupts a session (docs/config/claude-code.md,
# "Permission log"). Auto mode falls back to prompting after repeated denials,
# so the denials count as much as the prompts.
#
# Appends one JSON line per event to ~/.claude/permission-log.jsonl (mode
# 600): time, event, tool, input (the command, else the path or URL, cut to
# 300 characters), cwd, mode and, for a denial, its reason. It prints nothing
# and always exits 0: it never decides a request.
#
#   DOTFILES_PERMISSION_LOG  on (default); off: log nothing.

set -uo pipefail

input=$(cat)

[ "${DOTFILES_PERMISSION_LOG:-on}" = off ] && exit 0
command -v jq >/dev/null 2>&1 || exit 0

log="$HOME/.claude/permission-log.jsonl"

line=$(printf '%s' "$input" | jq -c --arg t "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '
  (.tool_input // {}) as $i
  | {
      time: $t,
      event: .hook_event_name,
      tool: .tool_name,
      input: (($i.command // $i.file_path // $i.path // $i.notebook_path // $i.url // $i.pattern // "") | tostring | .[0:300]),
      cwd: .cwd,
      mode: .permission_mode
    }
  + (if .hook_event_name == "PermissionDenied" then {reason: .reason} else {} end)
' 2>/dev/null) || exit 0
[ -n "$line" ] || exit 0

mkdir -p "${log%/*}" 2>/dev/null
(umask 077 && printf '%s\n' "$line" >>"$log") 2>/dev/null
exit 0
