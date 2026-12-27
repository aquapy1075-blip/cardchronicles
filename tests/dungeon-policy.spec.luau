local P = require("../dungeon-policy")
local passed = 0
local function check(ok, note) assert(ok, note); passed += 1 end
local defs = {
    [1] = {id=1,name="Chimera King",type="Attack"},
    [2] = {id=2,name="The Struggler",type="Attack"},
    [3] = {id=3,name="Kessoku Guitarists",type="Attack"},
    [4] = {id=4,name="Witch of Envy",type="Support"},
    [5] = {id=5,name="Magic Library",type="Support"},
    [6] = {id=6,name="Basic",type="Attack"},
    [7] = {id=7,name="Golden Girl",type="Attack"},
    [8] = {id=8,name="Guardian Of Secrets",type="Attack"},
    [9] = {id=9,name="Blood Reaper",type="Attack"},
    [10] = {id=10,name="Cinderella Gray",type="Attack"},
}
local cfg = {BORDER_ORDER={1,2,3,4,5,6},STAGES=3,BUFF_BUY_CAP=8,
    SHOP_ITEMS={support={cost=25},respite={cost=20},buff={cost=20}}}
local opts = {protect=true,dungeon="test",bossLevel=5,rearSlots=1,endAt=3,fates={
    feature={bosses=true},pack={tagteam=true},weather={Resurrected=true}}}
local function card(id, border, hp) return {id=id,border=border or "Base",hp=hp or 1,up=0} end
local function copy(t) local n={} for k,v in pairs(t) do n[k]=if type(v)=="table" then copy(v) else v end return n end
local function base()
    return {enabled=true,ready=true,attempts=2,endlessNext=false,dungeonKey="test",
        dungeons={{key="test",displayName="Test",unlocked=true}}}
end
local s=base()
check(P.plan(s,opts,defs,cfg,{})==nil,"Protect remaining daily attempts")
s.attempts=0; s.endlessNext=true
check(P.plan(s,opts,defs,cfg,{}).key=="DungeonEnter","Enter verified Endless")
s.attempts=nil
check(P.plan(s,opts,defs,cfg,{})==nil,"Unknown attempts cannot enter")
s=base(); local daily=copy(opts); daily.protect=false
check(P.plan(s,daily,defs,cfg,{}).key=="DungeonEnter","Explicit daily opt-in")
s.run={deck={},draft={remaining=5,offerId="a",offers={6,1,3}},slots={feature="raid",pack="villain",weather="Novel"}}
check(P.plan(s,opts,defs,cfg,{}).args[1]=="feature","Fate priority: Feature first")
s.run.slots.feature="bosses"
check(P.plan(s,opts,defs,cfg,{}).args[1]=="pack","Fate priority: Pack second")
s.run.slots.pack="tagteam"
check(P.plan(s,opts,defs,cfg,{}).args[1]=="weather","Fate priority: Weather third")
s.run.slotRerollUsed=true
check(P.plan(s,opts,defs,cfg,{}).key=="DungeonDraftPick","Only one free Fate reroll")
check(P.plan(s,opts,defs,cfg,{}).args[1].option==2,"Ability priority beats basic card")
local run={deck={card(6),card(1),card(2),card(7),card(9),card(3)},supDeck={card(5),card(4)},team={}}
local team=P.team(run,defs,opts,false)
check(team.atk[5]==6,"Reserve rear helper in final slot even with five attackers available")
check(team.atk[1]==3 or team.atk[1]==2,"Special normal-fight openers go first")
local carrySlot=table.find(team.atk,2)
check(team.sup[carrySlot]==2,"Best attached support goes to strongest carry, not first weak slot")
local boss=P.team(run,defs,opts,true)
check(boss.atk[1]==2 and boss.atk[5]==6,"Boss: carry first, helper last")
run.deck[2].dead=true
check(not table.find(P.team(run,defs,opts,true).atk,2),"Dead cards never equipped")
local stringSup = {} for slot, idx in pairs(team.sup) do stringSup[tostring(slot)] = idx end
check(P.sameTeam(team,{atk=team.atk,sup=stringSup}),"Team support key normalization")
local noRear={deck={card(6),card(1),card(2),card(7),card(9)},supDeck={}}
local filled=P.team(noRear,defs,opts,false)
check(filled.atk[5]~=0,"Fill all five slots when no helper is offered")
local allRear={deck={card(3),card(8),card(10)},supDeck={}}
check(P.team(allRear,defs,opts,false).atk[1]~=0,"All-helper draft remains playable")
local full={deckCap=2,deck={card(6),card(3)},supDeck={}}
local pick=P.pick({offerId='x',offers={1}},full,defs,opts,false)
check(pick.replaceIdx==1,"Replace weakest unbordered combat card")
defs[11]={id=11,name='Other Helper',type='Attack',abilityDesc='Before every ally turn, buff the ally.'}
check(P.pick({offerId='helper',offers={1,11}},{deck={card(1)}},defs,opts,false).option==2,
    'Missing rear-helper role takes priority over another high-rated carry')
