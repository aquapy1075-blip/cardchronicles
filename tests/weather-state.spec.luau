local init=require("../weather-state")
local roll=require("../infinite-weather")
local function normalize(s) return (s:lower():gsub("[^%w]","")) end
local t=100
local function now() return t end
local current,receive=init(now,normalize)
local stale={active=true,key="Graveyard",expiresAt=112,timeRemaining=240}
local function fresh()return {active=true,key="Celestial's Domain",expiresAt=120}end
local sends=0
local update=roll({
    now=now,weather=current,normalize=normalize,stock=function()return 300 end,
    load=function()end,save=function()end,transition=function()return false end,
    current=function()return true end,send=function()sends+=1 end,
})
local opts={enabled=true,minFloor=3500,early={["Celestial's Domain"]=true},
    start=5000,batch=250,max=1000,roll=true,targets={Manga=true}}
local state={{isInfiniteMode=true,floor=5100,fightId="1"}}
assert(current()=="unknown" and not update(opts,state)[1] and sends==0)
state[1].floor=4068
opts.roll=false
assert(receive(stale,true) and current()=="graveyard")
assert(not update(opts,state)[1])
t=112
assert(current()=="clear" and not receive(stale,true))
assert(receive(fresh()) and current()=="celestialsdomain")
assert(update(opts,state)[1])
local _,_,rev=current()
assert(not receive(stale) and select(3,current())==rev)
assert(receive({active=false}) and current()=="clear" and not update(opts,state)[1])
assert(not receive(fresh(),true))
assert(receive({active=true,key="Manga",timeRemaining=4}))
opts.roll=true
state[1].floor=5000
opts.endOnly=true
assert(update(opts,state)[1] and sends==0)
t=116
assert(current()=="clear")
assert(not update(opts,state)[1] and sends==0)
opts.endOnly=false
assert(not update(opts,state)[1] and sends==1)
local reload,seed=init(now,normalize)
assert(seed(stale,true) and reload()=="clear")
assert(seed(fresh()) and reload()=="celestialsdomain")
assert(not seed({active=false},true) and reload()=="celestialsdomain")
print("PASS Current weather: expiry, stale cache, inactive sync, new target and Infinite auto end")
