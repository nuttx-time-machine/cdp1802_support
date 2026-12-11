#!/usr/bin/env bash
# scripts/legacy-setup.sh -- create the NuttX 7.18 working trees of the
#   legacy track (amendment A6): legacy/nuttx and legacy/apps are git
#   worktrees of the nuttx/ and apps/ submodule repositories, on branch
#   cdp1802-7.18.  The nuttx branch holds the CDP1802 backport on top of
#   the nuttx-7.18 tag; apps is the nuttx-7.18 tag unchanged.  Run once;
#   it does nothing for a tree that already exists.
#   In a fresh clone the branch exists only as origin/cdp1802-7.18 (the
#   submodule's fork); the worktree then tracks it.  nuttx never falls back
#   to the bare nuttx-7.18 tag: that tree has no CDP1802 port.
set -euo pipefail
cd "$(dirname "$0")/.."

for repo in nuttx apps; do
  if [ -e legacy/$repo/.git ]; then
    echo "legacy/$repo: exists ($(git -C legacy/$repo rev-parse --abbrev-ref HEAD))"
    continue
  fi
  if git -C $repo rev-parse --verify -q refs/heads/cdp1802-7.18 > /dev/null; then
    git -C $repo worktree add ../legacy/$repo cdp1802-7.18
  elif git -C $repo rev-parse --verify -q refs/remotes/origin/cdp1802-7.18 > /dev/null; then
    git -C $repo worktree add --track -b cdp1802-7.18 ../legacy/$repo origin/cdp1802-7.18
  elif [ $repo = apps ]; then
    git -C $repo worktree add -b cdp1802-7.18 ../legacy/$repo nuttx-7.18
  else
    echo "legacy-setup: $repo has no branch cdp1802-7.18;" \
         "run 'git -C $repo fetch origin cdp1802-7.18:cdp1802-7.18'" >&2
    exit 1
  fi
done
