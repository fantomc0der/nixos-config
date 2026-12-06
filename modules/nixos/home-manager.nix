# Home Manager, run as part of the system build: one `nixos-rebuild switch`
# applies both the system and the user's dotfiles (see ../../home).
{ inputs, username, ... }:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  home-manager = {
    # Use the system's nixpkgs (and its allowUnfree) instead of a second copy.
    useGlobalPkgs = true;
    # Install user packages to /etc/profiles/per-user/<name>.
    useUserPackages = true;

    # A file that already exists where Home Manager wants to put a link is
    # renamed to <file>.hm-backup instead of aborting the switch.
    backupFileExtension = "hm-backup";

    extraSpecialArgs = { inherit inputs username; };
    users.${username} = import ../../home;
  };
}
