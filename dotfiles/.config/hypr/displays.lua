-- Workspaces per display: display D owns IDs (D-1)*10+1 to (D-1)*10+10, shown as "D-1" to "D-10".
-- The ID says where a workspace belongs, so it can return there after a replug. The name only counts
-- connected displays: workspaces of unplugged ones take free numbers on the display they are on.

-- Displays are numbered by the layout in displays.json that fits the connected monitors;
-- others get the lowest free number, left to right
local layouts = require("layouts")

local number_of = {} -- monitor name -> display number
local shown = {}     -- display number -> workspace ID last visible there
local slot = {}      -- workspace ID -> number shown on the display it is on

local function display_of(id) return (id - 1) // 10 + 1 end

local function number_displays()
    local known = layouts.select()
    local mons, used = hl.get_monitors(), {}
    table.sort(mons, function(a, b) return a.position.x < b.position.x end)
    number_of = {}
    for _, m in ipairs(mons) do
        local d = known[m.description]
        if d and not used[d] then number_of[m.name], used[d] = d, true end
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

-- Workspaces on the given monitor: its own, and those parked there while their display is unplugged
local function workspaces_on(name)
    local ids = {}
    for _, ws in ipairs(hl.get_workspaces()) do
        if ws.id and ws.id > 0 and (home_of(ws.id) or ws.monitor and ws.monitor.name) == name then
            table.insert(ids, ws.id)
        end
    end
    table.sort(ids)
    return ids
end

-- A display's own workspaces keep their number, parked ones fill the free numbers
local function number_workspaces()
    local old = slot
    slot = {}
    for name, d in pairs(number_of) do
        local ids, used = workspaces_on(name), {}
        local function take(id, n) slot[id], used[n] = n, true end
        for _, id in ipairs(ids) do
            if display_of(id) == d then take(id, (id - 1) % 10 + 1) end
        end
        for _, id in ipairs(ids) do
            if not slot[id] and old[id] and not used[old[id]] then take(id, old[id]) end
        end
        local n = 1
        for _, id in ipairs(ids) do
            if not slot[id] then
                while used[n] do n = n + 1 end
                take(id, n)
            end
        end
    end
end

-- Position among the connected displays, or nothing if there is only one
local function prefix_of(name)
    local position, count = 1, 0
    for _, d in pairs(number_of) do
        count = count + 1
        if d < number_of[name] then position = position + 1 end
    end
    return count > 1 and position .. "-" or ""
end

local function label_all()
    number_workspaces()
    for _, ws in ipairs(hl.get_workspaces()) do
        if slot[ws.id] then
            local name = prefix_of(home_of(ws.id) or ws.monitor.name) .. slot[ws.id]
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

-- The Super+Tab overview looks up a monitor's first workspace by Hyprland's monitor ID, which depends on connection order
local function update_overview()
    local offsets = {}
    for _, m in ipairs(hl.get_monitors()) do
        for i = #offsets + 1, m.id + 1 do offsets[i] = offsets[i] or 0 end
        offsets[m.id + 1] = (number_of[m.name] - 1) * 10
    end
    hl.exec_cmd("~/.config/hypr/scripts/set-overview-map.sh '[" .. table.concat(offsets, ",") .. "]'")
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
    update_overview()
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
    local name = hl.get_active_monitor().name
    number_workspaces()
    for _, id in ipairs(workspaces_on(name)) do
        if slot[id] == n then return id end
    end
    return ((number_of[name] or 1) - 1) * 10 + n
end

-- Previous/next workspace on the focused display, including one empty one at the end
local function neighbour(step)
    local active, last = hl.get_active_workspace(), 0
    number_workspaces()
    for _, id in ipairs(workspaces_on(hl.get_active_monitor().name)) do last = math.max(last, slot[id]) end
    local target = active and slot[active.id] and slot[active.id] + step
    if target and target >= 1 and target <= math.max(last, math.min(last + 1, 10)) then return nth(target) end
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
