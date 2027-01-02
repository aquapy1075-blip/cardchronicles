local T = require("../config-transfer")
local manager = {Options={},Ignore={},Parser={}}
local function add(id,kind,value,values,multi)
    manager.Options[id]={Type=kind,Value=value,Values=values,Multi=multi,Mode="Toggle"}
    manager.Parser[kind]={Save=function(key,option)
        local item={idx=key,type=kind}
        if kind=="Input" then item.text=option.Value
        elseif kind=="Keybind" then item.key=option.Value; item.mode=option.Mode
        else item.value=option.Value end
        return item
    end}
end
add("CCAutoTournament","Toggle",true)
add("CCMultiEnabled","Toggle",true)
add("CCAutoEventBoss","Toggle",false)
add("CCAutoGiftPickup","Toggle",true)
add("CCGiftTypes","Dropdown",{Gold=true,Starlight=true},{"Paper","Gold","Starlight"},true)
add("CCWeatherWebhookURL","Input","private")
add("CCWeatherWebhook","Toggle",true)
add("CCWeatherSort","Dropdown","Luck",{"Luck","Rarity"},false)
add("CCExpeditionWeathers","Dropdown",{Manga=true},{"Manga","Novel"},true)
add("CCWeatherNotifyTypes","Dropdown",{},{"Manga","Novel"},true)
add("CCDungeonBossLevel","Slider","4")
add("CCDungeonEndOnStage","Input","4")
add("CCPotentialCard","Dropdown","hidden")
add("MenuKeybind","Keybind","RightControl")
add("TransferJSON","Input","secret")
local data=T.export(manager)
assert(#data.objects==11)
local list,summary=T.prepare(data,manager)
assert(#list==11 and summary:find("Auto Boss: ON",1,true) and summary:find("Event Boss: OFF",1,true))
assert(summary:find("Tournament: ON",1,true))
assert(summary:find("Gift pickup: ON",1,true))
for _,v in ipairs(list) do
    if v.idx=="CCGiftTypes" then assert(v.value.Gold and v.value.Starlight and not v.value.Paper) end
    assert(not v.idx:find("Webhook") and not v.idx:find("Potential") and v.idx~="TransferJSON")
end
table.insert(data.objects,{idx="CCWeatherWebhookURL",type="Input",text="override"})
table.insert(data.objects,{idx="CCWeatherWebhook",type="Toggle",value=false})
table.insert(data.objects,{idx="CCAutoKrampus",type="Toggle",value=true})
table.insert(data.objects,{idx="CCBoss_Event_mare",type="Toggle",value=true})
assert(#T.prepare(data,manager)==11)
local function reject(item) assert(not pcall(T.prepare,{objects={item}},manager)) end
reject({idx="CCMultiEnabled",type="Toggle",value="true"})
reject({idx="CCWeatherSort",type="Dropdown",value="missing"})
reject({idx="CCWeatherNotifyTypes",type="Dropdown",value={invalid=true}})
reject({idx="CCDungeonEndOnStage",type="Input",text="invalid"})
reject({idx="CCWeatherWebhookURL",type="Input",text="override"})
table.insert(data.objects,data.objects[1])
assert(not pcall(T.prepare,data,manager))
local saves,restored={},false
function manager:Save(name)
    table.insert(saves,name)
    return true
end
function manager:Load(name) assert(name=="__before_import"); restored=true;return true end
function manager:ApplyObjects(items) return items==list end
T.apply(manager,list)
assert(saves[1]=="__before_import" and saves[2]=="__autosave" and not restored)
assert(not pcall(T.apply,manager,{}))
assert(restored)
add("CCInfiniteAutoRoll","Toggle",true)
add("CCInfiniteRollMax","Input","25")
add("CCInfiniteRollWeathers","Dropdown",{Novel=true},{"Manga","Novel"},true)
local transferred,notice=T.prepare(T.export(manager),manager)
assert(#transferred==14 and notice:find("Weather potions: ON | Max per run: 25",1,true))
print("PASS: portable settings, privacy exclusions, invalid imports, backup and rollback")
