-- Observe terminal events before the renderer clears the slot. A win
-- transitions to a new fightId and is still part of the same Infinite run.
return function(ctx)
    local renderer=ctx.renderer
    local rows={}
    local ok,prior=pcall(ctx.load)
    if ok and type(prior)=="table" then
        for _,r in ipairs(prior) do
            if type(r)=="table" and type(r.floor)=="number" and type(r.started)=="number"
                and type(r.ended)=="number" and type(r.reason)=="string" and #rows<20 then
                table.insert(rows,r)
            end
        end
    end
    local expanded=false
    local saved=ok
    local function render()
        local lines={}
        for i=1,math.min(#rows,if expanded then 20 else 5) do
            local r=rows[i]
            local secs=math.max(0,math.floor(r.ended-r.started))
            local time=os.date("!%d %b %H:%M:%S",math.floor(r.ended)+7*3600)
            local elapsed=("%02d:%02d:%02d"):format(math.floor(secs/3600),math.floor(secs/60)%60,secs%60)
            if (r.first or 1)>1 then elapsed..=" tracked from floor "..r.first end
            table.insert(lines,("%s • %s • Floor %d\n%s • %s • %d pots reserved"):format(
                time,r.reason,r.floor,elapsed,ctx.label(r.weather),r.pots or 0))
        end
        if #rows==0 then table.insert(lines,"No completed Infinite runs recorded yet.") end
        if not saved then table.insert(lines,"History file unavailable • session only") end
        ctx.render(table.concat(lines,"\n"))
    end
    local function record(row)
        table.insert(rows,1,row)
        if #rows>20 then table.remove(rows) end
        ctx.defer(function()
            if ok then saved=pcall(ctx.save,rows) end
            if ctx.alive() then render() end
        end)
    end
    local function capture(slot,event,closing)
        if not ctx.alive() then return end
        local state=ctx.read()[slot]
        if not state or not state.fightId then return end
        if event and event.fightId and event.fightId~=state.fightId then return end
        -- Share the pre-close snapshot without wrapping the renderer twice.
        if not closing and state.fightType=="tournament" and event and event.winner=="p2"
            and ctx.results and ctx.results.defeat then
            ctx.results.defeat(state)
            return
        end
        if not state.isInfiniteMode then return end
        if state.endRequested then
            ctx.finish(slot,state,"Manual end")
        elseif not closing and event and event.winner and event.winner~="p1" then
            ctx.finish(slot,state,if event.winner=="p2" then "Loss" else "Ended")
        end
    end
    local onEnd,close=renderer.OnFightEnd,renderer.Close
    local function observedEnd(slot,event,...)
        pcall(capture,slot,event,false)
        return onEnd(slot,event,...)
    end
    local function observedClose(slot,...)
        pcall(capture,slot,nil,true)
        return close(slot,...)
    end
    table.insert(ctx.cleanup,function()
        if renderer.OnFightEnd==observedEnd then renderer.OnFightEnd=onEnd end
        if renderer.Close==observedClose then renderer.Close=close end
    end)
    renderer.OnFightEnd=observedEnd
    renderer.Close=observedClose
    render()
    return record,function() expanded=not expanded; render() end
end
