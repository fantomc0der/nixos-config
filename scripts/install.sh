#!/usr/bin/env bash
# Install this configuration on a machine that already runs NixOS (a fresh
# install from the official installer is the expected starting point).
#
# What it does:
#   1. Sets whether the machine uses the two-monitor layout.
#   2. Replaces hosts/<host>/hardware-configuration.nix with one generated
#      for this machine (disks, kernel modules, CPU).
#   3. Builds the system and makes it the boot default.
#   4. Makes sure the user account has a password.
#
# See README.md for the full walkthrough.
set -euo pipefail

usage() {
  cat <<EOF
Usage: scripts/install.sh [options] [host]

  host               Directory under hosts/ to install (default: nixos).

Options:
  --dual-monitor     Use the two-monitor layout: a main screen plus a portrait
                     screen, with workspace 10 pinned to the portrait one.
  --single-monitor   Leave monitor placement to Hyprland (one screen).
                     With neither option the script asks, suggesting an
                     answer from the number of displays connected.
  --keep-hardware    Use the committed hardware-configuration.nix as is.
                     Only correct on the machine it was generated on.
  --switch           Activate the new system immediately instead of on the
                     next boot. Ends a running desktop session.
  -h, --help         Show this help.
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

note() {
  printf '\n==> %s\n' "$*"
}

confirm() {
  local reply
  read -r -p "$1 [y/N] " reply
  [[ $reply == [yY]* ]]
}

# Like confirm, but Enter means yes.
confirm_default_yes() {
  local reply
  read -r -p "$1 [Y/n] " reply
  [[ $reply != [nN]* ]]
}

host=nixos
dual_monitor= # true, false, or empty to ask
keep_hardware=false
action=boot

while [ $# -gt 0 ]; do
  case $1 in
    --dual-monitor) dual_monitor=true ;;
    --single-monitor) dual_monitor=false ;;
    --keep-hardware) keep_hardware=true ;;
    --switch) action=switch ;;
    -h | --help)
      usage
      exit 0
      ;;
    -*) die "unknown option: $1 (see --help)" ;;
    *) host=$1 ;;
  esac
  shift
done

repo=$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)
cd "$repo"

# --- Checks -----------------------------------------------------------------

[ -e /etc/NIXOS ] || die "this is not a NixOS system"
[ "$(id -u)" != 0 ] || die "run this as your normal user; it calls sudo where needed"
command -v git >/dev/null || die "git is needed (nix-shell -p git)"
[ -f "hosts/$host/default.nix" ] ||
  die "no such host: $host (available: $(find hosts -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | tr '\n' ' '))"

# The account this configuration creates (see flake.nix).
username=$(sed -n 's/^ *username = "\(.*\)";$/\1/p' flake.nix)
[ -n "$username" ] || die "could not read the username from flake.nix"

if [ ! -d /sys/firmware/efi ] && grep -q 'systemd-boot.enable = true' "hosts/$host/default.nix"; then
  die "this machine did not boot in UEFI mode, but hosts/$host uses systemd-boot. Change the boot loader in hosts/$host/default.nix first."
fi

# The installer writes some machine-specific settings to configuration.nix
# rather than hardware-configuration.nix. Those are not carried over.
if [ -r /etc/nixos/configuration.nix ] &&
  grep -nE '^[^#]*(luks|resumeDevice|boot\.loader\.grub|swapDevices)' /etc/nixos/configuration.nix; then
  cat <<EOF

/etc/nixos/configuration.nix has the boot or disk settings above (encryption,
swap, or a different boot loader). They are not part of this configuration;
without them the machine may not boot. Copy them into
hosts/$host/default.nix before continuing.
EOF
  confirm "They are in hosts/$host/default.nix already, or not needed. Continue?" || exit 1
fi

if ! id "$username" >/dev/null 2>&1; then
  cat <<EOF

This configuration's user is '$username', which does not exist on this machine
yet. It will be created, and you will be asked to choose its password.
Accounts that only exist in the current /etc/nixos configuration (such as
'$USER') are removed; their home directories stay on disk.
EOF
  if [ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]; then
    die "run this from a text console (Ctrl+Alt+F3) instead of a desktop session: the account has to be created by activating the system now, which ends the desktop session."
  fi
  confirm "Continue?" || exit 1
  action=switch
