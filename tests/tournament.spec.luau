local P=require("../tournament-policy")
local base=require("../dungeon-policy")
local init=require("../tournament-runtime")
local defs={}
local function state()
    local s={week=23,bracket=2,bracketLabel="B",enabled=true,ready=true,access=true,loadoutEnabled=true,
        submitOpen=true,deckLocked=false,attackerCap=5,loadout={const={},constUsed=0},draft={rows={},traits={}},
        pool={},supports={},usedUp={},axes={},deaths={},floor=0,runs=0,bestFloor=0}
    for i,name in ipairs({"Hamon Practitioners","The Last Vampire","Star Of Ruin","Grim Reaper","Majin Warrior",
        "Smoke Admiral","Mother Shadow","Restructurer","Hunter Chairman","The Miracle","Red Judas","Chimera Puppeteer"}) do
        defs[i]={name=name,type="Attack"}
        local atk=({903,825,904,823,903,890,843,796,725,763,769,975})[i]
        table.insert(s.pool,{id=i,atk=atk,hp=atk*2})
    end
    for i,name in ipairs({"Witch of Envy","Turbo Granny","Calligraphy Brush","Ninja Mice","Cavalry Captain","Spirit Fox"}) do
        defs[100+i]={name=name,type="Support"}
        table.insert(s.supports,100+i)
    end
    return s
