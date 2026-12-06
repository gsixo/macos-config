local nightStart = 22
local nightEnd = 7

local nightlight = "/opt/homebrew/bin/nightlight"


local function isNightTime()
    local hour = tonumber(os.date("%H"))
    return hour >= nightStart or hour < nightEnd
end


local function setNightShift(enabled)
    local status = hs.execute(nightlight .. " status")
    local current = status:match("on") ~= nil

    if current == enabled then
        return
    end

    if enabled then
        hs.execute(nightlight .. " on")
    else
        hs.execute(nightlight .. " off")
    end

    hs.notify.new({
        title = "Night Shift",
        informativeText = enabled and "🌙 Enabled" or "☀️ Disabled"
    }):send()
end


local function update()
    setNightShift(isNightTime())
end


update()

nightTimer = hs.timer.doEvery(60 * 60, update)