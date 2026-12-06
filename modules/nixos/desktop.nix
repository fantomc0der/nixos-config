# Hyprland session and the system services a desktop needs. The shell that
# runs on top of it is in ./caelestia.
{ pkgs, username, ... }:

{
  # --- Compositor ---------------------------------------------------------
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # --- Login manager (greetd + tuigreet, as the dots recommend) -----------
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --asterisks --cmd start-hyprland";
      user = "greeter";
    };
  };

  # --- Auth / keyring -----------------------------------------------------
  security.polkit.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  # --- Audio --------------------------------------------------------------
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # --- Services the shell talks to ----------------------------------------
  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  hardware.i2c.enable = true; # external-monitor brightness via ddcutil
  programs.ydotool.enable = true; # "paste latest clipboard entry" keybind
  programs.dconf.enable = true; # GTK theme switching
  users.users.${username}.extraGroups = [
    "i2c"
    "ydotool"
  ];

  # --- Fonts --------------------------------------------------------------
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.caskaydia-cove
    material-symbols
    rubik
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];
}
