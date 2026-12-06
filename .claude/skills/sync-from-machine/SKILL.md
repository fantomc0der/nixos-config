---
name: sync-from-machine
description: Bring this nixos-config repository up to date with the machine it is checked out on. Inspects the running NixOS system and the home directory (packages installed by hand, config files edited in place, /etc/nixos edits, Hyprland and Caelestia shell settings, hardware and monitor changes), works out which differences are changes that were tried locally and should be kept, and ports them into the repository's Nix files. Use when the user says they changed, installed or tweaked something on the machine and wants it saved, synced, captured or committed to the config repo; asks whether the repo still matches the machine or what has drifted; or wants locally tested, uncommitted config changes reviewed and committed.
---

# Sync the repository from this machine

The repository is meant to reproduce this machine. People try things on the
machine first (install a package, edit a config file in place, change a setting
in the shell) and the repository falls behind. This skill finds those
differences and writes the ones worth keeping into the repository.

Direction is machine → repository only. The skill reads the machine and edits
the repository. It does not change the machine: no rebuild, no `nix profile
remove`, no edits under `~/.config` or `/etc/nixos`, unless the user asks for
that as a separate step.

Read `README.md` first if the repository layout is not already in context.

## 1. Inspect

```sh
git fetch
.claude/skills/sync-from-machine/scripts/inspect.sh
```

If the fetch shows the branch is behind its upstream, another machine has
pushed: bring those commits in (`git pull --rebase`) before editing anything,
then run the script.

The script is read-only and needs no sudo. It builds the repository's
configuration into the Nix store (seconds when cached, minutes after an input
update) and compares it with the running system. Each line is `OK`, `DRIFT`
(look at this) or `INFO` (context). It reports:

1. uncommitted changes in the repository;
2. packages on the running system that the repository does not build, and the reverse;
3. `/etc/nixos` files, if the machine still uses them;
4. the hardware configuration;
5. packages installed with `nix profile`;
6. every file the repository manages in the home directory: linked, same content, or different (with a diff);
7. app settings that were seeded once and have since been changed in the app;
8. everything else in `~/.config`;
9. monitors, colour scheme and other desktop state.

Section 2 says which of two states the machine is in, and that changes how to
read the rest:

- **Runs this repository** (Home Manager present). Managed files are links
  into the Nix store, so any managed file that is *not* a link was replaced by
  hand and is a change to look at.
- **Still on `/etc/nixos`** (not switched over yet). The files in `~/.config`
  and `/etc/nixos` are the source of truth and nothing is linked. Some
  differences are then by design and not drift:
  - `caelestia/hypr-user.lua`: the repository's version has no monitor or
    workspace rules (they live in `home/caelestia/dual-monitor.nix`), has an
    extra first-login hook that runs `caelestia scheme set`, ends with a loader
    for `hypr-monitors.lua`, and words some comments differently. Anything
    else in that diff is a real change.
  - `mimeapps.list` (both copies) and `user-dirs.dirs`: Home Manager writes
    them in a different order and format. Only a different association or
    directory counts.

