from pathlib import Path
import subprocess,sys,tempfile
source=Path(__file__).resolve().parents[1].joinpath("multi-boss-fluent.luau").read_text(encoding="utf8")
start=source.index("    local function getState()",source.index("expedition-restart.json"))
end=source.index("    local function processQueue",start)
spec="""
local alive,Kamio,task=true,{}, {wait=function() end}
local expedition={enabled=false,note="Sync failed"}
local count=0
local packets={ExpeditionGetState={Fire=function()
    count+=1
    if count==2 then return {active={}} end
    if count==1 then error("unavailable") end
    return {}
end}}
""" + source[start:end] + """
assert(getState().active and count==2 and expedition.note=="Off")
local last=expedition.state
assert(not pcall(getState) and count==4 and expedition.state==last)
alive=false
assert(getState()==nil and count==5)
print("PASS Expedition recovery, stale response rejection and unload")
"""
with tempfile.TemporaryDirectory() as folder:
    test=Path(folder)/"sync.luau"
    test.write_text(spec,encoding="utf8")
    subprocess.run([sys.argv[1],str(test)],check=True)
