local create=require("../elf-navigation")
-- Coordinates relative to the factory furnace, with feet below the root.
local function pos(x,z,y) return {X=x,Y=y or 0.55,Z=z} end
local targets={elfking=pos(30.35,34),aura=pos(-30.35,34),mare=pos(-15,50)}
local function fixture(x,z)
    local f={now=0,at=pos(x,z),moves={},plans={},closed=0,clear=true,actor={}}
    function f.actor:MoveTo(point) table.insert(f.moves,point) end
    f.nav=create({
        clock=function()return f.now end,furnace=pos(0,0),
        offset=function(p,dx,dz)return pos(p.X+dx,p.Z+dz,p.Y)end,
        clear=function()return f.clear end,
        plan=function(from,goal,radius,blocked)
            table.insert(f.plans,{goal=goal,blocked=blocked,radius=radius,from=from})
            if f.onPlan then f.onPlan() end
            if f.fail then return nil end
            local points={{Position=pos(from.X,from.Z,-2.4)}}
            for _,w in ipairs(f.nodes or {}) do table.insert(points,{Position=w}) end
            table.insert(points,{Position=goal})
            return {points=points,close=function() f.closed+=1 end}
        end
    })
    function f.step(dt,id)
        f.now+=dt or 0.1
        return f.nav.step(f.actor,id or "elfking",f.at,targets[id or "elfking"])
    end
    return f
end
local left=fixture(-27,34)
left.nodes={pos(-23.5,29.1),pos(-20.3,24.8),pos(-14.3,24.4)}
assert(left.step()=="planned" and left.plans[1].goal.Z==22,"Yandere takes the furnace-side aisle")
left.step()
assert(left.moves[1]==left.nodes[1],"Follow a waypoint instead of moving through RibbonLoom1")
left.at=left.moves[1]; left.step()
assert(left.moves[2]==left.nodes[2])
left.plans[1].blocked(2)
assert(left.step()=="walking","Ignore an obstruction behind the character")
left.plans[1].blocked(3)
assert(left.step()=="rerouting" and left.closed==1)
left.step(0.25)
assert(left.plans[2].goal.Z==46,"Switch aisles on a new obstacle")
left.plans[1].blocked(10)
assert(left.step()=="walking","Ignore callbacks from old paths")
left.nav.reset()
assert(left.closed==2)

local south=fixture(-12,50)
assert(south.step()=="planned" and south.plans[1].goal.Z==46,"From Serial Killer avoid RibbonLoom2")
south.step(); south.step(0.6)
assert(south.step(0.6)=="rerouting" and south.closed==1,"Recover when MoveTo makes no progress")
south.step(0.25)
assert(south.plans[2].goal.Z==22)
south.step(0.1,"aura")
assert(south.closed==2 and south.plans[3].goal.X<0,"Changing Elf closes the previous route")
south.step(0.1,"mare")
assert(south.plans[4].goal.X==-5 and south.plans[4].goal.Z==47)
south.actor={MoveTo=function()error("Move after respawn without replanning") end}
assert(south.step(0.1,"mare")=="planned" and south.closed==4)

local tubes=fixture(-12,6)
assert(tubes.step()=="walking" and #tubes.plans==0)
assert(tubes.moves[1].X==-12 and tubes.moves[1].Z==21,"Exit away from the furnace and tube")
tubes.at=tubes.moves[1]; tubes.step(); tubes.step(); tubes.step()
assert(#tubes.plans==1 and tubes.plans[1].from.Z==21 and tubes.moves[2].Z==22)
local obstruction=fixture(-12,6)
obstruction.clear=false
assert(obstruction.step()=="planned" and #obstruction.moves==0,"No direct move if the tube exit is obstructed")

local missing=fixture(-21,34)
missing.fail=true
for i=1,4 do
    local result=missing.step(0.3)
    assert(result==(if i<4 then "rerouting" else "blocked"))
    assert(missing.moves[i]==missing.at,"Do not fall back to walking through the machine")
end
assert(missing.plans[1].radius==3 and missing.plans[3].radius==2.5)
local stale=fixture(-25,36)
stale.onPlan=function()stale.nav.reset()end
assert(stale.step()=="cancelled" and #stale.moves==0 and stale.closed==1,"Gift pickup or toggle during ComputeAsync")
print("PASS Elf navigation, both loom aisles, furnace exit, stalled movement, blocked paths and cancellation")
