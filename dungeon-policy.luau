-- Pure dungeon decisions. Embedded into multi-boss-fluent.luau by tools/sync-dungeon.py.
local P = {}
local borders = {Base = 0, Gold = 1, Magmatic = 2, Abyssal = 3, Mystic = 4, Chronicle = 5}
local carryRatings = { ["Chimera King"] = 310, ["The Struggler"] = 305,
    ["Blood Reaper"] = 340, ["Golden Girl"] = 336, ["Chairzen"] = 270,
    ["Dragon Witch"] = 270, ["Reborn King"] = 255,
    ["White Reaper"] = 324, ["Slime God"] = 305, ["Lost From Light"] = 300,
    ["Lord of Mysteries"] = 276, ["Monkey King"] = 295, ["Hunter Chairman"] = 278,
    ["Planet Devourer"] = 252, ["The Dealer"] = 250, ["Strongest Man"] = 245,
    ["The First Emperor"] = 303, ["Divine General"] = 190, ["State Alchemists"] = 306, ["Cosmic Entity"] = 355,
    ["God of Geo"] = 282, ["The Visionary"] = 275, ["Noir"] = 345,
    ["Fire Fist"] = 333, ["Trickster"] = 331, ["Spy Couple"] = 312, ["Stellar Idol"] = 311,
    ["Rank 1 Hero"] = 288, ["Shining One"] = 310, ["Ice Queen"] = 256, ["Omni King"] = 286,
    ["The Lie Eater"] = 244, ["Sorcerer Hunter"] = 234, ["All Seer"] = 225,
    ["Cyber Punk"] = 225, ["Pantera"] = 212, ["Smartest Scientist"] = 205,
    ["Sand Ninja"] = 162, ["Psychic Girl"] = 155, ["Steel Spider"] = 90 }
local rearRatings = { ["Storm Dragon"] = 265, ["Child of War"] = 268, ["Team Seven"] = 338, ["Masterias Sol"] = 335, ["Final Boss"] = 290,
    ["Double seven"] = 220, ["Destiny"] = 230, ["Kessoku Guitarists"] = 310, ["Cinderella Gray"] = 300,
    ["Desert Warlord"] = 318, ["Fairy Queen"] = 282, ["Partner Killer"] = 276,
    ["Japan's Defense"] = 280, ["Guardian Of Secrets"] = 305, ["Mother Shadow"] = 270,
    ["Celeb 17"] = 245, ["Celeb 17 (Unsealed)"] = 245 }
local supportRatings = { ["Mysterious Elixir"] = 235,
    ["Raccoon"] = 215, ["Holy Sword"] = 185, ["Death Surgeon"] = 160, ["Witch of Envy"] = 310, ["Magic Library"] = 295,
    ["Ninja Mice"] = 280, ["Cavalry Captain"] = 265, ["Calligraphy Brush"] = 250 }
