local P = require("../potential")
local cfg = {VARIANTS={"A","A+","S-","S","S+","誤"}, CULTIVATION_MAX_ELIMINATIONS=2500}
local goals = {DMG="誤",HP="誤",DEF="誤"}
local function snapshot()
    local s = {ok=true, cardId=10, eliminations=2500, stats={}}
    for _,k in ipairs({"DMG","HP","DEF","LUCK","BD"}) do s.stats[k]={grade="A",locked=false} end
    s.stats.LUCK.grade="誤"
    s.stats.BD.locked=true
    return s
end
local s = snapshot()
local function expect(action,key)
    local a,k=P.plan(s,goals,cfg)
    assert(a==action and k==key, tostring(a).." "..tostring(k))
end
expect("PotentialRerollAll")
s.stats.DMG.grade="S+"
expect("PotentialRerollAll")
s.stats.DMG.grade="誤"
s.eliminations=2499
expect("farm")
s.eliminations=2500
expect("PotentialToggleLock","DMG")
s.stats.DMG.locked=true
expect("PotentialRerollAll")
s.stats.HP.grade="誤"
expect("PotentialRerollOne","DEF")
s.eliminations=0
expect("farm")
s.stats.DEF.locked=true
assert(not pcall(P.plan,s,goals,cfg))
s.stats.DEF.grade="誤"
expect("done")
assert(not pcall(P.plan,s,{},cfg))
s.stats.HP.grade="S+"
assert(P.plan(s,{HP="S"},cfg)=="done")

local ui, calls, state, tab, packets = {}, {}, {}, {}, {}
function tab:AddDropdown(id,opts)
    local o = {Value=opts.Values[opts.Default]}
    function o:SetValues(v) self.Values=v end
    function o:OnChanged(cb) self.cb=cb end
    function o:SetValue(v) self.Value=v; self.cb(v) end
    ui[id]=o
    return o
end
function tab:AddInput(id) local o=self:AddDropdown(id,{Values={}});o.Value="0";return o end
function tab:AddToggle(id) return self:AddDropdown(id,{Values={}}) end
function tab:AddButton() end
function tab:AddParagraph() return {SetDesc=function(_,msg) ui.note=msg end} end
local layout={teams={{attack={[3]={id=10,border="Gold"}}}},activeTeamIndex=1}
local busy, disable, reject=false,false,false
local function packet(key,cb)
    packets[key]={Fire=function(_,...)
        table.insert(calls,key)
        return cb(...)
    end}
end
packet("PotentialStateRequest",function(id)
    assert(id=="10")
    if disable then ui.CCAutoPotential:SetValue(false) end
    return s
end)
packet("HotbarUnequipSlot",function(swap,index)
    assert(swap=="SwapAttack3" and index==1)
    layout.teams[1].attack={[1]={id=10,border="Gold"}}
end)
packet("HotbarEquip",function(name,border,kind,slot)
    assert(name=="Test" and border=="Gold" and kind=="Attack" and slot==1)
end)
packet("TowerStateRequest",function(tower) assert(tower=="Base");return {autoEnabled=false} end)
packet("TowerFightAttempt",function(section,tower) assert(section==1 and tower=="Base");return {ok=true} end)
packet("PotentialToggleLock",function(id,k)
    assert(id=="10" and k=="DMG" and not s.stats[k].locked)
    if reject then return {ok=false,reason="no_lock"} end
    s.stats[k].locked=true;return {ok=true,snapshot=s}
end)
packet("PotentialRerollAll",function(id,...)
    assert(id=="10" and select("#",...)==0 and s.stats.DMG.locked)
    s.stats.HP.grade="誤"; s.eliminations=0
    return {ok=true,committed=true,snapshot=s}
end)
packet("PotentialRerollOne",function(id,k)
    assert(id=="10" and k=="DEF" and s.eliminations==2500)
    s.stats.DEF.grade="誤";s.eliminations=0
    return {ok=true,committed=true,snapshot=s}
end)
packet("InventoryRequest",function() end)
local reads, queue = 0, {}
local step=P.init({state=state,tab=tab,config=cfg,packets=packets,
    defer=function(callback) table.insert(queue,callback) end,
    find=function() return {name="Test",type="Attack"} end,
    rows=function() reads+=1;return {{id=10,name="Test",border="Gold"}} end,
    layout=function() return layout end,alive=function() return true end,
    busy=function() return busy end,cancelWalk=function() end})
local function start() ui.CCAutoPotential:SetValue(true) end
local function last(k) step();assert(calls[#calls]==k,ui.note) end
s=snapshot();s.eliminations=2499;s.stats.DMG.grade="誤"
assert(reads==0)
state.restore("Test [Gold]")
assert(reads==0 and ui.CCPotentialCard.Value=="Test [Gold]")
ui.CCPotentialSearch:SetValue("missing")
ui.CCPotentialSearch:SetValue("goLD test")
for _,callback in ipairs(queue) do callback() end
assert(reads==1 and ui.CCPotentialCard.Values[1]=="Test [Gold]")
local labels={}
for i=1,3000 do table.insert(labels,"Card ["..i.."]") end
local found,total=P.matches(labels,"card [")
assert(#found==12 and total==3000)
assert(#P.matches(labels,"[3000]")==1)
assert(#P.matches(labels,"*missing*")==0)
for k in pairs(goals) do ui["CCPotentialGoal"..k]:SetValue("Purple (above S+)") end
step();assert(#calls==0)
start();busy=true;step();assert(#calls==0)
busy=false;last("HotbarUnequipSlot");last("TowerFightAttempt")
s.eliminations=2500;last("PotentialToggleLock")
last("InventoryRequest");assert(calls[#calls-1]=="PotentialRerollAll")
last("TowerFightAttempt")
s.eliminations=2500;last("InventoryRequest");assert(calls[#calls-1]=="PotentialRerollOne")
last("PotentialStateRequest");assert(not state.enabled and ui.note:find("All targets reached"))
s=snapshot();s.stats.DMG.grade="誤"
reject=true;start();last("PotentialToggleLock")
assert(not state.enabled and ui.note:find("no_lock"))
disable=true;start();last("PotentialStateRequest");assert(not state.enabled)
disable=false;reject=false;start();last("PotentialToggleLock")
s.stats.DMG.locked=false;last("PotentialStateRequest")
assert(not state.enabled and ui.note:find("Lock changed"))
layout.teams[1].attack={}
s=snapshot(); s.eliminations=2499
start(); last("HotbarEquip")
last("PotentialStateRequest");assert(ui.note:find("Waiting for slot 1"))
ui.CCPotentialLimit:SetValue("1");assert(not state.enabled)
s.eliminations=2500; s.stats.DMG.grade="誤"; s.stats.DMG.locked=true
start(); last("InventoryRequest");last("PotentialStateRequest")
assert(not state.enabled and ui.note:find("Roll limit reached"))
print("PASS: Potential targets, slot swap, Tower, lock, reroll, cancellation and rejection")
