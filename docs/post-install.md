# After installing

The repository reproduces the system and its configuration. It does not contain secrets or app data, so a new machine needs the steps below once.

## Keys and access

- **SSH key for GitHub.** Copy `~/.ssh/id_ed25519_github` and `id_ed25519_github.pub` from the old machine (or a backup) into `~/.ssh`, then `chmod 600 ~/.ssh/id_ed25519_github`. The SSH config that uses it is already in place.
- **This repository's remote.** It was cloned over HTTPS during the install. Switch it to SSH to be able to push:

  ```sh
  git -C ~/Code/nixos-config remote set-url origin git@github.com:fantomc0der/nixos-config.git
  ```

- **Wi-Fi and Bluetooth.** Saved networks and paired devices are per machine. Join networks with `nmtui` or from the shell's network panel; pair devices from the Bluetooth panel.

## Apps that need signing in

- **Dropbox.** Start it from the launcher and sign in. It downloads its own program files into `~/.dropbox-dist` the first time.
- **KeePassXC.** Open the password database.
- **ExpressVPN.** Sign in with the activation code. To have it start at login, turn on *Launch ExpressVPN on Startup* in the app's settings: Hyprland starts it only when that setting is on.
- **Brave and Firefox.** Profiles, extensions and bookmarks are app data: sign in to sync, or copy `~/.config/BraveSoftware` and `~/.config/mozilla` from the old machine.
- **Steam.** Sign in; games download again (or copy `~/.local/share/Steam`).
- **VS Code.** Sign in for Settings Sync, or install extensions as needed.
- **Claude Code.** Run `claude` and log in. Its settings, hooks and skills in `~/.claude` are not managed here.

## Desktop

- **Monitors.** With the two-monitor layout on, `hosts/<name>/home.nix` names the connectors of the main and the portrait screen (`DP-1`, `HDMI-A-1`). On different hardware the names can differ: check with `hyprctl monitors`, edit the two lines, and run `scripts/rebuild.sh`. Until then Hyprland places the screens automatically. The layout assumes two 2560x1440 screens; for other sizes, adjust the positions in `home/caelestia/dual-monitor.nix`. To turn the layout on or off after the install, change `caelestia.dualMonitor.enable` in `hosts/<name>/home.nix`.
- **Colour scheme.** The first login applies the default Caelestia scheme, which is what the original machine uses. To pick another: `caelestia scheme list`, then `caelestia scheme set -n <name>`.
- **Wallpaper.** The shell starts with its built-in wallpaper. For others, put images in `~/Pictures/Wallpapers` (not in this repository) and choose one from the shell.

## Files

Documents, pictures, code checkouts and everything else in the home directory are not part of this repository. Copy what is needed from the old machine or a backup, and clone other repositories into `~/Code` again.

A checkout of [expressvpn-nix](https://github.com/fantomc0der/expressvpn-nix) is only needed to work on the packaging: the system uses the copy pinned in `flake.lock`.