end
local function axis(id) return if id==3 or id==7 then 0.9 else 1.12 end
local s=state()
local first=P.select(s,defs,base,axis,{})
local slots={{fightType="infinite",fightId=1}}
local renderer={HasFight=function(i)return slots[i]~=nil end,IsExpectingNextFloor=function()return false end}
local function inspect()return {slots}end
assert(P.battle(renderer,inspect)=="free" and P.battle(renderer,nil)=="unknown")
slots[2]={fightType="tournament",fightId=2}
assert(P.battle(renderer,inspect)=="running")
slots[2].fightType="boss"
assert(P.battle(renderer,inspect)=="full")
assert(first.name=="Sustain" and first.attack[1]==1 and first.attack[2]==2 and first.support[2]==101)
assert(first.relic=="relic_evolution" and first.omit=="HP_REDUC")
assert(not table.find(first.attack,12) and not table.find(first.support,106))
local memory={recent={}}
for i=1,24 do
    local p=P.select(s,defs,base,axis,memory.recent)
    if i==2 then assert(p.key~=first.key and table.concat(p.attack,",")~=table.concat(first.attack,",")) end
    memory.active=P.start(p,s)
    assert(P.observe(memory,s)=="waiting")
    s.deckLocked=true
    assert(P.observe(memory,s)=="running")
    s.deckLocked=false
    table.insert(s.deaths,{f=1,t=i,w={303}})
    if #s.deaths>20 then table.remove(s.deaths,1) end
    assert(P.observe(memory,s)=="lost" and P.observe(memory,s)=="idle")
    assert(memory.recent[#memory.recent].gain==0)
end
assert(#memory.recent==20 and memory.recent[1].time==5)
local retry=state()
retry.floor=237
retry.deaths={{f=238,w={42,43}}}
local waveApi={
    RollWave=function(_,floor)
        assert(floor==238)
        return {{def={id=42,name="Pantera"},damage=6500,maxHp=13000},
            {def={id=43,name="Control Devil"},damage=6500,maxHp=13000}}
    end,
    FinalCardStats=function(atk,hp,id,axes,sup,stars)
        assert(not sup and stars.HP_MAIN==nil and stars.DMG_MAIN==nil)
        return atk,hp
    end,
}
local matchup=P.matchup(retry,waveApi)
assert(matchup and matchup.total==39000 and matchup.names.Pantera)
local highFloor=state()
highFloor.floor=302
highFloor.deaths={{f=303,w={80,81,82}}}
highFloor.draft.traits["4"]="divine_blessing"
local lateApi=table.clone(waveApi)
lateApi.RollWave=function()
    return {{def={id=80,name="Goblin Slayer"},damage=3969,maxHp=7938},
        {def={id=81,name="Blue Judas",abilityDesc="Dodge the first 2 incoming attacks."},damage=4055,maxHp=8110},
        {def={id=82,name="Royal Knight",abilityDesc="30% chance to negate incoming damage."},damage=3921,maxHp=7842}}
end
local lateTags={HasTag=function(id,tag)return tag=="monster" and (id==2 or id==5 or id==10) end}
local late=P.matchup(highFloor,lateApi,lateTags)
assert(late.avoidance==2 and late.front=="Goblin Slayer" and late.monsters[2] and not late.monsters[4])
assert(late.stats[4].hp>highFloor.pool[4].hp)
local tried={}
local vampire=0
for i=1,10 do
    local p=P.select(highFloor,defs,base,axis,tried,late)
    assert(p.relic=="relic_evolution")
    assert(not late.monsters[p.attack[1]])
    if i==1 then assert(table.find(p.attack,2) or table.find(p.attack,5)) end
    if table.find(p.attack,2) then vampire+=1 end
    table.insert(tried,{attack=table.concat(p.attack,","),finish=302,gain=0,relic=p.relic,name=p.name,key=p.key})
end
assert(vampire<10)
retry.deaths[1].w[1]=99
assert(P.matchup(retry,waveApi)==nil)
local loss={}
for i=1,3 do
    local chosen=P.select(retry,defs,base,axis,loss,matchup)
    if i==1 then
        assert(chosen.relic=="relic_evolution" and chosen.comparison)
    elseif i==2 then
        assert(chosen.name=="Guard" and chosen.relic=="relic_evolution")
    else
        assert(chosen.relic=="relic_evolution" and chosen.name=="Last Stand")
        assert(chosen.targets[1]==chosen.attack[5] and chosen.support[5]==101)
        assert(not table.find(chosen.attack,1))
        local normal=P.select(retry,defs,base,axis,loss,matchup,true)
        assert(normal.relic=="relic_evolution")
        local changed=0
        for _,id in ipairs(normal.attack)do
            if not table.find(loss[2].ids,id) then changed+=1 end
        end
        assert(changed>=2)
    end
    table.insert(loss,{attack=table.concat(chosen.attack,","),ids=chosen.attack,start=237,finish=237,gain=0,
        relic=chosen.relic,name=chosen.name,key=chosen.key})
end
assert(P.select(retry,defs,base,axis,loss,matchup).relic=="relic_evolution")
local reduced=state()
reduced.floor=237
reduced.attackerCap=4
local stalled={loss[1],loss[2]}
local four=P.select(reduced,defs,base,axis,stalled,matchup)
assert(four.relic=="relic_evolution" and four.attack[4]==four.targets[1] and four.support[4]==101)
reduced.supports={101,102,103}
assert(P.select(reduced,defs,base,axis,stalled,matchup).relic=="relic_evolution")
local advanced=table.clone(loss[1])
advanced.gain=1
local nextPlan=P.select(retry,defs,base,axis,{advanced},matchup)
assert(nextPlan.relic=="relic_evolution")
local oldGear={const={},relic="relic_conjuring"}
for _,key in ipairs({"HP_MAIN","DMG_MAIN","DMG_LIFESTEAL","DMG_CRIT","HP_REDUC","HP_DODGE"}) do
    if key~=nextPlan.omit then oldGear.const[key]=5 end
end
local action,relic=P.nextGear(nextPlan,oldGear)
assert(action=="TournamentRelicEquip" and relic=="relic_evolution")
s.attackerCap=4
s.usedUp["2"]=true
s.usedUp["101"]=true
local small=P.select(s,defs,base,axis,{})
assert(#small.attack==4 and #small.support==4 and not table.find(small.attack,2) and not table.find(small.support,101))
s.modifier={id="frozen_tundra"}
local row={milestone=25,rerollsLeft=2,offers={{id="whetstone"},{id="thermal_core"},{id="momentum"}}}
assert(P.draft(row,s,first).option==2)
row.offers[2].blocked="Taken"
assert(P.draft(row,s,first).option==3)
row.offers[3]=nil
assert(P.draft(row,s,first).option==1)
row.offers[2]={id="trait_draft",needsCard=true,tier="Mythic"}
s.draft.traits["2"]="existing"
assert(P.draft(row,s,first).card==first.targets[2])
local rules={StatCaps={lifestealPct=25,reductionPct=20},GetUpgrade=function(id)
    return {maxStacks=if id=="momentum" then 1 else 3}
end}
local hundred={milestone=100,rerollsLeft=3,offers={{id="executioner",name="EXECUTIONER"},{id="momentum"},
    {id="trait_draft",tier="Rare",blurb="+3% damage.",needsCard=true}}}
local check=state()
check.draft.rows={{milestone=50,taken="momentum"},{milestone=75,taken="executioner"}}
check.draft.totals={executePct=35}
assert(P.draft(hundred,check,first,rules).option==1)
local lastRoll=table.clone(hundred)
lastRoll.rerollsLeft=1
assert(P.draft(lastRoll,check,first,rules).option==1)
local duplicate=table.clone(hundred)
duplicate.taken="executioner"
assert(not P.draft(duplicate,check,first,rules))
duplicate.rerollsLeft=1
assert(not P.draft(duplicate,check,first,rules))
local blocked={milestone=225,rerollsLeft=3,offers={{id="relic_echo",blocked="Max"},{id="contrarian",blocked="Conflict"},{id="momentum",blocked="Max"}}}
assert(not P.draft(blocked,check,first,rules))
local keep={milestone=25,taken="attuned",rerollsLeft=3,offers={{id="attuned"}}}
assert(not P.draft(keep,check,first,rules))
local coverage={milestone=25,offers={{id="attuned"},{id="executioner"}}}
assert(P.draft(coverage,check,first,rules).option==1)
check.deckLocked=true
check.deck={attack=first.attack,support={101}}
assert(P.draft(coverage,check,first,rules).option==2)
local sustain={milestone=125,offers={{id="bloodletter"},{id="zealot"},{id="ironhide"}}}
local balanced=table.clone(first)
balanced.tags=2
assert(P.draft(sustain,check,balanced,rules).option==1)
check.draft.totals.lifestealPct=25
assert(P.draft(sustain,check,first,rules).option==2)
local _,partial=P.nextGear(first,{const={HP_REDUC=2,HP_DODGE=2}})
assert(partial.key=="DMG_MAIN" and partial.level==5)
local full={const={DMG_MAIN=5,DMG_LIFESTEAL=5,HP_MAIN=5,HP_DODGE=5,HP_REDUC=5},relic="relic_evolution"}
assert(not P.nextGear(first,full))
full.relic="relic_gluttony"
local equip,only=P.nextGear({relic="relic_unyielding"},full)
assert(equip=="TournamentRelicEquip" and only=="relic_evolution")
full.const.HP_MAIN=4
local buy,one=P.nextGear(first,full)
assert(buy=="TournamentConstPurchase" and one.key=="DMG_CRIT" and one.level==1)
local l={const={}}
for i=1,5 do
    local action,arg=P.nextGear(first,l)
    assert(action=="TournamentConstPurchase" and arg.level==5)
    assert(arg.key==({"DMG_MAIN","DMG_CRIT","DMG_LIFESTEAL","HP_MAIN","HP_DODGE"})[i])
    l.const[arg.key]=5
end
assert(P.nextGear(first,l)=="TournamentRelicEquip")
l.relic=first.relic
assert(not P.nextGear(first,l))

-- Single-worker simulation with a fake bracket, file store and server.
local function fixture(start,saved,adaptiveMode)
    local f={s=start,time=0,entries=0,actions=0,writes=0,saved=saved,board={ok=true,bracket=2,rows={{rank=2,floor=389,userId=99}}}}
    local tab={}
    function tab:AddParagraph(info)
        local o={text=info.Content}
        function o:SetDesc(t) self.text=t end
        f[info.Title]=o
        return o
    end
    function tab:AddButton(info) f.refresh=info.Callback end
    function tab:AddDropdown(id,info)
        f.favorite={Value=info.Default,SetValues=function(self,v)self.Values=v end,SetValue=function(self,v)self.Value=v end}
        return f.favorite
    end
    function tab:AddToggle(id,info)
        local o={Value=info.Default}
        if id=="CCTournamentAdaptive" then f.adaptive=o; if not adaptiveMode then o.Value=false end end
        if id=="CCTournamentCore" then f.core=o end
        function o:OnChanged(fn) self.fn=fn; fn(self.Value) end
        function o:SetValue(v) self.Value=v; self.fn(v) end
        f.toggle=o
        return o
    end
    local packets={TournamentDraftShow={OnClientEvent={Connect=function(_,callback)
        f.show=callback
        return {Disconnect=function() f.show=nil end}
    end}}}
    local function packet(name,fn)
        packets["Tournament"..name]={Fire=function(_,arg)
            f.actions+=1
            return fn(arg) or {ok=true}
        end}
    end
    packet("GetState",function() return f.s end)
    packet("GetLeaderboard",function() return f.board end)
    packet("ConstRefund",function()
        assert(adaptiveMode and not f.s.deckLocked)
        f.refunds=(f.refunds or 0)+1
        if not f.delayRefund then f.s.loadout.const={}; f.s.loadout.constUsed=0 end
    end)
    packet("ConstPurchase",function(a)
        assert(not f.s.deckLocked)
        if f.reject then return {ok=false,reason="Rejected"} end
        if f.requireMain and a.key=="HP_DODGE" and not f.s.loadout.const.HP_MAIN then
            return {ok=false,reason="Requires HP"}
        end
        f.s.loadout.constUsed+=a.level-(f.s.loadout.const[a.key] or 0)
        f.s.loadout.const[a.key]=a.level
    end)
    packet("RelicEquip",function(id)
        assert(not f.s.deckLocked and type(id)=="string")
        assert(id=="relic_evolution")
        if f.rejectTrial then
            f.trialRequests=(f.trialRequests or 0)+1
            return {ok=false,reason="Not available"}
        end
        f.s.loadout.relic=id
    end)
    packet("EnterRun",function(a)
        if f.s.deckLocked then
            assert(f.mode=="free" and table.concat(a.attack,",")==table.concat(f.s.deck.attack,","))
            assert(table.concat(a.support,",")==table.concat(f.s.deck.support,","))
            f.resumes=(f.resumes or 0)+1
            if not f.stall then f.mode="running" end
            return
        end
        assert(not f.s.deckLocked and f.s.loadout.constUsed==25 and f.s.loadout.relic)
        f.entries+=1
        f.s.deck=a
        if not f.lag then f.s.deckLocked=true end
    end)
    packet("DraftChoose",function(a)
        assert(not a.reroll and a.option)
        f.draft=a; f.picks=(f.picks or 0)+1
        if f.rejectUpgrade then return {ok=false,reason="You've taken this as many times as you can."} end
    end)
    f.results={}
    init({tab=tab,packets=packets,policy=P,base=base,cleanup={},userId=7,results=f.results,
        battle=function()return f.mode or (if f.s.deckLocked then "running" else "free")end,
        draftRules=function()return rules end,
        alive=function()return true end,now=function()return f.time end,
        load=function()return f.saved end,save=function(data)f.saved=data; f.writes+=1; return true end,
        cards=function()return defs,axis end,spawn=function(fn)f.co=coroutine.create(fn)end,wait=coroutine.yield})
    function f:step(n)
        for _=1,n do
            local ok,delay=coroutine.resume(self.co)
            assert(ok,delay)
            local msg=self["Tournament status"].text
            assert(not msg:find("Tournament paused"),msg)
            self.time+=delay
        end
    end
    return f
end
local function trialFixture()
    local st=state()
    st.floor=237
    local f=fixture(st,{week=23,bracket=2,recent=table.clone(stalled)})
    f.core.Value=false
    return f
end
local core=fixture(state())
assert(core.core.Value and not core.toggle.Value)
core.toggle:SetValue(true)
core:step(10)
assert(core.entries==1 and core.saved.active.name=="Core")
assert(table.concat(core.s.deck.attack,",")=="2,5,10,8,7")
local gated=fixture(state())
gated.requireMain=true
gated.toggle:SetValue(true)
gated:step(12)
assert(gated.entries==1 and gated.s.loadout.const.HP_DODGE==5 and gated.s.loadout.const.DMG_MAIN==5)
local trial=trialFixture()
trial.toggle:SetValue(true)
trial:step(10)
assert(trial.entries==1 and trial.s.loadout.relic=="relic_evolution")
local existing=state()
existing.loadout=full
existing.loadout.const.HP_MAIN=5
existing.loadout.constUsed=25
local spent=fixture(existing)
spent.toggle:SetValue(true)
spent:step(6)
assert(spent.entries==1 and spent.s.loadout.const.HP_REDUC==5 and not spent.s.loadout.const.DMG_CRIT)
assert(spent.s.loadout.relic=="relic_evolution")
local refused=trialFixture()
refused.rejectTrial=true
refused.toggle:SetValue(true)
refused:step(22)
assert(refused.entries==0 and refused.trialRequests>=1 and not refused.s.loadout.relic)
local f=fixture(state())
f:step(3)
assert(f.actions==0)
f.toggle:SetValue(true)
f:step(10)
assert(f.entries==1 and f.saved.active.locked)
local startKey=f.saved.active.key
f.show({week=23,milestone=25,offers={{id="momentum"}}})
f.board.ok=false
f.time+=40
f:step(3)
assert(f.draft.option==1 and f.picks==1)
f.board.ok=true
f.results.defeat({fightType="tournament",floor=1,roster={p2={{currentHp=0,maxHp=100},{currentHp=60,maxHp=100}}}})
f.s.deckLocked=false
table.insert(f.s.deaths,{t=43,f=1,w={4,5}})
f:step(12)
assert(f.entries==2 and f.saved.active.key~=startKey and #f.saved.recent==1)
assert(f.saved.recent[1].outcome.hpLeft==0.3)
assert(f["Recent attempts"].text:find("1/2 enemies down",1,true))
f.toggle:SetValue(false)
f.results.defeat({fightType="tournament",floor=1,roster={p2={{currentHp=80,maxHp=100}}}})
assert(not f.saved.active.outcome)
local old=f.actions
f:step(3)
assert(not f.show and old==f.actions)
local resume=fixture(f.s,f.saved)
resume.toggle:SetValue(true)
resume:step(2)
assert(resume.entries==0)
resume.s.deckLocked=false
resume.s.floor=302
table.insert(resume.s.deaths,{t=1500,f=303})
resume.board.rows[1].userId=7
resume:step(5)
assert(resume.entries==0 and #resume.saved.recent==2 and resume.saved.recent[2].gain==302)
resume.board.rows[1].userId=99
resume:step(15)
assert(resume.entries==1)
local manual=fixture(state())
manual.s.deckLocked=true
manual.toggle:SetValue(true)
manual:step(4)
assert(manual.s.loadout.constUsed==0 and manual.entries==0)
manual.s.deckLocked=false
manual.s.submitOpen=false
manual:step(4)
assert(manual.s.loadout.constUsed==0)
local locked=fixture(state())
locked.s.deckLocked=true
locked.s.floor=6
locked.s.deck={attack={1,2,3,4,5},support={102,101,103,104,105}}
locked.mode="full"
locked.toggle:SetValue(true)
locked:step(5)
assert(not locked.resumes and locked.saved.active.start==6)
locked.mode="free"
locked:step(2)
assert(not locked.resumes)
locked.s.floor=7
locked:step(2)
assert(not locked.resumes)
locked:step(8)
assert(locked.resumes==1 and locked.entries==0 and locked.s.loadout.constUsed==0)
locked.s.floor=25
locked.s.draft.rows={{milestone=25,offers={{id="attuned"},{id="executioner"},{id="ironhide"}}}}
locked:step(4)
assert(locked.picks==1 and locked.draft.option==1)
locked.mode="free"
locked.stall=true
locked:step(6)
assert(locked.resumes==2)
local stale=fixture(state())
stale.toggle:SetValue(true)
stale:step(10)
stale.s.floor=112
local serverRow={milestone=100,rerollsLeft=1,offers={{id="executioner",name="EXECUTIONER"},
    {id="momentum",blocked="You've taken this as many times as you can."},hundred.offers[3]}}
stale.s.draft.rows={serverRow}
stale.show({week=23,milestone=100,offers=hundred.offers})
stale:step(3)
assert(stale.picks==1 and stale.draft.option==1)
assert(stale["Tournament upgrades"].text:find("Verifying EXECUTIONER"))
serverRow.taken="executioner"
stale:step(6)
assert(stale.picks==1 and stale["Tournament upgrades"].text:find("Confirmed • EXECUTIONER"))
local fallback=fixture(state())
fallback.toggle:SetValue(true)
fallback:step(10)
fallback.s.draft.rows={lastRoll}
fallback.rejectUpgrade=true
fallback:step(1)
assert(fallback.draft.option==2)
fallback.rejectUpgrade=false
fallback:step(1)
assert(fallback.draft.option==1 and fallback.picks==2)
local rolls=fixture(state())
rolls.toggle:SetValue(true)
rolls:step(10)
rolls.s.draft.rows={{milestone=25,rerollsLeft=3,offers={{id="whetstone"}}}}
rolls:step(10)
assert(rolls.picks==1 and rolls.draft.option==1 and not rolls.draft.reroll)
rolls.s.draft.rows={{milestone=25,rerollsLeft=2,offers={{id="momentum"}}}}
rolls:step(1)
assert(rolls.picks==2 and rolls.draft.option==1)
local revisit=fixture(state())
revisit.toggle:SetValue(true)
revisit:step(10)
duplicate.rerollsLeft=3
revisit.s.draft.rows={keep,{milestone=75,taken="executioner",rerollsLeft=3,offers=hundred.offers},duplicate,blocked}
revisit:step(8)
assert(not revisit.picks)
revisit.s.draft.rows[4]={milestone=225,rerollsLeft=2,taken="momentum",offers={{id="momentum"}}}
revisit:step(10)
assert(not revisit.picks)
revisit.s.draft.rows[3]={milestone=100,rerollsLeft=2,offers={{id="bloodletter"}}}
revisit:step(1)
assert(revisit.picks==1 and revisit.draft.option==1 and revisit.draft.milestone==100)
locked.toggle:SetValue(false)
locked:step(25)
assert(locked.resumes==2)
local full=fixture(state())
full.mode="full"
full.toggle:SetValue(true)
full:step(12)
assert(full.entries==0)
full.mode="free"
full:step(1)
assert(full.entries==1)
local rejected=fixture(state())
rejected.reject=true
rejected.toggle:SetValue(true)
rejected:step(10)
assert(rejected.entries==0 and rejected.s.loadout.constUsed==0)
local lag=fixture(state())
lag.lag=true
lag.toggle:SetValue(true)
lag:step(22)
assert(lag.entries==1)
local nextWeek=state()
nextWeek.week=25
local fresh=fixture(nextWeek,f.saved)
fresh.toggle:SetValue(true)
fresh:step(12)
assert(fresh.saved.week==25 and #fresh.saved.recent==0)
local climb=fixture(state())
climb.s.floor=302
climb.board.rows[2]={rank=4,floor=302,userId=7}
climb.toggle:SetValue(true)
climb:step(10)
assert(climb.entries==1 and climb["Bracket standings"].text:find("Target floor 390 • 88 more"))
local tied=fixture(state())
tied.s.floor=389
tied.board.rows[2]={rank=3,floor=389,userId=7}
tied.toggle:SetValue(true)
tied:step(10)
assert(tied.entries==1)
local w=state()
w.week,w.attackerCap,w.floor=24,4,599
w.pool,w.supports={},{}
for id,name in pairs({[1000000924]="Shining One",[1000000241]="Double seven",[1000000113]="False Archon",
    [1000000917]="Guardian Of Secrets",[1000000039]="Celeb 17",[1000000070]="Japan's Defense"}) do
    defs[id]={name=name,type="Attack"}
    table.insert(w.pool,{id=id,atk=750,hp=1500})
end
for id,name in pairs({[1000000923]="Witch of Envy",[1000000011]="Raccoon",
    [1000000910]="Calligraphy Brush",[1000000019]="Mysterious Elixir"}) do
    defs[id]={name=name,type="Support"}
    table.insert(w.supports,id)
end
w.draft.rows={{milestone=25,rerollsLeft=3,offers={{id="momentum"}}}}
local season=fixture(w)
season.board.rows[2]={rank=1,userId=7,floor=599}
season.toggle:SetValue(true)
season:step(10)
assert(season.entries==1 and season.picks==1)
assert(table.concat(w.deck.attack,",")=="1000000924,1000000241,1000000113,1000000917")
assert(table.concat(w.deck.support,",")=="1000000923,1000000011,1000000910,1000000019")
season.show({week=24,milestone=50,offers={{id="momentum"}}})
w.deckLocked=false
w.deaths={{f=600,t=1,w={1,2,3,4,5}}}
season:step(5)
assert(season.entries==2 and w.deck.attack[1]==1000000924 and w.deck.attack[3]==1000000039)
w.floor=600
season.mode="free"
season:step(5)
assert(not season.resumes and season.picks==2)
w.deckLocked=false
table.insert(w.deaths,{f=601,t=2,w={1,2,3,4,5}})
season:step(5)
assert(season.entries==2 and season.picks==2)
assert(season["Tournament status"].text:find("600 cleared"))
print("PASS Week 24 Shining One, rank 1, variants, automatic drafts without rerolls and floor 600 stop")
print("PASS Tournament: team selection, locked decks, stars, relic, drafts, learning, reload, top 2, rejection and lag")

local live=state()
live.week=24
live.bracket=9
live.attackerCap=4
live.loadout={const={HP_REDUC=5,DMG_MAIN=5},constUsed=10}
local auto=fixture(live,nil,true)
auto.board.bracket=9
auto.refresh()
assert(table.find(auto.favorite.Values,"Grim Reaper") and not table.find(auto.favorite.Values,"Smoke Admiral"))
auto.favorite.Value="Grim Reaper"
auto.toggle:SetValue(true)
auto:step(13)
assert(auto.refunds==1 and auto.entries==1 and #live.deck.attack==4 and live.deck.attack[1]==4)
assert(live.loadout.constUsed==25 and live.loadout.const.HP_DODGE==5 and not live.loadout.const.HP_REDUC)
live.draft.rows={{milestone=25,rerollsLeft=3,offers={{id="trait_draft",trait="chrono_breaker"},{id="whetstone"}}}}
auto:step(2)
assert(auto.picks==1 and auto.draft.card==4 and not auto.draft.reroll)
live.draft.rows[1].taken="trait_draft"
live.draft.traits["4"]="chrono_breaker"
live.draft.rows[2]={milestone=50,offers={{id="trait_draft",trait="abyss_sovereign"}}}
auto:step(2)
assert(auto.draft.card~=4 and table.find(live.deck.attack,auto.draft.card))
live.draft.rows[2].taken="trait_draft"
auto:step(10)
assert(auto.picks==2 and auto.refunds==1)
local delayed=fixture(state(),nil,true)
delayed.s.loadout.const.HP_REDUC=3
delayed.delayRefund=true
delayed.toggle:SetValue(true)
delayed:step(20)
assert(delayed.refunds==1 and delayed.entries==0)
print("PASS Adaptive runtime, bracket 9, manual carry, free refund guard, locked trait priority and no rerolls")
