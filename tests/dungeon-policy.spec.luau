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
local carrySlot=table.find(team.atk,5)
check(team.sup[carrySlot]==2,"Best attached support goes to strongest carry, not first weak slot")
local boss=P.team(run,defs,opts,true)
check(boss.atk[1]==5 and boss.atk[5]==6,"Boss: Blood Reaper leads at equal border and HP, helper last")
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
for _,stage in ipairs({1,2,3,5}) do
    map.stage=stage
    check(P.path(map)==(if stage<=2 then 'b' else 'a'),"Elite priority at stage "..stage)
end
map.nodes.a.t='rest'
map.nodes.b.t='rest'
map.nodes.elite.t='rest'
check(P.path(map)=='b','Two campfires beat one plus merchant late')
map.nodes.elite.t='elite'
check(P.path(map)=='a','Avoid late elite despite campfire')
defs[1000000921]={name='Team Seven',type='Attack'}
defs[1000000920]={name='State Alchemists',type='Attack'}
defs[1000000923]={name='Witch of Envy',type='Support'}
defs[12]={name='Celeb 17',type='Attack'}
defs[13]={name='Noir',type='Attack'}
defs[14]={name='Scaling',type='Attack',abilityDesc='Every turn, heal 15% max hp and deal 2x damage.'}
check(P.score(card(14),defs,{})>P.score(card(6),defs,{}),'Evaluate sustain and damage on unrated carries')
local cards={card(13),card(12)}
local choice=P.pick({offers={1000000921,6,13}},{deck=cards},defs,{},false)
check(choice.option==1,'Prefer Team Seven over duplicate attacker despite existing helper')
table.insert(cards,card(1000000921))
check(P.team({deck=cards},defs,{},true).atk[1]==1,'Team Seven stays behind carry')
local rated={fateScores=P.fateScores(defs,cfg)}
local fcfg={SLOT_PACKS={'villain','tagteam'}}
local opening=base()
opening.run={deck={},slots={pack='villain'},draft={remaining=5,offers={6,13,12}}}
local slot,target=P.fateSlot(opening.run,rated,fcfg)
check(slot=='pack' and target=='tagteam','Target Tag Team from available pool strengths')
check(P.plan(opening,rated,defs,fcfg,{}).key=='DungeonSlotReroll','Use initial free reroll')
check(P.plan(opening,rated,defs,fcfg,{rerolled=true}).key=='DungeonDraftPick','No second attempt even with stale state')
opening.run.slots.pack='tagteam'
check(not P.fateSlot(opening.run,rated,fcfg),'Keep best available Fate')
local rest=base()
rest.run={stage=3,current='r',nodes={r={t='rest'}},deck=cards}
cards[1].dead=true; cards[2].hp=0.4
local function restPick() return P.plan(rest,{},defs,cfg,{}).args[1] end
check(restPick().option=='revive' and restPick().target==1,'Revive fallen carry')
cards[1].dead=false
check(restPick().option=='heal' and restPick().target==2,'Heal single injured card')
cards[1].hp=0.45
check(restPick().option=='team','Heal multiple wounded cards')
rest.run.pendingReward=true
check(restPick().target==1,'Upgrade living carry before high rated rear helper')
map={reachable={'a','b'},nodes={a={t='normal',edges={'z'}},b={t='mystery',edges={'z'}},z={t='boss'}}}
check(P.path(map)=='b',"Prefer question node over a normal battle")
check(P.shop({coins=100,shop={buys={}},deck={card(1,'Base',0.95)},stage=3},cfg)=='support',"Merchant support first for minor injuries")
check(P.shop({coins=100,shop={buys={support=2}},deck={card(1,'Base',0.1)},stage=3},cfg)=='respite',"Merchant heals injured team")
check(P.shop({coins=100,shop={buys={support=2}},deck={card(1)},stage=2},cfg)=='buff',"Spend surplus on stacking buffs in stage two")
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
check(P.plan(s,opts,defs,cfg,{}).key=='DungeonAckEnd',"Acknowledge without claiming pending Gen")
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
defs[15]={name="Reborn King",type="Attack"}
defs[16]={name="Fire Fist",type="Attack"}
defs[17]={name="Sand Ninja",type="Attack"}
defs[18]={name="Hero of Humanity",type="Attack",abilityDesc="Deal 1.65x damage when facing villain cards."}
rest.run.deck={card(15,"Abyssal"),card(9),card(13,"Base",0.61)}
check(restPick().target==3,"Injured Noir gets first upgrade ahead of Blood Reaper and Abyssal Reborn King")
check(P.team(rest.run,defs,{},true).atk[1]==1,"Battle ranking still accounts for border and HP")
rest.run.deck[3].dead=true
check(restPick().target==2,"Blood Reaper beats upgraded Reborn King when Noir is dead")
rest.run.deck[3]=card(13,"Chronicle")
check(restPick().target==2,"Maxed Noir no longer consumes upgrades")
check(P.pick({offers={16,18,17}},{deck={card(6)}},defs,{},false).option==1,"Choose Fire Fist for burst over Sand Ninja and Hero of Humanity")
local weak=base()
local fallen=card(9,"Chronicle",0)
fallen.dead=true
weak.run={stage=2,lives=4,pendingReward=true,reviveLeft=1,respiteLeft=2,
    deck={card(17),fallen,card(7,"Magmatic",0.75),card(13),card(6),card(6)}}
