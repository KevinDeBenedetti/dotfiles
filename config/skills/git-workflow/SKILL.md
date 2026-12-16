---
name: git-workflow
description: Git and GitHub steps of an agent that commits on a branch of its own, pushes it and opens the pull request, while the owner reviews and merges - branch, commit, push, pull request, rebase, and the runnable hand-over of a step the agent cannot run. Use whenever work ends in a commit; when it sits on main, master, dev or develop (branch first); when you commit, push, or open or sync a pull request; when a git step is denied or fails; after the owner commits or pushes; and for the commit and pr commands.
---

# Git workflow

You take the work to a pull request: branch, commit, push, open it. The owner
reviews and merges it. Every tool's guard holds that line, and the GitHub
ruleset of the default branch holds it server-side.

| Yours                                                            | The owner's                                    |
| ---------------------------------------------------------------- | ---------------------------------------------- |
| `git checkout -b`, `git branch -m` on an unpushed session branch | the merge of the pull request                  |
| `git add` with exact paths, `git commit`                         | a step the guard or the sandbox refuses you,   |
|                                                                  | a rebase's continue included                   |
| the push of your branch, with `-u` the first time                | a prompting command: `git add -p`, `rebase -i` |
| `gh pr create`, `gh pr edit`, `gh pr ready`                      |                                                |
| `git rebase`, its resolution and its push with a lease           |                                                |

The guard refuses, and nothing you do works around it: a push that does not
name its remote and branch (a bare `git push`), one to `main`, `master`,
`dev`, `develop` or `HEAD`, `--force` / `-f` / `+<refspec>` (with a lease
is allowed), `--no-verify` on a commit or a push, tags, `--all`, `--mirror`, a
remote branch's deletion, and every merge of a pull request — by `gh`, its
API or auto-merge. Approving a pull request is the owner's too.

Long text passed to `gh` — a pull request body, an issue body or comment —
goes through a file and `--body-file <path>`: the shell never reads it, so its
backticks, `$` and quotes stay as written. Write the file with your file tool
(a heredoc would put the text back on the command line), out of the working
tree so that it is never staged:

- in the git directory (`git rev-parse --absolute-git-dir`), one per worktree;
- in a linked worktree (`worktree` skill) whose git directory, inside the main
  checkout's `.git/`, your file tool may not write: under `$TMPDIR`, named
  after the main checkout's directory and the worktree's, since every session
  shares `$TMPDIR` — `$TMPDIR/<repo>-<worktree>-ISSUE_BODY.md`. A command the
  owner runs takes that path expanded: their shell has a `$TMPDIR` of its own.

## Branch first

`main`, `master`, `dev`, `develop` and the remote's default branch
(`git symbolic-ref --short refs/remotes/origin/HEAD`) are **shared**: work
reaches them through a pull request. When the current branch
(`git branch --show-current`) is shared and the work will end in a commit,
branch off it as soon as you know what the work is, before the first change
when you can:

```sh
git checkout -b fix/42-retry-uploads
```

- Name: `<type>/<slug>`, the type the commit will take (`commit-types`), the
  slug two to five lowercase words joined by `-`; `<type>/<number>-<slug>` for
  an issue, with no AI tool in a branch name. It must be free:
  `git branch --all --list '*<name>'` prints nothing.
- `git checkout -b` takes the uncommitted changes along.
- Commits already made on the shared branch, and not pushed, go along too.
  Once the new branch holds them, put the shared branch back where the remote
  has it — nothing is lost, the commits stay on the new branch:
  `git branch -f main origin/main`.

## Session branch

A branch generated for the session — by the Claude desktop app,
`<prefix>/<words>-<6 hex>` (`claude/fix-login-redirect-a1b2c3`), or by
`claude --worktree <name>`, `worktree-<name>` — with no upstream yet, is
renamed after the work before its first push: `git branch -m <type>/<slug>`,
so no `claude/` prefix ever reaches the remote. Read
[session-branch.md](./session-branch.md) first: how to tell such a branch, and
the rename that fails on a read-only `.git/config`.

## Commit

Done when `git status --short` shows none of the piece's files and the
commit's hooks passed.

1. The piece: the files of the work, listed with
   `git status --short --untracked-files=all`. The changes that were there
   before the work stay out; so do generated files and anything that looks
   like a secret (`.env*`, `*.pem`, `*.key`, a token in a diff): list them and
   ask. A test goes in the same commit as the change it covers: the project's
   hooks may test the staged content only. A file that holds both the work and
   earlier changes cannot be staged whole: hand its `git add -p` to the owner,
   *in a terminal* (Hand-over, below), and once they say it is staged, commit
   it yourself, before the push.
2. Stage the exact paths and commit, with one `-m` per paragraph of the
   message: header, body, footers. The message follows `commit-types`, its
   rule on AI attribution included.

   ```sh
   git add src/upload.ts tests/upload.test.ts && git commit -m 'fix(upload): retry on 503' -m $'- retry three times with backoff\n- log each retry' -m 'Fixes #42'
   ```

3. The project's hooks run on the commit. One that fails stops it: read its
   output, fix what is yours, stage again and commit again. A hook that only
   rewrote files (a formatter) needs the rewritten files staged again.

## Push

With `-u` the first time (`git rev-parse --abbrev-ref '@{upstream}'` fails),
without it after; always the remote and the branch, which the guard requires:

