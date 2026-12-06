-- Hyprland settings for this machine only. Loaded at the end of
-- ~/.config/caelestia/hypr-user.lua (home/caelestia/hypr-user.lua).
--
-- Connector names (HDMI-A-1, DP-1) belong to this machine's graphics card.
-- On other hardware, check them with `hyprctl monitors` and adjust here and
-- in ./home.nix.

-- Monitors: LG (HDMI) in portrait on the left, Acer (DisplayPort) as the main screen.
-- The portrait screen is 1440 wide x 2560 tall after rotation, so the Acer starts
-- at x=1440; y=560 centres it vertically against the taller portrait screen.
hl.monitor({
    output    = "HDMI-A-1",
    mode      = "preferred", -- 2560x1440@100
    position  = "0x0",
    scale     = 1,
    transform = 1,           -- 90 degrees; use 3 if the picture is upside down
})
hl.monitor({
    output   = "DP-1",
    mode     = "preferred",
    position = "1440x560",
    scale    = 1,
})

-- Workspaces: 1-9 always live on the Acer, 10 is the LG's dedicated workspace.
-- "default" is the workspace each monitor opens with at login.
for i = 1, 9 do
    hl.workspace_rule({ workspace = tostring(i), monitor = "DP-1", default = (i == 1) })
end
hl.workspace_rule({ workspace = "10", monitor = "HDMI-A-1", default = true })
