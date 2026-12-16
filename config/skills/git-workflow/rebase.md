# Rebase a conflicting pull request

Reference of the `git-workflow` skill, for a pull request whose `mergeable`
is `CONFLICTING`. Done when the branch is pushed and `gh pr view --json
mergeable` no longer says `CONFLICTING`.

Fetch the base (`git fetch origin main`); `git merge-tree --write-tree
--name-only origin/main HEAD` names the conflicting files without touching the
working tree. Start the rebase, which stops at the conflicts before making any
commit:

```sh
git rebase origin/main
```

Resolve each file in the working tree — keep both sides where each added its
own line — check that no `<<<<<<<` marker is left, and run the project's
checks. Then continue, with the files you resolved; `GIT_EDITOR=true` keeps
the commit message and opens no editor:

```sh
git add AGENTS.md README.md && GIT_EDITOR=true git rebase --continue
```

A rebase that stops again repeats the last two steps. The rebase rewrote the
branch, so its push is forced, with a lease that refuses when the remote
branch moved meanwhile — the only forced push the guard allows:

```sh
git push --force-with-lease origin fix/42-retry-uploads
```

A step that the sandbox refuses (a git directory it keeps read-only) is the
owner's: hand it over as the skill's "Hand-over" says, and resolve the
files once the owner's rebase stops at them.
