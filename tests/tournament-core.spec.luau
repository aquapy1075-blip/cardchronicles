local P=require("../tournament-policy")
local base=require("../dungeon-policy")
local defs={}
local s={pool={},supports={},floor=365,loadoutEnabled=true,usedUp={},draft={traits={}},deaths={}}
for i,name in ipairs({"The Last Vampire","Majin Warrior","The Miracle","Restructurer","Mother Shadow",
    "Hamon Practitioners","Smoke Admiral","Six Path","Kazutrash","Grim Reaper","Chimera Puppeteer","Star Of Ruin"}) do
    defs[i]={name=name,type="Attack"}
    local atk=({825,903,763,796,843,903,890,881,849,823,975,950})[i]
    table.insert(s.pool,{id=i,atk=atk,hp=2*atk})
end
for i,name in ipairs({"Ninja Mice","Holy Sword","Witch of Envy","Cavalry Captain","Death Surgeon","Turbo Granny"}) do
    defs[100+i]={name=name,type="Support"}
    table.insert(s.supports,100+i)
end
local function axis(id) return if id==12 then 0.9 else 1.12 end
s.draft.totals={axisAmplify=30}
s.draft.traits["1"]="abyss_sovereign"
local h={}
local match={size=5,front="Soul Warrior",second="Deer Girl",names={["Camera Girl"]=true}}
local function choose()
    return P.select(s,defs,base,axis,h,match,false,true,false,true)
end
local function lose(p,down,hp)
    local m={active=P.start(p,s),recent=h}
    if down then m.active.outcome={floor=366,total=5,down=down,hpLeft=hp} end
    table.insert(s.deaths,{f=366,t=#s.deaths+1,w={1,2,3,4,5}})
    assert(P.observe(m,s)=="lost")
end
local first=choose()
assert(first.name=="Core" and first.carry=="The Miracle" and first.targets[1]==3)
assert(table.concat(first.attack,",")=="1,2,3,4,5" and table.concat(first.support,",")=="101,102,103,104,105")
assert(first.relic=="relic_evolution" and first.omit=="HP_REDUC")
s.deckLocked=true
s.deck={attack=first.attack,support=first.support}
s.loadout={relic=first.relic,const={}}
assert(P.adopt(s,defs,base,axis,h,true).key==first.key)
s.deck={attack={9,8,7,6,1},support=first.support}
assert(P.adopt(s,defs,base,axis,h,true).attack=="9,8,7,6,1")
s.deckLocked=false
for i=1,6 do
    assert(choose().key==first.key)
    lose(first,4,0.1)
end
local alt=choose()
assert(table.concat(alt.attack,",")=="6,2,3,1,5")
s.draft.traits["7"]="divine_blessing"
assert(choose().attack[4]==7)
match.stats={}
for i=1,12 do match.stats[i]={power=if i==8 then 5000 else 4500} end
assert(choose().attack[4]==8)
match.stats=nil
s.draft.traits["7"]=nil
for i=1,32 do
    local p=choose()
    local kept=0
    for slot,id in ipairs(p.attack) do
        assert(id<=9 and table.find(p.attack,id)==slot)
        if id<=5 then kept+=1 end
    end
    assert(kept>=4 and p.attack[3]==3 and p.attack[5]==5 and table.find(p.attack,1))
    assert(not table.find(p.attack,6) or p.attack[1]==6)
    assert(table.concat(p.support,",")==table.concat(first.support,","))
    lose(p)
end
assert(#h==20)
s.floor=366
assert(choose().key==first.key)
s.usedUp={["4"]=true,[101]=true}
assert(table.concat(choose().attack,",")=="6,2,3,1,5")
assert(table.concat(choose().support,",")=="106,102,103,104,105")
s.usedUp[106]=true
assert(table.concat(choose().support,",")=="105,102,103,104")
s.usedUp={}
local tornado={size=5,front="Terrible Tornado",second="Zenin Woman",third="Gunmaster",
    names={["The Phoenix"]=true,["Number 8"]=true}}
match=tornado
s.floor=368
h={}
local push=choose()
assert(table.concat(push.attack,",")=="8,1,3,4,5" and push.comparison:find("Tornado"))
assert(table.concat(push.support,",")==table.concat(first.support,",") and push.targets[1]==3)
table.insert(h,{name="Core",finish=368,gain=0,key=push.key,outcome={floor=369,down=4,total=5,hpLeft=0.09}})
assert(choose().key==push.key)
h[1].outcome.down=1
assert(table.concat(choose().attack,",")=="8,2,3,1,5")
s.usedUp[8]=true
assert(table.concat(choose().attack,",")=="7,1,3,4,5")
s.usedUp[7]=true
assert(choose().key==first.key)
s.usedUp={}
match.third="Another enemy"
assert(choose().key==first.key)
match=nil
assert(choose().key==first.key)
for i=1,4 do
    s.attackerCap=i
    local p=choose()
    assert(#p.attack==i and #p.support==i and p.targets[1]==3)
    local carry=table.find(p.attack,3)
    assert(p.support[carry]==103 and (i==1 or p.support[carry-1]==102))
end
print("PASS Tournament Core team, locked decks, close retries, high stats, pool gaps and caps")
