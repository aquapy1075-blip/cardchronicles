local create=require("../gift-pickup")
local function gift(kind,pos)
    return {key={},prompt={},kind=kind,pos=pos,radius=10,duration=0.5,enabled=true}
end
local function fixture()
    local f={now=0,pos=0,actor={},range=100,selected={Gold=true,Frost=true},
        gifts={},moves={},presses={},releases={},stops=0,takes=0,paths=0}
    local c=create({
        clock=function()return f.now end, selected=function()return f.selected end,
        range=function()return f.range end,avatar=function()return f.actor,f.pos end,
        inWinter=function(pos)return math.abs(pos)<500 end,
        distance=function(a,b)return math.abs(a-b) end,
        atWaypoint=function(a,b)return math.abs(a-b)<2.5 end,
        gifts=function()return f.gifts end,
        takeWalk=function()f.takes+=1 end,
        returnToFactory=function()return f.event end,
        nearFactory=function(pos)return math.abs(pos)<80 end,
        path=function(from,goal)
            f.paths+=1
            if f.onPath then return f.onPath() end
            return {{Position=from},{Position=goal,jump=true}}
        end,
        move=function(h,pos,jump)assert(h==f.actor); table.insert(f.moves,{pos=pos,jump=jump}) end,
        stop=function()f.stops+=1 end,
        press=function(p)table.insert(f.presses,p) end,
        release=function(p)table.insert(f.releases,p) end
    })
    f.c=c
    function f.step(dt) f.now+=dt or 0.1; c.tick() end
    return f
end

local f=fixture()
local paper,gold,frost=gift("Paper",1),gift("Gold",60),gift("Frost",30)
f.gifts={paper,gold,frost}
f.step()
assert(not f.c.busy and #f.presses==0 and f.paths==0,"Off by default")
f.event=true; f.c.enable(true); f.step(); f.step()
assert(f.takes==1 and f.c.busy and f.moves[1].pos==30 and f.moves[1].jump,"Nearest selected gift and waypoint")
f.pos=25; f.step()
assert(f.stops==1 and #f.presses==1 and f.presses[1]==frost.prompt)
f.step(0.4)
assert(#f.releases==0,"Honor hold duration")
f.step(0.25)
assert(f.releases[1]==frost.prompt and #f.presses==1,"Release once")
f.gifts={paper,gold}; f.step(); f.step()
assert(f.moves[2].pos==60 and f.takes==1,"Collect another selected gift before returning")
f.pos=57; f.step()
assert(f.presses[2]==gold.prompt)
f.gifts={paper}; f.step(); f.step()
assert(f.moves[3].pos==0 and f.c.busy,"Go back to the factory")
f.pos=4; f.step()
assert(not f.c.busy and #f.presses==2,"Unselected Paper skipped and event gets movement back")

local a=fixture()
a.c.enable(true); a.gifts={gift("Gold",100)}
a.range=50; a.step()
assert(not a.c.busy and a.paths==0,"Max distance")
a.range=200; a.pos=520; a.step()
assert(not a.c.busy and a.paths==0 and a.c.note:find("Winter"),"No travel across maps")
a.pos=0; a.gifts[1].enabled=false; a.step()
assert(not a.c.busy,"Disabled prompt")
a.gifts[1].enabled=true; a.step(); a.step()
a.selected={}; a.pos=99; a.step()
assert(a.stops==1 and not a.c.busy and #a.presses==0,"Clear filter en route")
a.selected={Gold=true}; a.step()
a.c.enable(false); a.step(1)
assert(#a.presses==1 and #a.releases==1 and not a.c.busy,"Cancel during hold")

local b=fixture()
b.gifts={gift("Gold",40)}; b.c.enable(true)
b.onPath=function() b.c.enable(false); return {{Position=40}} end
b.step(); b.step()
assert(not b.c.busy and #b.moves==0,"No movement after disabling while planning")
b.onPath=nil; b.c.enable(true); b.step()
b.gifts={}; b.step()
assert(not b.c.busy and #b.moves==0,"Target vanished while planning")
b.gifts={gift("Gold",40)}; b.step(); b.step()
b.actor={}; b.step()
assert(not b.c.busy and #b.presses==0,"Discard old movement after respawn")

local d=fixture()
d.c.enable(true); d.gifts={gift("Gold",5),gift("Frost",8)}
d.gifts[1].radius=4
d.step(); d.step()
assert(#d.presses==0,"Use the actual prompt range")
d.pos=4; d.step(); d.step(1); d.step(3); d.step()
assert(#d.presses==2 and d.presses[2]==d.gifts[2].prompt,"No repeated input when pickup is unconfirmed")
d.gifts={d.gifts[1]}; d.step()
assert(not d.c.busy and #d.presses==2)
d.step(21)
assert(#d.presses==3,"Retry only after backoff")

local r=fixture()
r.gifts={gift("Gold",30),gift("Frost",45)}
r.onPath=function()error("path unavailable")end
r.c.enable(true); r.step(); r.step()
assert(r.moves[1].pos==30,"Direct walk fallback")
for _=1,3 do r.step(2); r.step() end
r.step()
assert(r.moves[#r.moves].pos==45,"Skip a blocked gift")
print("PASS filtered gift pickup, range, hold, cancellation, factory return, path failure and backoff")
