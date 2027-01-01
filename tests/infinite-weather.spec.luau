local init=require("../infinite-weather")
local history=require("../infinite-history")
local function inf(floor,id)
    return {isInfiniteMode=true,floor=floor,fightId=id}
end
local function make()
    local f={time=100,stock=32,key="clear",weatherAt=0,calls={},cache={},states={},ended={},valid=true}
    f.opts={enabled=true,roll=true,minFloor=50,start="100",batch="4",max="10",
        early={Rain=true},targets={Manga=true,["Blood Rain"]=true}}
    local ctx={
        now=function()return f.time end,stock=function()return f.stock end,
        normalize=function(k)return k:lower():gsub(" ","")end,
        weather=function()return f.key end,weatherAt=function()return f.weatherAt end,
        current=function(slot,s)return f.states[slot]==s and f.valid end,
        transition=function()return f.transition end,
        send=function(n)
            table.insert(f.calls,n)
            if f.fail then error("Wait") end
        end,
        load=function(slot)return f.cache[slot]end,
        save=function(slot,r)f.cache[slot]=table.clone(r)end,
        record=function(row)table.insert(f.ended,row)end,
    }
    function f:reload()self.update,self.finish=init(ctx)end
    function f:step(dt)
        self.time+=dt or 1
        return self.update(self.opts,self.states)
    end
    function f:ack()
        self.stock-=self.calls[#self.calls]
        self.weatherAt=self.time
    end
    f:reload()
    return f
end
local f=make()
f.states[1]=inf(49,"a")
f.key="rain"
assert(not f:step()[1])
f.states[1]=inf(50,"b")
assert(f:step()[1] and #f.calls==0)
f.key="manga"
f.states[1]=inf(99,"c")
assert(not f:step()[1])
f.states[1]=inf(100,"d")
assert(f:step()[1] and #f.calls==0)
f.key="rain"
assert(not f:step()[1] and f.calls[1]==4)
f:step(10)
assert(#f.calls==1)
f:ack()
f.states[1]=nil
f.transition=true
f:step(8)
f:reload()
f.states[1]=inf(102,"e")
f.transition=false
f:step()
assert(f.calls[2]==4)
f:ack()
f.opts.roll=false
assert(f:step()[1])
f.opts.roll=true
f:step(3)
assert(f.calls[3]==2)
f:ack()
f:reload()
f.states[1]=inf(140,"f")
local ends,status=f:step(10)
assert(not ends[1] and status:find("Max pots reached") and #f.calls==3)
f.key="bloodrain"
assert(f:step()[1] and #f.calls==3)
f.finish(1,f.states[1],"Auto end")
f.finish(1,f.states[1],"Manual end")
assert(#f.ended==1 and f.ended[1].floor==140 and f.ended[1].pots==10 and f.ended[1].first==49)
f.states[1]=inf(100,"fresh")
f.key="clear"
f:step()
assert(f.calls[4]==4 and f.cache[1].used==4)

local independent=make()
independent.opts.enabled=false
independent.opts.start="12000"
independent.opts.minFloor=13000
independent.states[1]=inf(11999,"before")
assert(not next((independent:step())) and #independent.calls==0)
independent.states[1]=inf(12000,"ready")
assert(not next((independent:step())) and independent.calls[1]==4)
independent:ack()
independent.key="manga"
assert(not next((independent:step(8))) and #independent.calls==1)
independent.opts.enabled=true
assert(not next((independent:step())) and #independent.calls==1)
independent.states[1]=inf(13000,"end")
assert(independent:step()[1])
local g=make()
g.states[1]={fightId="boss",floor=500}
g:step()
g.states[2]=inf(101,"inf")
g.opts.roll=false
g:step()
g.opts.roll=true
g.valid=false
g:step()
g.valid=true
for _,bad in ipairs({"0","-1","1.5","none"}) do g.opts.batch=bad;g:step() end
g.opts.batch=6
g.opts.max=0
g:step()
g.opts.max=20
g.opts.targets={}
g:step()
g.opts.targets={Rain=true}
g.stock=0
g:step()
assert(#g.calls==0)
g.stock=3
g:step()
assert(g.calls[1]==3)
g.key="rain"
assert(g:step()[2] and #g.calls==1)

local large=make()
large.states[1]=inf(100,"large")
large.opts.batch="66"
large.opts.max="100"
large.stock=200
large:step()
assert(large.calls[1]==66)
large:ack()
large:reload()
large:step(3)
assert(large.calls[2]==34)
large:ack()
large:step(3)
assert(#large.calls==2)
large.finish(1,large.states[1],"Loss")
large.states[1]=inf(100,"fresh")
large.stock=17
large:step()
assert(large.calls[3]==17)

local h=make()
h.states[1]=inf(900,"one")
h.states[2]=inf(1000,"two")
h.fail=true
h:step()
h:step(20)
h:reload()
h:step(60)
assert(#h.calls==1)
h.opts.roll=false
h:ack()
h:step()
assert(#h.calls==1)

local rows,states,cleanup,rendered={},{},{},nil
local renderer={OnFightEnd=function()return 12 end,Close=function()return 42 end}
local original=renderer.OnFightEnd
local events={}
local ctx={
    load=function()return rows end,save=function(r)rows=r end,render=function(t)rendered=t end,
    defer=function(fn)fn()end,label=tostring,read=function()return states end,alive=function()return true end,
    finish=function(slot,state,reason)
        table.insert(events,reason)
    end,renderer=renderer,cleanup=cleanup,
}
local record,expand=history(ctx)
local seen=0
ctx.results={defeat=function(s) assert(s==states[1]); seen+=1 end}
states[1]={fightId="t1",fightType="tournament"}
renderer.OnFightEnd(1,{fightId="stale",winner="p2"})
renderer.OnFightEnd(1,{fightId="t1",winner="p1"})
renderer.Close(1)
assert(seen==0)
assert(renderer.OnFightEnd(1,{fightId="t1",winner="p2"})==12 and seen==1 and #events==0)
states[1]={fightId="boss"}
states[2]=inf(200,"foo")
assert(renderer.OnFightEnd(1,{winner="p2"})==12)
renderer.OnFightEnd(2,{winner="p1"})
renderer.OnFightEnd(2,{winner="p2",fightId="old"})
assert(#events==0)
renderer.OnFightEnd(2,{winner="p2"})
states[2].endRequested=true
assert(renderer.Close(2)==42)
assert(events[1]=="Loss" and events[2]=="Manual end")
for n=1,22 do
    record({started=100,ended=3761,first=5,floor=n,reason="Loss",weather="manga",pots=4})
end
assert(#rows==20 and rows[1].floor==22 and rows[20].floor==3)
assert(rendered:find("01:01:01 tracked from floor 5") and not rendered:find("Floor 3\n"))
expand()
assert(rendered:find("Floor 3\n"))
cleanup[1]()
assert(renderer.OnFightEnd==original)
history(ctx)
assert(rendered:find("Floor 22"))
print("PASS Infinite rolls, targets, caps, transitions, inventory lag, reload and history")
