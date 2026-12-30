local init = require("../infinite-end")
local states, prompt, note, sent, cancelled, closed = {}, nil, nil, {}, {}, {}
local alive = true
local reason
local function run(id) return {isInfiniteMode=true, fightId=id, floor=123} end
local request, open = init({
    alive=function() return alive end, active=function(slot) return states[slot] ~= nil end,
    read=function() return states end, dialog=function(d) prompt=d end, notify=function(s) note=s end,
    send=function(slot) table.insert(sent,slot) end,
    ended=function(slot,state,kind) assert(states[slot]==state);reason=kind end,
    cancel=function(slot) table.insert(cancelled,slot) end,
    close=function(slot) table.insert(closed,slot) end,
})
states[1]={isInfiniteMode=false,fightId=1}
open()
assert(not prompt and note and #sent==0)
states[2]=run(2)
open()
assert(#sent==0 and prompt.Content:find("Floor 123") and #prompt.Buttons==2)
prompt.Buttons[2].Callback()
assert(#sent==0 and not states[2].endRequested)
open()
states[2]=run(3)
prompt.Buttons[1].Callback()
assert(#sent==0)
states[1]=run(4)
open()
assert(#prompt.Buttons==3)
states[1].fightId=5
prompt.Buttons[1].Callback()
assert(#sent==0)
prompt.Buttons[2].Callback()
prompt.Buttons[2].Callback()
assert(#sent==1 and sent[1]==2 and cancelled[1]==2 and closed[1]==2)
assert(reason=="Manual end")
assert(not request(2,states[2],3))
open()
alive=false
prompt.Buttons[1].Callback()
assert(#sent==1)
print("PASS: Infinite cancellation, stale confirmation, slot selection, duplicate and unload guards")
