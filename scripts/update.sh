#!/usr/bin/env bash
# Update pinned inputs in flake.lock, build the result, and show what would
# change on this machine. Nothing is activated.
#
#   scripts/update.sh                   update every input
#   scripts/update.sh nixpkgs           update only nixpkgs
#   scripts/update.sh caelestia-shell caelestia-dots
#
# Input names are the ones in flake.nix. Afterwards:
#   scripts/rebuild.sh                  apply it
#   git commit flake.lock               keep it
#   git checkout flake.lock             or throw the update away
set -euo pipefail

repo=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
host=${HOST:-$(hostname)}
cd "$repo"

[ -d "hosts/$host" ] || {
  echo "error: no hosts/$host in $repo (set HOST=<name>)" >&2
  exit 1
}

nix flake update "$@"

if git diff --quiet -- flake.lock; then
  echo "Already up to date."
  exit 0
fi

echo
echo "==> Building $host with the updated inputs"
out=$(nix build ".#nixosConfigurations.$host.config.system.build.toplevel" --no-link --print-out-paths)

echo
echo "==> Package changes compared to the running system"
nix store diff-closures /run/current-system "$out"

echo
echo "Not applied yet. Apply with scripts/rebuild.sh, then commit flake.lock."
