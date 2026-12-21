# Dev ports

Which host ports a project publishes on this machine, so that two projects,
or two checkouts of one project, never ask for the same port. Linked to
`~/.claude/dev-ports.md` from the dotfiles repository
(`config/agents/dev-ports.md`): edit it there.

## Slots

Every project that publishes host ports owns one **slot**: a block of 100
ports starting at `20000 + 100 × <slot>`, slot 1 to 99 (20100 to 29999). The
range stays below the ephemeral ports of macOS and Linux and clear of the
usual defaults (3000, 5000, 5432, 8080…), which another tool may hold.

Inside the slot, each port the project publishes takes a **base port**, a
multiple of 10: the main app on `+0`, the next published port on `+10`, then
`+20`, up to `+90`. The project's compose file and env files use these base
ports.

Example, slot 3: web app 20300, API 20310, Postgres 20320.

## Claim a slot

A project with no slot takes the lowest one free in the table below. The
agent working in it proposes that slot to the owner, who adds the row here
and states the slot in the project's own `AGENTS.md`. A project keeps the
ports it already publishes until it moves to its slot: until then, its
current ports are its base ports.

This file is public: a project goes in the table by the name of its public
repository, or as `private-<n>`.

| Slot | Project | Published ports |
| ---- | ------- | --------------- |

No slot is claimed yet.

## Worktrees

A worktree runs its app on the main checkout's services: databases and
containers stay on their base ports, shared, and start no second time.

- The worktree's **index** is its position in `git worktree list`, the main
  checkout left out: 1 for the first linked worktree, up to 9.
- Each app the worktree runs takes its base port plus the index: in slot 3,
  the second worktree's web app is on 20302 and its API on 20312.
- Pass the port on the command line, for that run only, never in an env
  file, which is the main checkout's: `PORT=20302 npm run dev`.
- When the app reports its port in use (a worktree added or removed shifted
  the indexes, or another server holds it), take the next index up to 9;
  past 9, ask the owner.
