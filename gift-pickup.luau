-- A trip owns a single prompt and a single character. Never restore an old
-- position onto a respawned character or after travelling to another map.
return function(ctx)
    local pickup={enabled=false,busy=false,note="Off"}
    local ignored=setmetatable({},{__mode="k"})
    local target,owner,home,landing,arriveAt,held,releaseAt,confirmBy
    local function release()
        if held then pcall(ctx.release,held); held=nil end
    end
    function pickup.cancel(note)
        release()
        local origin,actor,at=home,owner,landing
        target,owner,home,landing,arriveAt,confirmBy=nil,nil,nil,nil,nil,nil
        pickup.busy=false
        pickup.note=note or "Off"
        if not origin then return end
        local current,pos=ctx.avatar()
        if current~=actor or not ctx.inWinter(pos) or ctx.distance(pos,at)>12 then return end
        local ok,restored=pcall(ctx.pivot,actor,origin)
        if not ok or not restored then pickup.note="Could not return to the starting spot" end
    end
    function pickup.enable(on)
        pickup.enabled=on
        pickup.cancel(if on then "Looking for selected gifts" else "Off")
    end
    local function defer(g,now,reason)
        ignored[g.key]=now+20
        pickup.cancel(reason)
    end
    function pickup.tick()
        if not pickup.enabled then return end
        local selected=ctx.selected()
        if not next(selected) then pickup.cancel("Select gift types first"); return end
        local actor,pos,frame=ctx.avatar()
        if not actor or (owner and actor~=owner) then pickup.cancel("Waiting for character"); return end
        if not ctx.inWinter(pos) then pickup.cancel("Go to Winter Wonderland"); return end
        local now=ctx.clock()
        if landing and ctx.distance(pos,landing)>12 then
            defer(target,now,"Position changed. Pickup cancelled.")
            return
        end
        local current,nearest,best,delayed
        for _,g in ipairs(ctx.gifts()) do
            if selected[g.kind] and ctx.inWinter(g.pos) then
                local distance=ctx.distance(pos,g.pos)
                if target and target.key==g.key and target.prompt==g.prompt and target.kind==g.kind then
                    current=g
                elseif not target and distance<=ctx.range() then
                    if (ignored[g.key] or 0)>now then delayed=true
                    elseif g.enabled and (not best or distance<best) then
                        nearest,best=g,distance
                    end
                end
            end
        end
        if target and not current then
            pickup.cancel(if home then "Returning to starting spot" else "Checking for more gifts")
            return
        end
        if confirmBy then
            if held and now>=releaseAt then release() end
            if now>=confirmBy then defer(current,now,"Pickup unconfirmed. Check bag space or daily limit.") end
            return
        end
        local g=current or nearest
        if not g then
            pickup.note=if delayed then "Waiting to retry selected gifts" else "Waiting for selected gifts"
            return
        end
        local distance=ctx.distance(pos,g.pos)
        if not target then
            local spot
            if distance>g.radius*0.95 then
                spot=ctx.landing(actor,g)
                if not spot or not ctx.inWinter(spot.Position) or ctx.distance(spot.Position,g.pos)>g.radius*0.95 then
                    defer(g,now,"No clear landing beside "..g.kind.." Present")
                    return
                end
            end
            ctx.takeWalk()
            pickup.busy,owner,target=true,actor,table.clone(g)
            if spot then
                home,landing,arriveAt=frame,spot.Position,now+0.2
                pickup.note="Teleporting to "..g.kind.." Present"
                if not ctx.pivot(actor,spot) then defer(g,now,"Teleport unavailable") end
                return
            end
        end
        -- Only interact with the original prompt after arriving in its normal range.
        if arriveAt and now<arriveAt then return end
        if not g.enabled or distance>g.radius then
            if not arriveAt or now>=arriveAt+1 then defer(g,now,"Pickup prompt unavailable") end
            return
        end
        pickup.note="Picking up "..g.kind.." Present"
        local duration=math.max(g.duration+0.08,0.12)
        held,releaseAt,confirmBy=g.prompt,now+duration,now+duration+2.5
        ctx.press(g.prompt)
    end
    return pickup
end
