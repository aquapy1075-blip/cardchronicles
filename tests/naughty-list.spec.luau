local choose=require("../naughty-list")
local config={Names={},PageOpen=function(page,done)
    for i=1,(page-1)*5 do if not done[tostring(i)] then return false end end
    return true
end}
for i=1,20 do table.insert(config.Names,{id=tostring(i),page=math.ceil(i/5)}) end
local state={ok=true,done={},out={},back={}}
local cooldown={}
for i=1,20 do
    assert(choose(config,state,cooldown,10).id==tostring(i))
    if i==5 then
        cooldown["5"]=50
        local target,_,paused=choose(config,state,cooldown,10)
        assert(not target and paused)
        cooldown["5"]=nil
    end
    state.done[tostring(i)]=true
end
assert(not choose(config,state,cooldown,10))
state.out={"4","7","10"}
state.back["4"]=true
cooldown["7"]=45
assert(choose(config,state,cooldown,30).id=="10")
assert(choose(config,state,cooldown,46).id=="7")
state.back["7"]=true
state.back["10"]=true
assert(not choose(config,state,cooldown,50))
assert(not pcall(choose,config,{ok=false},cooldown,10))
print("PASS Naughty List page locks, 20 targets, daily escapes and retry cooldown")
