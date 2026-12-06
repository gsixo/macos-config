local event = hs.eventtap.event
local cornerFraction = 0.18
local touchMaxAgeSeconds = 0.15
local lastTouch
local firstClickWasInCorner = false
local captureTask
local screenshot = {}

screenshot.listener = hs.eventtap.new({event.types.gesture, event.types.leftMouseDown}, function(input)
    if input:getType() == event.types.gesture then
        local touches = input:getTouches()
        if touches and #touches > 0 then
            local touch = touches[1]
            lastTouch = #touches == 1 and touch.normalizedPosition and touch or nil
        end
        return false
    end

    local touch = lastTouch
    lastTouch = nil
    local inCorner = touch and hs.timer.absoluteTime() / 1e9 - touch.timestamp <= touchMaxAgeSeconds
        and touch.normalizedPosition.x <= cornerFraction and touch.normalizedPosition.y <= cornerFraction
    local clickCount = input:getProperty(event.properties.mouseEventClickState)
    local doubleClickInCorner = clickCount == 2 and firstClickWasInCorner and inCorner
    firstClickWasInCorner = clickCount == 1 and inCorner

    if doubleClickInCorner and not captureTask then
        captureTask = hs.task.new("/usr/sbin/screencapture", function()
            captureTask = nil
        end, {"-i", "-c"})
        if not captureTask:start() then
            captureTask = nil
        end
    end
    return false
end):start()

return screenshot
