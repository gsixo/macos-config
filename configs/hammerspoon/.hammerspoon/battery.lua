local threshold = 20
local triggered = false
local bluetoothWasEnabled = false

local function batteryWatcher()
    local percent = hs.battery.percentage()
    local charging = hs.battery.isCharging()

    if not charging and percent <= threshold and not triggered then
        triggered = true

        bluetoothWasEnabled =
            (hs.execute("/opt/homebrew/bin/blueutil --power"):gsub("%s+", "") == "1")

        -- Уменьшаем яркость до 30%
        hs.brightness.set(30)

        -- Включаем Low Power Mode
        hs.execute("/usr/bin/sudo /usr/bin/pmset -b lowpowermode 1")

        -- Выключаем Bluetooth, если он был включён
        if bluetoothWasEnabled then
            hs.execute("/opt/homebrew/bin/blueutil --power 0")
        end

        hs.notify.new({
            title = "🔋 Battery Guard",
            informativeText = string.format(
                "Battery at %.0f%%\nLow Power Mode enabled.",
                percent
            )
        }):send()

    elseif (charging or percent > threshold) and triggered then
        triggered = false

        -- Возвращаем Bluetooth только если он был включён
        if bluetoothWasEnabled then
            hs.execute("/opt/homebrew/bin/blueutil --power 1")
            bluetoothWasEnabled = false
        end

        -- Выключаем Low Power Mode
        hs.execute("/usr/bin/sudo /usr/bin/pmset -b lowpowermode 0")

        hs.notify.new({
            title = "🔌 Charging",
            informativeText = "Low Power Mode disabled."
        }):send()
    end
end

batteryWatcher()

watcher = hs.battery.watcher.new(batteryWatcher)
watcher:start()