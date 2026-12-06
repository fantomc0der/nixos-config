# nixos-config

Declarative NixOS configuration for my personal machines: the system, the Hyprland desktop with the [Caelestia](https://github.com/caelestia-dots/shell) shell, and the user's dotfiles.

Installing it on a fresh NixOS machine reproduces the whole setup except for app data (logins, keys, browser profiles, documents). What that leaves to do by hand is listed in [docs/post-install.md](docs/post-install.md).

## What is in here

| Path | Contents |
|---|---|
| `flake.nix`, `flake.lock` | Entry point, and the exact revision of every input (nixpkgs, Home Manager, Caelestia, ...). |
| `hosts/<name>/` | One directory per machine: its hardware, boot loader, hostname, and whether it uses the two-monitor layout. |
| `modules/nixos/` | System configuration shared by all machines. |
| `home/` | User configuration shared by all machines, applied by Home Manager. |
| `scripts/` | `install.sh` (new machine), `rebuild.sh` (apply changes), `update.sh` (update inputs). |
| `docs/` | Manual steps after an install. |
| `.claude/skills/` | A [Claude Code](https://claude.com/claude-code) skill that brings this repository up to date with the machine (see [Syncing changes made on the machine](#syncing-changes-made-on-the-machine)). |

System modules, in `modules/nixos/`:

| File | Contents |
|---|---|
| `base.nix` | Nix settings, networking, SSH server, time zone and locale. |
| `users.nix` | The user account. |
| `home-manager.nix` | Runs Home Manager as part of the system build. |
| `desktop.nix` | Hyprland, the greetd login screen, audio, keyring, Bluetooth, fonts. |
| `caelestia/` | The Caelestia shell and CLI with two local patches, plus the packages the dotfiles expect. |
| `apps.nix` | Firefox, Brave, Steam, VS Code, Thunar, KeePassXC and other applications. |
| `dropbox.nix` | Dropbox, with fixes to its launcher script. |
| `expressvpn.nix` | ExpressVPN, from [expressvpn-nix](https://github.com/fantomc0der/expressvpn-nix). |

User configuration, in `home/`:

| File | Contents |
|---|---|
| `default.nix` | Entry point; installs Claude Code and herdr. |
| `caelestia/` | Links the upstream Caelestia dotfiles (Hyprland, fish, foot, btop, ...) into `~/.config`, and holds the personal settings layered on top: `hypr-user.lua`, `hypr-vars.lua`, `user-config.fish` and the shell settings. Also the optional two-monitor layout (`dual-monitor.nix`). |
| `git.nix`, `ssh.nix` | Git identity and SSH client config (no keys). |
| `xdg.nix` | Default applications and home folders. |
| `app-defaults.nix` | Starting settings for apps that rewrite their own config files (Thunar, herdr). |

### How the Hyprland and shell config fits together

The Hyprland config is the upstream [Caelestia dots](https://github.com/caelestia-dots/caelestia), used unmodified and pinned in `flake.lock`. They are built to be customised without editing them, through files in `~/.config/caelestia`, and those files are what this repository holds:

| To change | Edit |
|---|---|
| A keybind, default app, gap size or other variable from the dots' `variables.lua` | `home/caelestia/hypr-vars.lua` |
| Anything else in Hyprland (rules, autostart, extra settings) | `home/caelestia/hypr-user.lua` |
| Whether a machine uses the two-monitor layout, and its connector names | `hosts/<name>/home.nix` |
| The two-monitor layout itself (positions, rotation, workspace placement) | `home/caelestia/dual-monitor.nix` |
| Shell settings (bar, idle timeouts, ...) | `caelestia.shellSettings` in `home/caelestia/default.nix`, or `hosts/<name>/home.nix` for one machine |
| fish | `home/caelestia/user-config.fish` |

The files in `~/.config` are read-only links into the Nix store. Editing them in place does not work, and the shell's settings window cannot save: change the file here and run `scripts/rebuild.sh`.

### Monitors

A machine uses one of two setups, chosen by `caelestia.dualMonitor.enable` in `hosts/<name>/home.nix`:

- **On**: a main screen with a portrait screen to its left. Workspaces 1-9 stay on the main screen and workspace 10 on the portrait one; the portrait screen has no bar and stays black while locked.
- **Off**: nothing monitor-specific is configured. Hyprland places the screen automatically, and the bar and lock screen show everywhere.

`scripts/install.sh` sets this at install time. To change it later, edit the line and run `scripts/rebuild.sh`.

### Theme files

Theme files (GTK and Qt colours, the btop theme, terminal colours, ...) are not in the repository. `caelestia scheme set` generates them from the chosen colour scheme, and the first login on a new machine generates them for the default scheme.

## Installing on a new machine

1. Install NixOS from the [official installer](https://nixos.org/download/) in UEFI mode. Create the user `mikew`; its password carries over. The desktop chosen in the installer does not matter, since it is replaced.

2. Boot the installed system, log in, and get online (`nmtui` for Wi-Fi).

3. Fetch this repository. A fresh install has no git, and the SSH key is not on the machine yet, so clone over HTTPS:

   ```sh
   nix-shell -p git
   git clone https://github.com/fantomc0der/nixos-config ~/Code/nixos-config
   cd ~/Code/nixos-config
   ```

4. Run the installer, still inside that `nix-shell`:

   ```sh
   scripts/install.sh
   ```

   It asks whether to use the two-monitor layout (see [Monitors](#monitors)), suggesting yes when two displays are connected; pass `--dual-monitor` or `--single-monitor` to answer up front. It then replaces `hosts/nixos/hardware-configuration.nix` with one generated for this machine, builds the system, and sets it as the boot default. The first build downloads several GB and compiles the packages that have no prebuilt binaries (the shell, herdr), so it takes a while.

   If the disk is encrypted or the installer set up swap, the script points out the settings in `/etc/nixos/configuration.nix` that have to be copied into `hosts/nixos/default.nix` first.

5. Reboot. Log in at the text greeter; Hyprland and the shell start.

6. Commit the new hardware configuration (and `hosts/nixos/home.nix`, if the monitor setting changed), then go through [docs/post-install.md](docs/post-install.md).

`scripts/install.sh --help` lists the options. To install as a host other than `nixos`, pass its name: `scripts/install.sh laptop`.

## Day to day

Edit the files, then apply:

```sh
scripts/rebuild.sh          # build and activate now
scripts/rebuild.sh boot     # activate on the next boot instead
scripts/rebuild.sh build    # only check that it builds
```

Nix only sees files that git tracks, so `git add` new files before rebuilding.

If a change breaks something, the previous system is still there: pick an older generation in the boot menu, or run `sudo nixos-rebuild switch --rollback`.

### Syncing changes made on the machine

Things tried directly on the machine (a package from `nix profile install`, a config file edited in place, a setting changed in an app) are not in the repository until they are written into it. To find them:

```sh
.claude/skills/sync-from-machine/scripts/inspect.sh
```

The script changes nothing. It builds the repository's configuration and reports where the machine differs from it: packages, managed files in the home directory, `/etc/nixos`, hardware and monitors.

In Claude Code, opened in this repository, asking to "sync the repo with this machine" runs the `sync-from-machine` skill: it runs the same report, writes the changes worth keeping into the right files, checks that the result builds, and commits. Applying the result (`scripts/rebuild.sh`) stays a separate step.

To try a change to a linked config file without rebuilding each time, swap the link for a writable copy, edit it, and sync afterwards:

```sh
f=~/.config/caelestia/hypr-user.lua
cp --remove-destination "$(readlink -f "$f")" "$f" && chmod u+w "$f"
```

### Updating

Nothing updates on its own: every input stays at the revision in `flake.lock`.

```sh
scripts/update.sh                   # everything
scripts/update.sh nixpkgs           # one input
```

The script updates the lock file, builds the result and lists the package changes, without activating anything. Apply with `scripts/rebuild.sh` and commit `flake.lock`, or discard with `git checkout flake.lock`.

| Input | What it provides | Notes |
|---|---|---|
| `nixpkgs` | All packages and NixOS itself | Follows the `nixos-26.05` branch. Moving to a newer release means changing the branch in `flake.nix` (and Home Manager's to match). |
| `home-manager` | Home Manager | Keep on the same release as nixpkgs. |
| `caelestia-shell` | Desktop shell and CLI | An update can make a local patch fail to apply; see the comments in `modules/nixos/caelestia/default.nix`. |
| `caelestia-dots` | Hyprland and terminal dotfiles | Update together with `caelestia-shell`. |
| `expressvpn` | ExpressVPN module and package | |
| `claude-code`, `herdr` | User tools | `herdr` is pinned to a version tag in `flake.nix`. |

## Adding another machine

1. Copy `hosts/nixos` to `hosts/<name>` and set `networking.hostName` in its `default.nix` to `<name>`.
2. `git add hosts/<name>`, then on the new machine: `scripts/install.sh <name>`. It sets the monitor layout in the new host's `home.nix`.

Every directory under `hosts/` becomes a configuration automatically. A machine that should not get everything can import individual files from `modules/nixos/` instead of the whole directory.

## Switching the original machine over

The machine this configuration was taken from still runs from `/etc/nixos`. To move it onto this repository:

1. `scripts/rebuild.sh`. The system packages are the same as before, so this mostly adds Home Manager. Dotfiles that are identical to the managed ones are left alone. The few that differ in layout but not in meaning (the personal files in `~/.config/caelestia`, `mimeapps.list`, `user-dirs.dirs`) are renamed to `<file>.hm-backup` and replaced.
2. Remove the copies that were installed by hand, now that the configuration provides them: `nix profile remove claude-code-nix herdr`, and delete `~/.gitconfig` (its contents are now in `~/.config/git/config`).
3. `/etc/nixos` and `~/caelestia-setup` are no longer used and can be deleted.
