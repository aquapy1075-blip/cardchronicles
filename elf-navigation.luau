-- Approach the Elves from the open aisles on either side of the ribbon looms.
-- Only the current character and target may use a computed path.
return function(ctx)
    local nav,active={}
    local function close(route)
        if route.path then route.path.close(); route.path=nil end
    end
    function nav.reset()
        if active then close(active); active=nil end
    end
    local function distance(a,b)
        return math.sqrt((a.X-b.X)^2+(a.Z-b.Z)^2)
    end
    local function approaches(id,at,pos)
        local a,b
        if id=="mare" then
            a,b=ctx.offset(at,-10,-3),ctx.offset(at,10,-3)
        else
            local dx=if id=="elfking" then -6 else 6
            a,b=ctx.offset(at,dx,-12),ctx.offset(at,dx,12)
        end
        if distance(pos,b)<distance(pos,a) then a,b=b,a end
        return {a,b}
    end
    local function retry(route,pos)
        close(route)
        route.leaving=false
        route.actor:MoveTo(pos)
        route.attempt+=1
        route.retryAt=ctx.clock()+0.2
        return if route.attempt>4 then "blocked" else "rerouting"
    end
    function nav.step(actor,id,pos,at)
        local now=ctx.clock()
        if not active or active.actor~=actor or active.id~=id then
            nav.reset()
            active={actor=actor,id=id,started=now,goals=approaches(id,at,pos),attempt=1,retryAt=0}
        end
        local r=active
        if now-r.started>25 or r.attempt>4 then return "blocked" end
        if now<r.retryAt then return "rerouting" end
        -- The navmesh can snap the start onto the raised furnace platform.
        -- Leave the tubes along a checked, straight stretch of floor first.
        if not r.path and r.attempt==1 and not r.checkedExit then
            r.checkedExit=true
            local dz=pos.Z-ctx.furnace.Z
            if math.abs(pos.X-ctx.furnace.X)<=18 and dz>=1 and dz<16 then
                local exit=ctx.offset(pos,0,21-dz)
                if ctx.clear(pos,exit) then
                    r.leaving,r.index,r.lastIndex=true,1,0
                    r.path={points={{Position=exit}},close=function() end}
                end
            end
        end
        if not r.path then
            local goal=r.goals[1+(r.attempt-1)%2]
            r.index,r.blocked,r.lastIndex=1,false,0
            local attempt=r.attempt
            local path=ctx.plan(pos,goal,if attempt<=2 then 3 else 2.5,function(index)
                if active==r and attempt==r.attempt and index>=r.index then r.blocked=true end
            end)
            -- ComputeAsync yields. A gift, unload, or toggle can take movement away.
            if active~=r then
                if path then path.close() end
                return "cancelled"
            end
            r.path=path
            if not path then return retry(r,pos) end
            return "planned"
        end
        if r.blocked then return retry(r,pos) end
        local points=r.path.points
        local point=points[r.index]
        local jump=false
        while point and distance(pos,point.Position)<1.6 and math.abs(pos.Y-point.Position.Y)<5.5 do
            jump=jump or point.jump
            r.index+=1
            point=points[r.index]
        end
        if not point and r.leaving then
            r.leaving=false
            close(r)
            return "planned"
        end
        if not point then return retry(r,pos) end
        local d=distance(pos,point.Position)
        local newPoint=r.lastIndex~=r.index
        if newPoint or d<r.best-0.45 then
            r.best,r.progressAt=d,now
        elseif now-r.progressAt>=1.15 then
            return retry(r,pos)
        end
        if newPoint or now>=r.nextMove then
            if newPoint and (jump or point.jump) then actor.Jump=true end
            actor:MoveTo(point.Position)
            r.lastIndex,r.nextMove=r.index,now+0.65
        end
        return "walking"
    end
    return nav
end
