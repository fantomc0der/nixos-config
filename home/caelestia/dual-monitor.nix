# Optional two-monitor layout: a main screen with a portrait screen to its
# left. Off unless a host turns it on (hosts/<name>/home.nix); a machine with
# one screen leaves it off and Hyprland places the screen automatically.
#
# Turning it on does three things:
#   - places and rotates the two screens, and pins workspaces 1-9 to the main
#     screen and workspace 10 to the portrait screen;
#   - hides the shell's bar on the portrait screen;
#   - keeps the portrait screen black while the session is locked.
{ config, lib, ... }:

let
  cfg = config.caelestia.dualMonitor;
in
{
  options.caelestia.dualMonitor = {
    enable = lib.mkEnableOption "the two-monitor layout (main screen plus a portrait screen on its left)";

    # Connector names belong to the machine's graphics card; list them with
    # `hyprctl monitors`.
    main = lib.mkOption {
      type = lib.types.str;
      default = "DP-1";
      description = "Connector of the main (landscape) screen.";
    };

    portrait = lib.mkOption {
      type = lib.types.str;
      default = "HDMI-A-1";
      description = "Connector of the portrait screen, placed left of the main one.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Loaded at the end of hypr-user.lua.
    xdg.configFile."caelestia/hypr-monitors.lua".text = ''
      -- Generated from home/caelestia/dual-monitor.nix.

      -- Both screens are 2560x1440. The portrait one is 1440 wide x 2560 tall
      -- after rotation, so the main screen starts at x=1440; y=560 centres it
      -- vertically against the taller portrait screen.
      hl.monitor({
          output    = "${cfg.portrait}",
          mode      = "preferred",
          position  = "0x0",
          scale     = 1,
          transform = 1,           -- 90 degrees; use 3 if the picture is upside down
      })
      hl.monitor({
          output   = "${cfg.main}",
          mode     = "preferred",
          position = "1440x560",
          scale    = 1,
      })

      -- Workspaces: 1-9 always live on the main screen, 10 is the portrait
      -- screen's dedicated workspace. "default" is the workspace each monitor
      -- opens with at login.
      for i = 1, 9 do
          hl.workspace_rule({ workspace = tostring(i), monitor = "${cfg.main}", default = (i == 1) })
      end
      hl.workspace_rule({ workspace = "10", monitor = "${cfg.portrait}", default = true })
    '';

    # No bar on the portrait screen.
    caelestia.shellSettings.bar.excludedScreens = [ cfg.portrait ];

    # The portrait screen stays black while locked instead of showing the lock
    # screen (needs the caelestia-lock-dark patch, see modules/nixos/caelestia).
    xdg.configFile."caelestia/monitors/${cfg.portrait}/shell.json".text = builtins.toJSON {
      lock.enabled = false;
    };
  };
}
