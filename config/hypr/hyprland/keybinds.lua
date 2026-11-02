local vars = require("variables")
local fn   = require("hyprland.functions")

-- Launcher
hl.bind("SUPER + SUPER_L", hl.dsp.global("caelestia:launcher"), { description = "Launcher: Open app launcher", release = true })

-- Misc
hl.bind(vars.kbSession, hl.dsp.global("caelestia:session"), { description = "Session: Open session/power menu and command center" })
hl.bind(vars.kbShowSidebar, hl.dsp.global("caelestia:sidebar"), { description = "Shell: Toggle sidebar" })
hl.bind(vars.kbClearNotifs, hl.dsp.global("caelestia:clearNotifs"), { description = "Shell: Clear all notifications", locked = true })
hl.bind(vars.kbShowPanels, hl.dsp.global("caelestia:showall"), { description = "Shell: Toggle launcher, dashboard and OSD" })
hl.bind(vars.kbLock, hl.dsp.global("caelestia:lock"), { description = "Session: Lock screen" })

-- Restore lock
hl.bind(vars.kbRestoreLock, function()
    hl.dispatch(hl.dsp.exec_cmd("caelestia shell -d"))
    hl.dispatch(hl.dsp.global("caelestia:lock"))
end, { description = "Session: Restart shell and lock screen" })

-- Brightness
hl.bind("XF86MonBrightnessUp", hl.dsp.global("caelestia:brightnessUp"), { description = "Brightness: Increase brightness", locked = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.global("caelestia:brightnessDown"), { description = "Brightness: Decrease brightness", locked = true })

-- Media
hl.bind("CTRL + SUPER + Space", hl.dsp.global("caelestia:mediaToggle"), { description = "Media: Play/pause media", locked = true })
hl.bind("XF86AudioPlay", hl.dsp.global("caelestia:mediaToggle"), { description = "Media: Play/pause media", locked = true })
hl.bind("XF86AudioPause", hl.dsp.global("caelestia:mediaToggle"), { description = "Media: Play/pause media", locked = true })
hl.bind("CTRL + SUPER + Equal", hl.dsp.global("caelestia:mediaNext"), { description = "Media: Next track", locked = true })
hl.bind("XF86AudioNext", hl.dsp.global("caelestia:mediaNext"), { description = "Media: Next track", locked = true })
hl.bind("CTRL + SUPER + Minus", hl.dsp.global("caelestia:mediaPrev"), { description = "Media: Previous track", locked = true })
hl.bind("XF86AudioPrev", hl.dsp.global("caelestia:mediaPrev"), { description = "Media: Previous track", locked = true })
hl.bind("XF86AudioStop", hl.dsp.global("caelestia:mediaStop"), { description = "Media: Stop media", locked = true })

-- Kill/restart
hl.bind("CTRL + SUPER + SHIFT + R", hl.dsp.exec_cmd("qs -c caelestia kill"), { description = "Shell: Kill shell", release = true })
hl.bind(
    "CTRL + SUPER + ALT + R",
    hl.dsp.exec_cmd("qs -c caelestia kill; sleep .1; caelestia shell -d"),
    { description = "Shell: Restart shell", release = true }
)

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(vars.kbGoToWs .. " + " .. key, fn.wsaction("focus", "", i), { description = "Workspaces: Go to workspace " .. i })
    hl.bind(vars.kbMoveWinToWs .. " + " .. key, fn.wsaction("move", "", i), { description = "Workspaces: Move window to workspace " .. i })
    hl.bind(vars.kbGoToWsGroup .. " + " .. key, fn.wsaction("focus", "group", i), { description = "Workspaces: Go to workspace group " .. i })
    hl.bind(vars.kbMoveWinToWsGroup .. " + " .. key, fn.wsaction("move", "group", i), { description = "Workspaces: Move window to workspace group " .. i })
end

-- Go to workspace -1/+1
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "-1" }), { description = "Workspaces: Scroll to previous workspace" })
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "+1" }), { description = "Workspaces: Scroll to next workspace" })
hl.bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "-1" }), { description = "Workspaces: Go to previous workspace", repeating = true })
hl.bind(vars.kbNextWs, hl.dsp.focus({ workspace = "+1" }), { description = "Workspaces: Go to next workspace", repeating = true })
hl.bind("SUPER + Page_Up", hl.dsp.focus({ workspace = "-1" }), { description = "Workspaces: Go to previous workspace", repeating = true })
hl.bind("SUPER + Page_down", hl.dsp.focus({ workspace = "+1" }), { description = "Workspaces: Go to next workspace", repeating = true })

