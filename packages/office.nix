{ pkgs, ... }:

{
  home.packages = with pkgs; [
    discord
    obsidian     # Markdown knowledge base / note-taking
    keepassxc    # Offline password manager
    cryptomator  # Cloud storage encryption (vault)
    libreoffice  # Office suite (docs, sheets, slides)
    figma-linux  # UI/UX design tool
  ];
}
