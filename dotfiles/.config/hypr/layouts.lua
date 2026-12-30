-- Display layouts from displays.json (see displays.example.json). A display's place in the list is its number.
-- The layout with the most connected displays is used.
local layouts = {} -- { name, displays = { { description, mode, position, scale, rotation, off, mirror }, ... } }

local fields = [[to_entries[] | .key as $name | .value.displays | to_entries[] |
    [$name, .value.description, .value.mode // "preferred", .value.position // "auto", .value.scale // 1,
     .value.rotation // 0, .value.off // false, .value.mirror // ""] | @tsv]]
local jq = io.popen("jq -r '" .. fields .. "' ~/.config/hypr/displays.json")
for line in jq:lines() do
    local name, description, mode, position, scale, rotation, off, mirror =
        line:match("^(.-)\t(.-)\t(.-)\t(.-)\t(.-)\t(.-)\t(.-)\t(.-)$")
    if not layouts[#layouts] or layouts[#layouts].name ~= name then
        table.insert(layouts, { name = name, displays = {} })
    end
    table.insert(layouts[#layouts].displays, {
        description = description, mode = mode, position = position, scale = tonumber(scale),
        rotation = tonumber(rotation), off = off == "true", mirror = mirror
    })
end
jq:close()

local current, current_lit
local previewing = false -- until the next reload

-- Without another lit display, those marked "off" stay on: unplugging the others must not leave a dark laptop
local function apply(displays, lit)
    for _, display in ipairs(displays) do
        hl.monitor({
            output = "desc:" .. display.description,
            disabled = display.off and lit,
            mode = display.mode,
            position = display.position,
            scale = display.scale,
            transform = display.rotation // 90,
            -- Without "none" an earlier mirror stays. While its source is unplugged, a mirror is a normal display.
            mirror = display.mirror ~= "" and "desc:" .. display.mirror or "none",
            vrr = 0
        })
    end
end

-- Whether a connected display is on in this layout; displays it doesn't list are always on
local function is_lit(displays, connected)
    local off = {}
    for _, display in ipairs(displays) do off[display.description] = display.off end
    for description in pairs(connected) do
        if not off[description] then return true end
    end
    return false
end

local function connected_displays()
    local connected = {}
    for _, m in ipairs(hl.get_monitors({ all = true })) do
        if m.name ~= "FALLBACK" then connected[m.description] = true end
    end
    return connected
end

-- No monitors are known yet when Hyprland starts, so set up every layout until select() can tell
for _, layout in ipairs(layouts) do apply(layout.displays, false) end

local M = {}

-- Switch to the layout that fits the connected monitors; returns monitor description -> display number
function M.select()
    local connected, best, most = connected_displays(), nil, 0
    for _, layout in ipairs(layouts) do
        local count = 0
        for _, display in ipairs(layout.displays) do
            if connected[display.description] then count = count + 1 end
        end
        local better = count > most
        if count == most and count > 0 then
            -- On a tie the layout with fewer missing displays fits better. If that is equal too,
            -- such as for the laptop alone, stay with the current one.
            better = #layout.displays < #best.displays or #layout.displays == #best.displays and layout == current
        end
        if better then best, most = layout, count end
    end
    if best and not previewing then
        local lit = is_lit(best.displays, connected)
        if best ~= current or lit ~= current_lit then
            current, current_lit = best, lit
            apply(best.displays, lit)
        end
    end

    local numbers = {}
    for number, display in ipairs(best and best.displays or {}) do numbers[display.description] = number end
    return numbers
end

-- Show an arrangement without saving it, for the Displays window. `hyprctl reload` goes back.
function M.preview(displays)
    previewing = true
    apply(displays, is_lit(displays, connected_displays()))
end

return M
