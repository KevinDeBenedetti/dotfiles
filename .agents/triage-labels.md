# Triage Labels

The skills speak in terms of five canonical triage roles. This repository uses
them as GitHub labels, each named after its role, plus `urgent` and `done`.

| Label             | Meaning                                                               |
| ----------------- | --------------------------------------------------------------------- |
| `needs-triage`    | The owner has not evaluated it yet                                    |
| `needs-info`      | Waiting on the owner for information                                  |
| `ready-for-agent` | Approved and fully specified: `/next-issue` works it                  |
| `ready-for-human` | Only the owner can do it: `/next-issue manual` guides them            |
| `wontfix`         | Will not be actioned                                                  |
| `done`            | Finished by an agent: waiting for the owner's commit, which closes it |
| `urgent`          | Goes first among the `ready-for-agent` issues                         |

A closed issue carries none of them but `wontfix`: the board's Worker removes
them when an issue is closed as completed, so `done` only ever marks open work
waiting for the owner's commit.

The kind labels `kind/feature`, `kind/user-story` and `kind/task` give an issue's level, not
its state (the `next-issue` skill's `hierarchy.md`).

`ready-for-agent` is the owner's approval: an agent sets it only when the owner
says so, on the sub-issues it cuts from an approved issue, or on the issues
`/new-issue` files from the owner's own requests. New tickets an agent files on
its own take `needs-triage`.
