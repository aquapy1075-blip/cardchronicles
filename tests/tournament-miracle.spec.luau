local P=require("../tournament-policy")
local base=require("../dungeon-policy")
local defs={}
local s={pool={},supports={},attackerCap=5,usedUp={},floor=318,loadoutEnabled=true,
    draft={totals={axisAmplify=30},traits={["1000000330"]="divine_blessing"}}}
for _,row in ipairs({
    {1000000095,"Mother Shadow",843},{1000000083,"Chimera Puppeteer",975},
    {1000000117,"Hamon Practitioners",903},{1000000330,"Grim Reaper",823},
    {1000000302,"The Miracle",763},{1000000321,"Nameless Monster",676},
    {1000000319,"The Last Vampire",825},{1000000081,"Six Path",881},
    {1000000082,"Majin Warrior",903},{1000000046,"Smoke Admiral",890},
    {1000000099,"Restructurer",796},
    {1000000060,"Alchemy Circle"},{1000000032,"Holy Sword"},{1000000923,"Witch of Envy"},
    {1000000910,"Calligraphy Brush"},{1000000062,"Cavalry Captain"},{1000000021,"Turbo Granny"},
    {1000000025,"Ninja Mice"},
}) do
    local id,name,atk=unpack(row)
    defs[id]={name=name,type=if atk then "Attack" else "Support"}
    if atk then table.insert(s.pool,{id=id,atk=atk,hp=atk*2})
    else table.insert(s.supports,id) end
end
local function axis(id) return if id==1000000095 then 0.9 else 1.12 end

local function plan(history,skip)
    return P.select(s,defs,base,axis,history,nil,false,true,skip)