The script cannot see everything. If the user names a change and the report
does not show it, look for it directly (the file, `systemctl`, `hyprctl`, the
app's config) instead of concluding nothing changed.

## 2. Classify each difference

- **Keep**: a deliberate change. Port it (section 3).
- **Ignore**: generated files and app data. They never go in the repository:
  - theme files written by `caelestia scheme set`: `hypr/scheme/*`,
    `btop/themes/*`, `gtk-3.0`, `gtk-4.0`, `qtengine`, `fuzzel`, `cava`;
  - app state: `fish/fish_variables`, `Thunar/accels.scm`, `dconf`, `pulse`,
    `QtProject.conf`, `user-dirs.locale`, browser profiles, `Code`,
    `keepassxc`, `expressvpn`, `autostart/expressvpn-client.desktop` (the
    ExpressVPN app creates and removes it);
  - logins, keys, tokens, histories, caches.
- **Repository is ahead**: the repository has something the machine lacks
  because a change has not been applied yet. Nothing to port; tell the user
  to run `scripts/rebuild.sh`.
- **Unclear**: it could be an experiment, or something that only suits this
  machine. Collect these and ask the user once, in one batch, rather than
  guessing or asking item by item. Port everything that is clear in the
  meantime.

## 3. Where each kind of change goes

| Found on the machine | Write it to |
|---|---|
| Package in `nix profile` that the repository lacks | From nixpkgs: `home.packages` in `home/default.nix` for a personal tool, `modules/nixos/apps.nix` for an application, `modules/nixos/caelestia/default.nix` for something the shell or dots need. From another flake: add an input in `flake.nix` (see below). |
| Package in `nix profile` at a newer version than the repository's input | Move the input to that revision (see below). |
| Edits in `/etc/nixos/*.nix` | The module that holds that setting: `configuration.nix` was split into `modules/nixos/{base,users,apps,dropbox}.nix` and `hosts/<host>/default.nix`; `desktop.nix` into `modules/nixos/desktop.nix` and `modules/nixos/caelestia/default.nix`; `expressvpn.nix` into `modules/nixos/expressvpn.nix`. |
| A changed or new `.patch` in `/etc/nixos` | `modules/nixos/caelestia/`, listed in its `default.nix`. |
| nixpkgs revision differs from `flake.lock` | Only if the machine was upgraded on purpose: pin the input to the machine's revision (see below). |
| Hardware configuration differs | `nixos-generate-config --show-hardware-config > hosts/<host>/hardware-configuration.nix`. Keep it byte-for-byte; `nix fmt` skips it. |
| `~/.config/caelestia/hypr-user.lua` | `home/caelestia/hypr-user.lua`. Monitor and workspace rules go to `home/caelestia/dual-monitor.nix` instead. |
| `~/.config/caelestia/hypr-vars.lua`, `user-config.fish` | The file of the same name in `home/caelestia/`. |
| `~/.config/caelestia/shell.json` | `caelestia.shellSettings` in `home/caelestia/default.nix`, or in `hosts/<host>/home.nix` if it only suits this machine. Translate the JSON to Nix attributes; the file itself is generated. |
| `~/.config/caelestia/monitors/<name>/shell.json`, `hypr-monitors.lua` | `home/caelestia/dual-monitor.nix` (generated from it). |
| A file from the upstream dots was edited (`hypr/*`, `fish/config.fish`, `foot/foot.ini`, `btop/btop.conf`, `starship.toml`, ...) | Do not copy the file. Express the change through the layer the dots provide: `hypr-vars.lua` for a variable from `hypr/variables.lua`, `hypr-user.lua` for anything else in Hyprland, `user-config.fish` for fish. Only if that is impossible, add a local copy of that one file under `home/caelestia/`, point its `xdg.configFile` entry at it, and say so in a comment. If the diff exists because upstream moved on, the fix is `scripts/update.sh caelestia-dots`. |
| `mimeapps.list` | `home/xdg.nix`. |
| Git or SSH client config | `home/git.nix`, `home/files/ssh-config`. Never keys. |
| A seeded app file changed (section 7 of the report) | If the user wants new machines to start with the new settings, copy the live file over `home/files/<name>`. Remove values that only describe this session (window sizes, last-used paths). |
| A new app's directory in `~/.config` (section 8) | Add the app's package if the repository does not install it. A config file written by hand goes under `home/` and is linked with `xdg.configFile`; if the app rewrites its own file, seed it through `home/app-defaults.nix` instead. Leave app data alone. |
| Monitors differ from `hosts/<host>/home.nix` | `caelestia.dualMonitor.*` there; positions and rotation in `home/caelestia/dual-monitor.nix`. |
| User systemd unit or autostart entry made by hand | `systemd.user.services` (or the matching Home Manager option) in a file under `home/`. |
| Colour scheme other than `caelestia` | Not stored: the scheme is app state. Mention it. If the user wants new machines to start with it, change the scheme name in the first-login hook in `home/caelestia/hypr-user.lua`. |

Shared or per machine: a setting that depends on this machine's hardware
(monitors, disks, GPU) goes under `hosts/<host>/`; everything else is shared.

Flake inputs. `nix profile list` prints each package's locked flake URL, which
names the exact revision that was tested:

```sh
# new input: add `name.url = "github:owner/repo";` to flake.nix, then
nix flake lock --override-input name github:owner/repo/<rev>
# existing input, move to the tested revision
nix flake lock --override-input name github:owner/repo/<rev>
```

Use `inputs.<name>.packages.${pkgs.stdenv.hostPlatform.system}.default` the way
`home/default.nix` does. Never edit `flake.lock` by hand.

## 4. Rules for the edits

- **The repository is public.** No passwords, tokens, activation codes, keys,
  Wi-Fi credentials, or names of private repositories and hosts. Read the full
  `git diff` for these before committing, especially after copying a file from
  the home directory.
- Keep the comments that explain why a setting exists, and write one for each
  new setting whose reason is not obvious. That is this repository's style.
- `git add` new files: the build cannot see untracked files.
- Follow the file's existing structure; do not reorganise while syncing.

## 5. Verify

```sh
nix fmt
.claude/skills/sync-from-machine/scripts/inspect.sh
```

The second run builds the edited configuration, so a build error shows up in
section 2. Each item that was ported should have changed state: a package from
`nix profile` now reads "the repository already provides this exact package",
a file diff is gone or reduced to the by-design differences, section 2 no
longer lists the package on the machine side. If an item still shows as drift,
the port is not equivalent yet; fix it rather than explain it away.

A build proves the configuration evaluates and builds, not that it behaves the
same once activated. Say which of the two was checked.

## 6. Commit and report

Commit each logical change separately with a message that says what changed
and why. Push only if the user asked for the sync to be pushed.

Then tell the user:

- what was ported and where;
- what was left out and why, in a line each (not the whole ignore list);
- the open questions from step 2;
- what is left to do on the machine, which this skill does not do by itself:
  - `scripts/rebuild.sh`, so the machine runs what the repository now says.
    It needs sudo; if a skill for running privileged commands is available,
    offer to run it;
  - `nix profile remove <name>` for each package that is now in the
    repository;
  - delete `*.hm-backup` files once their content is ported. Home Manager
    refuses to activate if it has to back a file up and an old backup of it
    is in the way.

## Trying a change before it is in the repository

Useful to suggest when the user wants to experiment, and the source of most of
what this skill finds:

- **A package**: `nix shell nixpkgs#<name>` for one shell, `nix profile install
  nixpkgs#<name>` to keep it around. Section 5 of the report picks it up.
- **A config file that is a read-only link**: swap the link for a writable
  copy, edit it freely, and section 6 shows the diff:

  ```sh
  f=~/.config/caelestia/hypr-user.lua
  cp --remove-destination "$(readlink -f "$f")" "$f" && chmod u+w "$f"
  hyprctl reload
  ```

  The same works for `~/.config/caelestia/shell.json`, after which the shell's
  settings window can save again. The next `scripts/rebuild.sh` puts the link
  back and moves the edited copy to `<file>.hm-backup`.
- **A system setting**: edit the repository and run `scripts/rebuild.sh test`,
  which activates the change without making it the boot default. A reboot
  undoes it. Section 1 of the report then lists it as uncommitted.
