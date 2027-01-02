local P=require("../dungeon-policy")
local defs={}
for i,n in ipairs({"Noir","Cosmic Entity","Blue Judas","Celeb 17","Desert Warlord","Golden Girl","Magic Library","Witch of Envy","Ninja Mice","Blood Reaper","Guardian Of Secrets","Basic","Sovereign of Dawn"}) do
    defs[i]={id=i,name=n,type=if i>=7 and i<=9 then "Support" else "Attack"}
end
local function card(id,up,hp)
    return {id=id,up=up or 0,hp=hp or 1,dead=hp==0}
end
local opts={push=true,endAt=4,bossLevel=4}
local cfg={BORDER_ORDER={1,2,3,4,5,6},SHOP_ITEMS={respite={cost=20},support={cost=25},buff={cost=20}}}
local r={endless=true,stage=4,deck={card(1,4),card(2),card(3),card(4),card(5)},supDeck={card(7),card(8),card(9)},
    lives=3,coins=40,reviveLeft=2,respiteLeft=2,pendingReward=true}
local function plan()
    return P.plan({enabled=true,run=r},opts,defs,cfg,{})
end
local function expect(k,id)
    local a=plan()
    assert(a.key=="DungeonRewardPick" and a.args[1].option==k and a.args[1].target==id,a.note)
end
expect("upgrade",1)
r.deck[1].up=5
expect("upgrade",2)
r.deck[1].hp=0.6
expect("respite",1)
r.deck[1]=card(1,5,0)
expect("revive",1)
r.deck[1]=card(1,5)
r.deck[2].up=5
expect("upgrade",3)
r.deck[3]=card(3,4,0.25)
expect("respite",3)
r.deck[3]=card(3)

r.pendingReward=nil
local normal=P.team(r,defs,opts,false)
assert(normal.atk[1]==3 and normal.sup[table.find(normal.atk,2)]==2 and normal.sup[table.find(normal.atk,1)]==1)
local boss=P.team(r,defs,opts,true)
assert(boss.atk[1]==2 and boss.atk[2]==1)
r.team=boss
assert(P.sameTeam(boss,P.team(r,defs,opts,true)))
table.insert(r.deck,card(11))
local retry=P.team(r,defs,opts,true,nil,2)
assert(table.find(retry.atk,1) and table.find(retry.atk,2) and table.find(retry.atk,3))
r.reachable={"e","r","m"}
r.nodes={e={t="elite",edges={"b"}},r={t="rest",edges={"b"}},m={t="normal",edges={"s"}},s={t="shop",edges={"b"}},b={t="boss"}}
assert(P.path(r,defs,{},opts)=="m")
r.deck[1].hp=0.55
assert(P.path(r,defs,{},opts)=="r")
assert(P.shop(r,cfg,defs,opts)=="respite")
r.current="r"; r.deck[1].hp=0.35;r.deck[3]=card(3,0,0)
assert(plan().args[1].option=="heal" and plan().args[1].target==1)
r.current=nil
r.stage=1
assert(P.path(r,defs,{},opts)~="e")
r.deck[1].hp=1;r.deck[3]=card(3)
assert(P.path(r,defs,{},opts)=="e")
for stage=1,7 do
    r.stage=stage
    assert(P.bossLevel(r,opts,defs,{})==math.max(1,4-stage))
end
r.stage=5
r.deck[3]=card(3,4)
r.deck[6]=card(11,5)
local strong=P.team(r,defs,opts,false)
assert(strong.atk[1]==2 and table.find(strong.atk,3) and table.find(strong.atk,4) and table.find(strong.atk,5))
assert(P.team(r,defs,{push=true,strongStart=false},false).atk[1]==3)
r.reachable={"b"}
r.team={}
local set=plan()
assert(set.key=="DungeonSetTeam")
r.team=set.args[1]
local action=plan()
assert(action.key=="DungeonNodeSelect" and action.args[1].difficulty==1)
r.endless=false
assert(plan().key=="DungeonAbandon")
print("PASS Stage 5 strategy: two carries, support ownership, Elite risk, recovery, rematches, boss difficulty and Endless-only scope")
