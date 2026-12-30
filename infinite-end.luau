-- Both the automatic and confirmed manual paths must still refer to the same battle.
return function(ctx)
    local nextTry = {}
    local function current(slot, state, id)
        return ctx.alive() and type(state) == "table" and id ~= nil and state.fightId == id
            and state.isInfiniteMode == true and not state.endRequested
            and ctx.read()[slot] == state and ctx.active(slot)
    end
    local function request(slot, state, id, reason)
        if not current(slot, state, id) then return false, "Battle changed or already ending." end
        if (nextTry[slot] or 0) > os.clock() then return false, "Please wait before trying again." end
        nextTry[slot] = os.clock() + 10
        state.endRequested = true
        local sent = pcall(ctx.send, slot)
        if not sent then
            state.endRequested = false
            return false, "End request failed. Check the battle before retrying."
        end
        -- A UI cleanup error must not trigger another end request.
        if ctx.ended then pcall(ctx.ended,slot,state,reason or "Manual end") end
        pcall(function()
            if ctx.alive() and ctx.read()[slot] == state and state.fightId == id then
                ctx.cancel(slot)
                if ctx.read()[slot] == state and state.fightId == id then ctx.close(slot) end
            end
        end)
        return true, "End requested: slot " .. slot .. ", floor " .. tostring(state.floor or "?")
    end
    local function prompt()
        local states = ctx.read()
        local buttons, lines = {}, {}
        for slot = 1, 2 do
            local state = states[slot]
            local id = type(state) == "table" and state.fightId
            if id and current(slot, state, id) then
                local chosen = slot
                table.insert(lines, "Slot " .. chosen .. " | Floor " .. tostring(state.floor or "?"))
                table.insert(buttons, {Title = "End slot " .. chosen, Callback = function()
                    if not ctx.alive() then return end
                    local _, message = request(chosen, state, id)
                    ctx.notify(message)
                end})
            end
        end
        if #buttons == 0 then ctx.notify("No active Infinite battle to end."); return end
        table.insert(buttons, {Title = "Cancel", Callback = function() end})
        ctx.dialog({Title = "End Infinite?", Content = table.concat(lines, "\n")
            .. "\nEnd the selected run now, regardless of weather or minimum floor?", Buttons = buttons})
    end
    return request, prompt
end
