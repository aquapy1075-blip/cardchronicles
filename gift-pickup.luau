-- Only the current detour owns movement. Re-read the selected types and live
-- prompts before each step, including after a yielding path computation.
return function(ctx)
    local pickup={enabled=false,busy=false,note="Off"}
    local ignored=setmetatable({},{__mode="k"})
    local target, owner, anchor, route, held, releaseAt, confirmBy
    local function release()
        if held then pcall(ctx.release,held); held=nil end
    end
    local function clearGoal()
        release()
        if route and owner then ctx.stop(owner) end
        target,route,confirmBy=nil,nil,nil
    end
    function pickup.cancel(note)
        clearGoal()
        owner,anchor=nil,nil
        pickup.busy=false
        pickup.note=note or "Off"
    end
    function pickup.enable(on)
        pickup.enabled=on
        pickup.cancel(if on then "Looking for selected gifts" else "Off")
    end
    local function walk(pos,goal,now)
        if not route or ctx.distance(goal,route.goal)>4 then
            route={goal=goal,started=now,progress=pos,last=now,failures=0}
        end
        local r=route
        if ctx.distance(pos,r.progress)>2 then
            r.progress,r.last=pos,now
        elseif now-r.last>1.8 then
            r.failures+=1
            r.points,r.last=nil,now
        end
        if r.failures>=3 or now-r.started>45 then return false end
        if not r.points then
            local ok,points=pcall(ctx.path,pos,goal)
            if route~=r then return true end
            r.points=if ok and points then points else {}
            r.index,r.nextMove=1,0
            return true
        end
        local point=r.points[r.index]
        local jump=false
        while point and ctx.atWaypoint(pos,point.Position) do
            jump=jump or point.jump
            r.index+=1
            r.nextMove=0
            point=r.points[r.index]
        end
        if now>=r.nextMove then
            ctx.move(owner,if point then point.Position else goal,
                jump or (point and point.jump) or (r.failures>0 and r.nextMove==0))
            r.nextMove=now+0.5
        end
        return true
    end
    function pickup.tick()
        if not pickup.enabled then return end
        local selected=ctx.selected()
        if not next(selected) then pickup.cancel("Select gift types first"); return end
        local actor,pos=ctx.avatar()
        if not actor or (owner and actor~=owner) then pickup.cancel("Waiting for character"); return end
        if not ctx.inWinter(pos) then pickup.cancel("Go to Winter Wonderland"); return end
        local now=ctx.clock()
        local current,nearest,best,delayed
        for _,g in ipairs(ctx.gifts()) do
            if selected[g.kind] and ctx.inWinter(g.pos) then
                local distance=ctx.distance(pos,g.pos)
                if distance<=ctx.range() then
                    if target and target.key==g.key and target.prompt==g.prompt and target.kind==g.kind then
                        current=g
                    end
                    if (ignored[g.key] or 0)>now then delayed=true
                    elseif g.enabled and (not best or distance<best) then
                        nearest,best=g,distance
                    end
                end
            end
        end
        if target and not current then clearGoal() end
        if current and confirmBy then
            if held and now>=releaseAt then release() end
            if now<confirmBy then return end
            ignored[current.key]=now+20
            clearGoal()
            pickup.note="Pickup unconfirmed. Check bag space or daily limit."
            return
        end
        if current and not current.enabled then clearGoal(); current=nil end
        local g=current or nearest
        if not g then
            if anchor and ctx.returnToFactory() and ctx.distance(pos,anchor)>6 then
                pickup.note="Returning to the factory"
                if not walk(pos,anchor,now) then pickup.cancel("Return path blocked") end
                return
            end
            pickup.cancel(if delayed then "Retrying later. Check path, bag or daily limit." else "Waiting for selected gifts")
            return
        end
        if not pickup.busy then
            ctx.takeWalk()
            pickup.busy,owner=true,actor
            if ctx.returnToFactory() and ctx.nearFactory(pos) then anchor=pos end
        end
        if not target then clearGoal() end
        target=g
        local distance=ctx.distance(pos,g.pos)
        if distance>math.min(7,g.radius*0.85) then
            pickup.note=string.format("Walking to %s Present (%d studs)",g.kind,math.ceil(distance))
            if not walk(pos,g.pos,now) then
                ignored[g.key]=now+25
                clearGoal()
                pickup.note="Path blocked. Trying other gifts."
            end
            return
        end
        if route then ctx.stop(owner); route=nil end
        pickup.note="Picking up "..g.kind.." Present"
        local duration=math.max(g.duration+0.08,0.12)
        held,releaseAt,confirmBy=g.prompt,now+duration,now+duration+2.5
        ctx.press(g.prompt)
    end
    return pickup
end
