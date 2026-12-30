-- Tournament decisions only. Uses the weekly pool, not the account inventory.
local P = {}
local rating = {
    ["Hamon Practitioners"]=325, ["The Last Vampire"]=348, ["Grim Reaper"]=315,
    ["The Miracle"]=275, ["Star Of Ruin"]=327, ["Star Swordsmasters"]=279,
    ["Restructurer"]=307, ["Smoke Admiral"]=267, ["Mother Shadow"]=326,
    ["Hunter Chairman"]=285, ["Red Judas"]=263, ["White Tiger"]=272,
    ["Sword Saint"]=246, ["The Balance"]=254, ["Majin Warrior"]=287,
    ["Ogre Princess"]=255, ["Nameless Monster"]=285, ["Kazutrash"]=252,
    ["Aeon Robot"]=255, ["Human Typhoon"]=237, ["Six Path"]=234,
    ["Witch of Envy"]=370, ["Turbo Granny"]=311, ["Calligraphy Brush"]=300,
    ["Cavalry Captain"]=272, ["Scales of Balance"]=239, ["Sage's inheritance"]=0,
}
local builds = {
    {name="Sustain", relic="evolution", omit="HP_DODGE", boost={["The Last Vampire"]=32,["Hamon Practitioners"]=28,["Star Of Ruin"]=42}},
    {name="Guard", relic="unyielding", omit="DMG_CRIT", boost={["Mother Shadow"]=85,["White Tiger"]=65,["Smoke Admiral"]=68}},
    {name="Burst", relic="evolution", omit="DMG_LIFESTEAL", boost={["Hunter Chairman"]=72,["Grim Reaper"]=50,["Aeon Robot"]=68}},
    {name="Attrition", relic="conjuring", omit="DMG_CRIT", boost={["Restructurer"]=62,["The Miracle"]=76,["Nameless Monster"]=55}},
    {name="Pressure", relic="evolution", omit="HP_DODGE", boost={["Red Judas"]=72,["Majin Warrior"]=62,["Hunter Chairman"]=52}},
}
local branches = {"DMG_MAIN","HP_MAIN","DMG_LIFESTEAL","HP_REDUC","DMG_CRIT","HP_DODGE"}
function P.nextGear(plan,loadout)
    local levels = loadout.const or {}
    if (levels[plan.omit] or 0)>0 then return "TournamentConstRefund" end
    for _,key in ipairs(branches) do
        if key~=plan.omit and (levels[key] or 0)<5 then
            return "TournamentConstPurchase",{key=key,level=5}
        end
    end
    if loadout.relic~=plan.relic then return "TournamentRelicEquip",plan.relic end
end

local function sortScore(a,b)
    if a.score==b.score then return a.id<b.id end
    return a.score>b.score
end
local function pool(s,defs,base,axis)
    local attacks,supports,seen={},{},{}
    local mod=(s.modifier or {}).id
    local function add(card,sup)
        local id=tonumber(card.id)
        if not id or seen[id] or (s.usedUp or {})[tostring(id)] or (s.usedUp or {})[id] then return end
        seen[id]=true
        local d=defs[id]
        if not d then return end
        local score=base.score(card,defs,{})
        if score<=0 then return end
        local name=d.name
        score=rating[name] or score
        if score<=0 then return end
        if sup then
            table.insert(supports,{id=id,name=name,score=score})
            return
        end
        local text=string.lower(d.abilityDesc or "")
        local mult=axis(id,s.axes or {}) or 1
        local power=math.sqrt(math.max(1,card.atk or 1)*math.max(1,(card.hp or 2)/2))*mult
        local rear=base.rear(card,defs) or name=="Red Judas"
        local first=name=="Hamon Practitioners" or name=="Apprentice Mage" or text:find("run to the end of the deck",1,true)~=nil
        local bonus=0
        if mod=="boss_rush" then
            if name=="Grim Reaper" or name=="The Last Vampire" then bonus+=52 end
            if name=="Red Judas" or name=="Smoke Admiral" or name=="Six Path" then bonus-=75 end
        elseif mod=="frozen_tundra" or mod=="raging_inferno" then
            if text:find("immune to status",1,true) then bonus+=40 end
        end
        if ((s.draft or {}).traits or {})[tostring(id)] then bonus+=22 end
        table.insert(attacks,{id=id,name=name,score=score+bonus+(power-750)*0.22,
            rear=rear,first=first,mult=mult})
    end
    for _,v in ipairs(s.pool or {}) do add(v,false) end
    for _,id in ipairs(s.supports or {}) do add({id=id,kind="sup"},true) end
    table.sort(supports,sortScore)
    return attacks,supports