fi

# --- Monitor layout -----------------------------------------------------------

# The choice is one line in the host's home.nix (see
# home/caelestia/dual-monitor.nix for what it switches on).
host_home=hosts/$host/home.nix
setting='caelestia\.dualMonitor\.enable'
current=$(sed -n "s/^ *$setting = \(true\|false\);.*/\1/p" "$host_home" 2>/dev/null || true)

if [ -z "$current" ]; then
  [ -z "$dual_monitor" ] ||
    die "$host_home has no 'caelestia.dualMonitor.enable = ...;' line to change"
else
  note "Monitor layout"
  # Connectors with a display plugged in, e.g. "DP-1 HDMI-A-1".
  connected=$(grep -lx connected /sys/class/drm/card*-*/status 2>/dev/null |
    sed 's|.*/card[0-9]*-\(.*\)/status|\1|' | tr '\n' ' ' || true)
  connected=${connected% }
  count=$(wc -w <<<"$connected")
  echo "Displays connected: $count${connected:+ ($connected)}"

  if [ -z "$dual_monitor" ]; then
    question="Use the two-monitor layout (main screen plus a portrait screen)?"
    if [ "$count" -ge 2 ]; then
      confirm_default_yes "$question" && dual_monitor=true || dual_monitor=false
    else
      confirm "$question" && dual_monitor=true || dual_monitor=false
    fi
  fi

  if [ "$dual_monitor" != "$current" ]; then
    sed -i "s/^\( *$setting = \)\(true\|false\);/\1$dual_monitor;/" "$host_home"
    echo "Set caelestia.dualMonitor.enable = $dual_monitor in $host_home. Commit it once the machine is up."
  fi
  if $dual_monitor; then
    echo "Two-monitor layout: on. It expects these connectors (change them in $host_home if they differ):"
    grep -E '^ *caelestia\.dualMonitor\.(main|portrait) = ' "$host_home" || true
  else
    echo "Two-monitor layout: off. Hyprland places the screen automatically."
  fi
fi

# --- Hardware configuration ---------------------------------------------------

hardware=hosts/$host/hardware-configuration.nix
if $keep_hardware; then
  note "Keeping $hardware as committed"
  [ -f "$hardware" ] || die "$hardware does not exist"
else
  note "Generating $hardware for this machine"
  tmp=$(mktemp)
  trap 'rm -f "$tmp"' EXIT
  # shellcheck disable=SC2024 # the redirect is meant to run as the user
  sudo nixos-generate-config --show-hardware-config >"$tmp"
  if [ -f "$hardware" ] && cmp -s "$tmp" "$hardware"; then
    echo "No change: the committed file already matches this machine."
  else
    install -m644 "$tmp" "$hardware"
    echo "Updated. Commit it once the machine is up:"
    echo "  git commit -m 'Update hardware configuration for $host' $hardware"
  fi
fi
# Flakes only see files that git knows about.
git add "hosts/$host"

# --- Build and activate ---------------------------------------------------------

note "Building the system (this downloads a few GB the first time)"
# A fresh install does not have flakes enabled yet; this configuration turns
# them on permanently.
export NIX_CONFIG="extra-experimental-features = nix-command flakes"
nixos-rebuild "$action" --flake "$repo#$host" --sudo

# --- Password -----------------------------------------------------------------

# With `boot` the account is only created at the next boot, but then it also
# existed before (checked above) and keeps the password it has.
if id "$username" >/dev/null 2>&1; then
  status=$(sudo passwd -S "$username" | awk '{print $2}')
  if [ "$status" != P ]; then
    note "Set a password for $username"
    sudo passwd "$username"
  fi
fi

note "Done"
if [ "$action" = boot ]; then
  echo "Reboot to start the new system:  systemctl reboot"
else
  echo "The new system is active. Reboot once to start from a clean session."
fi
echo "Then work through docs/post-install.md (keys, logins and other things that are not in this repository)."
