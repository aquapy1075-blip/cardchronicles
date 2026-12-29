local create=require("../gift-pickup")
local function gift(kind,pos)
    return {key={},prompt={},kind=kind,pos=pos,radius=10,duration=0.5,enabled=true}
end
local function fixture()
    local f={now=0,pos=0,angle=135,actor={},range=100,selected={Gold=true,Frost=true},
        gifts={},moves={},presses={},releases={},takes=0}
    f.c=create({
        clock=function()return f.now end,selected=function()return f.selected end,
        range=function()return f.range end,
        avatar=function()return f.actor,f.pos,{Position=f.pos,angle=f.angle} end,
        inWinter=function(pos)return math.abs(pos)<500 end,
        distance=function(a,b)return math.abs(a-b) end,
        gifts=function()return f.gifts end,
        takeWalk=function()f.takes+=1 end,
        landing=function(actor,g)
            assert(actor==f.actor)
            if g.blocked then return nil end
            return {Position=g.pos-4,angle=0}
        end,
        pivot=function(actor,cf)
            assert(actor==f.actor)
            table.insert(f.moves,cf.Position)
            if not f.reject then f.pos,f.angle=cf.Position,cf.angle end
            return true
        end,
        press=function(p)table.insert(f.presses,p) end,
        release=function(p)table.insert(f.releases,p) end
    })
    function f.step(dt) f.now+=dt or 0.1; f.c.tick() end
    return f
end

local f=fixture()
local paper,gold,frost=gift("Paper",1),gift("Gold",60),gift("Frost",30)
f.gifts={paper,gold,frost}
f.step()
assert(not f.c.busy and #f.moves==0 and #f.presses==0,"Off by default")
f.c.enable(true); f.step()
assert(f.takes==1 and f.c.busy and f.pos==26 and #f.presses==0,"Teleport beside nearest matching gift")
f.step()
assert(#f.presses==0,"Wait for arrival")
f.step(0.15)
assert(#f.presses==1 and f.presses[1]==frost.prompt)
f.step(0.4)
assert(#f.releases==0,"Honor prompt hold duration")
f.step(0.25)
assert(f.releases[1]==frost.prompt and #f.presses==1 and f.pos==26,"Wait for removal")
f.gifts={paper,gold}; f.step()
assert(not f.c.busy and f.pos==0 and f.angle==135,"Restore position and facing after each pickup, bosses off")
f.step(); f.step(0.3)
assert(f.pos==56 and f.presses[2]==gold.prompt)
f.gifts={paper}; f.step(); f.step()
assert(f.pos==0 and f.angle==135 and #f.moves==4 and #f.presses==2,"Ignore unselected Paper")

local a=fixture()
a.c.enable(true); a.gifts={gift("Gold",100)}
a.range=50; a.step()
assert(not a.c.busy and #a.moves==0,"Max distance")
a.range=200; a.pos=520; a.step()
assert(not a.c.busy and #a.moves==0 and a.c.note:find("Winter"),"No travel across maps")
a.pos=0; a.gifts[1].enabled=false; a.step()
assert(not a.c.busy,"Disabled prompt")
a.gifts[1].enabled=true; a.step()
a.selected={}; a.step()
assert(a.pos==0 and not a.c.busy and #a.presses==0,"Clear selection on arrival")
a.selected={Gold=true}; a.step(); a.step(0.3)
a.c.enable(false); a.step(1)
assert(#a.presses==1 and #a.releases==1 and not a.c.busy and a.pos==0,"Toggle off during hold returns home")

local b=fixture()
b.gifts={gift("Gold",40)}; b.c.enable(true); b.step()
b.gifts={}; b.step()
assert(not b.c.busy and b.pos==0 and #b.presses==0,"Target vanished before interaction")
b.gifts={gift("Gold",40)}; b.step()
b.actor={}; b.pos=21; b.step()
assert(not b.c.busy and b.pos==21 and #b.presses==0,"Never move the respawned character")
b.step(); b.pos=550; b.step()
assert(not b.c.busy and b.pos==550,"Respect map change")
b.pos=0; b.step(); b.pos=70; b.step()
assert(not b.c.busy and b.pos==70,"Do not pull back after manual movement")

local d=fixture()
d.c.enable(true); d.gifts={gift("Gold",5)}
d.step(); d.step(1)
assert(#d.moves==0 and #d.presses==1 and #d.releases==1,"Already nearby uses prompt only")
d.gifts={}; d.step()
assert(#d.moves==0 and not d.c.busy)
d.gifts={gift("Gold",60)}; d.step(); d.step(0.3); d.step(4)
assert(d.pos==0 and not d.c.busy and #d.presses==2,"Return when pickup isn't confirmed")
d.step(15)
assert(d.pos==0 and #d.moves==2,"No rapid retry")
d.step(6)
assert(d.pos==56 and #d.moves==3,"Retry after backoff")

local r=fixture()
r.gifts={gift("Gold",30),gift("Frost",45)}
r.gifts[1].blocked=true
r.c.enable(true); r.step()
assert(#r.moves==0 and r.takes==0,"No clear landing")
r.step()
assert(r.pos==41,"Try next gift")
r.gifts[2].prompt={}
r.step(0.3)
assert(r.pos==0 and #r.presses==0,"Do not interact with a replaced prompt")
local reject=fixture()
reject.reject=true; reject.gifts={gift("Gold",40)}
reject.c.enable(true); reject.step(); reject.step(0.25); reject.step(2)
assert(not reject.c.busy and #reject.moves==1 and #reject.presses==0,"No prompt outside range or repeated teleports on rejection")
print("PASS selected gift teleport, arrival checks, hold, exact return, backoff, cancellation and respawn")
