# Caelestia desktop shell, its CLI, and the packages its dotfiles expect.
#   shell: https://github.com/caelestia-dots/shell
#   dots:  https://github.com/caelestia-dots/caelestia  (linked into ~/.config by home/caelestia)
#
# The package list mirrors the default components of the dots' manifest.toml.
{
  config,
  inputs,
  pkgs,
  ...
}:

let
  # caelestia-shell / caelestia-cli are not in nixpkgs, so they come from the
  # upstream flake, pinned in flake.lock. To update:
  #   scripts/update.sh caelestia-shell caelestia-dots
  caelestia = inputs.caelestia-shell;
  inherit (pkgs.stdenv.hostPlatform) system;

  # Use this system's Hyprland for the shell's hyprctl calls instead of the
  # one from the flake's own (unstable) nixpkgs.
  #
  # Local patches. If an update makes one fail to apply, drop it or refresh
  # it against the new source file.
  #
  # caelestia-lock-dark: lets a monitor stay black while locked (set
  #   lock.enabled = false in ~/.config/caelestia/monitors/<name>/shell.json).
  #   Touches modules/lock/LockSurface.qml.
  # caelestia-hover-delay: the dashboard (top), volume/brightness OSD (right)
  #   and utilities panel (bottom right) open only after the pointer has rested
  #   in their edge trigger zone for 250 ms, instead of instantly. The delay is
  #   the `hoverDelay` value in the patch. Touches modules/drawers/Interactions.qml.
  caelestia-shell =
    (caelestia.packages.${system}.with-cli.override {
      hyprland = config.programs.hyprland.package;
    }).overrideAttrs
      (old: {
        patches = (old.patches or [ ]) ++ [
          ./caelestia-lock-dark.patch
          ./caelestia-hover-delay.patch
        ];
      });
  caelestia-cli = caelestia.inputs.caelestia-cli.packages.${system}.default;

  # The dots start the polkit agent from an Arch-only /usr/lib path; this
  # gives it a stable name that ~/.config/caelestia/hypr-user.lua can exec.
  polkit-gnome-agent = pkgs.writeShellScriptBin "polkit-gnome-agent" ''
    exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1 "$@"
  '';
in
{
  programs.fish.enable = true; # foot runs fish; login shell is left as-is

  environment.systemPackages = with pkgs; [
    caelestia-shell
    caelestia-cli
    polkit-gnome-agent

    # terminal + shell tooling
    foot
    eza
    zoxide
    direnv
    starship
    fastfetch
    btop
    micro

    # theming
    adw-gtk3
    papirus-icon-theme
    papirus-folders
    qtengine
    darkly
    kdePackages.frameworkintegration

    # desktop utilities
    pwvucontrol
    wl-clipboard
    cliphist
    hyprpicker
    libnotify
    xdg-user-dirs

    # cli tools
    curl
    jq
    trash-cli
    lazygit
    bat
    ripgrep
  ];
}