local function reward() return P.plan(weak,opts,defs,cfg,{}).args[1] end
check(reward().option=='revive' and reward().target==2,'Recover fallen Chronicle carry instead of upgrading reserve')
weak.run.reviveLeft=0
check(reward().option=='upgrade' and reward().target==4,'Exhausted revive falls back to Noir')
fallen.dead=false;fallen.hp=0.68
check(reward().option=='respite' and reward().target==2,'Heal injured lead after elite')
weak.run.respiteLeft=0
check(reward().option=='upgrade' and reward().target==4,'No unavailable heals')
local route={stage=2,coins=100,deck=weak.run.deck,reachable={'e','n'},nodes={
    e={t='elite',edges={'b'}},n={t='normal',edges={'b'}},b={t='boss'}}}
check(P.path(route,defs)=='n','Avoid an extra elite while main carry is injured')
fallen.hp=1
check(P.path(route,defs)=='e','Healthy stage two still farms elite supports')
local losses={nodeLosses={['2:e']=1}}
check(P.path(route,defs,losses)=='n','Change branches after a confirmed loss')
route.reachable={'e'}
check(P.path(route,defs,losses)=='e','Do not stall on a forced encounter')
route.reachable={'e','n'}
route.nodes.n.t='shop'
check(P.path(route,defs)=='e','Healthy team can pursue another elite even with merchant option')
fallen.dead=true;fallen.hp=0
route.shop={buys={}}
check(P.shop(route,cfg)=='respite','Merchant revives before shopping for more supports')
local depleted={stage=2,deck={card(17),card(6,'Base',0.39),fallen}}
check(P.bossLevel(depleted,opts,defs,{})==1,'Two survivors start at minimum difficulty')
fallen.dead=false;fallen.hp=1
check(P.bossLevel(weak.run,opts,defs,{})==4,'Healthy stage two caps boss at four')
check(P.bossLevel(weak.run,opts,defs,{bossCaps={[2]=3}})==3,'Retry cap survives recovery')
weak.run.stage=3
check(P.bossLevel(weak.run,opts,defs,{})==2,'Healthy third stage boss at level two')
weak.run.stage=4;weak.run.lives=2
check(P.bossLevel(weak.run,opts,defs,{})==1,'Late boss with weakened team at level one')
check(P.shop({stage=1,coins=29,shop={buys={support=2}},deck={card(1)}},cfg,defs)=='buff','Stage one buys early buff')
local shop={stage=2,coins=85,shop={buys={}},deck={card(1),card(7),card(9),card(2),card(3),card(6,'Base',0)},supDeck={1,2,3,4,5}}
check(P.shop(shop,cfg,defs)=='buff','Do not buy extra support or heal a fallen reserve')
shop.deck[1].hp=0.4; shop.deck[2].hp=0.35
check(P.shop(shop,cfg,defs)=='respite','Recover two badly hurt core cards before buffs')
defs[19]={name='Desert Warlord',type='Attack'}
defs[20]={name='Fairy Queen',type='Attack'}
defs[21]={name='Partner Killer',type='Attack'}
local trio={deck={card(19),card(13),card(8),card(1),card(20),card(6)}}
local lineup=P.team(trio,defs,{},true)
check(lineup.atk[5]==5 and table.find(lineup.atk,1) and table.find(lineup.atk,3),'Keep three backline skills with Fairy Queen last')
trio.deck[3]=card(21)
lineup=P.team(trio,defs,{},true)
check(lineup.atk[1]==2 and lineup.atk[2]==3 and lineup.atk[5]==5,'Partner Killer immediately follows Noir')
local previous={atk={2,1,0,0,0},sup={["1"]=1,["2"]=2}}
local protect={stage=2,deckCap=3,deck={card(6),card(13),card(17)},team=previous,
    supDeck={card(5),card(4)},supDeckCap=2,draft={remaining=3,offers={1}}}
