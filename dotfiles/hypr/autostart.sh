#!/usr/bin/env bash

# Google Drive mount
$HOME/.local/bin/mount-gdrive &

# Stream Controller (Stream Deck software) in background
streamcontroller -b &

# Notification daemon
dunst &

# NOTE: hypridle is NOT started here. It runs as a systemd user service, pulled
# in by programs.hyprlock.enable in configs/hyprland.nix and wanted by
# graphical-session.target, which hyprland.lua raises via
# nixos-fake-graphical-session.target. Launching it here too gives two daemons,
# so the screen dims twice and locks twice.
#   status: systemctl --user status hypridle

# Clipboard manager (copyq with tray icon)
copyq &

# NetworkManager applet (WiFi tray icon, needs waybar's tray)
nm-applet --indicator &

# Discord is launched from hyprland.lua (hyprland.start) and placed on
# workspace 2 by a window rule there. The old `hyprctl dispatch exec
# "[workspace 2] discord"` form errors under the Lua config.

# Set random wallpaper
$HOME/.config/hypr/scripts/wallpaper.sh &

# Wait a moment for everything to initialize
sleep 1