check(P.pick({offerId='carry',offers={3,6}},{deck={card(3)}},defs,opts,false).option==2,
    'All-helper opening draft prioritizes adding an actual carry')
full.deck[1].border="Gold"; full.deck[1].up=1
check(P.pick({offerId='x',offers={1}},full,defs,opts,false).option==0,"Preserve bordered cards and helpers")
full.deck={card(1),card(6)}
check(P.pick({offerId='x',offers={6}},full,defs,opts,false).option==0,"Skip weaker or equal replacement")
local map={reachable={'a','b'},nodes={
    a={t='mystery',edges={'x'}},x={t='shop',edges={'boss'}},
    b={t='normal',edges={'elite'}},elite={t='elite',edges={'boss'}},boss={t='boss'}}}
check(P.path(map)=='a',"Prefer merchant immediately before boss and fewer elites")
map={reachable={'a','b'},nodes={a={t='normal',edges={'z'}},b={t='mystery',edges={'z'}},z={t='boss'}}}
check(P.path(map)=='b',"Prefer question node over a normal battle")
check(P.shop({coins=100,shop={buys={}},deck={card(1,'Base',0.1)},stage=3},cfg)=='support',"Merchant support first")
check(P.shop({coins=100,shop={buys={support=2}},deck={card(1,'Base',0.1)},stage=3},cfg)=='respite',"Merchant heals injured team")
check(P.shop({coins=100,shop={buys={support=2}},deck={card(1)},stage=2},cfg)==nil,"No buffs before last stage")
check(P.shop({coins=100,shop={buys={support=2}},deck={card(1)},stage=3},cfg)=='buff',"Last-stage leftover coins buy buffs")
s=base(); s.run={stage=2,deck={card(1)},supDeck={},nodes={},reachable={},bossResults={{}}}
local early=copy(opts); early.endAt=2
check(P.plan(s,early,defs,cfg,{}).key=='DungeonAbandon',"End when entering chosen stage")
s.run.stage=1; s.run.bossResults={}
check(P.plan(s,early,defs,cfg,{})==nil,"Do not end before chosen stage")
s.run.stage=2; s.run.pendingReward=true
check(P.plan(s,early,defs,cfg,{}).key=='DungeonAbandon',"End immediately at stage threshold")
s.run.stage=4;s.run.endless=true;s.run.draft={remaining=3,offerId='stage4',offers={1,3,6}}
early.endAt=4
check(P.plan(s,early,defs,cfg,{}).key=='DungeonAbandon',"Endless: stage 4 ends before its drafts or boss")
s.run.stage=5;early.endAt=5
check(P.plan(s,early,defs,cfg,{}).key=='DungeonAbandon',"Endless supports end on stage 5")
s.run.stage=8;early.endAt=8
check(P.plan(s,early,defs,cfg,{}).key=='DungeonAbandon',"Endless supports stages beyond 5")
s.run.stage=2;s.run.draft=nil;early.endAt=2
s.run.pendingReward=nil;s.run.inFight=true
check(P.plan(s,early,defs,cfg,{})==nil,"Never end during battle")
s.run.inFight=nil;s.run.concluded=true;s.pendingGen=10
check(P.plan(s,opts,defs,cfg,{}).key=='DungeonClaimGen',"Claim earned generation before acknowledgement")
s.pendingGen=0
check(P.plan(s,opts,defs,cfg,{}).key=='DungeonAckEnd',"Acknowledge completed run")
s.run={current='m',reachable={},nodes={m={t='mystery',outcome='fortuna'}},slots={feature='raid'}}
check(P.plan(s,opts,defs,cfg,{}).args[1].slot=='feature',"Fortuna rerolls non-preferred Fate")
s.run.nodes.m.outcome='pandora'
check(P.plan(s,opts,defs,cfg,{}).args[1].action=='skip',"Pandora preserves selected deck")
s.run={stage=1,lives=2,deck={card(1),card(3)},supDeck={},reachable={'boss'},nodes={boss={t='boss'}}}
local a=P.plan(s,opts,defs,cfg,{bossCaps={[1]=4}})
check(a.key=='DungeonSetTeam',"Rebuild team before boss")
s.run.team=a.args[1]
check(P.plan(s,opts,defs,cfg,{bossCaps={[1]=4}}).args[1].difficulty==4,"Retry boss at lower learned cap")
local h={seen={},recent={},battles=0}
check(P.recordBattleResult(h,{key='one'},false),"Record confirmed loss")
check(not P.recordBattleResult(h,{key='one'},false) and h.battles==1,"Do not double-count same result")
for i=1,70 do P.recordBattleResult(h,{key=tostring(i)},true) end
check(#h.recent==50,"Bound battle history")
print('PASS: '..passed..' dungeon policy checks')