local function norm(s) return tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", "") end
function P.recordBattleResult(history, battle, won)
    if type(won) ~= "boolean" or not battle or history.seen[battle.key] then return false end
    history.seen[battle.key] = true
    history.battles = (history.battles or 0) + 1
    table.insert(history.recent, {source = battle.source, runId = battle.runId, node = battle.node, key = battle.key, won = won, dungeon = battle.dungeon,
        stage = battle.stage, encounter = battle.encounter, level = battle.level,
        version = battle.version, endless = battle.endless, stageAfter = battle.stageAfter,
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
-- Exclude team bleed, hits redirected onto allies and supports that charge
-- the attached attacker HP. Self-only costs and stat transfers remain eligible.
local allyCosts={
    [1000000137]="Vampire Woman", [1000000341]="Vampire Woman (Unsealed)",
    [1000000089]="White Falcon", [1000000266]="White Falcon (Unsealed)",
    [1000000083]="Chimera Puppeteer",
    [1000000908]="Spirit Fox", [1000000060]="Alchemy Circle",
}
local excludedNames={}
for _,name in pairs(allyCosts) do excludedNames[norm(name)]=true end
local function excluded(card,defs)
    local id=tonumber(if type(card)=="table" then card.id else card)
    if allyCosts[id] then return true end
    return excludedNames[norm(P.definition(card,defs or {}).name)]==true
end
local function usableSupportCount(run,defs)
    local count=0
    for _,c in ipairs(run.supDeck or {}) do
        if not excluded(c,defs) and (type(c)~="table" or not c.dead) then count+=1 end
    end
    return count
end
local function retreatOpener(card, defs)
    local d = P.definition(card, defs)
    if d.name == "Hamon Practitioners" then return true end
    if d.name == "Apprentice Mage" or d.name == "Sung Sung Sung Jin Woo" then return true end
    if norm(d.abilityDesc):find("first fatal hit, run to the end of the deck",1,true) then return true end
    local entry = norm(d.abilityDesc):match("on entry[^%.]*")
    return entry and (entry:find("move to the end of the deck",1,true)
        or entry:find("move to the end of your deck",1,true)) ~= nil
end
function P.rear(card, defs)
    local d = P.definition(card, defs)
    if d.type == "Support" or card.kind == "sup" then return false end
    if retreatOpener(card, defs) then return false end
    if rearRatings[d.name] then return true end
    local desc = norm(d.abilityDesc)
    return desc:find("before every ally turn", 1, true) ~= nil
        or (desc:find("after every ally turn", 1, true) ~= nil and not desc:find("fatal hit", 1, true))
        or (desc:find("on battle start", 1, true) ~= nil and (desc:find("grant all allies", 1, true) ~= nil
            or desc:find("buff your team", 1, true) ~= nil))
        or ((desc:find("off field", 1, true) or desc:find("off-field", 1, true))
            and (desc:find("ally", 1, true) or desc:find("allies", 1, true))) ~= nil
end
function P.border(card)
    return math.clamp(math.max(tonumber(card.up) or 0, borders[card.border or "Base"] or 0), 0, 5)
end
local function abilityScore(card, defs)
    local d = P.definition(card, defs)
    local support = card.kind == "sup" or d.type == "Support"
    local helper = not support and P.rear(card, defs)
    local text = norm(d.abilityDesc)
    -- Separate repeated sustain, mitigation and damage from one-time entry/death effects.
    local function has(term) return text:find(term, 1, true) ~= nil end
    local score = 100
    local repeatable = has("every turn") or has("every other turn") or has("each turn") or has("every 2 turns")
    local sustain = has("heal ") or has("heals ") or has("lifesteal") or has("gain max hp")
    local defense = has("shield") or has("damage reduction") or has("redirect") or has("dodge")
    local offense = has("bonus dmg") or has("additional attack") or has("follow up") or has("x damage")
        or has("more damage") or has("attack again") or has("double attack")
    if sustain then score += if repeatable then 62 else 31 end
    if defense then score += 40 end
    if offense then score += if repeatable then 54 else 32 end
    if has("first fatal hit") or has("revive") then score += 40 end
    if has("stun") or has("seal") or has("reduce their dmg") then score += 28 end
    if has("all enemies") or has("all enemy cards") then score += 24 end
    if (sustain or defense) and offense then score += 32 end
    if has("permanently") or has("after every kill") then score += 20 end
    if has("on death") and not support then score -= 18 end
    if has("sacrifice") and not sustain then score -= 20 end
    if helper then score += 65 end
    score = (if support then supportRatings[d.name] else if helper then rearRatings[d.name] else carryRatings[d.name]) or score
    return score
end
-- Neko's observations are priors, not individual win probabilities.
local function pushing(run,opts)
    return opts and opts.push and run.endless==true
end
local deepRatings={["State Alchemists"]=326,["The Last Vampire"]=309,["Celeb 17"]=342,["Desert Warlord"]=348,["Fairy Queen"]=316,
    ["Queen Of Nazarick"]=322,["Sorcerer King"]=287,["Blue Judas"]=275,["Double seven"]=291,
    ["Guardian Of Secrets"]=332,["Sovereign of Dawn"]=329,["Magic Emperor"]=317,["Buddha Admiral"]=310,["Blue Judas (Serious)"]=282}
local function anchors(run,defs)
    local list={}
    for i,c in ipairs(run.deck or {}) do
        if excluded(c,defs) or P.rear(c,defs) or retreatOpener(c,defs) then continue end
        local name=P.definition(c,defs).name
        local tier=P.border(c)
        local rating=deepRatings[name] or abilityScore(c,defs)
        if rating<275 then continue end
        local hp=if c.dead then 0 else math.clamp(tonumber(c.hp) or 1,0,1)
        local bonus=if tier==5 then 130 elseif tier>=2 then tier*21 else tier*4
        table.insert(list,{i=i,name=name,hp=hp,tier=tier,score=rating+bonus})
    end
    table.sort(list,function(a,b)return a.score>b.score or (a.score==b.score and a.i<b.i) end)
    return list
end
local function coreSize(run,pair)
    return math.min(if (run.stage or 1)>=4 then 3 else 2,#pair)
end
local function pushReward(run,defs,config,cap)
    local pair=anchors(run,defs)
    local stage=run.stage or 1
    local heal=(tonumber(run.respiteLeft) or 0)>0
    local revive=(tonumber(run.reviveLeft) or config.REVIVE_REWARD_PER_STAGE or 0)>0
    local function choice(option,v)
        return {key="DungeonRewardPick",args={{option=option,target=v.i}},note=option.." | "..v.name}
    end
    if heal then
        for i=1,coreSize(run,pair) do
            local v=pair[i]
            if v.hp>0 and v.hp<0.4 then return choice("respite",v) end
        end
    end
    if revive then
        for i=1,coreSize(run,pair) do
            if pair[i].hp==0 and run.deck[pair[i].i].dead then return choice("revive",pair[i]) end
        end
    end
    if heal then
        local limit=if stage>=3 then 0.82 elseif stage==2 then 0.65 else 0.45
        for i=1,coreSize(run,pair) do
            local v=pair[i]
            if v.hp>0 and v.hp<limit then return choice("respite",v) end
        end
    end
    local live=0
    for _,v in ipairs(run.deck or {}) do
        if not excluded(v,defs) and not v.dead and (v.hp or 1)>0 then live+=1 end
    end
    if live<5 and revive then return end
    for i=1,coreSize(run,pair) do
        local v=pair[i]
        if i==3 and (pair[1].tier<cap or pair[2].tier<cap) then break end
        if v.hp>=0.5 and v.tier<cap then return choice("upgrade",v) end
    end
end
local function pairSupports(payload,targets,supports,run,defs)
    -- Assign to the strongest healthy attackers first. A stable tie keeps the current pairing.
    local used={}
    for rank,target in ipairs(targets) do
        local slot=table.find(payload.atk,target.i)
        local name=P.definition(target.c,defs).name
        local bestId,high=nil,-math.huge
        for _,v in ipairs(supports) do
            if used[v.i] then continue end
            local support=P.definition(run.supDeck[v.i],defs).name
            local score=v.score
            if support=="Witch of Envy" and rank==1 then score+=1000 end
            if support=="Magic Library" and (name=="Noir" or name=="Cosmic Entity") then score+=75 end
            if support=="Ninja Mice" and (name=="Golden Girl" or name=="Blood Reaper" or name=="Blue Judas") then score+=65 end
            if support=="Cavalry Captain" and slot==1 then score+=38 end
            if support=="Calligraphy Brush" and (target.c.hp or 1)<0.55 then score+=86 end
            if support=="Holy Sword" and slot<#targets and rank>2 then score+=78 end
            if payload.sup[slot]==v.i then score+=3 end
            if score>high then bestId,high=v.i,score end
        end
        payload.sup[slot]=bestId
        if bestId then used[bestId]=true end
    end
end

function P.score(card, defs, opts, deck, includeHP)
    if excluded(card,defs) then return -1 end
    local helper = P.rear(card, defs)
    local score = ((opts.push and deepRatings[P.definition(card,defs).name]) or abilityScore(card, defs)) * (1 + P.border(card) * 0.15)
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
        local slots = opts.rearSlots or (if #deck >= 4 then 3 else 2)
        if helper and helpers >= slots then
            local better = 0
            for _, other in ipairs(deck) do
                if P.rear(other, defs) and P.score(other, defs, opts) >= score then better += 1 end
            end
            if better >= slots then score *= 0.45 end
        end
    end
    return score
end
-- Catalogue candidate IDs by source. Actual rolls and availability are server-side.
local fatePools = {
    ["Celestial'sDomain"] = {1000000154, 1000000155, 1000000153},
    ["Graveyard"] = {1000000164, 1000000162, 1000000163},
    ["GreatCataclysm"] = {1000000147, 1000000149, 1000000148},
    ["Manga"] = {1000000161, 1000000159, 1000000160},
    ["Novel"] = {1000000157, 1000000156, 1000000158},
    ["Resurrected"] = {1000000166, 1000000165},
    ["animeGame"] = {1000000107, 1000000907, 1000000105, 1000000110, 1000000113, 1000000916, 1000000112, 1000000116, 1000000106, 1000000111, 1000000917, 1000000100, 1000000109, 1000000102, 1000000104, 1000000101, 1000000103, 1000000108, 1000000114, 1000000908, 1000000922, 1000000115},
    ["bosses"] = {1000000120, 1000000118, 1000000261, 1000000362, 1000000259, 1000000257, 1000000366, 1000000121, 1000000119, 1000000315},
    ["limited"] = {1000000234, 1000000276, 1000001208, 1000001204, 1000000359, 1000000360, 1000000335, 1000000275, 1000000237, 1000000334, 1000000277, 1000001206, 1000001205, 1000001207, 1000001212, 1000001203, 1000001213, 1000001202, 1000000238, 1000000236, 1000001211, 1000000333, 1000000235, 1000001201},
    ["monochrome"] = {1000000091, 1000000910, 1000000098, 1000000094, 1000000911, 1000000087, 1000000088, 1000000095, 1000000090, 1000000093, 1000000099, 1000000912, 1000000096, 1000000092, 1000000909, 1000000097, 1000000918, 1000000089},
    ["raid"] = {1000000306, 1000000305, 1000000354, 1000000308, 1000000304, 1000000930, 1000000929, 1000000353, 1000000355, 1000000310, 1000000931, 1000000300, 1000000311, 1000000307, 1000000928, 1000000301, 1000000309, 1000000302, 1000000303},
    ["tagteam"] = {1000000248, 1000000247, 1000000241, 1000000117, 1000000251, 1000000249, 1000000913, 1000000252, 1000000244, 1000000242, 1000000246, 1000000914, 1000000919, 1000000254, 1000000245, 1000000250, 1000000253, 1000000920, 1000000921, 1000000240, 1000000243},
    ["villain"] = {1000000329, 1000000322, 1000000325, 1000000327, 1000000328, 1000000330, 1000000326, 1000000324, 1000000321, 1000000318, 1000000317, 1000000320, 1000000323, 1000000319, 1000000923},
    ["worldTower"] = {1000000263, 1000000255, 1000000279, 1000000932, 1000000278, 1000000927, 1000000904, 1000000239, 1000000258},
}
local categories = {feature = "SLOT_FEATURES", pack = "SLOT_PACKS", weather = "SLOT_WEATHERS"}
function P.fateScores(defs, config)
    local scores = {}
    for fate, ids in pairs(fatePools) do
        local values = {}
        for _, id in ipairs(ids) do
            local card = {id = id}
            local d = P.definition(card,defs)
            if d.name and not excluded(card,defs) and not (config.POOL_EXCLUDE_NAMES or {})[d.name] then
                table.insert(values, P.score(card, defs, {}))
            end
        end
        table.sort(values, function(a,b) return a > b end)
        if values[1] then scores[fate] = values[1] + 0.5*(values[2] or 0) + 0.25*(values[3] or 0) end
    end
    return scores
end
function P.fateSlot(run, opts, config)
    local slot, wanted, gap = nil, nil, 0
    for _, key in ipairs({"feature", "pack", "weather"}) do
        local selected = opts.fates and opts.fates[key] or {}
        local has = false
        for _, on in pairs(selected) do if on then has = true; break end end
        local current = (run.slots or {})[key]
        if has and not selected[current] then return key end
        local ratings = opts.fateScores or {}
        if not has and ratings[current] then
            for _, candidate in ipairs((config or {})[categories[key]] or {}) do
                local gain = (ratings[candidate] or 0) - ratings[current]
                if gain > gap then slot, wanted, gap = key, candidate, gain end
            end
        end
    end
    return slot, wanted
end
function P.team(run, defs, opts, boss, previous, losses)
    local deep=pushing(run,opts)
    local late = (tonumber(run.stage) or 1) >= 2
    local retries = if late then (losses or 0) else 0
    local combat, rear, supports = {}, {}, {}
    for i, c in ipairs(run.deck or {}) do
        if not excluded(c,defs) and c.dead ~= true and (tonumber(c.hp) or 1) > 0 then
            local list = if P.rear(c, defs) then rear else combat
            table.insert(list, {i = i, c = c, score = P.score(c, defs, opts, nil, true)})
        end
    end
    local function best(a, b) return a.score == b.score and a.i < b.i or a.score > b.score end
    table.sort(combat, best); table.sort(rear, best)
    local advanced=deep and (run.stage or 1)>=4
    local strong=advanced and run.stage>=5 and opts.strongStart~=false
    local helpers=0
    if advanced then
        for _,name in ipairs({"Celeb 17","Desert Warlord"}) do
            for i,v in ipairs(rear) do
                if P.definition(v.c,defs).name==name then
                    helpers+=1
                    table.insert(rear,helpers,table.remove(rear,i))
                    break
                end
            end
        end
    end
    -- Reserve one opening slot without inflating the card's upgrade or support score.
    local scout
    for _,v in ipairs(combat) do
        if P.definition(v.c,defs).name=="Hamon Practitioners" then scout=v; break end
        if not scout and retreatOpener(v.c,defs) then scout=v end
    end
    local chosen = {}
    local reserve = math.min(opts.rearSlots or 1, #rear, 4)
    -- Two front carries can benefit from three distinct battle-start effects.
    if not opts.rearSlots and #rear > 0 then
        local seen = {[rear[1].c.id] = true}
        for i = 2, math.min(3,#rear) do
            local helper = rear[i]
            local displaced = combat[6-i]
            if seen[helper.c.id] or helper.score < 265 or (displaced and helper.score + 40 <= displaced.score) then break end
            reserve = i
            seen[helper.c.id] = true
        end
    end
    if advanced and not opts.rearSlots then reserve=math.max(helpers,math.min(reserve,2)) end
    local take = math.min(5 - reserve, #combat)
    if advanced and take>=3 and (strong or P.border(combat[3].c)>=3) then scout=nil end
    if deep and retries>=2 and take>=2 and #combat>take then
        -- Avoid sacrificing either core slot. Replace a third frontliner or one of three helpers.
        if take==2 and reserve>=3 then
            take+=1
        elseif take>2 and not (advanced and take==3 and P.border(combat[3].c)>=3 and (combat[3].c.hp or 1)>=0.6) then
            local replacement=combat[take+1]
            if (replacement.c.hp or 1)>=0.65 and replacement.score>=combat[take].score*0.7 then
                combat[take],combat[take+1]=replacement,combat[take]
            end
        end
    end
    if deep and take<=2 and #combat>take and scout and table.find(combat,scout)>take then scout=nil end
    if scout and take >= 2 and table.find(combat,scout)>take then
        table.remove(combat,table.find(combat,scout))
        table.insert(combat,take,scout)
    end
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
        if ar then
            local function order(v)
                local name = P.definition(v.c, defs).name
                if name == "Partner Killer" then return 0 end
                if name == "Fairy Queen" then return 2 end
                return 1
            end
            if order(a) ~= order(b) then return order(a) < order(b) end
            return best(a, b)
        end
        if not (boss or strong) then
            local function opener(c)
                local n = P.definition(c, defs).name
                return n == "The Struggler" or n == "Chimera King"
            end
            local ao, bo = opener(a.c), opener(b.c)
            if ao ~= bo then return ao end
        end
        if a.score == b.score then return a.i < b.i end
        return if boss or strong then a.score > b.score else a.score < b.score
    end)
    if deep and take>=2 then
        local front
        for i,v in ipairs(chosen) do
            if i>take then break end
            local name=P.definition(v.c,defs).name
            local hp=v.c.hp or 1
            if not (boss or strong) and (name=="Blue Judas" or name=="Blue Judas (Serious)") and hp>=0.5 then front=i; break end
            if (boss or strong) and hp>=0.55 and not front then front=i end
            if not (boss or strong) and hp>=0.6 and not front then front=i end
        end
        if front then table.insert(chosen,1,table.remove(chosen,front)) end
    end
    -- Preserve the regular opening. Change the front pair on a late retry,
    -- including when the map forces the same encounter.
    if retries > 0 and take >= 2 then
        local first, second = combat[1], combat[2]
        local swap = if boss then retries % 2 == 1 else retries % 2 == 0
        if (first.c.hp or 1) < 0.45 then
            local opener = if retries % 2 == 0 and take >= 3 and (combat[3].c.hp or 1) >= 0.45 then combat[3] else second
            if (opener.c.hp or 1) >= 0.45 then first, second = opener, first end
        elseif swap and (second.c.hp or 1) >= 0.45 then
            first, second = second, first
        end
        table.remove(chosen, table.find(chosen, first))
        table.remove(chosen, table.find(chosen, second))
        table.insert(chosen, 1, second)
        table.insert(chosen, 1, first)
    end
    local slot = scout and table.find(chosen,scout)
    if slot then table.insert(chosen,1,table.remove(chosen,slot)) end
    -- Partner Killer assists the unit immediately ahead. Keep support targeting
    -- independent of formation and keep Fairy Queen at the back.
    for slot, v in ipairs(chosen) do
        if slot >= 3 and P.definition(v.c, defs).name == "Partner Killer" then
            local strongest = 1
            for j = 2, slot-1 do
                if best(chosen[j],chosen[strongest]) then strongest = j end
            end
            if not P.rear(chosen[strongest].c,defs) and strongest ~= slot-1 then
                table.remove(chosen, slot)
                table.insert(chosen, strongest+1, v)
            end
            break
        end
    end
    for i, c in ipairs(run.supDeck or {}) do
        if not excluded(c,defs) and c.dead ~= true then table.insert(supports, {i = i, score = P.score(c, defs, opts)}) end
    end
    -- Reserve the best Witch even when a higher-border support would displace it.
    table.sort(supports, best)
    local witch
    for i, support in ipairs(supports) do
        if P.definition(run.supDeck[support.i], defs).name == "Witch of Envy" then
            witch = support.i
            table.insert(supports, 1, table.remove(supports, i))
            break
        end
    end
    local targets = table.clone(chosen)
    table.sort(targets, function(a, b)
        local ar, br = P.rear(a.c, defs), P.rear(b.c, defs)
        if ar ~= br then return not ar end
        if (a == scout) ~= (b == scout) then return b == scout end
        return best(a, b)
    end)
    local payload = {atk = {0, 0, 0, 0, 0}, sup = {}}
    for i, v in ipairs(chosen) do payload.atk[i] = v.i end
    -- Track attachments by deck index, not formation slot. Preserve a carry's
    -- support while both remain selected; fill empty positions in score order.
    local selected, assigned = {}, {}
    for i = 1, math.min(#targets,#supports) do selected[supports[i].i] = true end
    local function retain(team)
        if not team then return end
        for slot, idx in pairs(team.atk or {}) do
            local support = tonumber((team.sup or {})[slot] or (team.sup or {})[tostring(slot)])
            local destination = table.find(payload.atk, tonumber(idx))
            if destination and tonumber(idx) ~= 0 and selected[support] and not assigned[support] and not payload.sup[destination] then
                payload.sup[destination] = support
                assigned[support] = true
            end
        end
    end
    retain(run.team)
    retain(previous)
    local nextSupport = 1
    for _, target in ipairs(targets) do
        local slot = table.find(payload.atk, target.i)
        if not payload.sup[slot] then
            while supports[nextSupport] and assigned[supports[nextSupport].i] do nextSupport += 1 end
            if not supports[nextSupport] then break end
            payload.sup[slot] = supports[nextSupport].i
            nextSupport += 1
        end
    end
    -- Move Witch with the live carry, swapping only the affected pair.
    local carry = targets[1] and not P.rear(targets[1].c, defs) and table.find(payload.atk, targets[1].i)
    if carry and witch and payload.sup[carry] ~= witch then
        for slot, idx in pairs(payload.sup) do
            if idx == witch then
                payload.sup[carry], payload.sup[slot] = witch, payload.sup[carry]
                break
            end
        end
    end
    if deep then pairSupports(payload,targets,supports,run,defs) end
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
local function sustainCarry(name)
    return name=="Blood Reaper" or name=="Golden Girl"
end
local function partnerBonus(name,hasSustain)
    if hasSustain and (name=="Fire Fist" or name=="Trickster") then return 12 end
    return 0
end
function P.pick(offer, run, defs, opts, support, previous)
    local deck = if support then run.supDeck or {} else run.deck or {}
    local cap = tonumber(if support then run.supDeckCap else run.deckCap) or 10
    local helpers, attackers, alive = 0, 0, 0
    local owned, core, hasSustain={},0,false
    if not support then
        for _, c in ipairs(deck) do
            if excluded(c,defs) then continue end
            local name=P.definition(c,defs).name
            if not owned[name] and (carryRatings[name] or (pushing(run,opts) and deepRatings[name]) or 0)>=325
                and not P.rear(c,defs) then core+=1 end
            if name then owned[name]=true end
            if sustainCarry(name) then hasSustain=true end
            if not c.dead and (c.hp or 1) > 0 then alive += 1 end
            if P.rear(c, defs) then helpers += 1 else attackers += 1 end
        end
    end
    local needCosmic = not support
    if needCosmic then
        for _, c in ipairs(deck) do
            if P.definition(c,defs).name=="Cosmic Entity" then needCosmic=false; break end
        end
    end
    local needRear = not support and attackers > 0 and helpers < (opts.rearSlots or 1)
    local buildRear = not support and not opts.rearSlots and attackers >= 2 and helpers < 3
    local needCarry = not support and attackers == 0
    local needWitch = support
    if support then
        for _, c in ipairs(deck) do
            if P.definition(c,defs).name == "Witch of Envy" and not c.dead then needWitch=false; break end
        end
    end
    local neededIdx, neededScore, neededCard
    local preferredIdx, preferredScore, preferredCard
    local cosmicIdx, cosmicScore, cosmicCard
    local bestIdx, bestScore, bestCard
    local filtered=false
    for i, raw in ipairs(offer.offers or {}) do
        if excluded(raw,defs) then filtered=true; continue end
        local card = if type(raw) == "table" then table.clone(raw) else {id = raw}
        card.kind = if support then "sup" else "atk"
        card.border = card.border or (offer.borders or {})[i] or (if support then "Abyssal" else "Base")
        local score = P.score(card, defs, opts, deck)
        local name=P.definition(card,defs).name
        if not support and not owned[name] then score+=partnerBonus(name,hasSustain) end
        -- A filler or retreat opener does not fill a carry slot. Keep the full
        -- deck replacement check below even when a preferred carry appears.
        if not support and core<2 and not owned[name] and not P.rear(card,defs)
            and (carryRatings[name] or (pushing(run,opts) and deepRatings[name]) or 0)>=325
            and (not preferredScore or score>preferredScore) then
            preferredIdx,preferredScore,preferredCard=i,score,card
        end
        if buildRear and P.rear(card,defs) and (rearRatings[P.definition(card,defs).name] or 0)>=265 then
            local duplicate=false
            for _,owned in ipairs(deck) do if owned.id==card.id then duplicate=true; break end end
            if not duplicate then score+=65 end
        end
        if needCosmic and P.definition(card,defs).name=="Cosmic Entity" and (not cosmicScore or score>cosmicScore) then
            cosmicIdx, cosmicScore, cosmicCard = i, score, card
        end
        if not bestScore or score > bestScore then bestIdx, bestScore, bestCard = i, score, card end
        if ((needWitch and P.definition(card,defs).name=="Witch of Envy") or (needRear and P.rear(card, defs)) or (needCarry and not P.rear(card, defs)))
            and (not neededScore or score > neededScore) then neededIdx, neededScore, neededCard = i, score, card end
    end
    if cosmicIdx then neededIdx, neededScore, neededCard = cosmicIdx, cosmicScore, cosmicCard end
    if preferredIdx and not cosmicIdx then
        neededIdx=nil
        bestIdx,bestScore,bestCard=preferredIdx,preferredScore,preferredCard
    end
    if neededIdx then bestIdx, bestScore, bestCard = neededIdx, neededScore, neededCard end
    if not bestIdx then
        if filtered then
            if run.pendingHand==offer or #deck>=cap then
                return {offerId=offer.offerId,option=0},"Skip cards that harm allies"
            end
            return nil,"Only cards that harm allies offered. Choose manually to continue."
        end
        return nil, "No readable card offers"
    end
    local payload = {offerId = offer.offerId, option = bestIdx}
    if #deck >= cap then
        local protected = {}
        local function protect(team)
            local slots = team and (if support then team.sup else team.atk)
            for _, raw in pairs(slots or {}) do
                local idx = tonumber(raw)
                if idx and idx > 0 then protected[idx] = true end
            end
        end
        protect(run.team)
        protect(previous)
        if not next(protected) and (run.stage or 1) > 1 and run.draft and (run.draft.remaining or 0) > 0 then
            return {offerId = offer.offerId, option = 0}, "Skip: prior formation unavailable"
        end
        -- A post-fight hand can refill an empty slot. Never use this exception
        -- for stage drafts, equipped cards, upgraded cards or rear helpers.
        local depleted = not support and (run.stage or 1) >= 3 and alive < 5
            and run.pendingHand == offer and not (run.draft and (run.draft.remaining or 0) > 0)
        local replace, lowest
        for i, c in ipairs(deck) do
            if pushing(run,opts) and not support then
                local name=P.definition(c,defs).name
                if (carryRatings[name] or 0)>=325 or (deepRatings[name] or 0)>=315 then continue end
            end
            if protected[i] or (not support and P.definition(c,defs).name=="Cosmic Entity") then continue end
            local swapHelper = P.rear(c, defs) and P.rear(bestCard, defs)
            if support or (P.border(c) == 0 and (not P.rear(c, defs) or swapHelper)) then
                local score = P.score(c, defs, opts)
                if depleted and not P.rear(c, defs) and (c.dead or (c.hp or 1) <= 0) then
                    score = -1 + math.clamp(score, 0, 999) / 1000
                end
                if not lowest or score < lowest then replace, lowest = i, score end
            end
        end
        if not replace or (not neededIdx and bestScore <= lowest) then
            payload.option = 0
            return payload, "Skip: preserve active team and upgrades"
        end
        payload.replaceIdx = replace
    end
    return payload, (if cosmicIdx then "Pick primary carry: " elseif neededIdx then if needWitch then "Pick carry support: " elseif needRear then "Fill rear helper slot: " else "Fill carry slot: " else "Pick ")
        .. tostring(P.definition(bestCard, defs).name or bestCard.id)
        .. " | ability / border / team role"
end
-- Judge the five strongest attackers, including fallen ones, so healthy reserves
-- cannot hide a missing carry. Keep the original stage-one opening strategy.
local function readiness(run, defs)
    local ranked, alive = {}, 0
    for i, c in ipairs(run.deck or {}) do
        if excluded(c,defs) then continue end
        local hp = if c.dead then 0 else math.clamp(tonumber(c.hp) or 1, 0, 1)
        if hp > 0 then alive += 1 end
        local power = P.score(c, defs, {})
        if P.rear(c, defs) then power *= 0.7 end
        table.insert(ranked, {index = i, hp = hp, power = power})
    end
    table.sort(ranked, function(a,b)
        return a.power > b.power or (a.power == b.power and a.index < b.index)
    end)
    local total = 0
    for i = 1, math.min(5, #ranked) do total += ranked[i].hp end
    return ranked, alive, total / 5
end
function P.bossLevel(run, opts, defs, memory)
    local stage = tonumber(run.stage) or 1
    local cap = math.min(math.clamp(tonumber(opts.bossLevel) or 4, 1, 4),
        (memory.bossCaps or {})[stage] or 4, if stage >= 3 then 2 else 4)
    if pushing(run,opts) then
        local top,alive,health=readiness(run,defs)
        if stage>=3 or alive<5 or health<0.85 or (run.lives or 3)<3 or top[1].hp<0.8 then return 1 end
        return math.min(cap,if stage==1 then 3 else 2)
    end
    if stage < 2 then return cap end
    local top, alive, health = readiness(run, defs)
    if alive < 5 or health < 0.65 or top[1].hp == 0 or run.lives == 1 then return 1 end
    if health < 0.85 or top[1].hp < 0.65 or run.lives == 2 then return if stage >= 3 then 1 else math.min(cap, 2) end
    return cap
end
function P.path(run, defs, memory, opts)
    local stage = tonumber(run.stage) or 1
    local early = stage <= 2
    local seekShop = stage == 2 and (run.coins or 0) >= 20
    local canStockUp = stage >= 2 and (run.coins or 0) >= 25 and usableSupportCount(run,defs) < 5
    if stage == 2 and run.deck then
        local top, alive, health = readiness(run, defs or {})
        early = alive >= 5 and health >= 0.90 and top[1].hp >= 0.85 and top[2].hp >= 0.75
            and (run.lives or 3) >= 3 and not (memory and memory.lossStage == stage and (memory.lossStreak or 0)>0)
        if early then
            for i=1,5 do if top[i].hp < 0.6 then early=false; break end end
        end
    end
    local deep=pushing(run,opts)
    local urgent=false
    if deep then
        local top,alive,health=readiness(run,defs)
        local pair=anchors(run,defs)
        urgent=alive<5 or health<0.78 or (run.lives or 3)<2
        for i=1,coreSize(run,pair) do if pair[i].hp<0.72 then urgent=true end end
        early=early and not urgent and health>=0.88 and (run.lives or 3)>=3 and usableSupportCount(run,defs)<5
            and not (memory and memory.lossStage==stage and (memory.lossStreak or 0)>0)
    end
    local deficit=if early and deep then 5-usableSupportCount(run,defs) else 0
    local nodes, memo, visiting = run.nodes or {}, {}, {}
    local function better(a,b)
        if not a then return false end
        if not b then return true end
        for i = 1, #a do
            if a[i] ~= b[i] then return a[i] > b[i] end
        end
        return false
    end
    local function evaluate(id, depth)
        if memo[id] then return memo[id] end
        local n = nodes[id]
        if not n or visiting[id] or depth > 30 then return nil end
        if n.t == "boss" then return {0,0,0,0,0} end
        visiting[id] = true
        local best
        for _, nextId in ipairs(n.edges or {}) do
            local tail = evaluate(nextId, depth + 1)
            if tail then
                local elite = if n.t == "elite" then (if early then 1 else -1) else 0
                local fire = if n.t == "rest" and not n.used then 1 else 0
                local shop = if n.t == "shop" and not n.used and nodes[nextId].t == "boss" then 1 else 0
                -- A reachable mid-stage shop can turn idle coins into supports
                -- before a hard fight. Keep elite avoidance and campfires first.
                local stock = if (canStockUp or (stage >= 3 and (run.coins or 0)>=20)) and n.t == "shop" and not n.used then 1 else 0
                local recovery = if stage >= 3 then fire*3 + stock*2 elseif seekShop then 2*shop+fire else fire
                local score = {tail[1] + elite,
                    tail[2] + recovery,
                    math.max(tail[3], stock), tail[4] + shop,
                    tail[5] + (if run.stage == 1 and n.t == "normal" then 3 elseif n.t == "mystery" then 2 elseif n.t == "shop" then 1 else 0)}
                if deep then
                    local eliteGain=if early then math.min(1,deficit-tail[1]) else -1
                    score[1]=tail[1]+(if n.t=="elite" then eliteGain else 0)
                    local merchant=if n.t=="shop" and not n.used and (run.coins or 0)>=20 then 1 else 0
                    score[2]=tail[2]+fire*(if urgent then 9 elseif stage>=3 then 4 else 1)
                        +merchant*2+shop*(if urgent then 1 else 3)
                    if urgent and depth==0 then score[2]+=fire*12+merchant*6 end
                end
                if better(score, best) then best = score end
            end
        end
        visiting[id] = nil
        memo[id] = best
        return best
    end
    local bestId, bestScore, fewestLosses
    local losses = memory and memory.nodeLosses or {}
    for _, id in ipairs(run.reachable or {}) do
        local score = evaluate(id, 0)
        local lost = losses[tostring(stage) .. ":" .. tostring(id)] or 0
        -- One loss on a normal path should not divert a weak team into a late elite.
        local eliteDelta = if not early and bestScore and score then score[1] - bestScore[1] else 0
        if score and (eliteDelta > 0 or (eliteDelta == 0 and
            (not fewestLosses or lost < fewestLosses or (lost == fewestLosses and better(score, bestScore))))) then
            bestId, bestScore, fewestLosses = id, score, lost
        end
    end
    return bestId or (run.reachable or {})[1]
end
function P.shop(run, config, defs, opts)
    local buys, coins = (run.shop or {}).buys or {}, tonumber(run.coins) or 0
    local function can(key, cap)
        local item = (config.SHOP_ITEMS or {})[key]
        local cost = if type(item) == "table" then tonumber(item.cost or item.price) else tonumber(item)
        return cost and cost > 0 and coins >= cost and (not cap or (tonumber(buys[key]) or 0) < cap)
    end
    local stage = run.stage or 1
    if can("respite") and pushing(run,opts) then
        local pair=anchors(run,defs)
        for i=1,coreSize(run,pair) do
            if pair[i].hp<(if stage>=3 then 0.85 else 0.65) then return "respite" end
        end
    end
    if can("respite") then
        local top, alive = readiness(run, defs or {})
        if stage >= 2 and top[1] and top[1].hp < (if stage>=3 then 0.8 else 0.65) then return "respite" end
        if stage >= 3 then
            for _, c in ipairs(run.deck or {}) do
                if not excluded(c,defs) and P.border(c) >= 3 and (c.dead or (c.hp or 1) < 0.6) then return "respite" end
            end
        end
        local field = {}
        for _, idx in pairs((run.team or {}).atk or {}) do
            local card = (run.deck or {})[idx]
            if card and not excluded(card,defs) then table.insert(field, {hp = if card.dead then 0 else card.hp or 1}) end
        end
        if #field == 5 then top = field end
        local hurt, missing = 0, 0
        for i = 1, math.min(#top, 5) do
            if top[i].hp < 0.7 then hurt += 1 end
            if top[i].hp == 0 then missing += 1 end
        end
        if alive < math.min(5,#top) or (top[1] and top[1].hp == 0) then return "respite" end
        if stage >= 2 and (missing > 0 or hurt >= 2 or (top[1] and top[1].hp < 0.25)) then return "respite" end
        if stage >= 3 and hurt > 0 then return "respite" end
    end
    if usableSupportCount(run,defs) < 5 and #(run.supDeck or {}) < (tonumber(run.supDeckCap) or 10) and can("support", 2) then return "support" end
    if can("buff", config.BUFF_BUY_CAP or 8) then
        -- Keep one heal for a later merchant instead of spending the last
        -- coins on a buff. The current shop and spent shops do not count.
        if (stage >= 3 or (pushing(run,opts) and stage==2)) and can("respite") then
            local function price(item)
                return tonumber(if type(item) == "table" then item.cost or item.price else item)
            end
            if coins - price(config.SHOP_ITEMS.buff) < price(config.SHOP_ITEMS.respite) then
                local visited = {}
                local function futureShop(id)
                    local node = (run.nodes or {})[id]
                    if not node or visited[id] or node.t == "boss" or node.t == "elite" then return false end
                    visited[id] = true
                    if id ~= run.current and node.t == "shop" and not node.used then return true end
                    for _, child in ipairs(node.edges or {}) do
                        if futureShop(child) then return true end
                    end
                    return false
                end
                if run.current and futureShop(run.current) then return nil end
                for _, id in ipairs(run.reachable or {}) do
                    if futureShop(id) then return nil end
                end
            end
        end
        return "buff"
    end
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
    if opts.push and not run.endless then opts=table.clone(opts); opts.push=false end
    if run.inFight then return nil, "Dungeon battle in progress" end
    if run.concluded then
        return action("DungeonAckEnd", {}, "Finish run; continue automatically")
    end
    local endAt = math.clamp(math.floor(tonumber(opts.endAt) or 0), 0, 9999)
    if not pushing(run,opts) and endAt > 0 and (tonumber(run.stage) or 0) >= endAt then
        return action("DungeonAbandon", {}, "End on entering stage " .. endAt .. "; keep earned rewards")
    end
    if run.pendingReward then
        local cap = #(config.BORDER_ORDER or {1,2,3,4,5,6}) - 1
        if pushing(run,opts) then
            local reward=pushReward(run,defs,config,cap)
            if reward then return reward end
        end
        local maxed,healthyMaxed,hasSustain = 0,0,false
        local project,projectPower,fallenProject,priorityAlive
        for i,c in ipairs(run.deck or {}) do
            if excluded(c,defs) or P.rear(c,defs) or retreatOpener(c,defs) then continue end
            local tier=P.border(c)
            local name=P.definition(c,defs).name
            local hp=if c.dead then 0 else (c.hp or 1)
            if tier>=cap then
                maxed+=1
                if hp>=0.85 then healthyMaxed+=1 end
                if sustainCarry(name) then hasSustain=true end
            elseif hp>0 and (name=="Cosmic Entity" or name=="Noir") then
                priorityAlive=true
            end
            if tier<cap and tier>=3 and (carryRatings[name] or 0)>=300 then
                local power=P.score(c,defs,opts)
                if hp>=0.85 and (not projectPower or power>projectPower) then
                    project,projectPower=i,power
                elseif hp==0 and (not fallenProject or tier>P.border(run.deck[fallenProject])) then
                    fallenProject=i
                end
            end
        end
        local buildingPair = (run.stage or 1)<=2 and maxed==1
        if (run.stage or 1) >= 2 then
            local ranked, alive = readiness(run, defs)
            local revives = tonumber(run.reviveLeft) or config.REVIVE_REWARD_PER_STAGE or 0
            local lead = ranked[1]
            if alive >= 5 and (tonumber(run.respiteLeft) or 0)>0 then
                for i=1,2 do
                    local entry=ranked[i]
                    local threshold = if i==1 then (if run.stage>=3 then 0.85 else 0.75) else 0.60
                    if entry.hp>0 and entry.hp<threshold and (i==1 or lead.hp>0 or revives==0)
                        and not P.rear(run.deck[entry.index],defs) then
                        return action("DungeonRewardPick", {{option="respite",target=entry.index}},
                            "Protect carry: "..tostring(P.definition(run.deck[entry.index],defs).name))
                    end
                end
            end
            -- With a full team and recovery charges left, finish the second
            -- carry before spending a reward on a fallen first carry. A fallen
            -- third carry can wait for revival only behind two healthy anchors.
            if alive>=5 and revives>=2 and (run.lives or 0)>=3 then
                local finish
                if buildingPair and healthyMaxed==0 and lead.hp==0 then
                    finish=project
                elseif run.stage>=3 and maxed==2 and healthyMaxed==2 and not project and not priorityAlive then
                    finish=fallenProject
                end
                if finish then
                    return action("DungeonRewardPick", {{option="upgrade",target=finish}},
                        "Finish border: "..P.definition(run.deck[finish],defs).name)
                end
            end
            if revives > 0 then
                for rank, entry in ipairs(ranked) do
                    if run.deck[entry.index].dead and (rank <= 2 or alive < 5 or (rank == 3 and revives > 1 and not buildingPair)) then
                        local name = P.definition(run.deck[entry.index], defs).name
                        return action("DungeonRewardPick", {{option = "revive", target = entry.index}}, "Revive " .. tostring(name))
                    end
                end
            end
            if (tonumber(run.respiteLeft) or 0) > 0 then
                for i = 1, math.min(3, #ranked) do
                    local entry = ranked[i]
                    if entry.hp > 0 and entry.hp < (if i == 1 then 0.75 else 0.45) then
                        local name = P.definition(run.deck[entry.index], defs).name
                        return action("DungeonRewardPick", {{option = "respite", target = entry.index}}, "Heal " .. tostring(name))
                    end
                end
            end
        end
        local target, highest, noir, cosmic
        local cosmicBorder = -1
        for i, c in ipairs(run.deck or {}) do
            if excluded(c,defs) then continue end
            if not c.dead and (c.hp or 1) > 0 then
                local name = P.definition(c, defs).name
                if name == "Cosmic Entity" and P.border(c)>cosmicBorder then
                    cosmic, cosmicBorder = i, P.border(c)
                end
                if P.border(c)>=cap then continue end
                if name == "Noir" then noir = i end
                local score = abilityScore(c, defs)
                if P.rear(c, defs) or retreatOpener(c,defs) then
                    score *= 0.35
                else
                    -- A single Gold upgrade is cheap to leave behind. From
                    -- Magmatic onward, finish a good carry before starting another.
                    local tier=P.border(c)
                    if score>=275 then
                        score+=if tier>=2 then tier*17 else tier*5
                    end
                    if maxed==1 then score+=partnerBonus(name,hasSustain) end
                end
                if not highest or score > highest then target, highest = i, score end
            end
        end
        target = (cosmicBorder < cap and cosmic) or noir or target
        local name = target and P.definition(run.deck[target], defs).name
        return action("DungeonRewardPick", {{option = "upgrade", target = target}}, "Upgrade " .. (name or "available card"))
    end
    if type(run.pendingHand) == "table" then
        local payload, note = P.pick(run.pendingHand, run, defs, opts, run.pendingHand.kind == "sup", memory.lastTeam)
        if not payload then return nil, note end
        return action("DungeonHandPick", {payload}, note)
    end
    if run.draft and (tonumber(run.draft.remaining) or 0) > 0 then
        if #(run.deck or {}) == 0 and run.slots and run.slotRerollUsed ~= true and not (memory and memory.rerolled) then
            local slot, wanted = P.fateSlot(run, opts, config)
            if slot then return action("DungeonSlotReroll", {slot}, "Free Fate reroll: " .. slot .. (wanted and " (aim for " .. wanted .. ")" or "")) end
        end
        local payload, note = P.pick(run.draft, run, defs, opts, false, memory.lastTeam)
        if not payload then return nil, note end
        return action("DungeonDraftPick", {payload}, note)
    end
    local current = run.current and (run.nodes or {})[run.current]
    if current and current.t == "mystery" and #(run.reachable or {}) == 0 then
        if current.outcome == "fortuna" then
            local slot, wanted = P.fateSlot(run, opts, config)
            return action("DungeonMysteryAction", {if slot then {action = "reroll", slot = slot} else {action = "skip"}},
                if slot then "Fortuna: reroll " .. slot .. (wanted and " (aim for " .. wanted .. ")" or "") else "Fortuna: keep preferred Fates")
        elseif current.outcome == "pandora" then
            return action("DungeonMysteryAction", {{action = "skip"}}, "Pandora: preserve drafted cards")
        end
    end
    if current and current.t == "rest" and current.used ~= true then
        local revive, value, injured, count = nil, -1, nil, 0
        for i, card in ipairs(run.deck or {}) do
            if excluded(card,defs) then continue end
            if card.dead or (card.hp or 1) <= 0 then
                local power = P.score(card, defs, opts)
                if power > value then revive, value = i, power end
            elseif (card.hp or 1) < 1 then
                count += 1; injured = i
            end
        end
        if pushing(run,opts) then
            local pair=anchors(run,defs)
            for i=1,coreSize(run,pair) do
                local v=pair[i]
                if i==3 and v.tier<2 then break end
                if v.hp==0 then return action("DungeonRestPick", {{option="revive",target=v.i}}, "Rest: revive "..v.name) end
            end
            for i=1,coreSize(run,pair) do
                local v=pair[i]
                if v.hp<0.55 then return action("DungeonRestPick", {{option="heal",target=v.i}}, "Rest: protect "..v.name) end
            end
        end
        if revive then return action("DungeonRestPick", {{option = "revive", target = revive}}, "Rest: revive strongest fallen card") end
        if count == 1 then return action("DungeonRestPick", {{option = "heal", target = injured}}, "Rest: heal injured card") end
        return action("DungeonRestPick", {{option = "team"}}, "Rest: heal team")
    end
    if type(run.shop) == "table" then
        local item = P.shop(run, config, defs, opts)
        if item then return action("DungeonShopBuy", {item, 0}, "Merchant: " .. item) end
    end
    local nodeId = P.path(run, defs, memory, opts)
    if not nodeId then return nil, "Waiting for reachable nodes / server update" end
    local node = (run.nodes or {})[nodeId]
    if not node then return nil, "Unreadable dungeon node" end
    if node.t == "normal" or node.t == "elite" or node.t == "boss" or node.t == "mystery" then
        local losses = if memory.lossStage == run.stage then memory.lossStreak else 0
        local team = P.team(run, defs, opts, node.t == "boss" or node.t == "elite", memory.lastTeam, losses)
        if team.atk[1] == 0 then return nil, "No living attack cards; manual recovery required" end
        if not P.sameTeam(team, run.team) then return action("DungeonSetTeam", {team}, "Rebuild team: carry + rear helpers + attached supports") end
    end
    local payload = {nodeId = nodeId}
    if node.t == "boss" then payload.difficulty = P.bossLevel(run, opts, defs, memory) end
    return action("DungeonNodeSelect", {payload}, "Choose " .. node.t .. (if node.t == "boss" then " level " .. payload.difficulty else ""))
end
return P
