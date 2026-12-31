{ config, lib, pkgs, nixvim, ... }:

let
  # Obsidian vault, shared by every profile that imports this module.
  obsidianVault = "Notes/event horizon";
in
{
    imports = [
    nixvim.homeModules.nixvim
    ];

  # obsidian.nvim raises a hard error ("At least one workspace is required")
  # when no workspace path exists on disk, and that error aborts the rest of
  # init.lua — LSP, telescope, keymaps, everything after the setup call. This
  # module is imported by `blop` too, where the vault isn't checked out, so
  # make sure the directory always exists rather than risk a dead nvim.
  home.file."${obsidianVault}/.keep".text = "";

  programs.nixvim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;

    colorschemes.catppuccin = {
      enable = true;
      settings.flavour = "mocha";
    };

    globals = {
      mapleader = " ";
      maplocalleader = " ";
    };

    keymaps = [
      {
        key = "<leader>up";
        action = "<cmd>Precognition toggle<cr>";
        mode = "n";
        options.desc = "Toggle precognition hints";
        options.silent = true;
      }
      {
        key = "<leader>uk";
        action = "<cmd>ShowkeysToggle<cr>";
        mode = "n";
        options.desc = "Toggle on-screen keycast";
        options.silent = true;
      }

      # Obsidian vault (~/Notes/event horizon). obsidian.nvim >= 3 exposes a
      # single :Obsidian command with subcommands (legacy_commands = false).
      {
        key = "<leader>oo";
        action = "<cmd>Obsidian quick_switch<cr>";
        mode = "n";
        options.desc = "Quick switch note";
        options.silent = true;
      }
      {
        key = "<leader>os";
        action = "<cmd>Obsidian search<cr>";
        mode = "n";
        options.desc = "Grep in vault";
        options.silent = true;
      }
      {
        key = "<leader>on";
        action = "<cmd>Obsidian new<cr>";
        mode = "n";
        options.desc = "New note";
        options.silent = true;
      }
      {
        key = "<leader>oT";
        action = "<cmd>Obsidian new_from_template<cr>";
        mode = "n";
        options.desc = "New note from template";
        options.silent = true;
      }
      {
        key = "<leader>ot";
        action = "<cmd>Obsidian template<cr>";
        mode = "n";
        options.desc = "Insert template here";
        options.silent = true;
      }
      {
        key = "<leader>od";
        action = "<cmd>Obsidian today<cr>";
        mode = "n";
        options.desc = "Today's daily note";
        options.silent = true;
      }
      {
        key = "<leader>oD";
        action = "<cmd>Obsidian dailies<cr>";
        mode = "n";
        options.desc = "Browse daily notes";
        options.silent = true;
      }
      {
        key = "<leader>ob";
        action = "<cmd>Obsidian backlinks<cr>";
        mode = "n";
        options.desc = "Backlinks to this note";
        options.silent = true;
      }
      {
        key = "<leader>og";
        action = "<cmd>Obsidian tags<cr>";
        mode = "n";
        options.desc = "Search tags";
        options.silent = true;
      }
      {
        key = "<leader>oc";
        action = "<cmd>Obsidian toc<cr>";
        mode = "n";
        options.desc = "Table of contents";
        options.silent = true;
      }
      {
        key = "<leader>or";
        action = "<cmd>Obsidian rename<cr>";
        mode = "n";
        options.desc = "Rename note (fix links)";
        options.silent = true;
      }
      {
        key = "<leader>op";
        action = "<cmd>Obsidian paste_img<cr>";
        mode = "n";
        options.desc = "Paste image from clipboard";
        options.silent = true;
      }
      {
        key = "<leader>ox";
        action = "<cmd>Obsidian toggle_checkbox<cr>";
        mode = "n";
        options.desc = "Toggle checkbox";
        options.silent = true;
      }
      {
        key = "<leader>oe";
        action = "<cmd>Obsidian extract_note<cr>";
        mode = "v";
        options.desc = "Extract selection into new note";
        options.silent = true;
      }
      {
        key = "<leader>ol";
        action = "<cmd>Obsidian link<cr>";
        mode = "v";
        options.desc = "Link selection to a note";
        options.silent = true;
      }
    ];

    # obsidian.nvim's UI (checkbox glyphs, [[link]] prettifying) needs conceal,
    # but setting it globally would hide quotes in JSON/Nix buffers — so scope
    # it to markdown only.
    autoCmd = [
      {
        event = [ "FileType" ];
        pattern = [ "markdown" ];
        callback.__raw = ''
          function()
            vim.opt_local.conceallevel = 2
            vim.opt_local.concealcursor = "nc"
          end
        '';
        desc = "Enable conceal for obsidian.nvim UI";
      }
    ];

    opts = {
      autoindent = true;
      smartindent = true;
      number = true;
      relativenumber = true;
      shiftwidth = 2;
      tabstop = 2;
      expandtab = true;
      mouse = "a";
    };

    plugins = {
      lualine.enable = true;
      ccc = {
        enable = true;
        settings = {
          highlighter = {
            auto_enable = true;
            lsp = true;
          };
        };
      };


      nvim-tree = {
        enable = true;
        openOnSetup = true;
        settings = {
          view.width = 30;
          filters.dotfiles = false;
        };
      };
      nvim-autopairs = {
        enable = true;
        settings = {
          check_ts = true;  # treesitter
          fast_warp = {}; # will fast wrap with alt + e
        };
      };
      web-devicons.enable = true;
      diffview.enable = true;

      # Obsidian vault editing from nvim. Workspace path must match the real
      # vault on disk — the plugin only activates in buffers under it, so a
      # typo here silently yields "no workspace" errors on every :Obsidian.
      obsidian = {
        enable = true;
        settings = {
          legacy_commands = false;  # only the :Obsidian <subcommand> form
          workspaces = [
            {
              name = "event-horizon";
              path = "~/${obsidianVault}";
            }
          ];
          notes_subdir = "inventory";
          new_notes_location = "notes_subdir";
          link.style = "wiki";        # preferred_link_style is deprecated
          frontmatter.enabled = true; # disable_frontmatter is deprecated

          templates = {
            folder = "_templates";
            date_format = "%Y-%m-%d";
            time_format = "%H:%M";
          };
          daily_notes = {
            folder = "tasks";
            date_format = "%Y-%m-%d";
            alias_format = "%B %-d, %Y";
          };
          attachments.folder = "_img";  # img_folder is deprecated since 3.18

          picker.name = "telescope.nvim";
          completion = {
            nvim_cmp = true;
            min_chars = 2;
          };
          ui.enable = true;
          # External URLs already go through vim.ui.open by default;
          # follow_url_func is deprecated, so don't set it.
        };
      };
      helm.enable = true;  # helm filetype detection (for helm_ls)

      treesitter = {
        enable = true;
        nixGrammars = true;

        settings = {
          highlight.enable = true;
          indent.enable = true;  # ← Important pour l'indentation

          # Auto-installation des parsers
          ensure_installed = [
            "bash"
            "c"
            "dockerfile"
            "hcl"
            "helm"
            "terraform"
            "toml"
            "go"
            "html"
            "javascript"
            "json"
            "lua"
            "markdown"
            "nix"
            "python"
            "rust"
            "typescript"
            "vim"
            "yaml"
          ];
        };
      };


      lsp = {
        enable = true;
        servers = {
          nil_ls.enable = true; # Nix LSP
          pyright.enable = true;  # Python
          gopls.enable = true;  # golang
          ruff.enable = true;  # Python lint/format (complements pyright)
          rust_analyzer = {
            enable = true;  # Rust
            installCargo = true;
            installRustc = true;
          };
          bashls.enable = true;  # Bash/sh
          yamlls.enable = true;  # YAML (k8s, compose, CI…)
          helm_ls.enable = true;  # Helm charts
          jsonls.enable = true;  # JSON
          dockerls.enable = true;  # Dockerfile
          docker_compose_language_service.enable = true;  # docker-compose.yml
          terraformls.enable = true;  # Terraform
          clangd.enable = true;  # C/C++
          lua_ls.enable = true;  # Lua
        };
        keymaps = {
          lspBuf = {
            gd = "definition";
            gD = "declaration";
            gi = "implementation";
            gr = "references";
            K = "hover";
            "<leader>rn" = "rename";
            "<leader>ca" = "code_action";
          };
        };
      };
      neogit = {
        enable = true;
        settings = {
          integrations = {
            diffview = true;  # Intégration avec diffview
            telescope = true;
          };
          graph_style = "unicode";
          signs = {
            section = [ "" "" ];
            item = [ "" "" ];
          };
        };
      };
      telescope = {
        enable = true;
        extensions = {
          fzf-native.enable = true;
        };
        keymaps = {
          "<leader>fg" = { action = "live_grep";                 options.desc = "Grep in project"; };
          "<leader>fw" = { action = "grep_string";               options.desc = "Grep word under cursor"; };
          "<leader>f/" = { action = "current_buffer_fuzzy_find"; options.desc = "Search in buffer"; };
          "<leader>ff" = { action = "find_files";                options.desc = "Find files"; };
          "<leader>fb" = { action = "buffers";                   options.desc = "Buffers"; };
          "<leader>fr" = { action = "resume";                    options.desc = "Resume last picker"; };
          "<leader>fd" = { action = "diagnostics";               options.desc = "Diagnostics"; };
          "<leader>fk" = { action = "keymaps";                   options.desc = "Keymaps"; };
        };
      };

      which-key = {
        enable = true;
        settings = {
          delay = 200;
          spec = [
            { __unkeyed-1 = "<leader>f"; group = "Find/Grep"; icon = " "; }
            { __unkeyed-1 = "<leader>c"; group = "Code"; }
            { __unkeyed-1 = "<leader>r"; group = "Refactor"; }
            { __unkeyed-1 = "<leader>u"; group = "UI toggles"; }
            { __unkeyed-1 = "<leader>o"; group = "Obsidian"; icon = "󰠮 "; }
          ];
        };
      };

      # Learning aids: motion hints in the gutter, keycast overlay.
      # Both toggleable via <leader>up / <leader>uk.
      precognition = {
        enable = true;
        settings = {
          startVisible = true;
          showBlankVirtLine = false;
        };
      };
      showkeys = {
        enable = true;
        settings = {
          position = "bottom-center";
          maxkeys = 5;
          timeout = 3;
        };
      };
      gitsigns = {
        enable = true;
        settings = {
          signs = {
            add = { text = "│"; };
            change = { text = "│"; };
            delete = { text = "_"; };
            topdelete = { text = "‾"; };
            changedelete = { text = "~"; };
            untracked = { text = "┆"; };
          };
          current_line_blame = true;  # Affiche le blame sur la ligne actuelle
          current_line_blame_opts = {
            delay = 300;
          };
        };
      };
      luasnip.enable = true;
      cmp = {
        enable = true;
        autoEnableSources = true;
        settings = {
          sources = [
            { name = "nvim_lsp"; }
            { name = "luasnip"; }
            { name = "path"; }
            { name = "buffer"; }
          ];
          snippet.expand = "function(args) require('luasnip').lsp_expand(args.body) end";
          mapping = {
            "<C-Space>" = "cmp.mapping.complete()";
            "<C-e>" = "cmp.mapping.abort()";
            "<CR>" = "cmp.mapping.confirm({ select = false })";
            "<Tab>" = "cmp.mapping(cmp.mapping.select_next_item(), {'i', 's'})";
            "<S-Tab>" = "cmp.mapping(cmp.mapping.select_prev_item(), {'i', 's'})";
            "<C-d>" = "cmp.mapping.scroll_docs(4)";
            "<C-u>" = "cmp.mapping.scroll_docs(-4)";
          };
        };
      };
    };
  };

}