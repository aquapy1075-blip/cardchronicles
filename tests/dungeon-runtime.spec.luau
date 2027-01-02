local initialize = require("../dungeon-runtime")
local policy = require("../dungeon-policy")
local checks = 0
local function check(ok, message) assert(ok,message); checks += 1 end
local function clone(v)
    if type(v)~='table' then return v end
    local t={} for k,x in pairs(v) do t[k]=clone(x) end return t
end
local function encode(v)
    if type(v)~='table' then return tostring(v) end
    local keys={} for k in pairs(v) do table.insert(keys,k) end
    table.sort(keys,function(a,b)return tostring(a)<tostring(b)end)
    local parts={} for _,k in ipairs(keys) do table.insert(parts,tostring(k)..'='..encode(v[k])) end
    return '{'..table.concat(parts,';')..'}'
end
local function fixture(settings, saved, stored, busy, timed, starting)
    local delay=0
    local now, co, running, opened, calls, files = 100, nil, true, false, {}, {}
    local ui, buttons = {}, {}
    local function option(id, spec)
        local value=spec.Default
        if spec.Values and type(value)=='number' then value=spec.Values[value] end
        local o={Value=value}
        function o:OnChanged(fn) self.fn=fn; fn(self.Value) end
        function o:SetValue(v) self.Value=v; if self.fn then self.fn(v) end end
        ui[id]=o; return o
    end
    local tab={AddToggle=function(_,...)return option(...)end,AddDropdown=function(_,...)return option(...)end,
        AddSlider=function(_,...)return option(...)end,AddInput=function(_,...)return option(...)end,
        AddParagraph=function()return {SetDesc=function()end}end,
        AddButton=function(_,s)buttons[s.Title]=s.Callback end}
    local cfg={BORDER_ORDER={1,2,3,4,5,6},STAGES=3,BUFF_BUY_CAP=8,
        SHOP_ITEMS={support={cost=25},respite={cost=20},buff={cost=20}},
        SLOT_FEATURES={'raid','bosses'},SLOT_PACKS={'tagteam','villain'},SLOT_WEATHERS={'Novel','Resurrected'}}
    local defs={
        [1]={id=1,name='Chimera King',type='Attack'},[3]={id=3,name='Kessoku Guitarists',type='Attack'},
        [4]={id=4,name='Witch of Envy',type='Support'},[5]={id=5,name='Magic Library',type='Support'},
        [6]={id=6,name='Basic',type='Attack'}}
    local server={enabled=true,ready=true,dungeonKey='MagicalLeyline',attempts=2,endlessNext=false,
        dungeons={{key='MagicalLeyline',displayName='Magical Leyline',unlocked=true}}}
    local failBoss, completed, abandoned, selectedLevels, supportAttached = false,0,0,{},false
    local fightPolls, loseResponse = 0, false
    local function map(r)
        r.nodes={n={t='normal',edges={'s'}},s={t='shop',edges={'b'}},b={t='boss'}}
        r.reachable={'n'};r.current=nil
    end
    local function advanceFight()
        local r=server.run
        if not r or not r.inFight then return end
        fightPolls+=1
        if fightPolls<2 then return end
        r.inFight=false
        if r.current=='b' and not failBoss then
            failBoss=true;r.lives-=1;r.reachable={'b'}
            return
        end
        r.wins+=1
        if r.current=='n' then r.pendingReward=true;r.reachable={'s'}
        else
            table.insert(r.bossResults,{difficulty=r.difficulty})
            if r.stage==3 and not r.endless then
                r.concluded=true;r.endReason='cleared';server.pendingGen=42;completed+=1
            else
                r.stage+=1;r.team={};r.shop=nil
                for _,c in ipairs(r.deck) do c.hp=1;c.dead=false end
                r.draft={offerId='boss'..r.stage,remaining=3,offers={1,3,6}}
                map(r)
            end
        end
    end
    local api={state=function()return clone(server)end}
    function api.enter() ui.intro=true end
    function api.invoke(key,...)
        local args={...}; table.insert(calls,{key=key,args=clone(args)})
        local r=server.run
        if key=='DungeonEnter' then
            local endless=server.attempts==0 and server.endlessNext
            if server.attempts>0 then server.attempts-=1 end
            r={stage=1,lives=3,wins=0,coins=100,deck={},supDeck={},team={},bossResults={},endless=endless,
                slots={feature='raid',pack='villain',weather='Novel'},
                draft={remaining=5,offerId='initial',offers={1,3,6}}}
            server.run=r;map(r)
        elseif key=='DungeonSlotReroll' then r.slotRerollUsed=true;r.slots[args[1]]='bosses'
        elseif key=='DungeonDraftPick' or key=='DungeonHandPick' then
            local o=if key=='DungeonDraftPick' then r.draft else r.pendingHand
            local payload=args[1]
            if payload.option>0 then
                local deck=if o.kind=='sup' then r.supDeck else r.deck
                local c={id=o.offers[payload.option],border=if o.kind=='sup' then 'Abyssal' else 'Base',hp=1,up=0}
                if payload.replaceIdx then deck[payload.replaceIdx]=c else table.insert(deck,c) end
            end
            if key=='DungeonDraftPick' then o.remaining-=1;if o.remaining==0 then r.draft=nil end
            else r.pendingHand=nil end
        elseif key=='DungeonSetTeam' then
            r.team=clone(args[1])
            if next(r.team.sup or {}) then supportAttached=true end
        elseif key=='DungeonNodeSelect' then
            local n=args[1].nodeId;r.current=n
            if n=='s' then r.shop={buys={}};r.reachable={'b'}
            else
                r.shop=nil;r.inFight=true;fightPolls=0
                if n=='b' then r.difficulty=args[1].difficulty;table.insert(selectedLevels,r.difficulty) end
            end
        elseif key=='DungeonRewardPick' then
            if args[1].target then local c=r.deck[args[1].target];c.up+=1 end
            r.pendingReward=nil;r.pendingHand={offerId='reward'..r.wins,offers={1,3,6}}
        elseif key=='DungeonShopBuy' then
            local item=args[1];r.coins-=cfg.SHOP_ITEMS[item].cost;r.shop.buys[item]=(r.shop.buys[item] or 0)+1
            if item=='support' then r.pendingHand={kind='sup',offerId='support'..r.coins,offers={4,5,4}} end
            if loseResponse then loseResponse=false;error('response lost after accepted purchase') end
        elseif key=='DungeonAbandon' then
            check(r.stage>1,'Early end waits for completed stage')
            abandoned+=1;r.concluded=true;r.endReason='abandoned'
        elseif key=='DungeonClaimGen' then error('Unexpected Gen claim')
        elseif key=='DungeonAckEnd' then server.run=nil
        else error('Unexpected write '..key) end
        return {ok=true,state=clone(server)}
    end
    local packets={DungeonGetState={Fire=function()advanceFight();return clone(server)end},
        WorldTeleportRequest={Fire=function(_,key)check(key=='Dungeons','Native dungeon destination')end}}
    local env=setmetatable({
        game={PlaceVersion=1,PlaceId=1,GetService=function()return {JSONEncode=function(_,v)return encode(v)end,
            JSONDecode=function(_,text) if text=="stats" then return clone(stored) end return saved end,GenerateGUID=function()return 'battle'..now end}end},
        require=function(x)return x end,os={clock=function()return now end},
        workspace={GetServerTimeNow=function()return now end},setthreadidentity=function()end,warn=function()end,
        task={spawn=function(fn)co=coroutine.create(fn)end,wait=function(seconds)delay=seconds;coroutine.yield()end},
        writefile=function(path,text)files[path]=text end,readfile=function(path)return if path:find("dungeon%-runs") then "stats" else "" end,
        isfile=function(path) return if path:find("dungeon%-runs") then stored~=nil else saved~=nil end,isfolder=function()return true end,makefolder=function()end,
    },{__index=getfenv()})
    setfenv(initialize,env)
    local cleanup={}
    local runtime=initialize({version='test',policy=policy,tab=tab,packets=packets,
        visibility=function(hidden) ui.hidden=hidden end,
        shared={DungeonConfig=cfg,CardData={CardsById=defs}},player={UserId=123},
        modules={DungeonUI_client={_P1Api=api,IsOpen=function()return opened end,Open=function()opened=true;ui.opened=true end}},
        cleanup=cleanup,alive=function()return running end,bossPending=function()return busy end,bossStarting=starting,
        cancelWalk=function()assert(not busy)end,canStartFight=function()return not busy end})
    if settings then runtime.configure(settings) end
    local f={runtime=runtime,server=server,calls=calls,buttons=buttons,files=files,ui=ui}
    function f.step(n)
        for _=1,n or 1 do
            now+=if timed then delay else 2
            local ok,err=coroutine.resume(co);assert(ok,err)
        end
    end
    function f.stop()running=false;for _,fn in ipairs(cleanup)do fn()end end
    function f.results()return completed,abandoned,selectedLevels,supportAttached end
    function f.loseNextResponse()loseResponse=true end
    return f
