-- catch up the caelestia day/night scheme if a sunrise/sunset trigger was
-- missed while Hyprland wasn't running (shutdown, crash, etc.)
hl.on("hyprland.start", function()
    hl.exec_cmd("$HOME/.local/bin/caelestia-sundown-reconcile")
end)
