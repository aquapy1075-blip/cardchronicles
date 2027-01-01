-- The board owns unlocks and daily resets. Never infer a win from a fight start.
return function(config, state, cooldown, now)
    assert(state.ok and type(state.done)=="table" and type(state.out)=="table"
        and type(state.back)=="table", "Board unavailable")
    local first, escaped, waiting, caught, left=nil,nil,false,0,0
    for _,entry in ipairs(config.Names) do
        local id=entry.id
        local done=state.done[id]
        local daily=done and table.find(state.out,id) and not state.back[id]
        if done then caught+=1 end
        if daily then left+=1 end
        if daily or (not done and config.PageOpen(entry.page,state.done)) then
            if (cooldown[id] or 0)>now then waiting=true
            elseif daily then escaped=escaped or entry
            else first=first or entry end
        end
    end
    return first or escaped, ("%d/%d caught | %d escaped"):format(caught,#config.Names,left),waiting
end