end
    local fast=fixture({enabled=true,protect=false,travel=false},nil,nil,false,true)
    fast.step(9)
    check(fast.runtime.status().actions>=5,"Confirmed draft actions use short delays")
    for i=1,160 do
        fast.step()
        if fast.results()>0 then break end
    end
    check(fast.results()==1 and not fast.runtime.status().halted,"Timed scheduler completes a run")
    fast.stop()
local locking=false
local coordinated=fixture({enabled=true,protect=false,travel=false,hideUI=true},nil,nil,false,true,function()return locking end)
coordinated.step(2)
locking=true
coordinated.step(25)
check(coordinated.runtime.status().actions>=5 and coordinated.runtime.status().note=="Waiting for boss start confirmation","Draft during boss start, defer node without false halt")
locking=false
for i=1,180 do
    coordinated.step()
    if coordinated.results()>0 then break end
end
check(coordinated.results()==1 and not coordinated.runtime.status().halted,"Resume after boss start")
coordinated.stop()
local background=fixture({enabled=true,protect=false,travel=false,hideUI=true},nil,nil,false,true)
for _=1,170 do
    background.step()
    if background.results()>0 then break end
end
check(background.results()==1 and not background.ui.opened and not background.ui.intro,"Complete hidden run without opening native menu or intro")
background.stop()
local visibility=fixture({enabled=false,hideUI=true})
check(not visibility.ui.hidden,"Manual dungeon stays visible")
visibility.runtime.configure({enabled=true})
check(visibility.ui.hidden,"Hide on auto start")
visibility.runtime.configure({hideUI=false})
check(not visibility.ui.hidden and visibility.runtime.status().enabled,"Show without stopping")
visibility.runtime.configure({hideUI=true,enabled=false})
check(not visibility.ui.hidden,"Restore on stop")
visibility.runtime.configure({enabled=true})
visibility.stop()
check(not visibility.ui.hidden,"Restore on unload")
local parallel=fixture({enabled=true,protect=false,travel=false},nil,nil,true)
parallel.step(12)
check(parallel.runtime.status().actions>1 and not parallel.runtime.status().ownsCombat,'Dungeon progresses during Auto Boss')
parallel.stop()
local f=fixture({enabled=true,travel=false})
f.step(5)
check(#f.calls==0,'Live default protects daily attempts without any mutation')
check(f.runtime.status().attempts==2,'Displays server attempt count')
f.runtime.configure({protect=false,fate_feature={['Boss + Hidden Boss']=true}})
for _=1,130 do
    f.step()
    local completed,_,levels,supported=f.results()
    if completed>0 then break end
    assert(not f.runtime.status().halted,f.runtime.status().note)
end
local completed,_,levels,supported=f.results()
check(completed==1,'Simulated three-stage run finishes')
check(f.runtime.status().runStats.wins==1,'Daily clear counts')
check(levels[1]==4 and levels[2]==3,'Confirmed boss loss lowers next attempt by one level')
check(supported,'Rebuild attaches actual support indices')
check(f.runtime.status().recordedBattles>=7,'Battle results recorded from authoritative state')
f.runtime.configure({protect=true})
f.step(5)
check(f.server.run==nil and f.server.pendingGen==42,'Leave Gen pending after conclusion')
local count=#f.calls;f.step(4)
check(#f.calls==count,'Restart rechecks daily protection')
f.server.attempts=0;f.server.endlessNext=true
f.step(2)
check(f.server.run and f.server.run.endless and f.server.pendingGen==42,'Restart Endless with Gen pending')
for _,call in ipairs(f.calls) do assert(call.key~='DungeonClaimGen','Gen is manual only') end
f.buttons['Export dungeon history']()
local exported=false for path in pairs(f.files)do if path:find('dungeon%-history%-export.json')then exported=true end end
check(exported,'History export writes a shareable file')
for _,c in ipairs(f.calls)do
    check(c.key~='DungeonBuyAttempt' and c.key~='DungeonBuyDoubleTokens' and c.key~='DungeonTokenShopBuy','No Robux or token shop purchases')
    check(c.key~='DungeonShopBuy' or c.args[1]~='banish','No Banish purchases')
end
f.stop()
local early=fixture({enabled=true,protect=false,travel=false,endAt='2'})
for _=1,65 do early.step();local _,abandoned=early.results();if abandoned>0 then break end end
local _,abandoned=early.results()
check(abandoned==1,'Entering stage 2 ends run after stage 1 boss win')
early.stop()
for _,target in ipairs({4,5}) do
    local endless=fixture({enabled=true,travel=false,push=false,endAt=tostring(target)})
    endless.server.attempts=0;endless.server.endlessNext=true
    for _=1,200 do
        endless.step()
        local _,ended=endless.results()
        if ended>0 then break end
        assert(not endless.runtime.status().halted,endless.runtime.status().note)
    end
    local _,ended=endless.results()
    check(ended==1 and endless.server.run.stage==target,'Endless ends on entering stage '..target)
    check(endless.runtime.status().runStats.wins==1,'One win for Endless including later stages')
    check(#endless.server.run.bossResults==target-1,'Never fights the selected end-stage boss')
    endless.stop()
end
local saved={schema=1,build=1,definitions={},decisions={},seen={},recent={},battles=751,
    active={dungeon="MagicalLeyline",stage=3,wins=18,lives=1,sawFight=true,startedAt=0,encounter="boss"}}
local resumed=fixture({enabled=true,travel=false},saved)
resumed.server.run={stage=1,lives=3,wins=0,inFight=false,nodes={},deck={},supDeck={},team={}}
resumed.step()
check(saved.active==nil and saved.battles==751 and not resumed.runtime.status().halted,"Ignore stale boss record after run reset")
resumed.stop()
local uncertain=fixture({enabled=true,protect=false,travel=false})
uncertain.loseNextResponse()
for _=1,60 do
    uncertain.step()
    if uncertain.runtime.status().halted then break end
end
check(not uncertain.runtime.status().note:find('previous action',1,true),'Lost response reconciles changed authoritative state')
uncertain.stop()
local rolling=fixture({manual=true,record=false},nil,{schema=1,results=table.create(20,"W"),
    counted={stage=4,map="MagicalLeyline",terminal=false}})
local function snapshot(stage,lives,reason)
    rolling.server.run={stage=stage,lives=lives,concluded=reason~=nil,endReason=reason,deck={},supDeck={},team={},nodes={}}
    rolling.step(2)
end
snapshot(4,3,nil)
snapshot(5,0,"lost")
check(rolling.runtime.status().runStats.losses==0 and not rolling.files["CardChronicles/MultiBoss/123/dungeon-runs.json"],"Reloaded clear cannot count twice")
snapshot(1,3,nil)
snapshot(2,0,"abandoned")
check(rolling.runtime.status().runStats.losses==0,"Early abandon ignored")
snapshot(3,0,"lost")
local stats=rolling.runtime.status().runStats
check(stats.total==20 and stats.wins==19 and stats.losses==1 and stats.rate==95,"Only last 20 results count")
check(rolling.files["CardChronicles/MultiBoss/123/dungeon-runs.json"]~=nil,"Separate stats file")
rolling.stop()
local m=fixture({manual=true,record=false,endAt='1'})
m.step()
local r={stage=1,lives=3,wins=0,deck={},supDeck={},team={},nodes={b={t='boss'}},
    slots={weather='Novel'},draft={offerId='a',offers={6,1,3}}}
m.server.run=r
m.step()
r.deck={{id=1,up=0}};r.draft=nil
m.step()
r.team={atk={1},sup={1}};r.supDeck={{id=4}};r.slots.weather='Resurrected'
r.shop={buys={support=1}};r.deck[1].up=1
m.step()
r.current='b';r.difficulty=4;r.inFight=true
m.step(2)
r.inFight=false;r.lives=2
m.step(2)
r.inFight=true
m.step()
r.stage=2;r.wins=1;r.inFight=false
m.step(2)
check(m.runtime.status().recordedBattles==2,'Manual boss retry and victory recorded once each')
check(#m.calls==0 and not m.runtime.status().ownsCombat,'Manual recording never plays or abandons')
local exported=m.files[m.runtime.exportHistory().path]
for _,v in ipairs({'source=manual','option=2','DungeonShopBuy','FatesChanged','Upgrade','TeamChanged','level=4','won=true','won=false','attached support'}) do
    check(exported:find(v,1,true),'Manual export contains '..v)
end
r.nodes={shop={t='shop'},boss2={t='boss'}}
r.current='shop';r.reachable={'boss2'};r.difficulty=nil
m.step()
r.inFight=true
m.step()
r.stage=3;r.inFight=false;r.current=nil;r.nodes={};r.bossResults={{difficulty=4},{difficulty=2}}
m.step()
local log=m.files[m.runtime.exportHistory().path]
check(m.runtime.status().recordedBattles==3 and log:find('node=boss2',1,true) and log:find('level=2',1,true),
    'Boss after shop recorded on stage change with confirmed difficulty')
r.nodes={first={t='normal'},second={t='elite'}};r.current='first';r.reachable={'second'}
m.step()
r.inFight=true
m.step()
r.inFight=false;r.wins+=1;r.current='second'
m.step(2)
log=m.files[m.runtime.exportHistory().path]
check(m.runtime.status().recordedBattles==4 and log:find('node=second',1,true) and log:find('encounter=elite',1,true),
    'Record actual encounter instead of previous room')
local count=m.runtime.status().decisions
m.runtime.configure({manual=false})
r.team={};m.step()
check(m.runtime.status().decisions==count,'Manual off stops capture')
m.stop()
print('PASS: '..checks..' runtime checks, three-stage simulation, retry, early end, export and protected restart')

local push=fixture({enabled=true,travel=false,endAt='4'})
push.server.attempts=0;push.server.endlessNext=true
for i=1,300 do
    push.step()
    local status=push.runtime.status()
    assert(not status.halted,status.note)
    local r=push.server.run
    if r and r.stage==5 then assert(status.endlessDepth.cleared5==0) end
    if r and r.stage==7 then break end
end
local status=push.runtime.status()
local _,abandonedPush=push.results()
assert(push.server.run.stage==7 and status.push and abandonedPush==0)
assert(status.endlessDepth.runs==1 and status.endlessDepth.cleared5==1 and status.runStats.wins==1)
for i=3,6 do assert(push.server.run.bossResults[i].difficulty==1) end
assert(status.endlessDepth.strategies.Strong.clears==1)
local fifth=push.files[push.runtime.exportHistory().path]
assert(fifth:find("fights5") and fifth:find("hpAfter") and fifth:find("reachedBoss5"))
push.stop()
print("PASS Endless push reaches Stage 7 without early end, counts a single Stage 5 clear")
