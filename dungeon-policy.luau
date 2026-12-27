-- Pure dungeon decisions. Embedded into multi-boss-fluent.luau by tools/sync-dungeon.py.
local P = {}
local borders = {Base = 0, Gold = 1, Magmatic = 2, Abyssal = 3, Mystic = 4, Chronicle = 5}
local carryRatings = { ["Chimera King"] = 310, ["The Struggler"] = 305,
    ["Blood Reaper"] = 285, ["Golden Girl"] = 280, ["Chairzen"] = 270,
    ["Dragon Witch"] = 270, ["The First Emperor"] = 265, ["Reborn King"] = 255 }
local rearRatings = { ["Kessoku Guitarists"] = 310, ["Cinderella Gray"] = 300,
    ["Guardian Of Secrets"] = 295, ["Mother Shadow"] = 270,
    ["Celeb 17"] = 245, ["Celeb 17 (Unsealed)"] = 245 }
local supportRatings = { ["Witch of Envy"] = 310, ["Magic Library"] = 295,
    ["Ninja Mice"] = 280, ["Cavalry Captain"] = 265, ["Calligraphy Brush"] = 250 }
local function norm(s) return tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", "") end
function P.priorityList(text)
    local result = {}
    local rank = 0
    for name in tostring(text or ""):gmatch("[^,\n]+") do
        local key = norm(name)
        if key ~= "" and not result[key] then result[key] = math.max(230, 330 - rank * 10); rank += 1 end
    end
    return result
end
function P.recordBattleResult(history, battle, won)
    if type(won) ~= "boolean" or not battle or history.seen[battle.key] then return false end
    history.seen[battle.key] = true
    history.battles = (history.battles or 0) + 1
    table.insert(history.recent, {source = battle.source, runId = battle.runId, node = battle.node, key = battle.key, won = won, dungeon = battle.dungeon,
        stage = battle.stage, encounter = battle.encounter, level = battle.level,
        team = battle.team, fates = battle.fates, cards = battle.cards,
        livesBefore = battle.lives, livesAfter = battle.livesAfter,
        deckAfter = battle.deckAfter, supportsAfter = battle.supportsAfter})
    while #history.recent > 50 do table.remove(history.recent, 1) end
    -- Bound persisted deduplication; recent battle keys are enough to reconcile a reload.
    if history.battles % 100 == 0 then
        table.clear(history.seen)
        for _, row in ipairs(history.recent) do history.seen[row.key] = true end
    end
    return true
end
function P.definition(card, defs)
    if type(card) ~= "table" then card = {id = card} end
    return defs[tonumber(card.id)] or defs[tostring(card.id)] or card
end
function P.rear(card, defs)
    local d = P.definition(card, defs)
    if d.type == "Support" or card.kind == "sup" then return false end
    if rearRatings[d.name] then return true end
    local desc = norm(d.abilityDesc)
    return desc:find("before every ally turn", 1, true) ~= nil
        or ((desc:find("off field", 1, true) or desc:find("off-field", 1, true))
            and (desc:find("ally", 1, true) or desc:find("allies", 1, true))) ~= nil
end
function P.border(card)
    return math.clamp(math.max(tonumber(card.up) or 0, borders[card.border or "Base"] or 0), 0, 5)
end
function P.score(card, defs, opts, deck, includeHP)
    local d = P.definition(card, defs)
    local support = card.kind == "sup" or d.type == "Support"
    local helper = not support and P.rear(card, defs)
    local text = norm(d.abilityDesc)
    local score = 100
    -- Modest fallback bonuses are heuristics, not a claim of a verified tier list.
    for _, term in ipairs({"heal", "revive", "shield", "damage reduction", "lifesteal", "stun", "all enemies"}) do
        if text:find(term, 1, true) then score += 15 end
    end
    score = (if support then supportRatings[d.name] else if helper then rearRatings[d.name] else carryRatings[d.name]) or score
    local custom = if support then opts.supportPriority else if helper then opts.rearPriority else opts.carryPriority
    local override = P.priorityList(custom)[norm(d.name)]
    score = override or score
    score *= 1 + P.border(card) * 0.15
    if includeHP then
        if card.dead == true or (tonumber(card.hp) or 1) <= 0 then return -1 end
        score *= 0.6 + 0.4 * math.clamp(tonumber(card.hp) or 1, 0, 1)
    end
    if deck then
        local same, helpers = 0, 0
        for _, c in ipairs(deck) do
            if tostring(c.id) == tostring(card.id) then same += 1 end
            if P.rear(c, defs) then helpers += 1 end
        end
        score /= 1 + same * (if helper then 0.8 else 0.3)
        if helper and helpers >= (opts.rearSlots or 1) then score *= 0.7 end
    end
    return score
