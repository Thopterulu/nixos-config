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

  # zoxide's "doctor" fires whenever __zoxide_hook is missing from
  # chpwd_functions. Shells that replay a dump of functions + aliases instead of
  # re-running .zshrc (Claude Code's shell snapshot, for one) restore `cd=z`
  # without the chpwd hook, so every `cd` there prints a bogus "possible
  # configuration issue". Interactive shells do register the hook, so silence it.
  # Lands in ~/.zshenv via hm-session-vars, i.e. in non-interactive shells too.
  home.sessionVariables._ZO_DOCTOR = "0";
}
