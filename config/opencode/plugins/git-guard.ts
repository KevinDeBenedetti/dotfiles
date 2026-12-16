// OpenCode plugin: runs the shared git guard (config/claude/hooks/git-guard.sh)
// on every shell command, since no glob of opencode.json's permission.bash can
// tell a push of the agent's own branch from a push to main or a forced one.
// The agent commits, pushes its branch and opens the pull request; the owner
// merges. The guard prints a deny decision as JSON, or nothing.

import { spawnSync } from "node:child_process"
import { existsSync } from "node:fs"
import { homedir } from "node:os"
import { fileURLToPath } from "node:url"

// The checkout's script when the plugin is loaded through its link, else the
// one os/helpers/links.sh installs for Claude Code.
function guardPath(): string | null {
  const candidates = [join(homedir(), ".claude/hooks/git-guard.sh")]
  try {
    candidates.unshift(fileURLToPath(new URL("../../claude/hooks/git-guard.sh", import.meta.url)))
  } catch {
    // import.meta.url is not a file URL: the installed script only.
  }
  return candidates.find((p) => existsSync(p)) ?? null
}

function join(dir: string, path: string): string {
  return dir.replace(/\/+$/, "") + "/" + path
}

const NAMES_GIT = /(^|[^\w.-])(git|gh)(\s|$)/

const isShell = (tool: unknown) => ["bash", "shell"].includes(String(tool ?? "").toLowerCase())

// Throws the guard's reason when it denies the shell command of `args`. Without
// the guard, a command that runs git or gh is refused: fail closed.
function check(args: any): void {
  const command = args?.command
  if (typeof command !== "string" || !NAMES_GIT.test(command)) return
  const guard = guardPath()
  if (guard === null) throw new Error("git-guard.sh is not installed: git and gh commands are blocked by git-guard")
  const run = spawnSync("bash", [guard], {
    input: JSON.stringify({ tool_input: { command } }),
    encoding: "utf8",
  })
  const out = (run.stdout ?? "").trim()
  if (out === "") return
  let reason = "blocked by git-guard"
  try {
    const decision = JSON.parse(out)?.hookSpecificOutput
    if (decision?.permissionDecision !== "deny") return
    reason = decision.permissionDecisionReason ?? reason
  } catch {
    // Unreadable output: refuse, as the guard printed something.
  }
  throw new Error(reason)
}

// A plain object with both entrypoints, as secret-guard.ts: OpenCode 2.x calls
// setup(), 1.x server(). A hook that throws refuses the call before the tool
// runs, in both.
const GitGuardPlugin = {
  id: "git-guard",

  async setup(ctx: any) {
    await ctx?.tool?.hook?.("execute.before", async (e: any) => {
      if (isShell(e?.tool)) check(e?.input)
    })
  },

  async server() {
    return {
      "tool.execute.before": async (call: any, output: any) => {
        if (isShell(call?.tool)) check(output?.args)
      },
    }
  },
}

export default GitGuardPlugin
