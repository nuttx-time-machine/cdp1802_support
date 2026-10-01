#!/usr/bin/env bash
# scripts/legacy-setup.sh -- create the NuttX 7.18 working trees of the
#   legacy track (amendment A6): legacy/nuttx and legacy/apps are git
#   worktrees of the nuttx/ and apps/ submodule repositories, on branch
#   cdp1802-7.18.  The nuttx branch holds the CDP1802 backport on top of
#   the nuttx-7.18 tag; apps is the nuttx-7.18 tag unchanged.  Run once;
#   it does nothing for a tree that already exists.
set -euo pipefail
cd "$(dirname "$0")/.."

for repo in nuttx apps; do
  if [ -e legacy/$repo/.git ]; then
    echo "legacy/$repo: exists ($(git -C legacy/$repo rev-parse --abbrev-ref HEAD))"
    continue
  fi
  if git -C $repo rev-parse --verify -q cdp1802-7.18 > /dev/null; then
    git -C $repo worktree add ../legacy/$repo cdp1802-7.18
  else
    git -C $repo worktree add -b cdp1802-7.18 ../legacy/$repo nuttx-7.18
  fi
done
