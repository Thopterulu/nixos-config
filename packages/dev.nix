{ config, lib, pkgs, ... }:

{
  # Off on machines where VS Code comes from the distro (e.g. apt on Debian)
  options.dev.vscode.enable = lib.mkEnableOption "VS Code from nixpkgs" // { default = true; };

  config.home.packages = lib.optional config.dev.vscode.enable pkgs.vscode ++ (with pkgs; [
    docker-compose # Multi-container Docker orchestration
    cargo          # Rust build tool / package manager
    rustc          # Rust compiler
    rust-analyzer  # LSP (for nixvim/VS Code)
    clippy         # Linter
    rustfmt        # Formatter
    gcc            # GNU C/C++ compiler
    gnumake        # Build automation tool
    pkg-config     # Library compile/link flag helper
    go             # Go programming language
    uv             # Fast Python package manager
    ruff           # Fast Python linter and formatter
    pre-commit     # Git hooks framework
    # dbeaver-bin    # Universal database GUI client
    harlequin      # TUI client for databases
    postgresql     # PostgreSQL client tools (psql)
    # mistral-vibe   # Mistral AI client
  ]);
}
