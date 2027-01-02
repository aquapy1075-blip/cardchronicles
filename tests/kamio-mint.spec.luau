-- Exercise the native UI with a minimal Roblox property and event model.
local function signal()
    return {Connect=function(self,fn) self.fire=fn return {Disconnect=function() self.fire=nil end} end}
end
local function point(x,y) return {X=x,Y=y} end
local function udim(x,y,w,h) return {X={Scale=x,Offset=y},Y={Scale=w,Offset=h}} end
local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),GetFocusedTextBox=function() return nil end}
local function instance(kind)
    local o={kind=kind,AbsoluteSize=point(360,720),Visible=true,children={},signals={}}
    for _,name in ipairs({"Activated","InputBegan","FocusLost"}) do o[name]=signal() end
    function o:GetPropertyChangedSignal(k)
        self.signals[k]=self.signals[k] or signal()
        return self.signals[k]
    end
    function o:Destroy() self.Parent=nil end
    function o:FindFirstChild(name)
        for _,c in ipairs(self.children) do if c.Name==name and c.Parent then return c end end
    end
    return setmetatable(o,{__newindex=function(t,k,v)
        if k=="Parent" and v then table.insert(v.children,t) end
        rawset(t,k,v)
    end})
end
local function find(obj,key)
    if obj.Text==key then return obj end
    for _,c in ipairs(obj.children) do
        if c.Parent then
            local result=find(c,key)
            if result then return result end
        end
    end
end
local uiFactory=require("../kamio-mint")
local env=getfenv(uiFactory)
env.Instance={new=instance}
env.game={GetService=function() return input end}
env.Color3={fromRGB=function() return {Lerp=function() return {} end} end}
env.UDim2={fromOffset=function(x,y) return udim(0,x,0,y) end,fromScale=function(x,y) return udim(x,0,y,0) end,new=udim}
env.Vector2={new=point}
env.UDim={new=point}
env.Enum=setmetatable({},{__index=function() return setmetatable({},{__index=function(_,key) return key end}) end})
local guiParent=instance("PlayerGui")
local ui,w=uiFactory({WaitForChild=function() return guiParent end},"1.20")
for i=1,10 do w:AddTab({Title="Page "..i}) end
local root=w.Root
local gui=root.Parent
w:SelectTab(1)
local menu=find(root,"☰")
assert(menu.Visible and not w.pages[1].link.Parent.Parent.Visible)
menu.Activated.fire()
assert(w.pages[1].link.Parent.Parent.Visible)
w.startupMessage="Loading is slow at Weather."
w:SelectTab(9)
assert(w.pages[9].empty.Visible and w.pages[9].empty.Text==w.startupMessage)
for i,page in ipairs(w.pages) do page:AddParagraph({Title="Row "..i}) end
assert(not w.pages[9].empty.Visible and w.pages[9].rows[1].frame.Visible)
for i,page in ipairs(w.pages) do
    menu.Activated.fire()
    page.link.Activated.fire()
    for j,p in ipairs(w.pages) do
        assert(p.frame==w.pages[1].frame and p.frame.Visible)
        assert(p.rows[1].frame.Visible==(i==j))
    end
end
w:SelectTab(1)
for _,size in ipairs({point(320,568),point(740,320),point(1280,720)}) do
    gui.AbsoluteSize=size
    gui.signals.AbsoluteSize.fire()
    assert(root.Size.X.Offset<size.X and root.Size.Y.Offset<size.Y)
end
assert(not menu.Visible and w.pages[1].link.Parent.Parent.Visible)
local tab=w.pages[1]:AddSection("Boss")
local toggle=tab:AddToggle("CCMultiEnabled",{Title="Auto Boss",Default=false})
local enabled
toggle:OnChanged(function(v) enabled=v end)
assert(enabled==false)
find(toggle.frame,"").Activated.fire()
assert(enabled and ui.Options.CCMultiEnabled.Value==true)
local multi=tab:AddDropdown("Weather",{Title="Weather",Multi=true,Values={"Rain","Snow"},Default={"Snow"}})
assert(multi.Value.Snow)
find(multi.frame,"  ▾   Snow").Activated.fire()
find(multi.frame,"      Rain").Activated.fire()
assert(multi.Value.Rain and multi.Value.Snow)
multi:SetValues({"Snow","Rain"})
assert(multi.Value.Rain and multi.Value.Snow)
local drop=tab:AddDropdown("Border",{Title="Border",Values={"Base","Gold"},Default=1})
assert(drop.Value=="Base")
drop:SetValue("Gold")
assert(drop.Value=="Gold")
local slider=tab:AddSlider("Level",{Title="Level",Default=4,Min=1,Max=4})
slider:SetValue("2")
assert(slider.Value==2)
tab:AddInput("URL",{Title="URL"}):SetValue("test")
tab:AddKeybind("Key",{Title="Key",Mode="Toggle",Default="RightControl"}):SetValue("A","Toggle")
tab:AddParagraph({Title="Test"}):SetDesc("Ready")
local picker=w:AddTab({Title="Boss / Border"})
local rows={{folder="Whitebeard",name="Strongest Man"},{folder="Geto",name="Teenage Sorcerer"},
    {folder="Event_elf",elf="elf",name="Elf"},{folder="Mini_Whitebeard_Phoenix",mini="Whitebeard",name="The Phoenix"}}
local opts={}
local setup=require("../boss-picker")
setup(picker,w,rows,{"Base","Gold","Chronicle"},opts)
w:SelectTab(11)
local function press(title)
    find(find(root,title).Parent,"›").Activated.fire()
end
local function bulk(value)
    local frame=find(root,"Set border for all shown").Parent.Parent
    find(frame,"  ▾   Select...").Activated.fire()
    find(frame,"      "..value).Activated.fire()
end
ui.Options.CCBossMapFilter:SetValue("Marineford")
press("Select all")
assert(rows[1].selected and rows[4].selected and not rows[2].selected and not rows[3].selected)
bulk("Chronicle")
assert(rows[1].border=="Chronicle" and rows[4].border=="Chronicle" and rows[2].border=="Base")
ui.Options.CCBossTypeFilter:SetValue("Mini Boss")
w:SelectTab(1)
w:SelectTab(11)
assert(not opts.Whitebeard.toggle.frame.Visible and opts.Mini_Whitebeard_Phoenix.dropdown.frame.Visible)
press("Deselect all")
bulk("Gold")
assert(rows[1].selected and not rows[4].selected and rows[1].border=="Chronicle" and rows[4].border=="Gold")
ui.Options.CCBossMapFilter:SetValue("All Maps")
ui.Options.CCBossTypeFilter:SetValue("All Types")
press("Select all")
bulk("Chronicle")
assert(rows[2].selected and rows[2].border=="Chronicle" and not rows[3].border)
picker.filterRows("phoenix")
press("Deselect all")
assert(rows[1].selected and rows[2].selected and not rows[4].selected)
print("PASS boss map, type, search, selection, bulk border and tab switching")
local clicked=false
tab:AddButton({Title="Go",Callback=function() clicked=true end})
w:Dialog({Title="Confirm",Content="Are you sure?",Buttons={{Title="Yes",Callback=function() clicked=true end}}})
find(root,"Yes").Activated.fire()
assert(clicked and not w.modal)
ui:SetTheme("Aqua")
ui:SetTheme("Light")
w:Minimize()
assert(not root.Visible)
w:Minimize()
assert(root.Visible)
ui:Destroy()
assert(ui.Unloaded and not gui.Parent and not input.InputChanged.fire)
print("PASS Kamio Mint navigation, responsive layout, controls, dialogs and cleanup")
