# Everything a machine in this repository gets. A host that wants less can
# import the individual files instead of this one.
{
  imports = [
    ./base.nix
    ./users.nix
    ./home-manager.nix
    ./desktop.nix
    ./caelestia
    ./apps.nix
    ./dropbox.nix
    ./expressvpn.nix
  ];
}
