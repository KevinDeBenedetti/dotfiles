# Issue hierarchy: features, user stories, tasks

<!-- Single source for the audit, new-issue, next-issue and commit skills,
     which point here. Keep it tool-neutral. -->

The issues of a project sit on up to three levels. Only a task is worked; a
feature and a user story organize tasks and close with their last one.

| Level          | Kind label        | Issue type (when the repo has types) | Holds                                      |
| -------------- | ----------------- | ------------------------------------ | ------------------------------------------ |
| **Feature**    | `kind/feature`    | `Feature`                            | user stories, or tasks directly            |
| **User story** | `kind/user-story` | none                                 | tasks                                      |
| **Task**       | `kind/task`       | `Task` (`Bug` for a bug)             | nothing: one reviewable change, one commit |

An open issue with no kind label is a task: the issues filed before this
model stay workable.

## Choosing the level

Start from the tasks: write each change one commit would make. Then group
upwards, and only where a group exists:

- **Task**: one reviewable change, with its tests and docs. A change that
  stands alone stays a task with no parent.
- **User story**: two or more tasks that together deliver one behavior to one
  user. The user is a role the project has: the owner, a contributor, an
  agent working the repository, a CI run, the end user of the app.
- **Feature**: two or more stories (or tasks, when every task serves the same
  user) that deliver one capability or harden one area.

A parent has at least two open children when it is filed: with one, file the
child alone.

## Bodies

Each body goes through `ISSUE_BODY.md` in the git directory, as the calling
skill says. A child's body starts with `Part of #<parent>`, so the link reads
the same where native sub-issues are not shown.

Feature:

```markdown
## Goal
<the capability or the area, and why it matters now>

## Scope
<what is in, what is out>

## Done when
<the check that proves the whole feature, once every child is closed>
```

User story:

```markdown
Part of #<feature>

As <role>, I want <capability>, so that <benefit>.

## Acceptance criteria
- [ ] <a behavior someone can check, with the command or the place to look>
```

Task: the calling skill's own body (`## Problem`, `## Expected`,
`## Suggested fix`), with `Part of #<story or feature>` first when it has a
parent.

## Filing a tree

Once per run, create the kind labels: `gh issue create --label` fails on a
label that does not exist, and `--force` makes these safe to repeat (it also
rewrites a label of the same name that meant something else):

```sh
gh label create kind/feature --force --color 0075CA --description "Feature: groups user stories and tasks"
gh label create kind/user-story --force --color 5319E7 --description "User story: one behavior for one user, groups tasks"
gh label create kind/task --force --color C5DEF5 --description "Task: one reviewable change, worked by /next-issue"
```

Then file top-down, so each child names a parent that exists:

1. The feature, then each story with `--parent <feature>`, then each task
   with `--parent <story>` (or `<feature>`). Every issue takes its kind
   label and its triage label (below):

   ```sh
   gh issue create --label needs-triage --label kind/task --parent 120 --title '<change> (<file or area>)' --body-file "$(git rev-parse --absolute-git-dir)/ISSUE_BODY.md"
   ```

2. `--type Feature` / `--type Task` / `--type Bug` too, when the project's
   `.agents/issue-tracker.md` says its repository has issue types.
3. When `gh issue create --help` has no `--parent` (an older `gh`), leave it
   out: the `Part of #<parent>` line is the link, and the parent you created
   in this run gets its children as a task list (`- [ ] #<number>`) through
   `gh issue edit <parent> --body-file …`.

Done when every child of the tree has its parent set — `--parent`, or the
`Part of` line and the parent's task list — and every issue has both labels.

## Triage across the tree

- Every issue of a tree carries a triage label, so a project board shows each
  one in a column. A parent's is set from its children's: `needs-info` when
  one child has it, `ready-for-agent` when all have it, otherwise
  `needs-triage`.
- **Approving a parent approves its open children**: the owner swaps the
  label of the whole tree in one command, parent and children together:

  ```sh
  gh issue edit 120 121 122 123 --remove-label needs-triage --add-label ready-for-agent
  ```

- `/next-issue` works only tasks. A feature or story named to it is worked
  through its open tasks (a feature's through its stories), in sub-issue
  order — the order of the listing below — else by number.

## Closing the tree

A child is **open** while it is neither closed nor labelled `done`: a `done`
task is finished, and only waits for its commit to reach the default branch.

- When a task is recorded `done` and it was its parent's last open child,
  the parent gets `done` too, and so on up the tree.
- GitHub closes no parent when its children close, so a commit closes it:
  when a hand-over's commits close tasks of a parent, list the parent's
  children (below) and drop those this hand-over closes and those a commit
  of the branch already closes (a `Fixes #<number>` in
  `git log --format=%B origin/<base>..HEAD`). None left: the last commit of
  the hand-over carries the parent's footer next to its own —
  `Fixes #<story>`, then `Fixes #<feature>` when the story was the feature's
  last child — and so does the pull request body.

List a parent's children that are not closed, with their labels:

```sh
gh api --paginate 'repos/{owner}/{repo}/issues/<parent>/sub_issues' --jq '.[] | select(.state == "open") | "\(.number) \([.labels[].name] | join(","))"'
```
