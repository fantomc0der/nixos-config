# Core system settings: Nix itself, networking, locale, remote access.
{ pkgs, ... }:

{
  # --- Nix ----------------------------------------------------------------
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Allow unfree packages (Steam, VS Code, Dropbox, ExpressVPN, ...).
  nixpkgs.config.allowUnfree = true;

  # --- Networking ---------------------------------------------------------
  networking.networkmanager.enable = true;

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  # --- Locale -------------------------------------------------------------
  time.timeZone = "America/New_York";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Keymap for X11 (and XWayland) clients. Hyprland sets its own in the dots.
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # --- Base packages ------------------------------------------------------
  environment.systemPackages = with pkgs; [
    vim
    wget
    git
  ];
}
