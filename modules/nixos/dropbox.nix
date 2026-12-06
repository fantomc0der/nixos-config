# Dropbox, with two fixes to the nixpkgs launcher script.
{ pkgs, ... }:

let
  # Both fixes are spliced in where the launcher says `export BROWSER=firefox`:
  #
  # 1. Browser: that hard-coded line makes the login page ignore the system
  #    default browser. Point it at xdg-open instead.
  # 2. Single instance: every launch runs in its own sandbox, and Dropbox's
  #    "am I already running?" check cannot see into another sandbox, so
  #    launching it twice left two daemons (and two tray icons) fighting over
  #    ~/.dropbox. Refuse to start when a daemon is already up.
  #
  # If a nixpkgs update changes that line, the replacement silently stops
  # matching and both fixes are lost (Firefox comes back, duplicates return).
  dropbox-patched = pkgs.dropbox.override {
    writeScript =
      name: text:
      pkgs.writeScript name (
        builtins.replaceStrings
          [ "export BROWSER=firefox" ]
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
          ]
          text
      );
  };
in
{
  environment.systemPackages = [ dropbox-patched ];
}
