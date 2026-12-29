-- Personal Hyprland config, loaded after the Caelestia dots (which never touch this file).
-- Monitor layout is separate: see the end of this file.

-- NixOS: the dots launch the polkit agent from an Arch-only /usr/lib path,
-- so start it here instead (wrapper installed by modules/nixos/caelestia).
hl.on("hyprland.start", function()
    hl.exec_cmd("polkit-gnome-agent")
end)

-- First login on a new machine: generate the theme files (GTK, Qt, btop,
-- fuzzel, terminal colours, ...) from the default colour scheme. This is the
-- dots' own post-install step. Once a scheme has been chosen it does nothing.
hl.on("hyprland.start", function()
    hl.exec_cmd("test -f \"${XDG_STATE_HOME:-$HOME/.local/state}/caelestia/scheme.json\""
        .. " || caelestia scheme set -n caelestia")
end)

-- ExpressVPN: start the app at login. Hyprland does not run XDG autostart
-- entries, so this stands in for the one the app writes. The app's own
-- "Launch ExpressVPN on Startup" setting creates and removes that file, so the
-- setting still decides whether it starts.
--
-- The app looks for a system tray once, when it starts, and never again. Started
-- before the shell's tray is up it runs without a tray icon. So wait for the
-- tray (up to 30 seconds, then start anyway).
hl.on("hyprland.start", function()
    local entry = io.open(os.getenv("HOME") .. "/.config/autostart/expressvpn-client.desktop")
    if entry then
        entry:close()
        hl.exec_cmd("for i in $(seq 60); do"
            .. " busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1 && break;"
            .. " sleep 0.5; done; exec expressvpn-client")
    end
end)

-- Dropbox: start it at login, for the same reason as ExpressVPN above (no XDG
-- autostart under Hyprland) and with the same wait for the tray. Only once an
-- account is linked (~/.dropbox/info.json), so a new machine does not open the
-- sign-in page at every login before Dropbox has been set up.
hl.on("hyprland.start", function()
    local linked = io.open(os.getenv("HOME") .. "/.dropbox/info.json")
    if linked then
        linked:close()
        hl.exec_cmd("for i in $(seq 60); do"
            .. " busctl --user status org.kde.StatusNotifierWatcher >/dev/null 2>&1 && break;"
            .. " sleep 0.5; done; exec dropbox")
    end
end)

-- NixOS: the shell's Quickshell is built against a newer Qt than the system's
-- qtengine theme plugin, so it cannot load it and falls back to the bare
-- "hicolor" icon theme. Name the theme directly (keep it in sync with
-- ~/.config/qtengine/config.json). Without this, tray icons that exist only in
-- the theme, such as Dropbox's status icons, render blank.
hl.env("QS_ICON_THEME", "Papirus-Dark")

-- Resize tiled windows by dragging the boundary between them (no modifier key).
hl.config({
    general = {
        resize_on_border = true,
    },
})

-- Monitor layout and workspace placement, when the machine has one configured
-- (the two-monitor layout in home/caelestia/dual-monitor.nix, switched on per
-- host). Without it Hyprland places the screens automatically.
local monitors = io.open(os.getenv("HOME") .. "/.config/caelestia/hypr-monitors.lua")
if monitors then
    monitors:close()
    require("hypr-monitors")
end
