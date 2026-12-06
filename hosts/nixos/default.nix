# Desktop PC: AMD, two monitors (Acer on DisplayPort, LG on HDMI in portrait).
{ username, ... }:

{
  imports = [
    # Disks, kernel modules, CPU. Generated per machine: scripts/install.sh
    # rewrites it when this config is installed on different hardware.
    ./hardware-configuration.nix

    # Everything shared between machines.
    ../../modules/nixos
  ];

  networking.hostName = "nixos";

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Per-machine user settings (whether to use the two-monitor layout).
  home-manager.users.${username}.imports = [ ./home.nix ];

  # The NixOS release this machine was first installed with. It only tells
  # NixOS how to treat existing state (databases and the like); it does not
  # select the package set, and should not be changed on upgrades. See
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.05";
}
