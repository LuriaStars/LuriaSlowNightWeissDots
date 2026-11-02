return {
    -- Apps
    terminal        = "kitty",
    browser         = "zen-browser",
    editor          = "obsidian",
    fileExplorer    = "nemo",

    -- If you have an AI agent, feel free to make sure it's added to your PATH and
    -- make it available for execution, afterwards you may uncomment this and edit
    -- the binds on the following files:
    --   ~/.config/caelestia/hypr-vars.lua (this file)
    --   ~/.config/hypr/hyprland/keybinds.lua
    -- ai              = "",
    -- kbAI            = "SUPER + KP_0",

    -- Misc
    volumeStep      = 1,
    -- cursorTheme     = "your-cursor-theme",  -- any theme in ~/.icons or /usr/share/icons
    sleepGestureCmd = "systemctl suspend",

    -- Keybinds that differ from Caelestia defaults
    kbToggleWindowFloating = "SUPER + Space",      -- default is SUPER+ALT+Space
    kbTerminal             = "SUPER + Return",     -- default is SUPER+T
    kbBrowser              = "SUPER + D",          -- default is SUPER+W
    kbMusicWs              = "SUPER + SHIFT + M",  -- default is SUPER+M
    kbCommunicationWs      = "SUPER + SHIFT + D",  -- default is SUPER+D
}
