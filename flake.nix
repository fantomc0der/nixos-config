{
  description = "NixOS configuration for my personal machines";

  # Every input is pinned by flake.lock, so a rebuild always produces the same
  # system until an input is deliberately updated (see scripts/update.sh).
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Caelestia desktop shell (and, through its own inputs, the caelestia CLI).
    # Not in nixpkgs. It deliberately keeps its own nixpkgs (unstable) rather
    # than following ours: the shell needs a newer Quickshell/Qt than 26.05 has.
    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      # Quickshell moved from outfoxxed/quickshell to quickshell/quickshell on
      # its git host; the old address the shell flake still names asks for a
      # login. Remove once upstream points at the new one.
      inputs.quickshell.url = "git+https://git.outfoxxed.me/quickshell/quickshell";
    };

    # Caelestia dotfiles (Hyprland, fish, foot, btop, ...). Plain files, linked
    # into ~/.config by home/caelestia. Keep in step with caelestia-shell.
    caelestia-dots = {
      url = "github:caelestia-dots/caelestia";
      flake = false;
    };

    # ExpressVPN app + NixOS module. Only the module is used, and it builds the
    # package with our nixpkgs, so its own nixpkgs input is never evaluated.
    expressvpn = {
      url = "github:fantomc0der/expressvpn-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # User tools that are not in nixpkgs.
    claude-code.url = "github:sadjow/claude-code-nix";
    herdr.url = "github:herdrdev/herdr/v0.9.5";
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      inherit (nixpkgs) lib;

      # The one user account these machines share.
      username = "mikew";

      # Every directory under hosts/ is a machine; its name is the flake
      # attribute: `nixos-rebuild switch --flake .#<name>`.
      hosts = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts));

      mkHost =
        host:
        lib.nixosSystem {
          specialArgs = { inherit inputs username; };
          modules = [ ./hosts/${host} ];
        };
    in
    {
      nixosConfigurations = lib.genAttrs hosts mkHost;

      # `nix fmt`. Generated hardware files are left exactly as
      # nixos-generate-config wrote them.
      formatter = lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
        system:
        nixpkgs.legacyPackages.${system}.nixfmt-tree.override {
          settings.global.excludes = [ "hosts/*/hardware-configuration.nix" ];
        }
      );
    };
}
