# User environment (Home Manager), shared by every machine. Per-machine
# additions live in hosts/<name>/home.nix.
{ inputs, pkgs, ... }:

let
  inherit (pkgs.stdenv.hostPlatform) system;
in
{
  imports = [
    ./caelestia
    ./git.nix
    ./ssh.nix
    ./xdg.nix
    ./app-defaults.nix
  ];

  # User tools that are not in nixpkgs, built from their own flakes.
  # Update with: scripts/update.sh claude-code   (or: herdr)
  home.packages = [
    inputs.claude-code.packages.${system}.default
    inputs.herdr.packages.${system}.default
  ];

  # The Home Manager release this user environment was first created with.
  # Like system.stateVersion, it is not changed on upgrades.
  home.stateVersion = "26.05";
}
