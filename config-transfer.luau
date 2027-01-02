local T = {}
local file = "CardChronicles/MultiBoss/transfer.json"
local function included(id, manager)
    return type(id) == "string" and (id == "MenuKeybind" or id:sub(1,2) == "CC")
        and not id:find("Webhook", 1, true) and not id:find("Potential", 1, true)
        and not manager.Ignore[id] and manager.Options[id] ~= nil
end

function T.export(manager)
    local objects = {}
    for id, option in pairs(manager.Options) do
        local parser = manager.Parser[option.Type]
        if included(id, manager) and parser then
            table.insert(objects, parser.Save(id, option))
        end
    end
    table.sort(objects, function(a,b) return a.idx < b.idx end)
    return {format = "CC-config-1", objects = objects}
end

local function valid(item, option)
    if item.type ~= option.Type then return false end
    local v = item.value
    if item.type == "Toggle" then return type(v) == "boolean" end
    if item.type == "Slider" then
        local n = tonumber(v)
        return n and n == n and math.abs(n) < math.huge
            and (not option.Min or n >= option.Min) and (not option.Max or n <= option.Max)
    end
    if item.type == "Input" then
        return type(item.text) == "string" and #item.text <= 12 and item.text:match("^%d+$") ~= nil
    end
    if item.type == "Keybind" then
        return item.mode == option.Mode and type(item.key) == "string" and #item.key <= 50
            and item.key:match("^[%w]+$") ~= nil
    end
    if item.type ~= "Dropdown" then return false end
    if not option.Multi then return type(v) == "string" and table.find(option.Values, v) ~= nil end
    if type(v) ~= "table" then return false end
    for key, on in pairs(v) do
        if type(on) ~= "boolean" or not table.find(option.Values, key) then return false end
    end
    return true
end

function T.prepare(data, manager)
    assert(type(data) == "table" and (data.format == nil or data.format == "CC-config-1")
        and type(data.objects) == "table" and #data.objects <= 512, "Invalid config")
    local objects, seen = {}, {}
    for _, item in ipairs(data.objects) do
        assert(type(item) == "table" and type(item.idx) == "string", "Invalid config entry")
        local id = item.idx
        if included(id, manager) then
            assert(not seen[id] and valid(item, manager.Options[id]), "Invalid setting: " .. id)
            seen[id] = item
            table.insert(objects, item)
        end
    end
    assert(#objects > 0, "No compatible settings")
    local function flag(id)
        if not seen[id] then return "unchanged" end
        return if seen[id].value then "ON" else "OFF"
    end
    return objects, string.format("Apply %d settings?\nAuto Boss: %s | Event Boss: %s\nGift pickup: %s | Dungeon: %s | Tournament: %s\nDaily protection: %s | Boss tickets: %s\nAuto end Infinite: %s | Expedition: %s\nWeather potions: %s | Max per run: %s",
        #objects, flag("CCMultiEnabled"), flag("CCAutoEventBoss"), flag("CCAutoGiftPickup"), flag("CCAutoDungeon"), flag("CCAutoTournament"), flag("CCDungeonProtectDaily"),
        flag("CCAutoBossTickets"), flag("CCInfiniteAutoEnd"), flag("CCAutoExpedition"),flag("CCInfiniteAutoRoll"),
        if seen.CCInfiniteRollMax then seen.CCInfiniteRollMax.text else "unchanged")
end

function T.apply(manager, objects)
    local backed = manager:Save("__before_import")
    assert(backed, "Backup failed. No changes applied.")
    local ok, saved = pcall(function()
        assert(manager:ApplyObjects(objects))
        return manager:Save("__autosave")
    end)
    if not ok or not saved then
        local success, restored = pcall(manager.Load, manager, "__before_import")
        if success and restored then error("Import failed. Previous settings restored.", 0) end
        error("Import failed. Load __before_import to recover.", 0)
    end
end

function T.install(tab, window, manager, http, alive)
    tab:AddSection("Config transfer")
    local status = tab:AddParagraph({Title = "Share settings", Content = "Export excludes webhook credentials and history. File: " .. file})
    local function report(callback)
        if not alive() then return end
        setthreadidentity(8)
        local ok, message = pcall(callback)
        if alive() then status:SetDesc(if ok then message else "Error: " .. tostring(message):sub(1,160)) end
    end
    tab:AddButton({Title = "Export config", Description = "Copy JSON and replace transfer.json.", Callback = function()
        report(function()
            local body = http:JSONEncode(T.export(manager))
            local copied = type(setclipboard) == "function" and pcall(setclipboard, body)
            local written = pcall(writefile, file, body)
            assert(copied or written, "Clipboard and file export unavailable")
            return (if copied then "Copied JSON. " else "Clipboard unavailable. ")
                .. (if written then "Saved " .. file else "File save failed.")
        end)
    end})
    local input = tab:AddInput("TransferJSON", {Title = "Config JSON", Default = "", Placeholder = "Paste exported JSON here", Finished = false})
    local function preview(fromFile)
        report(function()
            if fromFile then assert(isfile(file), "No file at " .. file) end
            local body = if fromFile then readfile(file) else input.Value
            assert(type(body) == "string" and #body > 0 and #body <= 65536, "Expected 1 to 65536 bytes of JSON")
            local ok, data = pcall(http.JSONDecode, http, body)
            assert(ok, "Invalid JSON. Paste the entire export.")
            local objects, summary = T.prepare(data, manager)
            window:Dialog({Title = "Import config?", Content = summary, Buttons = {
                {Title = "Import", Callback = function()
                    report(function()
                        T.apply(manager, objects)
                        if not fromFile then input:SetValue("") end
                        return "Imported and saved. Previous settings: __before_import."
                    end)
                end},
                {Title = "Cancel", Callback = function()
                    if alive() then status:SetDesc("Import cancelled.") end
                end},
            }})
            return "Review settings before applying."
        end)
    end
    tab:AddButton({Title = "Import from text", Callback = function() preview(false) end})
    tab:AddButton({Title = "Import from file", Description = file, Callback = function() preview(true) end})
end
return T