check(P.pick(protect.draft,protect,defs,{},false).replaceIdx==3,"Full deck only replaces bench cards")
protect.team={}
check(P.pick(protect.draft,protect,defs,{},false,previous).replaceIdx==3,"Boss reset still protects earlier attackers")
check(P.pick(protect.draft,protect,defs,{},false).option==0,"Skip when boss reset hides old formation on reload")
check(P.pick({offers={4}},protect,defs,{},true,previous).option==0,"Never replace attached supports")
local paired=P.team(protect,defs,{},true,previous)
check(paired.sup[table.find(paired.atk,2)] == 2 and paired.sup[table.find(paired.atk,1)] == 1,"Witch moves to Noir after a stage reset")
local late=base()
late.run={stage=3,deck={card(13,'Chronicle',0.27),card(7,'Gold'),card(17),card(6),card(8),fallen},
    supDeck={card(4),card(5)},pendingReward=true,reviveLeft=1,respiteLeft=1}
fallen.dead=true;fallen.hp=0;fallen.border='Gold'
local opt={endAt=4,protect=true}
local rescue=P.plan(late,opt,defs,cfg,{}).args[1]
check(rescue.option=='respite' and rescue.target==1,'Heal critical Noir before reviving a reserve with five alive')
late.run.respiteLeft=0
check(P.plan(late,opt,defs,cfg,{}).args[1].option=='revive','Never spend exhausted respite')
late.run.respiteLeft=1; late.run.deck[4].dead=true
check(P.plan(late,opt,defs,cfg,{}).args[1].option=='revive','Recover missing fifth slot first')
late.run.deck[4].dead=false; late.run.deck[1].hp=0.8; late.run.pendingReward=nil
late.run.team={atk={1,2,3,4,5},sup={[1]=2,[3]=1}}
late.run.nodes={e={t='elite',edges={'b'}},b={t='boss'}};late.run.reachable={'e'}
local first=P.team(late.run,defs,opt,true)
check(first.atk[1]==1 and first.sup[1]==1,'Witch protects the carry before the first loss')
late.run.team=first
local retry={lossStage=3,lossStreak=1}
local change=P.plan(late,opt,defs,cfg,retry)
check(change.key=='DungeonSetTeam','Rebuild after losing on forced elite')
local changed=change.args[1]
check(changed.atk[2]==1 and changed.sup[2]==1 and changed.sup[table.find(changed.atk,3)]==2,'Move shield to carry without losing other support')
late.run.team=changed
check(P.plan(late,opt,defs,cfg,retry).key=='DungeonNodeSelect','Stable retry team can enter combat')
retry.lossStreak=2
check(P.plan(late,opt,defs,cfg,retry).args[1].atk[1]==1,'Second retry changes opener again')
local normal=P.team(late.run,defs,opt,false)
check(normal.atk[4]==1,'Keep the normal opening until a confirmed loss')
check(P.team(late.run,defs,opt,false,nil,1).atk[1]==1,'Switch normal opener after a loss')
late.run.deck[1].hp=0.27
local low1=P.team(late.run,defs,opt,false,nil,1)
local low2=P.team(late.run,defs,opt,false,nil,2)
check(low1.atk[1]~=low2.atk[1] and low1.atk[1]~=1 and low2.atk[1]~=1,'Rotate healthy openers ahead of critical Noir')
route.stage=3; route.nodes.n.t='normal'
check(P.path(route,defs,{nodeLosses={['3:n']=1}})=='n','A late normal loss does not force an elite detour')
route.reachable={'n','e'}
check(P.path(route,defs,{nodeLosses={['3:n']=1}})=='n','Avoid elite independent of branch order')
local stock={stage=3,coins=230,supDeck={card(4),card(5)},reachable={'q','m'},nodes={
    q={t='mystery',edges={'n'}},m={t='shop',edges={'n'}},n={t='normal',edges={'b'}},b={t='boss'}}}
