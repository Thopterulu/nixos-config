# Git settings shared by every machine. Identity (name/email/signing key)
# is set per machine: in home.nix for thopter, and in an untracked
# ~/.config/git/local file on the work machine.
{ ... }:

{
  programs.git = {
    enable = true;
    settings = {
      init.defaultBranch = "main";
      pull.rebase = true;
      rebase.autostash = true;
      merge.conflictStyle = "zdiff3";

      # delta as pager (delta itself comes from packages/cli.nix)
      core.pager = "delta";
      interactive.diffFilter = "delta --color-only";
      delta = {
        navigate = true;
        dark = true;
      };
    };
  };

  # lazygit (the module installs the package too). It ignores git's core.pager,
  # hence the explicit delta invocation: --paging=never because lazygit does its
  # own scrolling, and --dark to match the delta block above.
  programs.lazygit = {
    enable = true;
    settings = {
      git.paging = {
        colorArg = "always";
        pager = "delta --dark --paging=never";
      };
    };
  };
}