-- Go to workspace group -1/+1
hl.bind("CTRL + SUPER + mouse_down", hl.dsp.focus({ workspace = "-10" }), { description = "Workspaces: Go to previous workspace group" })
hl.bind("CTRL + SUPER + mouse_up", hl.dsp.focus({ workspace = "+10" }), { description = "Workspaces: Go to next workspace group" })

-- Move window to workspace -1/+1
hl.bind("SUPER + ALT + Page_Up", hl.dsp.window.move({ workspace = "-1" }), { description = "Workspaces: Move window to previous workspace", repeating = true })
hl.bind("SUPER + ALT + Page_Down", hl.dsp.window.move({ workspace = "+1" }), { description = "Workspaces: Move window to next workspace", repeating = true })
hl.bind("SUPER + ALT + mouse_down", hl.dsp.window.move({ workspace = "-1" }), { description = "Workspaces: Move window to previous workspace" })
hl.bind("SUPER + ALT + mouse_up", hl.dsp.window.move({ workspace = "+1" }), { description = "Workspaces: Move window to next workspace" })
hl.bind("CTRL + SUPER + SHIFT + right", hl.dsp.window.move({ workspace = "+1" }), { description = "Workspaces: Move window to next workspace", repeating = true })
hl.bind("CTRL + SUPER + SHIFT + left", hl.dsp.window.move({ workspace = "-1" }), { description = "Workspaces: Move window to previous workspace", repeating = true })

-- Move window to/from special workspace
hl.bind("CTRL + SUPER + SHIFT + up", hl.dsp.window.move({ workspace = "special:special" }), { description = "Workspaces: Move window to special workspace" })
hl.bind("CTRL + SUPER + SHIFT + down", hl.dsp.window.move({ workspace = "e+0" }), { description = "Workspaces: Move window to an empty workspace" })
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special" }), { description = "Workspaces: Move window to special workspace" })

-- Window groups
hl.bind(vars.kbWindowGroupCycleNext, hl.dsp.window.cycle_next(), { description = "Groups: Cycle to next window in group", repeating = true })
hl.bind(vars.kbWindowGroupCyclePrev, hl.dsp.window.cycle_next({ next = false }), { description = "Groups: Cycle to previous window in group", repeating = true })
hl.bind("CTRL + ALT + Tab", hl.dsp.group.next(), { description = "Groups: Switch to next window group", repeating = true })
hl.bind("CTRL + SHIFT + ALT + Tab", hl.dsp.group.prev(), { description = "Groups: Switch to previous window group", repeating = true })
hl.bind(vars.kbToggleGroup, hl.dsp.group.toggle(), { description = "Groups: Toggle window group" })
hl.bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }), { description = "Groups: Remove window from group" })
hl.bind("SUPER + SHIFT + Comma", hl.dsp.group.lock(), { description = "Groups: Lock active window group" })

