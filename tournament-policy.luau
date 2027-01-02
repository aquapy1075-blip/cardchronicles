-- Tournament decisions only. Uses the weekly pool, not the account inventory.
local P = {}
P.targetRank=2
function P.floorTarget(s)
    if tonumber(s.week)==24 then return 600 end
end
local rating = {
    ["Hamon Practitioners"]=325, ["The Last Vampire"]=348, ["Grim Reaper"]=315,
    ["The Miracle"]=275, ["Star Of Ruin"]=327, ["Star Swordsmasters"]=279,
    ["Restructurer"]=307, ["Mother Shadow"]=326,
    ["Hunter Chairman"]=285, ["Red Judas"]=263, ["White Tiger"]=272,
    ["Sword Saint"]=246, ["The Balance"]=254, ["Majin Warrior"]=287,
    ["Ogre Princess"]=255, ["Nameless Monster"]=285,
    ["Aeon Robot"]=255, ["Human Typhoon"]=237, ["Six Path"]=234,
    ["Witch of Envy"]=370, ["Turbo Granny"]=311, ["Calligraphy Brush"]=300,
    ["Cavalry Captain"]=272, ["Scales of Balance"]=239, ["Sage's inheritance"]=0,
}
local builds = {
    {name="Sustain", boost={["The Last Vampire"]=32,["Hamon Practitioners"]=28,["Star Of Ruin"]=42}},
    {name="Guard", boost={["Mother Shadow"]=85,["White Tiger"]=65}},
    {name="Burst", boost={["Hunter Chairman"]=72,["Grim Reaper"]=50,["Aeon Robot"]=68}},
    {name="Attrition", boost={["Restructurer"]=62,["The Miracle"]=76,["Nameless Monster"]=55}},
    {name="Pressure", boost={["Red Judas"]=72,["Majin Warrior"]=62,["Hunter Chairman"]=52}},
    {name="Control", boost={["Nameless Monster"]=88,["The Balance"]=98,["Mother Shadow"]=81,["Restructurer"]=73}},
    {name="Counter", boost={["White Tiger"]=90,["Restructurer"]=80,["Grim Reaper"]=56,["Hunter Chairman"]=85}},
    {name="Disrupt", boost={["Six Path"]=104,["Human Typhoon"]=95,["Hunter Chairman"]=42}},
}
local EVOLUTION="relic_evolution"
local branches={"DMG_MAIN","DMG_CRIT","DMG_LIFESTEAL","HP_MAIN","HP_DODGE","HP_REDUC"}
local function remainingStars(loadout)
    local used=0
    for _,key in ipairs(branches) do used+=loadout.const[key] or 0 end
    return 25-math.max(used,tonumber(loadout.constUsed) or 0)
end
-- Keep every existing level, including paths outside the preferred build.
function P.nextGear(plan,loadout)
    if plan.adaptive and (loadout.const.HP_REDUC or 0)>0 then
        return "TournamentConstRefund"
    end
    local left=remainingStars(loadout)
    if left>0 then
        for _,key in ipairs(branches) do
            local current=loadout.const[key] or 0
            if current<5 then
                return "TournamentConstPurchase",{key=key,level=math.min(5,current+left)}
            end
        end
    end
    local relic=if plan.adaptive and plan.relic=="relic_wrath" then "relic_wrath" else EVOLUTION
    if loadout.relic~=relic then return "TournamentRelicEquip",relic end
end

local function sortScore(a,b)
    if a.score==b.score then return a.id<b.id end
    return a.score>b.score
end
local traits={
    solid_frame_1={0,1},solid_frame_2={0,3},solid_frame_3={0,5},
    sharp_edge_1={1,0},sharp_edge_2={3,0},sharp_edge_3={5,0},
    reinforced_body={2.5,2.5},focused_strength={3.75,3.75},storm_vanguard={5,5},
    fortune_infusion={5,5},void_hunter={7.5,7.5},divine_blessing={10,10},
    abyss_sovereign={15,15},astral_overlord={20,20},seraphim={25,25},nephilim={30,30},chrono_breaker={35,35},
}
local function traitBoost(trait)
    local t=traits[trait]
    if t then return 1+t[1]/100,1+t[2]/100 end
    return 1,1
