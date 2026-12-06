# Caelestia dotfiles and the personal settings layered on top of them.
#
# Two kinds of files end up in ~/.config:
#
# 1. The upstream dots (https://github.com/caelestia-dots/caelestia), linked
#    unmodified from the `caelestia-dots` flake input. Never edited here;
#    updated with: scripts/update.sh caelestia-dots
# 2. Personal settings in ~/.config/caelestia, which the dots load on top of
#    their defaults and never overwrite. These are the files in this directory.
#
# A third kind is deliberately not managed: the theme files `caelestia scheme
# set` generates (hypr/scheme/current.lua, gtk-*/gtk.css, qtengine/*,
# btop/themes/*, fuzzel/fuzzel.ini, cava/config, ...). They are rebuilt from the
# colour scheme, so the directories they live in must stay writable; that is
# why the dots are linked file by file (`recursive`) and not as whole
# directories.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  dots = inputs.caelestia-dots;
  json = pkgs.formats.json { };
in
{
  imports = [ ./dual-monitor.nix ];

  options.caelestia.shellSettings = lib.mkOption {
    inherit (json) type;
    default = { };
    description = ''
      Caelestia shell settings, written to ~/.config/caelestia/shell.json.
      Anything not set keeps the shell's default. Defined as an option so
      that a host can add its own settings to the shared ones.
      Reference: https://github.com/caelestia-dots/shell#configuring
    '';
  };

  config = {
    # --- Shell settings shared by every machine ---------------------------
    caelestia.shellSettings = {
      bar.workspaces = {
        shown = 10;
        perMonitor = false;
      };

      # Seconds without input before: lock, screens off, suspend.
      general.idle.timeouts = [
        {
          timeout = 1800;
          idleAction = "lock";
        }
        {
          timeout = 3600;
          idleAction = "dpms off";
          returnAction = "dpms on";
        }
        {
          timeout = 7200;
          idleAction = [ "suspendThenHibernate" ];
        }
      ];
    };

    xdg.configFile = {
      # --- Upstream dots ---------------------------------------------------
      "hypr" = {
        source = "${dots}/hypr";
        recursive = true;
      };
      "fish/config.fish".source = "${dots}/fish/config.fish";
      "fish/functions" = {
        source = "${dots}/fish/functions";
        recursive = true;
      };
      "foot/foot.ini".source = "${dots}/foot/foot.ini";
      "fastfetch/config.jsonc".source = "${dots}/fastfetch/config.jsonc";
      "btop/btop.conf".source = "${dots}/btop/btop.conf";
      "micro/settings.json".source = "${dots}/micro/settings.json";
      "starship.toml".source = "${dots}/starship.toml";
      "Thunar/uca.xml".source = "${dots}/thunar/uca.xml";
      "Thunar/thunar-volman.xml".source = "${dots}/thunar/thunar-volman.xml";

      # --- Personal settings -----------------------------------------------
      # Hyprland: extra config, and overrides for the dots' variables.lua.
      "caelestia/hypr-user.lua".source = ./hypr-user.lua;
      "caelestia/hypr-vars.lua".source = ./hypr-vars.lua;
      # fish: sourced at the end of the dots' config.fish.
      "caelestia/user-config.fish".source = ./user-config.fish;
      # Shell.
      "caelestia/shell.json".source = json.generate "caelestia-shell.json" config.caelestia.shellSettings;
    };
  };
}
