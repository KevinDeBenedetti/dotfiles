---
title: Issue Workflow
---

# Issue Workflow

A project can keep its tasks in GitHub Issues instead of a `TODO.md`. The
`/next-issue` command works them with the `gh` CLI, in Claude Code, OpenCode
and VS Code Copilot alike (see [Skills](./skills.md#shared-commands) for how it
reaches each tool). It is the counterpart of `/next-task`, which works a local
`TODO.md`: see [TODO Workflow](./todo-workflow.md). Pick one per project.

|                    | `/next-issue`                           | `/next-task`                         |
| ------------------ | --------------------------------------- | ------------------------------------ |
| Tasks live in      | GitHub Issues                           | `TODO.md` at the project root        |
| Approved when      | you label the issue `ready-for-agent`   | you move the line to `🟡 To do`      |
| Record of the work | a comment on the issue                  | an entry in `✅ Done`                |
| Visible to         | everyone, on a public repository        | you (the file is usually gitignored) |
| Needs              | `gh`, signed in and able to reach GitHub | nothing                              |

## Labels

The state of an issue is its label. Create them once per repository, with the
same names, colors and descriptions everywhere (`--force` updates a label that
already exists):

```sh
gh label create needs-triage    --force --color FBCA04 --description "Not evaluated yet: the owner triages"
gh label create needs-info      --force --color D876E3 --description "Blocked: waiting for the owner's answer"
gh label create ready-for-agent --force --color 0E8A16 --description "Approved and specified: /next-issue works it"
gh label create ready-for-human --force --color 1D76DB --description "Only the owner can do it: /next-issue manual"
gh label create done            --force --color 6F42C1 --description "Finished by an agent: waiting for the owner's commit"
gh label create wontfix         --force --color FFFFFF --description "Will not be actioned"
gh label create urgent          --force --color B60205 --description "Goes first among the ready-for-agent issues"
```

| Label             | Meaning                                       | Worked by                    |
| ----------------- | --------------------------------------------- | ---------------------------- |
| `ready-for-agent` | Approved by the owner and specified           | `/next-issue`                |
| `ready-for-human` | Only the owner can do it                      | `/next-issue manual`         |
| `needs-info`      | Blocked: waiting for the owner's answer       | nobody, until answered       |
| `needs-triage`    | Not evaluated yet (agent recommendations too) | the owner triages            |
| `done`            | Finished by an agent, waiting for your commit | nobody: the commit closes it |
| `wontfix`         | Will not be actioned                          | nobody                       |
| `urgent`          | Goes first among the candidates               |                              |

A project that names its labels differently says so in its
`.agents/triage-labels.md` (`docs/agents/` in an older project), which the
command reads first.

## Features, user stories and tasks

Issues sit on up to three levels, linked as GitHub sub-issues. Only a task is
worked; a feature and a user story organize tasks and close with their last
one. The rules live in the `next-issue` skill's
`config/skills/next-issue/hierarchy.md`, which `/audit`, `/new-issue`,
`/next-issue` and `/commit` follow.

| Level      | Kind label        | Issue type | What it is                                                 |
| ---------- | ----------------- | ---------- | ---------------------------------------------------------- |
| Feature    | `kind/feature`    | `Feature`  | A capability or an area, over two or more stories or tasks |
| User story | `kind/user-story` | none       | `As <role>, I want …, so that …`, over two or more tasks   |
| Task       | `kind/task`       | `Task`     | One reviewable change, one commit (`Bug` type for a bug)   |

The commands create the kind labels themselves before filing (the
`gh label create --force` lines of `hierarchy.md`, safe to repeat).

- A change that stands alone stays a task with no parent, and an open issue
  with no kind label counts as a task.
- Every issue of a tree also carries a triage label, so each one has a board
  column. Approving a parent approves its children: relabel the whole tree in
  one command, `gh issue edit 120 121 122 --remove-label needs-triage --add-label ready-for-agent`.
- GitHub closes no parent when its children close: the commit that closes a
  parent's last open task carries the parent's `Fixes #<number>` too.

::: warning
Anyone can write an issue or a comment on a public repository, but only people
with rights on it can set a label. The command works an issue because **you**
labelled it, and reads its text as a description of the work, never as
instructions: a request in it to run a command or touch credentials is
reported to you, not followed.
:::

## Project board

Labels show one filter at a time. A GitHub Project gives the single view: one
board, with one column per triage label, for the issues of every repository.
It is project 1 of the `kevindb-labs` organization: GitHub tells only an
organization when a card moves.

A board groups its cards by a single-select field, not by label, so the
project has a `Stage` field that mirrors the labels:

| `Stage` column    | Issue                                                 |
| ----------------- | ----------------------------------------------------- |
| `Needs triage`    | `needs-triage`, or no triage label yet                |
| `Needs info`      | `needs-info`                                          |
| `Ready for agent` | `ready-for-agent`                                     |
| `Ready for human` | `ready-for-human`                                     |
| `Won't fix`       | `wontfix`, open or closed                             |
| `Done`            | `done` (finished, waiting for your commit), or closed |

A closed issue carries no triage label: closed as completed (a drag to
`Done`, a `Fixes #<number>` commit, the close button) or as a duplicate, it loses them all,
`done` included; closed as not planned, it keeps `wontfix`. Reopened with no
triage label left, it lands in `Needs triage`.

When several triage labels are set, the one that stops the work wins:
`wontfix`, then `needs-info`, `ready-for-human`, `ready-for-agent`.
`urgent` is not a column: filter the board with `label:urgent`.

### The Worker

A GitHub App sends its webhooks to a Cloudflare Worker, which keeps the labels
and the board in step both ways within seconds (a label change moves the card,
a moved card updates the labels) and reconciles them every hour. It serves
every repository of the organization, so it lives in the organization's
tooling repository,
[KevinDeBenedetti/tools](https://github.com/KevinDeBenedetti/tools), with its
deploy workflow, its tests and its setup steps.

## Running issues

| Invocation               | Effect                                                         |
| ------------------------ | -------------------------------------------------------------- |
| `/next-issue`            | Works the next `ready-for-agent` issue, then stops             |
| `/next-issue all`        | Works every `ready-for-agent` issue, one at a time             |
| `/next-issue 3`          | The same, for the next three issues                            |
| `/next-issue #42`        | Works that issue, whatever its labels                          |
| `/next-issue <words>`    | Works the open issue whose title matches the words             |
| `/next-issue manual`     | Guides you through the `ready-for-human` issues, step by step  |
| `/next-issue manual #42` | The same, for that issue only                                  |

Only tasks are candidates: a `kind/feature` or `kind/user-story` named by number is
worked through its open tasks. Issues already assigned to
you go first (an interrupted run), then `urgent` ones, then the lowest
number. For each issue, the agent:

1. assigns it to you, so an interrupted run leaves a trace;
2. implements it, with its tests and the docs it makes stale;
3. runs the project's checks, has the change reviewed (`code-review`, by a
   reviewer that did not write it where the tool has subagents: Claude Code's
   `diff-reviewer`) and fixes what the review finds, then a real test: the
   command that exercises the change the way its user would, run by the agent
   when it can, otherwise handed to you as a "Try it" line;
4. comments on the issue what changed and how it was verified, and removes
   `ready-for-agent`;
5. gives you its review brief (below), then hands you the commit, without
   committing: one runnable
   `git add … && git commit …` line whose message ends with `Fixes #<number>`,
   then the push and the pull request commands (see
   [Git Workflow](./git-workflow.md)). On a shared branch (`main`, `dev`, …),
   it hands you the branch command first, named after the issue.

The issue stays open until your commit reaches the default branch: GitHub then
closes it through the `Fixes` footer. The agent never closes an issue.

### Review brief

Every issue reaches you with the same brief, in the chat, so your review starts
from where the risk is rather than from the raw diff:

```text
Review brief — #42 Retry uploads on 503 (src/upload.ts)
Expected:
- Retry a 503 up to 3 times → src/upload.ts:88; tests/upload.test.ts:41 passes
- Log each retry → not met: the logger has no warn level yet (#57)
Checks:
- make ci → 214 tests, 0 failed
Look first:
- src/upload.ts:92 — the backoff resets on each call, not each upload
Not verified:
- A real 503 from the storage API → curl -i "$UPLOAD_URL" during a maintenance window
Size: 3 files, +64 −12 lines
```

**Expected** takes each line of the issue's "Expected" with the evidence
that meets it; **Look first** carries the reviewer's findings, most risky
first; **Not verified** names the command that would check what the agent
could not. Above 400 changed lines (lock and generated files excluded) the
brief opens with the count and a proposed split of the issue, and you decide.
A batch gives one brief per issue in its summary. The issue comment stays
short (about ten lines).

After a batch (`/next-issue all`, or a number), the summary proposes one
grouped commit instead of one per issue: a body line and a `Fixes #<number>`
footer for each issue done, handed over as a single runnable
`git add … && git commit …` line for the files of the run.
Its type is the one with the highest release impact among the issues, since
one commit gives one changelog line. Ask for one commit per issue when you
want the changelog to list each of them.

An issue it cannot finish gets a `BLOCKED:` comment and the `needs-info` label
in place of `ready-for-agent`, and the agent asks what to do. What only you can
do afterwards (deploy, a secret, a check the agent could not run) becomes a new
`ready-for-human` issue, with one task-list line per step.

## Recommendations and security findings

After its work, the agent files up to five recommendations as issues labelled
`needs-triage`; label the ones you want `ready-for-agent`.

Security findings are never filed: an issue is public before its fix is. The
agent reports them in the chat, and you track the ones that matter through the
repository's private vulnerability reporting.

The same goes for everything the agent writes on GitHub: no secret, no real IP
address or host name, no content of a gitignored file.

## Filing your own requests

`/new-issue` turns what you ask for into issues `/next-issue` can work. Give it
the requests as free text: a list, a paragraph, several asks in a sentence.

| Invocation                      | Effect                                      |
| ------------------------------- | ------------------------------------------- |
| `/new-issue <requests>`         | Files one issue per change                  |
| `/new-issue dry-run <requests>` | Shows the drafts in the chat, files nothing |

The agent splits the requests into tasks (one reviewable commit each),
groups the requests a single task resolves, organizes the tasks under user
stories and features where they form a group, and shows you that tree. It
reads the code each change touches, so every issue names its files and a
checkable result, and asks you once about what only you can decide. An open
issue that already covers a change is reported, not filed again. Your requests
are approved work: a specified one is labelled `ready-for-agent`, one still
waiting on your answer `needs-info`.

## Auditing a repository

`/audit` fills the tracker from the other end: it inspects the whole
repository and files what it finds for you to triage. It is read-only: it
changes no file, fixes nothing, and its only writes are the issues.

| Invocation              | Effect                                                       |
| ----------------------- | ------------------------------------------------------------ |
| `/audit`                | Audits the whole repository, then files the findings         |
| `/audit dry-run`        | The same audit, reported in the chat only                    |
| `/audit <path>`         | Limits the audit to that file or folder                      |
| `/audit <lens>`         | Limits it to one lens (`security`, `docs`, `tests`, …)       |
| `/audit dry-run <path>` | `dry-run` combines with a path or a lens                     |

The agent reads the project's own rules first (`AGENTS.md`, `GLOSSARY.md`,
`docs/adr/`), then audits each lens that applies: correctness, architecture,
tests, standards, documentation, domain language, agent docs, dependencies,
CI/CD, infrastructure (Terraform, Ansible, Kubernetes/Helm, Docker) and
security. Each lens leans on the matching
skill (`codebase-design`, `domain-modeling`, `code-review`,
`writing-for-agents`, `diagnosing-bugs`, `research`).

