-- Factory rotation has its own clock and pending fight. No regular boss state here.
return function(ctx)
    local cfg, clock = ctx.config, ctx.clock
    local cycle = {enabled=false, batch=false, target=101, note="Off", wins=0, losses=0,
        krampusWins=0, interval=0.3, elves={}}
    local readyAt, refreshed, revision, serial = 0, -100, 0, 0
    local focus
    local function waitFor(note, seconds)
        cycle.note = note
        readyAt = clock() + seconds
    end
    function cycle.nextDelay()
        if not cycle.enabled then return 0.5 end
        local remaining=readyAt-clock()
        -- Hit short tube and fight delays directly, and keep movement responsive.
        return if remaining>0 then math.clamp(remaining,0.02,0.2) else 0.1
    end
    local function cache(s)
        if type(s)~="table" or not s.ok or type(s.parts)~="table" or type(s.bars)~="table" then
            refreshed=-100
            return false
        end
        cycle.state, refreshed = s, clock()
        serial+=1
        return true
    end
    function cycle.enable(on)
        revision+=1
        cycle.enabled = on
        readyAt, refreshed = 0, -100
        if not on then
            ctx.stopWalk()
            focus=nil
        end
        cycle.note=if on then "Reading factory inventory" else "Off"
    end
    local function finish(fight, won)
        if cycle.pending~=fight then return end
        cycle.pending=nil
        if won==true then
            cycle.wins+=1
            if fight.krampus then cycle.krampusWins+=1 end
        elseif won==false then cycle.losses+=1 end
        local result = if won==nil then "Result unavailable" elseif won then "Won" else "Lost"
        fight.row.note=result
        waitFor(if cycle.enabled then fight.row.name.." - "..result else "Off", cycle.interval)
    end
    function cycle.push(topic, data)
        if topic~="factory" or type(data)~="table" or not ctx.live() then return end
        if data.state then cache(data.state) end
        local fight=cycle.pending
        if not fight then return end
        if fight.krampus then
            if data.kind~="krampus" then return end
        elseif data.kind~="elf" or data.elf~=fight.row.elf
            or (data.tier and tonumber(data.tier)~=fight.tier) then return end
        -- A final result outranks an in-flight reply, even without a new inventory.
        serial+=1
        if type(data.state)~="table" or data.state.fighting then refreshed=-100 end
        finish(fight,data.won)
    end
    local function request(action,...)
        local before=serial
        local ok,result=pcall(ctx.request,action,...)
        if not ok or type(result)~="table" then
            refreshed=-100
            return nil,"Factory request unconfirmed"
        end
        if serial==before then
            cache(if action=="state" then result else result.state)
        end
        if not result.ok then
            return nil,tostring(result.err or result.reason or "Factory unavailable"),
                tonumber(result.retryAfter or result.secondsLeft)
        end
        return result
    end
    local function reject(row, reason, retry)
        local lower=reason:lower()
        local slow=lower:find("thrott") or lower:find("too fast") or lower:find("rate")
        local delay=math.max(retry or 0, if slow then 5 else 1.5)
        row.note=reason
        refreshed=-100
        waitFor(row.name..": "..reason,delay)
    end
    local function start(row,s,tier)
        local token=revision
        local free,reason=ctx.canFight()
        if not free then waitFor(reason or "Waiting for an available battle slot",0.2); return end
        if token~=revision or not ctx.live() then return end
        local fight={row=row,tier=tier,krampus=row.krampus,started=clock(),starting=true,kills=tonumber(s.kills) or 0}
        cycle.pending=fight
        row.note="Starting"
        cycle.note="Starting "..row.name
        local result,retry
        if fight.krampus then result,reason,retry=request("summon")
        else result,reason,retry=request("fight",row.elf,tier,false) end
        fight.starting=false
        -- A fast result can arrive before InvokeServer returns.
        if cycle.pending~=fight then return end
        if not result then
            cycle.pending=nil
            if token~=revision or not ctx.live() then return end
            reject(row,reason,retry)
            return
        end
        row.note="In battle"
        if token~=revision or not ctx.live() then return end
        cycle.note="Fighting "..row.name
        readyAt=clock()+3
    end
    local function choose(s)
        local required=tonumber(cfg.BAR) or 5
        local enough, stocked=true,true
        local tube,nearest,elf,dist
        for _,part in ipairs(cfg.PARTS) do
            local count=tonumber(s.parts[part.id]) or 0
            local fill=tonumber(s.bars[part.id]) or 0
            if count+fill<required then enough=false end
            if fill<required then
                local d=ctx.distance(cfg.TUBES[part.id])
                if not nearest or d<nearest then nearest,tube=d,part end
            end
            local row=cycle.elves[part.elf]
            if count<cycle.target then
                stocked=false
                if row and clock()>=row.nextAt then
                    local d=if focus==row then -1 else ctx.distance(cfg.ELF_BY_ID[row.elf].at)
                    if not dist or d<dist then elf,dist=row,d end
                end
            elseif row then row.note="Stocked" end
        end
        if not enough then cycle.batch=false elseif stocked then cycle.batch=true end
        focus=if cycle.batch then nil else elf
        return focus,tube
    end
    function cycle.tick()
        if not cycle.enabled or not ctx.live() or clock()<readyAt then return end
        local token=revision
        if not ctx.available() then waitFor("Christmas event unavailable",5); return end
        local age=if cycle.pending or (cycle.state and cycle.state.fighting) then 0.8 else 3
        if not cycle.state or clock()-refreshed>=age then
            local pending=cycle.pending
            local result,reason,retry=request("state")
            if token~=revision or not ctx.live() or pending~=cycle.pending then return end
            if not result or refreshed<0 then
                waitFor(reason or "Incomplete factory data",math.max(3,retry or 0))
                return
            end
        end
        local s=cycle.state
        if not s.on or not s.open then ctx.stopWalk(); waitFor("Christmas factory is closed",10); return end
        local fight=cycle.pending
        if fight then
            local killed=fight.krampus and (tonumber(s.kills) or 0)>fight.kills
            if killed then finish(fight,true)
            elseif s.fighting then fight.busy=true; readyAt=clock()+1
            elseif fight.busy or clock()-fight.started>8 then finish(fight,nil)
            else readyAt=clock()+0.8 end
            return
        end
        if s.fighting then waitFor("Waiting for current event fight",0.8); return end
        local row,part=choose(s)
        if not cycle.batch then
            if not row then ctx.stopWalk(); waitFor("Waiting for an eligible Elf or border",1); return end
            local tier=table.find({"Base","Gold","Magmatic","Abyssal"},row.border)
            local unlocked=false
            for _,elf in ipairs(s.elves or {}) do
                if elf.id==row.elf and elf.unlocked and tier and tier<=(tonumber(elf.beat) or 0)+1 then unlocked=true end
            end
            if not unlocked then
                row.note,row.nextAt="Elf or border locked",clock()+15
                ctx.stopWalk()
                return
            end
            cycle.note="Farm "..row.name.." ["..row.border.."]"
            if ctx.walkElf(row,cfg.ELF_BY_ID[row.elf].at) then start(row,s,tier)
            else cycle.note=row.note end
            return
        end
        local boss=ctx.krampus
        local at=if part then cfg.TUBES[part.id] else cfg.FURNACE_AT
        local target=if part then part.name.." tube" else "Spirit Furnace"
        if not ctx.walkFurnace(at,target,if part then 7 else 18) then
            cycle.note=boss.note
            readyAt=boss.nextAt
            return
        end
        if not part then start(boss,s); return end
        cycle.note="Adding "..part.name
        local result,reason,retry=request("add",part.id)
        if token~=revision or not ctx.live() then return end
        if result then readyAt=clock()+0.15 else reject(boss,reason,retry) end
    end
    return cycle
end
