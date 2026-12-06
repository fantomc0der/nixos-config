#!/usr/bin/env bash
# Build this configuration and apply it to the machine it is run on.
#
#   scripts/rebuild.sh            build and activate now (switch)
#   scripts/rebuild.sh boot       activate on the next boot
#   scripts/rebuild.sh test       activate now, but do not make it the boot default
#   scripts/rebuild.sh build      only build (leaves ./result)
#
# Anything after the action is passed on to nixos-rebuild. The host is the
# machine's hostname; set HOST to use another directory under hosts/.
set -euo pipefail

repo=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
host=${HOST:-$(hostname)}
action=${1:-switch}
[ $# -eq 0 ] || shift

[ -d "$repo/hosts/$host" ] || {
  echo "error: no hosts/$host in $repo (set HOST=<name>)" >&2
  exit 1
}

# Flakes ignore files git does not know about, which makes a forgotten
# `git add` look like a missing file. Point it out before building.
untracked=$(git -C "$repo" ls-files --others --exclude-standard)
if [ -n "$untracked" ]; then
  echo "warning: untracked files are invisible to the build (git add them):" >&2
  echo "  ${untracked//$'\n'/$'\n'  }" >&2
fi

exec nixos-rebuild "$action" --flake "$repo#$host" --sudo "$@"
