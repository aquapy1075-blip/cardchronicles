local P=require("../tournament-policy")
local B=require("../dungeon-policy")
local defs={}
for i,name in ipairs({"Shining One","Double seven","Celeb 17","Guardian Of Secrets","Sovereign of Dawn","Gothic Idol","Magic Emperor","Smoke Admiral","Kazuma","False Archon"}) do
    defs[i]={name=name,type="Attack"}
end
for i,name in ipairs({"Witch of Envy","Raccoon","Calligraphy Brush","Mysterious Elixir","Turbo Granny"}) do
    defs[100+i]={name=name,type="Support"}
end
local function axis()return 1 end
local function state(b,cap)
    local s={week=24,bracket=b,adaptive=true,attackerCap=cap,modifier={},floor=529,
        supports={101,102,103,104,105},pool={},draft={traits={},rows={},totals={}}}
    for i=1,10 do table.insert(s.pool,{id=i,atk=850,hp=1700}) end
    return s
end
local function choose(s,h,m)
    local p=P.select(s,defs,B,axis,h or {},m)
    assert(p and #p.attack==s.attackerCap and #p.support<=#p.attack)
    local seen={}
    for _,id in ipairs(p.attack) do
        assert(not seen[id] and id~=8 and id~=9 and not (s.usedUp or {})[tostring(id)])
        seen[id]=true
    end
    return p
end
for b=1,9 do
    local s=state(b,2+b%4)
    s.usedUp={["1"]=true,["102"]=true}
    if b%2==1 then s.supports={101} end
    local p=choose(s)
    assert(not table.find(p.support,102))
    s.preferred="Gothic Idol"
    assert(choose(s).attack[1]==6)
    s.sinIds={[5]=true,[6]=true,[7]=true,[2]=true,[3]=true,[4]=true,[10]=true}
    assert(choose(s).relic=="relic_wrath")
end
local s=state(9,4)
local m={stats={},names={Pantera=true},enemies={Pantera={position=3,punishHits=true}},support=1.1,
    front="Hyuga Woman",avoidance=1,armor=true,punishHits=true}
local p=choose(s,{},m)
assert(p.attack[1]==1 and p.support[1]==101)
local h={}
local function lose(t,hp,down)
    table.insert(h,{finish=529,gain=0,name=t.name,attack=table.concat(t.attack,","),key=t.key,
        outcome={floor=530,hpLeft=hp,down=down,total=5,survivors={{name="Pantera",hp=hp}}}})
end
lose(p,0.05,4)
assert(choose(s,h,m).key==p.key)
lose(p,0.05,4)
local third=choose(s,h,m)
assert(third.comparison:find("Pantera x2",1,true))
lose(p,0.05,4)
assert(choose(s,h,m).key~=p.key)
s.floor=530
assert(choose(s,h,m).key==p.key)
s.floor=529
h={}
lose(p,0.9,0)
assert(choose(s,h,m).key~=p.key)
local function choice(options)
    return P.draft({offers=options,milestone=100,rerollsLeft=3},s,p,{StatCaps={dodgePct=25,dmgPct=150}})
end
local offers={{id="bulwark"},{id="duelist_focus"},{id="whetstone"}}
assert(choice(offers).option==3)
s.draft.totals.dmgPct=45
assert(choice(offers).option==2)
s.draft.totals.dodgePct=25
assert(choice(offers).option==3)
s.draft.traits["1"]="chrono_breaker"
local good=choice({{id="trait_draft",trait="seraphim"}})
assert(good.card~=1 and table.find(p.attack,good.card))
s.draft.traits["1"]="sharp_edge_2"
assert(choice({{id="trait_draft",trait="seraphim"}}).card==1)
assert(not choice({{id="whetstone",blocked=true}}))
assert(not P.draft({taken="bulwark",rerollsLeft=3,offers=offers},s,p))
print("PASS Adaptive simulations: 9 bracket IDs, caps, counter swaps, close fights, survivors, traits, draft caps")
