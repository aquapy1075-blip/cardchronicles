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
    assert(p.relic=="relic_evolution" or p.relic=="relic_unyielding")
end
local history={}
for i,opener in ipairs({1000000095,1000000099,1000000081,1000000083,1000000082,1000000046,1000000095}) do
    local p=plan(history)
    check(p,opener,if i==7 then 4 else 5)
    if i==7 then assert(plan(history,true).name~="Miracle") end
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
assert(plan({}).attack[2]==1000000046)
s.usedUp["1000000032"]=true
assert(plan({}).name~="Miracle")
s.usedUp={}
local regular=P.select(s,defs,base,axis,{})
assert(not table.find(regular.attack,1000000083) and not table.find(regular.support,1000000060))
assert(base.score({id=1000000083},defs,{})<0 and base.score({id=1000000060},defs,{})<0)
print("PASS Tournament Miracle: pair order, strongest eligible donor, stuck variants, short deck, reset and exclusions")
