local event = hs.eventtap.event
local cornerFraction = 0.18
local touchMaxAgeSeconds = 0.15
local lastTouch
local firstClickCorner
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
    local corner
    if touch and hs.timer.absoluteTime() / 1e9 - touch.timestamp <= touchMaxAgeSeconds then
        local position = touch.normalizedPosition
        if position.x >= 1 - cornerFraction and position.y >= 1 - cornerFraction then
            corner = "topRight"
        elseif position.x <= cornerFraction and position.y <= cornerFraction then
            corner = "bottomLeft"
        end
    end

    local clickCount = input:getProperty(event.properties.mouseEventClickState)
    local doubleClickCorner = clickCount == 2 and firstClickCorner == corner and corner
    firstClickCorner = clickCount == 1 and corner or nil

    if doubleClickCorner == "topRight" then
        hs.urlevent.openURL("trex://capture")
    elseif doubleClickCorner == "bottomLeft" and not captureTask then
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
