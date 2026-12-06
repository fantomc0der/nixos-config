# User settings that only make sense on this machine: they name its monitors.
{ ... }:

{
  # Monitor layout and workspace-to-monitor assignment.
  xdg.configFile."caelestia/hypr-host.lua".source = ./hypr-host.lua;

  # No bar on the portrait screen.
  caelestia.shellSettings.bar.excludedScreens = [ "HDMI-A-1" ];

  # The portrait screen stays black while locked instead of showing the lock
  # screen (needs the caelestia-lock-dark patch, see modules/nixos/caelestia).
  xdg.configFile."caelestia/monitors/HDMI-A-1/shell.json".text = builtins.toJSON {
    lock.enabled = false;
  };
}
