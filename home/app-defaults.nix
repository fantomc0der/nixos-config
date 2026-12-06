# Starting settings for apps that rewrite their own config files.
#
# A read-only link into the Nix store would break these apps' own settings
# dialogs, so each file is copied into place once, when it does not exist yet,
# and belongs to the app from then on. Later changes made in the app are kept;
# to go back to the version here, delete the file and rebuild.
{ config, lib, ... }:

let
  defaults = {
    # Thunar preferences: show hidden files, offer "Delete" next to "Move to
    # Trash", do not confirm closing several tabs.
    "xfce4/xfconf/xfce-perchannel-xml/thunar.xml" = ./files/thunar.xml;

    # herdr: skip the first-run onboarding.
    "herdr/config.toml" = ./files/herdr-config.toml;
  };
in
{
  home.activation.seedAppDefaults = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    lib.concatStrings (
      lib.mapAttrsToList (target: source: ''
        if [ ! -e ${lib.escapeShellArg "${config.xdg.configHome}/${target}"} ]; then
          run install -Dm644 ${source} ${lib.escapeShellArg "${config.xdg.configHome}/${target}"}
        fi
      '') defaults
    )
  );
}