check(P.path(stock)=='m','Stock up before a fight with two supports and spare coins')
stock.coins=19
check(P.path(stock)=='q','No merchant detour without funds')
stock.coins=230;stock.nodes.q.t='rest'
check(P.path(stock)=='q','Late recovery precedes merchant')
stock.nodes.q.t='mystery';stock.nodes.m.edges={'e'};stock.nodes.e={t='elite',edges={'b'}}
check(P.path(stock)=='q','A merchant cannot justify an extra late elite')
defs[22]={name='Spirit Fox',type='Support'}
local fox={stage=3,deck={card(9,'Chronicle',0.61),card(7,'Abyssal',0.50),card(6)},
    supDeck={card(22),card(5)},team={atk={1,2,3,0,0},sup={1,2}}}
local before=P.team(fox,defs,{},true)
check(not table.find(before.sup,1) and before.sup[table.find(before.atk,2)]==2,'Remove attached Spirit Fox and retain Magic Library')
local after=P.team(fox,defs,{},true,nil,1)
for _,idx in pairs(after.sup) do check(idx~=1,'Never attach Spirit Fox on retries') end
fox.team=after
check(P.sameTeam(after,P.team(fox,defs,{},true,nil,1)),'Retry attachments stay stable')
local spare={stage=3,coins=41,deck={card(1)},shop={buys={support=2}},current='m',
    nodes={m={t='shop',edges={'n'}},n={t='normal',edges={'s'}},s={t='shop',edges={'b'}},b={t='boss'}}}
check(P.shop(spare,cfg,defs)=='buff','41 coins afford a buff and a later heal')
spare.coins=21
check(P.shop(spare,cfg,defs)==nil,'Reserve 20 coins for the next merchant')
spare.current='s'
check(P.shop(spare,cfg,defs)=='buff','Final merchant releases the reserve')
spare.coins=35;spare.deck[1].hp=0.38
check(P.shop(spare,cfg,defs)=='respite','Reserve covers the injured boss opener')
local hand={offers={6}}
local emergency={stage=3,deckCap=6,deck={card(1),card(7),card(13),card(8),card(9,'Base',0),card(15,'Base',0)},
    team={atk={1,2,3,4,0}},pendingHand=hand}