-- Window actions
hl.bind("SUPER + left", hl.dsp.focus({ direction = "left" }), { description = "Windows: Focus window left" })
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }), { description = "Windows: Focus window right" })
hl.bind("SUPER + up", hl.dsp.focus({ direction = "up" }), { description = "Windows: Focus window up" })
hl.bind("SUPER + down", hl.dsp.focus({ direction = "down" }), { description = "Windows: Focus window down" })
hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ direction = "left" }), { description = "Windows: Move window left" })
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ direction = "right" }), { description = "Windows: Move window right" })
hl.bind("SUPER + SHIFT + up", hl.dsp.window.move({ direction = "up" }), { description = "Windows: Move window up" })
hl.bind("SUPER + SHIFT + down", hl.dsp.window.move({ direction = "down" }), { description = "Windows: Move window down" })
hl.bind("SUPER + Minus", hl.dsp.window.resize(fn.resize_active_window(-10, 0)), { description = "Windows: Shrink window width", repeating = true })
hl.bind("SUPER + Equal", hl.dsp.window.resize(fn.resize_active_window(10, 0)), { description = "Windows: Grow window width", repeating = true })
hl.bind("SUPER + SHIFT + Minus", hl.dsp.window.resize(fn.resize_active_window(0, -10)), { description = "Windows: Shrink window height", repeating = true })
hl.bind("SUPER + SHIFT + Equal", hl.dsp.window.resize(fn.resize_active_window(0, 10)), { description = "Windows: Grow window height", repeating = true })
hl.bind("SUPER + ALT + left", hl.dsp.window.resize(fn.resize_active_window(-10, 0)), { description = "Windows: Shrink window width", repeating = true })
hl.bind("SUPER + ALT + right", hl.dsp.window.resize(fn.resize_active_window(10, 0)), { description = "Windows: Grow window width", repeating = true })
hl.bind("SUPER + ALT + up", hl.dsp.window.resize(fn.resize_active_window(0, -10)), { description = "Windows: Shrink window height", repeating = true })
hl.bind("SUPER + ALT + down", hl.dsp.window.resize(fn.resize_active_window(0, 10)), { description = "Windows: Grow window height", repeating = true })

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { description = "Windows: Drag window (hold and move)", mouse = true })
hl.bind(vars.kbMoveWindow, hl.dsp.window.drag(), { description = "Windows: Drag window (hold and move)", mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { description = "Windows: Resize window (hold and move)", mouse = true })
hl.bind(vars.kbResizeWindow, hl.dsp.window.resize(), { description = "Windows: Resize window (hold and move)", mouse = true })
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.center(), { description = "Windows: Center window" })
hl.bind("CTRL + SUPER + ALT + Backslash", hl.dsp.window.resize(fn.resize_by_screen(55, 70)), { description = "Windows: Resize window to 55% x 70% of screen" })
hl.bind("CTRL + SUPER + ALT + Backslash", hl.dsp.window.center(), { description = "Windows: Center window" })
hl.bind(vars.kbWindowPip, function()
    local a = hl.get_active_window()
    if a then
        local pip = fn.move_actions(a) or {}
        if not a.floating then table.insert(pip, 1, hl.dsp.window.float()) end
        table.insert(pip, hl.dsp.window.pin({ action = "on", window = "address:" .. a.address }))

        for _, x in ipairs(pip) do
            hl.dispatch(x)
        end
    end
end, { description = "Windows: Toggle picture-in-picture (float + pin window)" })
hl.bind(vars.kbPinWindow, hl.dsp.window.pin(), { description = "Windows: Pin window (always on top, all workspaces)" })
hl.bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }), { description = "Windows: Toggle fullscreen" })
hl.bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }), { description = "Windows: Toggle maximized (bordered fullscreen)" })
hl.bind(vars.kbToggleWindowFloating, hl.dsp.window.float(), { description = "Windows: Toggle floating" })
hl.bind(vars.kbCloseWindow, hl.dsp.window.close(), { description = "Windows: Close window" })

-- Special workspace toggles
hl.bind(vars.kbSpecialWs, hl.dsp.exec_cmd("caelestia toggle specialws"), { description = "Scratchpads: Toggle general scratchpad" })
hl.bind(vars.kbSystemMonitorWs, hl.dsp.exec_cmd("caelestia toggle sysmon"), { description = "Scratchpads: Toggle system monitor scratchpad" })
hl.bind(vars.kbMusicWs, hl.dsp.exec_cmd("caelestia toggle music"), { description = "Scratchpads: Toggle music scratchpad" })
hl.bind(vars.kbCommunicationWs, hl.dsp.exec_cmd("caelestia toggle communication"), { description = "Scratchpads: Toggle communication scratchpad" })
hl.bind(vars.kbTodoWs, hl.dsp.exec_cmd("caelestia toggle todo"), { description = "Scratchpads: Toggle todo scratchpad" })

