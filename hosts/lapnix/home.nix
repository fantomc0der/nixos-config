# User settings that depend on this machine: its monitors.
{ ... }:

{
  # Two-monitor layout (home/caelestia/dual-monitor.nix). Set to false on a
  # machine with one screen. scripts/install.sh rewrites this line when it is
  # run with --dual-monitor or --single-monitor, so keep it on one line.
  caelestia.dualMonitor.enable = false;

  # Which connector is which screen; only used while the layout is enabled.
  # `hyprctl monitors` lists the names on this machine.
  caelestia.dualMonitor.main = "DP-1";
  caelestia.dualMonitor.portrait = "HDMI-A-1";
}
