# Wayland configuration
{ config, lib, pkgs, inputs,... }:

{
  # XWayland for running X11 apps on Wayland (Steam, games, etc)
  programs.xwayland.enable = true;

  # Hyprland compositor
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };
  # wayland.windowManager.hyprland = {
  #   enable = true;
  # };

  # Screen saving / locking base.
  #
  # This MUST be the module, not just the `hyprlock` package. hyprlock
  # authenticates through PAM and reads /etc/pam.d/hyprlock; with the package
  # alone that file does not exist, NixOS's pam `other` fallback is pam_deny,
  # and the only remaining path is hyprlock's `su` fallback. Since
  # hypridle.conf already auto-locks at 10 minutes, that combination is a
  # lockout waiting to happen — you get the lock screen and no accepted
  # password.
  #
  # Enabling this also force-sets services.hypridle.enable, which runs hypridle
  # as a systemd user service bound to graphical-session.target. That is why
  # `hypridle &` was removed from dotfiles/hypr/autostart.sh: both together
  # produce two daemons and every listener fires twice.
  programs.hyprlock.enable = true;

  # hypridle's unit PATH is the NixOS default (coreutils, findutils, grep, sed,
  # systemd) plus hyprland/hyprlock/procps from the upstream module — and
  # nothing else. The 5-minute dim listener in hypridle.conf shells out to
  # brightnessctl, which is in neither list, so without this it fails with
  # "command not found". `path` is a list option, so this appends.
  #
  # Nothing else needs adding: the `date` in hyprlock.conf's label resolves via
  # the default coreutils (hyprlock inherits this PATH, being spawned as
  # hypridle's lock_cmd child), and the clock uses the builtin $TIME anyway.
  systemd.user.services.hypridle.path = [ pkgs.brightnessctl ];

  # Wayland environment variables for better compatibility
  environment.sessionVariables = {
    # NVIDIA Wayland support - fix flickering and performance
    # NOTE: WLR_NO_HARDWARE_CURSORS was removed here. It was a no-op anyway
    # (Hyprland 0.55 uses Aquamarine, not wlroots), and the intent behind it was
    # wrong: software cursors block direct scanout and caused mouse stutter in
    # cs2. The real setting is cursor.no_hardware_cursors in
    # dotfiles/hypr/hyprland.lua, now false. Do not reintroduce either.
    # DO NOT set AQ_DRM_DEVICES to /dev/dri/by-path/* paths. The variable is
    # COLON-separated and PCI by-path names contain colons, so a value like
    #   /dev/dri/by-path/pci-0000:01:00.0-card
    # is split into "/dev/dri/by-path/pci-0000", "01", "00.0-card". Aquamarine
    # then finds no GPU at all and Hyprland aborts in CCompositor::initServer:
    #   ERR  drm: Failed to canonicalize path /dev/dri/by-path/pci-0000
    #   ERR  DRM Backend failed
    #   CRIT Cannot open backend: no allocator available
    # greetd relaunches it in a loop, so the machine never reaches a session.
    # This bricked generation 362 (14 Aug 2026); there is no escaping syntax.
    # If GPU ordering ever actually needs pinning, the only safe route is a udev
    # rule minting a colon-free stable symlink (e.g. /dev/dri/gpu-nvidia, matched
    # on KERNELS=="0000:01:00.0" plus DRIVERS=="nvidia" so the early simpledrm
    # card0 on the same PCI address does not claim the name first) and pointing
    # this at that. Unset is fine: NVIDIA already comes up as the primary render
    # device here via __GLX_VENDOR_LIBRARY_NAME/GBM_BACKEND below.
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    GBM_BACKEND = "nvidia-drm";
    LIBVA_DRIVER_NAME = "nvidia";
    # Both are X11-only knobs and have no effect under Wayland. Kept as
    # documentation of intent; VRR is unreachable here regardless, because the
    # proprietary driver never exposes the `vrr_capable` connector property.
    __GL_GSYNC_ALLOWED = "1";
    __GL_VRR_ALLOWED = "1";

    # NVIDIA explicit sync optimization (driver 555+)
    # The original rationale ("let VRR handle it") is void — there is no working
    # VRR on this hardware. Left at 0 because it predates the stutter fix and
    # changing it is untested; revisit if frame pacing regresses.
    __GL_SYNC_TO_VBLANK = "0";
    __GL_YIELD = "USLEEP";  # Better CPU usage, fixes menu stuttering

    # Shader disk cache — default 128 MB is far too small for modern games,
    # causing Steam to re-process Vulkan shaders nearly every reboot.
    # Bumped to 24 GB; shared by OpenGL and the NVIDIA Vulkan ICD.
    __GL_SHADER_DISK_CACHE = "1";
    __GL_SHADER_DISK_CACHE_SIZE = "24000000000";
    DXVK_STATE_CACHE = "1";

    # Enable Wayland for Electron/Chrome apps (VSCode, Discord, Obsidian...)
    NIXOS_OZONE_WL = "1";

    # Enable Wayland for Qt apps (KeePassXC, VLC...)
    QT_QPA_PLATFORM = "wayland;xcb";

    # GTK apps auto-detect Wayland on Hyprland — do NOT set GDK_BACKEND
    # globally, it breaks layer-shell apps like Hyprshell and Waybar

    # Enable Wayland for SDL apps (games, mixxx...)
    # NOTE: "wayland,x11" fallback syntax is supported since SDL 2.0.22+
    SDL_VIDEODRIVER = "wayland,x11";

    # Enable Wayland for Clutter-based apps
    CLUTTER_BACKEND = "wayland";

    # XKB keyboard layout for Wayland
    XKB_DEFAULT_LAYOUT = "fr";
    XKB_DEFAULT_MODEL = "pc105";
    XKB_DEFAULT_OPTIONS = "caps:escape";
  };

  # Wayland-specific packages
  environment.systemPackages = with pkgs; [
    qt6.qtwayland        # Qt6 Wayland platform plugin
    wl-clipboard         # Wayland clipboard utilities
    copyq                # Clipboard manager with GUI and tray icon
    xwayland             # X11 compatibility layer
    wofi                 # App launcher for Wayland
    waybar               # Status bar for Wayland
    grim                 # Screenshot tool for Wayland
    slurp                # Region selector for Wayland
    grimblast            # Screenshot wrapper for Hyprland
    swappy               # Screenshot annotation tool
    # WARNING: nwg-displays writes ~/.config/hypr/monitors.conf, and NOTHING
    # READS IT. The Lua config manager has no hl.source() for hyprlang files, so
    # monitors are hardcoded in dotfiles/hypr/hyprland.lua instead. This GUI will
    # appear to work and silently change nothing. Edit hyprland.lua by hand, or
    # drop this package.
    nwg-displays         # GUI display configuration tool for Hyprland
    jq                   # JSON processor for waybar scripts
    hyprpicker           # Color picker for Wayland
    # hyprlock and hypridle are installed by programs.hyprlock.enable above
    # (which pulls in services.hypridle). Listing them here too would work but
    # hides the fact that the module — not the package — is what wires up PAM.
    brightnessctl        # Screen brightness control
    awww                 # Wallpaper daemon with smooth transitions
    #hyprshell            # Hyprland alt tab launcher
  ];
}
