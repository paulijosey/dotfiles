-- Apps to start at login and the workspace each opens on (display, workspace)
local startup_apps = {
    { cmd = "signal-desktop", class = "signal",                                on = { 1, 1 } },
    { cmd = "slack",          class = "slack",                                 on = { 1, 2 } },
    { cmd = "brave",          class = "brave-browser",                         on = { 2, 1 } },
    { cmd = "nextcloud",      class = "com.nextcloud.desktopclient.nextcloud", on = { 3, 1 } },
}

-- Global so that hyprctl eval can call it
function launch_startup_apps()
    local rules = {}
    for _, app in ipairs(startup_apps) do
        local id = (app.on[1] - 1) * 10 + app.on[2] -- numbering from displays.lua
        table.insert(rules, hl.window_rule({
            name = "startup-" .. app.class,
            match = { class = "^" .. app.class:gsub("%p", "\\%0") .. "$" },
            workspace = id .. " silent",
        }))
        hl.exec_cmd(app.cmd)
    end

    -- Windows opened later go to the focused monitor as usual
    hl.timer(function()
        for _, rule in ipairs(rules) do rule:set_enabled(false) end
    end, { timeout = 30000, type = "oneshot" })
end

hl.on("hyprland.start", function ()
    -- Finish the KWallet unlock started by the login screen, before apps ask for it
    hl.exec_cmd("/usr/lib/pam_kwallet_init")
    -- Wait for docked monitors and for ML4W's reload after setting the colours, which would cancel an hl.timer
    hl.exec_cmd("sleep 5 && hyprctl eval 'launch_startup_apps()'")
end)

-- Super+Space opens the app launcher
hl.unbind("SUPER + SPACE")
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("~/.config/ml4w/scripts/ml4w-launcher"), { description = "Open application launcher" })

-- Volume keys through pactl, which works with PipeWire
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ +5%"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pactl set-sink-volume @DEFAULT_SINK@ -5%"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("pactl set-source-mute @DEFAULT_SOURCE@ toggle"), { locked = true })

-- H/J/K/L navigation (replaces ML4W's toggle split, swap split and Hyprsunset keys)
hl.unbind("SUPER + J")
hl.unbind("SUPER + K")
hl.unbind("SUPER + SHIFT + H")

hl.bind("SUPER + SHIFT + H", hl.dsp.focus({ monitor = "l" }), { description = "Focus monitor to the left" })
hl.bind("SUPER + SHIFT + L", hl.dsp.focus({ monitor = "r" }), { description = "Focus monitor to the right" })
-- cycle_next skips hidden windows, so monocle needs its own layout command
local function cycle_window(next)
    local ws = hl.get_active_workspace()
    if ws and ws.tiled_layout == "monocle" then
        hl.dispatch(hl.dsp.layout(next and "cyclenext" or "cycleprev"))
    else
        hl.dispatch(hl.dsp.window.cycle_next({ next = next }))
    end
end
hl.bind("SUPER + J", function() cycle_window(true) end, { description = "Next window on this monitor" })
hl.bind("SUPER + K", function() cycle_window(false) end, { description = "Previous window on this monitor" })

-- Layouts apply to the visible workspace of the focused monitor, until the config reloads
local layouts = { "dwindle", "master", "scrolling", "monocle" }
local function cycle_layout(step)
    local ws = hl.get_active_workspace()
    if not ws then return end
    local current = 1
    for i, name in ipairs(layouts) do
        if name == ws.tiled_layout then current = i end
    end
    local layout = layouts[(current - 1 + step) % #layouts + 1]
    hl.workspace_rule({ workspace = tostring(ws.id), layout = layout })
    hl.exec_cmd("notify-send -t 1000 'Layout' '" .. layout .. "'")
end
hl.bind("SUPER + SHIFT + J", function() cycle_layout(1) end, { description = "Next layout on this monitor" })
hl.bind("SUPER + SHIFT + K", function() cycle_layout(-1) end, { description = "Previous layout on this monitor" })

-- Smaller gaps; the top stays at 16 so windows don't slide under the status bar
hl.config({ general = {
    gaps_in = 3,
    gaps_out = { top = 16, right = 6, bottom = 6, left = 6 },
} })

-- Super+Shift+Q opens the power menu (ML4W uses it to kill the active app)
hl.unbind("SUPER + SHIFT + Q")
hl.bind("SUPER + SHIFT + Q", hl.dsp.exec_cmd("ml4w-powermenu toggle"), { description = "Open power menu" })

-- Move the active window to the monitor on the left/right (replaces ML4W's width resize keys)
hl.unbind("SUPER + SHIFT + left")
hl.unbind("SUPER + SHIFT + right")
hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ monitor = "l" }), { description = "Move window to the left monitor" })
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ monitor = "r" }), { description = "Move window to the right monitor" })

-- Change the width of the active window
hl.bind("SUPER + ALT + H", hl.dsp.window.resize({ x = -100, y = 0, relative = true }), { repeating = true, description = "Reduce window width" })
hl.bind("SUPER + ALT + L", hl.dsp.window.resize({ x = 100, y = 0, relative = true }), { repeating = true, description = "Increase window width" })

-- Alt+J/K scroll whatever is under the mouse pointer, continuously while held.
-- Hyprland ends its own key repeat at every scroll event, so a timer repeats instead.
local scroll_timer
local function stop_scrolling()
    if scroll_timer then scroll_timer:set_enabled(false) end
    scroll_timer = nil
end
local function scroll(amount)
    hl.exec_cmd("wlrctl pointer scroll " .. amount .. " 0")
end
for key, direction in pairs({ J = 1, K = -1 }) do
    hl.bind("ALT + " .. key, function()
        stop_scrolling()
        -- Full-screen terminal programs ignore the wheel while Alt is down, so hide Alt from them
        local window = hl.get_active_window()
        if window and window.class == "kitty" then
            hl.dispatch(hl.dsp.send_key_state({ mods = "", key = "ALT_L", state = "up" }))
        end
        scroll(15 * direction)
        scroll_timer = hl.timer(function()
            scroll(5 * direction)
            scroll_timer:set_timeout(33)
        end, { timeout = 300, type = "repeat" })
    end, { description = direction == 1 and "Scroll down" or "Scroll up" })
    -- transparent: else it is skipped after a scroll event or when Alt is released first
    hl.bind(key, stop_scrolling, { release = true, ignore_mods = true, non_consuming = true, transparent = true })
end

-- Workspace numbering per display, its shortcuts, and restoring after a replug
require("displays")
