"""Test the real scheduling functions with a simulated clock and battle slots."""
from pathlib import Path
import subprocess
import sys
import tempfile

base = Path(__file__).resolve().parents[1]
source = (base / "multi-boss-fluent.luau").read_text(encoding="utf8")

def section(start, end):
    i = source.index(start)
    return source[i:source.index(end, i)]

spec = '''
local now, slots, enabled, alive, pending = 100, 1, true, true, nil
local os={clock=function()return now end,time=function()return now end}
local dungeonAutomation={}
local task={spawn=function()end}
local event,Kamio,bossTickets,rewards={},{},{enabled=false},{}
local notifications={CanStartFight=function()return slots>0 end}
local lastAttempt,lastFinished,finishDelay,cursor=-100,-100,4,0
local story={name="Chairzen",folder="Aizen",border="Base",selected=true,nextAt=0,cooldownUntil=0}
local rows={{elf="aura",selected=true},story}
local function setthreadidentity()end
local function setMessage()end
local function tryBossTicket()return nil end
local sealedReady=false
local function trySealed() return sealedReady end
''' + section('local function storyReady(', 'local function cancelWalk()') + '''
local attempts=0
local packets={BossFightAttempt={Fire=function(_,folder)
    assert(folder=="Aizen" and not eventSlot(),"Do not race an unconfirmed start")
    attempts+=1
    slots-=1
    return {ok=true}
end}}
''' + section('-- BEGIN BOSS DUNGEON GATE','-- END BOSS DUNGEON GATE') + section('local function tickRotation()', '\ntask.spawn(function()') + '''
assert(not eventSlot(),"Ready Story gets next slot")
sealedReady=true; tickRotation(); assert(attempts==0,"Sealed retains priority")
sealedReady=false; tickRotation(); assert(attempts==1 and not eventSlot())
bossTickets.lock=false;slots=1; assert(eventSlot(),"Confirmed Story can run in parallel with Event")
pending=nil; story.cooldownUntil=125; now=120
assert(eventSlot(),"Farm through cooldown")
tickRotation(); assert(attempts==1)
now=125; assert(not eventSlot(),"Expired cooldown beats event retry")
event.pending={starting=true}; tickRotation(); assert(attempts==1)
event.pending.starting=false; tickRotation(); assert(attempts==2)
bossTickets.lock=false;pending=nil; slots=1; now=140; story.nextAt=150
assert(eventSlot(),"Server backoff does not block Event")
now=151; enabled=false; assert(eventSlot(),"Event independent of Auto Boss")
enabled=true; story.selected=false; assert(eventSlot(),"Unselected bosses do not hold slots")
print("PASS Story / Event scheduling, cooldown, parallel slots and Sealed priority")
'''
spec += '''
local sealed={}
local function renderBossTickets()end
local function setCooldown(folder,seconds) story.cooldownUntil=now+seconds end
''' + section('local function tryBossTicket()', '\ntask.spawn(function()') + section('local function tickRotation()', '\ntask.spawn(function()') + '''
local function tick()
    tickRotation()
    bossTickets.lock=false
end
local spent=0
local function cooldown(seconds)
    story.cooldownKnown=true
    story.cooldownUntil=now+seconds
    story.nextAt=story.cooldownUntil
end
local snapshot=nil
packets.DungeonGetState={Fire=function()assert(bossTickets.lock);return snapshot end}
packets.CooldownSkipGetOptions={Fire=function()return {ok=true,tickets=6,options={{kind="boss",key="Aizen",remaining=100}}}end}
packets.CooldownSkipRedeem={Fire=function()
    assert(bossTickets.lock)
    spent+=1
    return {ok=true,tickets=6-spent}
end}
packets.BossFightAttempt.Fire=function()
    attempts+=1
    return {ok=false,reason="dungeon_busy"}
end
now=200
slots=1
story.selected=true
bossTickets.enabled=true
bossTickets.used=0
bossTickets.nextAt=0
cooldown(100)
tick()
assert(spent==0,"Unknown state must hold tickets")
snapshot={enabled=true,ready=true,run={inFight=true}}
now+=2;tick()
assert(spent==0,"No tickets in combat")
snapshot.run.inFight=false
dungeonAutomation.starting=true
now+=2;tick()
assert(spent==0,"No tickets in Dungeon transition")
dungeonAutomation.starting=false
now+=2;tick()
assert(spent==1 and attempts==3 and story.skipReserved and story.nextAt==now+0.8)
now+=0.4;tick();assert(attempts==3)
now+=0.5;tick()
assert(attempts==4 and spent==1,"Retry a busy start without paying again")
cooldown(100)
now+=2;tick()
assert(spent==1,"A stale cooldown must not trigger a second payment")
story.skipReserved=nil
now+=3;tick()
assert(spent==1,"After dungeon_busy suspend new redemptions even for another eligible cooldown")
print("PASS boss ticket fail-closed state, Dungeon overlap, busy retry and duplicate prevention")
'''
with tempfile.TemporaryDirectory() as folder:
    script = Path(folder) / "boss-scheduling.luau"
    script.write_text(spec, encoding="utf8")
    subprocess.run([sys.argv[1] if len(sys.argv)>1 else "luau", str(script)], check=True)
