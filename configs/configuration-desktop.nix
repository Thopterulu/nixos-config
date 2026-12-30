# Desktop-only configuration with gaming optimizations
{ config, lib, pkgs, ... }:

let
  # Windows dualboot lives on the NVMe remapped behind Intel RST, so Linux
  # never sees the drive and the bootloader cannot auto-detect it. The EDK2
  # shell chainload that would have solved this is incompatible with Secure
  # Boot twice over: the shell binary is unsigned, and signing a UEFI shell
  # hands anyone a way to launch arbitrary unsigned binaries anyway.
  #
  # Instead, hand Windows back to the firmware: point BootNext at Microsoft's
  # own signed bootmgfw.efi and reboot. This is also the friendliest path for
  # BitLocker, since the TPM sees the measurements it expects.
  boot-windows = pkgs.writeShellApplication {
    name = "boot-windows";
    runtimeInputs = [ pkgs.efibootmgr pkgs.systemd ];
    text = ''
      entry=$(efibootmgr | grep -m1 "Windows Boot Manager" \
                | sed 's/^Boot\([0-9A-Fa-f]*\).*/\1/' || true)
      if [ -z "$entry" ]; then
        echo "No 'Windows Boot Manager' entry in EFI NVRAM." >&2
        exit 1
      fi
      echo "BootNext=$entry (Windows); rebooting..."
      efibootmgr --bootnext "$entry" >/dev/null
      systemctl reboot
    '';
  };

  # Boot-to-Windows straight from the greeter. tuigreet's power menu only takes
  # a shutdown and a reboot command (--power-shutdown / --power-reboot), so the
  # entry point has to be a *session*: this desktop entry lands in the F3
  # session menu next to Hyprland, and picking it runs boot-windows instead of
  # starting a compositor. Wired in through services.displayManager.sessionPackages
  # below, which configuration.nix feeds to tuigreet via --sessions.
  boot-windows-desktop-entry = pkgs.writeText "boot-windows.desktop" ''
    [Desktop Entry]
    Name=Windows (reboot)
    Comment=Point the UEFI firmware at Windows Boot Manager and reboot
    Exec=/run/wrappers/bin/sudo -n ${boot-windows}/bin/boot-windows
    Type=Application
  '';

  # sessionPackages entries must declare providedSessions, and each name has to
  # match a .desktop file in share/{x,wayland}-sessions or the eval fails.
  boot-windows-session = pkgs.runCommand "boot-windows-session"
    { passthru.providedSessions = [ "boot-windows" ]; }
    ''
      install -Dm444 ${boot-windows-desktop-entry} \
        "$out/share/wayland-sessions/boot-windows.desktop"
    '';
in
{
  imports = [
    ./configuration.nix
    ./nvidia.nix
    ./secureboot.nix
  ];


  # Gaming performance tweaks (desktop only)
  powerManagement.cpuFreqGovernor = "performance";
  # corectrl removed: AMD-focused tool; gwe (GreenWithEnvy) covers the Nvidia side here.

  # Gaming-specific kernel parameters
  boot.kernelParams = [
    "mitigations=off"       # Disable CPU vulnerability mitigations for performance
    "vsyscall=emulate"      # Fix for old Windows games crashing
    "splash"                # Enable boot splash screen
  ];
  # "quiet" and boot.consoleLogLevel moved to configuration.nix: the laptop
  # needs them too (it was booting with loglevel=4 and no quiet, so warnings
  # printed straight over the tuigreet prompt). consoleLogLevel in particular
  # CANNOT be set in both files — it is a plain int option, and two definitions
  # without mkDefault/mkForce are an eval error, not a merge.

  # System optimizations for consistent performance
  boot.kernel.sysctl = {
    "vm.swappiness" = 1;           # Reduce swapping
    "vm.vfs_cache_pressure" = 50;  # Reduce cache pressure
    # Split-lock detection serialises the offending core and causes visible
    # hitching in games that trigger it. GameMode tries to disable this itself
    # and is DENIED by polkit on every single launch:
    #   pkexec: Error executing command as another user: Not authorized
    #           [COMMAND=.../gamemode-1.8.2/libexec/procsysctl split_lock_mitigate 1]
    #   gamemoded: ERROR: Failed to update split_lock_mitigate
    # Setting it here removes the dependency on that broken pkexec path.
    "kernel.split_lock_mitigate" = 0;
    # NOTE: kernel.sched_migration_cost_ns was removed. It is a CFS tunable and
    # this kernel (6.18) uses EEVDF, which does not expose it. It failed on
    # every single boot:
    #   systemd-sysctl: Couldn't write '5000000' to
    #   'kernel/sched_migration_cost_ns', ignoring: No such file or directory
    # Do not re-add it; there is no EEVDF equivalent worth setting here.
    # Required by BG3, Star Citizen, Hogwarts Legacy, many DX12 / Source 2
    # titles. Value matches Steam Deck's default (INT32_MAX - 5).
    "vm.max_map_count" = 2147483642;
  };

  # Gaming optimizations
  programs.gamemode = {
    enable = true;
    settings = {
      general = {
        renice = 10;               # CPU priority boost on activation
        ioprio = 0;                # Best I/O priority class (real-time)
        inhibit_screensaver = 1;
      };
      cpu = {
        park_cores = "no";         # Keep all cores active (mitigations=off already)
        pin_cores = "no";          # Let the scheduler place threads
      };
      gpu = {
        apply_gpu_optimisations = "accept-responsibility";
        gpu_device = 0;
        nv_powermizer_mode = 1;    # Nvidia "Prefer maximum performance"
      };
      custom = {
        start = "${pkgs.libnotify}/bin/notify-send -t 2000 'GameMode' 'Activated'";
        end   = "${pkgs.libnotify}/bin/notify-send -t 2000 'GameMode' 'Deactivated'";
      };
    };
  };
  programs.gamescope.enable = true;
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    gamescopeSession.enable = true;
    # protontricks: GUI/CLI for fixing per-game Wine prefixes (winetricks-on-Proton).
    protontricks.enable = true;
    # extest: shim that fixes X11 input grabbing in some XInput2-only games.
    extest.enable = true;
  };

  # udev rules for PS4/PS5/Switch Pro/Stadia/8BitDo/etc. controllers.
  # xpadneo (bluetooth.nix) already covers Xbox.
  services.udev.packages = [ pkgs.game-devices-udev-rules ];

  # Gaming packages
  environment.systemPackages = with pkgs; [
    gamemode
    mangohud
    gamescope
    goverlay
    gwe  # GreenWithEnvy - GPU overclocking tool
    streamcontroller  # streamdeck controller

    # See the boot-windows comment in the `let` block above.
    efibootmgr
    boot-windows
  ];

  # Make the Windows entry show up in tuigreet's session menu.
  services.displayManager.sessionPackages = [ boot-windows-session ];

  # greetd launches the chosen session as the user who just authenticated, and
  # writing BootNext needs root. Scoped to this single command, password-less
  # because there is no tty to prompt on in a greetd session. It grants nothing
  # new in practice: the greeter already offers a plain reboot, this only
  # changes which entry the firmware picks on the way back up.
  security.sudo.extraRules = [
    {
      users = [ "thopter" ];
      commands = [
        {
          command = "${boot-windows}/bin/boot-windows";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];
}
