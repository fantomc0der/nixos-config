# Applications, beyond what the desktop shell itself needs.
{ pkgs, ... }:

{
  programs.firefox.enable = true;
  programs.steam.enable = true;
  programs.vscode.enable = true;

  # File manager
  programs.thunar.enable = true;
  services.gvfs.enable = true; # trash / mounts in Thunar
  services.tumbler.enable = true; # thumbnails in Thunar

  environment.systemPackages = with pkgs; [
    brave
    keepassxc
    mission-center # graphical task manager (Windows Task Manager style)
    meld # graphical diff/merge tool (git difftool)
    yazi
  ];
}