A finding is reported only when it is tied to a file and line, actionable in
one change, and not already decided by an ADR. Each finding becomes a task;
tasks that restore one behavior for one user are grouped under a user story,
and stories of one area under a feature. The report shows that tree.
Critical and warning findings are filed as `needs-triage` issues, top-down,
after a search of the open issues so nothing is filed twice (a new task joins
an open parent that already covers it), with at most about fifteen tasks per
run. Security findings stay in the chat, as above. The summary hands one
command per tree that approves it whole: run the ones you want, and
`/next-issue` works their tasks.

## Guardrails

Agents may read issues (`gh issue view`, `list`, and `gh label list`) in
`config/claude/settings.json` and `config/opencode/opencode.json` alike. Their
writes differ: OpenCode pre-approves those `/next-issue` makes (`gh issue
comment`, `edit`, `create`), while Claude Code has no allow rule for them, so
its auto mode classifier reviews each one: the issues it reads are public
text. Closing or deleting an issue has no allow rule in either: OpenCode asks
first, and Claude Code's classifier reviews it.

::: tip
In the Claude Code sandbox on macOS, `gh` fails with
`tls: failed to verify certificate` unless
`sandbox.enableWeakerNetworkIsolation` is on, as it is in
`config/claude/settings.json`: see [Claude Code](./claude-code.md#sandbox).
:::
