{ config, pkgs, ... }:

{
  home.stateVersion = "25.11";

  # Default terminal emulator (used by file managers, scripts, xdg-terminal-exec)
  home.sessionVariables = {
    TERMINAL = "kitty";
  };
  imports = [
    ./configs/firefox.nix
    ./configs/nixvim.nix
    ./configs/git.nix
    ./configs/shell.nix
    ./packages/cli.nix
    ./packages/dev.nix
    ./packages/devops.nix
    ./packages/office.nix
    ./packages/desktop.nix
    ./packages/media.nix
    ./packages/audio.nix
    ./packages/theming.nix
  ];

  services.hyprshell = {
    enable = true;
    settings = {
      version = 4;
      windows = {
        scale = 8.0;
        overview = {
          launcher = {
            max_items = 6;
          };
        };
        switch = {
          modifier = "alt";
        };
      };
    };
  };


  # All home.file configurations merged into one block
  home.file = {
    # Auto-mount Google Drive script
    ".local/bin/mount-gdrive" = {
      source = ./scripts/mount-gdrive.sh;
      executable = true;
    };

    # Monitor management scripts
    ".local/bin/toggle-monitor" = {
      source = ./scripts/toggle-monitor.sh;
      executable = true;
    };
    ".local/bin/enable-monitor" = {
      source = ./scripts/enable-monitor.sh;
      executable = true;
    };

    # smart card protocol handler
    ".local/share/applications/xscp-smartcard.desktop" = {
      source = ./files/xscp-smartcard.desktop;
    };

    # dotfiles config - link each subdirectory individually
    # kitty: file-by-file (not the whole dir) so kitty can still write
    # main.kitty-session into ~/.config/kitty — see startup_session in
    # kitty.conf. Same arrangement as hosts/work-debian.nix.
    ".config/kitty/kitty.conf".source = ./dotfiles/kitty/kitty.conf;
    ".config/kitty/GruvBox_DarkHard.conf".source = ./dotfiles/kitty/GruvBox_DarkHard.conf;
    ".config/dunst".source = ./dotfiles/dunst;
    ".config/flameshot".source = ./dotfiles/flameshot;
    # Hypr config - link files individually (not the whole dir) so runtime
    # writes next to them are possible.
    # The hyprlang hyprland.conf was deleted, not merely unlinked: Hyprland is
    # driven entirely by hyprland.lua (the Lua manager). A leftover .conf is
    # actively harmful — it looks authoritative, diverges silently, and cost
    # real debugging time chasing settings that were never loaded.
    ".config/hypr/hyprland.lua".source = ./dotfiles/hypr/hyprland.lua;
    ".config/hypr/hypridle.conf".source = ./dotfiles/hypr/hypridle.conf;
    ".config/hypr/hyprlock.conf".source = ./dotfiles/hypr/hyprlock.conf;
    ".config/hypr/autostart.sh" = {
      source = ./dotfiles/hypr/autostart.sh;
      executable = true;
    };
    ".config/hypr/scripts".source = ./dotfiles/hypr/scripts;
    ".config/pcmanfm".source = ./dotfiles/pcmanfm;
    ".config/libfm".source = ./dotfiles/libfm;
    ".config/rofi".source = ./dotfiles/rofi;
    ".config/swappy".source = ./dotfiles/swappy;
    ".config/waybar".source = ./dotfiles/waybar;

    # Directory structure
    "Music/.keep".text = "";
    "Code/.keep".text = "";
    "Notes/.keep".text = "";
    "Documents/.keep".text = "";
    "Downloads/.keep".text = "";
    "Pictures/.keep".text = "";
    "Pictures/Screenshots/.keep".text = "";
    "Videos/.keep".text = "";
    "backgrounds/.keep".text = "";
  };

  # Enable GTK with dark theme
  gtk = {
    enable = true;
    theme = {
      name = "Orchis-Dark";
      package = pkgs.orchis-theme;
      # Alternative: Qogir theme (uncomment to use)
      # name = "Qogir-Dark";
      # package = pkgs.qogir-theme;
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
    gtk3.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
    };
    gtk4.theme = config.gtk.theme;
    gtk4.extraConfig = {
      gtk-application-prefer-dark-theme = 1;
    };
  };


  # Shared git settings: configs/git.nix
  programs.git.settings = {
    user = {
      name = "thopterulu";
      email = "guillaume.kergueris@gmail.com";
    };
    pull.ff = "only";
  };

  # Shared zsh/fzf/zoxide: configs/shell.nix
  programs.zsh = {
    oh-my-zsh.plugins = [ "sudo" "docker" "npm" "colored-man-pages" ];

    shellAliases = {
      ll = "eza -la";
      ls = "eza";
    };

    initContent = ''
      # Auto-mount Google Drive on shell startup
      #if [ ! -d "$HOME/GoogleDrive" ] || ! mountpoint -q "$HOME/GoogleDrive" 2>/dev/null; then
      #  "$HOME/.local/bin/mount-gdrive" 2>/dev/null &
      #fi
    '';
  };

  # MIME type associations (default applications)
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      # Images → GIMP
      "image/png" = "gimp.desktop";
      "image/jpeg" = "gimp.desktop";
      "image/jpg" = "gimp.desktop";
      "image/gif" = "gimp.desktop";
      "image/bmp" = "gimp.desktop";
      "image/webp" = "gimp.desktop";
      "image/tiff" = "gimp.desktop";
      "image/svg+xml" = "gimp.desktop";

      # Videos → VLC
      "video/mp4" = "vlc.desktop";
      "video/x-matroska" = "vlc.desktop";  # MKV
      "video/webm" = "vlc.desktop";
      "video/avi" = "vlc.desktop";
      "video/x-msvideo" = "vlc.desktop";
      "video/quicktime" = "vlc.desktop";  # MOV
      "video/x-flv" = "vlc.desktop";
      "video/mpeg" = "vlc.desktop";

      # Audio → VLC
      "audio/mpeg" = "vlc.desktop";  # MP3
      "audio/mp4" = "vlc.desktop";   # M4A
      "audio/flac" = "vlc.desktop";
      "audio/x-wav" = "vlc.desktop";
      "audio/ogg" = "vlc.desktop";
      "audio/x-vorbis+ogg" = "vlc.desktop";
      "audio/aac" = "vlc.desktop";

      # PDFs → Firefox
      "application/pdf" = "firefox.desktop";

      # Web browser → Firefox
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";

      # Office documents → LibreOffice
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = "libreoffice-writer.desktop";
      "application/msword" = "libreoffice-writer.desktop";

      # smart card protocol handlers
      "x-scheme-handler/xscpsmartcard" = "xscp-smartcard.desktop";
      "x-scheme-handler/smartcard" = "xscp-smartcard.desktop";
    };
  };

}
