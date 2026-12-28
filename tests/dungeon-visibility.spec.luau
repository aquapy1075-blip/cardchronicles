local create=require("../dungeon-visibility")
local function signal()
    local s={}
    function s:Connect(fn)
        self.fn=fn
        return {Disconnect=function() self.fn=nil end}
    end
    return s
end
local function add(parent,name,kind)
    local obj={Parent=parent,Name=name,children={},Enabled=true,Visible=true,ChildAdded=signal(),changed=signal()}
    function obj:FindFirstChild(k) return self.children[k] end
    function obj:GetChildren() local t={} for _,v in pairs(self.children) do table.insert(t,v) end return t end
    function obj:IsA(k) return k==kind end
    function obj:GetPropertyChangedSignal() return self.changed end
    if parent then
        parent.children[name]=obj
        if parent.ChildAdded.fn then parent.ChildAdded.fn(obj) end
    end
    return obj
end
local gui,lighting=add(nil,"PlayerGui"),add(nil,"Lighting")
local other=add(add(gui,"UI"),"OtherUI")
local panel=add(other,"DungeonUI","GuiObject")
panel.Position="center"
local dim=add(add(gui,"InventoryDimGui"),"InventoryDimOverlay")
local blur=add(lighting,"ScreenBlur")
local tip=add(gui,"Phase1Tooltip")
tip.Enabled=false
local boss=add(gui,"FightRendererScreen1","ScreenGui")
local infinite=add(gui,"FightRendererScreen2","ScreenGui")
local hide=create(gui,lighting,"offscreen")
hide(true)
assert(panel.Visible and panel.Position=="offscreen" and not dim.Visible and not blur.Enabled)
local fight=add(gui,"FightRendererScreen3","ScreenGui")
assert(not fight.Enabled and boss.Enabled and infinite.Enabled)
panel.Position="resized"
panel.changed.fn()
assert(panel.Position=="offscreen")
local inventory=add(other,"Inventory","GuiObject")
hide(true)
assert(dim.Visible and blur.Enabled and inventory.Visible)
inventory.Visible=false
hide(true)
hide(false)
assert(panel.Position=="resized" and fight.Enabled and dim.Visible and blur.Enabled and not tip.Enabled)
assert(not gui.ChildAdded.fn and not panel.changed.fn)
hide(false)
assert(add(gui,"FightRendererScreen3","ScreenGui").Enabled)
print("PASS dungeon visibility, new battles, other menus and cleanup")
