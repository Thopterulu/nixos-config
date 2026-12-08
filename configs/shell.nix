# zsh + fzf + zoxide shared by every machine. Machine-specific plugins,
# aliases and init go in the importing file (lists and strings merge).
#
# Anything private (work hosts, IPs, usernames, tokens) goes in
# ~/.config/zsh/local.zsh, which is sourced if present and never tracked here.
{ lib, ... }:

{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      theme = "agnoster";
      plugins = [ "git" "kubectl" ];
    };

    shellAliases = {
      cat = "bat";
      cd = "z";
    };

    initContent = lib.mkMerge [
      ''
        zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
      ''
      (lib.mkAfter ''
        # Untracked per-machine additions
        [ -r "$HOME/.config/zsh/local.zsh" ] && source "$HOME/.config/zsh/local.zsh"
      '')
    ];
  };

  # Ctrl+R history search, Ctrl+T file search
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };
}
