# 0028 — Toolchain sources fetched from forks that keep the pinned commits

Status: Accepted — requested by Alan ("please fork mikpe to let the
toolchain be rebuilt"), 2026-12-11.
Date: 2026-12-11
Step: after step-10 (publication of the port)

## Context

`toolchain/VERSIONS` pins mikpe's binutils, GCC and libc by commit SHA, and
`toolchain/build-toolchain.sh` fetches each one with
`git fetch --depth 1 origin <sha>`.

On 2026-12-11 the pinned binutils (`27ba481c4dcf`) and GCC (`8b18811140ea`)
commits were no longer on mikpe's branches: `cdp1802` and `gcc15-cdp1802`
are rebased onto newer upstream code, and GitHub's compare API reports the
pins as "diverged". GitHub still served them by SHA, but a commit that no
branch or tag reaches can be garbage-collected at any time. After that the
toolchain, and so every step of this course, could not be rebuilt. The libc
pin is the tip of mikpe's `master`, safe only until the next force-push.

## Options considered

1. **Keep mikpe's URLs; re-pin to his current branches when the old commits
   disappear.** Rejected: a newer GCC or binutils changes the code and the
   size tables of every step, and GCC patches 0001 and 0002 may no longer
   apply.
2. **Store source archives in this repository.** Rejected: hundreds of MB in
   the meta repository.
3. **Fork the three repositories under nuttx-time-machine and keep each
   pinned commit on a branch there; fetch from the forks.**

## Decision

Option 3. The forks `nuttx-time-machine/cdp1802-binutils-gdb`,
`nuttx-time-machine/cdp1802-gcc` and `nuttx-time-machine/cdp1802-elf-libc`
each have a branch `nuttx-cdp1802-pin` at the SHA in `toolchain/VERSIONS`.
`*_URL` point at the forks, `*_BRANCH` name that branch, and `*_SHA` are
unchanged. The comments name mikpe's upstream repository and branch.

## Consequences

- The pinned commits stay fetchable for as long as the forks exist, whatever
  happens to mikpe's branches.
- No rebuild is needed: `fetch` and the stage stamps compare the SHA, not
  the URL.
- The forks carry mikpe's work unchanged. Credit and the place to report
  problems stay with mikpe's repositories (`CONTRACT.md`, ADR 0002).
- When a pin moves, move `nuttx-cdp1802-pin` in the fork to the new SHA
  first (or add a branch), then change `toolchain/VERSIONS`.

## How to revisit

If mikpe's repositories keep these commits on a tag or branch, the URLs can
point back at them.
