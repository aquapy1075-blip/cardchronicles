local create=require("../evo-quest")
local time,key,n,batch,stock,at=100,"clear",0,4,100,0
local pending,save,off,free,spends,rolls=nil,nil,false,true,0,0
local stage=1
local config={
 chains={Meliodas={"A","B","Boss"},Geto={"C","D","Boss"}},
 live=function()return true end,now=function()return time end,weather=function()return key end,
 tier=function(k)return ({greatcataclysm=4.5,clear=0,manga=6.5,enshroudingveil=3.25})[k] end,
 stock=function()return stock end,weatherAt=function()return at end,batch=function()return batch end,
 free=function()return free end,canRoll=function()return true end,
 roll=function(a)spends+=a;rolls+=1 end,
 quest=function()return {key="banshoman",step=stage,n=n,status="step"} end,
 load=function()return save end,save=function(count,done)save={count=count,done=table.clone(done)} end,
 start=function(folder,name,border)assert(border=="Chronicle" and not pending);pending=name end,
 release=function()pending=nil end,stop=function()off=true end,
}
local e=create(config)
local function step(dt)time+=dt or 2;e.tick()end
step()
assert(rolls==0)
e.enable(true)
for _,v in {"unknown","manga","enshroudingveil"} do key=v;step();assert(rolls==0 and not pending) end
key="clear"
for _,v in {"-1","1.5","0","no",101} do batch=v;step();assert(rolls==0) end
batch=4
step();assert(spends==4)
step(12);assert(rolls==1)
stock-=4;step();assert(rolls==1)
at=time;step(3);assert(rolls==2)
key="greatcataclysm";free=false;step();assert(not pending)
free=true;step();assert(pending=="A")
e.result({won=true,minibossCardName="Other"})
step();assert(pending=="A")
e.result({won=true,minibossCardName="A"})
step(1);assert(not pending and not e.done.A)
n=1;step();assert(save.done.A and pending=="B")
e.result({rejected=true,reason="cooldown",remaining=80})
step();assert(pending=="Sin of Gluttony")
e.result({won=true,minibossCardName=pending})
step(4);assert(not e.done["Sin of Gluttony"] and pending=="C")
e.result({won=false,minibossCardName=pending})
e=create(config);e.enable(true);step()
assert(e.done.A and pending=="B")
for i=2,5 do
    assert(pending and not e.done[pending])
    e.result({won=true,minibossCardName=pending})
    n=i
    if i==5 then stage=2;n=0 end
    step()
end
assert(off and save.count==5 and not pending and rolls==2)
print("PASS Evo weather protection, batch sync, Chronicle fights, delayed drops, skips, reload and completion")
local calls=0
config.quest=function()return {key="banshoman",status="locked",step=1,n=0}end
config.roll=function()calls+=1 end
e=create(config)
key="clear";e.enable(true)
step();step(15)
assert(calls==0 and not pending)
config.quest=function()e.enable(false);return {key="banshoman",status="step",step=1,n=0}end
step(15)
assert(calls==0 and not e.enabled)
print("PASS Locked quest and toggle off during sync")
