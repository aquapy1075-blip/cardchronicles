local create=require("../dungeon-visibility")
local open,hud,slot,closed=true,false,1,0
local native={
    IsOpen=function() return open end,
    Open=function() open,hud=true,false end,
    Close=function() open,hud=false,true; closed+=1 end,
}
local hide=create({
    GetFullscreenSlot=function() return slot end,
    Hide=function(id) assert(id==3 and slot==3); slot=nil end,
})
hide(true,native,true)
assert(hud and not open and slot==1)
slot=2
hide(true,native,true)
assert(slot==2 and closed==1)
native.Open()
slot=3
hide(true,native,true)
assert(slot==nil and hud and closed==2)
hide(false,native,true)
assert(open)
hide(true,native,true)
hide(false,native,false)
assert(hud and not open)
print("PASS native dungeon close, HUD recovery, slot isolation and unload")
