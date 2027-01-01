-- Hyprland Lua config for 0.55.2
-- API reference: https://github.com/hyprwm/Hyprland/blob/v0.55.2/example/hyprland.lua
-- Real-world ref: https://github.com/fancypantalons/hyprland-config
-- Known bug worked around: https://github.com/hyprwm/Hyprland/discussions/14844
--   (hl.on("hyprland.start") leaks CAP_SYS_NICE/CAP_SETPCAP to children on
--   NixOS — sandboxed apps refuse to start. We strip caps via `setpriv`.)

------------------
---- MONITORS ----
------------------

-- Hardcoded because the Lua manager has no hl.source() for hyprlang
-- monitors.conf, so nwg-displays integration is bypassed.
hl.monitor({ output = "desc:Samsung Electric Company LC27G7xT H4ZR601106", mode = "2560x1440@120", position = "0x0",    scale = "1", vrr = 1 })
hl.monitor({ output = "desc:Dell Inc. DELL G2722HS C3WW7P3",               mode = "1920x1080@60",  position = "2560x0", scale = "1", vrr = 1 })
-- JMGO projector explicitly disabled — it crashed the config when active
-- and gets picked up by the catch-all rule below otherwise.
hl.monitor({ output = "desc:JMG JMGO 0x00000001",                          disabled = true })
hl.monitor({ output = "",                                                  mode = "preferred",     position = "auto",   scale = "auto" })


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "pcmanfm"
local menu        = "rofi -show drun"


-------------------
---- AUTOSTART ----
-------------------

-- setpriv strips inherited Linux capabilities so sandboxed children
-- (discord/electron, flatpak, steam) don't get bwrap rejection.
local function strip_caps(cmd)
    return "setpriv --ambient-caps -all -- " .. cmd
end

