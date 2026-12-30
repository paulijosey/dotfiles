-- Display layouts from displays.json (see displays.example.json). A display's place in the list is its number.
-- The layout with the most connected displays is used.
local layouts = {} -- { name, displays = { { description, mode, position, scale }, ... } }

local fields = [[to_entries[] | .key as $name | .value.displays | to_entries[] |
    [$name, .value.description, .value.mode // "preferred", .value.position // "auto", .value.scale // 1] | @tsv]]
local jq = io.popen("jq -r '" .. fields .. "' ~/.config/hypr/displays.json")
for line in jq:lines() do
    local name, description, mode, position, scale = line:match("^(.-)\t(.-)\t(.-)\t(.-)\t(.-)$")
    if not layouts[#layouts] or layouts[#layouts].name ~= name then
        table.insert(layouts, { name = name, displays = {} })
    end
    table.insert(layouts[#layouts].displays,
        { description = description, mode = mode, position = position, scale = tonumber(scale) })
end
jq:close()

local current

local function apply(layout)
    for _, display in ipairs(layout.displays) do
        hl.monitor({
            output = "desc:" .. display.description,
            mode = display.mode,
            position = display.position,
            scale = display.scale,
            vrr = 0
        })
    end
end

-- No monitors are known yet when Hyprland starts, so set up every layout until select() can tell
for _, layout in ipairs(layouts) do apply(layout) end

local M = {}

-- Switch to the layout that fits the connected monitors; returns monitor description -> display number
function M.select()
    local connected, best, most = {}, nil, 0
    for _, m in ipairs(hl.get_monitors()) do connected[m.description] = true end
    for _, layout in ipairs(layouts) do
        local count = 0
        for _, display in ipairs(layout.displays) do
            if connected[display.description] then count = count + 1 end
        end
        -- On a tie, such as the laptop alone, stay with the current layout
        if count > most or count == most and count > 0 and layout == current then best, most = layout, count end
    end
    if best and best ~= current then
        current = best
        apply(best)
    end

    local numbers = {}
    for number, display in ipairs(best and best.displays or {}) do numbers[display.description] = number end
    return numbers
end

return M
