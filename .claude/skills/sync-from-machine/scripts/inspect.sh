#!/usr/bin/env bash
# Report where this machine and the nixos-config repository disagree.
#
# Read-only: it builds the repository's configuration (into the Nix store, no
# ./result link) and compares it with what is running. It activates nothing,
# changes no file and needs no sudo.
#
#   inspect.sh            report for this machine's hostname
#   HOST=laptop inspect.sh
#
# Every section ends up as OK, DRIFT (something to look at) or INFO (context).
set -uo pipefail

repo=$(git -C "$(dirname "$(readlink -f "$0")")" rev-parse --show-toplevel) || exit 1
host=${HOST:-$(hostname)}
user=$(id -un)
config=${XDG_CONFIG_HOME:-$HOME/.config}
export NIX_CONFIG="extra-experimental-features = nix-command flakes"
cd "$repo" || exit 1

drift=0
section() { printf '\n== %s ==\n' "$*"; }
ok() { echo "OK     $*"; }
info() { echo "INFO   $*"; }
bad() {
  echo "DRIFT  $*"
  drift=$((drift + 1))
}
indent() { sed 's/^/       /'; }

[ -d "hosts/$host" ] || {
  echo "error: no hosts/$host in $repo (set HOST=<name>)" >&2
  exit 1
}

# --- 1. Repository ----------------------------------------------------------

section "1. Repository ($repo, host $host)"
info "HEAD: $(git log -1 --format='%h %s (%cd)' --date=short)"
if [ -n "$(git status --porcelain)" ]; then
  bad "uncommitted changes:"
  git status --short | indent
  git ls-files --others --exclude-standard | grep -q . &&
    echo "       (untracked files are invisible to the build until 'git add')"
else
  ok "working tree clean"
fi
if upstream=$(git rev-parse --abbrev-ref '@{u}' 2>/dev/null); then
  read -r ahead behind < <(git rev-list --left-right --count "HEAD...$upstream")
  if [ "$ahead$behind" = 00 ]; then
    ok "level with $upstream (as of the last fetch)"
  else
    info "$ahead ahead of, $behind behind $upstream (as of the last fetch)"
  fi
fi

# --- 2. System --------------------------------------------------------------

section "2. Running system vs. what the repository builds"
cur=$(readlink -f /run/current-system)
new=$(nix build --no-link --print-out-paths \
  ".#nixosConfigurations.$host.config.system.build.toplevel" 2>"${TMPDIR:-/tmp}/inspect-build.$$")
if [ -z "$new" ]; then
  bad "the repository does not build:"
  tail -n 20 "${TMPDIR:-/tmp}/inspect-build.$$" | indent
fi
rm -f "${TMPDIR:-/tmp}/inspect-build.$$"

if [ -e "$cur/etc/systemd/system/home-manager-$user.service" ]; then
  mode=flake
  info "this machine runs a system built from a flake with Home Manager (this repository)"
else
  mode=legacy
  info "this machine does NOT run this repository's configuration yet (no Home Manager;"
  info "its source of truth is /etc/nixos and the files in ~/.config)"
fi

if [ -n "$new" ]; then
  if [ "$new" = "$cur" ]; then
    ok "identical: the running system is exactly what the repository builds"
  else
    # Lines of `nix store diff-closures` going from the repository's build to
    # the running system, colours removed. "x → ∅" is only in the repository,
    # "∅ → x" only on the machine, "x → y" a different version; lines without
    # an arrow are size changes of otherwise equal packages.
    changes=$(nix store diff-closures "$new" "$cur" 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -v '^nixos-system-')
    machine_side=$(grep '→' <<<"$changes" | grep -v '→ ∅')
    repo_side=$(grep -c '→ ∅' <<<"$changes")
    if [ -n "$machine_side" ]; then
      bad "the machine has packages or versions the repository does not build (repository → machine):"
      echo "$machine_side" | indent
    elif [ $mode = legacy ]; then
      ok "nothing on the machine that the repository lacks"
    fi
    if [ "$repo_side" -gt 0 ]; then
      if [ $mode = legacy ]; then
        info "the repository adds $repo_side packages and files the machine does not have yet (Home Manager, its files, claude-code, herdr): expected until it is switched over"
      else
        bad "the repository has $repo_side packages or files that are not active on the machine (changes not applied yet):"
        grep '→ ∅' <<<"$changes" | indent
      fi
    fi
    [ -n "$machine_side" ] || [ "$repo_side" -gt 0 ] ||
      info "the two systems differ only in configuration files, not in packages: compare the sections below"
  fi
fi
boot=$(readlink -f /nix/var/nix/profiles/system)
[ "$boot" = "$cur" ] ||
  info "the running system is not the boot default (a 'test' activation, or a 'boot' waiting for a reboot)"

