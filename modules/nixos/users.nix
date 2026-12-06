# The user account. No password is set here: it is whatever `passwd` last set
# on the machine (scripts/install.sh asks for one if the account has none).
{ username, ... }:

{
  users.users.${username} = {
    isNormalUser = true;
    description = "Mike W";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };
}
