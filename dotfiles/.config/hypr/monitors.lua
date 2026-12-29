-- Monitor layout. nwg-displays overwrites this file with the real monitor descriptions,
-- which include serial numbers: don't commit its version.
local env = require("env")

hl.monitor({
    output = "eDP-1",
    mode = "1920x1200@60.0",
    position = "0x240",
    scale = 1,
    vrr = 0
})
for display, position in pairs({ DISPLAY_2 = "1920x0", DISPLAY_3 = "4480x0" }) do
    if env[display] then
        hl.monitor({
            output = "desc:" .. env[display],
            mode = "2560x1440@120.0",
            position = position,
            scale = 1,
            vrr = 0
        })
    end
end