hl.on("hyprland.start", function()
    -- Import env vars into systemd user manager + dbus, then bring up
    -- graphical-session.target so unit-managed services (hypridle, ...) can
    -- activate.
    --
    -- It MUST be nixos-fake-graphical-session.target here, not
    -- graphical-session.target. The latter is declared RefuseManualStart=yes,
    -- so `systemctl --user start graphical-session.target` always failed with
    -- "Operation refused, unit may be requested by dependency only" and the
    -- target stayed dead for the whole session. NixOS ships the fake target
    -- (BindsTo=graphical-session.target) exactly for compositors that aren't
    -- launched from a systemd user unit — starting it pulls the real one up.
    --
    -- The import-environment above must stay BEFORE this: hypridle.service
    -- carries ConditionEnvironment=WAYLAND_DISPLAY and is silently skipped if
    -- the variable isn't in the user manager's environment yet.
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("systemctl --user start nixos-fake-graphical-session.target")

    -- User autostart script (dunst, hypridle, copyq, discord, wallpaper, ...).
    -- Wrapped to strip caps so discord/electron isn't broken by bwrap.
    hl.exec_cmd(strip_caps(os.getenv("HOME") .. "/.config/hypr/autostart.sh"))

    -- waybar has no systemd unit, so it is started here.
    hl.exec_cmd(strip_caps("waybar"))

    -- Discord: placed on workspace 2 by the "discord" window rule below. An
    -- exec rule ({ workspace = ... }) does NOT work for it: Electron maps its
    -- main window from a child process, so the PID-scoped rule never matches.
    hl.exec_cmd(strip_caps("discord"))

    -- Always land on workspace 1, whatever the host. The workspace rules pin
    -- 1/2 to the desktop's Samsung/Dell; on any machine without those screens
    -- (laptop, new hardware) the built-in output otherwise opens on the first
    -- free id (3). Focusing 1 pulls it onto the current monitor there, and on
    -- the desktop it simply focuses the Samsung.
    hl.dispatch(hl.dsp.focus({ workspace = 1 }))

    -- hyprshell is NOT started here. home.nix's `services.hyprshell` generates
    -- hyprshell.service (WantedBy=graphical-session.target), and since the fake
    -- target above actually raises graphical-session.target now, that unit runs.
    --
    -- hyprshell is single-instance — a second `hyprshell run` exits with
    -- "Error: Daemon already running". With both launchers active it became a
    -- race: whichever lost died, and when the unit lost it hit Restart=on-failure
    -- and looped:
    --   hyprshell.service: Failed with result 'exit-code'.
    --   hyprshell.service: Scheduled restart job, restart counter is at 1.
    -- The unit is the better owner (ordering + restart policy), so it owns it.
    -- The old comment here claimed the units "won't activate reliably"; that was
    -- true only because graphical-session.target was never up at all.
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE",   "24")
hl.env("HYPRCURSOR_SIZE","24")


-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in  = 5,
        gaps_out = 20,
        border_size = 2,
        col = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
        resize_on_border = false,
        allow_tearing    = true,
        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        dim_inactive = true,
        dim_strength = 0.05,
        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },
        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
        smart_split    = false,
        smart_resizing = true,
        force_split    = 0,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo   = false,
        enable_swallow          = false,
        -- kitty reports app_id/WM_CLASS "kitty" under both Wayland and XWayland.
        swallow_regex           = "^(Alacritty|kitty|foot)$",
        -- VRR mode: 0=off, 1=always-on, 2=fullscreen+video content (gaming-safe).
        -- INERT on this box: the Nvidia proprietary driver implements the CRTC
        -- VRR_ENABLED property but never exposes the `vrr_capable` *connector*
        -- property, which is what Hyprland reads to decide VRR is available.
        -- Verified: no /sys/class/drm/card*-*/vrr_capable exists at all, and
        -- `hyprctl monitors` reports vrr: false even with cs2 fullscreen and
        -- solitary. Kept only so it works if this ever moves to AMD.
        vrr                     = 2,
    },

    cursor = {
        -- MUST stay false. Software cursors block direct scanout entirely
        -- ("directScanoutBlockedBy: software renders/cursors"), which forced
        -- every fullscreen game frame through a compositing pass and produced
        -- mouse stutter on linear movement in cs2. The old `true` here was
        -- stale early-5xx Nvidia advice; hardware cursors are fine since 555
        -- (currently on 595.71.05).
        --
        -- Tradeoff, by design: hardware cursors block the tearing protocol
        -- ("tearingBlockedBy: HW_CURSOR"), so general.allow_tearing and the
        -- `immediate` window rules below never fire. That is the correct side
        -- of the trade here — direct scanout fixes frame *pacing* (the actual
        -- symptom), tearing only shaves the vblank wait and adds tear lines.
        no_hardware_cursors = false,
        enable_hyprcursor   = true,
        -- Also inert without working VRR (see misc.vrr above), and actively
        -- harmful when it did apply: it drops frames scheduled by mouse motion,
        -- which is precisely the reported stutter. See Hyprland #8582, #8670.
        no_break_fs_vrr     = false,
    },

    -- Direct scanout: when a fullscreen window has no compositor effects
    -- (no blur/shadow/border/rounding — see gaming window rules below),
    -- Hyprland hands its buffer straight to the display, skipping
    -- composition. Lowers input lag and frees GPU work.
    render = {
        direct_scanout = 1,
    },

    input = {
        kb_layout  = "fr",
        kb_variant = "",
        kb_model   = "pc105",
        kb_options = "caps:escape",
        kb_rules   = "",
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad = {
            natural_scroll = false,
        },
    },
})


--------------------
---- ANIMATIONS ----
--------------------

hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1} } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1} } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1} } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1} } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1} } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })


----------------
---- INPUT  ----
----------------

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

hl.bind(mainMod .. " + T",         hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q",         hl.dsp.window.close())
-- SUPER + M used to be hl.dsp.exit() (quit Hyprland). Unbound: it sits next to
-- SUPER + Q (close window) and killing the compositor leaves Firefox orphaned,
-- holding its profile lock, so later launches silently hand off and die.
hl.bind(mainMod .. " + E",         hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P",         hl.dsp.window.pseudo())
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
-- Force client-side fullscreen too: makes XWayland games grab the cursor.
hl.bind(mainMod .. " + CTRL + F",  hl.dsp.exec_cmd("hyprctl dispatch fullscreenstate 2 2"))

hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))

hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("pkill hyprshell; hyprshell run"))

hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("copyq toggle"))

hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/hypr/scripts/wallpaper.sh"))

