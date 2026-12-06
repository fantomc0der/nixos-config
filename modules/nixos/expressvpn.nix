# ExpressVPN desktop app (GUI, expressvpnctl and daemon).
#   Packaging and docs: https://github.com/fantomc0der/expressvpn-nix
#
# To update ExpressVPN, release the new version in that repository
# (scripts/update.sh there), then here: scripts/update.sh expressvpn
{ inputs, ... }:

{
  imports = [ inputs.expressvpn.nixosModules.default ];

  programs.expressvpn.enable = true;
}