end
-- Use the same stats as the tournament history panel for the last defeat.
-- Only compare a wave if it is still the next fight and its IDs match.
function P.matchup(s,api,tags)
    local deaths=s.deaths or {}
    local last=deaths[#deaths]
    if not last or last.f~=s.floor+1 or not last.w then return end
    local wave=api.RollWave(s.week,last.f,s.modifier)
    if not wave or #wave==0 or #wave~=#last.w then return end
    local info={total=0,size=#wave,opening=wave[1].damage,names={},stats={},monsters={},villains={},
        enemies={},front=wave[1].def and wave[1].def.name}
    for i,v in ipairs(wave) do
        if not v.def or tonumber(v.def.id)~=tonumber(last.w[i]) then return end
        info.total+=v.damage+v.maxHp
        info.names[v.def.name]=true
        info.enemies[v.def.name]={monster=tags and tags.HasTag(v.def.id,"monster"),
            villain=tags and tags.HasTag(v.def.id,"villain"),position=i}
        if i==2 then info.second=v.def.name elseif i==3 then info.third=v.def.name end
        local text=string.lower(v.def.abilityDesc or "")
        local enemy=info.enemies[v.def.name]
        if text:find("damage reduction",1,true) or text:find("shield",1,true) then info.armor=true end
        if text:find("every turn",1,true) or text:find("each turn",1,true) then info.scaling=true end
        if text:find("reduce their max hp",1,true) then info.maxCut=true end
        if text:find("dodge",1,true) or text:find("negate incoming",1,true) or text:find("negate the first",1,true) then
            enemy.avoidance=true
            info.avoidance=(info.avoidance or 0)+1
        end
        if text:find("stun",1,true) or text:find("freeze",1,true) then info.control=true end
        if text:find("on entry",1,true) and (text:find("stun the",1,true) or text:find("freeze the",1,true)
            or text:find("time stop the",1,true)) then enemy.entryControl=true end
        if text:find("overkill",1,true) then info.overkill=true end
        if text:find("every time this card is hit",1,true) or text:find("whenever this card is hit",1,true)
            or text:find("every other time this card is hit",1,true) or text:find("each time this card is hit",1,true) then
            enemy.punishHits=true
            info.punishHits=true
        end
    end
    local totals=(s.draft or {}).totals or {}
    local axes={}
    for _,a in ipairs(s.axes or {}) do
        local mult=a.mult+math.sign(a.mult-1)*(totals.axisAmplify or 0)/100
        if mult<1 then mult+= (1-mult)*(totals.axisSoftenPct or 0)/100 end
        table.insert(axes,{axis=a.axis,mult=mult})
    end
    for _,card in ipairs(s.pool) do
        if tags and tags.HasTag(card.id,"monster") then info.monsters[card.id]=true end
        if tags and info.names["Hero of Humanity"] and tags.HasTag(card.id,"villain") then
            info.villains[card.id]=true
        end
        local dmg,hp=api.FinalCardStats(card.atk,card.hp,card.id,axes,false,(s.loadout or {}).const or {DMG_MAIN=5,HP_MAIN=5})
        local trait=((s.draft or {}).traits or {})[tostring(card.id)]
        local dmgMult,hpMult=traitBoost(trait)
        dmg*=dmgMult
        hp*=hpMult
        local power=dmg*(1+((totals.dmgPct or 0)+(totals.momentumPct or 0))/100)+hp*(1+(totals.hpPct or 0)/100)
        info.stats[card.id]={power=power,hp=hp*(1+(totals.hpPct or 0)/100)}
    end
    info.support=1.1+(totals.attunedPct or 0)/100
    return info
end
-- Exclude only our automatic picks. Enemy waves and locked decks remain intact.
local function excludedAttacker(id,name)
    return id==1000000046 or id==1000000035 or name=="Smoke Admiral" or name=="Kazutrash" or name=="Kazuma"
end
local function pool(s,defs,base,axis)
    local attacks,supports,seen={},{},{}
    local mod=(s.modifier or {}).id
    local function add(card,sup)
        local id=tonumber(card.id)
        if not id or seen[id] or (s.usedUp or {})[tostring(id)] or (s.usedUp or {})[id] then return end
        seen[id]=true
        local d=defs[id]
        if not d or (not sup and excludedAttacker(id,d.name)) then return end
        local score=base.score(card,defs,{})
        if score<=0 and s.adaptive and not sup then score=80 end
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
        local totals=(s.draft or {}).totals or {}
        local effective=mult+math.sign(mult-1)*(totals.axisAmplify or 0)/100
        if effective<1 then effective+=(1-effective)*(totals.axisSoftenPct or 0)/100 end
        local power=math.sqrt(math.max(1,card.atk or 1)*math.max(1,(card.hp or 2)/2))*effective
        local rear=base.rear(card,defs) or name=="Red Judas"
        local first=name=="Hamon Practitioners" or name=="Apprentice Mage" or text:find("run to the end of the deck",1,true)~=nil
        local bonus=0
        if mod=="boss_rush" then
            if name=="Grim Reaper" or name=="The Last Vampire" then bonus+=52 end
            if name=="Red Judas" or name=="Six Path" then bonus-=75 end
        elseif mod=="frozen_tundra" or mod=="raging_inferno" then
            if text:find("immune to status",1,true) then bonus+=40 end
        end
        local trait=((s.draft or {}).traits or {})[tostring(id)]
        if trait then bonus+=if trait=="abyss_sovereign" then 75 elseif trait=="divine_blessing" then 50 elseif trait=="solid_frame_2" then 8 else 22 end
        local dmgMult,hpMult=traitBoost(trait)
        local donorPower=power*(dmgMult+2*hpMult)/3
        table.insert(attacks,{id=id,name=name,donorPower=donorPower,score=score+bonus+(power-750)*0.22,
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
        if variant>0 and variant<=cap and i==cap+1-variant and #attacks>cap then continue end
        if variant>cap and (i==cap or i==variant-cap) then continue end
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
        if v.finisher then return math.huge end
        return v.score - (if v.rear then 230 elseif v.first then 100 elseif v.badLead then 85 else 0)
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
            if sup.name=="Calligraphy Brush" and (v.first or v.name=="Restructurer" or v.name=="The Last Vampire") then score-=100 end
            if sup.name=="Cavalry Captain" and (build.name=="Burst" or build.name=="Counter") and not v.rear then score+=45 end
            if sup.name=="Turbo Granny" and mod=="boss_rush" then score-=80 end
            if v.outmatched then
                if sup.name=="Scales of Balance" then score-=160 end
                if sup.name=="Cavalry Captain" and v.burst then score+=65 end
                if sup.name=="Calligraphy Brush" and not v.survives then score+=38 end
                if sup.name=="Turbo Granny" and v.survives then score+=30 end
            end
            if score>bestScore then best,bestScore=j,score end
        end
        if best then v.support=table.remove(supports,best) end
    end
    local function order(v)
        if v.finisher then return 6 end
        if not v.support then return 5 end -- same packing as the in-game picker
        if v.badLead then return if v.fast and v.needHits and v.name~="Majin Warrior" then 2.5 else 3.5 end
        if v.first then return 1 end
        if v.rear then return 4 end
        return if v==carry then 2 else 3
    end
    table.sort(chosen,function(a,b)
        if order(a)==order(b) then return sortScore(a,b) end
        return order(a)<order(b)
    end)
    local plan={attack={},support={},targets={},lines={},name=build.name,
        quality=0,tags=0,carry=carry.name}
    local fast,guards=0,0
    for _,v in ipairs(targets) do table.insert(plan.targets,v.id) end
    for i,v in ipairs(chosen) do
        table.insert(plan.attack,v.id)
        if v.support then table.insert(plan.support,v.support.id) end
        table.insert(plan.lines,("%d. %s  +  %s"):format(i,v.name,if v.support then v.support.name else "No support"))
        plan.quality+=v.score/cap
        if v.fast then fast+=1 end
        if v.survives then guards+=1 end
        plan.tags+=math.sign(v.mult-1)
    end
    if chosen[1].badLead then plan.quality-=160 end
    if chosen[1].outmatched then
        if guards==0 then plan.quality-=55 end
        if guards>=2 then plan.quality+=15 end
        if chosen[1].survives or chosen[1].burst then plan.quality+=12 end
    end
    if chosen[1].needHits then
        plan.quality+=if fast==0 then -100 elseif fast==1 then 24 else 36
    end
    plan.key=plan.name.."/"..table.concat(plan.attack,",").."/"..table.concat(plan.support,",")
    return plan
end

local function teamKey(sequence)
    local ids=string.split(sequence,",")
    table.sort(ids)
    return table.concat(ids,",")
end
local function setbacks(s,history)
    local stats={count=0,miracleLosses=0,cards={},openers={},teams={},orders={},last={},clears={},streak={},results={}}
    for i,h in ipairs(history) do
        if h.gain>0 then
            local credit=math.min(3,h.gain)*0.85^(#history-i)
            for id in h.attack:gmatch("%d+") do
                local n=tonumber(id)
                stats.clears[n]=math.min(3,(stats.clears[n] or 0)+credit)
            end
        end
    end
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or stats.count>=20 then break end
        if h.name=="Miracle" and h.gain==0 then stats.miracleLosses+=1 end
        local weight=0.78^stats.count
        local key=teamKey(h.attack)
        stats.orders[h.attack]=true
        stats.teams[key]=(stats.teams[key] or 0)+math.max(0.55,weight)
        local first=tonumber(h.attack:match("^%d+"))
        if first then stats.openers[first]=(stats.openers[first] or 0)+weight end
        for str in h.attack:gmatch("%d+") do
            local id=tonumber(str)
            stats.cards[id]=(stats.cards[id] or 0)+weight
            local o=h.outcome
            if o and o.floor==s.floor+1 and o.total>0 then
                local evidence=stats.results[id] or {sum=0,n=0}
                evidence.sum+=0.65*o.down/o.total+0.35*(1-o.hpLeft)
                evidence.n+=1
                stats.results[id]=evidence
            end
            if (stats.streak[id] or 0)==stats.count then stats.streak[id]=stats.count+1 end
            if stats.count==0 then stats.last[id]=true end
        end
        if h.name=="Last Stand" then stats.lastStand=true end
        stats.count+=1
    end
    return stats
end

-- Score role coverage against the wave that ended the last attempt.
-- A hit counter favors one big attack, while avoidance favors several hits.
local function counterScore(v,match)
    if not match then return end
    local name=v.name
    local stat=match.stats[v.id]
    v.outmatched=stat and match.opening>=stat.hp*match.support*0.8
    v.fast=name=="The Last Vampire" or name=="Majin Warrior" or name=="Human Typhoon" or name=="Star Swordsmasters"
    v.survives=v.first or name=="Restructurer" or name=="White Tiger" or name=="The Last Vampire"
    v.burst=name=="Hunter Chairman" or name=="Grim Reaper" or name=="Aeon Robot"
    v.needHits=(match.avoidance or 0)>0 and not match.punishHits
    if v.needHits and v.fast then v.score+=math.min(42,21*match.avoidance) end
    if match.punishHits and v.fast then v.score-=48 end
    if match.punishHits and v.burst then v.score+=35 end
    if match.control and name=="Aeon Robot" then v.score+=80 end
    if match.overkill and (name=="White Tiger" or name=="Mother Shadow" or name=="Restructurer") then v.score+=42 end
    if v.outmatched and (v.survives or name=="Nameless Monster") then v.score+=30 end
    if match.front=="Goblin Slayer" and (match.monsters or {})[v.id] then
        v.badLead=true
        v.score-=18
    end
    -- Hero of Humanity deals 1.65x damage to Villains. Keep them eligible
    -- in small pools, but avoid stacking them against this wave.
    if (match.villains or {})[v.id] then v.score-=105 end
    if match.front=="Demon Emperor" then
        if name=="Hero of Humanity" then v.score+=85 end
        if name=="Hunter Chairman" or name=="Restructurer" then v.score+=45 end
    end
end
local function compareStats(p,match)
    if not match or not match.stats then return end
    local power=0
    for i,id in ipairs(p.attack) do
        local stat=match.stats[id]
        if not stat then return end
        power+=stat.power*(if p.support[i] then match.support else 1)
    end
    if power>0 then p.comparison=("Estimated enemy / team stats: %.2fx"):format(match.total/power) end
end

local finishers={
    ["Grim Reaper"]=35, ["The Last Vampire"]=38, ["Majin Warrior"]=55,
    ["Restructurer"]=40, ["Star Of Ruin"]=30, ["The Struggler"]=25,
    ["Blood Reaper"]=30, Noir=35, ["Cosmic Entity"]=35,
}
local function lastStand(cards,supports,cap,mod,loss,match)
    if cap<4 or #supports<cap or loss.count<2 or loss.lastStand then return end
    local candidates,carry,high={},nil,-math.huge
    for _,card in ipairs(cards) do
        -- Retreating openers can move behind the intended finisher.
        if card.first then continue end
        local v=table.clone(card)
        counterScore(v,match)
        v.score-=math.min(48,12*(loss.cards[v.id] or 0))
        local weight=finishers[v.name]
        if weight and not v.rear and v.score+weight>high then
            carry,high=v,v.score+weight
        end
        table.insert(candidates,v)
    end
    if not carry or #candidates<cap then return end
    carry.finisher=true
    for _,v in ipairs(candidates) do
        if v~=carry then
            if v.survives or v.name=="Nameless Monster" then v.score+=48 end
            if v.badLead then v.score-=28 end
        end
    end
    table.sort(candidates,function(a,b)
        if a.finisher~=b.finisher then return a.finisher==true end
        return sortScore(a,b)
    end)
    local p=planFor(candidates,supports,cap,mod,{name="Last Stand"},0)
    if p.attack[cap]~=carry.id or p.targets[1]~=carry.id or #p.support~=cap then return end
    p.comparison="Carry in slot "..cap
    return p
end

-- Keep the inheritance chain intact. Circle and Pitou are only eligible
-- in the opening pair of this formation, never in the general scorer.
local function miraclePlan(s,defs,axis,history,match,loss,cap,cards,skipShort)
    if cap<4 then return end
    local attack,support={},{}
    local function eligible(id)
        local used=s.usedUp or {}
        return defs[id] and not used[id] and not used[tostring(id)]
    end
    for _,v in ipairs(s.pool or {}) do
        if eligible(v.id) and not excludedAttacker(tonumber(v.id),defs[v.id].name) then attack[defs[v.id].name]=v.id end
    end
    for _,id in ipairs(s.supports or {}) do
        if eligible(id) then support[defs[id].name]=id end
    end
    local miracle,monster,dio=attack["The Miracle"],attack["Nameless Monster"],attack["The Last Vampire"]
    local circle,sword,witch,brush,captain=support["Alchemy Circle"],support["Holy Sword"],
        support["Witch of Envy"],support["Calligraphy Brush"],support["Cavalry Captain"]
    if not (miracle and monster and circle and sword and witch and brush) then return end
    local openers={"Mother Shadow","Restructurer","Six Path","Chimera Puppeteer","Majin Warrior"}
    local tried={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or h.gain>0 then break end
        if h.name=="Miracle" then tried[h.attack]=true end
    end
    local function formation(lead,useDio)
        local donor,high=nil,-math.huge
        for _,v in ipairs(cards) do
            if v.id==lead or v.id==miracle or v.id==monster or (useDio and v.id==dio) or v.first then continue end
            local power=v.donorPower
            if power>high or (power==high and v.id<donor) then donor,high=v.id,power end
        end
        if not donor then return end
        local ids={lead,donor,miracle,monster}
        local gear={circle,sword,witch,brush}
        if useDio then table.insert(ids,dio); table.insert(gear,captain) end
        local sequence=table.concat(ids,",")
        if tried[sequence] then return end
        local p={name="Miracle",carry="The Miracle",attack=ids,support=gear,targets={miracle,monster,donor,lead},
            tags=0,lines={},key="Miracle/"..sequence.."/"..table.concat(gear,",")}
        if useDio then table.insert(p.targets,dio) end
        for i,id in ipairs(ids) do
            p.tags+=math.sign((axis(id,s.axes or {}) or 1)-1)
            table.insert(p.lines,("%d. %s  +  %s"):format(i,defs[id].name,defs[gear[i]].name))
        end
        compareStats(p,match)
        return p
    end
    local full=cap>=5 and dio~=nil and captain~=nil
    if cap>=5 and not full and skipShort then return end
    for _,name in ipairs(openers) do
        if name=="Six Path" and match and match.second=="Deer Girl" then continue end
        local lead=attack[name]
        if lead then
            local p=formation(lead,full)
            if p then return p end
        end
    end
    if full and not skipShort and attack["Mother Shadow"] then return formation(attack["Mother Shadow"],false) end
end

-- Against a Villain opener followed by Hero of Humanity, test different
-- opening bursts and keep a multi-hit attacker for late damage negation.
-- Only use complete, eligible pairs. No substitutions into a partial team.
local emperorTrials={
    {{"Hunter Chairman","Witch of Envy"},{"White Tiger","Holy Sword"},{"Restructurer","Cavalry Captain"},
        {"Human Typhoon","Calligraphy Brush"},{"Mother Shadow","Turbo Granny"}},
    {{"Hero of Humanity","Witch of Envy"},{"White Tiger","Holy Sword"},{"Restructurer","Cavalry Captain"},
        {"Six Path","Calligraphy Brush"},{"Human Typhoon","Turbo Granny"}},
    {{"Hamon Practitioners","Turbo Granny"},{"Hunter Chairman","Holy Sword"},{"Hero of Humanity","Witch of Envy"},
        {"White Tiger","Calligraphy Brush"},{"Human Typhoon","Cavalry Captain"}},
}
-- When raw HP cannot absorb a hit, try shields, forced enemy attacks and
-- fatal-hit effects. Brush protects the controller even if its damage falls.
local reversalTrials={
    {{"White Tiger","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},{"Restructurer","Cavalry Captain"},
        {"Grim Reaper","Turbo Granny"},{"The Last Vampire","Ninja Mice"}},
    {{"Six Path","Holy Sword"},{"Nameless Monster","Witch of Envy"},{"White Tiger","Calligraphy Brush"},
        {"Restructurer","Cavalry Captain"},{"The Last Vampire","Turbo Granny"}},
    {{"Hamon Practitioners","Turbo Granny"},{"Mother Shadow","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Hunter Chairman","Cavalry Captain"},{"Grim Reaper","Ninja Mice"}},
    {{"Majin Warrior","Holy Sword"},{"The Last Vampire","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Restructurer","Cavalry Captain"},{"Mother Shadow","Turbo Granny"}},
}
-- Keep the player's Holy Sword -> Miracle pairing. Pushing Soul Warrior
-- back here would bring Deer Girl and her summon into play immediately.
local deerTrials={
    {{"Hunter Chairman","Holy Sword"},{"The Miracle","Witch of Envy"},{"Restructurer","Ninja Mice"},
        {"The Last Vampire","Cavalry Captain"},{"Mother Shadow","Alchemy Circle"}},
    {{"Restructurer","Holy Sword"},{"The Miracle","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"The Last Vampire","Cavalry Captain"},{"Mother Shadow","Turbo Granny"}},
    {{"Grim Reaper","Holy Sword"},{"The Miracle","Witch of Envy"},{"Restructurer","Ninja Mice"},
        {"The Last Vampire","Cavalry Captain"},{"Mother Shadow","Turbo Granny"}},
    {{"Hunter Chairman","Holy Sword"},{"The Miracle","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Restructurer","Cavalry Captain"},{"The Last Vampire","Turbo Granny"}},
}
-- Blue Judas dodges the first two attacks. Try the three-hit Vampire
-- around the middle of the deck, with Majin Warrior as a second option.
local dodgeTrials={
    {{"Restructurer","Holy Sword"},{"The Miracle","Witch of Envy"},{"The Last Vampire","Cavalry Captain"},
        {"Majin Warrior","Ninja Mice"},{"Mother Shadow","Death Surgeon"}},
    {{"Hunter Chairman","Holy Sword"},{"The Miracle","Witch of Envy"},{"The Last Vampire","Cavalry Captain"},
        {"Restructurer","Ninja Mice"},{"Mother Shadow","Turbo Granny"}},
    {{"Restructurer","Ninja Mice"},{"The Last Vampire","Cavalry Captain"},{"Majin Warrior","Holy Sword"},
        {"The Miracle","Witch of Envy"},{"Mother Shadow","Death Surgeon"}},
    {{"Grim Reaper","Holy Sword"},{"The Miracle","Witch of Envy"},{"The Last Vampire","Cavalry Captain"},
        {"Restructurer","Ninja Mice"},{"Mother Shadow","Turbo Granny"}},
}
-- A forced attack can hit the current enemy or another random enemy.
-- Try a later entry and an earlier one. There is no target selector.
local monsterTrials={
    {{"Hamon Practitioners","Ninja Mice"},{"The Last Vampire","Witch of Envy"},{"Restructurer","Turbo Granny"},
        {"Nameless Monster","Calligraphy Brush"},{"Mother Shadow","Cavalry Captain"}},
    {{"Hamon Practitioners","Ninja Mice"},{"The Last Vampire","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Majin Warrior","Turbo Granny"},{"Mother Shadow","Cavalry Captain"}},
}
local monsterCoreTrials={
    {{"The Last Vampire","Ninja Mice"},{"Majin Warrior","Holy Sword"},{"The Miracle","Witch of Envy"},
        {"Nameless Monster","Calligraphy Brush"},{"Mother Shadow","Death Surgeon"}},
    {{"The Last Vampire","Ninja Mice"},{"Nameless Monster","Calligraphy Brush"},{"The Miracle","Witch of Envy"},
        {"Restructurer","Cavalry Captain"},{"Mother Shadow","Death Surgeon"}},
}
local function hasCircle(s)
    local used=s.usedUp or {}
    return table.find(s.supports or {},1000000060) and not used[1000000060] and not used["1000000060"]
end
local function makePairs(name,pairsList,available,gear)
    local p={name=name,attack={},support={},lines={},tags=0}
    for i,pair in ipairs(pairsList) do
        local card,sup=available[pair[1]],gear[pair[2]]
        if not card or not sup then return end
        p.attack[i],p.support[i]=card.id,sup
        p.tags+=math.sign(card.mult-1)
        if pair[2]=="Witch of Envy" then p.carry=card.name end
        p.lines[i]=("%d. %s  +  %s"):format(i,pair[1],pair[2])
    end
    p.targets=table.clone(p.attack)
    local lead=table.find(p.support,gear["Witch of Envy"])
    p.targets[1],p.targets[lead]=p.targets[lead],p.targets[1]
    p.key=name.."/"..table.concat(p.attack,",").."/"..table.concat(p.support,",")
    return p
end
local function pairedPlan(cards,supports,match,loss,trials,s)
    local reversal=trials==reversalTrials
    local relay=trials==deerTrials or trials==dodgeTrials
    local monster=trials==monsterTrials or trials==monsterCoreTrials
    local available,gear={},{}
    for _,v in ipairs(cards) do
        if monster or reversal or relay or not match.villains[v.id] then available[v.name]=v end
    end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    -- Only this exact Mother Shadow pairing uses Circle in the rear.
    if trials==deerTrials and hasCircle(s) then gear["Alchemy Circle"]=1000000060 end
    local name=if relay then "Relay" elseif reversal then "Reversal" else "Vanguard"
    if monster then name=if trials==monsterCoreTrials then "Core" else "Monster" end
    for _,pairsList in ipairs(trials) do
        local p=makePairs(name,pairsList,available,gear)
        if not p then continue end
        local order=table.concat(p.attack,",")
        if not monster and (loss.orders[order] or (not relay and loss.teams[teamKey(order)])) then continue end
        if monster then
            if loss[p.key] then continue end
            p.comparison="Brush + Nameless Monster • Random forced attacks"
            return p
        end
        compareStats(p,match)
        if relay then
            p.comparison=if trials==deerTrials then "Keep Deer Girl behind the opener" else "Multi-hit attacks for Blue Judas"
        end
        return p
    end
end

-- Grim Reaper's mark is random. Compare repeated finishes across build names
-- instead of discarding the strongest lineup after six accumulated losses.
local function reaperPlan(cards,supports,history,floor)
    local available,gear,results={},{},{}
    for _,v in ipairs(cards) do available[v.name]=v end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    local reports,streak=0,0
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor or h.gain~=0 then break end
        if h.name=="Reaper" and streak==#history-i then streak+=1 end
        local o=h.outcome
        if not o or o.total~=5 or o.floor~=floor+1 or h.relic~=EVOLUTION or not h.support then continue end
        reports+=1
        local key=h.attack.."/"..table.concat(h.support,",")
        local r=results[key] or {n=0,finals=0,lowest=1,total=0,consecutive=0}
        results[key]=r
        r.n+=1
        if r.consecutive==#history-i then r.consecutive+=1 end
        if o.down==4 then r.finals+=1 end
        r.lowest=math.min(r.lowest,o.hpLeft)
        r.total+=o.hpLeft
    end
    -- Leave room for the other strategies and for missing battle reports.
    if reports<2 or streak>=9 then return end
    local best,high=nil,-math.huge
    for i,pair in ipairs({{"Turbo Granny","Cavalry Captain"},{"Holy Sword","Cavalry Captain"},
        {"Turbo Granny","Magic Library"}}) do
        local p=makePairs("Reaper",{{"Hamon Practitioners","Ninja Mice"},{"The Last Vampire","Witch of Envy"},
            {"Restructurer",pair[1]},{"Grim Reaper","Calligraphy Brush"},{"Mother Shadow",pair[2]}},available,gear)
        if not p then continue end
        local r=results[table.concat(p.attack,",").."/"..table.concat(p.support,",")]
        local score=if i==1 then 0.72 else 0.55
        if r then
            if r.consecutive>=4 or (r.n>=3 and r.finals==0) then continue end
            score=0.45*(1-r.lowest)+0.3*(1-r.total/r.n)+0.25*r.finals/r.n
            -- Give the original lineup a sample before judging one unlucky mark.
            if i==1 and r.n<3 then score=math.max(score,0.6) end
            p.comparison=("Reaper • 4/5 down in %d/%d • Best %.1f%% enemy HP left"):format(
                r.finals,r.n,r.lowest*100)
        else
            p.comparison="Grim Reaper + Brush • "..pair[1].." / "..pair[2]
        end
        if score>high then best,high=p,score end
    end
    return best
end

-- Six Path pushes a defense-piercing opener to the back. Compare attempts
-- with the same support order and gear, including earlier Disrupt runs.
local function pushbackPlan(cards,supports,history,floor)
    local byName,byId,gear={},{},{}
    for _,v in ipairs(cards) do byName[v.name]=v.id; byId[v.id]=v end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    local names={"Witch of Envy","Calligraphy Brush","Turbo Granny","Ninja Mice","Cavalry Captain"}
    local attached={}
    for i,name in ipairs(names) do
        if not gear[name] then return end
        attached[i]=gear[name]
    end
    local lead=byName["Six Path"]
    if not lead then return end
    local supportKey=table.concat(attached,",")
    local results={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor or h.gain~=0 then break end
        if h.relic~=EVOLUTION or not h.support
            or table.concat(h.support,",")~=supportKey or tonumber(h.attack:match("^%d+"))~=lead then continue end
        local r=results[h.attack] or {used=0,samples=0,score=0}
        results[h.attack]=r
        r.used+=1
        local o=h.outcome
        if o and o.floor==floor+1 and o.total==5 then
            r.samples+=1
            r.score+=0.55*o.down/5+0.45*(1-o.hpLeft)
        end
    end
    local best,high=nil,0
    for sequence,r in pairs(results) do
        local score=(r.score+0.4)/(r.samples+1)
        local ids={}
        for str in sequence:gmatch("%d+") do
            local id=tonumber(str)
            if byId[id] and not table.find(ids,id) then table.insert(ids,id) end
        end
        if #ids==5 and (score>high or (score==high and sequence<best.sequence)) then
            best,high={ids=ids,sequence=sequence,used=r.used},score
        end
    end
    local function lineup(ids,description)
        local p={name="Pushback",attack=ids,support=attached,targets=table.clone(ids),lines={},tags=0,
            carry="Six Path",comparison=description,
            key="Pushback/"..table.concat(ids,",").."/"..supportKey}
        for i,id in ipairs(ids) do
            local v=byId[id]
            p.tags+=math.sign(v.mult-1)
            p.lines[i]=("%d. %s  +  %s"):format(i,v.name,names[i])
        end
        return p
    end
    local seed={lead,byName["The Miracle"],byName["White Tiger"],byName["The Last Vampire"],byName.Restructurer}
    for i=1,5 do if not seed[i] then return end end
    if not best then return lineup(seed,"Move Shining One to the back") end
    if high>=0.5 and best.used<3 then return lineup(best.ids,"Retry • best average against this wave") end
    local parent=if high>=0.45 then best.ids else seed
    -- Try a single heavy hit instead of several small hits against Witch of
    -- Dreams and Ice Captain. Preserve the other four pairs for comparison.
    local changes={{4,"Hunter Chairman"},{4,"Grim Reaper"},{2,"Nameless Monster"},{3,"Grim Reaper"},
        {4,"The Last Vampire"},{2,"The Miracle"},{3,"Majin Warrior"},{3,"White Tiger"},
        {5,"Hunter Chairman"},{5,"Restructurer"},{2,"White Tiger"},{4,"Nameless Monster"}}
    for _,change in ipairs(changes) do
        local slot,id=change[1],byName[change[2]]
        if not id or table.find(parent,id) then continue end
        local ids=table.clone(parent)
        ids[slot]=id
        if not results[table.concat(ids,",")] then
            return lineup(ids,("Testing slot %d • %s"):format(slot,change[2]))
        end
    end
end

-- Compare the actual lineup across build labels, including after a reload.
local function loadoutKey(h)
    if h.attack and h.support and h.omit and h.relic then
        return h.attack.."/"..table.concat(h.support,",").."/"..h.omit.."/"..h.relic
    end
    return h.key
end
-- Find a recurring survivor and a lineup that has already reached it.
-- Keep the opener, its backup, rear helpers, gear and support order intact.
local function refineFinish(history,floor,match,cards,supports,loss)
    local groups,seen,survivors={},{},{}
    local samples,trials=0,0
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor then break end
        local key=loadoutKey(h)
        if key then seen[key]=true end
        if h.name=="Adapt" then trials+=1 end
        local o=h.outcome
        if not o or o.floor~=floor+1 or o.total~=5 or not o.survivors or #o.survivors~=5-o.down then continue end
        samples+=1
        local counted={}
        for _,v in ipairs(o.survivors) do
            if match.enemies[v.name] and not counted[v.name] then
                survivors[v.name]=(survivors[v.name] or 0)+1
                counted[v.name]=true
            end
        end
        if not h.omit or not h.support or #h.support~=5 or not h.targets or #h.targets~=5
            or h.relic~=EVOLUTION then continue end
        local g=groups[key] or {n=0,sum=0,peak=0}
        groups[key]=g
        local score=0.55*o.down/5+0.45*(1-o.hpLeft)
        g.n+=1
        g.sum+=score
        if score>g.peak then g.peak,g.row=score,h end
    end
    if samples<3 or trials>=8 then return end
    local target,hits=nil,0
    for name,n in pairs(survivors) do
        if n>hits or (n==hits and match.enemies[name].position>match.enemies[target].position) then
            target,hits=name,n
        end
    end
    if hits<3 or hits/samples<0.6 then return end
    local byId,gear={},{}
    for _,v in ipairs(cards) do byId[v.id]=v end
    for _,v in ipairs(supports) do gear[v.id]=v.name end
    local best,high=nil,-math.huge
    for _,g in pairs(groups) do
        local h=g.row
        if not h or h.outcome.down<3 or g.peak<0.6 then continue end
        local ids={}
        for str in h.attack:gmatch("%d+") do
            local id=tonumber(str)
            if byId[id] and not table.find(ids,id) then table.insert(ids,id) end
        end
        if #ids~=5 or not table.find(ids,h.targets[1]) then continue end
        local legal=true
        for _,id in ipairs(h.support) do if not gear[id] then legal=false; break end end
        if not legal then continue end
        -- A lucky result alone shouldn't outweigh repeated progress.
        local quality=0.55*g.peak+0.45*(g.sum+0.45)/(g.n+1)
        if quality>high or (quality==high and h.attack<best.row.attack) then
            best,high={row=h,ids=ids},quality
        end
    end
    if not best then return end
    local h,ids=best.row,best.ids
    local enemy=match.enemies[target]
    local chosen,top=nil,-math.huge
    for slot=5,3,-1 do
        local old=byId[ids[slot]]
        if old.rear or old.id==h.targets[1] or gear[h.support[slot]]=="Holy Sword" then continue end
        for _,v in ipairs(cards) do
            if v.first or v.rear or table.find(ids,v.id) then continue end
            local trial=table.clone(ids)
            trial[slot]=v.id
            local sequence=table.concat(trial,",")
            local key=sequence.."/"..table.concat(h.support,",").."/"..h.omit.."/"..h.relic
            if seen[key] then continue end
            local score=v.score+slot*15
            if old.name=="Restructurer" or old.name=="The Last Vampire" then score-=75 end
            if v.name=="Nameless Monster" and target=="Noir" then
                score+=if gear[h.support[slot]]=="Calligraphy Brush" then 200 else 115
            elseif v.name=="Hunter Chairman" and enemy.monster then score+=115
            elseif v.name=="Hero of Humanity" and enemy.villain then score+=140
            elseif v.name=="Majin Warrior" and slot>=4 and not match.punishHits then score+=80
            elseif v.name=="The Last Vampire" and not match.punishHits then score+=45 end
            if v.name=="Six Path" then score-=95 end
            local evidence=loss.results[v.id]
            if evidence then score+=70*(evidence.sum-0.5*evidence.n)/(evidence.n+2) end
            if score>top or (score==top and v.id<chosen.id) then
                chosen,top={ids=trial,slot=slot,id=v.id,key=key},score
            end
        end
    end
    if not chosen then return end
    local targets=table.clone(h.targets)
    local index=table.find(targets,ids[chosen.slot])
    if not index then return end
    targets[index]=chosen.id
    local p={name="Adapt",key="Adapt/"..chosen.key,attack=chosen.ids,support=table.clone(h.support),
        targets=targets,tags=0,lines={},carry=byId[targets[1]].name,
        comparison=("%s survived %d/%d • testing %s in slot %d"):format(target,hits,samples,byId[chosen.id].name,chosen.slot)}
    for i,id in ipairs(p.attack) do
        p.tags+=math.sign(byId[id].mult-1)
        p.lines[i]=("%d. %s  +  %s"):format(i,byId[id].name,gear[p.support[i]])
    end
    return p
end
-- Allow up to six attempts for a very close finish, otherwise three.
local function retryBest(history,s,cards,supports,cap)
    local counts,best,high,close={},nil,0,false
    local available,gear={},{}
    for _,v in ipairs(cards) do available[v.id]=true end
    for _,v in ipairs(supports) do gear[v.id]=true end
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or h.gain~=0 then break end
        local key=loadoutKey(h)
        if key then counts[key]=(counts[key] or 0)+1 end
    end
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or h.gain~=0 then break end
        local o=h.outcome
        if not o or o.floor~=s.floor+1 or o.total<3 or o.down/o.total<0.6 then continue end
        local near=o.down==o.total-1 and o.hpLeft<=0.12
        if not h.key or counts[loadoutKey(h)]>=(if near then 6 else 3) then continue end
        if not h.support or not h.targets or not h.omit or not h.carry or not h.lines then continue end
        if h.relic~=EVOLUTION then continue end
        local ids={}
        for str in h.attack:gmatch("%d+") do
            if available[tonumber(str)] then table.insert(ids,tonumber(str)) end
        end
        if #ids~=cap or #h.support~=cap then continue end
        local ok=true
        for slot,id in ipairs(h.support) do
            if not gear[id] and not (h.name=="Relay" and slot==5 and ids[slot]==1000000095
                and id==1000000060 and hasCircle(s)) then ok=false; break end
        end
        local score=o.down/o.total+0.5*(1-o.hpLeft)+(if near then 1 else 0)
        if ok and score>high then
            close=near
            best={name=h.name,attack=ids,support=h.support,targets=h.targets,tags=h.tags or 0,lines=h.lines,
                key=h.key,carry=h.carry,
                comparison=("Retry • %d/%d down, %.1f%% enemy HP left"):format(o.down,o.total,o.hpLeft*100)}
            high=score
        end
    end
    return best,close
end

local coreNames={"The Last Vampire","Majin Warrior","The Miracle","Restructurer","Mother Shadow"}
local coreGear={"Ninja Mice","Holy Sword","Witch of Envy","Cavalry Captain","Death Surgeon"}
local coreSlots={{3},{1,3},{1,3,5},{1,2,3,5},{1,2,3,4,5}}

-- Compare only teams rebuilt from the current pool. Old strategies and unavailable
-- cards must never re-enter through a saved close loss.
local function coreResults(history,floor,mode)
    local results={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor or h.gain~=0 then break end
        if h.name~=(mode or "Core") or not h.key then continue end
        local r=results[h.key] or {count=0,limit=1,peak=0,sum=0,reports=0,last=i}
        results[h.key]=r
        r.count+=1
        local o=h.outcome
        if not o or o.floor~=floor+1 or o.total<1 then continue end
        local score=0.55*o.down/o.total+0.45*(1-o.hpLeft)
        r.peak=math.max(r.peak,score)
        r.sum+=score
        r.reports+=1
        if o.total>=3 and o.down/o.total>=0.6 then
            r.limit=math.max(r.limit,if o.down==o.total-1 and o.hpLeft<=0.12 then 6 else 3)
        end
    end
    return results
end

-- Only counter a verified rematch. Keep the original support slots and let
-- the normal history scores decide when a close result deserves a retry.
local function coreCounters(match,last,floor,main,bench,highStat,consider)
    local names,enemies=match.names or {},match.enemies or {}
    local front=enemies[match.front] or {}
    local threat=front
    local o=last and last.finish==floor and last.outcome
    if o and o.floor==floor+1 and o.survivors and o.survivors[1] then
        threat=enemies[o.survivors[1].name] or front
    end
    local available={}
    for i,v in ipairs(bench) do
        if i>4 or not highStat(v) then break end
        available[v.name]=v
    end
    local dio,majin,miracle,restructurer,mother=table.unpack(main)
    local hamon,six=available["Hamon Practitioners"],available["Six Path"]
    local tornado=match.front=="Terrible Tornado" and match.second=="Zenin Woman"
        and match.third=="Gunmaster" and names["The Phoenix"] and names["Number 8"]
    local push=tornado or front.entryControl or match.front=="Shining One"
    if push and six and match.second~="Deer Girl" then
        local reason="Push "..match.front.." to the back"
        consider({six,dio,miracle,restructurer,mother},reason)
        consider({six,majin,miracle,dio,mother},reason)
    end
    if threat.punishHits or (match.punishHits and not threat.avoidance) then
        local heavy=available["Grim Reaper"] or available["Sword Saint"]
        if heavy then
            consider({heavy,restructurer,miracle,dio,mother},"Delay multi-hit attacks against hit reactions")
            consider({restructurer,heavy,miracle,dio,mother},"Use a single-hit Holy Sword donor")
        else
            consider({restructurer,dio,miracle,majin,mother},"Delay multi-hit attacks against hit reactions")
        end
    elseif threat.avoidance or (match.avoidance or 0)>0 then
        consider({dio,restructurer,miracle,majin,mother},"Multi-hit attacks against dodge and shields")
        consider({restructurer,dio,miracle,majin,mother},"Save multi-hit attacks for later slots")
    end
    if hamon and (push or match.overkill or names["Hero of Humanity"]) then
        consider({hamon,dio,miracle,restructurer,mother},"Hamon opens before The Last Vampire")
    end
end

local function corePlan(s,cards,supports,cap,history,match)
    cap=math.min(cap,#cards)
    if cap==0 then return end
    local slots=coreSlots[cap]
    local main,bench,gear={},{},{}
    local stats=match and match.stats or {}
    local function power(v) return (stats[v.id] or {}).power or v.donorPower end
    local strongest=0
    for _,v in ipairs(cards) do
        strongest=math.max(strongest,power(v))
        local slot=table.find(coreNames,v.name)
        if slot then main[slot]=v else table.insert(bench,v) end
    end
    table.sort(bench,function(a,b)
        if power(a)==power(b) then return a.id<b.id end
        return power(a)>power(b)
    end)
    for _,v in ipairs(supports) do gear[v.name]=v end
    local lineup,equipped,used,missing={},{},{},{}
    for i,slot in ipairs(slots) do
        lineup[i]=main[slot]
        if not lineup[i] then table.insert(missing,i) end
        local item=gear[coreGear[if cap<=3 and slot==1 then 2 else slot]]
        if item then equipped[i]=item; used[item.id]=true end
    end
    -- Reserve the pictured pairs before filling any holes in the weekly pool.
    for i=1,cap do
        if equipped[i] then continue end
        for _,item in ipairs(supports) do
            if not used[item.id] then equipped[i]=item; used[item.id]=true; break end
        end
    end
    -- The server accepts only a dense prefix. Move an otherwise unreachable
    -- support forward if there are fewer supports than attackers.
    local support={}
    for i=1,math.min(cap,#supports) do
        if not equipped[i] then
            for j=cap,i+1,-1 do
                if equipped[j] then equipped[i],equipped[j]=equipped[j],nil; break end
            end
        end
        support[i]=equipped[i].id
    end
    local results=coreResults(history,s.floor)
    local best,high=nil,-math.huge
    local function consider(team,reason)
        local ids={}
        for i=1,cap do ids[i]=team[i].id end
        local key="Core/"..table.concat(ids,",").."/"..table.concat(support,",")
        local r=results[key]
        local score=1
        if r then
            score=(r.peak+r.sum/math.max(1,r.reports))/2
            if r.count<r.limit then score+=2
            else score-=0.08*r.count+0.01*r.last end
        end
        if score<=high then return end
        high=score
        local p={name="Core",key=key,attack=ids,support=support,targets={},lines={},tags=0,
            comparison=reason}
        if r then p.comparison="Retry • Attempts on this wave: "..r.count end
        for i,v in ipairs(team) do
            p.tags+=math.sign(v.mult-1)
            p.lines[i]=("%d. %s  +  %s"):format(i,v.name,if support[i] then equipped[i].name else "No support")
        end
        for _,slot in ipairs({3,1,2,4,5}) do
            local i=table.find(slots,slot)
            if i then
                table.insert(p.targets,ids[i])
                p.carry=p.carry or team[i].name
            end
        end
        best=p
    end
    -- A reduced cap may leave another original attacker available as a fill.
    for _,slot in ipairs({2,4,5,1}) do
        if main[slot] and not table.find(slots,slot) and #missing>0 then
            lineup[table.remove(missing,1)]=main[slot]
        end
    end
    local function fill(team,index,v)
        team[index]=v
        -- Retreating openers cannot reliably pass Holy Sword to The Miracle.
        if v.first and index~=1 and team[1] and not team[1].first then
            team[1],team[index]=v,team[1]
        end
    end
    local replacements={}
    local function highStat(v)
        return power(v)>=math.max(0.9*power(bench[1]),0.85*strongest)
    end
    if #missing==0 then
        if cap==5 and match and match.size==5 then
            coreCounters(match,history[#history],s.floor,main,bench,highStat,consider)
        end
        consider(lineup)
        for _,slot in ipairs({4,2}) do
            local index=table.find(slots,slot)
            if index then table.insert(replacements,index) end
        end
    else
        for i=1,#missing-1 do fill(lineup,missing[i],bench[i]) end
        replacements[1]=missing[#missing]
    end
    for i=math.max(1,#missing),math.min(#bench,math.max(4,#missing)) do
        local v=bench[i]
        if best and not highStat(v) then break end
        for _,index in ipairs(replacements) do
            local team=table.clone(lineup)
            fill(team,index,v)
            consider(team)
        end
    end
    return best
end

-- Week 24: preserve the opening carry and change one supporting pair at a time.
local function shiningPlan(cards,supports,history,floor)
    local available,gear={},{}
    for _,v in ipairs(cards) do available[v.name]=v end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    local results=coreResults(history,floor,"Shining")
    local shield={"Double seven","Raccoon"}
    local heal={"False Archon","Calligraphy Brush"}
    local guard={"Guardian Of Secrets","Mysterious Elixir"}
    local buff={"Celeb 17","Raccoon"}
    local best,high=nil,-math.huge
    local function try(a,b,c,reason)
        local p=makePairs("Shining",{{"Shining One","Witch of Envy"},a,b,c},available,gear)
        if not p then return end
        local r=results[p.key]
        local score=1
        if r then
            score=(r.peak+r.sum/math.max(1,r.reports))/2
            if r.count<r.limit then score+=2
            else score-=0.08*r.count+0.01*r.last end
        end
        if score>high then
            p.comparison=reason
            best,high=p,score
        end
    end
    try(shield,heal,guard,"Opening shield, healing and fatal hit protection")
    try(shield,{"Celeb 17","Calligraphy Brush"},guard,"Opening shield and team stat boost")
    try(buff,heal,guard,"Team stat boost and healing")
    try(shield,heal,{"Celeb 17","Mysterious Elixir"},"Opening shield and bonus HP")
    try(shield,{"Japan's Defense","Calligraphy Brush"},guard,"Share incoming damage")
    try(buff,{"Japan's Defense","Calligraphy Brush"},guard,"Boost stats and share damage")
    return best
end

-- Compare candidates only against attempts that ended on this exact wave.
local anchors={["Shining One"]=455,["Sovereign of Dawn"]=392,["Magic Emperor"]=366,
    ["Gothic Idol"]=338,["Solar Archer"]=323,["The Miracle"]=363,["The Last Vampire"]=361,
    ["Cosmic Entity"]=390,["Blood Reaper"]=344,Noir=350}
local helpers={["Guardian Of Secrets"]=376,["Double seven"]=355,["False Archon"]=350,
    ["Celeb 17"]=332,["Japan's Defense"]=325,["Mother Shadow"]=345}
function P.priority(s,defs,base,axis)
    local result={}
    local cards=pool(s,defs,base,axis)
    for _,v in ipairs(cards) do
        result[v.id]=(anchors[v.name] and anchors[v.name]+(v.donorPower-750)*0.19 or v.score)
            -(if helpers[v.name] or v.rear then 185 else 0)
    end
    return result
end
local function adaptive(s,defs,base,axis,history,match)
    local cards,supports=pool(s,defs,base,axis)
    if #cards==0 then return end
    local cap=math.min(#cards,math.clamp(tonumber(s.attackerCap) or 5,1,5))
    local loss=setbacks(s,history)
    local runHistory={}
    local survivors={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor then break end
        local record=table.clone(h)
        record.gain=0
        table.insert(runHistory,1,record)
        local o=h.outcome
        if match and o and o.floor==s.floor+1 then
            for _,enemy in ipairs(o.survivors or {}) do
                if match.names[enemy.name] then
                    survivors[enemy.name]=(survivors[enemy.name] or 0)+1
                end
            end
        end
    end
    local trials=coreResults(runHistory,s.floor,"Adaptive")
    local wall,hits=nil,1
    for name,n in pairs(survivors) do
        if n>hits or (n==hits and wall and name<wall) then wall,hits=name,n end
    end
    local pinned
    for _,v in ipairs(cards) do
        local text=(defs[v.id].abilityDesc or ""):lower()
        local name=v.name
        local stat=(v.donorPower-750)*0.19
        if anchors[name] then v.score=anchors[name]+stat end
        if helpers[name] then v.score=helpers[name]+stat*0.45; v.rear=true end
        if name==s.preferred then pinned=v end
        if v.rear and helpers[name] then v.score+=12 end
        counterScore(v,match)
        v.pierce=text:find("ignor",1,true) and text:find("defens",1,true)
        v.revive=text:find("fatal hit",1,true) or text:find("revive",1,true)
        v.splash=text:find("all other enemies",1,true) or text:find("all enemies",1,true)
        if match then
            if wall then
                local enemy=match.enemies[wall]
                if enemy and enemy.punishHits and v.pierce then v.score+=42 end
                if enemy and enemy.avoidance and v.fast and not match.punishHits then v.score+=32 end
                if enemy and enemy.position>1 and v.splash then v.score+=32 end
                if enemy and enemy.position==1 and v.burst then v.score+=32 end
            end
            if match.armor and v.pierce then v.score+=48 end
            if match.scaling and (v.burst or name=="Gothic Idol" or name=="Shining One") then v.score+=27 end
            if match.control and text:find("immune",1,true) then v.score+=34 end
            if match.punishHits and v.pierce then v.score+=22 end
            if match.avoidance and match.avoidance>0 and name=="Double seven" then v.score+=35 end
            if match.maxCut and (name=="False Archon" or name=="Japan's Defense") then v.score-=28 end
        end
        local evidence=loss.results[v.id]
        if evidence then v.score+=35*(evidence.sum/evidence.n-0.5) end
        v.score-=math.min(45,(loss.streak[v.id] or 0)*7)
        local openerPenalty=math.min(95, (loss.openers[v.id] or 0)*math.max(0,loss.count-2)*5)
        v.lead=v.score-openerPenalty-(if v.rear then 185 elseif v.badLead then 90 elseif v.first then 55 else 0)
    end
    table.sort(cards,function(a,b) if a.lead==b.lead then return a.id<b.id end return a.lead>b.lead end)
    local best,high=nil,-math.huge
    local function candidate(lead,variant,swap)
        local ranked={}
        for _,v in ipairs(cards) do
            if v==lead then continue end
            local x=table.clone(v)
            if variant=="Escort" and helpers[x.name] then x.score+=240 end
            if variant=="Guard" and (x.revive or x.name=="Double seven" or x.name=="Guardian Of Secrets") then x.score+=60 end
            if variant=="Burst" and (x.burst or x.pierce or x.name=="Celeb 17") then x.score+=80 end
            if variant=="Pressure" and (x.splash or x.name=="Magic Emperor" or x.name=="Gothic Idol") then x.score+=95 end
            if variant=="Sustain" and (x.name=="Japan's Defense" or x.name=="False Archon") then x.score+=65 end
            table.insert(ranked,x)
        end
        table.sort(ranked,sortScore)
        if swap and ranked[cap] then
            local depth=math.min(#ranked-cap,math.floor(loss.count/4))
            ranked[swap]=ranked[cap+depth]
        end
        local party={lead}
        for i=1,cap-1 do table.insert(party,ranked[i]) end
        local p={name="Adaptive",attack={},support={},targets={},lines={},tags=0,carry=lead.name,adaptive=true}
        local gear=table.clone(supports)
        local score=lead.lead*0.55
        local sins,backline=0,0
        local frontThreat=match and (match.avoidance or 0)>0
        for i,v in ipairs(party) do
            if helpers[v.name] and i>1 then
                backline+=1
                if backline<=2 then score+=if lead.name=="Shining One" then 21 else 10 end
                if frontThreat and v.name=="Double seven" then score+=15 end
                if v.name=="Guardian Of Secrets" and not lead.revive then score+=15 end
            end
            local idx,weight=nil,-math.huge
            for j,g in ipairs(gear) do
                local w=g.score
                if i==1 and g.name=="Witch of Envy" then w+=200 end
                if v.name=="Double seven" and g.name=="Raccoon" then w+=200 end
                if v.name=="False Archon" and g.name=="Calligraphy Brush" then w+=180 end
                if v.name=="Guardian Of Secrets" and g.name=="Mysterious Elixir" then w+=200 end
                if v.revive and g.name=="Calligraphy Brush" then w-=120 end
                if variant=="Pressure" and i==1 and frontThreat and g.name=="Turbo Granny" then w+=310 end
                if variant=="Burst" and g.name=="Cavalry Captain" and not v.rear then w+=80 end
                if w>weight then idx,weight=j,w end
            end
            local g=idx and table.remove(gear,idx)
            p.attack[i],p.targets[i]=v.id,v.id
            if g then p.support[i]=g.id end
            p.tags+=math.sign(v.mult-1)
            if s.sinIds and s.sinIds[v.id] then sins+=1 end
            p.lines[i]=("%d. %s  +  %s"):format(i,v.name,g and g.name or "No support")
            score+=(v.baseScore or v.score)/cap
        end
        p.relic=if sins>=2 then "relic_wrath" else EVOLUTION
        p.key="Adaptive/"..table.concat(p.attack,",").."/"..table.concat(p.support,",")
        local composition=teamKey(table.concat(p.attack,","))
        score-=math.min(45,(loss.teams[composition] or 0)*19)
        local r=trials[p.key]
        if r then
            local quality=if r.reports>0 then (r.peak+r.sum/r.reports)/2 else 0
            score+=if r.count<math.min(r.limit,3) and quality>=0.75 then 65 else 45*quality-75-18*r.count
        end
        if score>high then
            high,best=score,p
            p.comparison=("Floor %d | %s | %s | %d setbacks"):format(s.floor+1,
                match and match.front or "Unverified wave",variant,loss.count)
            if wall then p.comparison..=" | Survivor: "..wall.." x"..hits end
        end
    end
    for _,v in ipairs(cards) do v.baseScore=v.score end
    for i=1,if pinned then 1 else math.min(4,#cards) do
        local lead=pinned or cards[i]
        for _,kind in ipairs({"Balanced","Escort","Guard","Burst","Pressure","Sustain"}) do
            candidate(lead,kind)
        end
        if loss.count>0 and cap<#cards then
            for j=1,cap-1 do candidate(lead,"Balanced",j) end
        end
    end
    return best
end

local function selectTeam(s,defs,base,axis,history,match,skipLastStand,preferMiracle,skipShort,coreOnly)
    local best,high=nil,-math.huge
    local cap=math.clamp(tonumber(s.attackerCap) or 5,1,5)
    local cards,supports=pool(s,defs,base,axis)
    if P.floorTarget(s) then
        if cap~=4 then return end
        return shiningPlan(cards,supports,history,s.floor)
    end
    local shining=match and match.enemies and match.enemies["Shining One"]
    if not s.deckLocked and cap==5 and shining and shining.position==4 and match.size==5 then
        local tried={}
        local mode=if coreOnly then "Core" else "Monster"
        for i=#history,1,-1 do
            local h=history[i]
            if h.finish~=s.floor or h.gain~=0 then break end
            if h.name==mode and h.key then tried[h.key]=true end
        end
        local retry,close=retryBest(history,s,cards,supports,cap)
        if close and (not coreOnly or retry.name=="Core") then return retry end
        if not coreOnly and match.front=="The Vandal" and match.second=="Terrible Tornado"
            and match.third=="Primera Espada" and match.names["Psychic Girl"] then
            local reaper=reaperPlan(cards,supports,history,s.floor)
            if reaper then return reaper end
        end
        if retry and retry.name==mode then return retry end
        local p=pairedPlan(cards,supports,match,tried,if coreOnly then monsterCoreTrials else monsterTrials,s)
        if p then return p end
    end
    if coreOnly then return corePlan(s,cards,supports,cap,history,match) end
    local mod=(s.modifier or {}).id
    local last=history[#history]
    local single=last and last.finish==s.floor and last.enemies==1
    local loss=setbacks(s,history)
    local opp=match and match.names or {}
    local stalled=last and last.finish==s.floor and last.gain==0 and history[#history-1]
        and history[#history-1].finish==s.floor and history[#history-1].gain==0
    local counter=stalled and opp["Hero of Humanity"] and next(match.villains or {})
    local relay
    if match and match.size==5 and cap==5 and not s.deckLocked then
        if match.front=="Soul Warrior" and match.second=="Deer Girl" and opp["Camera Girl"] then
            relay=deerTrials
        elseif match.third=="Blue Judas" and opp["Fairy Tactician"] then
            relay=dodgeTrials
        end
    end
    local relayRetry=relay and last and last.name=="Relay" and last.finish==s.floor and last.gain==0
    if (stalled or relayRetry) and not s.deckLocked and match and s.loadoutEnabled then
        local retry,close=retryBest(history,s,cards,supports,cap)
        if close then return retry end
        if cap==5 and match.size==5 and match.front=="Shining One" and
            (opp["Witch of Dreams"] or opp["Ice Captain"]) then
            local p=pushbackPlan(cards,supports,history,s.floor)
            if p then return p end
        end
        if retry then return retry end
        if cap==5 and match.size==5 and match.enemies then
            local p=refineFinish(history,s.floor,match,cards,supports,loss)
            if p then return p end
        end
    end
    if relay then
        local p=pairedPlan(cards,supports,match,loss,relay,s)
        if p then return p end
    end
    local lethal=stalled and match and loss.count>=5 and cap==5 and not s.deckLocked
    if lethal then
        for _,v in ipairs(cards) do
            local stats=match.stats[v.id]
            if not stats or match.opening<=stats.hp*match.support then lethal=false; break end
        end
    end
    if lethal and (not preferMiracle or counter) and (opp["Demon Emperor"] or opp["Celeb 17"]) then
        local p=pairedPlan(cards,supports,match,loss,reversalTrials)
        if p then return p end
    end
    if counter and cap==5 and match.front=="Demon Emperor" and not s.deckLocked then
        local p=pairedPlan(cards,supports,match,loss,emperorTrials)
        if p then return p end
    end
    if preferMiracle and not (counter and loss.miracleLosses>=2 and #cards>=cap) then
        local lineup=miraclePlan(s,defs,axis,history,match,loss,cap,cards,skipShort)
        if lineup then return lineup end
    end
    if #cards<cap then return nil end
    if not skipLastStand and not s.deckLocked and s.loadoutEnabled and stalled then
        local trial=lastStand(cards,supports,cap,mod,loss,match)
        if trial then return trial end
    end
    for i,build in ipairs(builds) do
        if i>5 and loss.count==0 then continue end
        if build.name=="Disrupt" and loss.count<3 then continue end
        local attacks={}
        for _,card in ipairs(cards) do
            local v=table.clone(card)
            counterScore(v,match)
            if relay==deerTrials and v.name=="Six Path" then v.badLead=true; v.score-=90 end
            v.score+=(build.boost[v.name] or 0)+math.min(35,16*(loss.clears[v.id] or 0))
            local evidence=loss.results[v.id]
            if evidence then
                v.score+=math.clamp(110*(evidence.sum-0.35*evidence.n)/(evidence.n+2),-35,55)
            end
            if lethal then
                if v.name=="Nameless Monster" then v.score+=125 end
                if v.name=="Grim Reaper" then v.score+=60 end
            end
            -- Repeated one-shot losses favor control, hit negation and fatal-hit
            -- survival. Rotate the actual core, not only the order or build name.
            if loss.count>=2 then
                v.score-=math.min(90,22*(loss.cards[v.id] or 0))
                if v.first then v.score-=18*(loss.openers[v.id] or 0) end
                if #cards>=cap+2 and (loss.streak[v.id] or 0)>=4 then v.score-=145 end
            end
            if opp.Pantera and (v.name=="Nameless Monster" or v.name=="The Balance" or v.name=="Restructurer") then v.score+=55 end
            if opp["Control Devil"] and (v.name=="Hunter Chairman" or v.name=="Grim Reaper") then v.score+=28 end
            if opp["Fairy Tactician"] and (v.name=="Mother Shadow" or v.name=="White Tiger") then v.score+=42 end
            if single and mod~="boss_rush" then
                if v.name=="Grim Reaper" or v.name=="The Last Vampire" then v.score+=50 end
                if v.name=="Red Judas" or v.name=="Six Path" then v.score-=70 end
            end
            table.insert(attacks,v)
        end
        table.sort(attacks,sortScore)
        local variants=if loss.count>=3 and #attacks>=cap+2 then cap*2-1 elseif loss.count>0 then cap else 2
        for variant=0,variants do
            local p=planFor(attacks,supports,cap,if single then "boss_rush" else mod,build,variant)
            local score=p.quality*0.23-(i-1)*(if loss.count>=2 then 0.8 else 3)-math.min(variant,cap)*2
            local overlap=0
            for _,id in ipairs(p.attack) do if loss.last[id] then overlap+=1 end end
            score-=60*(loss.teams[teamKey(table.concat(p.attack,","))] or 0)
            score-=6*(loss.openers[p.attack[1]] or 0)
            if loss.count>=2 and overlap>cap-2 then score-=30 end
            for j,h in ipairs(history) do
                local weight=0.87^(#history-j)
                local same=h.key==p.key
                local reward=if h.finish==s.floor then 0 else math.min(8,h.gain)*1.4
                if h.gain==0 then reward=if h.finish==s.floor then -55 else -9 end
                if same then score+=weight*reward
                elseif h.name==p.name then score+=weight*reward*0.28 end
                if j==#history and h.gain<=1 and h.attack==table.concat(p.attack,",") then score-=22 end
            end
            if score>high then best,high=p,score end
        end
    end
    compareStats(best,match)
    return best
end

function P.select(s,defs,base,axis,history,match,skipLastStand,preferMiracle,skipShort,coreOnly)
    local p
    if s.adaptive then
        p=adaptive(s,defs,base,axis,history,match)
    else
        p=selectTeam(s,defs,base,axis,history,match,skipLastStand,preferMiracle,skipShort,coreOnly)
    end
    if not p then return end
    if not p.adaptive then p.relic=EVOLUTION end
    -- Record the omitted branch for run comparisons.
    p.omit="HP_REDUC"
    local gear=s.loadout
    if not p.adaptive and gear and gear.const and remainingStars(gear)<=0 then
        p.omit="mixed"
        for _,key in ipairs(branches) do
            if (gear.const[key] or 0)==0 then p.omit=key; break end
        end
    end
    return p
end

function P.outcome(state)
    local enemies=state.roster and state.roster.p2
    local floor=tonumber(state.floor)
    if state.fightType~="tournament" or not floor or not enemies or #enemies==0 then return end
    local left,max,down,survivors=0,0,0,{}
    local deerGirl,angryDeer=false,false
    for _,v in ipairs(enemies) do
        if v.name=="Deer Girl" then deerGirl=true end
        if v.name=="Angry Deer" then angryDeer=true end
        local hp,maximum=tonumber(v.currentHp),tonumber(v.maxHp)
        if not hp or not maximum or maximum<=0 then return end
        max+=maximum
        if v.isDead or hp<=0 then
            down+=1
        else
            left+=math.min(hp,maximum)
            if type(v.name)=="string" then
                table.insert(survivors,{name=v.name,hp=math.min(1,hp/maximum)})
            end
        end
    end
    if down==#enemies then return end
    return {floor=floor,total=#enemies,down=down,hpLeft=left/max,survivors=survivors,deerSummoned=deerGirl and angryDeer}
end

function P.observe(memory,s)
    local a=memory.active
    if not a then return "idle" end
    local deaths=s.deaths or {}
    local last=deaths[#deaths]
    -- Manual fights can advance the server history while automation is off.
    -- Don't credit those floors to an old pending team on the next load.
    if a.previous and last and last.t~=a.previous and #deaths>=2 and deaths[#deaths-1].t~=a.previous then
        memory.active=nil
        return "changed"
    end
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
        local o=a.outcome
        local summoned=o and o.deerSummoned and row.enemies and o.total==row.enemies+1
            and table.find(last.w,1000000044) and not table.find(last.w,1000000131)
        if o and o.floor==last.f and (o.total==row.enemies or summoned) then
            row.outcome=a.outcome
            row.support,row.carry,row.targets,row.tags=a.support,a.carry,a.targets,a.tags
        end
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
        support=p.support,carry=p.carry,relic=p.relic,omit=p.omit,comparison=p.comparison}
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

function P.adopt(s,defs,base,axis,history,coreOnly)
    local deck=s.deck
    if not deck or not deck.attack or #deck.attack==0 then return end
    local plan=P.select(s,defs,base,axis,history,nil,false,false,false,coreOnly)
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
        if r==P.targetRank then cut=tonumber(row.floor) end
    end
    return rank,cut
end
local values={momentum=98,attuned=93,executioner=76,opening_strike=56,bloodletter=80,ironhide=69,
    whetstone=50,bulwark=43,duelist_focus=57,lone_blade=-10,twin_focus=-20,clear_mind=58,
    relic_echo=82,fireproof=28,thermal_core=33,titan_slayer=54,zealot=44,contrarian=15}
function P.draft(row,s,plan,rules,rejected)
    if row.taken then return nil end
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
        if s.adaptive then
            n=({whetstone=123,duelist_focus=121,momentum=117,opening_strike=88,executioner=87,
                attuned=91,relic_echo=81,ironhide=25,bulwark=12,bloodletter=53})[o.id] or n
            if o.id=="duelist_focus" and (totals.dmgPct or 0)>(totals.dodgePct or 0)*4 then n+=6 end
        end
        local card
        if o.id=="attuned" then n*=coverage end
        if o.id=="zealot" then n+=plan.tags*14 end
        if o.id=="contrarian" then n+=math.max(0,-plan.tags)*15 end
        if o.id=="bloodletter" then
            n=(n+(if plan.name=="Sustain" or plan.name=="Burst" then 11 else 0))*remaining("lifestealPct",8)
        elseif o.id=="ironhide" then
            n=(n+(if plan.name=="Guard" then 14 else 0))*remaining("reductionPct",6)
        elseif o.id=="duelist_focus" then n*=remaining("dodgePct",6)
        elseif o.id=="whetstone" then n*=remaining("dmgPct",15)
        elseif o.id=="executioner" then n-=math.min(24,(totals.executePct or 0)/35*12)
        elseif o.id=="relic_echo" and (not plan.relic or plan.relic=="relic_none") then n=0 end
        if (o.id=="thermal_core" and mod=="frozen_tundra") or (o.id=="fireproof" and mod=="raging_inferno")
            or (o.id=="titan_slayer" and mod=="boss_rush") then n=105 end
        if o.needsCard or o.id=="trait_draft" then
            local targets=table.clone(plan.targets or {})
            for i,id in ipairs(targets) do
                if id==s.favoriteId then table.remove(targets,i); table.insert(targets,1,id); break end
            end
            local new=traits[o.trait]
            local function merit(t) return t[1]+0.55*t[2] end
            for _,id in ipairs(targets) do
                local old=(draft.traits or {})[tostring(id)] or (draft.traits or {})[id]
                    or (row.traits or {})[tostring(id)] or (row.traits or {})[id]
                if not old or (new and traits[old] and merit(new)>merit(traits[old])
                    and new[1]>=traits[old][1] and new[2]>=traits[old][2]) then
                    card=id
                    break
                end
            end
            if not card then continue end
            n=if new then math.min(165,39+merit(new)*4) else
                ({Mythic=135,Legendary=89,Epic=69,Rare=56})[o.tier] or 45
            if new and new[1]>=10 and card==targets[1] then n+=25 end
            if not new then
                local pct=(o.blurb or ""):lower():match("^%+([%d%.]+)%% damage")
                if tonumber(pct) then n=math.min(130,35+tonumber(pct)*3) end
            end
        end
        if n>value then
            choice={milestone=row.milestone,option=o.index or i,card=card}
            value=n
        end
    end
    if value>0 then return choice end
end
return P
