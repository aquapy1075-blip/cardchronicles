-- One worker per script. No requests until explicitly enabled.
return function(ctx)
    local P,tab,packets=ctx.policy,ctx.tab,ctx.packets
    local adaptive=tab:AddToggle("CCTournamentAdaptive",{Title="Adaptive DMG / Dodge",Default=true,
        Description="Build from this bracket's weekly pool. Adjust on losses. Refund misplaced free stars only before entry."})
    local favorite=tab:AddDropdown("CCTournamentFavorite",{Title="Carry and trait priority",Values={"Auto"},Default="Auto",Multi=false})
    local core=tab:AddToggle("CCTournamentCore",{Title="Core team (Adaptive off)",Default=true,
        Description="Start with The Last Vampire, Majin Warrior, The Miracle, Restructurer and Mother Shadow. Rotate one high-stat attacker after losses."})
    local preferMiracle=tab:AddToggle("CCPreferMiracle",{Title="Prefer The Miracle (Adaptive and Core off)",Default=false,
        Description="Only when Core team is off. Rotate openers, then try four cards. Allows Alchemy Circle and Pitou in slot 1."})
    local enable=tab:AddToggle("CCAutoTournament",{Title="Auto Tournament",Default=false,
        Description="Week 24: floor 600. Other weeks: top 2. Picks open drafts only. No rerolls."})
    local status=tab:AddParagraph({Title="Tournament status",Content="Off"})
    local progress=tab:AddParagraph({Title="Bracket standings",Content="Waiting for a leaderboard update."})
    local upgrades=tab:AddParagraph({Title="Tournament upgrades",Content="Waiting for draft milestones."})
    local team=tab:AddParagraph({Title="Lineup and supports",Content="Waiting for the weekly pool."})
    local gear=tab:AddParagraph({Title="Tournament loadout",Content="DMG / Dodge | Waiting for weekly pool"})
    local learning=tab:AddParagraph({Title="Recent attempts",Content="No tracked results yet."})
    local memory,week,rank,cut,boardTime,defs,axis
    local pending,rankChecked,unconfirmed,failed={},false,0,0
    local drafts,rules={},nil
    local waveFloor,match,shortRejected
    local liveOffer,link
    local quietSince,lastFloor,resumeAfter=nil,nil,0
    local poolKey
    local function updatePool(s)
        if not defs then defs,axis=ctx.cards() end
        local choices,ids={"Auto"},{}
        s.sinIds={}
        for _,card in ipairs(s.pool or {}) do
            local id=tonumber(card.id)
            local d=defs[id]
            if d and d.name~="Smoke Admiral" and d.name~="Kazuma" and d.name~="Kazutrash" then
                if not (s.usedUp or {})[tostring(id)] and not (s.usedUp or {})[id] then
                    table.insert(choices,d.name)
                    ids[d.name]=id
                end
                if ctx.sin and ctx.sin(id) then s.sinIds[id]=true end
            end
        end
        table.sort(choices,function(a,b) return a~=b and (a=="Auto" or (b~="Auto" and a<b)) end)
        local key=table.concat(choices,"|")
        if key~=poolKey then
            favorite:SetValues(choices)
            if not ids[favorite.Value] and favorite.Value~="Auto" and #choices>1 then favorite:SetValue("Auto") end
            poolKey=key
        end
        s.adaptive=adaptive.Value
        s.favoriteId=ids[favorite.Value]
        s.preferred=if s.favoriteId and s.adaptive then favorite.Value else nil
    end
    tab:AddButton({Title="Refresh weekly cards",Callback=function()
        local ok,s=pcall(function()return packets.TournamentGetState:Fire()end)
        if ok and s and s.pool and ctx.alive() then
            updatePool(s)
            status:SetDesc("Weekly cards refreshed | Bracket "..tostring(s.bracketLabel or s.bracket))
        else status:SetDesc("Weekly pool unavailable") end
    end})
    local function live() return ctx.alive() and enable.Value==true end
    if ctx.results then
        ctx.results.defeat=function(state)
            if live() and memory and memory.active then
                memory.active.outcome=P.outcome(state)
            end
        end
    end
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
        if last and last.outcome then
            local o=last.outcome
            line..=("\nFloor %d • %d/%d enemies down • %.1f%% enemy HP left")
                :format(o.floor,o.down,o.total,o.hpLeft*100)
            local remaining={}
            for _,v in ipairs(o.survivors or {}) do
                table.insert(remaining,("%s %.1f%%"):format(v.name,v.hp*100))
            end
            if #remaining>0 then line..="\nSurvivors • "..table.concat(remaining," | ") end
        end
        learning:SetDesc(line..(if memory.volatile then "\nFile unavailable • session only" else ""))
    end
    local function showPlan(p)
        team:SetDesc(table.concat(p.lines,"\n"))
        if not p.omit then
            gear:SetDesc("Current team • "..p.relic:sub(7).." • Keeping equipped stars")
            return
        end
        gear:SetDesc(p.name.." • Carry: "..p.carry.."\nRelic: "..p.relic:sub(7)..
            "\nDMG / Dodge • Free stars only"..(if p.comparison then "\n"..p.comparison else ""))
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
            return nil,reason
        end
        return v
    end
    local function reset(s)
        week=s.week
        local ok,data=pcall(ctx.load,s.week,s.bracket)
        if ok and type(data)=="table" and data.week==week and data.bracket==s.bracket and type(data.recent)=="table" then
            memory=data
        else
            memory={week=week,bracket=s.bracket,recent={}}
        end
        liveOffer=nil
        table.clear(pending)
        table.clear(drafts)
        waveFloor,match,shortRejected=nil,nil,nil
        quietSince,lastFloor,resumeAfter=nil,nil,0
        rank,cut,boardTime,rankChecked,unconfirmed=nil,nil,nil,false,0
        displayResults()
    end
    -- The live popup can omit blocked options' reasons. Prefer the latest
    -- server row for each milestone, including after rerolls and rejections.
    local function draftRows(s)
        if s.draft and s.draft.enabled==false then return {} end
        local rows=table.clone((s.draft or {}).rows or {})
        local lines={}
        for _,row in ipairs(rows) do
            local id=row.milestone
            if liveOffer and liveOffer.milestone==id then liveOffer=nil end
            local state=drafts[id]
            local label=state and state.message or "Pending"
            if row.taken then
                label=tostring(row.taken)
                for _,offer in ipairs(row.offers or {}) do
                    if offer.id==row.taken then label=offer.name or label; break end
                end
                label="Confirmed • "..label
            end
            table.insert(lines,("Floor %s • %s • %s rolls left"):format(id,label,row.rerollsLeft or 0))
        end
        if liveOffer and liveOffer.week==week and liveOffer.milestone and (not liveOffer.bracket or liveOffer.bracket==s.bracket) then
            table.insert(rows,liveOffer)
            table.insert(lines,"Floor "..liveOffer.milestone.." • Awaiting server update")
        end
        upgrades:SetDesc(if #lines>0 then table.concat(lines,"\n") else "First upgrade at floor 25.")
        table.sort(rows,function(a,b) return a.milestone<b.milestone end)
        return rows
    end
    local function draft(s,p,rows)
        for i=#rows,1,-1 do
            local row=rows[i]
            local id=row.milestone
            if not id or not row.offers then continue end
            if row.taken then drafts[id]=nil; continue end
            local state=drafts[id]
            local signature=""
            for _,o in ipairs(row.offers) do signature..="/"..tostring(o.id)..":"..tostring(o.trait) end
            if not state or state.signature~=signature or state.left~=row.rerollsLeft then
                state={signature=signature,left=row.rerollsLeft,blocked={},nextAt=0}
                drafts[id]=state
            end
            if ctx.now()<state.nextAt then continue end
            if not rules and ctx.draftRules then rules=ctx.draftRules() end
            local choice=P.draft(row,s,p,rules,state.blocked)
            if not choice or not choice.option or choice.reroll then
                if not row.taken then state.message="No suitable option • review manually" end
                continue
            end
            local selected
            for index,offer in ipairs(row.offers) do
                if (offer.index or index)==choice.option then selected=offer; break end
            end
            local result,reason=call("TournamentDraftChoose",choice)
            if liveOffer and liveOffer.milestone==id then liveOffer=nil end
            if not result then
                state.message=tostring(reason or "Waiting for server confirmation")
                if selected and state.message:find("as many times as you can",1,true) then
                    state.blocked[selected.id]=true
                    state.nextAt=ctx.now()+2
                else
                    state.nextAt=ctx.now()+10
                end
            else
                state.message="Verifying "..(selected.name or selected.id)..(if choice.card then " → "..defs[choice.card].name else "")
                state.nextAt=math.huge
            end
            note("Floor "..id.." • "..state.message)
            return 2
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
        local goal=""
        local target=P.floorTarget(s)
        if target then
            goal=("\nTarget floor %d • %d more to clear"):format(target,math.max(0,target-(s.floor or 0)))
        elseif cut and (not rank or rank>P.targetRank) then
            goal=("\nTarget floor %d • %d more to clear"):format(cut+1,math.max(0,cut+1-(s.floor or 0)))
        end
        progress:SetDesc(("Week %s • Group %s • %s\nFloor %d  |  Best %d  |  Rank %s\n2nd place: %s • Attempts: %d")
            :format(s.week,s.bracketLabel or s.bracket,(s.modifier or {}).name or "Classic",s.floor or 0,s.bestFloor or 0,
            if rank then "#"..rank else "—",cut or "—",s.attempts or 0)..goal)
        return true
    end
    local function continueRun(s,rows)
        if not s.deck or not s.deck.attack or #s.deck.attack==0 then
            note("Waiting for the locked team")
            return 3
        end
        if not memory.active then
            if not defs then defs,axis=ctx.cards() end
            memory.active=P.adopt(s,defs,ctx.base,axis,memory.recent,core.Value)
            save()
            displayResults()
        end
        showPlan(memory.active)
        local locked=table.clone(memory.active)
        locked.targets=table.clone(s.deck.attack)
        if s.adaptive then
            local order=P.priority(s,defs,ctx.base,axis)
            table.sort(locked.targets,function(a,b) return (order[a] or 0)>(order[b] or 0) end)
        end
        local delay=draft(s,locked,rows)
        if delay then quietSince=nil; return delay end
        if not standings(s) or not live() then return 5 end
        local mode=ctx.battle()
        local now=ctx.now()
        if mode=="running" or mode=="full" or lastFloor~=s.floor then quietSince=nil end
        lastFloor=s.floor
        if mode=="running" then
            note(if not P.floorTarget(s) and rank and rank<=P.targetRank then "Top 2 reached • finishing the current run" else "Fighting • Floor "..(s.floor+1))
            return 3
        end
        if mode=="full" then note("Waiting for a free battle slot"); return 3 end
        if not P.floorTarget(s) and rank and rank<=P.targetRank then note("Top 2 reached • watching standings"); return 12 end
        if not s.ready or not s.submitOpen then note("Waiting for Tournament entry"); return 6 end
        -- Allow transitions, a delayed first wave and server-side draft settlement.
        -- When the renderer cannot identify a fight, require a longer stall.
        quietSince=quietSince or now
        if now<resumeAfter or now-quietSince<(if mode=="unknown" then 30 else 6) then
            note("Checking for the next fight • Floor "..(s.floor+1))
            return 3
        end
        local deck=s.pendingDeck or s.deck
        if not deck.attack or #deck.attack==0 then return 3 end
        resumeAfter=now+15
        note("Resuming • Floor "..(s.floor+1))
        local entry=call("TournamentEnterRun",{attack=deck.attack,support=deck.support or {}})
        if not entry then return 12 end
        return 3
    end
    local function tick()
        local s=call("TournamentGetState")
        if s then s=table.clone(s) end
        if not s or not live() then return 7 end
        if not s.enabled or not s.access or not s.week then note("Tournament closed or access unavailable"); return 30 end
        if not memory or week~=s.week or memory.bracket~=s.bracket then reset(s) end
        updatePool(s)
        local rows=draftRows(s)
        local previous=memory.active
        local wasLocked=previous and previous.locked
        local result=P.observe(memory,s)
        if result=="changed" or result=="lost" or (result=="running" and not wasLocked) then
            save()
            displayResults()
            rankChecked=false
        end
        local target=P.floorTarget(s)
        if target and math.max(s.floor or 0,s.bestFloor or 0)>=target then
            note("Floor "..target.." cleared • No more entries")
            return 30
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
        if s.deckLocked then return continueRun(s,rows) end
        quietSince,lastFloor,resumeAfter=nil,nil,0
        if not standings(s) or not live() then return 8 end
        if not target and rank and rank<=P.targetRank then note("Top 2 reached • watching standings"); return 12 end
        if not s.submitOpen then note("Entries closed • waiting"); return 30 end
        if not s.ready then note("Waiting for Tournament readiness"); return 6 end
        local deaths=s.deaths or {}
        local waveKey=tostring(s.floor).."/"..tostring(s.runs).."/"..tostring((deaths[#deaths] or {}).t)
            .."/"..tostring((s.loadout or {}).constUsed)
        for _,row in ipairs(rows) do waveKey..="/"..tostring(row.taken) end
        if ctx.matchup and waveKey~=waveFloor then
            local ok,info=pcall(ctx.matchup,s)
            waveFloor,match=waveKey,if ok then info else nil
        end
        local p=P.select(s,defs,ctx.base,axis,memory.recent,match,false,
            preferMiracle.Value,shortRejected==s.floor,core.Value)
        if not p then note("Not enough eligible attackers"); return 15 end
        showPlan(p)
        local delay=draft(s,p,rows)
        if delay then return delay end
        if s.loadoutEnabled then
            if type(s.loadout)~="table" or type(s.loadout.const)~="table" then note("Waiting for loadout"); return 6 end
            local name,arg=P.nextGear(p,s.loadout)
            if name=="TournamentConstRefund" and (s.deckLocked or not packets.TournamentConstRefund) then
                note("Cannot refund this tree safely")
                return 10
            end
            if name then
                if name=="TournamentConstRefund" and pending.action=="TournamentConstRefund/nil" then
                    note("Waiting for free refund confirmation | Check Tournament stars")
                    return 8
                end
                local signature=name.."/"..tostring(if type(arg)=="table" then arg.key.."/"..arg.level else arg)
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
        local mode=ctx.battle()
        if mode=="full" or mode=="running" then note("Waiting for a free battle slot"); return 3 end
        note("Entering • "..p.name)
        local entry,reason=call("TournamentEnterRun",{attack=p.attack,support=p.support})
        if not entry then
            if reason and p.name=="Miracle" and #p.attack<(s.attackerCap or 5) then shortRejected=s.floor end
            return 10
        end
        memory.active=P.start(p,s)
        save()
        displayResults()
        return 3
    end
    enable:OnChanged(function(on)
        rankChecked=false
        quietSince=nil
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
