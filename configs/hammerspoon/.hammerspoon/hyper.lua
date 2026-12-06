local hyper = {"ctrl", "alt", "shift", "cmd"}

local function bindApp(key, app)
    hs.hotkey.bind(hyper, key, function()
        hs.application.launchOrFocus(app)
    end)
end

bindApp("Z", "Zed")
bindApp("B", "Brave Browser")
bindApp("F", "Finder")
bindApp("O", "Obsidian")