sys_rev=$(nixos-version --revision 2>/dev/null)
lock_rev=$(jq -r '.nodes[.nodes.root.inputs.nixpkgs].locked.rev' flake.lock)
if [ "$sys_rev" = "$lock_rev" ]; then
  ok "nixpkgs revision matches flake.lock (${lock_rev:0:12})"
else
  bad "nixpkgs: machine runs ${sys_rev:0:12}, flake.lock pins ${lock_rev:0:12}"
fi

# --- 3. /etc/nixos ----------------------------------------------------------

section "3. /etc/nixos"
if [ $mode = flake ]; then
  if [ -e /etc/nixos/configuration.nix ]; then
    info "still present but unused on this machine"
  else
    ok "not present"
  fi
elif [ -d /etc/nixos ]; then
  last_commit=$(git log -1 --format=%ct -- modules hosts flake.nix)
  for f in /etc/nixos/*.nix /etc/nixos/*.patch; do
    [ -e "$f" ] || continue
    base=$(basename "$f")
    case $base in
      hardware-configuration.nix) twin=hosts/$host/hardware-configuration.nix ;;
      *.patch) twin=$(find modules -name "$base" | head -n1) ;;
      *) twin= ;;
    esac
    when=$(date -r "$f" '+%Y-%m-%d %H:%M')
    if [ -n "$twin" ] && cmp -s "$f" "$twin"; then
      ok "$base ($when) is identical to $twin"
    elif [ -n "$twin" ]; then
      bad "$base ($when) differs from $twin (- repository, + machine):"
      diff -u "$twin" "$f" | tail -n +3 | head -n 60 | indent
    elif [ "$(stat -c %Y "$f")" -gt "$last_commit" ]; then
      bad "$base ($when) was edited after the repository's last configuration commit: compare it by hand"
    else
      info "$base ($when) is older than the repository's last configuration commit"
    fi
  done
fi

# --- 4. Hardware ------------------------------------------------------------

section "4. Hardware configuration"
if command -v nixos-generate-config >/dev/null &&
  hw=$(nixos-generate-config --show-hardware-config 2>/dev/null) && [ -n "$hw" ]; then
  if cmp -s <(echo "$hw") "hosts/$host/hardware-configuration.nix"; then
    ok "hosts/$host/hardware-configuration.nix matches this machine"
  else
    bad "hosts/$host/hardware-configuration.nix differs from what this machine generates (- repository, + machine):"
    diff -u "hosts/$host/hardware-configuration.nix" <(echo "$hw") | tail -n +3 | head -n 60 | indent
  fi
else
  info "could not run nixos-generate-config; skipped"
fi

# --- 5. Packages installed by hand ------------------------------------------

section "5. Packages installed by hand (nix profile)"
profile=$(nix profile list --json 2>/dev/null |
  jq -r '.elements | to_entries[] | [.key, (.value.originalUrl // .value.url // "-"), (.value.storePaths | join(" "))] | @tsv')
if [ -z "$profile" ]; then
  ok "none"
else
  closure=$([ -n "$new" ] && nix-store -qR "$new")
  while IFS=$'\t' read -r name url paths; do
    missing=
    for p in $paths; do grep -qxF "$p" <<<"$closure" || missing=1; done
    if [ -z "$missing" ]; then
      info "$name ($url): the repository already provides this exact package; the profile copy is redundant"
    else
      bad "$name ($url): not provided by the repository, or at a different version ($paths)"
    fi
  done <<<"$profile"
fi

# --- 6. Files in the home directory that the repository manages -------------

section "6. Managed files in the home directory"
gen=$(nix build --no-link --print-out-paths \
  ".#nixosConfigurations.$host.config.home-manager.users.$user.home.activationPackage" 2>/dev/null)
if [ -z "$gen" ]; then
  bad "could not build the Home Manager generation for $user"
else
  same() {
    if [[ $1 == *.json ]] && command -v jq >/dev/null; then
      cmp -s <(jq -S . "$1" 2>/dev/null) <(jq -S . "$2" 2>/dev/null)
    else
      cmp -s "$1" "$2"
    fi
  }
  linked=0 copies=()
  while IFS= read -r rel; do
    src=$gen/home-files/$rel live=$HOME/$rel
    if [ ! -e "$live" ]; then
      if [ $mode = flake ]; then bad "$rel: missing on the machine"; else info "$rel: not on the machine yet (the repository adds it)"; fi
    elif [ "$(readlink -f "$live")" = "$(readlink -f "$src")" ]; then
      linked=$((linked + 1))
    elif same "$src" "$live"; then
      copies+=("$rel")
    else
      bad "$rel: the machine's file differs (- repository, + machine):"
      diff -u "$src" "$live" | tail -n +3 | head -n 80 | indent
    fi
  done < <(cd "$gen/home-files" && find -L . -type f -printf '%P\n' | sort)
  ok "$linked files are links to the repository's version"
  if [ ${#copies[@]} -gt 0 ]; then
    if [ $mode = flake ]; then
      bad "${#copies[@]} files have the right content but are no longer links (edited and reverted, or replaced by hand):"
      printf '%s\n' "${copies[@]}" | indent
    else
      ok "${#copies[@]} files are ordinary files with the same content as the repository's"
    fi
  fi

  # Files next to the managed ones that the repository does not know.
  extra=$(
    cd "$gen/home-files/.config" && for d in */; do
      d=${d%/}
      [ -d "$config/$d" ] || continue
      (cd "$config" && find "$d" -maxdepth 3 \( -type f -o -type l \) ! -name '*.hm-backup' -printf '%p\n') |
        while IFS= read -r f; do [ -e "$f" ] || echo "$f"; done
    done
  )
  if [ -n "$extra" ]; then
    info "files in managed directories that are not in the repository (generated theme files and app state are expected here):"
    echo "$extra" | head -n 60 | sed "s|^|.config/|" | indent
  fi

  backups=$(find "$config" "$HOME/.ssh" -maxdepth 4 -name '*.hm-backup' 2>/dev/null)
  if [ -n "$backups" ]; then
    bad "files Home Manager moved aside when it took over (hand-made versions; port what matters, then delete):"
    echo "$backups" | indent
  fi
