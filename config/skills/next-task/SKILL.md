---
name: next-task
description: Work the next task of the project's TODO.md (or all of them, the next N, or the one matching some words), verify it, record it, commit it and open the pull request; `manual` guides you step by step through its manual steps instead.
argument-hint: "[all | N | manual [step | group] | task words]"
disable-model-invocation: true
metadata:
  opencode/slash: "false"
  opencode/autoinvoke: "false"
---

Work tasks from the current project's `TODO.md`, or guide the owner through
its manual steps (`manual`).

<!-- Single source shared by Claude Code, OpenCode and VS Code Copilot
     (linked by os/helpers/links.sh). Keep it tool-neutral. -->

The `todo-md` skill (`~/.claude/skills/todo-md/SKILL.md`) defines the file:
sections, line syntax, the English-only rule and the migration of legacy files.
Load it before the first edit and follow it for every change to `TODO.md`.
Everything you write into the project — `TODO.md`, code, comments, docs, the
commit message, the pull request — is in English, whatever the conversation language,
and reads as the owner's own work: no AI attribution, no AI tool named.

You branch, commit, push and open the pull request, as the `git-workflow`
skill (`~/.claude/skills/git-workflow/SKILL.md`) says; the owner reviews and
merges it. Every command left to the owner — a "Try it" line, a git step the
guard or the sandbox refuses you — is handed over runnable from the chat, as
that skill's "Hand-over" says: one line per `bash` block, complete, in the
order to run.

## 1. Mode

The argument is `$ARGUMENTS`. If that placeholder was left as-is (the tool did
not substitute it), the argument is whatever the user typed after the
`/next-task` command instead.

| Argument                        | Mode                                                                                 |
| ------------------------------- | ------------------------------------------------------------------------------------ |
| none                            | **single**: the next task, then stop                                                 |
| `all`                           | **batch**: every open task of `🔴 In progress` and `🟡 To do`, one at a time (§10)   |
| a number `N`                    | **batch**, limited to the next `N` tasks                                             |
| `manual` or `manual all`        | **manual**: a guided chat through the open steps of `🖐 Manual`, one at a time (§11) |
| `manual <step, group or words>` | **manual**, limited to that step (`1.2`), group (`3`) or the steps the words match   |
| any other words                 | **single**, on the open item whose line matches them (§3); ask if none or several do |

State the mode — and in batch mode the tasks in scope — before starting. In
manual mode, the skill's opening plan does it.

## 2. Prepare

1. Read `TODO.md` at the project root. If there is none, say so and stop — do
   not create one.
2. If it does not follow the `todo-md` layout, or is not in English, migrate it
   first, in one pass, as the skill says, and report the migration as its own
   change.
3. Run `git status --short` and note the changes already there: they belong to
   no task and stay out of the commit plan.
4. Find how the project verifies a change: its `AGENTS.md` / `CLAUDE.md`, then
   the `Makefile`, package scripts and CI workflows.

## 3. Pick

- With words (§1): the open item whose line matches them, in any section but
  `🖐 Manual`. Naming it is the owner's approval, even for an idea, a
  recommendation, a finding or a `BLOCKED` task — for the latter, ask how the
  blocker was resolved unless the owner said so, then remove the marker.
- Otherwise, the candidates are the open `[ ]` tasks of `🔴 In progress`, then
  `🟡 To do`, except those marked `BLOCKED`. Within a section, `(URGENT)`
  first, then the top-most. Never pick from another section: `🖐 Manual` is the
  owner's, and ideas, recommendations and security findings are not approved
  until the owner moves them to `🟡 To do`.
- Move the task, unchanged, to `🔴 In progress` (an interrupted run then leaves
  a trace) and say which task you picked.
- On a shared branch (`main`, `dev`, … — `git-workflow`), branch off it,
  named after the task (`git checkout -b feat/csv-export`); a generated
  session branch is renamed the same way. In batch mode, one branch for the
  whole run, made before the first task.
- No candidate: say so, with the number of `BLOCKED` tasks, of items waiting
  for triage and of open `🖐 Manual` steps (`/next-task manual` takes those),
  and stop.

## Agent skills

Load each of these skills at the step named here. They never override this
command or the project's guardrails: no commit, no push, and `TODO.md` stays
in the `todo-md` format.