end
local function check(p,opener,slots)
    assert(p.name=="Miracle" and p.carry=="The Miracle" and p.targets[1]==1000000302)
    assert(#p.attack==slots and #p.support==slots)
    assert(p.attack[1]==opener and p.attack[2]==1000000330)
    assert(p.attack[3]==1000000302 and p.attack[4]==1000000321)
    assert(p.support[1]==1000000060 and p.support[2]==1000000032)
    assert(p.support[3]==1000000923 and p.support[4]==1000000910)
    if slots==5 then assert(p.attack[5]==1000000319 and p.support[5]==1000000062) end
    assert(p.relic=="relic_evolution")
end
local history={}
for i,opener in ipairs({1000000095,1000000099,1000000081,1000000083,1000000082,1000000095}) do
    local p=plan(history)
    check(p,opener,if i==6 then 4 else 5)
    if i==6 then assert(plan(history,true).name~="Miracle") end
    table.insert(history,{name=p.name,key=p.key,attack=table.concat(p.attack,","),gain=0,finish=318,relic=p.relic})
end
assert(plan(history).name~="Miracle")
s.floor=319
check(plan(history),1000000095,5)
s.attackerCap=4
check(plan({}),1000000095,4)
s.attackerCap=5
s.draft.traits={}
assert(plan({}).attack[2]==1000000082)
s.usedUp["1000000082"]=true
assert(plan({}).attack[2]==1000000081)
s.usedUp["1000000032"]=true
assert(plan({}).name~="Miracle")
s.usedUp={}
local regular=P.select(s,defs,base,axis,{})
assert(not table.find(regular.attack,1000000083) and not table.find(regular.support,1000000060))
assert(base.score({id=1000000083},defs,{})<0 and base.score({id=1000000060},defs,{})<0)
print("PASS Tournament Miracle: pair order, strongest eligible donor, stuck variants, short deck, reset and exclusions")

-- Weekly pool facing a Demon Emperor opener and Hero of Humanity.
for _,v in ipairs({{35,"Kazutrash"},{41,"White Tiger"},{42,"Human Typhoon"},{52,"Hero of Humanity"},{355,"Hunter Chairman"}}) do
    defs[v[1]]={name=v[2],type="Attack"}
    table.insert(s.pool,{id=v[1],atk=720,hp=1440})
end
s.floor=338
s.deaths={{f=339,w={65,39,52,45,15}}}
local api={
    RollWave=function()
        local wave={}
        for i,name in ipairs({"Demon Emperor","Celeb 17","Hero of Humanity","Raijin","Royal Knight"}) do
            table.insert(wave,{def={id=s.deaths[1].w[i],name=name},damage=4300,maxHp=8600})
        end
        return wave
    end,
    FinalCardStats=function(atk,hp)return atk,hp end,
}
local villains={[1000000302]=true,[1000000321]=true,[1000000319]=true,[1000000330]=true,[1000000082]=true}
local match=P.matchup(s,api,{HasTag=function(id,tag)return tag=="villain" and villains[id] end})
assert(match.villains[1000000302] and not match.villains[52])
local recent={}
local function pick()
    return P.select(s,defs,base,axis,recent,match,false,true)
end
local function lose(p)
    table.insert(recent,{name=p.name,key=p.key,attack=table.concat(p.attack,","),gain=0,finish=338,relic=p.relic})
end
for i=1,2 do
    local p=pick()
    assert(p.name=="Miracle")
    lose(p)
end
s.usedUp["355"]=true
assert(pick().attack[1]==52)
s.usedUp={}
for _,opener in ipairs({355,52,1000000117}) do
    local p=pick()
    assert(not table.find(p.attack,35) and not table.find(p.attack,1000000046))
    assert(p.name=="Vanguard" and p.attack[1]==opener and #p.attack==5 and #p.support==5)
    assert(p.support[table.find(p.attack,p.targets[1])]==1000000923)
    for i,id in ipairs(p.attack) do
        assert(not villains[id] and table.find(p.attack,id)==i and table.find(p.support,p.support[i])==i)
    end
    lose(p)
end
assert(pick().name~="Vanguard" and pick().name~="Miracle")
local reversal=pick()
assert(reversal.name=="Reversal" and reversal.omit=="HP_REDUC" and reversal.relic=="relic_evolution")
assert(reversal.attack[1]==41 and reversal.attack[2]==1000000321)
local fight={floor=339,fightType="tournament",roster={p2={
    {currentHp=0,maxHp=100},{currentHp=10,isDead=true,maxHp=100},{currentHp=0,maxHp=100},
    {currentHp=50,maxHp=100},{currentHp=100,maxHp=100},
}}}
local result=P.outcome(fight)
assert(result.down==3 and result.total==5 and result.hpLeft==0.3)
assert(not P.outcome({fightType="infinite",floor=339,roster=fight.roster}))
assert(not P.outcome({fightType="tournament",floor=339,roster={p2={{maxHp=100}}}}))
local mem={recent=recent}
local function defeat(p,outcome)
    mem.active=P.start(p,s)
    mem.active.outcome=outcome
    table.insert(s.deaths,{f=339,t=#recent+1,w={65,39,52,45,15}})
    assert(P.observe(mem,s)=="lost")
end
defeat(reversal,result)
assert(recent[#recent].outcome==result)
assert(pick().key==reversal.key and pick().comparison:find("Retry"))
s.usedUp["41"]=true
assert(pick().key~=reversal.key)
s.usedUp={}
defeat(pick(),result)
assert(pick().key==reversal.key)
defeat(pick(),result)
assert(pick().key~=reversal.key)
local mismatch=table.clone(result)
mismatch.floor=338
defeat(pick(),mismatch)
assert(recent[#recent].outcome==nil)
match=P.matchup(s,api,nil)
assert(pick().name=="Miracle")
print("PASS Tournament counter teams, locked-out cards, repeated losses and fallback")

-- An earlier Disrupt attempt and a new Pushback plan can use identical gear.
s.floor=360
s.deaths={{f=361,t=1,w={924,31,72,364,80}}}
api.RollWave=function()
    local wave={}
    for i,name in ipairs({"Shining One","Witch of Dreams","Titania","Noir","Ice Captain"}) do
        table.insert(wave,{def={id=s.deaths[1].w[i],name=name,
            abilityDesc=if i==5 then "Every other time this card is hit, freeze the current enemy." else ""},
            damage=4600,maxHp=9200})
    end
    return wave
end
match=P.matchup(s,api)
assert(match.punishHits and match.control and match.size==5)
table.clear(recent)
for i=1,2 do table.insert(recent,{name="Guard",attack="41,42,52,35,355",finish=360,gain=0}) end
local seed=pick()
assert(seed.name=="Pushback" and seed.attack[1]==1000000081 and seed.attack[4]==1000000319)
assert(seed.support[1]==1000000923 and seed.relic=="relic_evolution" and seed.omit=="HP_REDUC")
local function loss361(p,down,left)
    mem.active=P.start(p,s)
    mem.active.outcome={floor=361,total=5,down=down,hpLeft=left}
    table.insert(s.deaths,{f=361,t=#recent+1,w=s.deaths[1].w})
    assert(P.observe(mem,s)=="lost")
end
for _,left in ipairs({0.39,0.25,0.26}) do loss361(seed,3,left) end
local variant=pick()
assert(variant.attack[4]==355)
for i=1,5 do
    assert(variant.support[i]==seed.support[i])
    if i~=4 then assert(variant.attack[i]==seed.attack[i]) end
end
loss361(variant,1,0.76)
assert(pick().attack[4]==1000000330)
recent[3].key="Disrupt/previous"
recent[3].outcome={floor=361,total=5,down=4,hpLeft=0.074}
for i=4,6 do
    local p=pick()
    assert(table.concat(p.attack,",")==table.concat(seed.attack,",") and p.comparison:find("Retry"))
    loss361(p,3,0.28)
end
assert(pick().attack[4]~=1000000319)
s.usedUp["1000000081"]=true
assert(not table.find(pick().attack,1000000081))
s.usedUp={}
match.front="Other"
assert(pick().name~="Pushback")
fight.roster.p2[4].name="Noir"
local snapshot=P.outcome(fight)
assert(snapshot.survivors[1].name=="Noir" and snapshot.survivors[1].hp==0.5)
print("PASS Tournament Pushback, lineup refinement, near-clear limits and survivors")

table.clear(recent)
s.usedUp={}
s.floor=363
local enemyIds={1000000003,1000000044,1000000068,1000000073,1000000232}
local names={"Soul Warrior","Deer Girl","Camera Girl","Explosive Mage","7th Captain"}
s.deaths={{f=364,t=50,w=enemyIds}}
s.draft.traits={["1000000319"]="abyss_sovereign",["1000000302"]="solid_frame_3"}
api.RollWave=function()
    local wave={}
    for i,name in ipairs(names) do
        table.insert(wave,{def={id=enemyIds[i],name=name},damage=4600,maxHp=9200})
    end
    return wave
end
match=P.matchup(s,api)
assert(match.second=="Deer Girl")
assert(math.abs(match.stats[1000000319].power-825*3*1.15)<0.001)
assert(math.abs(match.stats[1000000302].hp-763*2*1.05)<0.001)
local stale={active={previous=12,start=360},recent={}}
table.insert(s.deaths,{f=364,t=51,w=enemyIds})
assert(P.observe(stale,s)=="changed" and #stale.recent==0 and not stale.active)
local relay=pick()
assert(relay.name=="Relay" and relay.carry=="The Miracle" and relay.omit=="HP_REDUC")
assert(table.concat(relay.attack,",")=="355,1000000302,1000000099,1000000319,1000000095")
assert(table.concat(relay.support,",")=="1000000032,1000000923,1000000025,1000000062,1000000060")
assert(not P.nextGear(relay,{const={DMG_MAIN=5,HP_MAIN=5,HP_DODGE=5,DMG_CRIT=5,DMG_LIFESTEAL=5},relic="relic_evolution"}))
local roster={}
for i,name in ipairs(names) do table.insert(roster,{name=name,maxHp=100,currentHp=if i==5 then 30 else 0}) end
table.insert(roster,{name="Angry Deer",maxHp=50,currentHp=0})
local function end364(p)
    mem.active=P.start(p,s)
    mem.active.outcome=P.outcome({fightType="tournament",floor=364,roster={p2=roster}})
    table.insert(s.deaths,{t=52+#recent,f=364,w=enemyIds})
    assert(P.observe(mem,s)=="lost")
    return recent[#recent]
end
local summoned=end364(relay)
assert(summoned.enemies==5 and summoned.outcome.total==6 and summoned.outcome.down==5)
assert(pick().key==relay.key and pick().comparison:find("Retry"))
s.usedUp["1000000060"]=true
assert(pick().name=="Relay" and not table.find(pick().support,1000000060))
s.usedUp={}
roster[6].name="Unrelated"
assert(end364(relay).outcome==nil)
table.clear(recent)
for i=1,4 do
    local p=pick()
    assert(p.name=="Relay" and p.attack[1]~=1000000081 and p.attack[2]==1000000302)
    end364(p)
end
assert(pick().name~="Relay")
print("PASS Tournament Relay, manual progress, trait bonuses and Deer Girl summons")

table.clear(recent)
s.floor=364
names={"Primera Espada","Kazutrash","Blue Judas","Miss Blizzard","Fairy Tactician"}
enemyIds={56,35,38,47,76}
s.deaths={{f=365,t=70,w=enemyIds}}
defs[7]={name="Death Surgeon",type="Support"}
table.insert(s.supports,7)
match=P.matchup(s,api)
assert(match.third=="Blue Judas" and match.names["Fairy Tactician"])
for _,position in ipairs({3,3,2,3}) do
    local p=pick()
    assert(p.name=="Relay" and p.attack[position]==1000000319 and p.support[position]==1000000062)
    local miracle=table.find(p.attack,1000000302)
    assert(p.support[miracle-1]==1000000032 and p.support[miracle]==1000000923)
    assert(p.targets[1]==1000000302 and p.attack[5]==1000000095)
    mem.active=P.start(p,s)
    table.insert(s.deaths,{t=71+#recent,f=365,w=enemyIds})
    assert(P.observe(mem,s)=="lost")
end
assert(pick().name~="Relay")
table.clear(recent)
s.usedUp["7"]=true
assert(pick().name=="Relay" and not table.find(pick().support,7))
s.deckLocked=true
assert(pick().name~="Relay")
print("PASS Blue Judas multi-hit positioning, support availability and locked run")

-- A Guard lineup exhausted its close retries. Noir repeatedly survived.
table.clear(recent)
s.floor=365
s.deckLocked=false
s.usedUp={}
names={"Gunmaster","Zenin Woman","Golden Girl","Savage Fishman","Noir"}
enemyIds={67,66,77,134,364}
s.deaths={{f=366,t=90,w=enemyIds}}
match=P.matchup(s,api,{HasTag=function(id,tag)return id==364 and tag=="monster" end})
assert(match.enemies.Noir.monster and match.enemies.Noir.position==5)
local guard={name="Guard",attack={1000000319,41,1000000099,42,1000000095},
    targets={1000000319,41,1000000099,42,1000000095},carry="The Last Vampire",
    support={1000000923,1000000021,1000000025,1000000910,1000000062},lines={},tags=3,
    key="Guard/test",omit="HP_REDUC",relic="relic_evolution"}
local function lose366(p,close)
    mem.active=P.start(p,s)
    local left={{name="Noir",hp=if close then 0.25 else 1}}
    if not close then table.insert(left,{name="Savage Fishman",hp=0.65}) end
    mem.active.outcome={floor=366,down=5-#left,total=5,hpLeft=if close then 0.05 else 0.33,survivors=left}
    table.insert(s.deaths,{f=366,t=91+#recent,w=enemyIds})
    assert(P.observe(mem,s)=="lost")
end
-- A close result from before the exclusions must never reintroduce either card.
for _,id in ipairs({1000000046,35}) do
    local old=table.clone(guard)
    old.attack=table.clone(guard.attack)
    old.attack[4]=id
    old.targets=table.clone(old.attack)
    old.key="Guard/old/"..id
    for _=1,3 do lose366(old,true) end
    local p=pick()
    assert(not table.find(p.attack,id) and not table.find(p.targets,id) and p.key~=old.key)
    table.clear(recent)
end
lose366(guard,true)
for i=2,6 do
    lose366(guard,false)
    if i<6 then assert(pick().key==guard.key) end
end
local adapted=pick()
assert(adapted.name=="Adapt" and adapted.comparison:find("Noir survived 6/6",1,true))
assert(adapted.attack[4]==1000000321 and adapted.targets[4]==1000000321)
assert(guard.attack[4]==42 and guard.targets[4]==42)
for i=1,5 do
    assert(adapted.support[i]==guard.support[i])
    if i~=4 then assert(adapted.attack[i]==guard.attack[i]) end
end
assert(adapted.omit==guard.omit and adapted.relic==guard.relic)
s.usedUp["1000000321"]=true
assert(not table.find(pick().attack,1000000321))
s.usedUp={}
for i=1,3 do lose366(adapted,false) end
assert(pick().name=="Adapt" and pick().key~=adapted.key)
for _,h in ipairs(recent) do h.outcome.survivors=nil end
assert(pick().name~="Adapt")
print("PASS Tournament recurring survivors, single-slot adjustments, exclusions and missing HP reports")

-- A confirmed Shining One in slot four allows the Brush pairing in either mode.
s.floor=373
names={"The Vandal","Terrible Tornado","Primera Espada","Shining One","Psychic Girl"}
enemyIds={314,86,56,924,18}
s.deaths={{f=374,t=120,w=enemyIds}}
match=P.matchup(s,api)
for _,core in ipairs({true,false}) do
    local h={}
    local function select374()
        return P.select(s,defs,base,axis,h,match,false,false,false,core)
    end
    for _,slot in ipairs({4,if core then 2 else 3}) do
        local p=select374()
        assert(p.attack[slot]==1000000321 and p.support[slot]==1000000910)
        assert(p.relic=="relic_evolution" and p.comparison:find("Brush"))
        table.insert(h,{name=p.name,key=p.key,attack=table.concat(p.attack,","),finish=373,gain=0})
    end
    assert(not (select374().comparison or ""):find("Brush"))
    table.clear(h)
    for _,id in ipairs({1000000321,1000000910}) do
        s.usedUp[tostring(id)]=true
        local p=select374()
        assert(not table.find(p.attack,id) and not table.find(p.support,id))
        s.usedUp={}
    end
    local p=select374()
    local saved={recent=h,active=P.start(p,s)}
    saved.active.outcome={floor=374,down=4,total=5,hpLeft=0.08}
    table.insert(s.deaths,{f=374,t=121+#s.deaths,w=enemyIds})
    assert(P.observe(saved,s)=="lost")
    assert(select374().key==p.key)
    h[1].relic="relic_unyielding"
    assert(select374().relic=="relic_evolution" and select374().key~=p.key)
end
print("PASS Shining One, Brush pairing, missing cards and Evolution-only retries")

-- The old retry budget was exhausted despite four of six runs reaching Psychic Girl.
local h={}
local function rematch(core)
    return P.select(s,defs,base,axis,h,match,false,false,false,core)
end
local function record(p,down,hp)
    local m={recent=h,active=P.start(p,s)}
    m.active.outcome={floor=374,down=down,total=5,hpLeft=hp}
    table.insert(s.deaths,{f=374,t=130+#s.deaths,w=enemyIds})
    assert(P.observe(m,s)=="lost")
end
local trial=rematch(false)
record(trial,2,0.5)
record(trial,2,0.45)
local anchor=rematch(false)
assert(anchor.name=="Reaper" and anchor.attack[4]==1000000330 and anchor.support[4]==1000000910)
assert(anchor.support[3]==1000000021 and anchor.support[5]==1000000062)
anchor.name="Adapt"
for i,hp in ipairs({0.025,0.17,0.18,0.19,0.23,0.17}) do record(anchor,if i<=4 then 4 else 3,hp) end
record(trial,2,0.4)
local chosen=rematch(false)
assert(chosen.key==anchor.key and chosen.comparison:find("4/6") and chosen.relic=="relic_evolution")
assert(rematch(true).name=="Core")
for _=1,4 do record(chosen,3,0.25) end
local sword=rematch(false)
assert(sword.name=="Reaper" and sword.support[3]==1000000032 and sword.support[4]==1000000910)
record(sword,3,0.3)
assert(rematch(false).key==anchor.key)
s.usedUp["1000000330"]=true
assert(not table.find(rematch(false).attack,1000000330))
s.usedUp={}
match.front="Other"
assert(rematch(false).name~="Reaper")
match.front="The Vandal"
s.deckLocked=true
assert(rematch(false).name~="Reaper")
s.deckLocked=false
for _=1,9 do record(chosen,2,0.6) end
assert(rematch(false).name~="Reaper")
print("PASS Reaper lineup, support rotation, history, availability, lock and fallback")
