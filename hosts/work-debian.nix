# Work machine: Debian 13 + KDE Plasma, standalone Home Manager.
# Packages only — no Hyprland/waybar dotfiles from home.nix, so it doesn't
# fight with the KDE session. Add machine-specific bits below.
{ config, pkgs, nixgl, sofka, ... }:

{
  imports = [
    ../packages/cli.nix
    ../packages/dev.nix
    ../packages/devops.nix
  ];

  home.username = "blop";
  home.homeDirectory = "/home/blop";

  # First HM generation on this machine was created with 25.11; never bump.
  home.stateVersion = "25.11";

  programs.home-manager.enable = true;

  # VS Code is installed from Microsoft's apt repo here
  dev.vscode.enable = false;

  # Non-NixOS integration: exposes HM's .desktop files to KDE, and provides
  # the nixGL wrapper so GPU apps (kitty) find the host's OpenGL drivers.
  targets.genericLinux.enable = true;
  targets.genericLinux.nixGL.packages = nixgl.packages;

  # Formerly installed imperatively with `nix profile install`
  home.packages = with pkgs; [
    (config.lib.nixGL.wrap kitty)
    devenv
    fzf
    neovim
    openconnect
    oras
    skopeo
    yq-go
    sofka.packages.${pkgs.stdenv.hostPlatform.system}.default
    rofi
    cascadia-code # font used by the rofi theme
  ];

  # Let fontconfig see fonts installed through Home Manager
  fonts.fontconfig.enable = true;

  # kitty: file-by-file so kitty can still write main.kitty-session in the dir
  xdg.configFile."kitty/kitty.conf".source = ../dotfiles/kitty/kitty.conf;
  xdg.configFile."kitty/GruvBox_DarkHard.conf".source = ../dotfiles/kitty/GruvBox_DarkHard.conf;

  # rofi: same config/theme as the NixOS machines
  xdg.configFile."rofi".source = ../dotfiles/rofi;
}