```sh
git push -u origin fix/42-retry-uploads
```

The
project's hooks run on the push too, as on the commit. A push rejected because
the remote branch moved (`fetch first`): `git pull --rebase origin <branch>`,
then push again. Where the sandbox keeps `.git/config` read-only, `-u` pushes
and then fails to record the upstream ("could not lock config file"): the
branch is on the remote once `git ls-remote --heads origin <branch>` prints
it. A push the sandbox refuses outright (no credentials) is handed over.

## Pull request

Done when the pull request is open, its title and body match the branch, and
you gave its URL.

### Find it

`gh pr view --json number,state,title,body,url,baseRefName,mergeable` on the
current branch. An `OPEN` result is the pull request to sync; nothing, or only
a `CLOSED` or `MERGED` one, means a new one. A shared branch has none: branch
first. `mergeable` at `CONFLICTING` comes first: no check runs on it until it
is rebased (below).

### Write it

- **Base**: the open pull request's base; else the base the owner named; else,
  of the default branch and `dev` / `develop` when the remote has them, the one
  with the fewest `git rev-list --count origin/<base>..HEAD` — the branch it
  was cut from. A tie goes to `dev` / `develop`.
- **Scope**: everything the branch brings to its base —
  `git log --format='%h %s' origin/<base>..HEAD` and
  `git diff --stat origin/<base>...HEAD`.
- **Title**: a Conventional Commit header (`commit-types`) for the whole
  branch: the commit's own header on a one-commit branch; otherwise the type
  with the highest release impact among the commits, and a summary that
  covers them.
- **Body**: the pull request template, when the repository or the account's
  `.github` repository has one — a pull request opened on GitHub already
  carries it: fill its sections in place, and keep its comments and any block
  a workflow rewrites (`<!-- pr-description:start -->` … `end`). Without a
  template, `## Summary` — what changed and why, a few bullets — and
  `## Evidence` — the checks run and their result. Then one `Fixes #<number>`
  line per issue the branch closes. The owner reviews the change here, file by
  file: say what to look at first when one file carries the risk. In English,
  with nothing that could not go in a commit (no secret, no real IP address or
  host name), no AI attribution and no AI tool named, in the title too.
- Write the body to `PR_BODY.md` in the place above —
  `$TMPDIR/<repo>-<worktree>-PR_BODY.md` in a linked worktree whose git
  directory you may not write.

### Open a new one

After the push:

```sh
gh pr create --base main --title 'fix(upload): retry on 503' --body-file "$(git rev-parse --absolute-git-dir)/PR_BODY.md"
```

Add `--draft` while the work is unfinished: a check still failing, a blocked
issue. Mark it ready (`gh pr ready <number>`) once that changes.

### Sync an open one

Compare its title and body with what you wrote. Up to date: give its URL.
Otherwise fold in what the owner added by hand that still holds —
screenshots, links, notes, ticked boxes — and update it, after the push: a
pull request describes pushed commits. A title that ends in `…` was cut by
GitHub at 72 characters, its end moved to the top of the body: put both back.

```sh
gh pr edit 87 --title 'feat(issues): sync triage labels to the project board' --body-file "$(git rev-parse --absolute-git-dir)/PR_BODY.md"
```

### Rebase a conflicting one

A pull request in conflict with its base is rebased before anything else: you
rebase, resolve, continue and push with a lease. The exact sequence is in
[rebase.md](./rebase.md): read it before the first command.

## Hand-over

A step that is the owner's — the merge, a command the guard denies or that
waits for a confirmation you cannot get, one that fails on the sandbox
(credentials it hides, a read-only `.git/config`), a prompting command — is
handed over **runnable**: the owner runs it from the chat — the Run button the
Claude desktop app shows on a one-line `bash` block, `!<command>` in the
Claude Code CLI — or from any terminal. Every such command:

- sits alone in a fenced block tagged `bash`, on one line, in the order to run;
- is complete: real paths, branch name, issue and PR numbers, the whole
  message. A `<placeholder>` is a question you have not asked yet: find the
  value or ask for it;
- runs from the repository root;
- quotes text in single quotes, or `$'…'` when the text holds a newline (`\n`)
  or a single quote (`\'`): bash and zsh read both alike and expand nothing
  inside them — no `$`, backtick or `!`;
- runs without a prompt or an editor: `git commit` always takes `-m`. A
  command that prompts — `git add -p`, `git rebase -i` — is marked
  *in a terminal*: the chat cannot answer it.

Then carry on from what the owner's output shows. The merge itself is never
handed as a command: the owner merges on GitHub once the review is done.

## Report

The branch, the commits made (hash and header), the pull request's URL and
whether it is a draft, and what is left to the owner: the review and the
merge, plus any step handed over.

## After the owner commits or pushes

The owner says they committed or pushed, or the output of a `git commit` or
`git push` they ran from the chat lands in the conversation:

- **Failed** — a hook's `Failed`, `rejected`, `error:`: fix what is yours,
  then run the step again yourself.
- **Committed** on a shared branch: branch off it, which takes the commit
  along (Branch first); then push the new branch and open its pull request.
- **Committed** on a branch of its own: push it, then the pull request step.
- **Pushed**: sync the open pull request, or open it. A push to a shared
  branch has no pull request: nothing to sync.
