-- Monitors and workspaces: 1-5 live on the main monitor, 6-10 on the second.
--
-- For an exact layout, make ~/.config/lsnd-local/hypr/monitors.lua return your
-- monitors, main first (names from `hyprctl monitors`):
--
--     return {
--         { output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 },
--         { output = "HDMI-A-1", mode = "preferred", position = "2560x0", scale = 1 },
--     }
--
-- Without that file monitors are detected, and the leftmost counts as main.

local rules = {}
local assigned

local function assign(main, second)
    local key = main .. "|" .. (second or "")
    if key == assigned then return end
    assigned = key

    for _, rule in ipairs(rules) do rule:set_enabled(false) end
    rules = {}
    local function bind(from, to, monitor)
        for ws = from, to do
            rules[#rules + 1] = hl.workspace_rule({ workspace = tostring(ws), monitor = monitor, default = ws == from })
        end
    end
    bind(1, 5, main)
    if second then bind(6, 10, second) end
end

local localFile = os.getenv("HOME") .. "/.config/lsnd-local/hypr/monitors.lua"
local exists = io.open(localFile)
if exists then
    exists:close()
    local declared = dofile(localFile)
    for _, spec in ipairs(declared) do hl.monitor(spec) end
    assign(declared[1].output, declared[2] and declared[2].output)
else
    local function detect()
        local monitors = hl.get_monitors() or {}
        if #monitors == 0 then return end -- none yet while the config first loads
        table.sort(monitors, function(a, b) return a.x < b.x end)
        assign(monitors[1].name, monitors[2] and monitors[2].name)
    end
    detect() -- on a config reload the monitors are already there
    hl.on("monitor.added", detect)
    hl.on("monitor.removed", detect)
end