-- Apps
hl.bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal), { description = "Apps: Open terminal" })
hl.bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser), { description = "Apps: Open browser" })
hl.bind(vars.kbEditor, hl.dsp.exec_cmd(vars.editor), { description = "Apps: Open code editor" })
hl.bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer), { description = "Apps: Open file explorer" })
hl.bind("CTRL + ALT + V", hl.dsp.exec_cmd(vars.audioSettings), { description = "Apps: Open audio settings" })
if vars.ai and vars.kbAI then
    hl.bind(vars.kbAI, hl.dsp.exec_cmd(vars.ai), { description = "Apps: Open AI assistant" })
end

-- Discord global keybinds (keys set in variables.lua)
-- With a portal id (see `hyprctl globalshortcuts`), the key triggers Discord's registered
-- GlobalShortcuts portal action; without one, the key is forwarded to the XWayland window via pass.
for _, kb in ipairs({
    { vars.discordPushToTalk, "Push to talk", "discord:discord-push-to-talk" },
    { vars.discordToggleMute, "Toggle mute" },
    { vars.discordToggleDeafen, "Toggle deafen" },
    { vars.discordPushToMute, "Push to mute" },
    { vars.discordToggleStreamerMode, "Toggle streamer mode" },
}) do
    if kb[1] then
        local dsp = kb[3] and hl.dsp.global(kb[3]) or hl.dsp.pass({ window = vars.discordWindow })
        hl.bind(kb[1], dsp, { description = "Discord: " .. kb[2] })
    end
end

-- Utilities
hl.bind("Print", hl.dsp.exec_cmd("caelestia screenshot"), { description = "Utilities: Take a screenshot", locked = true })
hl.bind("SUPER + SHIFT + S", hl.dsp.global("caelestia:screenshotFreeze"), { description = "Utilities: Open screenshot tool (freeze mode)" })
hl.bind("SUPER + SHIFT + ALT + S", hl.dsp.global("caelestia:screenshot"), { description = "Utilities: Open screenshot tool" })
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("caelestia record -s"), { description = "Utilities: Record screen with audio" })
hl.bind("CTRL + ALT + R", hl.dsp.exec_cmd("caelestia record"), { description = "Utilities: Record screen" })
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd("caelestia record -r"), { description = "Utilities: Record a region of the screen" })
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"), { description = "Utilities: Pick a colour from the screen" })

-- Volume
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { description = "Volume: Toggle microphone mute", locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { description = "Volume: Toggle speaker mute", locked = true })
hl.bind(
    "XF86AudioRaiseVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l " ..
        (vars.volumeMax / 100) .. " @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%+"
    ),
    { description = "Volume: Raise volume", locked = true, repeating = true }
)
hl.bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
    ),
    { description = "Volume: Lower volume", locked = true, repeating = true }
)

-- Sleep
hl.bind("SUPER + SHIFT + L", hl.dsp.exec_cmd(vars.sleepGestureCmd), { description = "Session: Suspend then hibernate", locked = true })

-- Clipboard and emoji picker
hl.bind("SUPER + V", hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard"), { description = "Clipboard: Open clipboard history" })
hl.bind("SUPER + ALT + V", hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard -d"), { description = "Clipboard: Open clipboard history (delete mode)" })
hl.bind("SUPER + Period", hl.dsp.exec_cmd("pkill fuzzel || caelestia emoji -p"), { description = "Clipboard: Open emoji picker" })
hl.bind(
    "CTRL + SHIFT + ALT + V",
    hl.dsp.exec_cmd('sleep 0.5s && ydotool type -d 1 "$(cliphist list | head -1 | cliphist decode)"'),
    { description = "Clipboard: Type last clipboard entry", locked = true }
)

-- Testing
hl.bind(
    "SUPER + ALT + F12",
    hl.dsp.exec_cmd(
        "notify-send -u low -i dialog-information-symbolic 'Test notification' " ..
        [["Here's a really long message to test truncation and wrapping\nYou can middle click or flick this notification to dismiss it!"]] ..
        " -a 'Shell' -A 'Test1=I got it!' -A 'Test2=Another action'"
    ),
    { description = "Debug: Send test notification" }
)
