-- Embedded into the standalone script. All server writes use a fixed dungeon-only allowlist.
return function(ctx)
    local P, tab, packets = ctx.policy, ctx.tab, ctx.packets
    local http = game:GetService("HttpService")
    local config = require(ctx.shared.DungeonConfig)
    local defs = require(ctx.shared.CardData).CardsById
    local native = require(ctx.modules.DungeonUI_client)
    local api = native._P1Api
    assert(type(api) == "table" and type(api.invoke) == "function", "Dungeon client API unavailable")
    local state = {enabled = false, ownsCombat = false, note = "Off", actions = 0,
        settings = {protect = true, travel = true, record = true, manual = false, endAt = 0, dungeon = "MagicalLeyline", bossLevel = 4,
            fateScores = P.fateScores(defs, config), fates = {feature = {}, pack = {}, weather = {}}}}
    local function emptyHistory()
        return {schema = 1, scriptVersion = ctx.version, build = game.PlaceVersion,
            placeId = game.PlaceId, seen = {}, recent = {}, decisions = {}, definitions = {}, battles = 0}
    end
    local history = emptyHistory()
    local folder = "CardChronicles/MultiBoss/" .. tostring(ctx.player.UserId)
    local path = folder .. "/dungeon-history.json"
    local memory = {bossCaps = {}, nodeLosses = {}}
    local revision, nextAt, lastPull, lastOpen = 0, 0, -100, -100
    local lastFingerprint, repeats, uncertain = nil, 0, nil
    local travelled, lastRender, lastRendered = false, -100, nil
    local options = {}
    local summary, historySummary, runSummary, depthSummary
    local statsPath = folder .. "/dungeon-runs.json"
    local stats = {schema=1, results={}}
    local statsError, statsDirty, retrySave
    local function flushStats()
        if not statsDirty or (retrySave and os.clock()<retrySave) then return end
        local ok = pcall(function()
            for _,dir in ipairs({"CardChronicles","CardChronicles/MultiBoss",folder}) do
                if not isfolder(dir) then makefolder(dir) end
            end
            writefile(statsPath,http:JSONEncode(stats))
        end)
        statsDirty = not ok
        retrySave = if ok then nil else os.clock()+10
    end
    if type(isfile)=="function" and type(readfile)=="function" then
        local ok, loaded = pcall(function()
            if not isfile(statsPath) then return nil end
            local data=http:JSONDecode(readfile(statsPath))
            assert(data.schema==1 and type(data.results)=="table")
            for _,v in ipairs(data.results) do assert(v=="W" or v=="L") end
            return data
        end)
        if ok and loaded then
            stats=loaded
            while #stats.results>20 do table.remove(stats.results,1); statsDirty=true end
        elseif not ok then statsError="Run stats could not be read. File preserved." end
    else statsError="Session only: file access unavailable." end
    local function totals()
        local wins,n=0,#stats.results
        for _,v in ipairs(stats.results) do if v=="W" then wins+=1 end end
        return {wins=wins,losses=n-wins,total=n,rate=if n>0 then 100*wins/n else 0}
    end
    -- A stage-3 win remains a win. Keep depth data separate from that counter.
    stats.depth=stats.depth or {}
    local function depthTotals()
        local t={strategies={},runs=0,reached4=0,reached5=0,cleared5=0,best=0}
        for _,entry in ipairs(stats.depth) do
            if entry.stage>=4 then t.reached4+=1 end
            if entry.stage>=5 then t.reached5+=1 end
            if entry.cleared5 then t.cleared5+=1 end
            if entry.strategy then
                local group=t.strategies[entry.strategy] or {runs=0,boss=0,clears=0}
                t.strategies[entry.strategy]=group
                group.runs+=1
                if entry.reachedBoss5 or entry.cleared5 then group.boss+=1 end
                if entry.cleared5 then group.clears+=1 end
            end
            t.runs+=1
            t.best=math.max(t.best,entry.stage)
        end
        return t
    end
    local function trackDepth(s,entered)
        local r=s.run
        local stage=r and tonumber(r.stage)
        local last=stats.depth[#stats.depth]
        if not r or not r.endless or not stage then
            if last and not last.closed and (entered or s.ready==true) then
                last.closed=true
                statsDirty=true
            end
            return
        end
        if entered or not last or last.map~=s.dungeonKey or stage<last.stage
            or (last.closed and not r.concluded) then
            last={id=http:GenerateGUID(false),map=s.dungeonKey,stage=stage,stages={},
                source=if state.enabled then "auto" else "manual",version=ctx.version}
            table.insert(stats.depth,last)
            if #stats.depth>20 then table.remove(stats.depth,1) end
            statsDirty=true
        end
        local function snapshot()
            local cards={}
            for i,v in ipairs(r.deck or {}) do
                cards[i]={id=v.id,border=P.border(v),hp=if v.dead then 0 else v.hp}
            end
            return {at=workspace:GetServerTimeNow(),lives=r.lives,coins=r.coins,cards=cards}
        end
        local key=tostring(stage)
        if not last.stages[key] then
            last.stage=stage
            last.stages[key]={entry=snapshot()}
            last.cleared5=stage>=6
            statsDirty=true
        end
        if stage==5 and not last.strategy then
            last.strategy=if not state.enabled then "Manual" elseif not state.settings.push then "Standard" elseif state.settings.strongStart==false then "Rotate" else "Strong"
            statsDirty=true
        end
        local st=last.stages[key]
        if not r.inFight and not r.concluded and not st.beforeBoss then
            for _,id in ipairs(r.reachable or {}) do
                local n=(r.nodes or {})[id]
                if n and n.t=="boss" then
                    st.beforeBoss=snapshot()
                    statsDirty=true
                    break
                end
            end
        end
        if r.concluded and not last.closed then
            st.final=snapshot()
            last.closed=true
            last.reason=r.endReason
            if stage==5 and r.endReason=="cleared" then last.cleared5=true end
            statsDirty=true
        end
    end
    local function trackRun(s, entered)
        trackDepth(s,entered)
        local r=s.run
        local stage=r and tonumber(r.stage)
        local marker=stats.counted
        -- Persist the latch across re-execution and repeated end/ack snapshots.
        if marker and (entered or (not r and s.ready==true)
            or (stage and (stage<marker.stage or s.dungeonKey~=marker.map
                or (marker.terminal and not r.concluded and (tonumber(r.lives) or 0)>0)))) then
            stats.counted=nil
            statsDirty=true
        end
        if stage and not stats.counted then
            local won=stage>=4 or (stage==3 and r.concluded and r.endReason=="cleared")
            local lost=r.concluded and r.endReason~="abandoned" and tonumber(r.lives)==0
            if won or lost then
                table.insert(stats.results,if won then "W" else "L")
                if #stats.results>20 then table.remove(stats.results,1) end
                stats.counted={map=s.dungeonKey,stage=stage,terminal=r.concluded==true}
                statsDirty=true
            end
        end
        if not statsError then flushStats() end
    end
    local allow = {DungeonEnter = true, DungeonSlotReroll = true, DungeonDraftPick = true,
        DungeonSetTeam = true, DungeonNodeSelect = true, DungeonRewardPick = true,
        DungeonShopBuy = true, DungeonMysteryAction = true, DungeonRestPick = true,
        DungeonHandPick = true, DungeonAckEnd = true, DungeonAbandon = true}
    local function live() return ctx.alive() end
    local function saveHistory(force)
        if not state.settings.record and not state.settings.manual and not force then return false end
        if type(writefile) ~= "function" or type(makefolder) ~= "function" then
            state.storage = "History is session-only: executor file access unavailable"; return false
        end
        local ok, err = pcall(function()
            for _, dir in ipairs({"CardChronicles", "CardChronicles/MultiBoss", folder}) do
                if not isfolder(dir) then makefolder(dir) end
            end
            local encoded = http:JSONEncode(history)
            while #encoded > 1500000 and #history.decisions > 0 do
                table.remove(history.decisions, 1); encoded = http:JSONEncode(history)
            end
            writefile(path, encoded)
        end)
        state.storage = if ok then "History saved for this account" else "History save failed: " .. tostring(err)
        return ok
    end
    if type(isfile) == "function" and type(readfile) == "function" then
        local ok, data = pcall(function() return isfile(path) and http:JSONDecode(readfile(path)) end)
        if ok and type(data) == "table" and data.schema == 1 and data.build == game.PlaceVersion
            and type(data.definitions) == "table" and type(data.decisions) == "table"
            and type(data.seen) == "table" and type(data.recent) == "table" then
            history = data
            history.scriptVersion = ctx.version
        end
    end
    local function render(force)
        if not live() or not summary or (not force and os.clock() - lastRender < 1) then return end
        lastRender = os.clock()
        if not statsError then flushStats() end
        local t=totals()
        local depth=depthTotals()
        if depthSummary then
            depthSummary:SetDesc(("Reached S4: %d | Reached S5: %d | Cleared S5: %d\nBest stage: %d | Endless runs observed: %d/20 (includes current run)"):format(
                depth.reached4,depth.reached5,depth.cleared5,depth.best,depth.runs))
        end
        runSummary:SetDesc(("Wins: %d   |   Losses: %d   |   Win rate: %s\nRuns: %d / 20   •   Clear stage 3 to win.%s"):format(
            t.wins,t.losses,if t.total>0 then ("%.1f%%"):format(t.rate) else "--",t.total,
            if statsError then "\n"..statsError elseif statsDirty then "\nSave pending. Retrying..." else ""))
        local s, run = state.server or {}, state.server and state.server.run
        local text = state.note .. "\nDaily attempts: " .. tostring(s.attempts or "?")
            .. " | Mode: " .. (if run then if run.endless then "Endless" else "Daily" else if s.endlessNext then "Endless next" else "Daily next")
            .. (if run then "\nStage: " .. tostring(run.stage or "?") .. " | Lives: " .. tostring(run.lives or "?")
                .. " | Coins: " .. tostring(run.coins or 0) .. " | Cards: " .. #(run.deck or {}) .. " + " .. #(run.supDeck or {}) .. " supports" else "")
            .. "\nConfirmed actions: " .. state.actions
            .. (if run and run.slots then "\nFates: " .. tostring(run.slots.feature) .. " / " .. tostring(run.slots.pack) .. " / " .. tostring(run.slots.weather) else "")
            .. (if state.lastChoice then "\n" .. state.lastChoice else "")
        if text ~= lastRendered then summary:SetDesc(text); lastRendered = text end
        historySummary:SetDesc("Recorded battles: " .. tostring(history.battles or 0)
            .. " | Recent logs: " .. #history.recent .. " / 50\n"
            .. "Decisions: " .. #history.decisions .. " / 150 | " .. (if state.settings.manual and not state.enabled then "Manual recording" elseif state.settings.record and state.enabled then "Auto recording" else "Idle")
            .. "\n" .. tostring(state.storage or "Local history only. Export the JSON file to share for review."))
    end
    local function halt(note)
        state.note = note
        state.halted = true
    end
    local function pull()
        local ok, s = pcall(function() return packets.DungeonGetState:Fire() end)
        if ok and type(s) == "table" and s.enabled ~= nil then
            state.server, lastPull = s, os.clock()
            return s
        end
        state.note = "Could not read dungeon state; retrying"
        return nil
    end
    local function optionsFor(s)
        local opts = table.clone(state.settings)
        opts.push=opts.push and s.run~=nil and s.run.endless==true
        opts.dungeon = if s.run then s.dungeonKey or opts.dungeon else opts.dungeon
        return opts
    end
    local function fingerprint(s, action)
        local r = s.run
        -- Deliberately exclude recharge/countdown clocks; they do not prove an action completed.
        return http:JSONEncode({action.key, action.args, s.attempts, s.pendingGen,
            r and {r.current, r.stage, r.lives, r.wins, r.coins, r.inFight, r.concluded,
                r.draft, r.pendingHand, r.pendingReward, r.slots, r.slotRerollUsed, r.team,
                r.deck, r.supDeck, r.shop, r.reachable}})
    end
    local function observeEnemies(b)
        if not b or not b.record or b.stage~=5 or not b.endless or b.enemies or not ctx.renderer then return end
        pcall(function()
            for _,slots in pairs(getupvalues(ctx.renderer.HasFight)) do
                if type(slots)~="table" then continue end
                for slot=1,2 do
                    local fight=slots[slot]
                    if type(fight)~="table" or not tostring(fight.fightType):lower():find("dungeon",1,true) then continue end
                    local enemies={}
                    for i,v in ipairs((fight.roster or {}).p2 or {}) do
                        enemies[i]={name=v.name,maxHp=v.maxHp,border=v.border}
                    end
                    if #enemies>0 then b.enemies=enemies; return end
                end
            end
        end)
    end
    local function fifthResult(b,won,node)
        local last=stats.depth[#stats.depth]
        if not b.endless or b.stage~=5 or not last or last.id~=b.depthId then return end
        last.fights5=last.fights5 or {}
        local fight={at=b.startedAt,node=b.node,step=(node and node.col) or b.step,kind=b.encounter,won=won,
            lives=b.livesAfter,cards=b.cards,enemies=b.enemies,source=b.source,stageAfter=b.stageAfter}
        if b.encounter=="boss" then last.reachedBoss5=true end
        for _,card in ipairs(b.cards) do
            if card.kind~="attack" then continue end
            local after=(b.deckAfter or {})[((b.team or {}).atk or {})[card.slot]]
            if after and after.id==card.id then
                card.hpAfter=if after.dead then 0 else after.hp
                if not last.firstFall and not card.rearHelper and P.border(card)>=3 and (card.hp or 1)>0 and card.hpAfter==0 then
                    last.firstFall={fight=#last.fights5+1,name=card.name,step=fight.step}
                end
            end
        end
        table.insert(last.fights5,fight)
        statsDirty=true
    end
    local function reconcileBattle(s)
        local b, r = history.active, s.run
        if not b then return end
        -- Stage and cumulative wins cannot go backwards within a run.
        -- Discard a stale pending result before attributing any win or loss.
        local function regressed(current, prior)
            return tonumber(current) and tonumber(prior) and tonumber(current) < tonumber(prior)
        end
        if not r or s.dungeonKey ~= b.dungeon or regressed(r.stage, b.stage)
            or regressed(r.wins, b.wins) then
            history.active = nil; saveHistory(); return
        end
        local currentNode = (r.nodes or {})[b.node]
        if b.encounter == "mystery" and currentNode and currentNode.outcome and currentNode.outcome ~= "fight" then
            history.active = nil; saveHistory(); return
        end
        if r.inFight then b.sawFight = true; observeEnemies(b); return end
        local won
        if tonumber(r.lives) and tonumber(b.lives) and r.lives < b.lives then won = false
        elseif (tonumber(r.wins) or 0) > b.wins or (tonumber(r.stage) or 1) > b.stage
            or (r.concluded == true and r.endReason == "cleared") then won = true end
        if won ~= nil then
            local prior = if memory.lossStage == b.stage then memory.lossStreak or 0 else 0
            memory.lossStage, memory.lossStreak = b.stage, if won then 0 else prior + 1
            b.stageAfter = r.stage
            if not won then
                if b.encounter == "boss" then
                    memory.bossCaps[b.stage] = math.max(1, b.level - 1)
                else
                    local key = tostring(b.stage) .. ":" .. tostring(b.node)
                    memory.nodeLosses[key] = (memory.nodeLosses[key] or 0) + 1
                end
            end
            b.livesAfter, b.deckAfter, b.supportsAfter = r.lives, r.deck, r.supDeck
            if b.record and P.recordBattleResult(history, b, won) then
                fifthResult(b,won,currentNode)
                state.lastResult = if won then "Won" else "Lost"
            end
            history.active = nil; saveHistory()
        elseif b.sawFight or workspace:GetServerTimeNow() - b.startedAt > 30 then
            -- A closed battle without authoritative win/life progress is not training evidence.
            halt("Battle result could not be confirmed. Check the run, then toggle Auto Dungeon off/on.")
        end
    end
    local function recordBattle(s, action, runId)
        local r = s.run
        local n = r and (r.nodes or {})[action.args[1].nodeId]
        if not runId and (not n or (n.t ~= "boss" and n.t ~= "normal" and n.t ~= "elite" and n.t ~= "mystery")) then return end
        local level = action.args[1].difficulty or 1
        local cards = {}
        local function add(c, slot, kind)
            if not c then return end
            local d = P.definition(c, defs)
            table.insert(cards, {id = c.id, name = d.name, border = c.border, up = c.up,
                hp = c.hp, slot = slot, kind = kind, rearHelper = P.rear(c, defs)})
            if runId or state.settings.record then history.definitions[tostring(c.id)] = {name = d.name, type = d.type,
                abilityName = d.abilityName, abilityDesc = d.abilityDesc} end
        end
        for slot, idx in ipairs((r.team or {}).atk or {}) do add((r.deck or {})[idx], slot, "attack") end
        for slot, idx in pairs((r.team or {}).sup or {}) do add((r.supDeck or {})[idx], tonumber(slot), "attached support") end
        local battle = {source = if runId then "manual" else "auto", runId = runId or (r.endless and stats.depth[#stats.depth] and stats.depth[#stats.depth].id), key = http:GenerateGUID(false), dungeon = s.dungeonKey,
            depthId=stats.depth[#stats.depth] and stats.depth[#stats.depth].id,step=n and n.col,
            node = action.args[1].nodeId, stage = tonumber(r.stage) or 1, encounter = n and n.t or "unknown",
            version = ctx.version, endless = r.endless,
            level = level, lives = r.lives, wins = tonumber(r.wins) or 0, startedAt = workspace:GetServerTimeNow(),
            team = r.team, fates = r.slots, cards = cards, record = runId ~= nil or state.settings.record}
        if runId then return battle end
        memory.lastTeam = r.team
        history.active = battle
        saveHistory()
    end
    local function logDecision(s, action, source, runId)
        local r = s.run or {}
        local entry = {source = source, runId = runId or (r.endless and stats.depth[#stats.depth] and stats.depth[#stats.depth].id), version = ctx.version, reviveLeft = r.reviveLeft, respiteLeft = r.respiteLeft,
            reachable = if action.key == "DungeonNodeSelect" then r.reachable else nil, at = workspace:GetServerTimeNow(), dungeon = s.dungeonKey,
            action = action.key, args = action.args, reason = action.note, stage = r.stage, endless = r.endless,
            lives = r.lives, coins = r.coins, fates = r.slots, deck = r.deck, supports = r.supDeck,
            offers = r.pendingHand or r.draft, team = r.team}
        local last=stats.depth[#stats.depth]
        if r.endless and r.stage==5 and last and (entry.offers or action.key=="DungeonShopBuy") then
            last.choices5=last.choices5 or {}
            table.insert(last.choices5,{at=entry.at,action=entry.action,offers=entry.offers,args=entry.args,coins=entry.coins})
            if #last.choices5>50 then table.remove(last.choices5,1) end
            statsDirty=true
        end
        table.insert(history.decisions, entry)
        while #history.decisions > 150 do table.remove(history.decisions, 1) end
        for _, group in ipairs({r.deck or {}, r.supDeck or {}, (entry.offers or {}).offers or {}}) do
            for _, card in ipairs(group) do
                local d = P.definition(card, defs)
                local id = if type(card) == "table" then card.id else card
                history.definitions[tostring(id)] = {name = d.name, type = d.type,
                    abilityName = d.abilityName, abilityDesc = d.abilityDesc}
            end
        end
    end
    local previous, manualId, manualBattle
    local function observe()
        local s = api.state()
        if not s or s == previous then return end
        local old = previous
        trackRun(s)
        previous, state.server = s, s
        local r, before = s.run, old and old.run
        if not r then
            if before then saveHistory() end
            manualId, manualBattle = nil, nil
            state.note = "Manual recording: waiting for a run"
            return
        end
        state.note = "Manual recording: observing your run"
        local fresh = not before or old.dungeonKey ~= s.dungeonKey or (before.concluded and not r.concluded)
            or (r.stage or 1) < (before.stage or 1)
        if fresh then
            manualId, manualBattle = http:GenerateGUID(false), nil
            before, old = r, s
        end
        local changed = false
        local function log(key, data, snapshot)
            logDecision(snapshot or old, {key = key, args = {data}, note = "Observed in dungeon UI"}, "manual", manualId)
            changed = true
        end
        if fresh then log("RunObserved", {endless = r.endless, inFight = r.inFight}) end
        local function differs(x,y) return http:JSONEncode(x or {}) ~= http:JSONEncode(y or {}) end
        if differs(before.slots,r.slots) then log("FatesChanged", r.slots) end
        if differs(before.team,r.team) then log("TeamChanged", r.team) end
        local offer = before.pendingHand or before.draft
        local nextOffer = r.pendingHand or r.draft
        if offer and not r.concluded and differs(offer,nextOffer) then
            local pick = {offerId = offer.offerId, unknown = true}
            for _, field in ipairs({"deck","supDeck"}) do
                for i,c in ipairs(r[field] or {}) do
                    local prior = (before[field] or {})[i]
                    if not prior or prior.id ~= c.id then
                        pick.card, pick.deck, pick.index = c, field, i
                        local matches = 0
                        for j,o in ipairs(offer.offers or {}) do
                            if tostring(type(o)=="table" and o.id or o) == tostring(c.id) then
                                matches += 1; pick.option = j
                            end
                        end
                        if matches ~= 1 then pick.option = nil end
                        pick.unknown = matches == 0
                    end
                end
            end
            log(before.pendingHand and "DungeonHandPick" or "DungeonDraftPick", pick)
        end
        for i,c in ipairs(r.deck or {}) do
            local prior = (before.deck or {})[i]
            if prior and prior.id == c.id and P.border(c) > P.border(prior) then
                log("Upgrade", {index = i, card = c})
            end
        end
        for item,count in pairs((r.shop or {}).buys or {}) do
            local prior = ((before.shop or {}).buys or {})[item] or 0
            if count > prior then log("DungeonShopBuy", {item = item, count = count-prior, coinsAfter = r.coins}) end
        end
        -- During combat current can still point at the last cleared room (even a shop).
        -- Preserve the team on entry and assign the encounter only upon confirmation.
        if r.inFight and (fresh or not before.inFight) then
            local target = before.current ~= r.current and r.current or nil
            if not target and #(before.reachable or {}) == 1 then target = before.reachable[1] end
            manualBattle = recordBattle(s, {args = {{nodeId = target}}}, manualId)
            observeEnemies(manualBattle)
            manualBattle.start = s
            manualBattle.level = r.difficulty
        elseif manualBattle and r.inFight then observeEnemies(manualBattle)
        elseif manualBattle and not r.inFight then
            local battle = manualBattle
            local lost = r.lives and battle.lives and r.lives < battle.lives
            local advanced = (r.stage or 1) > battle.stage or r.endReason == "cleared"
            local won = (r.wins or 0) > battle.wins or advanced
            if lost or won then
                local start = battle.start
                battle.start = nil
                local nodes = start.run.nodes or {}
                if advanced then
                    battle.encounter = "boss"
                    for id, node in pairs(nodes) do
                        if node.t == "boss" then battle.node = id; break end
                    end
                    local result = (r.bossResults or {})[battle.stage]
                    if type(result) == "table" then battle.level = result.difficulty or battle.level end
                elseif r.current and (r.current ~= start.run.current or (not battle.node and not start.run.reachable)) then
                    battle.node = r.current
                    battle.encounter = ((r.nodes or {})[r.current] or nodes[r.current] or {}).t or "unknown"
                end
                if battle.encounter ~= "boss" then battle.level = nil end
                log("DungeonNodeSelect", {nodeId = battle.node, encounter = battle.encounter, difficulty = battle.level}, start)
                battle.stageAfter = r.stage
                battle.livesAfter, battle.deckAfter, battle.supportsAfter = r.lives, r.deck, r.supDeck
                if P.recordBattleResult(history,battle,not lost) then fifthResult(battle,not lost,nodes[battle.node]) end
                changed = true
                manualBattle = nil
            end
        elseif not r.inFight and r.current and r.current ~= before.current then
            local node = (r.nodes or {})[r.current]
            if node then log("DungeonNodeSelect", {nodeId = r.current, encounter = node.t}, s) end
        end
        if r.concluded and not before.concluded then log("RunEnded", {reason = r.endReason}, s) end
        if changed then saveHistory() end
    end
    local lastAccepted, acceptedAt
    local function tick()
        if not state.enabled and state.settings.manual then observe(); return end
        if not state.enabled or state.halted or os.clock() < nextAt then return end
        local token = revision
        local s = pull()
        if not s or not live() or not state.enabled or token ~= revision then return end
        trackRun(s)
        reconcileBattle(s)
        if state.halted then return end
        if history.active and s.run and not s.run.inFight then
            state.note = "Waiting for authoritative battle result"
            return
        end
        -- P.plan computes the path only when visiting a node.
        local opts = optionsFor(s)
        local action, note = P.plan(s, opts, defs, config, memory)
        if not action then
            state.note = note
            return
        end
        -- Only world movement conflicts with a pending boss. Dungeon actions use their own API.
        if state.settings.travel and not travelled and ctx.bossPending() then
            state.note = "Waiting for Auto Boss before travelling to Dungeons"
            return
        end
        local transition=action.key=="DungeonNodeSelect" or action.key=="DungeonEnter"
        if transition and ctx.bossStarting and ctx.bossStarting() then
            state.note="Waiting for boss start confirmation"
            nextAt=os.clock()+0.25
            return
        end
        local fp = fingerprint(s, action)
        if fp == lastAccepted and os.clock()-acceptedAt < 1.2 then
            nextAt = acceptedAt+1.2
            return
        end
        if uncertain then
            if fp == uncertain then halt("Previous action unconfirmed. Check the run, then toggle off/on to reconcile."); return end
            uncertain = nil
        end
        if fp == lastFingerprint then repeats += 1 else lastFingerprint, repeats = fp, 0 end
        if repeats >= 3 then halt("No server progress: " .. action.key .. ". Check the run, then toggle off/on."); return end
        if state.settings.travel and not travelled then
            ctx.cancelWalk()
            packets.WorldTeleportRequest:Fire("Dungeons")
            travelled, nextAt, state.note = true, os.clock() + 2, "Teleporting to Dungeons"
            return
        end
        if not state.settings.hideUI and not native.IsOpen() and os.clock() - lastOpen > 5 then
            native.Open(); lastOpen = os.clock()
            nextAt = os.clock() + 1
            return
        end
        if not allow[action.key] then error("Unsupported dungeon action: " .. tostring(action.key)) end
        if action.key == "DungeonAbandon" then
            -- Re-evaluate from a fresh state. Only the explicitly selected stage threshold permits abandonment.
            s = pull()
            if not s or not live() or not state.enabled or token ~= revision then return end
            local checked = P.plan(s, optionsFor(s), defs, config, memory)
            if not checked or checked.key ~= "DungeonAbandon" then state.note = "Stage completion changed; synchronizing"; return end
            action = checked
        end
        if action.key == "DungeonShopBuy" and not ({support = true, respite = true, buff = true})[action.args[1]] then
            error("Unsupported merchant item")
        end
        if action.key == "DungeonEnter" then
            -- Recheck immediately before entry: a daily attempt may have recharged since the previous poll.
            s = pull()
            if not s or not live() or not state.enabled or token ~= revision then return end
            local checked, why = P.plan(s, optionsFor(s), defs, config, memory)
            if not checked or checked.key ~= "DungeonEnter" then state.note = why or "Entry state changed; rechecking"; return end
            action = checked
            memory.bossCaps = {}
            memory.lossStage, memory.lossStreak = nil, 0
            memory.lastTeam = nil
            memory.nodeLosses = {}
            memory.rerolled = false
        elseif action.key == "DungeonSlotReroll" then
            memory.rerolled = true
        elseif action.key == "DungeonDraftPick" and not state.settings.hideUI then
            api.enter() -- Advance only the native intro UI, without consuming another run.
        elseif action.key == "DungeonNodeSelect" then
            state.starting=true
            recordBattle(s, action)
        end
        if not live() or not state.enabled or token ~= revision then state.starting=false; return end
        if action.key=="DungeonEnter" and ctx.bossStarting and ctx.bossStarting() then
            lastFingerprint=nil
            nextAt=os.clock()+0.25
            return
        end
        state.starting=transition
        local ok, result = pcall(api.invoke, action.key, table.unpack(action.args))
        state.starting=false
        if transition then state.settleUntil=os.clock()+0.45 end
        if not live() then return end
        nextAt = os.clock() + 1.2
        state.lastChoice = action.note
        if ok and type(result) == "table" and result.ok ~= false then
            lastAccepted,acceptedAt = fp,os.clock()
            nextAt = acceptedAt + (if action.key=="DungeonNodeSelect" then 0.55 else 0.25)
            state.actions += 1
            state.note = action.note
            if type(result.state) == "table" then
                state.server = result.state
                trackRun(result.state,action.key=="DungeonEnter")
            elseif action.key=="DungeonEnter" or action.key=="DungeonAckEnd" then
                trackRun({ready=true},true)
            end
            if state.settings.record then
                logDecision(s, action, "auto")
                if action.key == "DungeonEnter" or action.key == "DungeonAckEnd" or action.key == "DungeonAbandon" then saveHistory() end
            end
        elseif ok and type(result) == "table" and result.ok == false then
            state.note = "Server rejected " .. action.key .. ": " .. tostring(result.reason or "unknown")
            state.lastRejection = state.note
            if action.key == "DungeonNodeSelect" then history.active = nil; saveHistory() end
            nextAt = os.clock() + math.max(3, tonumber(result.secondsLeft or result.retryAfter) or 0)
        else
            -- Re-query before deciding anything else; never blindly repeat an uncertain purchase/entry.
            uncertain = fp
            state.note = "Action unconfirmed; synchronizing before continuing"
        end
    end
    local function onSetting(key, value)
        if key == "manual" then
            previous, manualId, manualBattle = nil, nil, nil
            if not state.enabled then state.note = value and "Manual recording: waiting for dungeon UI" or "Off" end
        end
        state.settings[key] = value
        revision += 1; nextAt = 0; lastFingerprint = nil; repeats = 0
    end
    tab:AddParagraph({Title = "Dungeon automation", Content = "Drafts by ability/border/team role; keeps rear helpers and attaches supports to carries. No Robux purchases or Banish. Abandon is used only when entering your selected end stage."})
    local function toggle(id, title, key, default, description)
        local option = tab:AddToggle(id, {Title = title, Default = default, Description = description})
        option:OnChanged(function(v) onSetting(key, v == true) end)
        options[key] = option
        return option
    end
    local enable = tab:AddToggle("CCAutoDungeon", {Title = "Auto Dungeon", Default = false})
    local hideOption = tab:AddToggle("CCDungeonHideUI", {Title="Hide Dungeon UI", Default=false,
        Description="Hide the map, choices, popups and dungeon fights while Auto Dungeon runs."})
    local function updateVisibility()
        if not ctx.visibility then return end
        local watching=state.enabled and live()
        local ok,err=pcall(ctx.visibility, watching and state.settings.hideUI and not state.halted, native, watching)
        if not ok then
            pcall(ctx.visibility,false,native,false)
            state.settings.hideUI=false
            warn("[CC Dungeon UI] "..tostring(err))
        end
    end
    options.hideUI=hideOption
    hideOption:OnChanged(function(v)
        state.settings.hideUI=v==true
        updateVisibility()
    end)
    runSummary = tab:AddParagraph({Title="Run results • Last 20", Content="Loading run results"})
    options.enabled = enable
    enable:OnChanged(function(v)
        previous, manualId, manualBattle = nil, nil, nil
        state.enabled = v == true; state.halted = false
        updateVisibility()
        state.ownsCombat = false; travelled = false
        revision += 1; nextAt = 0; lastFingerprint = nil; repeats = 0
        state.note = if state.enabled then "Synchronizing dungeon" else "Off (current battle continues)"
        if not state.enabled and state.settings.record then saveHistory() end
    end)
    toggle("CCDungeonProtectDaily", "Protect daily attempts", "protect", true,
        "Resume existing runs. Start a new run only when the server says Endless is next and daily attempts are zero.")
    toggle("CCDungeonTravel", "Auto travel and reopen dungeon", "travel", true)
    local dungeonNames = { ["Magical Leyline"] = "MagicalLeyline", ["Dragon's Den"] = "DragonsDen" }
    local dungeonOption = tab:AddDropdown("CCDungeonMap", {Title = "Dungeon", Values = {"Magical Leyline", "Dragon's Den"}, Default = 1})
    dungeonOption:OnChanged(function(v) onSetting("dungeon", dungeonNames[v] or "MagicalLeyline") end)
    options.dungeon = dungeonOption
    local levelOption = tab:AddSlider("CCDungeonBossLevel", {Title = "Maximum boss level", Default = 4, Min = 1, Max = 4, Rounding = 0})
    levelOption:OnChanged(function(v) memory.bossCaps = {}; onSetting("bossLevel", math.clamp(math.floor(v), 1, 4)) end)
    options.bossLevel = levelOption
    toggle("CCDungeonPush", "Endless: push past Stage 5", "push", true,
        "Climb until defeat. Ignore End on entering stage in Endless. Boss level caps: 3 / 2 / 1 from Stage 3 onward.")
    toggle("CCDungeonStrongStart","Stage 5+: strongest first","strongStart",true,
        "Endless push only. Start normal fights with the strongest healthy attacker. Turn off for conservative opening order.")
    depthSummary=tab:AddParagraph({Title="Endless depth",Content="Waiting for an Endless run"})
    local endOption = tab:AddInput("CCDungeonEndOnStage", {Title = "End on entering stage",
        Description = "Ignored in Endless push mode. Otherwise 4 ends on entering stage 4. 0 disables Auto End.",
        Default = "0", Placeholder = "0, 1, 2, 3, 4, 5, ...", Finished = true})
    endOption:OnChanged(function(v)
        local n = tonumber(v)
        if n and n == n and n >= 0 and n <= 9999 then onSetting("endAt", math.floor(n)) end
    end)
    options.endAt = endOption
    for _, row in ipairs({{"feature", "Feature Fate", config.SLOT_FEATURES}, {"pack", "Pack Fate", config.SLOT_PACKS},
        {"weather", "Weather Fate", config.SLOT_WEATHERS}}) do
        local key = row[1]
        local labels = {animeGame = "Game", monochrome = "Monochrome", tagteam = "Tag-Team", villain = "Villain",
            limited = "Limited Event", raid = "Raid Cards", worldTower = "World Boss + Tower", bosses = "Boss + Hidden Boss",
            GreatCataclysm = "Great Cataclysm", ["Celestial'sDomain"] = "Celestial's Domain"}
        local values, reverse = {}, {}
        for _, value in ipairs(row[3] or {}) do
            local label = labels[value] or value; table.insert(values, label); reverse[label] = value
        end
        local option = tab:AddDropdown("CCDungeonFate_" .. key, {Title = row[2] .. " preferences", Values = values, Multi = true, Default = {}})
        option:OnChanged(function(v)
            local selected = {}
            for label, on in pairs(v or {}) do if on and reverse[label] then selected[reverse[label]] = true end end
            state.settings.fates[key] = selected; revision += 1
        end)
        options["fate_" .. key] = option
    end
    tab:AddParagraph({Title = "Fate rerolls", Content = "Empty preferences use card ratings. One free opening reroll targets the largest improvement. Selected preferences take priority."})
    tab:AddParagraph({Title = "Team and route", Content = "Automatic carry, rear helper and support selection. Stage 2: seek elites when healthy, recover before the boss. Stage 3+: avoid elites and seek campfires. Injuries lower boss difficulty. Endless push builds a third carry after two Chronicle attackers."})
    toggle("CCDungeonRecord", "Record dungeon history", "record", true,
        "Save choices, offers, teams, Fates and battle results locally. Export the file for manual review; ratings never change automatically.")
    toggle("CCDungeonManual", "Record Manual Runs", "manual", false,
        "Observe dungeon UI changes while Auto Dungeon is off. Works independently of automatic history. Export both with Export dungeon history.")
    summary = tab:AddParagraph({Title = "Dungeon status", Content = "Off"})
    historySummary = tab:AddParagraph({Title = "History status", Content = "Loading local history"})
    function state.exportHistory()
        local exported = folder .. "/dungeon-history-export.json"
        if saveHistory(true) then
            local copy = table.clone(history); copy.seen = nil; copy.endlessDepth=stats.depth
            local ok, err = pcall(writefile, exported, http:JSONEncode(copy))
            state.storage = if ok then "Attach workspace/" .. exported .. " in chat." else "Export failed: " .. tostring(err)
            render(true)
            return {ok = ok, path = if ok then exported else nil, error = if ok then nil else tostring(err)}
        end
        render(true)
        return {ok = false, error = state.storage}
    end
    tab:AddButton({Title = "Export dungeon history", Callback = state.exportHistory})
    tab:AddButton({Title = "Reset dungeon history", Callback = function()
        previous, manualId, manualBattle = nil, nil, nil
        history = emptyHistory()
        memory.bossCaps = {}; saveHistory(true); render(true)
    end})
    tab:AddButton({Title = "Refresh dungeon status", Callback = function() pull(); render(true) end})
    function state.configure(args)
        for key, value in pairs(args) do
            if key ~= "enabled" and options[key] then options[key]:SetValue(value) end
        end
        if args.enabled ~= nil then enable:SetValue(args.enabled == true) end
    end
    function state.status()
        local s, r = state.server or {}, state.server and state.server.run
        return {enabled = state.enabled, halted = state.halted, note = state.note, ownsCombat = state.ownsCombat, runStats=totals(),endlessDepth=depthTotals(),push=state.settings.push,
            attempts = s.attempts, endlessNext = s.endlessNext, actions = state.actions,
            stage = r and r.stage, lives = r and r.lives, inFight = r and r.inFight, lastChoice = state.lastChoice,
            manual = state.settings.manual, decisions = #history.decisions, recordedBattles = history.battles, storage = state.storage, bossCaps = memory.bossCaps,
            endOnStage = if state.settings.push and r and r.endless then 0 else state.settings.endAt, bossLevel = state.settings.bossLevel,
            selectedDungeon = state.settings.dungeon, fates = state.settings.fates,
            protectDaily = state.settings.protect, lastRejection = state.lastRejection}
    end
    table.insert(ctx.cleanup, function()
        state.enabled = false; state.ownsCombat = false; revision += 1
        updateVisibility()
        if state.settings.record then saveHistory() end
    end)
    task.spawn(function()
        while live() do
            setthreadidentity(8)
            local ok, err = pcall(tick)
            if not ok then
                state.starting=false
                if state.enabled then halt("Dungeon paused: " .. tostring(err))
                else state.note = "Manual recording error: " .. tostring(err) end
                warn("[CC Dungeon] " .. tostring(err))
            end
            if state.settings.hideUI then updateVisibility() end
            render(false)
            local delay = if state.enabled then 1.2 elseif state.settings.manual then 0.25 else 3
            if state.enabled and not state.halted and nextAt>os.clock() then
                delay=math.clamp(nextAt-os.clock(),0.05,1.2)
            end
            task.wait(delay)
        end
    end)
    render(true)
    return state
end