| Skill             | When                                                                                          |
| ----------------- | --------------------------------------------------------------------------------------------- |
| `diagnosing-bugs` | §4, for a `FIX` whose cause is not known yet                                                  |
| `grilling`        | §4, when the task is ambiguous or needs the owner's decisions: one round, then carry on       |
| `tdd`             | §5, for a `FEAT` or `FIX` whose behavior a test can state first                               |
| `code-review`     | §6, once the checks pass: review the task's uncommitted changes, fix what it finds, re-verify |

## 4. Understand

- Read the code the task touches before changing anything.
- Already done, or made moot by other changes? Verify it, then record it as
  done (§7) with the evidence — no code change.
- Ambiguous, or it needs a decision only the owner can make? Ask before
  changing anything.
- Too big for one reviewable change? Split it into ordered sub-tasks: the first
  replaces it in `🔴 In progress`, the others go to the top of `🟡 To do`. Say
  so, then work the first.

## 5. Implement

- Make the smallest change that completes the task, in the style of the
  surrounding code.
- Add or update tests for the behavior you changed.
- Update what the change makes stale: `docs/` (`docs-hub` skill), `README.md`
  (`readme` skill), comments and examples.
- Follow the project's guardrails: secrets stay unread and unwritten, and the
  merge is the owner's.

## 6. Verify

- Run the project's checks that cover the change (§2). The task is done only
  when they pass; report what you ran and the result.
- A check that cannot run here (sandbox, no Docker, missing credentials,
  production or cluster access) is not a pass: add a `🖐 Manual` step with the
  exact command and its success signal, and say so.
- A failure you cannot fix within the task's scope is a blocker (§8).
- Then a **real test**, beyond the automated checks: the one command (or short
  sequence) that exercises the change the way its user would, with what
  success looks like. Run it yourself when your session allows and report the
  output; otherwise hand it to the owner, runnable, as the task's "Try it"
  line, and add
  it as a `🖐 Manual` step when the task cannot be trusted without it.

## 7. Record and commit

- Move the task from `🔴 In progress` to the top of `✅ Done`, as a done entry
  with today's real date (`date +%F`): what changed and how it was verified,
  in at most ~300 characters — the detail goes in the commit message. Prune
  `✅ Done` as the skill says.
- Whatever only the owner can do — deploy, apply, a UI setting, a secret —
  becomes `🖐 Manual` steps, referenced from the done entry.
- Single mode: commit the task's files as `git-workflow` says (Commit): the
  exact paths, `TODO.md` included unless git ignores it, the changes noted in
  §2 left out, the message following `commit-types`. Then push the branch and
  open its pull request, or sync the open one. Batch mode: the task's line of
  the grouped commit, made at the end of the run (§12).

## 8. Blocked

When a task cannot be finished — a failing check you cannot fix, a missing
decision or access, out of scope, too risky:

- Do not force it. Never delete, or mark done, a task you did not finish.
- Leave it in `🔴 In progress`, ending with
  ` — BLOCKED YYYY-MM-DD: <what is needed>`. When it waits for a manual step,
  name the step (`🖐 2.1`): `/next-task manual` lifts the marker once the
  owner has done it.
- Leave your partial changes in place, uncommitted, and list them.
- Stop and ask the owner: what went wrong, what you tried, the options you see.
  Once they decide, remove the marker and carry on.

## 9. Recommendations and security audit

Single mode: after the task. Batch mode: once, at the end, over every task of
the run. Do NOT implement them. Use the skill's line formats, and leave a
section untouched when you have nothing genuinely useful to add.

**🤖 Agent recommendations** — changes that genuinely improve the product,
grounded in evidence already in the project, not generic advice:

- Ground every suggestion in what you have: the task you just did, the code you
  touched, `README` / `docs/`, the rest of `TODO.md` (patterns in `✅ Done`,
  gaps in `🟢 Ideas / backlog`), test coverage and skipped or flaky tests,
  `git log` (recurring fixes, hot files), friction you hit. No concrete file,
  behavior or observed gap: no suggestion.
- Highest user or maintainer value first: a missing or weak capability, UX/DX
  friction or an incomplete flow next to your change; reliability gaps
  (untested paths, silent failures, missing error handling, fragile scripts);
  maintainability that unblocks future work (duplication, dead code, stale
  docs); quick wins over speculative rewrites.
