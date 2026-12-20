{ config, pkgs, ... }:

{
  imports = [
    ./packages/privacy.nix
  ];

  # NixOS-only dotfile: it hardcodes /run/wrappers/bin, which exists only where
  # `programs.wireshark.enable` is set. Keeping it out of home.nix preserves the
  # portability of homeConfigurations.thopter on non-NixOS hosts.
  home.file.".config/termshark/termshark.toml".source = ./dotfiles/termshark/termshark.toml;
}
