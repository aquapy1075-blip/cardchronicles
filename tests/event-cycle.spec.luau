local create=require("../event-cycle")
local cfg={BAR=5,FURNACE_AT=0,TUBES={},PARTS={},ELF_BY_ID={}}
for i,elf in ipairs({"aura","mare","elfking"}) do
    local id=({"gear","ribbon","seal"})[i]
    cfg.TUBES[id]=i
    cfg.PARTS[i]={id=id,elf=elf,name=id}
    cfg.ELF_BY_ID[elf]={at=i*10,part=id}
end
local function fixture()
    local f={now=0, free=true, walk=true, calls={}, position=10, stops=0,
        state={ok=true,on=true,open=true,parts={gear=100,ribbon=101,seal=101},
            bars={gear=0,ribbon=0,seal=0},elves={},kills=0,wild=77}}
    local s=f.state
    local c
    local function request(key,id,tier,auto)
        table.insert(f.calls,{key,id})
        if f.override then return f.override(key,id) end
        if key=="state" then return s end
        if key=="fight" then
            assert(tier==3 and auto==false)
            s.fighting=true
        elseif key=="add" then
            assert(s.parts[id]>0 and s.bars[id]<5 and not s.fighting)
            s.parts[id]-=1
            s.bars[id]+=1
        elseif key=="summon" then
            for k,v in pairs(s.bars) do assert(v==5); s.bars[k]=0 end
            s.fighting=true
        else error("Unexpected factory request") end
        return {ok=true,state=s}
    end
    c=create({config=cfg,krampus={krampus=true,name="Krampus",nextAt=0},
        clock=function()return f.now end,live=function()return true end,
        available=function()return true end,canFight=function()return f.free end,
        distance=function(at)return math.abs(at-f.position)end,request=request,
        walkElf=function(row) f.walking=row.elf;return f.walk end,
        walkFurnace=function()return true end,stopWalk=function()f.stops+=1 end})
    f.c=c
    for i,part in ipairs(cfg.PARTS) do
        c.elves[part.elf]={name=part.elf,elf=part.elf,nextAt=0,border="Magmatic"}
        s.elves[i]={id=part.elf,unlocked=true,beat=2}
    end
    function f.step(dt) f.now+=dt or 0.4; c.tick() end
    function f.finish(won)
        local row=c.pending.row
        if won and row.elf then s.parts[cfg.ELF_BY_ID[row.elf].part]+=1 end
        if won and row.krampus then s.kills+=1 end
        s.fighting=false
        c.push("factory",{kind=if row.elf then "elf" else "krampus",elf=row.elf,tier=3,won=won,state=s})
    end
    return f
end
local f=fixture()
f.step()
assert(#f.calls==0)
f.c.enable(true)
f.step()
assert(f.c.pending.row.elf=="aura" and not f.c.batch,"100 is below target")
f.c.push("factory",{kind="elf",elf="mare",won=true})
f.c.push("factory",{kind="elf",elf="aura",tier=2,won=true})
f.step()
assert(f.c.pending and #f.calls==2 and f.c.wins==0,"No overlapping fight or unrelated result")
f.finish(true)
f.step(0.1)
assert(#f.calls==2,"Observe post-fight delay")
for i=1,20 do
    for _=1,16 do f.step() end
    assert(f.c.pending and f.c.pending.krampus,"Batch stopped early: "..f.c.note)
    f.finish(true)
end
f.step()
assert(f.c.krampusWins==20 and f.state.parts.gear==1 and f.state.wild==77)
assert(not f.c.batch and f.c.pending.row.elf=="aura","Refill after last complete set")
f.c.enable(false)
f.finish(true)
local count=#f.calls
f.step(50)
assert(#f.calls==count,"Off stops future actions")

local g=fixture()
g.state.parts={gear=99,ribbon=99,seal=101}
g.c.enable(true)
g.free=false; g.step()
assert(not g.c.pending and #g.calls==1,"No free battle slot")
g.free=true; g.step()
g.finish(true)
g.position=20; g.step()
assert(g.c.pending.row.elf=="aura","Finish one material before switching")
g.finish(true); g.step()
assert(g.c.pending.row.elf=="mare","Skip stocked Elves")
g.finish(false); g.step()
assert(g.c.losses==1 and g.c.pending.row.elf=="mare")

local a=fixture()
a.state.parts.gear=101
a.state.bars={gear=5,ribbon=4,seal=5}
a.c.enable(true); a.step()
assert(a.calls[2][1]=="add" and a.calls[2][2]=="ribbon","Honor existing furnace progress")
assert(math.abs(a.c.nextDelay()-0.15)<0.001,"No extra scheduler tick between tube requests")
a.step()
assert(a.c.pending.krampus)
a.state.kills=1; a.state.fighting=false; a.step(4)
assert(a.c.krampusWins==1 and not a.c.pending,"Reconcile missing push from server kills")

local r=fixture()
r.override=function(key)
    if key=="state" then return r.state end
    return {ok=false,err="throttled",retryAfter=9}
end
r.c.enable(true); r.step(); r.step(8)
assert(#r.calls==2 and not r.c.pending,"Respect explicit backoff")
local off=fixture()
off.override=function() off.c.enable(false); return off.state end
off.c.enable(true); off.step()
assert(#off.calls==1 and not off.c.pending,"Stop during state refresh")
local quick=fixture()
quick.override=function(key)
    if key=="state" then return quick.state end
    quick.finish(true)
    return {ok=true}
end
quick.c.enable(true); quick.step()
assert(not quick.c.pending and quick.c.wins==1,"Push before fight response")
local late=fixture()
late.override=function(key)
    if key=="state" then return late.state end
    local stale=table.clone(late.state)
    stale.fighting=true
    late.state.parts.gear=101
    late.c.push("factory",{kind="elf",elf="aura",tier=3,won=true})
    return {ok=true,state=stale}
end
late.c.enable(true); late.step()
late.override=nil; late.step()
assert(late.calls[3][1]=="state" and late.calls[4][1]=="add","Refresh after a result without inventory")
local pause=fixture()
pause.state.parts.gear=101
pause.c.enable(true); pause.step()
pause.c.enable(false); pause.step()
assert(#pause.calls==2 and pause.calls[2][2]=="seal" and pause.state.parts.seal==100,"Stop at the nearest tube")
pause.c.enable(true); pause.step()
assert(pause.c.batch and pause.calls[4][1]=="add","Resume a partial batch after toggling")
local slot=fixture()
slot.state.parts.gear=101
slot.state.bars={gear=5,ribbon=5,seal=5}
slot.free=false; slot.c.enable(true); slot.step()
assert(#slot.calls==1 and not slot.c.pending,"Full tubes wait for a free slot")
slot.free=true; slot.step()
assert(slot.c.pending.krampus)
slot.finish(false); slot.step()
assert(slot.c.losses==1 and slot.c.batch and slot.calls[3][1]=="add","Continue summoning after a loss")
local locked=fixture()
locked.state.elves[1].unlocked=false
locked.c.enable(true); locked.step(); locked.step()
assert(#locked.calls==1 and not locked.c.pending,"Never fight locked elf")
print("PASS event independence, threshold, focus, 20 consecutive summons, refill, push races, locks and backoff")