check(P.pick(hand,emergency,defs,{},false,{atk={5}}).replaceIdx==6,'Fill fifth slot from dead reserve while keeping previous team')
emergency.draft={remaining=1}
check(P.pick(hand,emergency,defs,{},false).option==0,'No emergency downgrade on stage transition')
emergency.draft=nil; emergency.deck[6].border='Gold'
check(P.pick(hand,emergency,defs,{},false,{atk={5}}).option==0,'Protect upgraded and equipped casualties')
local h={seen={},recent={},battles=0}
check(P.recordBattleResult(h,{key='one'},false),"Record confirmed loss")
check(not P.recordBattleResult(h,{key='one'},false) and h.battles==1,"Do not double-count same result")
for i=1,70 do P.recordBattleResult(h,{key=tostring(i)},true) end
check(#h.recent==50,"Bound battle history")
P.recordBattleResult(h,{key='endless',version='test',endless=true,stage=3,stageAfter=4},true)
check(h.recent[50].endless and h.recent[50].version=='test' and h.recent[50].stageAfter==4,'Keep mode, version and actual stage transition')
local cautious={stage=2,lives=2,deck={card(13),card(9),card(1),card(6),card(7)},
    reachable={'n','e'},nodes={n={t='normal',edges={'b'}},e={t='elite',edges={'b'}},b={t='boss'}}}
check(P.path(cautious,defs,{nodeLosses={['2:n']=1}})=='n','A weak team avoids elites even after a normal loss')
cautious.lives=3
check(P.path(cautious,defs)=='e','Farm elite with a healthy team')
cautious.deck[4].hp=0.55
check(P.path(cautious,defs)=='n','One fragile attacker can disqualify an elite')
cautious.stage=3;cautious.coins=40;cautious.supDeck=table.create(5,card(4))
cautious.nodes.e={t='shop',edges={'n'}}
check(P.path(cautious,defs)=='e','Seek funded mid-stage shops even at full support capacity')
cautious.nodes.r={t='rest',edges={'n'}}
cautious.reachable={'r','e'}
check(P.path(cautious,defs)=='r','Campfire beats an isolated shop')
cautious.deck[1]=card(13,'Chronicle',0.79)
cautious.pendingReward=true;cautious.respiteLeft=1;cautious.reviveLeft=1
local protect=P.plan({ready=true,enabled=true,run=cautious},opt,defs,cfg,{})
check(protect.args[1].option=='respite' and protect.args[1].target==1,'Protect Noir before critical HP')
for _,name in ipairs({'Apprentice Mage','Sung Sung Sung Jin Woo','Another scout'}) do
    local scout={name=name,id=87654,hp=1,abilityDesc='On entry, move to the end of the deck and negate off-field damage to any ally.'}
    local squad={stage=3,deck={card(13,'Chronicle'),card(9),card(7),card(1),card(3),scout},supDeck={card(4)}}
    for _,boss in ipairs({true,false}) do
        local team=P.team(squad,defs,opts,boss,nil,1)
        check(team.atk[1]==6 and table.find(team.atk,1)~=nil,'Entry retreat leads without dropping carry')
    end
end
local hamon={id=98765,name="Hamon Practitioners",hp=1,abilityDesc="Upon first fatal hit, run to the end of the deck. After every ally turn, this card heals itself."}
local squad={stage=3,deck={card(13,"Chronicle"),card(1),card(3),card(9),card(7),hamon}}
for _,boss in ipairs({false,true}) do
    for attempt=0,2 do
        check(P.team(squad,defs,opts,boss,nil,attempt).atk[1]==6,"Hamon leads on first attempt and retries")
    end
end
squad.supDeck={card(5,"Chronicle"),card(4)}
squad.team={atk={6,1},sup={2,1}}
local opening=P.team(squad,defs,opts,false)
check(opening.atk[1]==6 and opening.sup[table.find(opening.atk,1)]==2,"Witch follows Noir, not the retreat opener")
check(P.sameTeam(opening,P.team(squad,defs,opts,false,opening)),"Witch assignment stays stable")
local one={deck={card(13)},supDeck=squad.supDeck}
check(P.team(one,defs,opts,true).sup[1]==2,"Witch outranks a higher-border support")
check(P.pick({offers={5,4},borders={"Chronicle","Base"}},{supDeck={}},defs,opts,true).option==2,"Draft first Witch")
hamon.dead=true
check(not table.find(P.team(squad,defs,opts,true).atk,6),"Never field dead Hamon")
defs[991]={name="Shining One",type="Attack"}
local pair=base()
pair.run={stage=2,pendingReward=true,deck={card(13,"Chronicle"),card(991,"Magmatic"),card(16),card(3),card(8)}}
check(P.plan(pair,{},defs,cfg,{}).args[1].target==2,"Finish second carry before newly drafted Fire Fist")
pair.run.deck[2].dead=true
pair.run.reviveLeft=1
check(P.plan(pair,{},defs,cfg,{}).args[1].option=="revive","Rescue a short lineup first")
check(P.pick({offers={1,20}},{deck={card(13),card(9),card(3)}},defs,{},false).option==2,"Two carries favor a second distinct helper")
defs[992]={name="Cosmic Entity",type="Attack"}
local cosmic=base()
cosmic.run={stage=1,pendingReward=true,deck={card(13),card(992),card(1)},supDeck={card(4)}}
check(P.pick({offers={3,992,13}},{deck={card(1)}},defs,{},false).option==2,"Take first Cosmic over rear helper")
check(P.pick({offers={3,992}},{deck={card(992)}},defs,{},false).option==1,"No forced duplicate Cosmic")
check(P.plan(cosmic,{},defs,cfg,{}).args[1].target==2,"Cosmic before Noir")
local lead=P.team(cosmic.run,defs,{},true)
check(lead.atk[1]==2 and lead.sup[1]==1,"Equal border and HP: Witch on Cosmic")
cosmic.run.deck[2].border="Chronicle"
check(P.plan(cosmic,{},defs,cfg,{}).args[1].target==1,"Noir after Cosmic")
table.insert(cosmic.run.deck,card(992))
check(P.plan(cosmic,{},defs,cfg,{}).args[1].target==1,"Noir before a second Cosmic")
defs[993]={name="Trickster",type="Attack"}
defs[994]={name="Spy Couple",type="Attack"}
defs[995]={name="Stellar Idol",type="Attack"}
defs[996]={name="Divine General",type="Attack"}
defs[997]={name="Omni King",type="Attack"}
local manual=base()
local function manualReward(deck,stage,lives,revives)
    manual.run={stage=stage,lives=lives or 3,reviveLeft=revives or 3,respiteLeft=3,pendingReward=true,deck=deck}
    return P.plan(manual,{},defs,cfg,{}).args[1]
end
local function upgrade(deck,stage,index)
    local v=manualReward(deck,stage)
    return v.option=="upgrade" and v.target==index
end
check(P.pick({offers={996,9,3}},{deck={card(6)}},defs,{},false).option==2,"Draft Blood Reaper over Divine General or a helper with only filler")
check(P.pick({offers={996,3,7}},{deck={}},defs,{},false).option==3,"Open with Golden Girl")
check(P.pick({offers={996,993,7}},{deck={card(9)}},defs,{},false).option==2,"Draft a complementary Trickster after Blood Reaper")
check(upgrade({card(996,"Abyssal"),card(16)},1,2),"Prior border alone cannot make Divine General the carry")
check(upgrade({card(994),card(7),card(991)},1,2),"Golden Girl before Spy Couple")
check(upgrade({card(7,"Chronicle"),card(994,"Gold"),card(16)},2,3),"Switch from Gold Spy Couple to Fire Fist")
check(upgrade({card(7,"Chronicle"),card(994,"Magmatic"),card(16,"Chronicle"),card(991)},3,2),"Finish Spy Couple third")
check(upgrade({card(9,"Chronicle"),card(995,"Gold"),card(993),card(7)},2,3),"Build Trickster before Gold Stellar Idol")
check(upgrade({card(9,"Chronicle"),card(995,"Magmatic"),card(993,"Chronicle"),card(7)},3,2),"Complete Stellar Idol before starting Golden Girl")
check(upgrade({card(997,"Chronicle"),card(991,"Abyssal"),card(16)},2,2),"Finish Shining One before starting Fire Fist")
local recovering={card(9,"Chronicle",0),card(993,"Mystic"),card(6),card(3),card(6),card(6)}
recovering[1].dead=true
check(upgrade(recovering,2,2),"Healthy second carry with recovery to spare")
check(manualReward(recovering,2,1).option=="revive","Protect the last life")
check(manualReward(recovering,2,3,1).option=="revive","Keep emergency revival priority")
local third={card(9,"Chronicle"),card(993,"Chronicle"),card(995,"Abyssal",0),card(6),card(7),card(3)}
third[3].dead=true
check(upgrade(third,3,3),"Finish the third border behind two healthy Chronicle carries")
third[1].hp=0.5
check(manualReward(third,3).option=="respite","Heal wounded lead first")
local harmful={1000000137,1000000341,1000000089,1000000266,1000000083,1000000908,1000000060}
for _,id in ipairs(harmful) do
    local support=id==1000000908 or id==1000000060
    local v=P.pick({offers={id,if support then 5 else 6}},{deck={},supDeck={}},defs,{},support)
    check(v.option==2,"Exclude harmful card "..id.." without changing option indices")
end
defs[1000000300]={name="Quincy King",type="Attack"}
check(P.pick({offers={1000000137,1000000300}},{deck={}},defs,{},false).option==2,"Quincy King remains draftable")
defs[998]={name="Vampire Woman",type="Attack"}
local clean={deck={card(998,"Chronicle"),card(1000000300),card(1000000089),card(1000000306)},
    supDeck={card(1000000060),card(22),card(4)},team={atk={1,2,3,4,0},sup={1,2,3}}}
local filtered=P.team(clean,defs,{},true,clean.team)
check(table.find(filtered.atk,2) and table.find(filtered.atk,4) and filtered.atk[3]==0,"Keep Quincy King and self-only HP costs, omit old harmful attackers")
for _,idx in pairs(filtered.sup) do check(idx==3,"Do not retain HP-cost supports from a saved team") end
check(upgrade({card(998,"Mystic"),card(1000000300)},1,2),"Quincy King is eligible for upgrades")
local unsafe={offers={1000000137,1000000089,1000000083}}
check(P.pick(unsafe,{deck={},pendingHand=unsafe},defs,{},false).option==0,"Skip harmful optional hand")
check(P.pick(unsafe,{deck={},draft=unsafe},defs,{},false)==nil,"Wait for manual choice in forced draft")
local rejected=card(998,"Chronicle",0)
rejected.dead=true
check(upgrade({rejected,card(9)},2,2),"No targeted revival for excluded cards")
print('PASS: '..passed..' dungeon policy checks')