end
function P.fateSlot(run, opts)
    for _, key in ipairs({"feature", "pack", "weather"}) do
        local selected = opts.fates and opts.fates[key] or {}
        local has = false
        for _, on in pairs(selected) do if on then has = true; break end end
        if has and not selected[(run.slots or {})[key]] then return key end
    end
    return nil
end
function P.team(run, defs, opts, boss)
    local combat, rear, supports = {}, {}, {}
    for i, c in ipairs(run.deck or {}) do
        if c.dead ~= true and (tonumber(c.hp) or 1) > 0 then
            local list = if P.rear(c, defs) then rear else combat
            table.insert(list, {i = i, c = c, score = P.score(c, defs, opts, nil, true)})
        end
    end
    local function best(a, b) return a.score == b.score and a.i < b.i or a.score > b.score end
    table.sort(combat, best); table.sort(rear, best)
    local chosen = {}
    local reserve = math.min(opts.rearSlots or 1, #rear, 4)
    local take = math.min(5 - reserve, #combat)
    for i = 1, take do table.insert(chosen, combat[i]) end
    for i = 1, math.min(5 - #chosen, #rear) do table.insert(chosen, rear[i]) end
    -- If there were not enough rear helpers, fill the remaining slots with live attackers.
    for i = take + 1, #combat do
        if #chosen >= 5 then break end
        local c = combat[i]
        local exists = false
        for _, v in ipairs(chosen) do if v.i == c.i then exists = true end end
        if not exists then table.insert(chosen, c) end
    end
    table.sort(chosen, function(a, b)
        local ar, br = P.rear(a.c, defs), P.rear(b.c, defs)
        if ar ~= br then return not ar end
        if ar then return best(a, b) end
        if not boss then
            local function opener(c)
                local n = P.definition(c, defs).name
                return n == "The Struggler" or n == "Chimera King"
            end
            local ao, bo = opener(a.c), opener(b.c)
            if ao ~= bo then return ao end
        end
        if a.score == b.score then return a.i < b.i end
        return if boss then a.score > b.score else a.score < b.score
    end)
    for i, c in ipairs(run.supDeck or {}) do
        if c.dead ~= true then table.insert(supports, {i = i, score = P.score(c, defs, opts)}) end
    end
    table.sort(supports, best)
    local targets = table.clone(chosen)
    table.sort(targets, function(a, b)
        local ar, br = P.rear(a.c, defs), P.rear(b.c, defs)
        if ar ~= br then return not ar end
        return best(a, b)
    end)
    local payload = {atk = {0, 0, 0, 0, 0}, sup = {}}
    for i, v in ipairs(chosen) do payload.atk[i] = v.i end
    for i, support in ipairs(supports) do
        if not targets[i] then break end
        for slot, v in ipairs(chosen) do
            if v.i == targets[i].i then payload.sup[slot] = support.i; break end
        end
    end
    return payload
end
function P.sameTeam(a, b)
    a, b = a or {}, b or {}
    for i = 1, 5 do
        if (tonumber((a.atk or {})[i]) or 0) ~= (tonumber((b.atk or {})[i]) or 0) then return false end
        if (tonumber((a.sup or {})[i] or (a.sup or {})[tostring(i)]) or 0)
            ~= (tonumber((b.sup or {})[i] or (b.sup or {})[tostring(i)]) or 0) then return false end
    end
    return true
end
function P.pick(offer, run, defs, opts, support)
    local deck = if support then run.supDeck or {} else run.deck or {}
    local cap = tonumber(if support then run.supDeckCap else run.deckCap) or 10
    local helpers, attackers = 0, 0
    if not support then
        for _, c in ipairs(deck) do
            if P.rear(c, defs) then helpers += 1 else attackers += 1 end
        end
    end
    local needRear = not support and attackers > 0 and helpers < (opts.rearSlots or 1)
    local needCarry = not support and #deck > 0 and attackers == 0
    local neededIdx, neededScore, neededCard
    local bestIdx, bestScore, bestCard
    for i, raw in ipairs(offer.offers or {}) do
        local card = if type(raw) == "table" then table.clone(raw) else {id = raw}
        card.kind = if support then "sup" else "atk"
        card.border = card.border or (offer.borders or {})[i] or (if support then "Abyssal" else "Base")
        local score = P.score(card, defs, opts, deck)
        if not bestScore or score > bestScore then bestIdx, bestScore, bestCard = i, score, card end
        if ((needRear and P.rear(card, defs)) or (needCarry and not P.rear(card, defs)))
            and (not neededScore or score > neededScore) then neededIdx, neededScore, neededCard = i, score, card end
    end
    if neededIdx then bestIdx, bestScore, bestCard = neededIdx, neededScore, neededCard end
    if not bestIdx then return nil, "No readable card offers" end
    local payload = {offerId = offer.offerId, option = bestIdx}
    if #deck >= cap then
        local replace, lowest
        for i, c in ipairs(deck) do
            if (support or (P.border(c) == 0 and not P.rear(c, defs))) then
                local score = P.score(c, defs, opts)
                if not lowest or score < lowest then replace, lowest = i, score end
            end
        end
        if not replace or (not neededIdx and bestScore <= lowest) then
            payload.option = 0
            return payload, "Skip: keep upgraded cards and rear helpers"
        end
        payload.replaceIdx = replace
    end
    return payload, (if neededIdx then if needRear then "Fill rear helper slot: " else "Fill carry slot: " else "Pick ")
        .. tostring(P.definition(bestCard, defs).name or bestCard.id)
        .. " | ability / border / team role"
end
function P.path(run)
    local nodes, memo, visiting = run.nodes or {}, {}, {}
    local function evaluate(id, depth)
        if memo[id] then return memo[id] end
        if visiting[id] or depth > 30 then return {-1, -999, -999} end
        local n = nodes[id]
        if not n then return {-1, -999, -999} end
        if n.t == "boss" then return {0, 0, 0} end
        visiting[id] = true
        local best = {-1, -999, -999}
        local edges = n.edges or {}
        local function better(a, b)
            for i = 1, 3 do if a[i] ~= b[i] then return a[i] > b[i] end end
            return false
        end
        for _, nextId in ipairs(edges) do
            local rest = evaluate(nextId, depth + 1)
            local shopBeforeBoss = n.t == "shop" and nodes[nextId] and nodes[nextId].t == "boss"
            local score = {math.max(rest[1], if shopBeforeBoss then 1 else 0),
                rest[2] - (if n.t == "elite" then 1 else 0),
                rest[3] + (if n.t == "mystery" then 2 else if n.t == "shop" or n.t == "rest" then 1 else 0)}
            if better(score, best) then best = score end
        end
        visiting[id] = nil; memo[id] = best
        return best
    end
    local bestId, bestScore
    for _, id in ipairs(run.reachable or {}) do
        local s = evaluate(id, 0)
        local better = not bestScore
        if bestScore then
            for i = 1, 3 do if s[i] ~= bestScore[i] then better = s[i] > bestScore[i]; break end end
        end
        if better then bestId, bestScore = id, s end
    end
    return bestId
end
function P.shop(run, config)
    local buys, coins = (run.shop or {}).buys or {}, tonumber(run.coins) or 0
    local function can(key, cap)
        local item = (config.SHOP_ITEMS or {})[key]
        local cost = if type(item) == "table" then tonumber(item.cost or item.price) else tonumber(item)
        return cost and cost > 0 and coins >= cost and (not cap or (tonumber(buys[key]) or 0) < cap)
    end
    if can("support", 2) then return "support" end
    local hurt = false
    for _, c in ipairs(run.deck or {}) do if c.dead == true or (tonumber(c.hp) or 1) < 1 then hurt = true end end
    if hurt and can("respite") then return "respite" end
    local lastStage = tonumber(run.endAt)
    if lastStage and lastStage > 0 then lastStage -= 1 end
    if not lastStage or lastStage <= 0 then lastStage = if not run.endless then config.STAGES or 3 else nil end
    if lastStage and (tonumber(run.stage) or 1) >= lastStage and can("buff", config.BUFF_BUY_CAP or 8) then return "buff" end
    return nil
end
function P.plan(state, opts, defs, config, memory)
    if type(state) ~= "table" or state.enabled ~= true or state.ready == false then return nil, "Dungeon not ready" end
    local run = state.run
    local function action(key, args, note) return {key = key, args = args or {}, note = note} end
    if not run then
        if opts.protect and ((tonumber(state.attempts) or -1) ~= 0 or state.endlessNext ~= true or state.attemptsInfinite == true) then
            return nil, "Daily attempts protected: waiting for Endless (" .. tostring(state.attempts or "?") .. " left)"
        end
        for _, d in ipairs(state.dungeons or {}) do
            if d.key == opts.dungeon and d.unlocked == true then return action("DungeonEnter", {d.key}, "Start " .. d.displayName) end
        end
        return nil, "Selected dungeon is locked or unavailable"
    end
    if run.inFight then return nil, "Dungeon battle in progress" end
    if run.concluded then
        if (tonumber(state.pendingGen) or 0) > 0 then return action("DungeonClaimGen", {}, "Claim earned generation") end
        return action("DungeonAckEnd", {}, "Finish run; continue automatically")
    end
    local endAt = math.clamp(math.floor(tonumber(opts.endAt) or 0), 0, 9999)
    if endAt > 0 and (tonumber(run.stage) or 0) >= endAt then
        return action("DungeonAbandon", {}, "End on entering stage " .. endAt .. "; keep earned rewards")
    end
    if run.pendingReward then
        local target, highest
        for i, c in ipairs(run.deck or {}) do
            if (tonumber(c.up) or 0) < #(config.BORDER_ORDER or {1,2,3,4,5,6}) - 1 then
                local score = P.score(c, defs, opts)
                if not highest or score > highest then target, highest = i, score end
            end
        end
        return action("DungeonRewardPick", {{option = "upgrade", target = target}}, "Upgrade highest-rated card")
    end
    if type(run.pendingHand) == "table" then
        local payload, note = P.pick(run.pendingHand, run, defs, opts, run.pendingHand.kind == "sup")
        if not payload then return nil, note end
        return action("DungeonHandPick", {payload}, note)
    end
    if run.draft and (tonumber(run.draft.remaining) or 0) > 0 then
        if #(run.deck or {}) == 0 and run.slots and run.slotRerollUsed ~= true then
            local slot = P.fateSlot(run, opts)
            if slot then return action("DungeonSlotReroll", {slot}, "Free Fate reroll: " .. slot) end
        end
        local payload, note = P.pick(run.draft, run, defs, opts, false)
        if not payload then return nil, note end
        return action("DungeonDraftPick", {payload}, note)
    end
    local current = run.current and (run.nodes or {})[run.current]
    if current and current.t == "mystery" and #(run.reachable or {}) == 0 then
        if current.outcome == "fortuna" then
            local slot = P.fateSlot(run, opts)
            return action("DungeonMysteryAction", {if slot then {action = "reroll", slot = slot} else {action = "skip"}},
                if slot then "Fortuna: reroll " .. slot else "Fortuna: keep preferred Fates")
        elseif current.outcome == "pandora" then
            return action("DungeonMysteryAction", {{action = "skip"}}, "Pandora: preserve drafted cards")
        end
    end
    if current and current.t == "rest" and current.used ~= true then
        return action("DungeonRestPick", {{option = "team"}}, "Rest: heal team")
    end
    if type(run.shop) == "table" then
        local shopRun = table.clone(run); shopRun.endAt = endAt
        local item = P.shop(shopRun, config)
        if item then return action("DungeonShopBuy", {item, 0}, "Merchant: " .. item) end
    end
    local nodeId = P.path(run)
    if not nodeId then return nil, "Waiting for reachable nodes / server update" end
    local node = (run.nodes or {})[nodeId]
    if not node then return nil, "Unreadable dungeon node" end
    if node.t == "normal" or node.t == "elite" or node.t == "boss" or node.t == "mystery" then
        local team = P.team(run, defs, opts, node.t == "boss")
        if team.atk[1] == 0 then return nil, "No living attack cards; manual recovery required" end
        if not P.sameTeam(team, run.team) then return action("DungeonSetTeam", {team}, "Rebuild team: carry + rear helpers + attached supports") end
    end
    local difficulty = math.clamp(tonumber(opts.bossLevel) or 5, 1, 5)
    if memory.bossCaps and memory.bossCaps[run.stage or 1] then difficulty = math.min(difficulty, memory.bossCaps[run.stage or 1]) end
    local payload = {nodeId = nodeId}
    if node.t == "boss" then payload.difficulty = difficulty end
    return action("DungeonNodeSelect", {payload}, "Choose " .. node.t .. (if node.t == "boss" then " level " .. difficulty else ""))
end
return P
