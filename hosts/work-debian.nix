# Work machine: Debian 13 + KDE Plasma, standalone Home Manager.
# Packages only — no Hyprland/waybar dotfiles from home.nix, so it doesn't
# fight with the KDE session. Add machine-specific bits below.
{ config, lib, pkgs, nixgl, sofka, ... }:

{
  imports = [
    ../packages/cli.nix
    ../packages/dev.nix
    ../packages/devops.nix
    ../configs/nixvim.nix # same neovim setup as the NixOS machines
    ../configs/git.nix
    ../configs/shell.nix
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

  # Work-machine-only packages (shared CLI/devops tools live in packages/)
  home.packages = with pkgs; [
    (config.lib.nixGL.wrap kitty)
    rofi
    cascadia-code  # font used by the rofi theme
    devenv
    bitwarden-cli  # bw
    sofka.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # Let fontconfig see fonts installed through Home Manager
  fonts.fontconfig.enable = true;

  # kitty: file-by-file so kitty can still write main.kitty-session in the dir
  xdg.configFile."kitty/kitty.conf".source = ../dotfiles/kitty/kitty.conf;
  xdg.configFile."kitty/GruvBox_DarkHard.conf".source = ../dotfiles/kitty/GruvBox_DarkHard.conf;

  # rofi: same config/theme as the NixOS machines
  xdg.configFile."rofi".source = ../dotfiles/rofi;

  # Git identity + signing key live in an untracked file (work email stays
  # out of the repo). See ~/.config/git/local.
  programs.git.includes = [ { path = "~/.config/git/local"; } ];

  # VS Code as editor here (overrides nixvim's defaultEditor)
  home.sessionVariables = {
    EDITOR = lib.mkForce "code --wait";
    SOPS_EDITOR = "code -w";
    LIBVIRT_DEFAULT_URI = "qemu:///system";
  };

  home.sessionPath = [
    "$HOME/.local/bin"
    "$HOME/.krew/bin"
  ];

  # zsh: shared base in configs/shell.nix. Work hosts/IPs/usernames go in the
  # untracked ~/.config/zsh/local.zsh, never here.
  programs.zsh = {
    oh-my-zsh.plugins = [ "helm" "colorize" "zsh-navigation-tools" ];

    shellAliases = {
      k = "kubectl";
      K = "kubectl";
      h = "helm";
      H = "helm";
    };

    initContent = lib.mkMerge [
      # Hand-written completions (_woodpecker, ...) — must precede compinit
      (lib.mkOrder 550 ''
        fpath=(~/.oh-my-zsh/custom/plugins $fpath)
      '')
      ''
        export LANG=en_US.UTF-8
        export LC_ALL=en_US.UTF-8

        # Ctrl/Shift + arrows jump words
        bindkey '\e[1;6C' forward-word
        bindkey '\e[1;6D' backward-word
        bindkey '\e[1;2C' forward-word
        bindkey '\e[1;2D' backward-word

        # Keep a block cursor (matches kitty's cursor_shape)
        _set_block_cursor() { print -n '\e[2 q'; }
        autoload -Uz add-zsh-hook
        add-zsh-hook precmd _set_block_cursor

        jwt-decode() {
          echo -n "$1" | jq -R 'split(".") | .[0],.[1] | @base64d | fromjson'
        }
      ''
    ];
  };
}
