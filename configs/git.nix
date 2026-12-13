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
  # own scrolling, and --dark to match the delta block above. Schema is the
  # post-0.56 one (git.diffRenderers, not git.paging) — lazygit migrates the old
  # keys at startup and then fails to write the result back, since home-manager
  # makes the file a read-only store symlink.
  programs.lazygit = {
    enable = true;
    settings = {
      git.diffRenderers = [
        {
          type = "stdinFilter";   # delta reads a diff on stdin
          command = "delta --dark --paging=never";
          colorArg = "always";
        }
      ];
    };
  };
}
