-- Infinite changes fightId every floor. Track a run by slot and floor progression.
return function(ctx)
    local runs={}
    local function number(value,min,max)
        local n=tonumber(value)
        if n and n>=min and n<=max and n%1==0 then return n end
    end
    local function selected(list,key)
        for name,on in pairs(list or {}) do
            if on and ctx.normalize(name)==key then return true end
        end
        return false
    end
    local function track(slot,state,now)
        local r=runs[slot]
        if not r then
            r=ctx.load(slot) or {used=0}
            runs[slot]=r
        end
        if not state then
            if not ctx.transition(slot) then r.missing=r.missing or now else r.missing=nil end
            return r
        end
        local floor=tonumber(state.floor)
        if not floor or floor<1 then return r end
        local changed=state.fightId~=r.id
        if changed and r.floor and (r.finished or floor<r.floor or
            (floor==r.floor and r.missing and now-r.missing>=4)) then
            r={used=0}
            runs[slot]=r
        end
        r.missing=nil
        if changed or floor~=r.floor then
            r.start=r.start or now
            r.first=r.first or floor
            r.floor,r.id=floor,state.fightId
            ctx.save(slot,r)
        end
        return r
    end
    local function finish(slot,state,reason)
        if not state or not state.isInfiniteMode or not state.fightId or not tonumber(state.floor) then return end
        local now=ctx.now()
        local r=track(slot,state,now)
        if r.finished or not r.start then return end
        r.finished=true
        r.pending=nil
        ctx.save(slot,r)
        ctx.record({slot=slot,started=r.start,ended=now,first=r.first,floor=r.floor,
            reason=reason,weather=ctx.weather(),pots=r.used})
    end
    local function update(opts,states)
        local now,key=ctx.now(),ctx.weather()
        local ends,eligible,lines={},{},{}
        local start=number(opts.start,1,1e12)
        local batch=number(opts.batch,1,1e12)
        local max=number(opts.max,1,1e12)
        local rolling=opts.roll
        local matched=false
        local waiting
        local balance
        if rolling then balance=ctx.stock() end
        for slot=1,2 do
            local state=states[slot]
            if state and not state.isInfiniteMode then state=nil end
            local r=track(slot,state,now)
            if r.pending and rolling then
                local p=r.pending
                local charged=balance and balance<=p.before-p.amount
                local synced=key~=p.key or ctx.weatherAt()>=p.sent
                if charged and now-p.sent>=2 and (synced or now-p.sent>=6) then
                    r.pending=nil
                    ctx.save(slot,r)
                elseif state or now-p.sent<12 then
                    waiting=if now-p.sent>=12 then "No inventory confirmation • rolling paused"
                        else "Waiting for inventory and weather"
                end
            end
            if not state or not state.fightId or state.endRequested or r.finished then continue end
            local floor=tonumber(state.floor)
            if not floor or floor<1 then continue end
            local late=rolling and start and floor>=start
            if rolling then
                table.insert(lines,("Slot %d • %d / %s pots reserved this run"):format(slot,r.used,max or "—"))
            end
            if key=="unknown" or (rolling and not start) then continue end
            if selected(if late then opts.targets else opts.early,key) then
                if late then matched=true end
                if opts.enabled and floor>=opts.minFloor then ends[slot]=true end
            elseif late then
                table.insert(eligible,slot)
            end
        end
        local function done(msg)
            if rolling then
                table.insert(lines,"Weather Potions: "..tostring(balance or "unknown"))
            end
            table.insert(lines,msg)
            return ends,table.concat(lines,"\n")
        end
        if key=="unknown" then return done("Waiting for weather sync") end
        if not opts.roll then return done("Off") end
        if next(ends) then return done("Target reached • ending Infinite") end
        if matched then return done("Target weather active � rolling paused") end
        -- A weather notification can check Auto End immediately. Only the
        -- regular worker may spend potions, even during rapid weather changes.
        if opts.endOnly then return done("Checking weather") end
        if not start then return done("Enter a positive whole floor") end
        if not next(opts.targets or {}) then return done("Select at least one roll target") end
        if not batch then return done("Enter a positive whole number of pots per roll") end
        if not max then return done("Set a positive max per run to spend pots") end
        if #eligible==0 then return done("Waiting for Infinite floor "..start) end
        if waiting then return done(waiting) end
        if not balance or balance<1 then return done("No Weather Potions available or inventory not ready") end
        for _,slot in ipairs(eligible) do
            local r,state=runs[slot],states[slot]
            local amount=math.min(batch,max-r.used,balance)
            if amount<1 then continue end
            if not ctx.current(slot,state) or ctx.weather()~=key then return done("Rechecking battle and weather") end
            -- Reserve before sending. An ambiguous response must never spend
            -- the same allowance twice, including on a script reload.
            r.used+=amount
            r.pending={before=balance,amount=amount,key=key,sent=now}
            ctx.save(slot,r)
            local ok=pcall(ctx.send,amount)
            if not ok then return done("Roll request failed • waiting for confirmation") end
            return done(("Requested %d • slot %d now at %d / %d"):format(amount,slot,r.used,max))
        end
        return done("Max pots reached • waiting for target weather")
    end
    return update,finish
end
