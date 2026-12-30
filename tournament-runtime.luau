-- One worker per script. No requests until explicitly enabled.
return function(ctx)
    local P,tab,packets=ctx.policy,ctx.tab,ctx.packets
    local enable=tab:AddToggle("CCAutoTournament",{Title="Auto Tournament",Default=false,
        Description="Climb to top 4. Changes Tournament decks, stars, relic and drafts. Off stops new actions without ending a run."})
    local status=tab:AddParagraph({Title="Tournament status",Content="Off"})
    local progress=tab:AddParagraph({Title="Bracket standings",Content="Waiting for a leaderboard update."})
    local team=tab:AddParagraph({Title="Lineup and supports",Content="Waiting for the weekly pool."})
    local gear=tab:AddParagraph({Title="Tournament loadout",Content="Five completed paths • 25 stars"})
    local learning=tab:AddParagraph({Title="Recent attempts",Content="No tracked results yet."})
    local memory,week,rank,cut,boardTime,defs,axis
    local pending,handled,rankChecked,unconfirmed,failed={}, {},false,0,0
    local liveOffer,link
    local function live() return ctx.alive() and enable.Value==true end
    local function note(message)
        if live() then status:SetDesc(message) end
    end
    local function save()
        local ok,result=pcall(ctx.save,memory)
        if not ok or not result then memory.volatile=true else memory.volatile=nil end
    end
    local function displayResults()
        local h=memory.recent
        local last=h[#h]
        local best
        for _,v in ipairs(h) do if not best or v.gain>best.gain then best=v end end
        local line=if last then ("Last • %s  +%d floors (%d → %d)\nBest gain • %s  +%d  |  %d/20 results")
            :format(last.name,last.gain,last.start,last.finish,best.name,best.gain,#h) else "No tracked results yet."
        learning:SetDesc(line..(if memory.volatile then "\nFile unavailable • session only" else ""))
    end
    local function showPlan(p)
        team:SetDesc(table.concat(p.lines,"\n"))
        local omit=({HP_DODGE="Dodge",DMG_CRIT="Crit",DMG_LIFESTEAL="Lifesteal"})[p.omit]
        gear:SetDesc(p.name.." • Carry: "..p.carry.."\nRelic: "..p.relic:sub(7)..
            "\nMax all paths except "..omit)
    end
    local function call(name,arg)
        if not live() then return end
        local ok,v=pcall(function()
            if arg==nil then return packets[name]:Fire() end
            return packets[name]:Fire(arg)
        end)
        if not ok or type(v)~="table" or v.ok==false or (name~="TournamentGetState" and v.ok~=true) then
            local reason=if type(v)=="table" then v.reason else nil
            note(name.." • "..tostring(reason or "Waiting for server confirmation"))
            return nil
        end
        return v
    end
    local function reset(s)
        week=s.week
        local ok,data=pcall(ctx.load)
        if ok and type(data)=="table" and data.week==week and data.bracket==s.bracket and type(data.recent)=="table" then
            memory=data
        else
            memory={week=week,bracket=s.bracket,recent={}}
        end
        table.clear(pending)
        table.clear(handled)
        rank,cut,boardTime,rankChecked,unconfirmed=nil,nil,nil,false,0
        displayResults()
    end
    local function draft(s,p)
        local function consider(row)
            local id=row.milestone
            if not id or row.taken or handled[id] or not row.offers then return end
            local choice=P.draft(row,s,p)
            if not choice then return end
            local result=call("TournamentDraftChoose",choice)
            if not result then return 7 end
            if choice.reroll then
                if result.offers then
                    liveOffer={milestone=id,offers=result.offers,week=week,traits=result.traits,
                        rerollsLeft=result.rerollsLeft or 0}
                else liveOffer=nil end
                note("Draft • rerolled milestone "..id)
            else
                handled[id]=true
                if liveOffer and liveOffer.milestone==id then liveOffer=nil end
                note("Draft • selected option "..choice.option.." at "..id)
            end
            return 1.5
        end
        local rows=(s.draft or {}).rows or {}
        for _,row in ipairs(rows) do if row.taken then handled[row.milestone]=true end end
        if liveOffer and liveOffer.week==week then
            local waitTime=consider(liveOffer)
            if waitTime then return waitTime end
        end
        for _,row in ipairs(rows) do
            local waitTime=consider(row)
            if waitTime then return waitTime end
        end
    end
    local function standings(s)
        if not rankChecked or not boardTime or ctx.now()-boardTime>=35 then
            local b=call("TournamentGetLeaderboard")
            if not b or not live() or not b.rows or (b.bracket and b.bracket~=s.bracket) then
                rankChecked=false
                return false
            end
            rank,cut=P.ranking(b,ctx.userId)
            boardTime,rankChecked=ctx.now(),true
        end
        progress:SetDesc(("Week %s • Group %s • %s\nFloor %d  |  Best %d  |  Rank %s\n4th place: %s • Attempts: %d")
            :format(s.week,s.bracketLabel or s.bracket,(s.modifier or {}).name or "Classic",s.floor or 0,s.bestFloor or 0,
            if rank then "#"..rank else "—",cut or "—",s.attempts or 0))
        return true
    end
    local function tick()
        local s=call("TournamentGetState")
        if not s or not live() then return 7 end
        if not s.enabled or not s.access or not s.week then note("Tournament closed or access unavailable"); return 30 end
        if not memory or week~=s.week or memory.bracket~=s.bracket then reset(s) end
        local previous=memory.active
        local wasLocked=previous and previous.locked
        local result=P.observe(memory,s)
        if result=="changed" or result=="lost" or (result=="running" and not wasLocked) then
            save()
            displayResults()
            rankChecked=false
        end
        if result=="waiting" then
            unconfirmed+=1
            if unconfirmed>=6 then
                note("Run not confirmed • paused to prevent duplicate entries")
                return 12
            end
            note("Waiting for run or death confirmation")
            return 3
        end
        unconfirmed=0
        if s.deckLocked then
            if not memory.active then
                standings(s)
                note("Existing run • waiting for it to finish")
                return 5
            end
            showPlan(memory.active)
            local delay=draft(s,memory.active)
            if delay then return delay end
            if not standings(s) then return 5 end
            note(if rank and rank<=4 then "Top 4 reached • finishing the current run" else "Climbing • "..memory.active.name)
            return 3
        end
        if not standings(s) or not live() then return 8 end
        if rank and rank<=4 then note("Top 4 reached • watching standings"); return 12 end
        if not s.submitOpen then note("Entries closed • waiting"); return 30 end
        if not s.ready then note("Waiting for Tournament readiness"); return 6 end
        if not defs then defs,axis=ctx.cards() end
        local p=P.select(s,defs,ctx.base,axis,memory.recent)
        if not p then note("Not enough eligible attackers"); return 15 end
        showPlan(p)
        local delay=draft(s,p)
        if delay then return delay end
        if s.loadoutEnabled then
            if type(s.loadout)~="table" or type(s.loadout.const)~="table" then note("Waiting for loadout"); return 6 end
            local name,arg=P.nextGear(p,s.loadout)
            if name then
                local signature=name.."/"..tostring(if type(arg)=="table" then arg.key else arg)
                if pending.action==signature and ctx.now()-pending.at<12 then
                    note("Waiting for loadout confirmation")
                    return 3
                end
                pending={action=signature,at=ctx.now()}
                note("Preparing "..p.name.." • "..tostring(s.loadout.constUsed or 0).."/25 stars")
                if not call(name,arg) then return 12 end
                return 1.5
            end
        end
        pending={}
        note("Entering • "..p.name)
        local entry=call("TournamentEnterRun",{attack=p.attack,support=p.support})
        if not entry then return 10 end
        memory.active=P.start(p,s)
        save()
        displayResults()
        return 3
    end
    enable:OnChanged(function(on)
        rankChecked=false
        if not on then
            liveOffer=nil
            status:SetDesc("Off")
            if link then link:Disconnect(); link=nil end
        else
            status:SetDesc("Reading tournament state…")
            if not link then
                pcall(function()
                    link=packets.TournamentDraftShow.OnClientEvent:Connect(function(row)
                        if live() and memory and memory.active and type(row)=="table" then liveOffer=row end
                    end)
                end)
            end
        end
    end)
    table.insert(ctx.cleanup,function() if link then link:Disconnect(); link=nil end end)
    ctx.spawn(function()
        while ctx.alive() do
            if not live() then ctx.wait(0.75); continue end
            local ok,delay=pcall(tick)
            if ok then failed=0 else
                failed+=1
                note("Tournament paused • "..tostring(delay):sub(1,120))
                delay=math.min(60,5*failed)
            end
            ctx.wait(delay)
        end
    end)
end