end
local function planFor(attacks,available,cap,mod,build,variant)
    local supports=table.clone(available)
    local chosen,back={},0
    for i,v in ipairs(attacks) do
        if #chosen==cap then break end
        if variant>0 and i==cap-variant and #attacks>cap then continue end
        if v.rear and back>=math.floor(cap/2) then continue end
        if v.rear then back+=1 end
        table.insert(chosen,table.clone(v))
    end
    for _,v in ipairs(attacks) do
        if #chosen>=cap then break end
        local found=false
        for _,c in ipairs(chosen) do if c.id==v.id then found=true end end
        if not found then table.insert(chosen,table.clone(v)) end
    end
    -- Rank support targets before ordering the party. The opener can retreat
    -- and the off-field helpers keep their bonuses while the carry attacks.
    local targets=table.clone(chosen)
    local function target(v)
        return v.score - (if v.rear then 230 elseif v.first then 100 else 0)
    end
    table.sort(targets,function(a,b)
        if target(a)==target(b) then return a.id<b.id end
        return target(a)>target(b)
    end)
    local carry=targets[1]
    for i,v in ipairs(targets) do
        local best,bestScore=nil,-math.huge
        for j,sup in ipairs(supports) do
            local score=sup.score
            if sup.name=="Witch of Envy" and i==1 then score+=150 end
            if sup.name=="Calligraphy Brush" and (v.first or v.name=="Restructurer") then score-=100 end
            if sup.name=="Turbo Granny" and mod=="boss_rush" then score-=80 end
            if score>bestScore then best,bestScore=j,score end
        end
        if best then v.support=table.remove(supports,best) end
    end
    local function order(v)
        if not v.support then return 5 end -- same packing as the in-game picker
        if v.first then return 1 end
        if v.rear then return 4 end
        return if v==carry then 2 else 3
    end
    table.sort(chosen,function(a,b)
        if order(a)==order(b) then return sortScore(a,b) end
        return order(a)<order(b)
    end)
    local plan={attack={},support={},targets={},lines={},name=build.name,omit=build.omit,
        relic="relic_"..build.relic,quality=0,tags=0,carry=carry.name}
    for _,v in ipairs(targets) do table.insert(plan.targets,v.id) end
    for i,v in ipairs(chosen) do
        table.insert(plan.attack,v.id)
        if v.support then table.insert(plan.support,v.support.id) end
        table.insert(plan.lines,("%d. %s  +  %s"):format(i,v.name,if v.support then v.support.name else "No support"))
        plan.quality+=v.score/cap
        plan.tags+=math.sign(v.mult-1)
    end
    plan.key=plan.name.."/"..table.concat(plan.attack,",").."/"..table.concat(plan.support,",")
    return plan
end

