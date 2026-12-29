-- Values from ~/.config/hypr/.env, which stays out of git (see .env.example)
local env = {}
local f = io.open(os.getenv("HOME") .. "/.config/hypr/.env", "r")
if f then
    for line in f:lines() do
        local key, value = line:match('^([%w_]+)="?(.-)"?%s*$')
        if key and value ~= "" then env[key] = value end
    end
    f:close()
end
return env