- At most ~5 per run, ranked by impact, each specific and small enough to
  become a task, naming its target and benefit. Skip vague items ("improve
  performance", "add more tests"), anything already done, and duplicates
  anywhere in `TODO.md`. When the section already holds 10 open items, add
  none and say that triage is due.

**🔒 Security audit** — a brief, read-only review of the code you touched and
its immediate surroundings, separate from the recommendations:

- Secrets and credentials: hardcoded tokens or keys, secrets in config, logs or
  committed files, missing `.gitignore` / gitleaks coverage.
- Injection and unsafe execution: unquoted shell variables, `eval`,
  `curl | sh`, unvalidated input reaching commands, paths, SQL or templates.
- Supply chain: unpinned or unverified dependencies, actions, images,
  installers or downloaded scripts without checksum or signature.
- Permissions and exposure: broad file modes, wildcard allowlists (agent
  `permissions` included), world-readable secrets, services bound to `0.0.0.0`.
- Hardening: missing input validation, weak crypto or TLS settings, insecure
  defaults, missing least privilege or CI security checks.

Only issues tied to a concrete file and line, never speculative; highest
severity first; at most ~5 per run; no duplicates of anything in `TODO.md`.
Never write a secret value into `TODO.md` — its location only.

## 10. Batch mode

- Before the first task, list the `BLOCKED` tasks and ask the owner, in one
  question, which blockers are resolved: those lose their marker and join the
  scope; the others stay skipped.
- One task at a time: §3 to §8 for each, re-reading `TODO.md` before every
  pick. After each task, give its report before starting the next:

  ```text
  ✅ <TYPE>: <task>            (or ⛔ blocked: <what is needed>)
  Changed: <what, in one or two lines>
  Checks:  <commands run> → <result>
  Try it:  <command> → <what success looks like>   (ran it: <output> | yours to run)
  Commit:  <the task's own Conventional Commit message: its line in the grouped commit, §12>
  Files:   <paths>
  ```

  A "Try it" command that is yours to run follows the report as its own
  runnable `bash` block.
- The scope is frozen at the start: the candidate tasks (§3), or the first `N`
  of them. Sub-tasks from a split replace their task; what you add to other
  sections during the run is not worked.
- A task that blocks (§8) does not end the run: mark it, report it, and go on
  with the tasks that do not depend on it. Stop early only when nothing left
  can be worked without it. Ask about every blocker once, at the end.
- If the per-task checks were targeted, run the project's full check once at
  the end. When it fails, find the task that broke it and treat it as a
  blocker.
- Then §9, once, and the summary.
- Last, when `🖐 Manual` has open steps, ask the owner whether to go through
  them now; on a yes, continue with §11 in the same session.

## 11. Manual mode

The `🖐 Manual` steps are the owner's: they act, you guide. Load the
`manual-steps` skill (`~/.claude/skills/manual-steps/SKILL.md`) and follow it
from its start to its close, in place of §2 to §10 and §12: no task is
picked, and nothing outside `TODO.md` changes unless the owner asks for it.

## 12. Summary

- **Single mode**: the task (done or blocked), files changed, checks run and
  their result, the "Try it" line (§6), `🖐 Manual` steps added,
  recommendations and findings added, the branch, the commit and the pull
  request's URL (`git-workflow`, Report), and what is left to the owner: the
  review and the merge, plus any step handed over.
- **Batch mode**: tasks done, tasks blocked during the run and what each
  needs, `BLOCKED` tasks skipped, checks, the "Try it" commands still the
  owner's to run (one runnable block each), manual steps, recommendations and
  findings, then the **grouped commit**: one commit for the whole batch,
  which the owner reviews line by line in the pull request.

  ```text
  <type>: <what the batch does, in a few words>

  - <what changed for that task, in one line>
  - …
  ```

  One body line per task done; a blocked task gets none. The type is the one
  with the highest release impact among the tasks' own (`commit-types`
  skill: a breaking change, then `feat`, then `fix`, `perf`, then the hidden
  types): one commit is one changelog line, so say which tasks that line
  leaves out. Commit it as `git-workflow` says (Commit), with the files of
  the run — `TODO.md` included unless git ignores it — and that message, one
  `-m` per paragraph, `$'…'` for the multi-line ones; then push the branch and
  open its pull request, or sync the open one. End with the commit (hash and
  header), the pull request's URL and what is left to the owner: the review
  and the merge, plus any step handed over.

  Make one commit per task instead only when the owner asks for it: in order,
  each with its message and its files.
- In both, list the changes that were there before the run (§2) apart: they
  are in no commit.
- When `🖐 Manual` has open steps, end with `/next-task manual` to take them.