fi

# --- 7. Seeded files --------------------------------------------------------

section "7. App settings seeded once (home/app-defaults.nix)"
while read -r target source; do
  [ -n "$target" ] || continue
  if [ ! -e "$config/$target" ]; then
    info "$target: not on the machine"
  elif cmp -s "home/$source" "$config/$target"; then
    ok "$target: unchanged from home/$source"
  else
    bad "$target: the app's current settings differ from home/$source (- repository, + machine):"
    diff -u "home/$source" "$config/$target" | tail -n +3 | head -n 60 | indent
  fi
done < <(sed -n 's|^ *"\(.*\)" = \./\(files/[^;]*\);.*|\1 \2|p' home/app-defaults.nix)

# --- 8. Everything else in ~/.config ----------------------------------------

section "8. Entries in ~/.config the repository does not manage (newest first)"
info "mostly app data. Look for configuration written by hand, or for apps that are missing from the repository."
managed=$({ [ -n "$gen" ] && ls -A "$gen/home-files/.config"; sed -n 's|^ *"\([^/"]*\)/.*" = \./files/.*|\1|p' home/app-defaults.nix; } | sort -u)
for entry in "$config"/* "$config"/.[!.]*; do
  [ -e "$entry" ] || continue
  grep -qxF "$(basename "$entry")" <<<"$managed" || stat -c '%y %n' "$entry"
done | sort -r | sed -E "s|^([0-9-]+) [^ ]+ [^ ]+ $config/|\1  |" | indent

# --- 9. Desktop state -------------------------------------------------------

section "9. Desktop state"
if mons=$(hyprctl monitors -j 2>/dev/null) && [ -n "$mons" ]; then
  info "monitors Hyprland sees now:"
  jq -r '.[] | "\(.name)  \(.width)x\(.height)@\(.refreshRate | round)  position \(.x)x\(.y)  transform \(.transform)  scale \(.scale)"' <<<"$mons" | indent
else
  info "Hyprland is not reachable from this shell; monitors not listed"
fi
info "monitor settings in hosts/$host/home.nix:"
grep -E '^ *caelestia\.dualMonitor\.' "hosts/$host/home.nix" 2>/dev/null | sed 's/^ *//' | indent
scheme=${XDG_STATE_HOME:-$HOME/.local/state}/caelestia/scheme.json
[ -f "$scheme" ] &&
  info "colour scheme in use: $(jq -r '"\(.name) / \(.flavour) / \(.mode) / \(.variant)"' "$scheme") (a new machine starts with: caelestia)"
[ -f "$HOME/.gitconfig" ] &&
  info "$HOME/.gitconfig exists next to the managed ~/.config/git/config; compare it with home/git.nix"
units=$(ls "$config/systemd/user" 2>/dev/null)
[ -n "$units" ] && info "user systemd units created by hand: $(echo "$units" | tr '\n' ' ')"

# --- Summary ----------------------------------------------------------------

printf '\n== Summary ==\n'
if [ "$drift" -eq 0 ]; then
  echo "No drift found."
else
  echo "$drift item(s) marked DRIFT."
fi
