-- Keep the native dungeon open for state updates. Never close a battle or modal.
return function(gui, lighting, offscreen)
    local held = {}
    local watching
    local function release(key)
        local item = held[key]
        if not item then return end
        held[key] = nil
        item.signal:Disconnect()
        local obj = item.obj
        if obj.Parent and obj[item.prop] == item.hidden then obj[item.prop] = item.original end
    end
    local function mask(key, obj, prop, hidden)
        if held[key] and held[key].obj == obj then return end
        release(key)
        if not obj then return end
        local item = {obj=obj, prop=prop, hidden=hidden, original=obj[prop]}
        held[key] = item
        item.signal = obj:GetPropertyChangedSignal(prop):Connect(function()
            if held[key] == item and obj.Parent and obj[prop] ~= hidden then
                item.original = obj[prop]
                obj[prop] = hidden
            end
        end)
        obj[prop] = hidden
    end
    local function battle(screen)
        if screen and screen.Name=="FightRendererScreen3" and screen:IsA("ScreenGui") then
            mask("battle",screen,"Enabled",false)
        end
    end
    return function(hide)
        if not hide then
            if watching then watching:Disconnect(); watching=nil end
            for _,key in ipairs({"battle","panel","dim","blur","tip"}) do release(key) end
            return
        end
        if not watching then
            watching=gui.ChildAdded:Connect(function(screen)
                if watching then battle(screen) end
            end)
        end
        battle(gui:FindFirstChild("FightRendererScreen3"))
        local ui=gui:FindFirstChild("UI")
        local other=ui and ui:FindFirstChild("OtherUI")
        local panel=other and other:FindFirstChild("DungeonUI")
        -- IsOpen may read Visible, so move only the native frame out of view.
        mask("panel",panel,"Position",offscreen)
        local alone=panel and panel.Visible and ui.Enabled
        if alone then
            for _,frame in ipairs(other:GetChildren()) do
                if frame~=panel and frame:IsA("GuiObject") and frame.Visible then alone=false; break end
            end
        end
        if alone then
            local dim=gui:FindFirstChild("InventoryDimGui")
            mask("dim",dim and dim:FindFirstChild("InventoryDimOverlay"),"Visible",false)
            mask("blur",lighting:FindFirstChild("ScreenBlur"),"Enabled",false)
            mask("tip",gui:FindFirstChild("Phase1Tooltip"),"Enabled",false)
        else
            release("dim"); release("blur"); release("tip")
        end
    end
end
