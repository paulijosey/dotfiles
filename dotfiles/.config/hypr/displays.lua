-- Workspaces per display: display D owns IDs (D-1)*10+1 to (D-1)*10+10, shown as "D-1" to "D-10".
-- The ID says where a workspace belongs, so it can return there after a replug.

-- Known displays, left to right, from .env; others get the lowest free number
local env = require("env")
local known = {}
while env["DISPLAY_" .. #known + 1] do table.insert(known, env["DISPLAY_" .. #known + 1]) end

local number_of = {} -- monitor name -> display number
local shown = {}     -- display number -> workspace ID last visible there
local solo           -- workspace ID -> plain number, only while a single display is connected

local function display_of(id) return (id - 1) // 10 + 1 end

local function number_displays()
    local mons, used = hl.get_monitors(), {}
    table.sort(mons, function(a, b) return a.position.x < b.position.x end)
    number_of = {}
    for _, m in ipairs(mons) do
        for d, description in ipairs(known) do
            if m.description == description and not used[d] then
                number_of[m.name], used[d] = d, true
            end
        end
    end
    for _, m in ipairs(mons) do
        if not number_of[m.name] then
            local d = 1
            while used[d] do d = d + 1 end
            number_of[m.name], used[d] = d, true
        end
    end
    return mons
end

local function home_of(id)
    for name, d in pairs(number_of) do
        if d == display_of(id) then return name end
    end
end

-- With a single display, workspaces are just numbered 1, 2, 3...: its own keep their number and
-- those of unplugged displays fill the free ones
local function number_solo()
    local mons = hl.get_monitors()
    if #mons ~= 1 then solo = nil return end
    local d, old, used, ids = number_of[mons[1].name] or 1, solo or {}, {}, {}
    solo = {}
    for _, ws in ipairs(hl.get_workspaces()) do
        if ws.id and ws.id > 0 then table.insert(ids, ws.id) end
    end
    table.sort(ids)
    local function take(id, n) solo[id], used[n] = n, true end
    for _, id in ipairs(ids) do
        if display_of(id) == d then take(id, (id - 1) % 10 + 1) end
    end
    for _, id in ipairs(ids) do
        if not solo[id] and old[id] and not used[old[id]] then take(id, old[id]) end
    end
    local n = 1
    for _, id in ipairs(ids) do
        if not solo[id] then
            while used[n] do n = n + 1 end
            take(id, n)
        end
    end
end

local function label_all()
    number_solo()
    for _, ws in ipairs(hl.get_workspaces()) do
        if ws.id and ws.id > 0 then
            local name = solo and tostring(solo[ws.id]) or (display_of(ws.id) .. "-" .. (ws.id - 1) % 10 + 1)
            if ws.name ~= name then hl.dispatch(hl.dsp.workspace.rename({ workspace = ws.id, name = name })) end
        end
    end
end

local function remember(ws)
    if ws and ws.id and ws.id > 0 and ws.monitor and number_of[ws.monitor.name] == display_of(ws.id) then
        shown[display_of(ws.id)] = ws.id
    end
end

-- Make sure a monitor shows one of its own workspaces
local function show_own(mon)
    local active = hl.get_monitor(mon.name).active_workspace
    if active and active.id then
        local home = home_of(active.id)
        if home == mon.name or (not home and active.windows > 0) then return end
    end
    local d = number_of[mon.name]
    local existing, lowest = {}, nil
    for _, ws in ipairs(hl.get_workspaces()) do
        if ws.id and ws.id > 0 and display_of(ws.id) == d then
            existing[ws.id] = true
            lowest = math.min(lowest or ws.id, ws.id)
        end
    end
    local target = existing[shown[d]] and shown[d] or lowest or (d - 1) * 10 + 1
    if existing[target] then hl.dispatch(hl.dsp.workspace.move({ workspace = target, monitor = mon.name })) end
    hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
    hl.dispatch(hl.dsp.focus({ workspace = target }))
end

local function arrange()
    local mons = number_displays()
    if #mons == 0 then return end
    local focused = hl.get_active_monitor()
    focused = focused and focused.name

    for _, m in ipairs(mons) do show_own(m) end
    for _, ws in ipairs(hl.get_workspaces()) do
        local home = ws.id and ws.id > 0 and home_of(ws.id)
        if home and ws.monitor and ws.monitor.name ~= home then
            hl.dispatch(hl.dsp.workspace.move({ workspace = ws.id, monitor = home }))
        end
    end
    for _, m in ipairs(mons) do show_own(m) end

    if focused then hl.dispatch(hl.dsp.focus({ monitor = focused })) end
    label_all()
    for _, m in ipairs(hl.get_monitors()) do remember(m.active_workspace) end
    hl.exec_cmd("~/.config/hypr/scripts/restore-wallpaper.sh")
end

-- Docks connect monitors one by one, so wait until things settle
local pending
local function arrange_soon()
    if pending then pending:set_enabled(false) end
    pending = hl.timer(arrange, { timeout = 800, type = "oneshot" })
end

hl.on("hyprland.start", arrange_soon)
hl.on("config.reloaded", arrange_soon)
hl.on("monitor.added", arrange_soon)
hl.on("monitor.removed", arrange_soon)
hl.on("workspace.created", function(ws)
    label_all()
    -- Hyprland creates workspaces on the focused monitor, which may not be their own
    local home = ws and ws.id and ws.id > 0 and home_of(ws.id)
    if home and ws.monitor and ws.monitor.name ~= home then arrange_soon() end
end)
hl.on("workspace.active", remember)

-- Nth workspace of the focused display
local function nth(n)
    number_solo()
    for id, number in pairs(solo or {}) do
        if number == n then return id end
    end
    return ((number_of[hl.get_active_monitor().name] or 1) - 1) * 10 + n
end

-- Previous/next workspace on the focused display, including one empty one at the end
local function neighbour(step)
    local mon, active = hl.get_active_monitor(), hl.get_active_workspace()
    number_solo()
    if solo then
        local last, target = 0, active and solo[active.id] and solo[active.id] + step
        for _, number in pairs(solo) do last = math.max(last, number) end
        if not target or target < 1 or target > math.max(last, math.min(last + 1, 10)) then return end
        return nth(target)
    end
    local d, last, ids = number_of[mon.name] or 1, 0, {}
    for _, ws in ipairs(hl.get_workspaces()) do
        if ws.id and ws.id > 0 and ws.monitor and ws.monitor.name == mon.name then
            if display_of(ws.id) == d then
                last = math.max(last, (ws.id - 1) % 10 + 1)
            else
                table.insert(ids, ws.id) -- parked here while its own display is unplugged
            end
        end
    end
    for n = 1, math.min(last + 1, 10) do table.insert(ids, (d - 1) * 10 + n) end
    table.sort(ids)
    for i, id in ipairs(ids) do
        if active and id == active.id then return ids[i + step] end
    end
end

local function go(id) if id then hl.dispatch(hl.dsp.focus({ workspace = id })) end end
local function send(id) if id then hl.dispatch(hl.dsp.window.move({ workspace = id })) end end

for n = 1, 10 do
    local key = n % 10
    hl.unbind("SUPER + " .. key)
    hl.unbind("SUPER + SHIFT + " .. key)
    hl.bind("SUPER + " .. key, function() go(nth(n)) end, { description = "Focus workspace " .. n .. " on this display" })
    hl.bind("SUPER + SHIFT + " .. key, function() send(nth(n)) end, { description = "Move window to workspace " .. n .. " on this display" })
end

hl.unbind("SUPER + CTRL + L") -- ML4W's lock key
for key, step in pairs({ H = -1, L = 1, left = -1, right = 1 }) do
    local where = step < 0 and "previous" or "next"
    local focus_keys = (key == "H" or key == "L") and "SUPER + " or "SUPER + CTRL + "
    hl.bind(focus_keys .. key, function() go(neighbour(step)) end, { description = "Go to " .. where .. " workspace on this display" })
    if focus_keys == "SUPER + " then
        hl.bind("SUPER + CTRL + " .. key, function() send(neighbour(step)) end, { description = "Move window to " .. where .. " workspace on this display" })
    end
end
