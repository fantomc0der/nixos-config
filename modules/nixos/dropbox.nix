# Dropbox, with three fixes to the nixpkgs launcher script.
{ pkgs, ... }:

let
  # The first two are spliced in where the launcher says `export BROWSER=firefox`:
  #
  # 1. Browser: that hard-coded line makes the login page ignore the system
  #    default browser. Point it at xdg-open instead.
  # 2. Single instance: every launch runs in its own sandbox, and Dropbox's
  #    "am I already running?" check cannot see into another sandbox, so
  #    launching it twice left two daemons (and two tray icons) fighting over
  #    ~/.dropbox. Refuse to start when a daemon is already up.
  # 3. Version: on first launch the launcher downloads the exact client version
  #    nixpkgs pins, and Dropbox refuses sign-in from clients that are too old
  #    (246 was rejected in December 2026). Download the current client from
  #    dropbox.com instead. Once installed, the client keeps itself up to date.
  #
  # If a nixpkgs update changes either line, its replacement silently stops
  # matching and the fix is lost (Firefox and duplicates return, or the pinned
  # version is downloaded again).
  dropbox-patched = pkgs.dropbox.override {
    writeScript =
      name: text:
      pkgs.writeScript name (
        builtins.replaceStrings
          [
            "export BROWSER=firefox"
            "curl 'https://clientupdates.dropboxstatic.com/dbx-releng/client/dropbox-lnx.x86_64-${pkgs.dropbox.version}.tar.gz'"
          ]
          [
            ''
              export BROWSER=xdg-open

              if pgrep -u "$(id -u)" -f '\.dropbox-dist/dropbox-lnx[^/]*/dropbox( |$)' >/dev/null; then
                  echo "Dropbox is already running; not starting a second copy." >&2
                  if command -v notify-send >/dev/null; then
                      notify-send -a Dropbox -i dropbox "Dropbox is already running" "Use its tray icon to open settings." || true
                  fi
                  exit 0
              fi
            ''
            "curl -L 'https://www.dropbox.com/download?plat=lnx.x86_64'"
          ]
          text
      );
  };
in
{
  environment.systemPackages = [ dropbox-patched ];
}