-- Toggle the Dell (HDMI-A-4) off. This was once a real gaming optimisation —
-- the Dell hung off the Intel iGPU and cost a cross-GPU composite every frame.
-- Both outputs are on the NVIDIA card now, so that reason is gone; what is
-- left is one fewer output to composite and one fewer screen to distract.
-- Caveat: disabling an output relocates its windows and does NOT restore their
-- placement on re-enable. Use it with nothing important open on that screen.
hl.bind(mainMod .. " + G", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/hypr/scripts/toggle-second-monitor.sh"))

hl.bind(mainMod .. " + SHIFT + S",       hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | swappy -f -"))
hl.bind(mainMod .. " + SHIFT + ALT + S", hl.dsp.exec_cmd("grim - | swappy -f -"))
hl.bind(mainMod .. " + CTRL + S",        hl.dsp.exec_cmd("grimblast --notify copysave screen ~/Pictures/Screenshots/$(date +%Y%m%d-%H%M%S).png"))

hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- AZERTY top-row digit keys via raw keycodes (layout-independent):
-- & é " ' ( - è _ ç à  =  keycodes 10..19  =  workspaces 1..10.
for ws = 1, 10 do
    local code = ws + 9
    hl.bind(mainMod .. " + code:" .. code,           hl.dsp.focus({ workspace = ws }))
    hl.bind(mainMod .. " + SHIFT + code:" .. code,   hl.dsp.window.move({ workspace = ws }))
end

hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + ALT + S",   hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })


--------------------------------
---- WORKSPACES PER MONITOR ----
--------------------------------

hl.workspace_rule({ workspace = "1", persistent = true, monitor = "desc:Samsung Electric Company LC27G7xT H4ZR601106", default = true, layout = "master" })
hl.workspace_rule({ workspace = "2", persistent = true, monitor = "desc:Dell Inc. DELL G2722HS C3WW7P3" })
-- hl.workspace_rule({ workspace = "3", persistent = true, monitor = "desc:JMG JMGO 0x00000001" })

-- "silent" keeps focus where it is, so login still lands on workspace 1.
hl.window_rule({
    name  = "discord",
    match = { class = "^(discord)$" },
    workspace = "2 silent",
})

-----------------------------
---- GAMING WINDOW RULES ----
-----------------------------

-- The no_blur / no_shadow / border_size=0 / rounding=0 combo is a hard
-- prerequisite for render.direct_scanout to kick in. Do not remove it —
-- direct scanout is what fixes mouse stutter in cs2, verified via
-- `hyprctl monitors` showing solitaryBlockedBy/directScanoutBlockedBy null.
--
-- `immediate = true` opts the window into the tearing protocol (requires
-- general.allow_tearing = true above). Without it, allow_tearing has no
-- effect because every window must individually consent.
-- It is however DEAD as configured: hardware cursors block tearing
-- ("tearingBlockedBy: HW_CURSOR"), and we deliberately keep hardware cursors
-- on for direct scanout. The two are mutually exclusive; scanout wins.
-- Left in place so tearing resumes if that constraint is ever lifted.

hl.window_rule({
    name  = "steam-apps",
    match = { class = "^(steam_app_.*)$" },
    float    = true,
    no_blur  = true,
    no_shadow = true,
    border_size = 0,
    rounding = 0,
    immediate = true,
})

-- Deliberately NOT floating, unlike the steam-apps rule above. A floating
-- window running client-side fullscreen does not reliably register as Hyprland
-- fullscreen *state*, which keeps the monitor out of solitary and therefore
-- kills direct_scanout — the same failure mode as a top-layer waybar. Tiled on
-- a single-window workspace fills the output anyway, so nothing is lost.
hl.window_rule({
    name  = "cs2",
    match = { class = "^(cs2)$" },
    no_blur  = true,
    no_shadow = true,
    border_size = 0,
    rounding = 0,
    immediate = true,
})

hl.window_rule({
    name  = "battle-net",
    match = { title = "^(Battle.net)$" },
    float    = true,
    size     = "1200 800",
    center   = true,
    no_blur  = true,
    no_shadow = true,
    border_size = 0,
    rounding = 0,
    -- Battle.net itself isn't latency-critical (launcher), no immediate.
})

hl.window_rule({
    name  = "starcraft-ii",
    match = { title = "^(StarCraft II)$" },
    float    = true,
    no_blur  = true,
    no_shadow = true,
    border_size = 0,
    rounding = 0,
    immediate = true,
})

-- f[1] = "workspace containing at least one fullscreen window".
-- Strips gaps so a fullscreen game owns the entire screen with no margin,
-- which is also what direct_scanout needs to take over.
hl.workspace_rule({ workspace = "f[1]", gaps_out = 0, gaps_in = 0 })