-- Reward progress from the starting floor, with a separate penalty for
-- repeatedly failing the same wave. Older results have less influence.
function P.select(s,defs,base,axis,history)
    local best,high=nil,-math.huge
    local cap=math.clamp(tonumber(s.attackerCap) or 5,1,5)
    local cards,supports=pool(s,defs,base,axis)
    if #cards<cap then return nil end
    local mod=(s.modifier or {}).id
    local last=history[#history]
    local single=last and last.finish==s.floor and last.enemies==1
    for i,build in ipairs(builds) do
        local attacks={}
        for _,card in ipairs(cards) do
            local v=table.clone(card)
            v.score+=build.boost[v.name] or 0
            if single and mod~="boss_rush" then
                if v.name=="Grim Reaper" or v.name=="The Last Vampire" then v.score+=50 end
                if v.name=="Red Judas" or v.name=="Six Path" or v.name=="Smoke Admiral" then v.score-=70 end
            end
            table.insert(attacks,v)
        end
        table.sort(attacks,sortScore)
        for variant=0,2 do
            local p=planFor(attacks,supports,cap,if single then "boss_rush" else mod,build,variant)
            local score=p.quality*0.23-(i-1)*3-variant*5
            for j,h in ipairs(history) do
                local weight=0.87^(#history-j)
                local same=h.key==p.key
                local reward=math.min(12,h.gain)*1.7
                if h.gain==0 then reward=if h.finish==s.floor then -55 else -9 end
                if same then score+=weight*reward
                elseif h.name==p.name then score+=weight*reward*0.28 end
                if j==#history and h.gain<=1 and h.attack==table.concat(p.attack,",") then score-=22 end
            end
            if score>high then best,high=p,score end
        end
    end
    return best
end

function P.observe(memory,s)
    local a=memory.active
    if not a then return "idle" end
    local deaths=s.deaths or {}
    local last=deaths[#deaths]
    if s.deckLocked then
        if s.deck and s.deck.attack and table.concat(s.deck.attack,",")~=a.attack then
            memory.active=nil
            return "changed"
        end
        a.locked=true
        return "running"
    end
    if last and (last.t~=a.previous or #deaths>a.count) then
        memory.active=nil
        local finish=tonumber(s.floor) or a.start
        local row={key=a.key,name=a.name,attack=a.attack,start=a.start,finish=finish,
            gain=math.max(0,finish-a.start),time=last.t,wave=last.f,enemies=if type(last.w)=="table" then #last.w else nil,
            lines=a.lines,relic=a.relic,omit=a.omit}
        table.insert(memory.recent,row)
        if #memory.recent>20 then table.remove(memory.recent,1) end
        return "lost"
    end
    return "waiting"
end
function P.start(p,s)
    local deaths=s.deaths or {}
    return {name=p.name,key=p.key,attack=table.concat(p.attack,","),start=s.floor or 0,
        count=#deaths,previous=(deaths[#deaths] or {}).t,targets=p.targets,tags=p.tags,lines=p.lines,
        carry=p.carry,relic=p.relic,omit=p.omit}
end

-- The deck can remain locked outside combat. A hidden battle is still a
-- battle, and Infinite may own the other slot throughout the entire climb.
function P.battle(renderer,inspect)
    local busy=0
    local states
    if inspect then
        local ok,values=pcall(inspect,renderer.HasFight)
        if ok and type(values)=="table" then
            for _,value in pairs(values) do
                if type(value)=="table" then
                    for slot=1,2 do
                        local state=value[slot]
                        if type(state)=="table" and state.fightType and state.fightId then states=value; break end
                    end
                end
                if states then break end
            end
        end
    end
    local unknown=false
    for slot=1,2 do
        if renderer.HasFight(slot) then
            busy+=1
            local state=states and states[slot]
            if type(state)~="table" or not state.fightType then unknown=true
            elseif state.fightType=="tournament" then return "running" end
        elseif renderer.IsExpectingNextFloor and renderer.IsExpectingNextFloor(slot) then
            busy+=1
        end
    end
    if busy==2 then return "full" end
    return if unknown then "unknown" else "free"
end

function P.adopt(s,defs,base,axis,history)
    local deck=s.deck
    if not deck or not deck.attack or #deck.attack==0 then return end
    local plan=P.select(s,defs,base,axis,history)
    local support=deck.support or {}
    local gear=s.loadout or {}
    if not plan or table.concat(plan.attack,",")~=table.concat(deck.attack,",")
        or table.concat(plan.support,",")~=table.concat(support,",") or plan.relic~=gear.relic
        or ((gear.const or {})[plan.omit] or 0)>0 then
        local function label(id)
            local d=defs[tonumber(id)]
            return if d then d.name else tostring(id or "No support")
        end
        plan={name="Current team",attack=deck.attack,targets=table.clone(deck.attack),lines={},tags=0,
            relic=gear.relic or "relic_none",carry=label(deck.attack[1]),
            key="Current/"..table.concat(deck.attack,",").."/"..table.concat(support,",")}
        for i,id in ipairs(deck.attack) do
            table.insert(plan.lines,("%d. %s  +  %s"):format(i,label(id),label(support[i])))
            plan.tags+=math.sign((axis(id,s.axes or {}) or 1)-1)
        end
    end
    local active=P.start(plan,s)
    active.locked=true
    return active
end
function P.ranking(board,userId)
    local rank,cut
    for i,row in ipairs(board.rows or {}) do
        local r=tonumber(row.rank) or i
        if tonumber(row.userId)==userId then rank=r end
        if r==4 then cut=tonumber(row.floor) end
    end
    return rank,cut
end
local values={momentum=98,attuned=93,executioner=76,opening_strike=56,bloodletter=73,ironhide=65,
    whetstone=50,bulwark=43,duelist_focus=57,lone_blade=-10,twin_focus=-20,clear_mind=58,
    relic_echo=67,fireproof=28,thermal_core=33,titan_slayer=54,zealot=40,contrarian=15}
function P.draft(row,s,plan,rules,rejected)
    local choice,value=nil,-math.huge
    local mod=(s.modifier or {}).id
    local draft=s.draft or {}
    local totals=draft.totals or {}
    local counts={}
    for _,other in ipairs(draft.rows or {}) do
        if other.taken then counts[other.taken]=(counts[other.taken] or 0)+1 end
    end
    local deck=if s.deckLocked and s.deck then s.deck else plan
    local size=math.max(1,#(deck.attack or plan.targets or {}))
    local coverage=math.min(1,#(deck.support or {})/size)
    local function remaining(key,amount)
        local cap=rules and rules.StatCaps and rules.StatCaps[key]
        return if cap then math.clamp((cap-(totals[key] or 0))/amount,0,1) else 1
    end
    for i,o in ipairs(row.offers or {}) do
        if o.blocked or (rejected and rejected[o.id]) then continue end
        local def=rules and rules.GetUpgrade and rules.GetUpgrade(o.id)
        if def and def.maxStacks and (counts[o.id] or 0)>=def.maxStacks then continue end
        local n=values[o.id] or 35
        local card
        if o.id=="attuned" then n*=coverage end
        if o.id=="zealot" then n+=plan.tags*11 end
        if o.id=="contrarian" then n+=math.max(0,-plan.tags)*15 end
        if o.id=="bloodletter" then
            n=(n+(if plan.name=="Sustain" or plan.name=="Burst" then 11 else 0))*remaining("lifestealPct",8)
        elseif o.id=="ironhide" then
            n=(n+(if plan.name=="Guard" then 14 else 0))*remaining("reductionPct",6)
        elseif o.id=="duelist_focus" then n*=remaining("dodgePct",6)
        elseif o.id=="whetstone" then n*=remaining("dmgPct",15)
        elseif o.id=="executioner" then n-=math.min(12,(totals.executePct or 0)/35*5)
        elseif o.id=="relic_echo" and (not plan.relic or plan.relic=="relic_none") then n=0 end
        if (o.id=="thermal_core" and mod=="frozen_tundra") or (o.id=="fireproof" and mod=="raging_inferno")
            or (o.id=="titan_slayer" and mod=="boss_rush") then n=105 end
        if o.needsCard or o.id=="trait_draft" then
            for _,id in ipairs(plan.targets) do
                if not ((s.draft or {}).traits or {})[tostring(id)] and not (row.traits or {})[tostring(id)] then card=id; break end
            end
            if not card then continue end
            n=({Mythic=103,Legendary=89,Epic=69,Rare=56})[o.tier] or 45
            -- A small single-card stat roll rarely beats a party-wide upgrade.
            local pct,stat=(o.blurb or ""):lower():match("^%+([%d%.]+)%% ([%a ]+)%.?$")
            if tonumber(pct) and (stat=="damage" or stat=="max hp" or stat=="hp") then
                n=math.min(92,35+tonumber(pct)*3)
            end
        end
        if n>value then
            choice={milestone=row.milestone,option=o.index or i,card=card}
            value=n
        end
    end
    if value>-math.huge and value<60 and (tonumber(row.rerollsLeft) or 0)>0 then
        return {milestone=row.milestone,reroll=true}
    end
    if value>0 then return choice end
end
return P
