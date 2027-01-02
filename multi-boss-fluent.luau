-- Card Chronicles multi-boss rotation | Kamio | standalone Execute
assert(game.GameId == 9844129216, "Run this in Anime Card Chronicles.")
local SCRIPT_VERSION = "1.71"
local changeIdentity = setthreadidentity
local function setthreadidentity(level)
    if changeIdentity and not pcall(changeIdentity,level) then changeIdentity=nil end
end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local modules = player.PlayerScripts:WaitForChild("Modules", 15)
assert(modules, "Game still loading; execute again after loading.")
local importModule: any = require
local packets = importModule(RS.Shared.PacketDefine)
local notifications = importModule(modules.NotificationUI)
local nativeBoss = importModule(modules.BossUI)
local rewards = importModule(modules.RewardRevealUI_client)
local fightRenderer = importModule(modules.FightRenderer)
local nativeEventBoss = importModule(modules.SaveChristmasFactory2_client)
local christmasConfig = importModule(RS.Shared.SaveChristmasConfig)
local factoryConfig = christmasConfig.FACTORY
local sealedConfig = importModule(RS.Shared.UnsealedTrialConfig)
local old = player:FindFirstChild("_CCMultiBossStop")
if old then
    if old:IsA("BindableEvent") then old:Fire() end
    old:Destroy()
end
local oldControl = player:FindFirstChild("_CCMultiBossControl")
if oldControl then oldControl:Destroy() end

local Kamio, window = (function()
-- BEGIN KAMIO MINT
-- Kamio Mint, adapted from the Animon and ACZ menus for Card Chronicles.
return function(player, version)
    local ui = {Options = {}, Unloaded = false}
    local input = game:GetService("UserInputService")
    local rgb, xy, dim = Color3.fromRGB, UDim2.fromOffset, UDim2.new
    local colors = {
        base=rgb(12,13,16), side=rgb(17,18,22), dark=rgb(22,23,28), field=rgb(33,35,41),
        white=rgb(241,244,247), muted=rgb(194,199,208), mint=rgb(65,246,180),
        selected=rgb(20,51,43), ink=rgb(12,13,16)
    }
    local accents = {Aqua=rgb(76,211,252), Amethyst=rgb(192,158,255), Rose=rgb(255,145,173)}
    local palette = table.clone(colors)
    local styles = setmetatable({}, {__mode="k"})
    local function paint(obj, prop, token)
        styles[obj] = styles[obj] or {}
        styles[obj][prop] = token
        obj[prop] = palette[token]
    end
    function ui:SetTheme(theme)
        palette = table.clone(colors)
        if theme == "Light" then
            palette.base, palette.side, palette.dark, palette.field = rgb(226,232,234),rgb(245,248,250),rgb(255,255,255),rgb(223,231,233)
            palette.white, palette.muted, palette.mint = colors.dark,rgb(67,78,85),rgb(0,113,83)
            palette.ink, palette.selected = colors.white,rgb(209,244,231)
        elseif theme == "Darker" then
            palette.base, palette.dark = rgb(3,4,5), colors.side
        elseif accents[theme] then
            palette.mint = accents[theme]
            palette.selected = palette.side:Lerp(palette.mint, 0.17)
        end
        for obj, props in pairs(styles) do
            if obj.Parent then for key, token in pairs(props) do obj[key] = palette[token] end end
        end
    end
    local function new(kind, parent, props)
        local obj = Instance.new(kind)
        for key, value in pairs(props) do obj[key] = value end
        obj.Parent = parent
        return obj
    end
    local function box(parent, pos, size, color, radius, kind)
        local obj = new(kind or "Frame", parent, {Position=pos, Size=size, BorderSizePixel=0,
            BackgroundTransparency=if color then 0 else 1})
        if color then paint(obj, "BackgroundColor3", color) end
        if radius then new("UICorner",obj,{CornerRadius=UDim.new(0,radius)}) end
        return obj
    end
    local function label(parent, text, pos, size, fontSize, token, bold, kind)
        local obj = box(parent,pos,size,nil,nil,kind or "TextLabel")
        obj.Text, obj.TextSize = text or "", fontSize
        obj.Font = if bold then Enum.Font.BuilderSansBold else Enum.Font.BuilderSansMedium
        obj.TextXAlignment = Enum.TextXAlignment.Left
        paint(obj,"TextColor3",token or "white")
        return obj
    end
    local function button(parent, text, pos, size, fn, color)
        local b = label(parent,text,pos,size,14,"white",true,"TextButton")
        b.TextXAlignment = Enum.TextXAlignment.Center
        b.TextTruncate = Enum.TextTruncate.AtEnd
        if color then
            b.BackgroundTransparency = 0
            paint(b,"BackgroundColor3",color)
            new("UICorner",b,{CornerRadius=UDim.new(0,7)})
        end
        b.Activated:Connect(function() fn() end)
        return b
    end
    local function entry(parent, hint, pos, size)
        local t = label(parent,"",pos,size,14,"white",false,"TextBox")
        t.BackgroundTransparency, t.ClearTextOnFocus, t.PlaceholderText = 0,false,hint
        paint(t,"BackgroundColor3","field")
        paint(t,"PlaceholderColor3","muted")
        new("UICorner",t,{CornerRadius=UDim.new(0,7)})
        new("UIPadding",t,{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)})
        return t
    end
    local function list(parent, gap)
        return new("UIListLayout",parent,{Padding=UDim.new(0,gap),SortOrder=Enum.SortOrder.LayoutOrder})
    end
    local function scroll(parent, pos, size, color)
        local frame = box(parent,pos,size,color,8,"ScrollingFrame")
        frame.CanvasSize = xy(0,0)
        frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
        frame.ScrollingDirection = Enum.ScrollingDirection.Y
        frame.ScrollBarThickness = 3
        paint(frame,"ScrollBarImageColor3","mint")
        list(frame,6)
        return frame
    end
    local gui = new("ScreenGui",nil,{Name="CCKamioMint",ResetOnSpawn=false,DisplayOrder=2147483647,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    pcall(function() gui.Parent = gethui() end)
    if not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end
    local root = box(gui,xy(0,0),xy(836,550),"base",13)
    local window = {Root=root, pages={}}
    local listeners = {}
    local function listen(event,fn) table.insert(listeners,event:Connect(fn)) end
    function ui:Destroy()
        if self.Unloaded then return end
        self.Unloaded = true
        for _, c in ipairs(listeners) do c:Disconnect() end
        gui:Destroy()
    end
    function ui:ToggleTransparency(on) root.BackgroundTransparency = if on then 0.24 else 0 end
    function window:Minimize() root.Visible = not root.Visible end
    local full = UDim2.fromScale(1,1)
    local rail = box(root,xy(0,0),dim(0,180,1,0),"side",12)
    rail.Active = true
    rail.ZIndex = 4
    label(rail,"KAMIO  /  MINT",xy(15,8),xy(158,25),17,"mint",true)
    label(rail,"Card Chronicles  v"..version,xy(15,32),xy(160,20),12,"muted")
    local nav = scroll(rail,xy(8,63),dim(1,-14,1,-74))
    local main = box(root,xy(180,0),dim(1,-180,1,0))
    local title = label(main,"Controls",xy(14,7),xy(162,24),18,"white",true)
    window.Metrics = label(main,"v"..version,xy(14,31),xy(180,20),12,"muted")
    local search = entry(main,"Search controls",dim(1,-286,0,12),xy(192,34))
    local menu = button(main,"☰",xy(8,10),xy(36,36),function() rail.Visible = not rail.Visible end,"field")
    local dismiss = button(rail,"‹",dim(1,-38,0,8),xy(30,30),function() rail.Visible=false end,"field")
    button(main,"−",dim(1,-84,0,11),xy(34,34),function() window:Minimize() end,"field")
    button(main,"×",dim(1,-43,0,11),xy(34,34),function()
        window:Dialog({Title="Exit Kamio Mint?",Content="Unload Card Chronicles and stop active tasks.",
            Buttons={{Title="Cancel"},{Title="Exit",Callback=function() ui:Destroy() end}}})
    end,"field")
    local body = box(main,xy(11,60),dim(1,-20,1,-71))
    local compact
    local function fit()
        local size = gui.AbsoluteSize
        if size.X < 1 or size.Y < 1 then return end
        local w,h = math.clamp(size.X-18,1,836),math.clamp(size.Y-18,1,550)
        compact = w < 660 or h < 410
        local left = if compact then 0 else 180
        root.Size, root.Position = xy(w,h),xy(math.floor((size.X-w)/2),math.floor((size.Y-h)/2))
        main.Position,main.Size = xy(left,0),dim(1,-left,1,0)
        menu.Visible,dismiss.Visible,rail.Visible = compact,compact,not compact
        local x = if compact then 52 else 14
        title.Position,window.Metrics.Position = xy(x,6),xy(x,30)
        local narrow = w-left < 465
        search.Position = if narrow then xy(10,54) else dim(1,-286,0,12)
        search.Size = if narrow then dim(1,-20,0,32) else xy(192,34)
        local top = if narrow then 94 else 59
        body.Position,body.Size = xy(10,top),dim(1,-18,1,-top-9)
    end
    listen(gui:GetPropertyChangedSignal("AbsoluteSize"),fit)
    fit()
    local drag, origin, start, binding
    local function track(obj)
        obj.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
                drag,origin,start = i,root.Position,i.Position
            end
        end)
    end
    track(title)
    track(window.Metrics)
    listen(input.InputChanged,function(i)
        if not drag then return end
        if i~=drag and not (drag.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement) then return end
        local d, space = i.Position-start, gui.AbsoluteSize-root.AbsoluteSize
        root.Position = xy(math.clamp(origin.X.Offset+d.X,0,math.max(space.X,0)),math.clamp(origin.Y.Offset+d.Y,0,math.max(space.Y,0)))
    end)
    listen(input.InputEnded,function(i)
        if i==drag or (drag and i.UserInputType==Enum.UserInputType.MouseButton1) then drag=nil end
    end)
    listen(input.InputBegan,function(i)
        if input:GetFocusedTextBox() or i.UserInputType~=Enum.UserInputType.Keyboard then return end
        local key = i.KeyCode.Name
        if binding then
            binding:SetValue(if key=="Escape" then binding.Value else key)
            binding=nil
        elseif key==(ui.MinimizeKeybind and ui.MinimizeKeybind.Value or "RightControl") then window:Minimize() end
    end)
    local toast
    function ui:Notify(info)
        if self.Unloaded then return end
        if toast then toast:Destroy() end
        toast=label(gui,(info.Title or "").."  "..(info.Content or ""),dim(0.5,0,1,-10),dim(1,-24,0,60),14,"mint",true)
        toast.AnchorPoint=Vector2.new(0.5,1)
        toast.ZIndex,toast.TextWrapped,toast.BackgroundTransparency=50,true,0
        toast.TextXAlignment=Enum.TextXAlignment.Center
        paint(toast,"BackgroundColor3","side")
        new("UISizeConstraint",toast,{MaxSize=Vector2.new(490,80)})
        new("UICorner",toast,{CornerRadius=UDim.new(0,9)})
        local current=toast
        task.delay(info.Duration or 4,function() if toast==current then current:Destroy() toast=nil end end)
    end
    function window:Dialog(info)
        if self.modal then self.modal:Destroy() end
        local shade=box(root,xy(0,0),full,"base",12,"TextButton")
        self.modal=shade
        shade.Text,shade.Active,shade.ZIndex,shade.BackgroundTransparency="",true,20,0.15
        local panel=box(shade,UDim2.fromScale(0.5,0.5),dim(1,-20,1,-20),"dark",10)
        panel.AnchorPoint=Vector2.new(0.5,0.5)
        new("UISizeConstraint",panel,{MaxSize=Vector2.new(450,276)})
        label(panel,info.Title,xy(13,5),dim(1,-26,0,35),17,"mint",true)
        local area=scroll(panel,xy(13,43),dim(1,-26,1,-99))
        local message=label(area,info.Content,xy(0,0),dim(1,-6,0,0),14,"white")
        message.TextWrapped,message.AutomaticSize=true,Enum.AutomaticSize.Y
        local n=#info.Buttons
        for i,opt in ipairs(info.Buttons) do
            button(panel,opt.Title,dim((i-1)/n,6,1,-46),dim(1/n,-12,0,36),function()
                if self.modal~=shade then return end
                self.modal=nil
                shade:Destroy()
                if opt.Callback then opt.Callback() end
            end,"field")
        end
    end
    local pageMethods={}
    pageMethods.__index=pageMethods
    -- One live scroll surface, including while the other tabs are being built.
    local surface=scroll(body,xy(0,0),full)
    local activeRows
    local function refresh()
        local query=search.Text:lower()
        for _,page in ipairs(window.pages) do
            local match=false
            if page.filterRows then page.filterRows(if page.rows==activeRows then query else "") end
            for _,row in ipairs(page.rows) do
                row.frame.Visible=page.rows==activeRows and not row.filteredOut and (row.pinned or query=="" or row.index:find(query,1,true)~=nil)
                match=match or row.frame.Visible
            end
            page.empty.Visible=page.rows==activeRows and not match
            page.empty.Text=if query~="" then "No matching controls" else window.startupMessage or "Loading controls..."
        end
    end
    window.RefreshRows=refresh
    search:GetPropertyChangedSignal("Text"):Connect(refresh)
    function window:SelectTab(index)
        local page=self.pages[index]
        if not page then return end
        activeRows=page.rows
        search.Text=""
        refresh()
        surface.CanvasPosition=Vector2.new(0,0)
        title.Text=page.name
        for _,other in ipairs(self.pages) do
            paint(other.link,"BackgroundColor3",if other==page then "selected" else "side")
            paint(other.link,"TextColor3",if other==page then "mint" else "muted")
        end
        if compact then rail.Visible=false end
    end
    function window:AddTab(info)
        local index=#self.pages+1
        local group=({[1]="AUTOMATION",[5]="MONITOR",[7]="ACTIVITIES",[11]="SYSTEM"})[index]
        if group then label(nav,"  "..group,xy(0,0),dim(1,-6,0,22),12,"muted",true) end
        local page=setmetatable({name=info.Title,rows={},frame=surface},pageMethods)
        self.pages[index]=page
        if index==1 then activeRows=page.rows end
        page.empty=label(page.frame,"No matching controls",xy(0,0),dim(1,-6,0,42),14,"muted")
        page.empty.Visible=false
        page.empty.TextWrapped=true
        page.empty.AutomaticSize=Enum.AutomaticSize.Y
        page.link=button(nav,"   "..info.Title,xy(0,0),dim(1,-5,0,36),function() self:SelectTab(index) end,"side")
        page.link.TextXAlignment=Enum.TextXAlignment.Left
        return page
    end
    function pageMethods:AddSection(name)
        local section=setmetatable({name=name,rows=self.rows,frame=self.frame},pageMethods)
        local header=label(self.frame,"  "..name,xy(0,0),dim(1,-6,0,32),16,"mint",true)
        header.Visible=self.rows==activeRows
        table.insert(self.rows,{frame=header,index=name:lower()})
        return section
    end
    local function row(page,info)
        local f=box(page.frame,xy(0,0),dim(1,-6,0,0),"dark",9)
        f.Visible=page.rows==activeRows
        if f.Visible then
            for _,p in ipairs(window.pages) do if p.rows==activeRows then p.empty.Visible=false end end
        end
        f.AutomaticSize=Enum.AutomaticSize.Y
        new("UIPadding",f,{PaddingTop=UDim.new(0,9),PaddingBottom=UDim.new(0,9),
            PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)})
        list(f,5)
        local head=box(f,xy(0,0),dim(1,0,0,24))
        head.AutomaticSize=Enum.AutomaticSize.Y
        local caption=label(head,info.Title,xy(0,0),dim(1,0,0,24),15,"white",true)
        caption.TextWrapped,caption.AutomaticSize=true,Enum.AutomaticSize.Y
        local desc=label(f,"",xy(0,0),dim(1,0,0,0),14,"muted")
        desc.TextWrapped,desc.AutomaticSize=true,Enum.AutomaticSize.Y
        local obj={frame=f,index=(page.name.." "..info.Title.." "..(info.Description or "")):lower()}
        table.insert(page.rows,obj)
        function obj:SetDesc(v)
            v=tostring(v or "")
            if desc.Text~=v then desc.Text=v end
            desc.Visible=v~=""
        end
        obj:SetDesc(info.Content or info.Description)
        return obj,head,caption
    end
    function pageMethods:AddParagraph(info)
        local obj=row(self,info)
        return obj
    end
    function pageMethods:AddButton(info)
        local obj,head,caption=row(self,info)
        caption.Size=dim(1,-34,0,26)
        local arrow=button(head,"›",xy(0,0),full,info.Callback)
        arrow.TextSize,arrow.TextXAlignment=23,Enum.TextXAlignment.Right
        paint(arrow,"TextColor3","mint")
        return obj
    end
    local function option(page,id,info,kind)
        local obj,head,caption=row(page,info)
        obj.Type,obj.Value=kind,info.Default
        if id~=nil then ui.Options[id]=obj end
        function obj:OnChanged(fn)
            self.listener=fn
            fn(self.Value)
        end
        function obj:SetValue(value,mode)
            if self.normalize then value=self.normalize(value) end
            self.Value=value
            if mode then self.Mode=mode end
            self.draw()
            if self.listener then self.listener(value) end
            if info.Callback then info.Callback(value) end
        end
        return obj,head,caption
    end
    function pageMethods:AddToggle(id,info)
        local obj,head,caption=option(self,id,info,"Toggle")
        caption.Size=dim(1,-58,0,26)
        local trackBox=box(head,dim(1,-44,0,1),xy(44,24),"field",12)
        local thumb=box(trackBox,xy(3,3),xy(18,18),"white",9)
        obj.draw=function()
            paint(trackBox,"BackgroundColor3",if obj.Value then "mint" else "field")
            paint(thumb,"BackgroundColor3",if obj.Value then "ink" else "muted")
            thumb.Position=xy(if obj.Value then 23 else 3,3)
        end
        button(head,"",xy(0,0),full,function() obj:SetValue(not obj.Value) end)
        obj.draw()
        return obj
    end
    function pageMethods:AddDropdown(id,info)
        local obj=option(self,id,info,"Dropdown")
        obj.Values,obj.Multi=info.Values or {},info.Multi==true
        local choices
        local function close()
            if choices then choices:Destroy() choices=nil end
        end
        local selectButton
        local function open()
            if choices then close() return end
            choices=box(obj.frame,xy(0,0),dim(1,0,0,0))
            choices.AutomaticSize=Enum.AutomaticSize.Y
            list(choices,3)
            for _,name in ipairs(obj.Values) do
                local choice=button(choices,"  "..name,xy(0,0),dim(1,0,0,34),function()
                    if obj.Multi then
                        local selected=table.clone(obj.Value)
                        selected[name]=if selected[name] then nil else true
                        obj:SetValue(selected)
                    else
                        close()
                        obj:SetValue(name)
                    end
                end,"field")
                choice.Name=name
                choice.TextXAlignment=Enum.TextXAlignment.Left
            end
            if obj.Multi then button(choices,"Done",xy(0,0),dim(1,0,0,36),close,"selected") end
            obj.draw()
        end
        selectButton=button(obj.frame,"",xy(0,0),dim(1,0,0,34),open,"field")
        selectButton.TextXAlignment=Enum.TextXAlignment.Left
        obj.normalize=function(v)
            if not obj.Multi then return if type(v)=="number" then obj.Values[v] else v end
            local out={}
            for key,val in pairs(v or {}) do
                if type(key)=="number" then out[val]=true elseif val then out[key]=true end
            end
            return out
        end
        obj.draw=function()
            local names={}
            for _,name in ipairs(obj.Values) do
                local on=if obj.Multi then obj.Value[name] else obj.Value==name
                if on then table.insert(names,name) end
                if choices then
                    local choice=choices:FindFirstChild(name)
                    if choice then
                        paint(choice,"TextColor3",if on then "mint" else "muted")
                        choice.Text=(if on then "  ✓  " else "      ")..name
                    end
                end
            end
            selectButton.Text="  ▾   "..(if #names>0 then table.concat(names,", ") else "Select...")
        end
        function obj:SetValues(values)
            close()
            self.Values=values
            self.draw()
        end
        obj.Value=obj.normalize(info.Default)
        obj.draw()
        return obj
    end
    function pageMethods:AddInput(id,info)
        local obj=option(self,id,info,"Input")
        local field=entry(obj.frame,info.Placeholder or "",xy(0,0),dim(1,0,0,35))
        obj.Value=tostring(obj.Value or "")
        obj.draw=function()
            if field.Text~=obj.Value then field.Text=obj.Value end
        end
        obj.draw()
        local function commit()
            if field.Text==obj.Value then return end
            if info.Numeric and not tonumber(field.Text) then obj.draw() return end
            obj:SetValue(field.Text)
        end
        if info.Finished then field.FocusLost:Connect(commit)
        else field:GetPropertyChangedSignal("Text"):Connect(commit) end
        return obj
    end
    function pageMethods:AddKeybind(id,info)
        local obj=option(self,id,info,"Keybind")
        obj.Mode=info.Mode
        local key
        key=button(obj.frame,"",xy(0,0),dim(1,0,0,34),function()
            binding=obj
            key.Text="Press a key or Esc"
        end,"field")
        obj.draw=function() key.Text=obj.Value end
        obj.draw()
        return obj
    end
    function pageMethods:AddSlider(id,info)
        local obj=option(self,id,info,"Slider")
        obj.Min,obj.Max=info.Min,info.Max
        local scale=10^(info.Rounding or 0)
        obj.normalize=function(v)
            return math.clamp(math.round((tonumber(v) or obj.Value)*scale)/scale,obj.Min,obj.Max)
        end
        local line=box(obj.frame,xy(0,0),dim(1,0,0,34))
        local field=entry(line,"",dim(1,-74,0,0),xy(74,34))
        local bar=box(line,xy(0,13),dim(1,-86,0,8),"field",4)
        local fill=box(bar,xy(0,0),full,"mint",4)
        local hit=button(line,"",xy(0,0),dim(1,-86,1,0),function() end)
        obj.draw=function()
            field.Text=tostring(obj.Value)
            fill.Size=UDim2.fromScale((obj.Value-obj.Min)/(obj.Max-obj.Min),1)
        end
        field.FocusLost:Connect(function() obj:SetValue(field.Text) end)
        local active
        local function update(i)
            local ratio=(i.Position.X-hit.AbsolutePosition.X)/math.max(1,hit.AbsoluteSize.X)
            obj:SetValue(obj.Min+ratio*(obj.Max-obj.Min))
        end
        hit.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then active=i update(i) end
        end)
        listen(input.InputChanged,function(i)
            if active and (active==i or (active.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then update(i) end
        end)
        listen(input.InputEnded,function(i) if active==i or i.UserInputType==Enum.UserInputType.MouseButton1 then active=nil end end)
        obj.draw()
        return obj
    end
    return ui,window
end
-- END KAMIO MINT
end)()(player, SCRIPT_VERSION)
local main = window:AddTab({Title = "Controls", Icon = "play"})
local bossesTab = window:AddTab({Title = "Boss / Border", Icon = "swords"})
local sealedTab = window:AddTab({Title = "Sealed Boss", Icon = "lock"})
local eventTab = window:AddTab({Title = "Event Bosses", Icon = "snowflake"})
local logTab = window:AddTab({Title = "Status", Icon = "list"})
local giftsTab = window:AddTab({Title = "Gift ESP", Icon = "gift"})
local expeditionTab = window:AddTab({Title = "Expedition", Icon = "compass"})
local dungeonTab = window:AddTab({Title = "Dungeon", Icon = "castle"})
local tournamentTab = window:AddTab({Title = "Tournament", Icon = "trophy"})
local evoTab = window:AddTab({Title = "Evo Quest", Icon = "sparkles"})
local weatherTab = window:AddTab({Title = "Infinite", Icon = "infinity"})
local settingsTab = window:AddTab({Title = "Settings", Icon = "settings"})
window:SelectTab(1)
local phase, complete = "Controls", false
local function startupReport(text)
    if Kamio.Unloaded then return end
    window.startupMessage=text
    for _,page in ipairs(window.pages) do
        if #page.rows==0 then page.empty.Text=text end
    end
    warn("[CC startup] "..text)
end
task.delay(10,function()
    if not complete then startupReport("Loading is slow at "..phase..".") end
end)
local initialized, startupError = pcall(function()
local rows = {
    {folder = "Meliodas", name = "Demon Prince"},
    {folder = "Whitebeard", name = "Strongest Man"},
    {folder = "Zeref", name = "Black Wizard"},
    {folder = "Geto", name = "Teenage Sorcerer"},
    {folder = "Aizen", name = "Chairzen"},
    {folder = "GuyCrimson", name = "Primordial Demon"},
    {folder = "Event_aura", name = "Yandere Elf", elf = "aura", part = "Toy Gears"},
    {folder = "Event_mare", name = "Serial Killer Elf", elf = "mare", part = "Ribbon Spools"},
    {folder = "Event_elfking", name = "Police Chief Elf", elf = "elfking", part = "Royal Seals"}
}
-- Mini bosses share the world rotation, but have independent config keys and timers.
do
    local chains=importModule(RS.Shared.WorldFightProgression).CHAIN_BY_FOLDER
    local extra={Meliodas="Sin of Gluttony",Geto="Salmon Sorcerer",Zeref="Wizard Saint",
        Whitebeard="Buddha Admiral",Aizen="The Thunderbolt"}
    for index=1,6 do
        local world=rows[index].folder
        local chain=chains[world] or {}
        local seen={}
        local function add(name)
            if not name or seen[name] or name==rows[index].name then return end
            seen[name]=true
            table.insert(rows,{folder="Mini_"..world.."_"..name:gsub("%W",""),mini=world,name=name})
        end
        for j=1,#chain-1 do add(chain[j]) end
        add(extra[world])
    end
end
local borders = {"Base", "Gold", "Magmatic", "Abyssal", "Mystic", "Chronicle"}
local alive, enabled = true, false
local autoHideBattle = true
local hideRewards = true
local hiddenRewardCount = 0
local antiAfk = true
local idleGuard=(function()
-- BEGIN IDLE GUARD
-- Only intercept this game's idle request. Preserve inherited methods on unload.
return function(packet)
    local blocked=0
    local function stop() blocked+=1 end
    local function active()
        return type(packet)=="table" and rawget(packet,"Fire")==stop
    end
    local original
    local function set(on)
        if type(packet)~="table" or table.isfrozen(packet) then return end
        if on and not active() and type(packet.Fire)=="function" then
            original=rawget(packet,"Fire")
            rawset(packet,"Fire",stop)
        elseif not on and active() then
            rawset(packet,"Fire",original)
        end
    end
    return {set=set,active=active,count=function() return blocked end}
end
-- END IDLE GUARD
end)()(packets.AFKTP)
local antiAfkPulses = 0
local antiAfkWarned = false
local antiAfkBusy = false
local antiAfkStatus = "Starting"
local antiAfkSummary
local hiddenBattleCount = 0
local pending = nil
local movingRow = nil
local autoWalk = true
local finishDelay = 4
local event
local giftPickup={enabled=false,busy=false,note="Off"}
local krampusRow = {folder="Event_Krampus", name="Krampus's Disciple", krampus=true, nextAt=0,
    note="Off", walkTarget="", moveStartedAt=0}
local sealed: any = {selected = false, smart = true, manualBorder = "Base", data = nil,
    histories = {}, cooldownUntil = 0, challengeCooldownUntil = 0, nextAt = 0, note = "Off", nativeCleared = false, needsSync = false}
local sealedSummary
local krampusSummary
local cursor, lastAttempt, lastFinished = 0, -100, -100
local message = "Ready. Select bosses and their borders before enabling Auto Boss."
local connections = {}
local cleanupTasks = {}
local tournamentResults = {}
local expedition: any = {enabled = false, weatherOnly = true, weathers = {}, note = "Off", queue = {}, claimed = 0, restarted = 0}
local dungeonAutomation: any = {enabled = false, ownsCombat = false}
local bossTickets: any = {enabled = false, used = 0, nextAt = 0, note = "Off"}
local infiniteTools: any = {enabled = false, minFloor = 100, weathers = {}, note = "Off", slots = {}}
local weatherTools: any = {rows = {}, dropdowns = {}, sort = "Rarity tier", webhook = false, notify = {}, url = "", note = "Off", sent = {}}
local optionsByFolder = {}
local wins, losses = 0, 0
local stopEvent = Instance.new("BindableEvent")
stopEvent.Name = "_CCMultiBossStop"
stopEvent.Parent = player
local control = Instance.new("BindableFunction")
control.Name = "_CCMultiBossControl"
control.Parent = player
local logParagraph = logTab:AddParagraph({Title = "Status", Content = message})

local function setMessage(value)
    setthreadidentity(8)
    message = value

end
local function status()
    local list = {}
    for _, row in ipairs(rows) do
        table.insert(list, {
            folder = row.folder, boss = row.name, selected = if row.elf then event.enabled else row.selected,
            border = row.border, cooldownKnown = row.cooldownKnown,
            cooldown = row.cooldownKnown and math.max(0, math.ceil(row.cooldownUntil - os.clock())) or nil,
            retryIn = math.max(0, math.ceil(row.nextAt - os.clock())),
            note = row.note
        })
    end
    return {version = SCRIPT_VERSION, enabled = enabled, pending = pending and pending.folder,
        message = message, wins = wins, losses = losses, bosses = list,
        dungeon = dungeonAutomation.status and dungeonAutomation.status() or {enabled = false},
        sealed = {enabled = sealed.selected, smart = sealed.smart, note = sealed.note, mode = sealed.mode,
            boss = sealed.data and sealed.data.displayName,
            cooldown = math.max(0, math.ceil(sealed.cooldownUntil - os.clock())),
            challengeCooldown = math.max(0, math.ceil(sealed.challengeCooldownUntil - os.clock())),
            progress = sealed.data and sealed.data.progress,
            history = sealed.data and sealed.histories[tostring(sealed.data.baseCardId)]},
        autoHideBattle = autoHideBattle, hiddenBattleCount = hiddenBattleCount,
        hideRewards = hideRewards, hiddenRewardCount = hiddenRewardCount,
        antiAfk = antiAfk, antiAfkPulses = antiAfkPulses,
        antiAfkStatus = antiAfkStatus,
        afkGuardActive=idleGuard.active(), blockedIdleRejoins=idleGuard.count(),
        networkRecovery=Kamio.Options.CCAutoReconnect.Value, updateRecovery=Kamio.Options.CCUpdateRecovery.Value,
        expedition = {enabled = expedition.enabled, weather = expedition.weather, note = expedition.note,
            claimed = expedition.claimed, restarted = expedition.restarted, queue = expedition.queue,
            weathers = table.clone(expedition.weathers), slots = expedition.slots, syncAge = expedition.syncedAt and os.clock() - expedition.syncedAt},
        bossTickets = {enabled = bossTickets.enabled, used = bossTickets.used, remaining = bossTickets.remaining, note = bossTickets.note},
        infinite = {enabled = infiniteTools.enabled, minFloor = infiniteTools.minFloor,
            weathers = table.clone(infiniteTools.weathers), slots = infiniteTools.slots, weather = infiniteTools.weather, note = infiniteTools.note},
        weatherWebhook = {enabled = weatherTools.webhook, note = weatherTools.note,
            weathers = table.clone(weatherTools.notify), sort = weatherTools.sort},
        giftPickup={enabled=giftPickup.enabled,busy=giftPickup.busy,note=giftPickup.note},
        event = {enabled=event.enabled, batch=event.batch, target=event.target, note=event.note,
            pending=event.pending and event.pending.row.folder, wins=event.wins, losses=event.losses, krampusWins=event.krampusWins},
        krampus = {enabled=event.enabled, note=event.note,
            retryIn=math.max(0, math.ceil(krampusRow.nextAt-os.clock())),
            bars=event.state and event.state.bars, parts=event.state and event.state.parts}}
end
local function stop()
    setthreadidentity(8)
    if not alive then return end
    alive, enabled = false, false
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    for _, cleanup in ipairs(cleanupTasks) do pcall(cleanup) end
    table.clear(cleanupTasks)
    if control.Parent then control:Destroy() end
    if stopEvent.Parent then stopEvent:Destroy() end
    if not Kamio.Unloaded then Kamio:Destroy() end
end
table.insert(connections, stopEvent.Event:Connect(stop))
-- Floating menu shortcut stays visible when Kamio hides its root.
do
    local inputs = game:GetService("UserInputService")
    local layer = Instance.new("Frame")
    layer.Name = "CCShortcutLayer"
    layer.BackgroundTransparency = 1
    layer.Size = UDim2.fromScale(1, 1)
    layer.ZIndex = 100
    layer.Parent = window.Root.Parent
    table.insert(cleanupTasks, function() layer:Destroy() end)

    local button = Instance.new("TextButton")
    button.Name = "CCMenuShortcut"
    button.Size = UDim2.fromOffset(46, 46)
    button.AnchorPoint = Vector2.new(0.5, 0.5)
    button.BackgroundColor3 = Color3.fromRGB(20, 51, 43)
    button.TextColor3 = Color3.fromRGB(244, 241, 255)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 17
    button.Text = "CC"
    button.ZIndex = 101
    button.Parent = layer
    Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)
    local outline = Instance.new("UIStroke", button)
    outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    outline.Color = Color3.fromRGB(65, 246, 180)
    outline.Thickness = 2

    local pointer, start, origin, dragged
    local relative = Vector2.new(0, 0.4)
    local function place(point)
        local size = layer.AbsoluteSize
        if size.X <= 0 or size.Y <= 0 then return end
        local margin = Vector2.new(math.min(31, size.X/2), math.min(31, size.Y/2))
        local pos = point or relative * size
        local x = math.clamp(pos.X, margin.X, size.X - margin.X)
        local y = math.clamp(pos.Y, margin.Y, size.Y - margin.Y)
        if point then relative = Vector2.new(x, y) / size end
        button.Position = UDim2.fromOffset(x, y)
    end
    local function listen(signal, callback)
        table.insert(connections, signal:Connect(callback))
    end
    place()
    listen(layer:GetPropertyChangedSignal("AbsoluteSize"), function()
        pointer = nil
        place()
    end)
    listen(inputs.WindowFocusReleased, function() pointer = nil end)
    listen(button.InputBegan, function(input)
        local kind = input.UserInputType
        if pointer or (kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1) then return end
        pointer, start, dragged = input, input.Position, false
        origin = Vector2.new(button.Position.X.Offset, button.Position.Y.Offset)
    end)
    local function move(input)
        local delta = input.Position - start
        if not dragged and delta.Magnitude < 8 then return end
        dragged = true
        place(origin + Vector2.new(delta.X, delta.Y))
    end
    listen(inputs.InputChanged, function(input)
        if not pointer then return end
        if pointer.UserInputType == Enum.UserInputType.Touch then
            if input == pointer then move(input) end
        elseif input.UserInputType == Enum.UserInputType.MouseMovement then
            move(input)
        end
    end)
    listen(inputs.InputEnded, function(input)
        if not pointer or (input ~= pointer and not (pointer.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseButton1)) then return end
        pointer = nil
        if input.UserInputState == Enum.UserInputState.Cancel or not alive or Kamio.Unloaded then return end
        move(input)
        if not dragged then window:Minimize() end
    end)
end
do
    local frames, elapsed = 0, 0
    local function pingMs()
        return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
    end
    local connection
    connection = game:GetService("RunService").RenderStepped:Connect(function(dt)
        frames += 1
        elapsed += dt
        if elapsed < 1 then return end
        if not alive or Kamio.Unloaded then connection:Disconnect(); return end
        local fps = math.round(frames / elapsed)
        frames, elapsed = 0, 0
        local ok, ping = pcall(pingMs)
        if not ok or type(ping) ~= "number" then
            ok, ping = pcall(function() return player:GetNetworkPing() * 1000 end)
        end
        local value = if ok and ping >= 0 and ping < math.huge then tostring(math.round(ping)) else "--"
        window.Metrics.Text = "v" .. SCRIPT_VERSION .. "  •  " .. value .. " ms  •  " .. fps .. " FPS"
    end)
    table.insert(connections, connection)
end
table.insert(cleanupTasks,function() idleGuard.set(false) end)
local function renderAntiAfkStatus()
    if not antiAfkSummary or Kamio.Unloaded then return end
    setthreadidentity(8)
    antiAfkSummary:SetDesc((if antiAfk then antiAfkStatus else "Off")
        .. "\nInput pulses: " .. antiAfkPulses .. (if idleGuard.active() then " | Idle rejoins blocked: "..idleGuard.count()
            elseif antiAfk then " | Idle guard unavailable" else " | Idle guard off"))
end
idleGuard.set(true)
local function pulseAntiAfk()
    if not alive or Kamio.Unloaded or not antiAfk or antiAfkBusy then return end
    antiAfkBusy = true
    local ok, err = pcall(function()
        setthreadidentity(8)
        if type(isrbxactive) == "function" and isrbxactive() and type(mousemoverel) == "function" then
            mousemoverel(1, 0)
            mousemoverel(-1, 0)
            antiAfkStatus = "Native input sent"
        else
            local virtualUser = game:GetService("VirtualUser")
            virtualUser:CaptureController()
            virtualUser:Button2Down(Vector2.zero, workspace.CurrentCamera.CFrame)
            task.wait(0.1)
            virtualUser:Button2Up(Vector2.zero, workspace.CurrentCamera.CFrame)
            antiAfkStatus = "Background input attempted"
        end
    end)
    antiAfkBusy = false
    if ok then
        antiAfkPulses += 1
    else
        antiAfkStatus = "Input failed; " .. tostring(err)
        if not antiAfkWarned then
            antiAfkWarned = true
            warn("[CC Anti-AFK] " .. antiAfkStatus)
        end
    end
    renderAntiAfkStatus()
end
table.insert(connections, player.Idled:Connect(pulseAntiAfk))
task.spawn(function()
    while alive and not Kamio.Unloaded do
        pulseAntiAfk()
        task.wait(60)
    end
end)
main:AddParagraph({
    Title = "Boss rotation",
    Content = "1. Select bosses and Mini Bosses in Boss / Border or Sealed Boss.\n2. Enable Auto Boss.\nAuto Event Boss can run alongside it. A ready Story Boss gets the next slot before an event retry.\nDefault menu key: Right Ctrl. Change it in Settings."
})
local master = main:AddToggle("CCMultiEnabled", {Title = "Auto Boss", Default = false})

local hideBattleOption = main:AddToggle("CCAutoHideBattle", {
    Title = "Auto hide battle", Description = "Hide battle views and the event boss menu while fights continue.",
    Default = true
})
hideBattleOption:OnChanged(function(value)
    setthreadidentity(8)
    autoHideBattle = value == true
    -- Disabling enforcement leaves the current view alone. Only the player opens it.
end)
local hideRewardsOption = main:AddToggle("CCHideRewards", {
    Title = "Hide rewards", Description = "Automatically dismiss reward reveals. Rewards are still granted.",
    Default = true
})
hideRewardsOption:OnChanged(function(value)
    hideRewards = value == true
end)
local function hideVisibleRewards()
    setthreadidentity(8)
    if hideRewards and rewards.IsOpen() then
        -- Native Close also releases the input sink and acknowledges the reveal.
        rewards.Close()
        hiddenRewardCount += 1
    end
end
task.spawn(function()
    while alive and not Kamio.Unloaded do
        local ok, err = pcall(hideVisibleRewards)
        if not ok then
            hideRewardsOption:SetValue(false)
            warn("[CC Hide Rewards] " .. tostring(err))
        end
        task.wait(0.2)
    end
end)
-- Preserve explicit Hide/Show choices per slot across new starts and Infinite floors.
-- Do not infer intent from a missing fullscreen view at FightStart: a fresh manual
-- combat also has no visible slot yet and must remain free to open with Auto hide OFF.
task.defer(function()
local installed, reason = pcall(function()
local fightStartOp = importModule(RS.Shared.FightOrders).Op.FightStart
if not alive or Kamio.Unloaded then return end
local originalFightDispatch = fightRenderer.dispatch
local originalFightHide = fightRenderer.Hide
local originalFightShow = fightRenderer.Show
local hiddenBattleSlots = {}
for slot = 1, 2 do
    if fightRenderer.HasFight(slot) and fightRenderer.GetFullscreenSlot() ~= slot then
        hiddenBattleSlots[slot] = true
    end
end
local rememberFightHide = function(slot, ...)
    local result = originalFightHide(slot, ...)
    if alive and result then hiddenBattleSlots[slot or 1] = true end
    return result
end
local rememberFightShow = function(slot, ...)
    local result = originalFightShow(slot, ...)
    if alive and result then hiddenBattleSlots[slot or 1] = nil end
    return result
end
local quietFightDispatch = function(slot, event, ...)
    if alive and (autoHideBattle or hiddenBattleSlots[slot or 1])
        and type(event) == "table" and event.op == fightStartOp then
        local quietEvent = table.clone(event)
        quietEvent.suppressAutoFullscreen = true
        return originalFightDispatch(slot, quietEvent, ...)
    end
    return originalFightDispatch(slot, event, ...)
end
local function restore()
    if fightRenderer.dispatch == quietFightDispatch then fightRenderer.dispatch = originalFightDispatch end
    if fightRenderer.Hide == rememberFightHide then fightRenderer.Hide = originalFightHide end
    if fightRenderer.Show == rememberFightShow then fightRenderer.Show = originalFightShow end
end
local ok, err = pcall(function()
    fightRenderer.Hide = rememberFightHide
    fightRenderer.Show = rememberFightShow
    fightRenderer.dispatch = quietFightDispatch
end)
if not ok then pcall(restore) error(err) end
table.insert(cleanupTasks, restore)
end)
if not installed and alive and not Kamio.Unloaded then
    main:AddParagraph({Title="Battle visibility unavailable",Content=tostring(reason)})
end
end)
local function hideVisibleBattles()
    setthreadidentity(8)
    if not autoHideBattle then return end
    if nativeEventBoss.IsOpen() then nativeEventBoss.Close() end
    -- The renderer supports two battle slots. Use its Hide action so fights keep running.
    for _ = 1, 2 do
        local slot = fightRenderer.GetFullscreenSlot()
        if not slot then break end
        if fightRenderer.Hide(slot) then
            hiddenBattleCount += 1
        end
    end
end
task.spawn(function()
    while alive and not Kamio.Unloaded do
        local ok, err = pcall(hideVisibleBattles)
        if not ok then
            hideBattleOption:SetValue(false)
            warn("[CC Auto Hide Battle] " .. tostring(err))
        end
        task.wait(0.2)
    end
end)
main:AddButton({Title = "Unload script", Callback = stop})
main:AddParagraph({
    Title = "Supported content",
    Content = "World bosses and Mini Bosses share one rotation. Use Event Bosses for the separate Elf and Krampus rotation. Does not include raids.\nUses your equipped team. Locked borders are rejected by the server.\nCooldown tickets are used only when Auto use boss cooldown tickets is enabled."
})

phase = "Sealed Boss"
sealedTab:AddParagraph({
    Title = "Priority Sealed Trial",
    Content = "Sealed Boss takes priority over world and hidden bosses when ready. Uses the same Auto Boss master toggle.\nSmart: always start with Challenge, including newly unlocked borders. After two Challenge losses, farm that border normally.\nAfter two normal losses at a border, farm the previous border. Reset history to retry after improving your team."
})
local sealedOption = sealedTab:AddToggle("CCAutoSealed", {Title = "Auto Sealed Boss", Default = false})
sealedOption:OnChanged(function(value)
    sealed.selected = value == true
    sealed.nativeCleared = false
    sealed.note = if sealed.selected then "Waiting for Auto Boss / cooldown" else "Off"
end)
local smartSealedOption = sealedTab:AddToggle("CCSealedSmart", {Title = "Smart Mode", Default = true})
smartSealedOption:OnChanged(function(value) sealed.smart = value == true end)
local manualSealedBorder = sealedTab:AddDropdown("CCSealedManualBorder", {
    Title = "Manual border", Description = "Used only when Smart Mode is OFF.",
    Values = borders, Multi = false, Default = 1
})
manualSealedBorder:OnChanged(function(value) sealed.manualBorder = value end)
sealedSummary = sealedTab:AddParagraph({Title = "Live Sealed status", Content = "Waiting for trial data"})
sealedTab:AddButton({Title = "Reset Smart history", Callback = function()
    if sealed.resetHistory then sealed.resetHistory() end
end})

local elfNavigation
local function storyReady(row,now)
    return not row.elf and row.selected and (not row.mini or now>=(event.evoMiniUntil or 0)) and now>=row.nextAt and now>=row.cooldownUntil
end
local function eventSlot()
    if bossTickets.lock then return false,"Waiting for boss start confirmation" end
    if not notifications.CanStartFight() then return false end
    -- Yield only the next start. Confirmed fights may coexist in separate slots.
    if pending then
        if pending.starting then return false,"Waiting for boss start confirmation" end
        return true
    end
    local now=os.clock()
    if enabled and now-lastFinished>=finishDelay and now-lastAttempt>=(if bossTickets.enabled then 0.6 else 2) then
        for _,row in ipairs(rows) do
            if storyReady(row,now) then return false,"Next slot: "..row.name end
        end
    end
    return true
end
local function cancelWalk()
    if elfNavigation then elfNavigation.reset() end
    if not movingRow then return end
    movingRow = nil
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if humanoid and root then humanoid:MoveTo(root.Position) end
end
do
    local create = (function()
-- BEGIN EVENT CYCLE
-- Factory rotation has its own clock and pending fight. No regular boss state here.
return function(ctx)
    local cfg, clock = ctx.config, ctx.clock
    local cycle = {enabled=false, batch=false, target=101, note="Off", wins=0, losses=0,
        krampusWins=0, interval=0.3, elves={}}
    local readyAt, refreshed, revision, serial = 0, -100, 0, 0
    local focus
    local function waitFor(note, seconds)
        cycle.note = note
        readyAt = clock() + seconds
    end
    function cycle.nextDelay()
        if not cycle.enabled then return 0.5 end
        local remaining=readyAt-clock()
        -- Hit short tube and fight delays directly, and keep movement responsive.
        return if remaining>0 then math.clamp(remaining,0.02,0.2) else 0.1
    end
    local function cache(s)
        if type(s)~="table" or not s.ok or type(s.parts)~="table" or type(s.bars)~="table" then
            refreshed=-100
            return false
        end
        cycle.state, refreshed = s, clock()
        serial+=1
        return true
    end
    function cycle.enable(on)
        revision+=1
        cycle.enabled = on
        readyAt, refreshed = 0, -100
        if not on then
            ctx.stopWalk()
            focus=nil
        end
        cycle.note=if on then "Reading factory inventory" else "Off"
    end
    local function finish(fight, won)
        if cycle.pending~=fight then return end
        cycle.pending=nil
        if won==true then
            cycle.wins+=1
            if fight.krampus then cycle.krampusWins+=1 end
        elseif won==false then cycle.losses+=1 end
        local result = if won==nil then "Result unavailable" elseif won then "Won" else "Lost"
        fight.row.note=result
        waitFor(if cycle.enabled then fight.row.name.." - "..result else "Off", cycle.interval)
    end
    function cycle.push(topic, data)
        if topic~="factory" or type(data)~="table" or not ctx.live() then return end
        if data.state then cache(data.state) end
        local fight=cycle.pending
        if not fight then return end
        if fight.krampus then
            if data.kind~="krampus" then return end
        elseif data.kind~="elf" or data.elf~=fight.row.elf
            or (data.tier and tonumber(data.tier)~=fight.tier) then return end
        -- A final result outranks an in-flight reply, even without a new inventory.
        serial+=1
        if type(data.state)~="table" or data.state.fighting then refreshed=-100 end
        finish(fight,data.won)
    end
    local function request(action,...)
        local before=serial
        local ok,result=pcall(ctx.request,action,...)
        if not ok or type(result)~="table" then
            refreshed=-100
            return nil,"Factory request unconfirmed"
        end
        if serial==before then
            cache(if action=="state" then result else result.state)
        end
        if not result.ok then
            return nil,tostring(result.err or result.reason or "Factory unavailable"),
                tonumber(result.retryAfter or result.secondsLeft)
        end
        return result
    end
    local function reject(row, reason, retry)
        local lower=reason:lower()
        local slow=lower:find("thrott") or lower:find("too fast") or lower:find("rate")
        local delay=math.max(retry or 0, if slow then 5 else 1.5)
        row.note=reason
        refreshed=-100
        waitFor(row.name..": "..reason,delay)
    end
    local function start(row,s,tier)
        local token=revision
        local free,reason=ctx.canFight()
        if not free then waitFor(reason or "Waiting for an available battle slot",0.2); return end
        if token~=revision or not ctx.live() then return end
        local fight={row=row,tier=tier,krampus=row.krampus,started=clock(),starting=true,kills=tonumber(s.kills) or 0}
        cycle.pending=fight
        row.note="Starting"
        cycle.note="Starting "..row.name
        local result,retry
        if fight.krampus then result,reason,retry=request("summon")
        else result,reason,retry=request("fight",row.elf,tier,false) end
        fight.starting=false
        -- A fast result can arrive before InvokeServer returns.
        if cycle.pending~=fight then return end
        if not result then
            cycle.pending=nil
            if token~=revision or not ctx.live() then return end
            reject(row,reason,retry)
            return
        end
        row.note="In battle"
        if token~=revision or not ctx.live() then return end
        cycle.note="Fighting "..row.name
        readyAt=clock()+3
    end
    local function choose(s)
        local required=tonumber(cfg.BAR) or 5
        local enough, stocked=true,true
        local tube,nearest,elf,dist
        for _,part in ipairs(cfg.PARTS) do
            local count=tonumber(s.parts[part.id]) or 0
            local fill=tonumber(s.bars[part.id]) or 0
            if count+fill<required then enough=false end
            if fill<required then
                local d=ctx.distance(cfg.TUBES[part.id])
                if not nearest or d<nearest then nearest,tube=d,part end
            end
            local row=cycle.elves[part.elf]
            if count<cycle.target then
                stocked=false
                if row and clock()>=row.nextAt then
                    local d=if focus==row then -1 else ctx.distance(cfg.ELF_BY_ID[row.elf].at)
                    if not dist or d<dist then elf,dist=row,d end
                end
            elseif row then row.note="Stocked" end
        end
        if not enough then cycle.batch=false elseif stocked then cycle.batch=true end
        focus=if cycle.batch then nil else elf
        return focus,tube
    end
    function cycle.tick()
        if not cycle.enabled or not ctx.live() or clock()<readyAt then return end
        local token=revision
        if not ctx.available() then waitFor("Christmas event unavailable",5); return end
        local age=if cycle.pending or (cycle.state and cycle.state.fighting) then 0.8 else 3
        if not cycle.state or clock()-refreshed>=age then
            local pending=cycle.pending
            local result,reason,retry=request("state")
            if token~=revision or not ctx.live() or pending~=cycle.pending then return end
            if not result or refreshed<0 then
                waitFor(reason or "Incomplete factory data",math.max(3,retry or 0))
                return
            end
        end
        local s=cycle.state
        if not s.on or not s.open then ctx.stopWalk(); waitFor("Christmas factory is closed",10); return end
        local fight=cycle.pending
        if fight then
            local killed=fight.krampus and (tonumber(s.kills) or 0)>fight.kills
            if killed then finish(fight,true)
            elseif s.fighting then fight.busy=true; readyAt=clock()+1
            elseif fight.busy or clock()-fight.started>8 then finish(fight,nil)
            else readyAt=clock()+0.8 end
            return
        end
        if s.fighting then waitFor("Waiting for current event fight",0.8); return end
        local row,part=choose(s)
        if not cycle.batch then
            if not row then ctx.stopWalk(); waitFor("Waiting for an eligible Elf or border",1); return end
            local tier=table.find({"Base","Gold","Magmatic","Abyssal"},row.border)
            local unlocked=false
            for _,elf in ipairs(s.elves or {}) do
                if elf.id==row.elf and elf.unlocked and tier and tier<=(tonumber(elf.beat) or 0)+1 then unlocked=true end
            end
            if not unlocked then
                row.note,row.nextAt="Elf or border locked",clock()+15
                ctx.stopWalk()
                return
            end
            cycle.note="Farm "..row.name.." ["..row.border.."]"
            if ctx.walkElf(row,cfg.ELF_BY_ID[row.elf].at) then start(row,s,tier)
            else cycle.note=row.note end
            return
        end
        local boss=ctx.krampus
        local at=if part then cfg.TUBES[part.id] else cfg.FURNACE_AT
        local target=if part then part.name.." tube" else "Spirit Furnace"
        if not ctx.walkFurnace(at,target,if part then 7 else 18) then
            cycle.note=boss.note
            readyAt=boss.nextAt
            return
        end
        if not part then start(boss,s); return end
        cycle.note="Adding "..part.name
        local result,reason,retry=request("add",part.id)
        if token~=revision or not ctx.live() then return end
        if result then readyAt=clock()+0.15 else reject(boss,reason,retry) end
    end
    return cycle
end
-- END EVENT CYCLE
    end)()
    local remote, push, listener
    local function available()
        local folder = RS:FindFirstChild("SaveChristmas")
        remote = folder and folder:FindFirstChild("Factory")
        local incoming = folder and folder:FindFirstChild("Push")
        if incoming ~= push then
            if listener then listener:Disconnect() end
            push = incoming
            if push then
                listener = push.OnClientEvent:Connect(function(topic,data)
                    setthreadidentity(8)
                    event.push(topic,data)
                end)
            end
        end
        return remote and push
    end
    table.insert(cleanupTasks,function() if listener then listener:Disconnect() end end)
    local createNavigation=(function()
-- BEGIN ELF NAVIGATION
-- Approach the Elves from the open aisles on either side of the ribbon looms.
-- Only the current character and target may use a computed path.
return function(ctx)
    local nav,active={}
    local function close(route)
        if route.path then route.path.close(); route.path=nil end
    end
    function nav.reset()
        if active then close(active); active=nil end
    end
    local function distance(a,b)
        return math.sqrt((a.X-b.X)^2+(a.Z-b.Z)^2)
    end
    local function approaches(id,at,pos)
        local a,b
        if id=="mare" then
            a,b=ctx.offset(at,-10,-3),ctx.offset(at,10,-3)
        else
            local dx=if id=="elfking" then -6 else 6
            a,b=ctx.offset(at,dx,-12),ctx.offset(at,dx,12)
        end
        if distance(pos,b)<distance(pos,a) then a,b=b,a end
        return {a,b}
    end
    local function retry(route,pos)
        close(route)
        route.leaving=false
        route.actor:MoveTo(pos)
        route.attempt+=1
        route.retryAt=ctx.clock()+0.2
        return if route.attempt>4 then "blocked" else "rerouting"
    end
    function nav.step(actor,id,pos,at)
        local now=ctx.clock()
        if not active or active.actor~=actor or active.id~=id then
            nav.reset()
            active={actor=actor,id=id,started=now,goals=approaches(id,at,pos),attempt=1,retryAt=0}
        end
        local r=active
        if now-r.started>25 or r.attempt>4 then return "blocked" end
        if now<r.retryAt then return "rerouting" end
        -- The navmesh can snap the start onto the raised furnace platform.
        -- Leave the tubes along a checked, straight stretch of floor first.
        if not r.path and r.attempt==1 and not r.checkedExit then
            r.checkedExit=true
            local dz=pos.Z-ctx.furnace.Z
            if math.abs(pos.X-ctx.furnace.X)<=18 and dz>=1 and dz<16 then
                local exit=ctx.offset(pos,0,21-dz)
                if ctx.clear(pos,exit) then
                    r.leaving,r.index,r.lastIndex=true,1,0
                    r.path={points={{Position=exit}},close=function() end}
                end
            end
        end
        if not r.path then
            local goal=r.goals[1+(r.attempt-1)%2]
            r.index,r.blocked,r.lastIndex=1,false,0
            local attempt=r.attempt
            local path=ctx.plan(pos,goal,if attempt<=2 then 3 else 2.5,function(index)
                if active==r and attempt==r.attempt and index>=r.index then r.blocked=true end
            end)
            -- ComputeAsync yields. A gift, unload, or toggle can take movement away.
            if active~=r then
                if path then path.close() end
                return "cancelled"
            end
            r.path=path
            if not path then return retry(r,pos) end
            return "planned"
        end
        if r.blocked then return retry(r,pos) end
        local points=r.path.points
        local point=points[r.index]
        local jump=false
        while point and distance(pos,point.Position)<1.6 and math.abs(pos.Y-point.Position.Y)<5.5 do
            jump=jump or point.jump
            r.index+=1
            point=points[r.index]
        end
        if not point and r.leaving then
            r.leaving=false
            close(r)
            return "planned"
        end
        if not point then return retry(r,pos) end
        local d=distance(pos,point.Position)
        local newPoint=r.lastIndex~=r.index
        if newPoint or d<r.best-0.45 then
            r.best,r.progressAt=d,now
        elseif now-r.progressAt>=1.15 then
            return retry(r,pos)
        end
        if newPoint or now>=r.nextMove then
            if newPoint and (jump or point.jump) then actor.Jump=true end
            actor:MoveTo(point.Position)
            r.lastIndex,r.nextMove=r.index,now+0.65
        end
        return "walking"
    end
    return nav
end
-- END ELF NAVIGATION
    end)()
    local pathService=game:GetService("PathfindingService")
    elfNavigation=createNavigation({
        clock=os.clock,furnace=factoryConfig.FURNACE_AT,
        offset=function(at,x,z) return at+Vector3.new(x,0,z) end,
        clear=function(from,goal)
            local params=RaycastParams.new()
            params.RespectCanCollide=true
            params.FilterDescendantsInstances={player.Character}
            return workspace:Blockcast(CFrame.lookAt(from,goal),Vector3.new(2.5,3.8,0.25),goal-from,params)==nil
        end,
        plan=function(from,goal,radius,blocked)
            local path=pathService:CreatePath({AgentRadius=radius,AgentHeight=5,AgentCanJump=true,WaypointSpacing=6})
            local ok=pcall(function() path:ComputeAsync(from,goal) end)
            if not ok or path.Status~=Enum.PathStatus.Success then path:Destroy(); return nil end
            local points={}
            for _,point in ipairs(path:GetWaypoints()) do
                table.insert(points,{Position=point.Position,jump=point.Action==Enum.PathWaypointAction.Jump})
            end
            local connection=path.Blocked:Connect(blocked)
            return {points=points,close=function()
                connection:Disconnect()
                path:Destroy()
            end}
        end
    })
    local function walkElf(row, at)
        if giftPickup.busy then return false end
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then
            cancelWalk()
            row.note, row.nextAt = "Waiting for your character.", os.clock() + 1
            return
        end
        local distance = ((root.Position - at) * Vector3.new(1, 0, 1)).Magnitude
        if distance > math.min(20, factoryConfig.RANGE - 4) or math.abs(root.Position.Y - at.Y) > 15 then
            if not autoWalk or distance > 180 or math.abs(root.Position.Y - at.Y) > 30 then
                cancelWalk()
                row.note, row.nextAt = "Walk to " .. row.name .. " in Santa's Factory.", os.clock() + 1
                return
            end
            if movingRow~=row then cancelWalk(); movingRow=row end
            local state=elfNavigation.step(humanoid,row.elf,root.Position,at)
            if state=="cancelled" or movingRow~=row then return false end
            if state=="blocked" then
                cancelWalk()
                row.note,row.nextAt="No open path to "..row.name..". Retrying shortly.",os.clock()+3
            elseif state=="rerouting" then
                row.note="Trying another route to "..row.name
            else
                row.note="Walking to "..row.name.." ("..math.ceil(distance).." studs)"
            end
            return false
        end
        cancelWalk()
        return true
    end
    -- Route around the outside of the furnace instead of crossing its central tanks.
    local furnaceRoute = nil
    local furnaceRouteIndex = 1
    local furnaceProgressAt = 0
    local furnaceProgressPosition = Vector3.zero
    local function makeFurnaceRoute(position, goal)
        local center = factoryConfig.FURNACE_AT
        local from = math.atan2(position.Z - center.Z, position.X - center.X)
        local to = math.atan2(goal.Z - center.Z, goal.X - center.X)
        local delta = (to - from + math.pi) % (2 * math.pi) - math.pi
        local route = {}
        local segments = math.max(1, math.ceil(math.abs(delta) / (math.pi / 10)))
        for step = 0, segments do
            local angle = from + delta * step / segments
            table.insert(route, Vector3.new(center.X + math.cos(angle) * 22,
                position.Y, center.Z + math.sin(angle) * 22))
        end
        table.insert(route, Vector3.new(goal.X, position.Y, goal.Z))
        return route
    end
    local function walkToFurnaceTarget(at, targetName, radius)
        if giftPickup.busy then return false end
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then
            krampusRow.note = "Waiting for your character"
            return false
        end
        local distance = ((root.Position - at) * Vector3.new(1, 0, 1)).Magnitude
        if distance <= radius and math.abs(root.Position.Y - at.Y) < 14 then
            if movingRow == krampusRow then cancelWalk() end
            furnaceRoute = nil
            return true
        end
        if not autoWalk or distance > 180 or math.abs(root.Position.Y - at.Y) > 30 then
            if movingRow == krampusRow then cancelWalk() end
            furnaceRoute = nil
            krampusRow.note = "Walk to " .. targetName .. " in Santa's Factory"
            krampusRow.nextAt = os.clock() + 2
            return false
        end
        if movingRow ~= krampusRow or krampusRow.walkTarget ~= targetName or not furnaceRoute then
            cancelWalk()
            movingRow = krampusRow
            krampusRow.moveStartedAt, krampusRow.walkTarget = os.clock(), targetName
            local center = factoryConfig.FURNACE_AT
            local outward = (at - center) * Vector3.new(1, 0, 1)
            local goal = if radius < 10 and outward.Magnitude > 0.1 then at + outward.Unit * 5
                else Vector3.new(center.X, root.Position.Y, center.Z + 15.5)
            furnaceRoute, furnaceRouteIndex = makeFurnaceRoute(root.Position, goal), 1
            furnaceProgressAt, furnaceProgressPosition = os.clock(), root.Position
        end
        if os.clock() - krampusRow.moveStartedAt > 25 then
            cancelWalk()
            furnaceRoute = nil
            krampusRow.note, krampusRow.nextAt = "Path blocked. Move closer to the furnace.", os.clock() + 8
            return false
        end
        while furnaceRouteIndex < #furnaceRoute
            and ((root.Position - furnaceRoute[furnaceRouteIndex]) * Vector3.new(1, 0, 1)).Magnitude < 3 do
            furnaceRouteIndex += 1
        end
        if (root.Position - furnaceProgressPosition).Magnitude > 1.5 then
            furnaceProgressAt, furnaceProgressPosition = os.clock(), root.Position
        elseif os.clock() - furnaceProgressAt > 1.5 then
            humanoid.Jump = true
            furnaceProgressAt = os.clock()
        end
        humanoid:MoveTo(furnaceRoute[furnaceRouteIndex])
        krampusRow.note = "Walking around furnace to " .. targetName .. " (" .. math.ceil(distance) .. " studs)"
        return false
    end
    event = create({
        config=factoryConfig, clock=os.clock, krampus=krampusRow,
        live=function() return alive and not Kamio.Unloaded end,
        available=available,
        request=function(...) return remote:InvokeServer(...) end,
        canFight=eventSlot,
        walkElf=walkElf, walkFurnace=walkToFurnaceTarget, stopWalk=cancelWalk,
        distance=function(at)
            local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            return if root then (root.Position-at).Magnitude else math.huge
        end
    })
end
do
    local choose=(function()
-- BEGIN NAUGHTY LIST
-- The board owns unlocks and daily resets. Never infer a win from a fight start.
return function(config, state, cooldown, now)
    assert(state.ok and type(state.done)=="table" and type(state.out)=="table"
        and type(state.back)=="table", "Board unavailable")
    local first, escaped, waiting, caught, left=nil,nil,false,0,0
    for _,entry in ipairs(config.Names) do
        local id=entry.id
        local done=state.done[id]
        local daily=done and table.find(state.out,id) and not state.back[id]
        if done then caught+=1 end
        if daily then left+=1 end
        if daily or (not done and config.PageOpen(entry.page,state.done)) then
            if (cooldown[id] or 0)>now then waiting=true
            elseif daily then escaped=escaped or entry
            else first=first or entry end
        end
    end
    return first or escaped, ("%d/%d caught | %d escaped"):format(caught,#config.Names,left),waiting
end
-- END NAUGHTY LIST
    end)()
    local toggle=eventTab:AddToggle("CCAutoNaughtyList",{Title="Auto Naughty List",Default=false,
        Description="Fight unlocked targets, then daily escapees. Waits for a free battle slot."})
    local summary=eventTab:AddParagraph({Title="Naughty List",Content="Off"})
    local active,generation,nextAt,waiting=false,0,0,nil
    local cooldown={}
    local progress="Reading board"
    local function report(msg)
        if active and alive and not Kamio.Unloaded then summary:SetDesc(progress.." | "..msg) end
    end
    toggle:OnChanged(function(value)
        active=value==true
        generation+=1
        nextAt=0
        summary:SetDesc(if active then "Waiting for board" else "Off")
    end)
    local linked,listener
    table.insert(cleanupTasks,function() if listener then listener:Disconnect() end end)
    local function tick()
        local now=os.clock()
        if waiting then
            if now<waiting.untilAt then return end
            cooldown[waiting.id]=now+15
            waiting=nil
        end
        if now<nextAt then return end
        local epoch=generation
        local folder=RS:FindFirstChild("SaveChristmas")
        local module=RS.Shared:FindFirstChild("NaughtyListConfig")
        local push=folder and folder:FindFirstChild("Push")
        if not module or not push then nextAt=now+60; report("Event unavailable"); return end
        local config=require(module)
        local remote=folder:FindFirstChild(config.REMOTE)
        if not remote or not config.IsOpen() then nextAt=now+60; report("Event closed"); return end
        if linked~=push then
            if listener then listener:Disconnect() end
            linked=push
            listener=push.OnClientEvent:Connect(function(topic,data)
                if topic~="names" or not waiting or type(data)~="table" or type(data.won)~="boolean" then return end
                local id=waiting.id
                waiting=nil
                cooldown[id]=os.clock()+(if data.won then 2 else 45)
                nextAt=os.clock()+1
                report(if data.won then "Won; refreshing board" else "Lost; trying other targets first")
            end)
        end
        local function free()
            return not event.evoStarting and not (event.pending and event.pending.starting) and eventSlot()
                and not (enabled and sealed.selected and os.clock()>=sealed.nextAt and not pending)
        end
        if not free() then nextAt=now+2; report("Waiting for battle slot"); return end
        local state=remote:InvokeServer("state")
        if not alive or Kamio.Unloaded or not active or generation~=epoch then return end
        if not state or not state.ok or not state.open then nextAt=os.clock()+15; report("Board unavailable"); return end
        local target,stats,paused=choose(config,state,cooldown,os.clock())
        progress=stats
        if not target then
            nextAt=os.clock()+(if paused then 5 else 60)
            report(if paused then "Retry cooldown" else "Board clear; waiting for reset")
            return
        end
        if not free() then nextAt=os.clock()+2; report("Waiting for battle slot"); return end
        local attempt={id=target.id,untilAt=os.clock()+180}
        waiting=attempt
        event.namesStarting=true
        local ok,result=pcall(function() return remote:InvokeServer("fight",target.id) end)
        event.namesStarting=false
        if waiting~=attempt then return end
        if not ok or type(result)~="table" then
            report("Waiting for confirmation")
        elseif not result.ok then
            waiting=nil
            nextAt=os.clock()+10
            report("Retry: "..tostring(result.err or "Fight unavailable"))
        else
            report("Fighting "..target.card)
        end
    end
    task.spawn(function()
        while alive and not Kamio.Unloaded do
            task.wait(1)
            if alive and complete and active and not Kamio.Unloaded then
                setthreadidentity(8)
                local ok,err=pcall(tick)
                if not ok then nextAt=os.clock()+15; report("Retry: "..tostring(err):sub(1,100)) end
            end
        end
    end)
end
local eventOption = eventTab:AddToggle("CCAutoEventBoss", {
    Title="Auto Event Boss", Default=false,
    Description="Farm all three Elves to 101+ of each material, then summon and fight Krampus repeatedly. Independent of Auto Boss."
})
eventOption:OnChanged(function(value) event.enable(value==true) end)
krampusSummary = eventTab:AddParagraph({Title="Event progress",Content="Off"})
eventTab:AddParagraph({Title="Santa's Factory",Content="Start near the Elves. Each summon uses 5 of each material, including furnace progress. When a set runs out, farming resumes. Wildcards are never spent."})
local eventSpeedOption = eventTab:AddSlider("CCEventInterval", {
    Title="Event retry delay (seconds)", Description="Delay after a confirmed fight. Server cooldowns still apply.",
    Default=0.3, Min=0.3, Max=5, Rounding=1
})
eventSpeedOption:OnChanged(function(value) event.interval=value end)
local walkOption = eventTab:AddToggle("CCEventWalk", {Title="Auto walk to event bosses", Default=true,
    Description="Route around the ribbon looms and switch aisles if the path is blocked."})
walkOption:OnChanged(function(value)
    autoWalk = value == true
    if not autoWalk then cancelWalk() end
end)
table.insert(cleanupTasks, cancelWalk)
master:OnChanged(function(value)
    setthreadidentity(8)
    enabled = value == true
    if enabled then
        -- A stopped rotation may still own a live battle. Give an explicit resume
        -- a fresh watchdog window instead of immediately stopping on the old age.
        if pending then pending.startedAt = os.clock() end
        nativeBoss.StopAutoBattle()
        if packets.BossAutoSelectionClear then packets.BossAutoSelectionClear:Fire() end
        setMessage("Running the selected boss rotation.")
    else
        setMessage("Auto Boss off. Active battles continue. Event Boss runs independently.")
    end
end)
phase = "Boss selection"
for index, row in ipairs(rows) do
    if index % 3 == 0 then task.wait() end
    if not alive or Kamio.Unloaded then return end
    row.selected, row.border, row.nextAt, row.note = false, "Base", 0, ""
    row.cooldownUntil, row.cooldownKnown = 0, false
    if not row.elf then continue end
    local section=eventTab:AddSection(row.name)
    event.elves[row.elf]=row
    row.cooldownKnown=true
    local dropdown=section:AddDropdown("CCBorder_"..row.folder,{
        Title="Border",Values={"Base","Gold","Magmatic","Abyssal"},Multi=false,Default=1
    })
    dropdown:OnChanged(function(value)
        row.border=value
        row.nextAt,row.note=0,""
    end)
    section:AddParagraph({Title="Material",Content=row.part})
    row.cooldownLabel=section:AddParagraph({Title="Availability",Content="Ready when the event and this border are unlocked."})
    optionsByFolder[row.folder]={dropdown=dropdown,index=index}
end
do
    local setup=(function()
-- BEGIN BOSS PICKER
-- Keep display order independent of the round-robin cursor.
return function(tab,window,rows,borders,options)
    local maps={"All Maps"}
    local groups={}
    for _,pair in ipairs({
        {"Meliodas","Fairy King Forest"},{"Whitebeard","Marineford"},{"Zeref","Tavern"},
        {"Geto","Jujutsu High"},{"Aizen","Wandenreich"},{"GuyCrimson","Tempest Federation"},
    }) do
        table.insert(maps,pair[2])
        groups[pair[1]]={name=pair[2],members={}}
    end
    for i,row in ipairs(rows) do
        if row.elf then continue end
        local group=groups[row.mini or row.folder]
        local kind=if row.mini then "Mini Boss" else "World Boss"
        local entry={row=row,kind=kind,index=i,search=(group.name.." "..kind.." "..row.name.." border cooldown"):lower()}
        if row.mini then table.insert(group.members,entry) else table.insert(group.members,1,entry) end
    end
    local map=tab:AddDropdown("CCBossMapFilter",{Title="Map",Values=maps,Default=1})
    local kind=tab:AddDropdown("CCBossTypeFilter",{Title="Boss type",Values={"All Types","World Boss","Mini Boss"},Default=1})
    local visible={}
    local function selectAll(on)
        for _,entry in ipairs(visible) do
            local toggle=entry.toggle
            if toggle.Value~=on then toggle:SetValue(on) end
        end
    end
    tab:AddButton({Title="Select all",Callback=function() selectAll(true) end})
    tab:AddButton({Title="Deselect all",Callback=function() selectAll(false) end})
    -- A transient action, never a setting that can replay during config restore.
    local quick=tab:AddDropdown(nil,{Title="Set border for all shown",Values=borders})
    quick:OnChanged(function(value)
        if not table.find(borders,value) then return end
        for _,entry in ipairs(visible) do
            if entry.dropdown.Value~=value then entry.dropdown:SetValue(value) end
        end
        quick:SetValue(nil)
    end)
    local summary=tab:AddParagraph({Title="Selection"})
    local total=0
    local function counts()
        local selected,all=0,0
        for _,entry in ipairs(visible) do if entry.row.selected then selected+=1 end end
        for _,row in ipairs(rows) do if not row.elf and row.selected then all+=1 end end
        summary:SetDesc(("Selected: %d/%d shown   |   %d/%d total\nBulk changes affect shown bosses only. Hidden selections stay active."):format(selected,#visible,all,total))
    end
    for _,item in ipairs(tab.rows) do item.pinned=true end
    for _,world in ipairs(rows) do
        if world.mini or world.elf then continue end
        local group=groups[world.folder]
        local section=tab:AddSection(group.name)
        group.header=tab.rows[#tab.rows]
        group.header.pinned=true
        for _,entry in ipairs(group.members) do
            local row=entry.row
            total+=1
            local toggle=section:AddToggle("CCBoss_"..row.folder,{Title=entry.kind.." | "..row.name,Default=false})
            local dropdown=section:AddDropdown("CCBorder_"..row.folder,{Title="Border",Values=borders,Default=1})
            toggle.pinned,dropdown.pinned=true,true
            entry.toggle,entry.dropdown=toggle,dropdown
            row.cooldownLabel=toggle
            options[row.folder]={toggle=toggle,dropdown=dropdown,index=entry.index}
            toggle:OnChanged(function(value)
                row.selected=value==true
                row.nextAt=0
                counts()
            end)
            dropdown:OnChanged(function(value)
                row.border=value
                row.nextAt,row.note=0,""
            end)
        end
    end
    tab.filterRows=function(query)
        table.clear(visible)
        for _,group in pairs(groups) do
            if not group.header then continue end
            local showMap=map.Value=="All Maps" or map.Value==group.name
            group.header.filteredOut=true
            for _,entry in ipairs(group.members) do
                local show=showMap and (kind.Value=="All Types" or kind.Value==entry.kind)
                    and (query=="" or entry.search:find(query,1,true)~=nil)
                entry.toggle.filteredOut,entry.dropdown.filteredOut=not show,not show
                if show then
                    group.header.filteredOut=false
                    table.insert(visible,entry)
                end
            end
        end
        counts()
    end
    local function refresh() window:RefreshRows() end
    map:OnChanged(refresh)
    kind:OnChanged(refresh)
end
-- END BOSS PICKER
    end)()
    setup(bossesTab,window,rows,borders,optionsByFolder)
end

local function formatTime(seconds)
    seconds = math.max(0, math.ceil(seconds))
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end
local function renderStatus()
    setthreadidentity(8)
    local parts = {message, string.format("Wins: %d | Losses: %d", wins, losses)}
    for _, row in ipairs(rows) do
        local cooldown = if row.cooldownKnown then
            (if row.cooldownUntil > os.clock() then formatTime(row.cooldownUntil - os.clock()) else "Ready")
            else "Unknown"
        local detail = (if row.elf then "Availability: " else "Cooldown: ") .. cooldown
        if movingRow == row then detail ..= " | Walking to boss" end
        if pending == row or (event.pending and event.pending.row==row) then detail ..= " | In battle" end
        if row.nextAt > os.clock() then
            detail ..= " | Retry in " .. formatTime(row.nextAt - os.clock())
        end
        if row.note ~= "" then detail ..= "\n" .. row.note end
        if detail ~= row.lastDetail then
            row.lastDetail = detail
            row.cooldownLabel:SetDesc(detail)
        end
        table.insert(parts, string.format("%s [%s] %s | %s",
            row.name, row.border, if row.selected or (row.elf and event.enabled) then "ON" else "OFF", detail))
    end
    local factoryState=event.state
    local krampusDetail = string.format("%s | %s\nEvent wins: %d | Losses: %d | Krampus wins: %d",
        if not event.enabled then "Off" elseif event.batch then "Summon" else "Farm",
        if event.enabled and giftPickup.busy and not event.pending then "Waiting for gift pickup" else event.note,
        event.wins,event.losses,event.krampusWins)
    if factoryState then
        local bars, inventory = factoryState.bars or {}, factoryState.parts or {}
        krampusDetail ..= string.format("\nFurnace: Gears %d/5 | Ribbons %d/5 | Seals %d/5",
            bars.gear or 0, bars.ribbon or 0, bars.seal or 0)
        krampusDetail ..= string.format("\nBag: Gears %d/101 | Ribbons %d/101 | Seals %d/101",
            inventory.gear or 0, inventory.ribbon or 0, inventory.seal or 0)
    end
    if krampusSummary.LastSummary ~= krampusDetail then
        krampusSummary.LastSummary = krampusDetail
        krampusSummary:SetDesc(krampusDetail)
    end
    table.insert(parts, "Krampus [" .. (if event.enabled then "ON" else "OFF") .. "]: " .. krampusDetail)
    local summary = table.concat(parts, "\n")
    if summary ~= logParagraph.LastSummary then
        logParagraph.LastSummary = summary
        logParagraph:SetDesc(summary)
    end
end

local function setCooldown(folder, seconds)
    if type(folder) ~= "string" or tonumber(seconds) == nil then return end
    for _, row in ipairs(rows) do
        if row.folder == folder then
            row.cooldownKnown = true
            row.cooldownUntil = os.clock() + math.max(0, tonumber(seconds) or 0)
            return
        end
    end
end

-- Gift ESP: only local collectible models, never static spawn points.
local giftTypes = {"Paper", "Ribbon", "Gold", "Frost", "Starlight", "Krampus", "Unknown"}
local selectedGiftTypes = {}
for _, kind in ipairs(giftTypes) do selectedGiftTypes[kind] = true end
local giftColors = {
    Paper = Color3.fromRGB(220, 170, 110), Ribbon = Color3.fromRGB(255, 110, 130),
    Gold = Color3.fromRGB(255, 210, 55), Frost = Color3.fromRGB(120, 220, 255),
    Starlight = Color3.fromRGB(190, 150, 255), Krampus = Color3.fromRGB(255, 70, 70),
    Unknown = Color3.fromRGB(220, 220, 220)
}
local giftMarks = {}
local espEnabled, espTracers, espDistance, espRange = false, true, true, 5000
local espState = {available = 0, matched = 0, drawn = 0, byType = {}}
local giftEnabledOption = giftsTab:AddToggle("CCGiftESPEnabled", {Title = "Enable Gift ESP", Default = false})
giftEnabledOption:OnChanged(function(value) espEnabled = value == true end)
local giftTypeOption = giftsTab:AddDropdown("CCGiftTypes", {
    Title = "Gift types", Description = "Shared by ESP and auto pickup. Clear all to skip every gift.",
    Values = giftTypes, Multi = true, Default = {}, AllowNull = true
})
giftTypeOption:SetValue(table.clone(selectedGiftTypes))
giftTypeOption:OnChanged(function(value)
    selectedGiftTypes = {}
    for kind, selected in pairs(value) do
        if selected == true then selectedGiftTypes[kind] = true end
    end
    if giftPickup.busy then giftPickup.cancel("Gift filter changed") end
end)
local pickupOption = giftsTab:AddToggle("CCAutoGiftPickup", {
    Title="Auto pick up gifts", Default=false,
    Description="Teleport beside a selected gift in Winter Wonderland and return after pickup. Works with ESP off. Check your filter first."
})
local pickupSummary = giftsTab:AddParagraph({Title="Gift pickup",Content="Off"})
local giftTracerOption = giftsTab:AddToggle("CCGiftTracers", {Title = "Show tracers", Default = true})
giftTracerOption:OnChanged(function(value) espTracers = value == true end)
local giftDistanceOption = giftsTab:AddToggle("CCGiftDistance", {Title = "Show distance", Default = true})
giftDistanceOption:OnChanged(function(value) espDistance = value == true end)
local giftRangeOption = giftsTab:AddSlider("CCGiftRange", {
    Title = "Maximum distance (studs)", Description="Applies to both ESP and auto pickup.", Default = 5000, Min = 50, Max = 10000, Rounding = 0
})
giftRangeOption:OnChanged(function(value) espRange = value end)
local giftSummary = giftsTab:AddParagraph({Title = "Live gifts", Content = "ESP is off."})
giftsTab:AddParagraph({
    Title = "How it works",
    Content = "Marks your collectible gifts through walls, with edge pointers for off-screen gifts.\nOnly selected gift types are shown. No selection means no markers.\nKrampus is included if a collectible Krampus gift appears.\nDoes not mark gifts in your bag, planted gifts, or empty spawn locations."
})

local previousGiftESP = player:FindFirstChild("_CCGiftESPStop")
if previousGiftESP and previousGiftESP:IsA("BindableEvent") then
    previousGiftESP:Fire()
    previousGiftESP:Destroy()
end
local function removeGiftMark(mark)
    mark.text:Remove()
    mark.line:Remove()
end
local function clearGiftMarks()
    for gift, mark in pairs(giftMarks) do
        removeGiftMark(mark)
        giftMarks[gift] = nil
    end
end
table.insert(cleanupTasks, clearGiftMarks)

local function giftKind(model, prompt)
    prompt = prompt or model:FindFirstChild("PickUp", true)
    if not prompt or not prompt:IsA("ProximityPrompt") then return "Unknown" end
    local name = prompt.ObjectText:lower():match("^%s*(%w+)%s+present")
    for _, kind in ipairs(giftTypes) do
        if name == kind:lower() then return kind end
    end
    return "Unknown"
end
do
    local create = (function()
-- BEGIN GIFT PICKUP
-- A trip owns a single prompt and a single character. Never restore an old
-- position onto a respawned character or after travelling to another map.
return function(ctx)
    local pickup={enabled=false,busy=false,note="Off"}
    local ignored=setmetatable({},{__mode="k"})
    local target,owner,home,landing,arriveAt,held,releaseAt,confirmBy
    local function release()
        if held then pcall(ctx.release,held); held=nil end
    end
    function pickup.cancel(note)
        release()
        local origin,actor,at=home,owner,landing
        target,owner,home,landing,arriveAt,confirmBy=nil,nil,nil,nil,nil,nil
        pickup.busy=false
        pickup.note=note or "Off"
        if not origin then return end
        local current,pos=ctx.avatar()
        if current~=actor or not ctx.inWinter(pos) or ctx.distance(pos,at)>12 then return end
        local ok,restored=pcall(ctx.pivot,actor,origin)
        if not ok or not restored then pickup.note="Could not return to the starting spot" end
    end
    function pickup.enable(on)
        pickup.enabled=on
        pickup.cancel(if on then "Looking for selected gifts" else "Off")
    end
    local function defer(g,now,reason)
        ignored[g.key]=now+20
        pickup.cancel(reason)
    end
    function pickup.tick()
        if not pickup.enabled then return end
        local selected=ctx.selected()
        if not next(selected) then pickup.cancel("Select gift types first"); return end
        local actor,pos,frame=ctx.avatar()
        if not actor or (owner and actor~=owner) then pickup.cancel("Waiting for character"); return end
        if not ctx.inWinter(pos) then pickup.cancel("Go to Winter Wonderland"); return end
        local now=ctx.clock()
        if landing and ctx.distance(pos,landing)>12 then
            defer(target,now,"Position changed. Pickup cancelled.")
            return
        end
        local current,nearest,best,delayed
        for _,g in ipairs(ctx.gifts()) do
            if selected[g.kind] and ctx.inWinter(g.pos) then
                local distance=ctx.distance(pos,g.pos)
                if target and target.key==g.key and target.prompt==g.prompt and target.kind==g.kind then
                    current=g
                elseif not target and distance<=ctx.range() then
                    if (ignored[g.key] or 0)>now then delayed=true
                    elseif g.enabled and (not best or distance<best) then
                        nearest,best=g,distance
                    end
                end
            end
        end
        if target and not current then
            pickup.cancel(if home then "Returning to starting spot" else "Checking for more gifts")
            return
        end
        if confirmBy then
            if held and now>=releaseAt then release() end
            if now>=confirmBy then defer(current,now,"Pickup unconfirmed. Check bag space or daily limit.") end
            return
        end
        local g=current or nearest
        if not g then
            pickup.note=if delayed then "Waiting to retry selected gifts" else "Waiting for selected gifts"
            return
        end
        local distance=ctx.distance(pos,g.pos)
        if not target then
            local spot
            if distance>g.radius*0.95 then
                spot=ctx.landing(actor,g)
                if not spot or not ctx.inWinter(spot.Position) or ctx.distance(spot.Position,g.pos)>g.radius*0.95 then
                    defer(g,now,"No clear landing beside "..g.kind.." Present")
                    return
                end
            end
            ctx.takeWalk()
            pickup.busy,owner,target=true,actor,table.clone(g)
            if spot then
                home,landing,arriveAt=frame,spot.Position,now+0.2
                pickup.note="Teleporting to "..g.kind.." Present"
                if not ctx.pivot(actor,spot) then defer(g,now,"Teleport unavailable") end
                return
            end
        end
        -- Only interact with the original prompt after arriving in its normal range.
        if arriveAt and now<arriveAt then return end
        if not g.enabled or distance>g.radius then
            if not arriveAt or now>=arriveAt+1 then defer(g,now,"Pickup prompt unavailable") end
            return
        end
        pickup.note="Picking up "..g.kind.." Present"
        local duration=math.max(g.duration+0.08,0.12)
        held,releaseAt,confirmBy=g.prompt,now+duration,now+duration+2.5
        ctx.press(g.prompt)
    end
    return pickup
end
-- END GIFT PICKUP
    end)()
    local function inWinter(pos)
        local low,high=christmasConfig.MAP_MIN,christmasConfig.MAP_MAX
        return pos.X>=low.X and pos.X<=high.X and pos.Y>=low.Y and pos.Y<=high.Y
            and pos.Z>=low.Z and pos.Z<=high.Z
    end
    local function gifts()
        local result={}
        local folder=workspace:FindFirstChild("XmasMyPresents")
        if not folder then return result end
        for _,model in ipairs(folder:GetChildren()) do
            local prompt=model:FindFirstChild("PickUp",true)
            if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Parent
                or prompt.MaxActivationDistance<=0 or prompt.ObjectText=="" then continue end
            local holder=prompt.Parent
            local pos
            if holder:IsA("Attachment") then pos=holder.WorldPosition
            elseif holder:IsA("BasePart") then pos=holder.Position
            elseif holder:IsA("Model") then pos=holder:GetPivot().Position end
            if pos then
                table.insert(result,{key=model,kind=giftKind(model,prompt),pos=pos,prompt=prompt,
                    enabled=prompt.Enabled,radius=prompt.MaxActivationDistance,duration=prompt.HoldDuration})
            end
        end
        return result
    end
    local function landing(h,g)
        local root=h.RootPart
        if not root then return nil end
        local ray,box=RaycastParams.new(),OverlapParams.new()
        for _,params in ipairs({ray,box}) do
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={h.Parent}
            params.RespectCanCollide=true
        end
        box.MaxParts=1
        local leg=h.Parent:FindFirstChild("Left Leg")
        local height=root.Size.Y/2+h.HipHeight+(if leg and leg:IsA("BasePart") then leg.Size.Y else 0)
        local offset=math.min(4,g.radius*0.7)
        -- Look for a clear, supported spot beside the present, never on top of it.
        for i=0,7 do
            local angle=i*math.pi/4
            local from=g.pos+Vector3.new(math.cos(angle)*offset,4,math.sin(angle)*offset)
            local hit=workspace:Raycast(from,Vector3.new(0,-10,0),ray)
            if not hit or hit.Normal.Y<0.7 or hit.Position.Y>g.pos.Y+1.5
                or hit.Instance==g.key or hit.Instance:IsDescendantOf(g.key) then continue end
            local at=hit.Position+Vector3.new(0,height+0.15,0)
            if not inWinter(at) or (at-g.pos).Magnitude>g.radius*0.95 then continue end
            local facing=CFrame.lookAt(at,Vector3.new(g.pos.X,at.Y,g.pos.Z))
            if #workspace:GetPartBoundsInBox(facing,Vector3.new(3,4.5,2.5),box)==0 then return facing end
        end
    end
    giftPickup=create({
        clock=os.clock, gifts=gifts, inWinter=inWinter, takeWalk=cancelWalk,
        landing=landing,
        range=function() return espRange end,
        selected=function() return selectedGiftTypes end,
        avatar=function()
            local char=player.Character
            local h=char and char:FindFirstChildOfClass("Humanoid")
            local root=char and char:FindFirstChild("HumanoidRootPart")
            if h and root and h.Health>0 and not h.Sit then return h,root.Position,root.CFrame end
        end,
        distance=function(a,b) return (a-b).Magnitude end,
        pivot=function(h,frame)
            local char,root=h.Parent,h.RootPart
            if not char or char~=player.Character or not root or h.Health<=0 or h.Sit then return false end
            local offset=root.CFrame:ToObjectSpace(char:GetPivot())
            h:Move(Vector3.zero)
            char:PivotTo(frame*offset)
            return true
        end,
        press=function(p) p:InputHoldBegin() end,
        release=function(p) if p.Parent then p:InputHoldEnd() end end
    })
    pickupOption:OnChanged(function(value)
        giftPickup.enable(value==true)
        pickupSummary:SetDesc(giftPickup.note)
        pickupSummary.LastSummary=giftPickup.note
    end)
    table.insert(cleanupTasks,function() giftPickup.enable(false) end)
end
local function giftScreenPosition(camera, worldPosition)
    local point, visible = camera:WorldToViewportPoint(worldPosition)
    local viewport = camera.ViewportSize
    local center = viewport / 2
    local position = Vector2.new(point.X, point.Y)
    if not visible then
        local direction = position - center
        if point.Z <= 0 then direction = -direction end
        if direction.Magnitude < 0.01 then direction = Vector2.new(0, -1) end
        local half = Vector2.new(math.max(20, center.X - 85), math.max(20, center.Y - 55))
        local scale = math.min(half.X / math.max(0.01, math.abs(direction.X)),
            half.Y / math.max(0.01, math.abs(direction.Y)))
        position = center + direction * scale
    end
    return position, visible
end
local function renderGiftESP()
    setthreadidentity(8)
    local folder = workspace:FindFirstChild("XmasMyPresents")
    local camera = workspace.CurrentCamera
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local seen = {}
    local available, matched, drawn = 0, 0, 0
    local byType = {}
    if folder then
        for _, gift in ipairs(folder:GetChildren()) do
            local part = gift:FindFirstChild("Box", true)
            if not part or not part:IsA("BasePart") then
                part = if gift:IsA("BasePart") then gift else gift:FindFirstChildWhichIsA("BasePart", true)
            end
            if part then
                local kind = giftKind(gift)
                available += 1
                byType[kind] = (byType[kind] or 0) + 1
                local distance = if root then (root.Position - part.Position).Magnitude else math.huge
                if selectedGiftTypes[kind] then
                    matched += 1
                    if espEnabled and camera and distance <= espRange then
                        seen[gift] = true
                        drawn += 1
                        local mark = giftMarks[gift]
                        if not mark then
                            local text = Drawing.new("Text")
                            text.Size, text.Center, text.Outline = 18, true, true
                            local line = Drawing.new("Line")
                            line.Thickness = 1.5
                            mark = {text = text, line = line}
                            giftMarks[gift] = mark
                        end
                        local position, onScreen = giftScreenPosition(camera, part.Position)
                        local color = giftColors[kind]
                        mark.text.Color, mark.line.Color = color, color
                        mark.text.Text = kind .. " Present"
                            .. (if espDistance then string.format(" | %d studs", math.floor(distance)) else "")
                            .. (if onScreen then "" else " >>")
                        mark.text.Position = position - Vector2.new(0, 22)
                        mark.text.Visible = true
                        mark.line.From = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y - 40)
                        mark.line.To = position
                        mark.line.Visible = espTracers
                    end
                end
            end
        end
    end
    for gift, mark in pairs(giftMarks) do
        if not seen[gift] then
            removeGiftMark(mark)
            giftMarks[gift] = nil
        end
    end
    espState = {available = available, matched = matched, drawn = drawn, byType = byType}
    local counts = {}
    for _, kind in ipairs(giftTypes) do
        if byType[kind] then table.insert(counts, kind .. ": " .. tostring(byType[kind])) end
    end
    local summary = string.format("%s | Available: %d | Selected types: %d | Marked: %d",
        if espEnabled then "ON" else "OFF", available, matched, drawn)
    if #counts > 0 then summary ..= "\n" .. table.concat(counts, " | ") end
    if available == 0 then summary ..= "\nNo collectible gifts currently loaded." end
    if summary ~= giftSummary.LastSummary then
        giftSummary.LastSummary = summary
        giftSummary:SetDesc(summary)
    end
end

-- Weather rarity tiers come from the game's weather store. Buffs come only from observed server data.
phase = "Weather"
do
    local client = importModule(modules.WeatherClient_client)
    local http = game:GetService("HttpService")
    local path = "CardChronicles/MultiBoss/" .. tostring(player.UserId) .. "/weather-observed.json"
    local catalog = {
        {"Resurrected", 7.5}, {"Manga", 6.5}, {"Graveyard", 6}, {"Celestial's Domain", 5.5},
        {"Novel", 5}, {"Great Cataclysm", 4.5}, {"Nebula", 4}, {"Blizzard", 3.5},
        {"ENSHROUDING VEIL", 3.25}, {"Inferno", 3}, {"Sunshower", 2.75}, {"Blood Rain", 2.5}, {"Sandstorm", 2}, {"Rain", 1}, {"Clear", 0}
    }
    local function normalize(value)
        local key = tostring(value or "Clear"):lower():gsub("[^%w]", "")
        return if key == "none" or key == "default" or key == "" then "clear" else key
    end
    weatherTools.normalize = normalize
    for _, row in ipairs(catalog) do weatherTools.rows[normalize(row[1])] = {name = row[1], tier = row[2]} end
    local veil=weatherTools.rows.enshroudingveil
    veil.luckMult,veil.luckBonusPct,veil.borderBonusPct=3,0,2.75
    pcall(function()
        if isfile(path) then
            for key, row in pairs(http:JSONDecode(readfile(path))) do
                if type(row) == "table" and type(row.name) == "string" then
                    local target = weatherTools.rows[key] or {name = row.name}
                    for _, field in ipairs({"luckMult", "luckBonusPct", "borderBonusPct"}) do target[field] = tonumber(row[field]) end
                    weatherTools.rows[key] = target
                end
            end
        end
    end)
    local function values()
        local rows = {}
        for _, row in pairs(weatherTools.rows) do table.insert(rows, row) end
        local field = ({["Luck multiplier"] = "luckMult", ["Luck bonus"] = "luckBonusPct", ["Border bonus"] = "borderBonusPct"})[weatherTools.sort] or "tier"
        table.sort(rows, function(a, b)
            local av, bv = tonumber(a[field]) or -1, tonumber(b[field]) or -1
            if av ~= bv then return av > bv end
            if (a.tier or -1) ~= (b.tier or -1) then return (a.tier or -1) > (b.tier or -1) end
            return a.name < b.name
        end)
        local result = {}
        for _, row in ipairs(rows) do table.insert(result, row.name) end
        return result
    end
    weatherTools.values = values
    local function buffText(row)
        if not row or row.luckMult == nil then return "Buff not observed yet" end
        return string.format("%gx Luck | +%g%% Luck | +%g%% Border Chance", row.luckMult, row.luckBonusPct or 0, row.borderBonusPct or 0)
    end
    local infiniteSummary = weatherTab:AddParagraph({Title = "Current Infinite", Content = "Loading weather and floor..."})
    local endOption = weatherTab:AddToggle("CCInfiniteAutoEnd", {
        Title = "Auto end Infinite", Description = "End only Infinite slots when selected weather is active and the current floor reaches the minimum.", Default = false
    })
    function infiniteTools.audit(event)
        local ok,err=pcall(function()
            local folder="CardChronicles/MultiBoss/"..player.UserId
            for _,dir in ipairs({"CardChronicles","CardChronicles/MultiBoss",folder}) do
                if not isfolder(dir) then makefolder(dir) end
            end
            local path=folder.."/infinite-toggle.log"
            local old=if isfile(path) then readfile(path) else ""
            if #old>32000 then old=old:sub(-24000):gsub("^[^\n]*\n","") end
            local slot=infiniteTools.slots[1]
            local line=("%s v%s %s | end=%s min=%s floor=%s weather=%s"):format(
                os.date("!%Y-%m-%dT%H:%M:%SZ"),SCRIPT_VERSION,event,tostring(infiniteTools.enabled),
                tostring(infiniteTools.minFloor),tostring(slot and slot.floor),tostring(infiniteTools.weather))
            writefile(path,old..line.."\n")
        end)
        if not ok then warn("[CC Infinite audit] "..tostring(err)) end
    end
    endOption:OnChanged(function(value)
        local before=infiniteTools.enabled
        infiniteTools.enabled = value == true
        infiniteTools.audit(("Auto end %s -> %s (%s)"):format(tostring(before),tostring(value),
            infiniteTools.configSource or (complete and "toggle callback" or "initialization")))
    end)
    local minFloorOption = weatherTab:AddInput("CCInfiniteMinFloor", {
        Title = "Minimum floor to end", Default = "100", Numeric = true, Finished = true
    })
    minFloorOption:OnChanged(function(value)
        local number = tonumber(value)
        infiniteTools.minFloor = if number and number == number and number < math.huge then math.max(1, math.floor(number)) else 100
    end)
    local endWeathers = weatherTab:AddDropdown("CCInfiniteEndWeathers", {
        Title = "End Infinite in weather", Values = values(), Multi = true, Default = {}
    })
    endWeathers:OnChanged(function(value) infiniteTools.weathers = table.clone(value) end)
    endWeathers._ccOrder = table.concat(values(), "\n")
    table.insert(weatherTools.dropdowns, endWeathers)
    local function rendererStates()
        assert(type(getupvalues) == "function", "Executor cannot read Infinite state")
        for _, value in pairs(getupvalues(fightRenderer.HasFight)) do
            if type(value) == "table" then
                for slot = 1, 2 do
                    local state = value[slot]
                    if type(state)=="table" and state.fightId and (state.isInfiniteMode or state.fightType=="tournament") then return value end
                end
            end
        end
        return {}
    end
    local rollToggle=weatherTab:AddToggle("CCInfiniteAutoRoll",{
        Title="Auto roll weather",Default=false,
        Description="Uses server-wide Weather Potions even with Auto end OFF. Pauses on target weather. Only Auto end can end the run."})
    local rollFloor=weatherTab:AddInput("CCInfiniteRollFloor",{
        Title="Start rolling at floor",Default="100",Numeric=true,Finished=true})
    local rollBatch=weatherTab:AddInput("CCInfiniteRollBatch",{
        Title="Pots per roll",Default="1",Numeric=true,Finished=true})
    local rollMax=weatherTab:AddInput("CCInfiniteRollMax",{
        Title="Max pots per Infinite run (0 = no spending)",Default="0",Numeric=true,Finished=true})
    local rollTargets=weatherTab:AddDropdown("CCInfiniteRollWeathers",{
        Title="Roll targets (also used by Auto end from roll floor)",Values=values(),Multi=true,Default={}})
    rollTargets._ccOrder=table.concat(values(),"\n")
    table.insert(weatherTools.dropdowns,rollTargets)
    local rollSummary=weatherTab:AddParagraph({Title="Weather roll status",Content="Off"})
    local makeRoll=(function()
-- BEGIN INFINITE WEATHER
-- Infinite changes fightId every floor. Track a run by slot and floor progression.
return function(ctx)
    local runs={}
    local function number(value,min,max)
        local n=tonumber(value)
        if n and n>=min and n<=max and n%1==0 then return n end
    end
    local function selected(list,key)
        for name,on in pairs(list or {}) do
            if on and ctx.normalize(name)==key then return true end
        end
        return false
    end
    local function track(slot,state,now)
        local r=runs[slot]
        if not r then
            r=ctx.load(slot) or {used=0}
            runs[slot]=r
        end
        if not state then
            if not ctx.transition(slot) then r.missing=r.missing or now else r.missing=nil end
            return r
        end
        local floor=tonumber(state.floor)
        if not floor or floor<1 then return r end
        local changed=state.fightId~=r.id
        if changed and r.floor and (r.finished or floor<r.floor or
            (floor==r.floor and r.missing and now-r.missing>=4)) then
            r={used=0}
            runs[slot]=r
        end
        r.missing=nil
        if changed or floor~=r.floor then
            r.start=r.start or now
            r.first=r.first or floor
            r.floor,r.id=floor,state.fightId
            ctx.save(slot,r)
        end
        return r
    end
    local function finish(slot,state,reason)
        if not state or not state.isInfiniteMode or not state.fightId or not tonumber(state.floor) then return end
        local now=ctx.now()
        local r=track(slot,state,now)
        if r.finished or not r.start then return end
        r.finished=true
        r.pending=nil
        ctx.save(slot,r)
        ctx.record({slot=slot,started=r.start,ended=now,first=r.first,floor=r.floor,
            reason=reason,weather=ctx.weather(),pots=r.used})
    end
    local function update(opts,states)
        local now,key=ctx.now(),ctx.weather()
        local ends,eligible,lines={},{},{}
        local start=number(opts.start,1,1e12)
        local batch=number(opts.batch,1,1e12)
        local max=number(opts.max,1,1e12)
        local rolling=opts.roll
        local matched=false
        local waiting
        local balance
        if rolling then balance=ctx.stock() end
        for slot=1,2 do
            local state=states[slot]
            if state and not state.isInfiniteMode then state=nil end
            local r=track(slot,state,now)
            if r.pending and rolling then
                local p=r.pending
                local charged=balance and balance<=p.before-p.amount
                local synced=key~=p.key or ctx.weatherAt()>=p.sent
                if charged and now-p.sent>=2 and (synced or now-p.sent>=6) then
                    r.pending=nil
                    ctx.save(slot,r)
                elseif state or now-p.sent<12 then
                    waiting=if now-p.sent>=12 then "No inventory confirmation • rolling paused"
                        else "Waiting for inventory and weather"
                end
            end
            if not state or not state.fightId or state.endRequested or r.finished then continue end
            local floor=tonumber(state.floor)
            if not floor or floor<1 then continue end
            local late=rolling and start and floor>=start
            if rolling then
                table.insert(lines,("Slot %d • %d / %s pots reserved this run"):format(slot,r.used,max or "—"))
            end
            if key=="unknown" or (rolling and not start) then continue end
            if selected(if late then opts.targets else opts.early,key) then
                if late then matched=true end
                if opts.enabled and floor>=opts.minFloor then ends[slot]=true end
            elseif late then
                table.insert(eligible,slot)
            end
        end
        local function done(msg)
            if rolling then
                table.insert(lines,"Weather Potions: "..tostring(balance or "unknown"))
            end
            table.insert(lines,msg)
            return ends,table.concat(lines,"\n")
        end
        if key=="unknown" then return done("Waiting for weather sync") end
        if not opts.roll then return done("Off") end
        if next(ends) then return done("Target reached • ending Infinite") end
        if matched then return done("Target weather active - rolling paused") end
        -- A weather notification can check Auto End immediately. Only the
        -- regular worker may spend potions, even during rapid weather changes.
        if opts.endOnly then return done("Checking weather") end
        if not start then return done("Enter a positive whole floor") end
        if not next(opts.targets or {}) then return done("Select at least one roll target") end
        if not batch then return done("Enter a positive whole number of pots per roll") end
        if not max then return done("Set a positive max per run to spend pots") end
        if #eligible==0 then return done("Waiting for Infinite floor "..start) end
        if waiting then return done(waiting) end
        if not balance or balance<1 then return done("No Weather Potions available or inventory not ready") end
        for _,slot in ipairs(eligible) do
            local r,state=runs[slot],states[slot]
            local amount=math.min(batch,max-r.used,balance)
            if amount<1 then continue end
            if not ctx.current(slot,state) or ctx.weather()~=key then return done("Rechecking battle and weather") end
            -- Reserve before sending. An ambiguous response must never spend
            -- the same allowance twice, including on a script reload.
            r.used+=amount
            r.pending={before=balance,amount=amount,key=key,sent=now}
            ctx.save(slot,r)
            local ok=pcall(ctx.send,amount)
            if not ok then return done("Roll request failed • waiting for confirmation") end
            return done(("Requested %d • slot %d now at %d / %d"):format(amount,slot,r.used,max))
        end
        return done("Max pots reached • waiting for target weather")
    end
    return update,finish
end
-- END INFINITE WEATHER
    end)()
    local weatherAt=0
    local function serverTime() return workspace:GetServerTimeNow() end
    local makeWeather=(function()
-- BEGIN WEATHER STATE
-- The game's limited-event panel can leave the last weather key cached.
-- Use its snapshot only to bootstrap; live sync/update packets supersede it.
return function(now,normalize)
    local key,active,revision="unknown",nil,0
    local function clear()
        if key~="clear" then revision+=1 end
        key,active="clear",nil
    end
    local function current()
        if active and active.expiresAt<=now() then clear() end
        return key,active,revision
    end
    local function receive(data,bootstrap)
        if bootstrap and key~="unknown" then return false end
        if type(data)~="table" then return false end
        if data.active==false then
            clear()
            return true
        end
        if not data.active or type(data.key)~="string" or data.key=="" then return false end
        local stamp=now()
        local remaining=tonumber(data.timeRemaining or data.duration)
        local expires=tonumber(data.expiresAt) or (remaining and stamp+remaining)
        if not expires then return false end
        local incoming=normalize(data.key)
        if expires<=stamp or incoming=="clear" or (remaining and remaining<=0) then
            if active and active.expiresAt>stamp and expires<active.expiresAt then return false end
            clear()
            return true
        end
        if key~=incoming or not active or math.abs(active.expiresAt-expires)>2 then
            revision+=1
        else
            expires=active.expiresAt
        end
        active=table.clone(data)
        active.expiresAt=expires
        key=incoming
        return true
    end
    return current,receive
end
-- END WEATHER STATE
    end)()
    local currentWeather,receiveWeather=makeWeather(serverTime,normalize)
    local function weatherKey() return (currentWeather()) end
    local function weatherLabel(key)
        if key=="unknown" then return "Syncing..." end
        local row=weatherTools.rows[key]
        return row and row.name or key
    end
    weatherTools.current=weatherKey
    weatherTools.label=weatherLabel
    local itemUI
    local function stock()
        if not itemUI then itemUI=importModule(modules.ItemUI_client) end
        for _,v in pairs(getupvalues(itemUI.ApplyItemSync)) do
            if type(v)=="table" and type(v.weather_potion)=="number" then
                return math.max(0,math.floor(v.weather_potion))
            end
        end
        return 0
    end
    do
        local createEvo=(function()
-- BEGIN EVO QUEST
-- One outstanding fight and one outstanding potion request at most.
return function(ctx)
    local self={enabled=false,done={},count=nil,note="Off",spent=0}
    local target="greatcataclysm"
    local order={"Meliodas","Geto","Zeref","Whitebeard","Aizen","GuyCrimson"}
    local extras={Meliodas="Sin of Gluttony",Geto="Salmon Sorcerer",Zeref="Wizard Saint",
        Whitebeard="Buddha Admiral",Aizen="The Thunderbolt"}
    local list,untilAt={},{}
    for _,folder in ipairs(order) do
        local chain=ctx.chains[folder]
        if chain then
            for i=1,#chain-1 do table.insert(list,{folder=folder,name=chain[i]}) end
            if extras[folder] then table.insert(list,{folder=folder,name=extras[folder]}) end
        end
    end
    local epoch,cursor,refresh,nextAction=0,0,0,0
    local fight,checking,potion,loaded
    local lastWeather,stableAt
    function self.enable(on)
        if self.enabled==on then return end
        epoch+=1
        self.enabled=on
        refresh=0
        if on then self.note="Checking Banshoman quest"; self.spent=0
        else self.note="Off" end
    end
    function self.result(r)
        if not fight or type(r)~="table" then return end
        if r.minibossCardName and r.minibossCardName~=fight.name then return end
        if r.border and r.border~="Chronicle" then return end
        if not r.rejected and (r.minibossCardName~=fight.name or type(r.won)~="boolean") then return end
        local name=fight.name
        local now=ctx.now()
        fight=nil
        ctx.release()
        if r.rejected then
            local locked=r.reason=="cant_fight_border" or r.reason=="invalid_border" or r.reason=="progression"
            untilAt[name]=now+math.max(3,tonumber(r.remaining) or (if locked then 300 else 8))
            self.note=name.." | "..tostring(r.reason or "Rejected")
        elseif r.won then
            checking={name=name,before=self.count,at=now}
            self.note="Checking Soul Essence: "..name
            refresh=0
        else
            untilAt[name]=now+15
            self.note="Lost: "..name
        end
        nextAction=now+0.8
    end
    local function sync(token)
        local row=ctx.quest()
        if epoch~=token or not ctx.live() then return false end
        assert(row and row.key=="banshoman","Quest sync unavailable")
        local n=tonumber(row.n)
        local finished=row.owned==true or (tonumber(row.step) or 0)>1 or (row.step==1 and n and n>=5)
        if finished then n=5 end
        if not finished and (row.status~="step" or row.step~=1) then
            self.note="Start the Banshoman Soul Essence quest first"
            return false
        end
        assert(n and n>=0 and n<=5,"Invalid quest progress")
        if not loaded then
            local saved=ctx.load()
            if saved and saved.count<=n then self.done=saved.done end
            loaded=true
        end
        if self.count and n<self.count then self.note="Waiting for quest sync"; return false end
        self.count=n
        if checking then
            if n==checking.before+1 then
                self.done[checking.name]=true
                ctx.save(n,self.done)
            elseif n==checking.before and ctx.now()-checking.at<3 then
                self.note="Confirming progress: "..checking.name
                return false
            end
            checking=nil
        end
        if finished then
            ctx.stop()
            self.note="Soul Essence complete | 5/5"
            return false
        end
        refresh=ctx.now()+10
        return true
    end
    function self.tick()
        local token=epoch
        local now=ctx.now()
        if not self.enabled or not ctx.live() or now<nextAction then return end
        if fight then
            if now-fight.at<150 then return end
            untilAt[fight.name]=now+15
            fight=nil
            ctx.release()
            refresh=0
        end
        if now>=refresh or checking then
            nextAction=now+1
            if not sync(token) then
                if not checking and token==epoch then nextAction=ctx.now()+8 end
                return
            end
        end
        now=ctx.now()
        local key=ctx.weather()
        if key~=lastWeather then lastWeather=key; stableAt=now+1 end
        if potion and ctx.stock()<=potion.before-potion.amount and now-potion.at>=2
            and (ctx.weatherAt()>=potion.at or key~=potion.key) then potion=nil end
        if key==target then
            if not ctx.free() then self.note="Waiting for a free battle slot"; return end
            for _=1,#list do
                cursor=cursor%#list+1
                local b=list[cursor]
                if not self.done[b.name] and (untilAt[b.name] or 0)<=now then
                    if epoch~=token or not ctx.live() or ctx.weather()~=target then return end
                    fight={name=b.name,at=now}
                    self.note="Chronicle | "..b.name
                    ctx.start(b.folder,b.name,"Chronicle")
                    return
                end
            end
            self.note="Waiting for Chronicle cooldowns or unlocks"
            return
        end
        local tier=ctx.tier(key)
        if not tier or tier>ctx.tier(target) or key=="enshroudingveil" then
            self.note="Rolling paused | protected or unknown weather"
            return
        end
        if potion then self.note="Waiting for inventory and weather confirmation"; return end
        local amount=tonumber(ctx.batch())
        if not amount or amount<1 or amount%1~=0 then self.note="Enter a positive whole number of pots"; return end
        local balance=ctx.stock()
        if balance<amount then self.note="Not enough Weather Potions for a full roll"; return end
        if not ctx.canRoll() or now<stableAt then self.note="Waiting for weather sync"; return end
        if epoch~=token or not ctx.live() or ctx.weather()~=key then return end
        potion={before=balance,amount=amount,key=key,at=now}
        self.spent+=amount
        self.note="Requested "..amount.." Weather Potions"
        ctx.roll(amount)
    end
    return self
end
-- END EVO QUEST
        end)()
        local toggle=evoTab:AddToggle("CCAutoEvoQuest",{Title="Auto Evo Quest",Default=false,
            Description="Banshoman | Roll for Great Cataclysm, then fight Chronicle minibosses. Uses server-wide pots until 5/5 or switched off. Pauses Infinite rolls."})
        local batch=evoTab:AddInput("CCEvoPots",{Title="Pots per roll",Default="1",Numeric=true,Finished=true})
        local status=evoTab:AddParagraph({Title="Soul Essence",Content="Off"})
        evoTab:AddParagraph({Title="Protected weather",Content="Resurrected, Manga, Graveyard, Celestial's Domain, Novel, Enshrouding Veil and unknown weather. Rolling resumes when safe."})
        local file="CardChronicles/MultiBoss/"..player.UserId.."/evo-souls.json"
        local function live() return alive and complete and not Kamio.Unloaded end
        local function free()
            if bossTickets.lock or event.namesStarting or (event.pending and event.pending.starting) or (pending and (pending.starting or pending.mini)) then return false end
            if enabled and sealed.selected and not pending and os.clock()>=sealed.nextAt
                and (event.evoFreeUntil or 0)<os.clock() then return false end
            return notifications.CanStartFight()
        end
        local evo=createEvo({
            chains=importModule(RS.Shared.WorldFightProgression).CHAIN_BY_FOLDER,
            live=live,now=serverTime,weather=weatherKey,stock=stock,free=free,
            weatherAt=function() return weatherAt end,
            tier=function(k) local row=weatherTools.rows[k]; return row and row.tier end,
            batch=function() return batch.Value end,
            canRoll=function() return serverTime()>=(weatherTools.potLock or 0) end,
            roll=function(amount)
                weatherTools.potLock=serverTime()+3
                packets.ItemUseRequest:Fire({itemId="weather_potion",useCount=amount})
            end,
            quest=function()
                local data=packets.CardEvoGetState:Fire()
                for _,v in pairs(data and data.rows or {}) do if v.key=="banshoman" then return v end end
            end,
            load=function()
                if isfile(file) then
                    local v=http:JSONDecode(readfile(file))
                    if type(v.count)=="number" and type(v.done)=="table" then return v end
                end
            end,
            save=function(n,done)
                for _,dir in ipairs({"CardChronicles","CardChronicles/MultiBoss","CardChronicles/MultiBoss/"..player.UserId}) do
                    if not isfolder(dir) then makefolder(dir) end
                end
                writefile(file,http:JSONEncode({count=n,done=done}))
            end,
            start=function(folder,name,border)
                local request={}
                event.evoStarting=request
                event.evoMiniUntil=os.clock()+150
                task.delay(4,function() if event.evoStarting==request then event.evoStarting=false end end)
                packets.MiniBossFightRequest:Fire(folder,name,border)
            end,
            release=function() event.evoStarting=false; event.evoMiniUntil=nil end,
            stop=function() toggle:SetValue(false) end,
        })
        weatherTools.evo=evo
        toggle:OnChanged(function(on) evo.enable(on==true) end)
        table.insert(connections,packets.MiniBossFightResult.OnClientEvent:Connect(function(r)
            if alive and not Kamio.Unloaded then evo.result(r) end
        end))
        task.spawn(function()
            local last
            while alive and not Kamio.Unloaded do
                task.wait(if evo.enabled then 0.5 else 1)
                if not live() then continue end
                setthreadidentity(8)
                local ok,err=pcall(evo.tick)
                if not live() then break end
                if not ok then evo.note="Retry: "..tostring(err):sub(1,100) end
                local names={}
                for name in pairs(evo.done) do table.insert(names,name) end
                table.sort(names)
                local text=("Banshoman: %s/5 | %s | Pots requested: %d\n%s\nConfirmed: %s"):format(
                    tostring(evo.count or "?"),weatherLabel(weatherKey()),evo.spent,evo.note,
                    if #names==0 then "None recorded" else table.concat(names,", "))
                if text~=last then status:SetDesc(text); last=text end
                if not ok then task.wait(5) end
            end
        end)
    end
    local recordRun
    local rollUpdate,finishRun=makeRoll({
        record=function(row) recordRun(row) end,
        now=serverTime,weather=weatherKey,normalize=normalize,
        weatherAt=function() return weatherAt end,
        stock=function()
            local ok,n=pcall(stock)
            if ok then return n end
        end,
        transition=function(slot) return fightRenderer.IsExpectingNextFloor(slot) end,
        load=function(slot)
            local saved=player:GetAttribute("_CCInfPots"..slot)
            if saved then return http:JSONDecode(saved) end
        end,
        save=function(slot,r)
            player:SetAttribute("_CCInfPots"..slot,http:JSONEncode(r))
        end,
        current=function(slot,state)
            local now=rendererStates()[slot]
            return alive and complete and not Kamio.Unloaded and rollToggle.Value
                and not weatherTools.evo.enabled and serverTime()>=(weatherTools.potLock or 0)
                and now==state and now.isInfiniteMode and not now.endRequested and fightRenderer.HasFight(slot)
        end,
        send=function(amount)
            weatherTools.potLock=serverTime()+3
            packets.ItemUseRequest:Fire({itemId="weather_potion",useCount=amount})
        end,
    })
    local makeEnd = (function()
-- BEGIN INFINITE END
-- Both the automatic and confirmed manual paths must still refer to the same battle.
return function(ctx)
    local nextTry = {}
    local function current(slot, state, id)
        return ctx.alive() and type(state) == "table" and id ~= nil and state.fightId == id
            and state.isInfiniteMode == true and not state.endRequested
            and ctx.read()[slot] == state and ctx.active(slot)
    end
    local function request(slot, state, id, reason)
        if not current(slot, state, id) then return false, "Battle changed or already ending." end
        if (nextTry[slot] or 0) > os.clock() then return false, "Please wait before trying again." end
        nextTry[slot] = os.clock() + 10
        state.endRequested = true
        local sent = pcall(ctx.send, slot)
        if not sent then
            state.endRequested = false
            return false, "End request failed. Check the battle before retrying."
        end
        -- A UI cleanup error must not trigger another end request.
        if ctx.ended then pcall(ctx.ended,slot,state,reason or "Manual end") end
        pcall(function()
            if ctx.alive() and ctx.read()[slot] == state and state.fightId == id then
                ctx.cancel(slot)
                if ctx.read()[slot] == state and state.fightId == id then ctx.close(slot) end
            end
        end)
        return true, "End requested: slot " .. slot .. ", floor " .. tostring(state.floor or "?")
    end
    local function prompt()
        local states = ctx.read()
        local buttons, lines = {}, {}
        for slot = 1, 2 do
            local state = states[slot]
            local id = type(state) == "table" and state.fightId
            if id and current(slot, state, id) then
                local chosen = slot
                table.insert(lines, "Slot " .. chosen .. " | Floor " .. tostring(state.floor or "?"))
                table.insert(buttons, {Title = "End slot " .. chosen, Callback = function()
                    if not ctx.alive() then return end
                    local _, message = request(chosen, state, id)
                    ctx.notify(message)
                end})
            end
        end
        if #buttons == 0 then ctx.notify("No active Infinite battle to end."); return end
        table.insert(buttons, {Title = "Cancel", Callback = function() end})
        ctx.dialog({Title = "End Infinite?", Content = table.concat(lines, "\n")
            .. "\nEnd the selected run now, regardless of weather or minimum floor?", Buttons = buttons})
    end
    return request, prompt
end
-- END INFINITE END
    end)()
    local function endNotice(message)
        Kamio:Notify({Title = "End Infinite", Content = message, Duration = 5})
    end
    local endRun, promptEnd = makeEnd({
        ended=finishRun,
        alive = function() return alive and not Kamio.Unloaded end,
        read = rendererStates, active = fightRenderer.HasFight,
        send = function(slot) packets.FightEndRequest:Fire(slot) end,
        cancel = function(slot) importModule(modules.FightQueuePlayer).Cancel(slot) end,
        close = function(slot) fightRenderer.Close(slot) end,
        notify = endNotice, dialog = function(options) window:Dialog(options) end,
    })
    weatherTab:AddButton({Title = "End Infinite", Description = "Confirm the slot and floor before ending.",
        Callback = function()
            setthreadidentity(8)
            if not pcall(promptEnd) then endNotice("Could not read Infinite. No end request sent.") end
        end})
    do
        local initHistory=(function()
-- BEGIN INFINITE HISTORY
-- Observe terminal events before the renderer clears the slot. A win
-- transitions to a new fightId and is still part of the same Infinite run.
return function(ctx)
    local renderer=ctx.renderer
    local rows={}
    local ok,prior=pcall(ctx.load)
    if ok and type(prior)=="table" then
        for _,r in ipairs(prior) do
            if type(r)=="table" and type(r.floor)=="number" and type(r.started)=="number"
                and type(r.ended)=="number" and type(r.reason)=="string" and #rows<20 then
                table.insert(rows,r)
            end
        end
    end
    local expanded=false
    local saved=ok
    local function render()
        local lines={}
        for i=1,math.min(#rows,if expanded then 20 else 5) do
            local r=rows[i]
            local secs=math.max(0,math.floor(r.ended-r.started))
            local time=os.date("!%d %b %H:%M:%S",math.floor(r.ended)+7*3600)
            local elapsed=("%02d:%02d:%02d"):format(math.floor(secs/3600),math.floor(secs/60)%60,secs%60)
            if (r.first or 1)>1 then elapsed..=" tracked from floor "..r.first end
            table.insert(lines,("%s • %s • Floor %d\n%s • %s • %d pots reserved"):format(
                time,r.reason,r.floor,elapsed,ctx.label(r.weather),r.pots or 0))
        end
        if #rows==0 then table.insert(lines,"No completed Infinite runs recorded yet.") end
        if not saved then table.insert(lines,"History file unavailable • session only") end
        ctx.render(table.concat(lines,"\n"))
    end
    local function record(row)
        table.insert(rows,1,row)
        if #rows>20 then table.remove(rows) end
        ctx.defer(function()
            if ok then saved=pcall(ctx.save,rows) end
            if ctx.alive() then render() end
        end)
    end
    local function capture(slot,event,closing)
        if not ctx.alive() then return end
        local state=ctx.read()[slot]
        if not state or not state.fightId then return end
        if event and event.fightId and event.fightId~=state.fightId then return end
        -- Share the pre-close snapshot without wrapping the renderer twice.
        if not closing and state.fightType=="tournament" and event and event.winner=="p2"
            and ctx.results and ctx.results.defeat then
            ctx.results.defeat(state)
            return
        end
        if not state.isInfiniteMode then return end
        if state.endRequested then
            ctx.finish(slot,state,"Manual end")
        elseif not closing and event and event.winner and event.winner~="p1" then
            ctx.finish(slot,state,if event.winner=="p2" then "Loss" else "Ended")
        end
    end
    local onEnd,close=renderer.OnFightEnd,renderer.Close
    local function observedEnd(slot,event,...)
        pcall(capture,slot,event,false)
        return onEnd(slot,event,...)
    end
    local function observedClose(slot,...)
        pcall(capture,slot,nil,true)
        return close(slot,...)
    end
    table.insert(ctx.cleanup,function()
        if renderer.OnFightEnd==observedEnd then renderer.OnFightEnd=onEnd end
        if renderer.Close==observedClose then renderer.Close=close end
    end)
    renderer.OnFightEnd=observedEnd
    renderer.Close=observedClose
    render()
    return record,function() expanded=not expanded; render() end
end
-- END INFINITE HISTORY
        end)()
        local folder="CardChronicles/MultiBoss/"..player.UserId
        local historyPath=folder.."/infinite-history.json"
        local summary=weatherTab:AddParagraph({Title="Infinite history • end time (UTC+7)",Content="Loading"})
        local expand
        recordRun,expand=initHistory({
            renderer=fightRenderer,read=rendererStates,finish=finishRun,cleanup=cleanupTasks,results=tournamentResults,
            alive=function() return alive and not Kamio.Unloaded end,
            defer=function(fn) task.defer(function() setthreadidentity(8); fn() end) end,
            label=function(key)
                local row=weatherTools.rows[normalize(key)]
                return if row then row.name else tostring(key or "Clear")
            end,
            render=function(text) summary:SetDesc(text) end,
            load=function()
                if isfile(historyPath) then return http:JSONDecode(readfile(historyPath)) end
                return {}
            end,
            save=function(rows)
                for _,dir in ipairs({"CardChronicles","CardChronicles/MultiBoss",folder}) do
                    if not isfolder(dir) then makefolder(dir) end
                end
                writefile(historyPath,http:JSONEncode(rows))
            end,
        })
        weatherTab:AddButton({Title="Show 5 / 20 recent runs",Callback=expand})
    end
    local function updateInfinite(endOnly)
        local weather,activeWeather = currentWeather()
        infiniteTools.weather = weatherLabel(weather)
        local states = rendererStates()
        local lines = {"Weather: " .. infiniteTools.weather}
        if activeWeather then
            lines[1]..=(" • %ds left"):format(math.max(0,math.ceil(activeWeather.expiresAt-serverTime())))
        end
        local slots,active = {},{}
        for slot = 1, 2 do
            local state = states[slot]
            if type(state) == "table" and state.isInfiniteMode == true and fightRenderer.HasFight(slot) then
                active[slot]=state
                slots[slot] = {floor = tonumber(state.floor), fightId = state.fightId}
                table.insert(lines, "Slot " .. slot .. " | Infinite floor: " .. tostring(state.floor or "Unknown"))
            end
        end
        infiniteTools.slots = slots
        local ends,report=rollUpdate({
            enabled=complete and infiniteTools.enabled,minFloor=infiniteTools.minFloor,early=infiniteTools.weathers,
            roll=complete and rollToggle.Value,start=rollFloor.Value,batch=rollBatch.Value,max=rollMax.Value,targets=rollTargets.Value,
            endOnly=endOnly or weatherTools.evo.enabled,
        },active)
        if not endOnly or next(ends) then rollSummary:SetDesc(if weatherTools.evo.enabled and rollToggle.Value then "Rolling paused by Evo Quest" else report) end
        infiniteTools.note = if not infiniteTools.enabled then "Off" else if next(slots) then "Waiting for selected weather and minimum floor" else "Waiting for Infinite"
        for slot = 1, 2 do
            local state = states[slot]
            if ends[slot] and alive and infiniteTools.enabled and weatherKey()==weather then
                local _, message = endRun(slot, state, state.fightId,"Auto end")
                infiniteTools.note = message
            end
        end
        if not next(slots) then table.insert(lines, "No active Infinite battle") end
        table.insert(lines, "Auto end: " .. infiniteTools.note .. " | Minimum floor: " .. infiniteTools.minFloor)
        infiniteSummary:SetDesc(table.concat(lines, "\n"))
    end
    local updating=false
    local function checkInfinite(endOnly)
        if updating or not alive or Kamio.Unloaded then return end
        setthreadidentity(8)
        updating=true
        local ok=pcall(updateInfinite,endOnly)
        updating=false
        if not ok then
            infiniteTools.note = "Infinite state unavailable; no end request sent"
            infiniteSummary:SetDesc(infiniteTools.note)
        end
    end
    task.spawn(function()
        while alive and not Kamio.Unloaded do
            checkInfinite(false)
            task.wait(1)
        end
    end)
    local details = weatherTab:AddParagraph({Title = "Weather rarity / buffs", Content = "Loading"})
    weatherTab:AddParagraph({Title = "Weather sorting", Content = "Highest first. Rarity uses the game's tier ranking, not an exact spawn probability. Buff sorting uses observed server values; unknown values are last. Limited events are separate from weather."})
    local function refresh()
        setthreadidentity(8)
        local names = values()
        local lines = {}
        for _, name in ipairs(names) do
            local row = weatherTools.rows[normalize(name)]
            table.insert(lines, name .. " | " .. (if row.tier then "Tier " .. row.tier else "Special / unranked") .. "\n" .. buffText(row))
        end
        details:SetDesc(table.concat(lines, "\n"))
        for _, drop in ipairs(weatherTools.dropdowns) do
            -- Kamio rebuilds dropdown widgets when sorting or learning a new buff.
            -- Keep an independent copy and reapply it after rebuilding the list.
            local selected = table.clone(drop.Value)
            local order = table.concat(names, "\n")
            if drop._ccOrder ~= order then
                drop._ccOrder = order
                drop:SetValues(table.clone(names))
                drop:SetValue(selected)
            end
        end
    end
    local sortOption = weatherTab:AddDropdown("CCWeatherSort", {Title = "Sort weather by", Values = {"Rarity tier", "Luck multiplier", "Luck bonus", "Border bonus"}, Default = 1})
    sortOption:OnChanged(function(value) weatherTools.sort = value; refresh() end)
    local settingsRevision = 0
    local notifyOption = weatherTab:AddToggle("CCWeatherWebhook", {Title = "Weather webhook", Description = "Send selected weather notifications with an @everyone ping.", Default = false})
    notifyOption:OnChanged(function(value)
        weatherTools.webhook = value == true
        settingsRevision += 1
        weatherTools.note = if weatherTools.webhook then "Waiting for weather data" else "Off"
    end)
    local rareOption = weatherTab:AddDropdown("CCWeatherNotifyTypes", {Title = "Notify for weather", Values = values(), Multi = true,
        Default = {"Resurrected", "Manga", "Celestial's Domain", "Great Cataclysm", "Blizzard", "Blood Rain"}})
    rareOption:OnChanged(function(value) weatherTools.notify = table.clone(value); settingsRevision += 1 end)
    rareOption._ccOrder = table.concat(values(), "\n")
    table.insert(weatherTools.dropdowns, rareOption)
    local urlOption = weatherTab:AddInput("CCWeatherWebhookURL", {Title = "Webhook URL", Default = "", Placeholder = "https://discord.com/api/webhooks/...", Finished = true})
    urlOption:OnChanged(function(value) weatherTools.url = tostring(value):match("^%s*(.-)%s*$"); settingsRevision += 1 end)
    local webhookStatus = weatherTab:AddParagraph({Title = "Webhook status", Content = "Off"})
    local function selected(key)
        for name, on in pairs(weatherTools.notify) do if on and normalize(name) == key then return true end end
        return false
    end
    local function occurrenceId(data)
        return game.JobId .. ":" .. normalize(data.key) .. ":" .. tostring(data.expiresAt)
    end
    local function send(data, token, revision, url)
        local function valid()
            local key,_,revisionNow=currentWeather()
            return alive and not Kamio.Unloaded and weatherTools.webhook and token == revisionNow
                and revision == settingsRevision and url == weatherTools.url
                and key == normalize(data.key)
                and data.expiresAt > workspace:GetServerTimeNow() and selected(normalize(data.key))
        end
        if not valid() then return end
        local id = occurrenceId(data)
        if weatherTools.sent[id] then return end
        local sender = if type(request) == "function" then request else http_request
        if type(sender) ~= "function" then weatherTools.note = "Executor HTTP request unavailable"; return end
        local row = weatherTools.rows[normalize(data.key)]
        local body = http:JSONEncode({username = "Card Chronicles", content = "@everyone", allowed_mentions = {parse = {"everyone"}}, embeds = {{
            title = "Weather: " .. tostring(data.display or data.key),
            description = buffText(row), color = 10181046,
            fields = {{name = "Player", value = player.Name, inline = true},
                {name = "Time left", value = tostring(math.max(0, math.floor(data.expiresAt - workspace:GetServerTimeNow()))) .. "s", inline = true},
                {name = "Server", value = game.JobId}},
        }}})
        for attempt = 1, 3 do
            if not valid() then return end
            weatherTools.note = "Sending: " .. tostring(data.display or data.key) .. " (attempt " .. attempt .. "/3)"
            local ok, response = pcall(sender, {Url = url, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body})
            local code = if ok and type(response) == "table" then tonumber(response.StatusCode or response.Status) or 0 else 0
            if code >= 200 and code < 300 then
                -- Only successful delivery is deduplicated. Failed attempts may be retried by changing settings.
                weatherTools.sent[id] = true
                if valid() then weatherTools.note = "Sent: " .. tostring(data.display or data.key) end
                return
            end
            if not valid() then return end
            weatherTools.note = "Webhook failed (HTTP " .. code .. "). Check URL or toggle webhook to retry."
            if code ~= 0 and code ~= 429 and code < 500 then return end
            if attempt < 3 then task.wait(15 * attempt) end
        end
    end
    local function observe(data)
        if not alive or type(data) ~= "table" or not data.active or type(data.key) ~= "string" then return end
        local key = normalize(data.key)
        local row = weatherTools.rows[key] or {name = data.display or data.key}
        local changed = false
        for _, field in ipairs({"luckMult", "luckBonusPct", "borderBonusPct"}) do
            local value = tonumber(data[field])
            if value ~= nil and row[field] ~= value then row[field] = value; changed = true end
        end
        weatherTools.rows[key] = row
        if changed then
            pcall(function()
                for _, dir in ipairs({"CardChronicles", "CardChronicles/MultiBoss", "CardChronicles/MultiBoss/" .. player.UserId}) do if not isfolder(dir) then makefolder(dir) end end
                writefile(path, http:JSONEncode(weatherTools.rows))
            end)
            refresh()
        end
    end
    for _, packet in ipairs({packets.WeatherSync, packets.WeatherUpdate}) do
        table.insert(connections, packet.OnClientEvent:Connect(function(data)
            local previous=weatherKey()
            if not alive or not receiveWeather(data) then return end
            weatherAt=serverTime()
            if previous~=weatherKey() then task.defer(checkInfinite,true) end
            observe(data)
        end))
    end
    local function readCurrentWeather()
        if weatherKey()~="unknown" then return end
        pcall(function()
            local raw=client.GetActiveWeatherKey()
            if normalize(raw)=="clear" then receiveWeather({active=false},true); return end
            for _, value in pairs(getupvalues(client.GetCurrentForGenerationUI)) do
                if type(value)=="table" and normalize(value.key)==normalize(raw) and receiveWeather(value,true) then
                    observe(value)
                    return
                end
            end
        end)
    end
    local sending = false
    local attempted = nil
    local function updateWebhook()
        local _,latest,eventToken=currentWeather()
        if not weatherTools.webhook then weatherTools.note = "Off"; return end
        if not weatherTools.url:match("^https://[^%s]+$") then weatherTools.note = "Enter an HTTPS webhook URL"; return end
        if not latest then weatherTools.note = "Waiting for active weather data"; return end
        if not selected(normalize(latest.key)) then
            weatherTools.note = "Waiting for selected weather (current: " .. tostring(latest.display or latest.key) .. ")"
            return
        end
        local id = occurrenceId(latest)
        if weatherTools.sent[id] then weatherTools.note = "Sent: " .. tostring(latest.display or latest.key); return end
        local attemptId = id .. ":" .. settingsRevision
        if sending or attempted == attemptId then return end
        sending, attempted = true, attemptId
        local data, token, revision, url = table.clone(latest), eventToken, settingsRevision, weatherTools.url
        task.spawn(function()
            local ok = pcall(send, data, token, revision, url)
            sending = false
            if not ok and token == select(3,currentWeather()) and revision == settingsRevision then
                weatherTools.note = "Webhook request error. Check executor HTTP support; toggle webhook to retry."
            end
        end)
    end
    readCurrentWeather()
    task.spawn(function()
        while alive and not Kamio.Unloaded do
            setthreadidentity(8)
            readCurrentWeather()
            updateWebhook()
            webhookStatus:SetDesc(weatherTools.note)
            task.wait(2)
        end
    end)
    weatherTools.configure = function(arg)
        if arg.enabled ~= nil then notifyOption:SetValue(arg.enabled == true) end
        if type(arg.weathers) == "table" then rareOption:SetValue(arg.weathers) end
        if arg.sort then sortOption:SetValue(arg.sort) end
    end
    refresh()
end

-- Expedition operations run serially and retain the exact original card stacks across retries.
do
    local http = game:GetService("HttpService")
    local folder = "CardChronicles/MultiBoss/" .. tostring(player.UserId)
    local queuePath = folder .. "/expedition-restart.json"
    local summary = expeditionTab:AddParagraph({Title = "Live status", Content = "Off"})
    expeditionTab:AddParagraph({Title = "Claim and repeat", Content = "Claims completed expeditions only in selected weather, then repeats the same tier with the same five card IDs and borders.\nWorks independently of Auto Boss. Start your first expedition in the game's menu. No skip items are used."})
    local toggle = expeditionTab:AddToggle("CCAutoExpedition", {Title = "Auto claim + repeat", Default = false})
    local weatherToggle = expeditionTab:AddToggle("CCExpeditionWeatherOnly", {Title = "Only claim in selected weather", Default = true})
    local weatherValues = weatherTools.values()
    local filters = expeditionTab:AddDropdown("CCExpeditionWeathers", {Title = "Allowed claim weather", Values = weatherValues, Multi = true, Default = {}})
    filters._ccOrder = table.concat(weatherValues, "\n")
    table.insert(weatherTools.dropdowns, filters)
    local function normalize(value)
        return weatherTools.normalize(value)
    end
    local function weatherAllowed()
        if not expedition.weatherOnly then return true end
        local key = weatherTools.current()
        if key=="unknown" then return false end
        for name, selected in pairs(expedition.weathers) do
            if selected and normalize(name) == key then return true end
        end
        return false
    end
    local function saveQueue()
        for _, path in ipairs({"CardChronicles", "CardChronicles/MultiBoss", folder}) do
            if not isfolder(path) then makefolder(path) end
        end
        writefile(queuePath, http:JSONEncode({version = 1, userId = player.UserId, queue = expedition.queue}))
    end
    local storageOK, storageError = pcall(function()
        if isfile(queuePath) then
            local saved = http:JSONDecode(readfile(queuePath))
            assert(saved.version == 1 and saved.userId == player.UserId and type(saved.queue) == "table", "Invalid restart file")
            for _, q in pairs(saved.queue) do
                assert(type(q) == "table" and type(q.tier) == "string" and type(q.cards) == "table" and #q.cards == 5
                    and type(q.slot) == "number" and type(q.startedAt) == "number", "Invalid saved expedition")
                for _, card in ipairs(q.cards) do
                    assert(type(card.id) == "number" and type(card.border) == "string", "Invalid saved card")
                end
            end
            expedition.queue = saved.queue
        end
        saveQueue()
    end)
    local function sameCards(a, b)
        if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
        local counts = {}
        for _, c in ipairs(a) do
            local key = tostring(c.id) .. ":" .. tostring(c.border)
            counts[key] = (counts[key] or 0) + 1
        end
        for _, c in ipairs(b) do
            local key = tostring(c.id) .. ":" .. tostring(c.border)
            if not counts[key] or counts[key] <= 0 then return false end
            counts[key] -= 1
        end
        return true
    end
    local function getState()
        local state
        for attempt=1,2 do
            local ok,response=pcall(function() return packets.ExpeditionGetState:Fire() end)
            if ok and type(response)=="table" and type(response.active)=="table" then
                state=response
                break
            end
            if attempt==1 then task.wait(2) end
            if not alive or Kamio.Unloaded then return end
        end
        assert(state,"Could not read expedition state")
        if not expedition.enabled then expedition.note="Off" end
        expedition.state = state
        expedition.syncedAt = os.clock()
        return state
    end
    local function processQueue(state)
        for key, q in pairs(expedition.queue) do
            if not alive or not expedition.enabled or Kamio.Unloaded then return end
            local original, replacement
            for _, run in ipairs(state.active) do
                if run.slot == q.slot and run.startedAt == q.startedAt then original = run
                elseif run.tier == q.tier then replacement = run end
            end
            if original then
                if original.ready ~= true then expedition.note = "Running; server has not marked this expedition ready"; return end
                if q.claimAccepted then expedition.note = "Claim accepted; awaiting server confirmation"; return end
                -- Re-check weather immediately before every claim, including retries.
                if not weatherAllowed() then expedition.note = "Completed; waiting for selected weather"; return end
                expedition.note = "Sending claim request for slot " .. q.slot
                local result = packets.ExpeditionClaim:Fire({slot = q.slot, redeploy = false})
                if not alive then return end
                if type(result) ~= "table" or not result.ok then
                    expedition.note = "Claim retry: " .. tostring(type(result) == "table" and result.reason or "no response")
                    return
                end
                q.claimAccepted = true
                saveQueue()
                expedition.note = "Claim accepted; awaiting server confirmation"
                -- A lost response is reconciled against fresh server state on the next pass.
                return
            elseif replacement then
                if sameCards(replacement.cards, q.cards) then
                    expedition.queue[key] = nil
                    saveQueue()
                    if q.claimAccepted and not q.claimCounted then expedition.claimed += 1 end
                    expedition.restarted += 1
                    expedition.note = "Repeat confirmed: " .. q.tier
                else
                    expedition.note = "Repeat paused: this tier already has another team"
                    return
                end
            else
                if q.claimAccepted and not q.claimCounted then
                    q.claimCounted = true
                    saveQueue()
                    expedition.claimed += 1
                end
                -- Weather gates claiming only; a confirmed/missing claimed run may restart in any weather.
                expedition.note = "Repeating " .. q.tier .. " with original cards"
                local result = packets.ExpeditionStart:Fire({tier = q.tier, cards = q.cards})
                if not alive then return end
                if type(result) == "table" and result.ok then
                    expedition.note = "Repeat sent; confirming server state"
                else
                    expedition.note = "Repeat retry: " .. tostring(type(result) == "table" and result.reason or "no response")
                end
                -- Keep the durable queue until GetState confirms the replacement, even after timeout.
                return
            end
        end
    end
    local function step()
        if not storageOK then expedition.note = "Restart storage unavailable: " .. tostring(storageError); return end
        local state = getState()
        if not alive or not expedition.enabled or Kamio.Unloaded then return end
        if next(expedition.queue) then saveQueue(); processQueue(state); return end
        expedition.note = "Expeditions running"
        if #state.active == 0 then expedition.note = "No active expeditions; start one in the game menu" end
        for _, run in ipairs(state.active) do
            if run.ready == true then
                if not weatherAllowed() then expedition.note = "Completed; waiting for selected weather"; return end
                assert(type(run.cards) == "table" and #run.cards == 5 and type(run.startedAt) == "number", "Original expedition team unavailable")
                local cards = {}
                for _, card in ipairs(run.cards) do
                    assert(type(card.id) == "number" and type(card.border) == "string", "Original card identity unavailable")
                    table.insert(cards, {id = card.id, border = card.border})
                end
                local key = tostring(run.slot) .. ":" .. tostring(run.startedAt)
                expedition.queue[key] = {slot = run.slot, startedAt = run.startedAt, tier = run.tier, cards = cards}
                saveQueue() -- Persist BEFORE claim so a re-execute cannot lose the team.
                processQueue(state)
                return
            end
        end
    end
    local function render()
        setthreadidentity(8)
        expedition.weather = weatherTools.label(weatherTools.current())
        local lines = {}
        local age = expedition.syncedAt and math.max(0, os.clock() - expedition.syncedAt) or nil
        expedition.slots = {}
        for _, run in ipairs(expedition.state and expedition.state.active or {}) do
            local seconds = math.max(0, math.ceil((tonumber(run.remaining) or 0) - (age or 0)))
            local timer = string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
            local state = if run.ready == true then
                (if not expedition.enabled then "Ready (auto OFF)" else if weatherAllowed() then "Ready (server confirmed)" else "Ready; waiting for selected weather")
                else if seconds <= 0 then "Waiting for server ready confirmation" else "Running"
            if age and age > 45 then state = "Stale server data; refreshing" end
            table.insert(lines, "Slot " .. run.slot .. " | " .. tostring(run.name or run.tier) .. "\n" .. timer .. " | " .. state)
            table.insert(expedition.slots, {slot = run.slot, name = run.name or run.tier, remaining = seconds, ready = run.ready == true, status = state})
        end
        if not age then table.insert(lines, "Waiting for first server sync")
        elseif #lines == 0 then table.insert(lines, "No active expeditions") end
        summary:SetDesc("Weather: " .. tostring(expedition.weather) .. "\n" .. (if expedition.enabled then expedition.note else "Off")
            .. "\nConfirmed claims: " .. expedition.claimed .. " | Confirmed repeats: " .. expedition.restarted
            .. "\n" .. table.concat(lines, "\n") .. (if age then "\nServer sync: " .. math.floor(age) .. "s ago" else ""))
    end
    toggle:OnChanged(function(value)
        expedition.enabled = value == true
        expedition.note = if expedition.enabled then "Waiting for server sync" else "Off"
    end)
    weatherToggle:OnChanged(function(value) expedition.weatherOnly = value == true end)
    filters:OnChanged(function(value) expedition.weathers = table.clone(value) end)
    expedition.configure = function(arg)
        if arg.enabled ~= nil then toggle:SetValue(arg.enabled == true) end
        if arg.weatherOnly ~= nil then weatherToggle:SetValue(arg.weatherOnly == true) end
        if type(arg.weathers) == "table" then filters:SetValue(arg.weathers) end
    end
    task.spawn(function()
        task.wait(2) -- Allow the saved account config to load first.
        while alive and not Kamio.Unloaded do
            if expedition.enabled then
                local ok, err = pcall(step)
                if not ok then expedition.note = "Retry in 10s: " .. tostring(err) end
            elseif not expedition.syncedAt or os.clock() - expedition.syncedAt >= 30 then
                local ok, err = pcall(getState)
                if not ok then expedition.note = "Sync failed: " .. tostring(err) end
            end
            task.wait(10)
        end
    end)
    task.spawn(function()
        while alive and not Kamio.Unloaded do
            render()
            task.wait(1)
        end
    end)
end

local ticketOption = main:AddToggle("CCAutoBossTickets", {
    Title = "Auto use boss cooldown tickets", Default = false,
    Description = "Spend tickets on selected world bosses and Sealed farm, when no selected boss is ready. Requires Auto Boss."
})
local ticketSummary = main:AddParagraph({Title = "Boss cooldown tickets", Content = "Off"})
local function renderBossTickets()
    ticketSummary:SetDesc((if bossTickets.enabled then bossTickets.note else "Off")
        .. " | Used this session: " .. bossTickets.used
        .. " | Last known remaining: " .. tostring(bossTickets.remaining or "Unknown"))
end
ticketOption:OnChanged(function(value)
    bossTickets.enabled = value == true
    bossTickets.nextAt = 0
    bossTickets.note = if bossTickets.enabled then "Waiting for Auto Boss / selected boss cooldown" else "Off"
    renderBossTickets()
end)
settingsTab:AddParagraph({Title = "Script version", Content = "Version " .. SCRIPT_VERSION})
local theme = settingsTab:AddDropdown("CCTheme", {
    Title = "Theme", Values = {"Dark", "Darker", "Light", "Aqua", "Amethyst", "Rose"},
    Multi = false, Default = 1
})
theme:OnChanged(function(value)
    setthreadidentity(8)
    Kamio:SetTheme(value)
end)
local transparent = settingsTab:AddToggle("CCTransparency", {Title = "Transparent background", Default = false})
transparent:OnChanged(function(value)
    setthreadidentity(8)
    Kamio:ToggleTransparency(value)
end)
local menuKey = settingsTab:AddKeybind("MenuKeybind", {
    Title = "Show / hide menu", Description = "Default: Right Ctrl", Default = "RightControl", Mode = "Toggle"
})
Kamio.MinimizeKeybind = menuKey
local bindingLabel = settingsTab:AddParagraph({Title = "Menu shortcut", Content = "Current key: RightControl"})
menuKey:OnChanged(function()
    setthreadidentity(8)
    bindingLabel:SetDesc("Current key: " .. tostring(menuKey.Value))
end)
local updateRecovery=settingsTab:AddToggle("CCUpdateRecovery", {
    Title="Update Recovery", Default=true,
    Description="Join a new server after shutdown. Reload this script, config and Anti-AFK after same-place teleports."
})
local reconnectOption = settingsTab:AddToggle("CCAutoReconnect", {
    Title="Auto Reconnect", Default=false,
    Description="Retry network disconnects in this exact server only."
})
local reconnectStatus = settingsTab:AddParagraph({Title="Reconnect status", Content="Off"})
local antiAfkOption = settingsTab:AddToggle("CCAntiAFK", {
    Title = "Anti-AFK", Description = "Block the game's 18-minute idle rejoin and send input every minute.",
    Default = true
})
antiAfkOption:OnChanged(function(value)
    antiAfk = value == true
    idleGuard.set(antiAfk)
    antiAfkWarned = false
    renderAntiAfkStatus()
end)
antiAfkSummary = settingsTab:AddParagraph({Title = "Anti-AFK status", Content = "Starting"})
renderAntiAfkStatus()
settingsTab:AddParagraph({
    Title = "Account-specific configs",
    Content = "Saves Auto Boss ON/OFF, boss selections, borders, weather filters, Gift ESP, theme and menu key for this account.\nThe latest auto-saved config restores on execution, including Auto Boss."
})
local saveManager
do
    local policy = (function()
-- BEGIN DUNGEON POLICY
-- Pure dungeon decisions. Embedded into multi-boss-fluent.luau by tools/sync-dungeon.py.
local P = {}
local borders = {Base = 0, Gold = 1, Magmatic = 2, Abyssal = 3, Mystic = 4, Chronicle = 5}
local carryRatings = { ["Chimera King"] = 310, ["The Struggler"] = 305,
    ["Blood Reaper"] = 340, ["Golden Girl"] = 336, ["Chairzen"] = 270,
    ["Dragon Witch"] = 270, ["Reborn King"] = 255,
    ["White Reaper"] = 324, ["Slime God"] = 305, ["Lost From Light"] = 300,
    ["Lord of Mysteries"] = 276, ["Monkey King"] = 295, ["Hunter Chairman"] = 278,
    ["Planet Devourer"] = 252, ["The Dealer"] = 250, ["Strongest Man"] = 245,
    ["The First Emperor"] = 303, ["Divine General"] = 190, ["State Alchemists"] = 306, ["Cosmic Entity"] = 355,
    ["God of Geo"] = 282, ["The Visionary"] = 275, ["Noir"] = 345,
    ["Fire Fist"] = 333, ["Trickster"] = 331, ["Spy Couple"] = 312, ["Stellar Idol"] = 311,
    ["Rank 1 Hero"] = 288, ["Shining One"] = 310, ["Ice Queen"] = 256, ["Omni King"] = 286,
    ["The Lie Eater"] = 244, ["Sorcerer Hunter"] = 234, ["All Seer"] = 225,
    ["Cyber Punk"] = 225, ["Pantera"] = 212, ["Smartest Scientist"] = 205,
    ["Sand Ninja"] = 162, ["Psychic Girl"] = 155, ["Steel Spider"] = 90 }
local rearRatings = { ["Storm Dragon"] = 265, ["Child of War"] = 268, ["Team Seven"] = 338, ["Masterias Sol"] = 335, ["Final Boss"] = 290,
    ["Double seven"] = 220, ["Destiny"] = 230, ["Kessoku Guitarists"] = 310, ["Cinderella Gray"] = 300,
    ["Desert Warlord"] = 318, ["Fairy Queen"] = 282, ["Partner Killer"] = 276,
    ["Japan's Defense"] = 280, ["Guardian Of Secrets"] = 305, ["Mother Shadow"] = 270,
    ["Celeb 17"] = 245, ["Celeb 17 (Unsealed)"] = 245 }
local supportRatings = { ["Mysterious Elixir"] = 235,
    ["Raccoon"] = 215, ["Holy Sword"] = 185, ["Death Surgeon"] = 160, ["Witch of Envy"] = 310, ["Magic Library"] = 295,
    ["Ninja Mice"] = 280, ["Cavalry Captain"] = 265, ["Calligraphy Brush"] = 250 }
local function norm(s) return tostring(s or ""):lower():gsub("^%s+", ""):gsub("%s+$", "") end
function P.recordBattleResult(history, battle, won)
    if type(won) ~= "boolean" or not battle or history.seen[battle.key] then return false end
    history.seen[battle.key] = true
    history.battles = (history.battles or 0) + 1
    table.insert(history.recent, {source = battle.source, runId = battle.runId, node = battle.node, key = battle.key, won = won, dungeon = battle.dungeon,
        stage = battle.stage, encounter = battle.encounter, level = battle.level,
        version = battle.version, endless = battle.endless, stageAfter = battle.stageAfter,
        team = battle.team, fates = battle.fates, cards = battle.cards,
        livesBefore = battle.lives, livesAfter = battle.livesAfter,
        deckAfter = battle.deckAfter, supportsAfter = battle.supportsAfter})
    while #history.recent > 50 do table.remove(history.recent, 1) end
    -- Bound persisted deduplication; recent battle keys are enough to reconcile a reload.
    if history.battles % 100 == 0 then
        table.clear(history.seen)
        for _, row in ipairs(history.recent) do history.seen[row.key] = true end
    end
    return true
end
function P.definition(card, defs)
    if type(card) ~= "table" then card = {id = card} end
    return defs[tonumber(card.id)] or defs[tostring(card.id)] or card
end
-- Exclude team bleed, hits redirected onto allies and supports that charge
-- the attached attacker HP. Self-only costs and stat transfers remain eligible.
local allyCosts={
    [1000000137]="Vampire Woman", [1000000341]="Vampire Woman (Unsealed)",
    [1000000089]="White Falcon", [1000000266]="White Falcon (Unsealed)",
    [1000000083]="Chimera Puppeteer",
    [1000000908]="Spirit Fox", [1000000060]="Alchemy Circle",
}
local excludedNames={}
for _,name in pairs(allyCosts) do excludedNames[norm(name)]=true end
local function excluded(card,defs)
    local id=tonumber(if type(card)=="table" then card.id else card)
    if allyCosts[id] then return true end
    return excludedNames[norm(P.definition(card,defs or {}).name)]==true
end
local function usableSupportCount(run,defs)
    local count=0
    for _,c in ipairs(run.supDeck or {}) do
        if not excluded(c,defs) and (type(c)~="table" or not c.dead) then count+=1 end
    end
    return count
end
local function retreatOpener(card, defs)
    local d = P.definition(card, defs)
    if d.name == "Hamon Practitioners" then return true end
    if d.name == "Apprentice Mage" or d.name == "Sung Sung Sung Jin Woo" then return true end
    if norm(d.abilityDesc):find("first fatal hit, run to the end of the deck",1,true) then return true end
    local entry = norm(d.abilityDesc):match("on entry[^%.]*")
    return entry and (entry:find("move to the end of the deck",1,true)
        or entry:find("move to the end of your deck",1,true)) ~= nil
end
function P.rear(card, defs)
    local d = P.definition(card, defs)
    if d.type == "Support" or card.kind == "sup" then return false end
    if retreatOpener(card, defs) then return false end
    if rearRatings[d.name] then return true end
    local desc = norm(d.abilityDesc)
    return desc:find("before every ally turn", 1, true) ~= nil
        or (desc:find("after every ally turn", 1, true) ~= nil and not desc:find("fatal hit", 1, true))
        or (desc:find("on battle start", 1, true) ~= nil and (desc:find("grant all allies", 1, true) ~= nil
            or desc:find("buff your team", 1, true) ~= nil))
        or ((desc:find("off field", 1, true) or desc:find("off-field", 1, true))
            and (desc:find("ally", 1, true) or desc:find("allies", 1, true))) ~= nil
end
function P.border(card)
    return math.clamp(math.max(tonumber(card.up) or 0, borders[card.border or "Base"] or 0), 0, 5)
end
local function abilityScore(card, defs)
    local d = P.definition(card, defs)
    local support = card.kind == "sup" or d.type == "Support"
    local helper = not support and P.rear(card, defs)
    local text = norm(d.abilityDesc)
    -- Separate repeated sustain, mitigation and damage from one-time entry/death effects.
    local function has(term) return text:find(term, 1, true) ~= nil end
    local score = 100
    local repeatable = has("every turn") or has("every other turn") or has("each turn") or has("every 2 turns")
    local sustain = has("heal ") or has("heals ") or has("lifesteal") or has("gain max hp")
    local defense = has("shield") or has("damage reduction") or has("redirect") or has("dodge")
    local offense = has("bonus dmg") or has("additional attack") or has("follow up") or has("x damage")
        or has("more damage") or has("attack again") or has("double attack")
    if sustain then score += if repeatable then 62 else 31 end
    if defense then score += 40 end
    if offense then score += if repeatable then 54 else 32 end
    if has("first fatal hit") or has("revive") then score += 40 end
    if has("stun") or has("seal") or has("reduce their dmg") then score += 28 end
    if has("all enemies") or has("all enemy cards") then score += 24 end
    if (sustain or defense) and offense then score += 32 end
    if has("permanently") or has("after every kill") then score += 20 end
    if has("on death") and not support then score -= 18 end
    if has("sacrifice") and not sustain then score -= 20 end
    if helper then score += 65 end
    score = (if support then supportRatings[d.name] else if helper then rearRatings[d.name] else carryRatings[d.name]) or score
    return score
end
-- Neko's observations are priors, not individual win probabilities.
local function pushing(run,opts)
    return opts and opts.push and run.endless==true
end
local deepRatings={["State Alchemists"]=326,["The Last Vampire"]=309,["Celeb 17"]=342,["Desert Warlord"]=348,["Fairy Queen"]=316,
    ["Queen Of Nazarick"]=322,["Sorcerer King"]=287,["Blue Judas"]=275,["Double seven"]=291,
    ["Guardian Of Secrets"]=332,["Sovereign of Dawn"]=329,["Magic Emperor"]=317,["Buddha Admiral"]=310,["Blue Judas (Serious)"]=282}
local function anchors(run,defs)
    local list={}
    for i,c in ipairs(run.deck or {}) do
        if excluded(c,defs) or P.rear(c,defs) or retreatOpener(c,defs) then continue end
        local name=P.definition(c,defs).name
        local tier=P.border(c)
        local rating=deepRatings[name] or abilityScore(c,defs)
        if rating<275 then continue end
        local hp=if c.dead then 0 else math.clamp(tonumber(c.hp) or 1,0,1)
        local bonus=if tier==5 then 130 elseif tier>=2 then tier*21 else tier*4
        table.insert(list,{i=i,name=name,hp=hp,tier=tier,score=rating+bonus})
    end
    table.sort(list,function(a,b)return a.score>b.score or (a.score==b.score and a.i<b.i) end)
    return list
end
local function coreSize(run,pair)
    return math.min(if (run.stage or 1)>=4 then 3 else 2,#pair)
end
local function pushReward(run,defs,config,cap)
    local pair=anchors(run,defs)
    local stage=run.stage or 1
    local heal=(tonumber(run.respiteLeft) or 0)>0
    local revive=(tonumber(run.reviveLeft) or config.REVIVE_REWARD_PER_STAGE or 0)>0
    local function choice(option,v)
        return {key="DungeonRewardPick",args={{option=option,target=v.i}},note=option.." | "..v.name}
    end
    if heal then
        for i=1,coreSize(run,pair) do
            local v=pair[i]
            if v.hp>0 and v.hp<0.4 then return choice("respite",v) end
        end
    end
    if revive then
        for i=1,coreSize(run,pair) do
            if pair[i].hp==0 and run.deck[pair[i].i].dead then return choice("revive",pair[i]) end
        end
    end
    if heal then
        local limit=if stage>=3 then 0.82 elseif stage==2 then 0.65 else 0.45
        for i=1,coreSize(run,pair) do
            local v=pair[i]
            if v.hp>0 and v.hp<limit then return choice("respite",v) end
        end
    end
    local live=0
    for _,v in ipairs(run.deck or {}) do
        if not excluded(v,defs) and not v.dead and (v.hp or 1)>0 then live+=1 end
    end
    if live<5 and revive then return end
    for i=1,coreSize(run,pair) do
        local v=pair[i]
        if i==3 and (pair[1].tier<cap or pair[2].tier<cap) then break end
        if v.hp>=0.5 and v.tier<cap then return choice("upgrade",v) end
    end
end
local function pairSupports(payload,targets,supports,run,defs)
    -- Assign to the strongest healthy attackers first. A stable tie keeps the current pairing.
    local used={}
    for rank,target in ipairs(targets) do
        local slot=table.find(payload.atk,target.i)
        local name=P.definition(target.c,defs).name
        local bestId,high=nil,-math.huge
        for _,v in ipairs(supports) do
            if used[v.i] then continue end
            local support=P.definition(run.supDeck[v.i],defs).name
            local score=v.score
            if support=="Witch of Envy" and rank==1 then score+=1000 end
            if support=="Magic Library" and (name=="Noir" or name=="Cosmic Entity") then score+=75 end
            if support=="Ninja Mice" and (name=="Golden Girl" or name=="Blood Reaper" or name=="Blue Judas") then score+=65 end
            if support=="Cavalry Captain" and slot==1 then score+=38 end
            if support=="Calligraphy Brush" and (target.c.hp or 1)<0.55 then score+=86 end
            if support=="Holy Sword" and slot<#targets and rank>2 then score+=78 end
            if payload.sup[slot]==v.i then score+=3 end
            if score>high then bestId,high=v.i,score end
        end
        payload.sup[slot]=bestId
        if bestId then used[bestId]=true end
    end
end

function P.score(card, defs, opts, deck, includeHP)
    if excluded(card,defs) then return -1 end
    local helper = P.rear(card, defs)
    local score = ((opts.push and deepRatings[P.definition(card,defs).name]) or abilityScore(card, defs)) * (1 + P.border(card) * 0.15)
    if includeHP then
        if card.dead == true or (tonumber(card.hp) or 1) <= 0 then return -1 end
        score *= 0.6 + 0.4 * math.clamp(tonumber(card.hp) or 1, 0, 1)
    end
    if deck then
        local same, helpers = 0, 0
        for _, c in ipairs(deck) do
            if tostring(c.id) == tostring(card.id) then same += 1 end
            if P.rear(c, defs) then helpers += 1 end
        end
        score /= 1 + same * (if helper then 0.8 else 0.3)
        local slots = opts.rearSlots or (if #deck >= 4 then 3 else 2)
        if helper and helpers >= slots then
            local better = 0
            for _, other in ipairs(deck) do
                if P.rear(other, defs) and P.score(other, defs, opts) >= score then better += 1 end
            end
            if better >= slots then score *= 0.45 end
        end
    end
    return score
end
-- Catalogue candidate IDs by source. Actual rolls and availability are server-side.
local fatePools = {
    ["Celestial'sDomain"] = {1000000154, 1000000155, 1000000153},
    ["Graveyard"] = {1000000164, 1000000162, 1000000163},
    ["GreatCataclysm"] = {1000000147, 1000000149, 1000000148},
    ["Manga"] = {1000000161, 1000000159, 1000000160},
    ["Novel"] = {1000000157, 1000000156, 1000000158},
    ["Resurrected"] = {1000000166, 1000000165},
    ["animeGame"] = {1000000107, 1000000907, 1000000105, 1000000110, 1000000113, 1000000916, 1000000112, 1000000116, 1000000106, 1000000111, 1000000917, 1000000100, 1000000109, 1000000102, 1000000104, 1000000101, 1000000103, 1000000108, 1000000114, 1000000908, 1000000922, 1000000115},
    ["bosses"] = {1000000120, 1000000118, 1000000261, 1000000362, 1000000259, 1000000257, 1000000366, 1000000121, 1000000119, 1000000315},
    ["limited"] = {1000000234, 1000000276, 1000001208, 1000001204, 1000000359, 1000000360, 1000000335, 1000000275, 1000000237, 1000000334, 1000000277, 1000001206, 1000001205, 1000001207, 1000001212, 1000001203, 1000001213, 1000001202, 1000000238, 1000000236, 1000001211, 1000000333, 1000000235, 1000001201},
    ["monochrome"] = {1000000091, 1000000910, 1000000098, 1000000094, 1000000911, 1000000087, 1000000088, 1000000095, 1000000090, 1000000093, 1000000099, 1000000912, 1000000096, 1000000092, 1000000909, 1000000097, 1000000918, 1000000089},
    ["raid"] = {1000000306, 1000000305, 1000000354, 1000000308, 1000000304, 1000000930, 1000000929, 1000000353, 1000000355, 1000000310, 1000000931, 1000000300, 1000000311, 1000000307, 1000000928, 1000000301, 1000000309, 1000000302, 1000000303},
    ["tagteam"] = {1000000248, 1000000247, 1000000241, 1000000117, 1000000251, 1000000249, 1000000913, 1000000252, 1000000244, 1000000242, 1000000246, 1000000914, 1000000919, 1000000254, 1000000245, 1000000250, 1000000253, 1000000920, 1000000921, 1000000240, 1000000243},
    ["villain"] = {1000000329, 1000000322, 1000000325, 1000000327, 1000000328, 1000000330, 1000000326, 1000000324, 1000000321, 1000000318, 1000000317, 1000000320, 1000000323, 1000000319, 1000000923},
    ["worldTower"] = {1000000263, 1000000255, 1000000279, 1000000932, 1000000278, 1000000927, 1000000904, 1000000239, 1000000258},
}
local categories = {feature = "SLOT_FEATURES", pack = "SLOT_PACKS", weather = "SLOT_WEATHERS"}
function P.fateScores(defs, config)
    local scores = {}
    for fate, ids in pairs(fatePools) do
        local values = {}
        for _, id in ipairs(ids) do
            local card = {id = id}
            local d = P.definition(card,defs)
            if d.name and not excluded(card,defs) and not (config.POOL_EXCLUDE_NAMES or {})[d.name] then
                table.insert(values, P.score(card, defs, {}))
            end
        end
        table.sort(values, function(a,b) return a > b end)
        if values[1] then scores[fate] = values[1] + 0.5*(values[2] or 0) + 0.25*(values[3] or 0) end
    end
    return scores
end
function P.fateSlot(run, opts, config)
    local slot, wanted, gap = nil, nil, 0
    for _, key in ipairs({"feature", "pack", "weather"}) do
        local selected = opts.fates and opts.fates[key] or {}
        local has = false
        for _, on in pairs(selected) do if on then has = true; break end end
        local current = (run.slots or {})[key]
        if has and not selected[current] then return key end
        local ratings = opts.fateScores or {}
        if not has and ratings[current] then
            for _, candidate in ipairs((config or {})[categories[key]] or {}) do
                local gain = (ratings[candidate] or 0) - ratings[current]
                if gain > gap then slot, wanted, gap = key, candidate, gain end
            end
        end
    end
    return slot, wanted
end
function P.team(run, defs, opts, boss, previous, losses)
    local deep=pushing(run,opts)
    local late = (tonumber(run.stage) or 1) >= 2
    local retries = if late then (losses or 0) else 0
    local combat, rear, supports = {}, {}, {}
    for i, c in ipairs(run.deck or {}) do
        if not excluded(c,defs) and c.dead ~= true and (tonumber(c.hp) or 1) > 0 then
            local list = if P.rear(c, defs) then rear else combat
            table.insert(list, {i = i, c = c, score = P.score(c, defs, opts, nil, true)})
        end
    end
    local function best(a, b) return a.score == b.score and a.i < b.i or a.score > b.score end
    table.sort(combat, best); table.sort(rear, best)
    local advanced=deep and (run.stage or 1)>=4
    local strong=advanced and run.stage>=5 and opts.strongStart~=false
    local helpers=0
    if advanced then
        for _,name in ipairs({"Celeb 17","Desert Warlord"}) do
            for i,v in ipairs(rear) do
                if P.definition(v.c,defs).name==name then
                    helpers+=1
                    table.insert(rear,helpers,table.remove(rear,i))
                    break
                end
            end
        end
    end
    -- Reserve one opening slot without inflating the card's upgrade or support score.
    local scout
    for _,v in ipairs(combat) do
        if P.definition(v.c,defs).name=="Hamon Practitioners" then scout=v; break end
        if not scout and retreatOpener(v.c,defs) then scout=v end
    end
    local chosen = {}
    local reserve = math.min(opts.rearSlots or 1, #rear, 4)
    -- Two front carries can benefit from three distinct battle-start effects.
    if not opts.rearSlots and #rear > 0 then
        local seen = {[rear[1].c.id] = true}
        for i = 2, math.min(3,#rear) do
            local helper = rear[i]
            local displaced = combat[6-i]
            if seen[helper.c.id] or helper.score < 265 or (displaced and helper.score + 40 <= displaced.score) then break end
            reserve = i
            seen[helper.c.id] = true
        end
    end
    if advanced and not opts.rearSlots then reserve=math.max(helpers,math.min(reserve,2)) end
    local take = math.min(5 - reserve, #combat)
    if advanced and take>=3 and (strong or P.border(combat[3].c)>=3) then scout=nil end
    if deep and retries>=2 and take>=2 and #combat>take then
        -- Avoid sacrificing either core slot. Replace a third frontliner or one of three helpers.
        if take==2 and reserve>=3 then
            take+=1
        elseif take>2 and not (advanced and take==3 and P.border(combat[3].c)>=3 and (combat[3].c.hp or 1)>=0.6) then
            local replacement=combat[take+1]
            if (replacement.c.hp or 1)>=0.65 and replacement.score>=combat[take].score*0.7 then
                combat[take],combat[take+1]=replacement,combat[take]
            end
        end
    end
    if deep and take<=2 and #combat>take and scout and table.find(combat,scout)>take then scout=nil end
    if scout and take >= 2 and table.find(combat,scout)>take then
        table.remove(combat,table.find(combat,scout))
        table.insert(combat,take,scout)
    end
    for i = 1, take do table.insert(chosen, combat[i]) end
    for i = 1, math.min(5 - #chosen, #rear) do table.insert(chosen, rear[i]) end
    -- If there were not enough rear helpers, fill the remaining slots with live attackers.
    for i = take + 1, #combat do
        if #chosen >= 5 then break end
        local c = combat[i]
        local exists = false
        for _, v in ipairs(chosen) do if v.i == c.i then exists = true end end
        if not exists then table.insert(chosen, c) end
    end
    table.sort(chosen, function(a, b)
        local ar, br = P.rear(a.c, defs), P.rear(b.c, defs)
        if ar ~= br then return not ar end
        if ar then
            local function order(v)
                local name = P.definition(v.c, defs).name
                if name == "Partner Killer" then return 0 end
                if name == "Fairy Queen" then return 2 end
                return 1
            end
            if order(a) ~= order(b) then return order(a) < order(b) end
            return best(a, b)
        end
        if not (boss or strong) then
            local function opener(c)
                local n = P.definition(c, defs).name
                return n == "The Struggler" or n == "Chimera King"
            end
            local ao, bo = opener(a.c), opener(b.c)
            if ao ~= bo then return ao end
        end
        if a.score == b.score then return a.i < b.i end
        return if boss or strong then a.score > b.score else a.score < b.score
    end)
    if deep and take>=2 then
        local front
        for i,v in ipairs(chosen) do
            if i>take then break end
            local name=P.definition(v.c,defs).name
            local hp=v.c.hp or 1
            if not (boss or strong) and (name=="Blue Judas" or name=="Blue Judas (Serious)") and hp>=0.5 then front=i; break end
            if (boss or strong) and hp>=0.55 and not front then front=i end
            if not (boss or strong) and hp>=0.6 and not front then front=i end
        end
        if front then table.insert(chosen,1,table.remove(chosen,front)) end
    end
    -- Preserve the regular opening. Change the front pair on a late retry,
    -- including when the map forces the same encounter.
    if retries > 0 and take >= 2 then
        local first, second = combat[1], combat[2]
        local swap = if boss then retries % 2 == 1 else retries % 2 == 0
        if (first.c.hp or 1) < 0.45 then
            local opener = if retries % 2 == 0 and take >= 3 and (combat[3].c.hp or 1) >= 0.45 then combat[3] else second
            if (opener.c.hp or 1) >= 0.45 then first, second = opener, first end
        elseif swap and (second.c.hp or 1) >= 0.45 then
            first, second = second, first
        end
        table.remove(chosen, table.find(chosen, first))
        table.remove(chosen, table.find(chosen, second))
        table.insert(chosen, 1, second)
        table.insert(chosen, 1, first)
    end
    local slot = scout and table.find(chosen,scout)
    if slot then table.insert(chosen,1,table.remove(chosen,slot)) end
    -- Partner Killer assists the unit immediately ahead. Keep support targeting
    -- independent of formation and keep Fairy Queen at the back.
    for slot, v in ipairs(chosen) do
        if slot >= 3 and P.definition(v.c, defs).name == "Partner Killer" then
            local strongest = 1
            for j = 2, slot-1 do
                if best(chosen[j],chosen[strongest]) then strongest = j end
            end
            if not P.rear(chosen[strongest].c,defs) and strongest ~= slot-1 then
                table.remove(chosen, slot)
                table.insert(chosen, strongest+1, v)
            end
            break
        end
    end
    for i, c in ipairs(run.supDeck or {}) do
        if not excluded(c,defs) and c.dead ~= true then table.insert(supports, {i = i, score = P.score(c, defs, opts)}) end
    end
    -- Reserve the best Witch even when a higher-border support would displace it.
    table.sort(supports, best)
    local witch
    for i, support in ipairs(supports) do
        if P.definition(run.supDeck[support.i], defs).name == "Witch of Envy" then
            witch = support.i
            table.insert(supports, 1, table.remove(supports, i))
            break
        end
    end
    local targets = table.clone(chosen)
    table.sort(targets, function(a, b)
        local ar, br = P.rear(a.c, defs), P.rear(b.c, defs)
        if ar ~= br then return not ar end
        if (a == scout) ~= (b == scout) then return b == scout end
        return best(a, b)
    end)
    local payload = {atk = {0, 0, 0, 0, 0}, sup = {}}
    for i, v in ipairs(chosen) do payload.atk[i] = v.i end
    -- Track attachments by deck index, not formation slot. Preserve a carry's
    -- support while both remain selected; fill empty positions in score order.
    local selected, assigned = {}, {}
    for i = 1, math.min(#targets,#supports) do selected[supports[i].i] = true end
    local function retain(team)
        if not team then return end
        for slot, idx in pairs(team.atk or {}) do
            local support = tonumber((team.sup or {})[slot] or (team.sup or {})[tostring(slot)])
            local destination = table.find(payload.atk, tonumber(idx))
            if destination and tonumber(idx) ~= 0 and selected[support] and not assigned[support] and not payload.sup[destination] then
                payload.sup[destination] = support
                assigned[support] = true
            end
        end
    end
    retain(run.team)
    retain(previous)
    local nextSupport = 1
    for _, target in ipairs(targets) do
        local slot = table.find(payload.atk, target.i)
        if not payload.sup[slot] then
            while supports[nextSupport] and assigned[supports[nextSupport].i] do nextSupport += 1 end
            if not supports[nextSupport] then break end
            payload.sup[slot] = supports[nextSupport].i
            nextSupport += 1
        end
    end
    -- Move Witch with the live carry, swapping only the affected pair.
    local carry = targets[1] and not P.rear(targets[1].c, defs) and table.find(payload.atk, targets[1].i)
    if carry and witch and payload.sup[carry] ~= witch then
        for slot, idx in pairs(payload.sup) do
            if idx == witch then
                payload.sup[carry], payload.sup[slot] = witch, payload.sup[carry]
                break
            end
        end
    end
    if deep then pairSupports(payload,targets,supports,run,defs) end
    return payload
end
function P.sameTeam(a, b)
    a, b = a or {}, b or {}
    for i = 1, 5 do
        if (tonumber((a.atk or {})[i]) or 0) ~= (tonumber((b.atk or {})[i]) or 0) then return false end
        if (tonumber((a.sup or {})[i] or (a.sup or {})[tostring(i)]) or 0)
            ~= (tonumber((b.sup or {})[i] or (b.sup or {})[tostring(i)]) or 0) then return false end
    end
    return true
end
local function sustainCarry(name)
    return name=="Blood Reaper" or name=="Golden Girl"
end
local function partnerBonus(name,hasSustain)
    if hasSustain and (name=="Fire Fist" or name=="Trickster") then return 12 end
    return 0
end
function P.pick(offer, run, defs, opts, support, previous)
    local deck = if support then run.supDeck or {} else run.deck or {}
    local cap = tonumber(if support then run.supDeckCap else run.deckCap) or 10
    local helpers, attackers, alive = 0, 0, 0
    local owned, core, hasSustain={},0,false
    if not support then
        for _, c in ipairs(deck) do
            if excluded(c,defs) then continue end
            local name=P.definition(c,defs).name
            if not owned[name] and (carryRatings[name] or (pushing(run,opts) and deepRatings[name]) or 0)>=325
                and not P.rear(c,defs) then core+=1 end
            if name then owned[name]=true end
            if sustainCarry(name) then hasSustain=true end
            if not c.dead and (c.hp or 1) > 0 then alive += 1 end
            if P.rear(c, defs) then helpers += 1 else attackers += 1 end
        end
    end
    local needCosmic = not support
    if needCosmic then
        for _, c in ipairs(deck) do
            if P.definition(c,defs).name=="Cosmic Entity" then needCosmic=false; break end
        end
    end
    local needRear = not support and attackers > 0 and helpers < (opts.rearSlots or 1)
    local buildRear = not support and not opts.rearSlots and attackers >= 2 and helpers < 3
    local needCarry = not support and attackers == 0
    local needWitch = support
    if support then
        for _, c in ipairs(deck) do
            if P.definition(c,defs).name == "Witch of Envy" and not c.dead then needWitch=false; break end
        end
    end
    local neededIdx, neededScore, neededCard
    local preferredIdx, preferredScore, preferredCard
    local cosmicIdx, cosmicScore, cosmicCard
    local bestIdx, bestScore, bestCard
    local filtered=false
    for i, raw in ipairs(offer.offers or {}) do
        if excluded(raw,defs) then filtered=true; continue end
        local card = if type(raw) == "table" then table.clone(raw) else {id = raw}
        card.kind = if support then "sup" else "atk"
        card.border = card.border or (offer.borders or {})[i] or (if support then "Abyssal" else "Base")
        local score = P.score(card, defs, opts, deck)
        local name=P.definition(card,defs).name
        if not support and not owned[name] then score+=partnerBonus(name,hasSustain) end
        -- A filler or retreat opener does not fill a carry slot. Keep the full
        -- deck replacement check below even when a preferred carry appears.
        if not support and core<2 and not owned[name] and not P.rear(card,defs)
            and (carryRatings[name] or (pushing(run,opts) and deepRatings[name]) or 0)>=325
            and (not preferredScore or score>preferredScore) then
            preferredIdx,preferredScore,preferredCard=i,score,card
        end
        if buildRear and P.rear(card,defs) and (rearRatings[P.definition(card,defs).name] or 0)>=265 then
            local duplicate=false
            for _,owned in ipairs(deck) do if owned.id==card.id then duplicate=true; break end end
            if not duplicate then score+=65 end
        end
        if needCosmic and P.definition(card,defs).name=="Cosmic Entity" and (not cosmicScore or score>cosmicScore) then
            cosmicIdx, cosmicScore, cosmicCard = i, score, card
        end
        if not bestScore or score > bestScore then bestIdx, bestScore, bestCard = i, score, card end
        if ((needWitch and P.definition(card,defs).name=="Witch of Envy") or (needRear and P.rear(card, defs)) or (needCarry and not P.rear(card, defs)))
            and (not neededScore or score > neededScore) then neededIdx, neededScore, neededCard = i, score, card end
    end
    if cosmicIdx then neededIdx, neededScore, neededCard = cosmicIdx, cosmicScore, cosmicCard end
    if preferredIdx and not cosmicIdx then
        neededIdx=nil
        bestIdx,bestScore,bestCard=preferredIdx,preferredScore,preferredCard
    end
    if neededIdx then bestIdx, bestScore, bestCard = neededIdx, neededScore, neededCard end
    if not bestIdx then
        if filtered then
            if run.pendingHand==offer or #deck>=cap then
                return {offerId=offer.offerId,option=0},"Skip cards that harm allies"
            end
            return nil,"Only cards that harm allies offered. Choose manually to continue."
        end
        return nil, "No readable card offers"
    end
    local payload = {offerId = offer.offerId, option = bestIdx}
    if #deck >= cap then
        local protected = {}
        local function protect(team)
            local slots = team and (if support then team.sup else team.atk)
            for _, raw in pairs(slots or {}) do
                local idx = tonumber(raw)
                if idx and idx > 0 then protected[idx] = true end
            end
        end
        protect(run.team)
        protect(previous)
        if not next(protected) and (run.stage or 1) > 1 and run.draft and (run.draft.remaining or 0) > 0 then
            return {offerId = offer.offerId, option = 0}, "Skip: prior formation unavailable"
        end
        -- A post-fight hand can refill an empty slot. Never use this exception
        -- for stage drafts, equipped cards, upgraded cards or rear helpers.
        local depleted = not support and (run.stage or 1) >= 3 and alive < 5
            and run.pendingHand == offer and not (run.draft and (run.draft.remaining or 0) > 0)
        local replace, lowest
        for i, c in ipairs(deck) do
            if pushing(run,opts) and not support then
                local name=P.definition(c,defs).name
                if (carryRatings[name] or 0)>=325 or (deepRatings[name] or 0)>=315 then continue end
            end
            if protected[i] or (not support and P.definition(c,defs).name=="Cosmic Entity") then continue end
            local swapHelper = P.rear(c, defs) and P.rear(bestCard, defs)
            if support or (P.border(c) == 0 and (not P.rear(c, defs) or swapHelper)) then
                local score = P.score(c, defs, opts)
                if depleted and not P.rear(c, defs) and (c.dead or (c.hp or 1) <= 0) then
                    score = -1 + math.clamp(score, 0, 999) / 1000
                end
                if not lowest or score < lowest then replace, lowest = i, score end
            end
        end
        if not replace or (not neededIdx and bestScore <= lowest) then
            payload.option = 0
            return payload, "Skip: preserve active team and upgrades"
        end
        payload.replaceIdx = replace
    end
    return payload, (if cosmicIdx then "Pick primary carry: " elseif neededIdx then if needWitch then "Pick carry support: " elseif needRear then "Fill rear helper slot: " else "Fill carry slot: " else "Pick ")
        .. tostring(P.definition(bestCard, defs).name or bestCard.id)
        .. " | ability / border / team role"
end
-- Judge the five strongest attackers, including fallen ones, so healthy reserves
-- cannot hide a missing carry. Keep the original stage-one opening strategy.
local function readiness(run, defs)
    local ranked, alive = {}, 0
    for i, c in ipairs(run.deck or {}) do
        if excluded(c,defs) then continue end
        local hp = if c.dead then 0 else math.clamp(tonumber(c.hp) or 1, 0, 1)
        if hp > 0 then alive += 1 end
        local power = P.score(c, defs, {})
        if P.rear(c, defs) then power *= 0.7 end
        table.insert(ranked, {index = i, hp = hp, power = power})
    end
    table.sort(ranked, function(a,b)
        return a.power > b.power or (a.power == b.power and a.index < b.index)
    end)
    local total = 0
    for i = 1, math.min(5, #ranked) do total += ranked[i].hp end
    return ranked, alive, total / 5
end
function P.bossLevel(run, opts, defs, memory)
    local stage = tonumber(run.stage) or 1
    local cap = math.min(math.clamp(tonumber(opts.bossLevel) or 4, 1, 4),
        (memory.bossCaps or {})[stage] or 4, if stage >= 3 then 2 else 4)
    if pushing(run,opts) then
        local top,alive,health=readiness(run,defs)
        if stage>=3 or alive<5 or health<0.85 or (run.lives or 3)<3 or top[1].hp<0.8 then return 1 end
        return math.min(cap,if stage==1 then 3 else 2)
    end
    if stage < 2 then return cap end
    local top, alive, health = readiness(run, defs)
    if alive < 5 or health < 0.65 or top[1].hp == 0 or run.lives == 1 then return 1 end
    if health < 0.85 or top[1].hp < 0.65 or run.lives == 2 then return if stage >= 3 then 1 else math.min(cap, 2) end
    return cap
end
function P.path(run, defs, memory, opts)
    local stage = tonumber(run.stage) or 1
    local early = stage <= 2
    local seekShop = stage == 2 and (run.coins or 0) >= 20
    local canStockUp = stage >= 2 and (run.coins or 0) >= 25 and usableSupportCount(run,defs) < 5
    if stage == 2 and run.deck then
        local top, alive, health = readiness(run, defs or {})
        early = alive >= 5 and health >= 0.90 and top[1].hp >= 0.85 and top[2].hp >= 0.75
            and (run.lives or 3) >= 3 and not (memory and memory.lossStage == stage and (memory.lossStreak or 0)>0)
        if early then
            for i=1,5 do if top[i].hp < 0.6 then early=false; break end end
        end
    end
    local deep=pushing(run,opts)
    local urgent=false
    if deep then
        local top,alive,health=readiness(run,defs)
        local pair=anchors(run,defs)
        urgent=alive<5 or health<0.78 or (run.lives or 3)<2
        for i=1,coreSize(run,pair) do if pair[i].hp<0.72 then urgent=true end end
        early=early and not urgent and health>=0.88 and (run.lives or 3)>=3 and usableSupportCount(run,defs)<5
            and not (memory and memory.lossStage==stage and (memory.lossStreak or 0)>0)
    end
    local deficit=if early and deep then 5-usableSupportCount(run,defs) else 0
    local nodes, memo, visiting = run.nodes or {}, {}, {}
    local function better(a,b)
        if not a then return false end
        if not b then return true end
        for i = 1, #a do
            if a[i] ~= b[i] then return a[i] > b[i] end
        end
        return false
    end
    local function evaluate(id, depth)
        if memo[id] then return memo[id] end
        local n = nodes[id]
        if not n or visiting[id] or depth > 30 then return nil end
        if n.t == "boss" then return {0,0,0,0,0} end
        visiting[id] = true
        local best
        for _, nextId in ipairs(n.edges or {}) do
            local tail = evaluate(nextId, depth + 1)
            if tail then
                local elite = if n.t == "elite" then (if early then 1 else -1) else 0
                local fire = if n.t == "rest" and not n.used then 1 else 0
                local shop = if n.t == "shop" and not n.used and nodes[nextId].t == "boss" then 1 else 0
                -- A reachable mid-stage shop can turn idle coins into supports
                -- before a hard fight. Keep elite avoidance and campfires first.
                local stock = if (canStockUp or (stage >= 3 and (run.coins or 0)>=20)) and n.t == "shop" and not n.used then 1 else 0
                local recovery = if stage >= 3 then fire*3 + stock*2 elseif seekShop then 2*shop+fire else fire
                local score = {tail[1] + elite,
                    tail[2] + recovery,
                    math.max(tail[3], stock), tail[4] + shop,
                    tail[5] + (if run.stage == 1 and n.t == "normal" then 3 elseif n.t == "mystery" then 2 elseif n.t == "shop" then 1 else 0)}
                if deep then
                    local eliteGain=if early then math.min(1,deficit-tail[1]) else -1
                    score[1]=tail[1]+(if n.t=="elite" then eliteGain else 0)
                    local merchant=if n.t=="shop" and not n.used and (run.coins or 0)>=20 then 1 else 0
                    score[2]=tail[2]+fire*(if urgent then 9 elseif stage>=3 then 4 else 1)
                        +merchant*2+shop*(if urgent then 1 else 3)
                    if urgent and depth==0 then score[2]+=fire*12+merchant*6 end
                end
                if better(score, best) then best = score end
            end
        end
        visiting[id] = nil
        memo[id] = best
        return best
    end
    local bestId, bestScore, fewestLosses
    local losses = memory and memory.nodeLosses or {}
    for _, id in ipairs(run.reachable or {}) do
        local score = evaluate(id, 0)
        local lost = losses[tostring(stage) .. ":" .. tostring(id)] or 0
        -- One loss on a normal path should not divert a weak team into a late elite.
        local eliteDelta = if not early and bestScore and score then score[1] - bestScore[1] else 0
        if score and (eliteDelta > 0 or (eliteDelta == 0 and
            (not fewestLosses or lost < fewestLosses or (lost == fewestLosses and better(score, bestScore))))) then
            bestId, bestScore, fewestLosses = id, score, lost
        end
    end
    return bestId or (run.reachable or {})[1]
end
function P.shop(run, config, defs, opts)
    local buys, coins = (run.shop or {}).buys or {}, tonumber(run.coins) or 0
    local function can(key, cap)
        local item = (config.SHOP_ITEMS or {})[key]
        local cost = if type(item) == "table" then tonumber(item.cost or item.price) else tonumber(item)
        return cost and cost > 0 and coins >= cost and (not cap or (tonumber(buys[key]) or 0) < cap)
    end
    local stage = run.stage or 1
    if can("respite") and pushing(run,opts) then
        local pair=anchors(run,defs)
        for i=1,coreSize(run,pair) do
            if pair[i].hp<(if stage>=3 then 0.85 else 0.65) then return "respite" end
        end
    end
    if can("respite") then
        local top, alive = readiness(run, defs or {})
        if stage >= 2 and top[1] and top[1].hp < (if stage>=3 then 0.8 else 0.65) then return "respite" end
        if stage >= 3 then
            for _, c in ipairs(run.deck or {}) do
                if not excluded(c,defs) and P.border(c) >= 3 and (c.dead or (c.hp or 1) < 0.6) then return "respite" end
            end
        end
        local field = {}
        for _, idx in pairs((run.team or {}).atk or {}) do
            local card = (run.deck or {})[idx]
            if card and not excluded(card,defs) then table.insert(field, {hp = if card.dead then 0 else card.hp or 1}) end
        end
        if #field == 5 then top = field end
        local hurt, missing = 0, 0
        for i = 1, math.min(#top, 5) do
            if top[i].hp < 0.7 then hurt += 1 end
            if top[i].hp == 0 then missing += 1 end
        end
        if alive < math.min(5,#top) or (top[1] and top[1].hp == 0) then return "respite" end
        if stage >= 2 and (missing > 0 or hurt >= 2 or (top[1] and top[1].hp < 0.25)) then return "respite" end
        if stage >= 3 and hurt > 0 then return "respite" end
    end
    if usableSupportCount(run,defs) < 5 and #(run.supDeck or {}) < (tonumber(run.supDeckCap) or 10) and can("support", 2) then return "support" end
    if can("buff", config.BUFF_BUY_CAP or 8) then
        -- Keep one heal for a later merchant instead of spending the last
        -- coins on a buff. The current shop and spent shops do not count.
        if (stage >= 3 or (pushing(run,opts) and stage==2)) and can("respite") then
            local function price(item)
                return tonumber(if type(item) == "table" then item.cost or item.price else item)
            end
            if coins - price(config.SHOP_ITEMS.buff) < price(config.SHOP_ITEMS.respite) then
                local visited = {}
                local function futureShop(id)
                    local node = (run.nodes or {})[id]
                    if not node or visited[id] or node.t == "boss" or node.t == "elite" then return false end
                    visited[id] = true
                    if id ~= run.current and node.t == "shop" and not node.used then return true end
                    for _, child in ipairs(node.edges or {}) do
                        if futureShop(child) then return true end
                    end
                    return false
                end
                if run.current and futureShop(run.current) then return nil end
                for _, id in ipairs(run.reachable or {}) do
                    if futureShop(id) then return nil end
                end
            end
        end
        return "buff"
    end
    return nil
end
function P.plan(state, opts, defs, config, memory)
    if type(state) ~= "table" or state.enabled ~= true or state.ready == false then return nil, "Dungeon not ready" end
    local run = state.run
    local function action(key, args, note) return {key = key, args = args or {}, note = note} end
    if not run then
        if opts.protect and ((tonumber(state.attempts) or -1) ~= 0 or state.endlessNext ~= true or state.attemptsInfinite == true) then
            return nil, "Daily attempts protected: waiting for Endless (" .. tostring(state.attempts or "?") .. " left)"
        end
        for _, d in ipairs(state.dungeons or {}) do
            if d.key == opts.dungeon and d.unlocked == true then return action("DungeonEnter", {d.key}, "Start " .. d.displayName) end
        end
        return nil, "Selected dungeon is locked or unavailable"
    end
    if opts.push and not run.endless then opts=table.clone(opts); opts.push=false end
    if run.inFight then return nil, "Dungeon battle in progress" end
    if run.concluded then
        return action("DungeonAckEnd", {}, "Finish run; continue automatically")
    end
    local endAt = math.clamp(math.floor(tonumber(opts.endAt) or 0), 0, 9999)
    if not pushing(run,opts) and endAt > 0 and (tonumber(run.stage) or 0) >= endAt then
        return action("DungeonAbandon", {}, "End on entering stage " .. endAt .. "; keep earned rewards")
    end
    if run.pendingReward then
        local cap = #(config.BORDER_ORDER or {1,2,3,4,5,6}) - 1
        if pushing(run,opts) then
            local reward=pushReward(run,defs,config,cap)
            if reward then return reward end
        end
        local maxed,healthyMaxed,hasSustain = 0,0,false
        local project,projectPower,fallenProject,priorityAlive
        for i,c in ipairs(run.deck or {}) do
            if excluded(c,defs) or P.rear(c,defs) or retreatOpener(c,defs) then continue end
            local tier=P.border(c)
            local name=P.definition(c,defs).name
            local hp=if c.dead then 0 else (c.hp or 1)
            if tier>=cap then
                maxed+=1
                if hp>=0.85 then healthyMaxed+=1 end
                if sustainCarry(name) then hasSustain=true end
            elseif hp>0 and (name=="Cosmic Entity" or name=="Noir") then
                priorityAlive=true
            end
            if tier<cap and tier>=3 and (carryRatings[name] or 0)>=300 then
                local power=P.score(c,defs,opts)
                if hp>=0.85 and (not projectPower or power>projectPower) then
                    project,projectPower=i,power
                elseif hp==0 and (not fallenProject or tier>P.border(run.deck[fallenProject])) then
                    fallenProject=i
                end
            end
        end
        local buildingPair = (run.stage or 1)<=2 and maxed==1
        if (run.stage or 1) >= 2 then
            local ranked, alive = readiness(run, defs)
            local revives = tonumber(run.reviveLeft) or config.REVIVE_REWARD_PER_STAGE or 0
            local lead = ranked[1]
            if alive >= 5 and (tonumber(run.respiteLeft) or 0)>0 then
                for i=1,2 do
                    local entry=ranked[i]
                    local threshold = if i==1 then (if run.stage>=3 then 0.85 else 0.75) else 0.60
                    if entry.hp>0 and entry.hp<threshold and (i==1 or lead.hp>0 or revives==0)
                        and not P.rear(run.deck[entry.index],defs) then
                        return action("DungeonRewardPick", {{option="respite",target=entry.index}},
                            "Protect carry: "..tostring(P.definition(run.deck[entry.index],defs).name))
                    end
                end
            end
            -- With a full team and recovery charges left, finish the second
            -- carry before spending a reward on a fallen first carry. A fallen
            -- third carry can wait for revival only behind two healthy anchors.
            if alive>=5 and revives>=2 and (run.lives or 0)>=3 then
                local finish
                if buildingPair and healthyMaxed==0 and lead.hp==0 then
                    finish=project
                elseif run.stage>=3 and maxed==2 and healthyMaxed==2 and not project and not priorityAlive then
                    finish=fallenProject
                end
                if finish then
                    return action("DungeonRewardPick", {{option="upgrade",target=finish}},
                        "Finish border: "..P.definition(run.deck[finish],defs).name)
                end
            end
            if revives > 0 then
                for rank, entry in ipairs(ranked) do
                    if run.deck[entry.index].dead and (rank <= 2 or alive < 5 or (rank == 3 and revives > 1 and not buildingPair)) then
                        local name = P.definition(run.deck[entry.index], defs).name
                        return action("DungeonRewardPick", {{option = "revive", target = entry.index}}, "Revive " .. tostring(name))
                    end
                end
            end
            if (tonumber(run.respiteLeft) or 0) > 0 then
                for i = 1, math.min(3, #ranked) do
                    local entry = ranked[i]
                    if entry.hp > 0 and entry.hp < (if i == 1 then 0.75 else 0.45) then
                        local name = P.definition(run.deck[entry.index], defs).name
                        return action("DungeonRewardPick", {{option = "respite", target = entry.index}}, "Heal " .. tostring(name))
                    end
                end
            end
        end
        local target, highest, noir, cosmic
        local cosmicBorder = -1
        for i, c in ipairs(run.deck or {}) do
            if excluded(c,defs) then continue end
            if not c.dead and (c.hp or 1) > 0 then
                local name = P.definition(c, defs).name
                if name == "Cosmic Entity" and P.border(c)>cosmicBorder then
                    cosmic, cosmicBorder = i, P.border(c)
                end
                if P.border(c)>=cap then continue end
                if name == "Noir" then noir = i end
                local score = abilityScore(c, defs)
                if P.rear(c, defs) or retreatOpener(c,defs) then
                    score *= 0.35
                else
                    -- A single Gold upgrade is cheap to leave behind. From
                    -- Magmatic onward, finish a good carry before starting another.
                    local tier=P.border(c)
                    if score>=275 then
                        score+=if tier>=2 then tier*17 else tier*5
                    end
                    if maxed==1 then score+=partnerBonus(name,hasSustain) end
                end
                if not highest or score > highest then target, highest = i, score end
            end
        end
        target = (cosmicBorder < cap and cosmic) or noir or target
        local name = target and P.definition(run.deck[target], defs).name
        return action("DungeonRewardPick", {{option = "upgrade", target = target}}, "Upgrade " .. (name or "available card"))
    end
    if type(run.pendingHand) == "table" then
        local payload, note = P.pick(run.pendingHand, run, defs, opts, run.pendingHand.kind == "sup", memory.lastTeam)
        if not payload then return nil, note end
        return action("DungeonHandPick", {payload}, note)
    end
    if run.draft and (tonumber(run.draft.remaining) or 0) > 0 then
        if #(run.deck or {}) == 0 and run.slots and run.slotRerollUsed ~= true and not (memory and memory.rerolled) then
            local slot, wanted = P.fateSlot(run, opts, config)
            if slot then return action("DungeonSlotReroll", {slot}, "Free Fate reroll: " .. slot .. (wanted and " (aim for " .. wanted .. ")" or "")) end
        end
        local payload, note = P.pick(run.draft, run, defs, opts, false, memory.lastTeam)
        if not payload then return nil, note end
        return action("DungeonDraftPick", {payload}, note)
    end
    local current = run.current and (run.nodes or {})[run.current]
    if current and current.t == "mystery" and #(run.reachable or {}) == 0 then
        if current.outcome == "fortuna" then
            local slot, wanted = P.fateSlot(run, opts, config)
            return action("DungeonMysteryAction", {if slot then {action = "reroll", slot = slot} else {action = "skip"}},
                if slot then "Fortuna: reroll " .. slot .. (wanted and " (aim for " .. wanted .. ")" or "") else "Fortuna: keep preferred Fates")
        elseif current.outcome == "pandora" then
            return action("DungeonMysteryAction", {{action = "skip"}}, "Pandora: preserve drafted cards")
        end
    end
    if current and current.t == "rest" and current.used ~= true then
        local revive, value, injured, count = nil, -1, nil, 0
        for i, card in ipairs(run.deck or {}) do
            if excluded(card,defs) then continue end
            if card.dead or (card.hp or 1) <= 0 then
                local power = P.score(card, defs, opts)
                if power > value then revive, value = i, power end
            elseif (card.hp or 1) < 1 then
                count += 1; injured = i
            end
        end
        if pushing(run,opts) then
            local pair=anchors(run,defs)
            for i=1,coreSize(run,pair) do
                local v=pair[i]
                if i==3 and v.tier<2 then break end
                if v.hp==0 then return action("DungeonRestPick", {{option="revive",target=v.i}}, "Rest: revive "..v.name) end
            end
            for i=1,coreSize(run,pair) do
                local v=pair[i]
                if v.hp<0.55 then return action("DungeonRestPick", {{option="heal",target=v.i}}, "Rest: protect "..v.name) end
            end
        end
        if revive then return action("DungeonRestPick", {{option = "revive", target = revive}}, "Rest: revive strongest fallen card") end
        if count == 1 then return action("DungeonRestPick", {{option = "heal", target = injured}}, "Rest: heal injured card") end
        return action("DungeonRestPick", {{option = "team"}}, "Rest: heal team")
    end
    if type(run.shop) == "table" then
        local item = P.shop(run, config, defs, opts)
        if item then return action("DungeonShopBuy", {item, 0}, "Merchant: " .. item) end
    end
    local nodeId = P.path(run, defs, memory, opts)
    if not nodeId then return nil, "Waiting for reachable nodes / server update" end
    local node = (run.nodes or {})[nodeId]
    if not node then return nil, "Unreadable dungeon node" end
    if node.t == "normal" or node.t == "elite" or node.t == "boss" or node.t == "mystery" then
        local losses = if memory.lossStage == run.stage then memory.lossStreak else 0
        local team = P.team(run, defs, opts, node.t == "boss" or node.t == "elite", memory.lastTeam, losses)
        if team.atk[1] == 0 then return nil, "No living attack cards; manual recovery required" end
        if not P.sameTeam(team, run.team) then return action("DungeonSetTeam", {team}, "Rebuild team: carry + rear helpers + attached supports") end
    end
    local payload = {nodeId = nodeId}
    if node.t == "boss" then payload.difficulty = P.bossLevel(run, opts, defs, memory) end
    return action("DungeonNodeSelect", {payload}, "Choose " .. node.t .. (if node.t == "boss" then " level " .. payload.difficulty else ""))
end
return P
-- END DUNGEON POLICY
    end)()
    local visibility = (function()
-- BEGIN DUNGEON VISIBILITY
-- Let the game restore its own HUD, focus, blur and input when closing Dungeon.
-- Closing the menu does not issue a dungeon action or abandon the active run.
return function(renderer)
    local hidden = false
    return function(hide, native, watching)
        if hide then
            hidden = true
            if native.IsOpen() then native.Close() end
            if renderer.GetFullscreenSlot() == 3 then renderer.Hide(3) end
        elseif hidden then
            hidden = false
            if watching and not native.IsOpen() then native.Open() end
        end
    end
end
-- END DUNGEON VISIBILITY
    end)()(fightRenderer)
    local initialize = (function()
-- BEGIN DUNGEON RUNTIME
-- Embedded into the standalone script. All server writes use a fixed dungeon-only allowlist.
return function(ctx)
    local P, tab, packets = ctx.policy, ctx.tab, ctx.packets
    local http = game:GetService("HttpService")
    local config = require(ctx.shared.DungeonConfig)
    local defs = require(ctx.shared.CardData).CardsById
    local native = require(ctx.modules.DungeonUI_client)
    local api = native._P1Api
    assert(type(api) == "table" and type(api.invoke) == "function", "Dungeon client API unavailable")
    local state = {enabled = false, ownsCombat = false, note = "Off", actions = 0,
        settings = {protect = true, travel = true, record = true, manual = false, endAt = 0, dungeon = "MagicalLeyline", bossLevel = 4,
            fateScores = P.fateScores(defs, config), fates = {feature = {}, pack = {}, weather = {}}}}
    local function emptyHistory()
        return {schema = 1, scriptVersion = ctx.version, build = game.PlaceVersion,
            placeId = game.PlaceId, seen = {}, recent = {}, decisions = {}, definitions = {}, battles = 0}
    end
    local history = emptyHistory()
    local folder = "CardChronicles/MultiBoss/" .. tostring(ctx.player.UserId)
    local path = folder .. "/dungeon-history.json"
    local memory = {bossCaps = {}, nodeLosses = {}}
    local revision, nextAt, lastPull, lastOpen = 0, 0, -100, -100
    local lastFingerprint, repeats, uncertain = nil, 0, nil
    local travelled, lastRender, lastRendered = false, -100, nil
    local options = {}
    local summary, historySummary, runSummary, depthSummary
    local statsPath = folder .. "/dungeon-runs.json"
    local stats = {schema=1, results={}}
    local statsError, statsDirty, retrySave
    local function flushStats()
        if not statsDirty or (retrySave and os.clock()<retrySave) then return end
        local ok = pcall(function()
            for _,dir in ipairs({"CardChronicles","CardChronicles/MultiBoss",folder}) do
                if not isfolder(dir) then makefolder(dir) end
            end
            writefile(statsPath,http:JSONEncode(stats))
        end)
        statsDirty = not ok
        retrySave = if ok then nil else os.clock()+10
    end
    if type(isfile)=="function" and type(readfile)=="function" then
        local ok, loaded = pcall(function()
            if not isfile(statsPath) then return nil end
            local data=http:JSONDecode(readfile(statsPath))
            assert(data.schema==1 and type(data.results)=="table")
            for _,v in ipairs(data.results) do assert(v=="W" or v=="L") end
            return data
        end)
        if ok and loaded then
            stats=loaded
            while #stats.results>20 do table.remove(stats.results,1); statsDirty=true end
        elseif not ok then statsError="Run stats could not be read. File preserved." end
    else statsError="Session only: file access unavailable." end
    local function totals()
        local wins,n=0,#stats.results
        for _,v in ipairs(stats.results) do if v=="W" then wins+=1 end end
        return {wins=wins,losses=n-wins,total=n,rate=if n>0 then 100*wins/n else 0}
    end
    -- A stage-3 win remains a win. Keep depth data separate from that counter.
    stats.depth=stats.depth or {}
    local function depthTotals()
        local t={strategies={},runs=0,reached4=0,reached5=0,cleared5=0,best=0}
        for _,entry in ipairs(stats.depth) do
            if entry.stage>=4 then t.reached4+=1 end
            if entry.stage>=5 then t.reached5+=1 end
            if entry.cleared5 then t.cleared5+=1 end
            if entry.strategy then
                local group=t.strategies[entry.strategy] or {runs=0,boss=0,clears=0}
                t.strategies[entry.strategy]=group
                group.runs+=1
                if entry.reachedBoss5 or entry.cleared5 then group.boss+=1 end
                if entry.cleared5 then group.clears+=1 end
            end
            t.runs+=1
            t.best=math.max(t.best,entry.stage)
        end
        return t
    end
    local function trackDepth(s,entered)
        local r=s.run
        local stage=r and tonumber(r.stage)
        local last=stats.depth[#stats.depth]
        if not r or not r.endless or not stage then
            if last and not last.closed and (entered or s.ready==true) then
                last.closed=true
                statsDirty=true
            end
            return
        end
        if entered or not last or last.map~=s.dungeonKey or stage<last.stage
            or (last.closed and not r.concluded) then
            last={id=http:GenerateGUID(false),map=s.dungeonKey,stage=stage,stages={},
                source=if state.enabled then "auto" else "manual",version=ctx.version}
            table.insert(stats.depth,last)
            if #stats.depth>20 then table.remove(stats.depth,1) end
            statsDirty=true
        end
        local function snapshot()
            local cards={}
            for i,v in ipairs(r.deck or {}) do
                cards[i]={id=v.id,border=P.border(v),hp=if v.dead then 0 else v.hp}
            end
            return {at=workspace:GetServerTimeNow(),lives=r.lives,coins=r.coins,cards=cards}
        end
        local key=tostring(stage)
        if not last.stages[key] then
            last.stage=stage
            last.stages[key]={entry=snapshot()}
            last.cleared5=stage>=6
            statsDirty=true
        end
        if stage==5 and not last.strategy then
            last.strategy=if not state.enabled then "Manual" elseif not state.settings.push then "Standard" elseif state.settings.strongStart==false then "Rotate" else "Strong"
            statsDirty=true
        end
        local st=last.stages[key]
        if not r.inFight and not r.concluded and not st.beforeBoss then
            for _,id in ipairs(r.reachable or {}) do
                local n=(r.nodes or {})[id]
                if n and n.t=="boss" then
                    st.beforeBoss=snapshot()
                    statsDirty=true
                    break
                end
            end
        end
        if r.concluded and not last.closed then
            st.final=snapshot()
            last.closed=true
            last.reason=r.endReason
            if stage==5 and r.endReason=="cleared" then last.cleared5=true end
            statsDirty=true
        end
    end
    local function trackRun(s, entered)
        trackDepth(s,entered)
        local r=s.run
        local stage=r and tonumber(r.stage)
        local marker=stats.counted
        -- Persist the latch across re-execution and repeated end/ack snapshots.
        if marker and (entered or (not r and s.ready==true)
            or (stage and (stage<marker.stage or s.dungeonKey~=marker.map
                or (marker.terminal and not r.concluded and (tonumber(r.lives) or 0)>0)))) then
            stats.counted=nil
            statsDirty=true
        end
        if stage and not stats.counted then
            local won=stage>=4 or (stage==3 and r.concluded and r.endReason=="cleared")
            local lost=r.concluded and r.endReason~="abandoned" and tonumber(r.lives)==0
            if won or lost then
                table.insert(stats.results,if won then "W" else "L")
                if #stats.results>20 then table.remove(stats.results,1) end
                stats.counted={map=s.dungeonKey,stage=stage,terminal=r.concluded==true}
                statsDirty=true
            end
        end
        if not statsError then flushStats() end
    end
    local allow = {DungeonEnter = true, DungeonSlotReroll = true, DungeonDraftPick = true,
        DungeonSetTeam = true, DungeonNodeSelect = true, DungeonRewardPick = true,
        DungeonShopBuy = true, DungeonMysteryAction = true, DungeonRestPick = true,
        DungeonHandPick = true, DungeonAckEnd = true, DungeonAbandon = true}
    local function live() return ctx.alive() end
    local function saveHistory(force)
        if not state.settings.record and not state.settings.manual and not force then return false end
        if type(writefile) ~= "function" or type(makefolder) ~= "function" then
            state.storage = "History is session-only: executor file access unavailable"; return false
        end
        local ok, err = pcall(function()
            for _, dir in ipairs({"CardChronicles", "CardChronicles/MultiBoss", folder}) do
                if not isfolder(dir) then makefolder(dir) end
            end
            local encoded = http:JSONEncode(history)
            while #encoded > 1500000 and #history.decisions > 0 do
                table.remove(history.decisions, 1); encoded = http:JSONEncode(history)
            end
            writefile(path, encoded)
        end)
        state.storage = if ok then "History saved for this account" else "History save failed: " .. tostring(err)
        return ok
    end
    if type(isfile) == "function" and type(readfile) == "function" then
        local ok, data = pcall(function() return isfile(path) and http:JSONDecode(readfile(path)) end)
        if ok and type(data) == "table" and data.schema == 1 and data.build == game.PlaceVersion
            and type(data.definitions) == "table" and type(data.decisions) == "table"
            and type(data.seen) == "table" and type(data.recent) == "table" then
            history = data
            history.scriptVersion = ctx.version
        end
    end
    local function render(force)
        if not live() or not summary or (not force and os.clock() - lastRender < 1) then return end
        lastRender = os.clock()
        if not statsError then flushStats() end
        local t=totals()
        local depth=depthTotals()
        if depthSummary then
            depthSummary:SetDesc(("Reached S4: %d | Reached S5: %d | Cleared S5: %d\nBest stage: %d | Endless runs observed: %d/20 (includes current run)"):format(
                depth.reached4,depth.reached5,depth.cleared5,depth.best,depth.runs))
        end
        runSummary:SetDesc(("Wins: %d   |   Losses: %d   |   Win rate: %s\nRuns: %d / 20   •   Clear stage 3 to win.%s"):format(
            t.wins,t.losses,if t.total>0 then ("%.1f%%"):format(t.rate) else "--",t.total,
            if statsError then "\n"..statsError elseif statsDirty then "\nSave pending. Retrying..." else ""))
        local s, run = state.server or {}, state.server and state.server.run
        local text = state.note .. "\nDaily attempts: " .. tostring(s.attempts or "?")
            .. " | Mode: " .. (if run then if run.endless then "Endless" else "Daily" else if s.endlessNext then "Endless next" else "Daily next")
            .. (if run then "\nStage: " .. tostring(run.stage or "?") .. " | Lives: " .. tostring(run.lives or "?")
                .. " | Coins: " .. tostring(run.coins or 0) .. " | Cards: " .. #(run.deck or {}) .. " + " .. #(run.supDeck or {}) .. " supports" else "")
            .. "\nConfirmed actions: " .. state.actions
            .. (if run and run.slots then "\nFates: " .. tostring(run.slots.feature) .. " / " .. tostring(run.slots.pack) .. " / " .. tostring(run.slots.weather) else "")
            .. (if state.lastChoice then "\n" .. state.lastChoice else "")
        if text ~= lastRendered then summary:SetDesc(text); lastRendered = text end
        historySummary:SetDesc("Recorded battles: " .. tostring(history.battles or 0)
            .. " | Recent logs: " .. #history.recent .. " / 50\n"
            .. "Decisions: " .. #history.decisions .. " / 150 | " .. (if state.settings.manual and not state.enabled then "Manual recording" elseif state.settings.record and state.enabled then "Auto recording" else "Idle")
            .. "\n" .. tostring(state.storage or "Local history only. Export the JSON file to share for review."))
    end
    local function halt(note)
        state.note = note
        state.halted = true
    end
    local function pull()
        local ok, s = pcall(function() return packets.DungeonGetState:Fire() end)
        if ok and type(s) == "table" and s.enabled ~= nil then
            state.server, lastPull = s, os.clock()
            return s
        end
        state.note = "Could not read dungeon state; retrying"
        return nil
    end
    local function optionsFor(s)
        local opts = table.clone(state.settings)
        opts.push=opts.push and s.run~=nil and s.run.endless==true
        opts.dungeon = if s.run then s.dungeonKey or opts.dungeon else opts.dungeon
        return opts
    end
    local function fingerprint(s, action)
        local r = s.run
        -- Deliberately exclude recharge/countdown clocks; they do not prove an action completed.
        return http:JSONEncode({action.key, action.args, s.attempts, s.pendingGen,
            r and {r.current, r.stage, r.lives, r.wins, r.coins, r.inFight, r.concluded,
                r.draft, r.pendingHand, r.pendingReward, r.slots, r.slotRerollUsed, r.team,
                r.deck, r.supDeck, r.shop, r.reachable}})
    end
    local function observeEnemies(b)
        if not b or not b.record or b.stage~=5 or not b.endless or b.enemies or not ctx.renderer then return end
        pcall(function()
            for _,slots in pairs(getupvalues(ctx.renderer.HasFight)) do
                if type(slots)~="table" then continue end
                for slot=1,2 do
                    local fight=slots[slot]
                    if type(fight)~="table" or not tostring(fight.fightType):lower():find("dungeon",1,true) then continue end
                    local enemies={}
                    for i,v in ipairs((fight.roster or {}).p2 or {}) do
                        enemies[i]={name=v.name,maxHp=v.maxHp,border=v.border}
                    end
                    if #enemies>0 then b.enemies=enemies; return end
                end
            end
        end)
    end
    local function fifthResult(b,won,node)
        local last=stats.depth[#stats.depth]
        if not b.endless or b.stage~=5 or not last or last.id~=b.depthId then return end
        last.fights5=last.fights5 or {}
        local fight={at=b.startedAt,node=b.node,step=(node and node.col) or b.step,kind=b.encounter,won=won,
            lives=b.livesAfter,cards=b.cards,enemies=b.enemies,source=b.source,stageAfter=b.stageAfter}
        if b.encounter=="boss" then last.reachedBoss5=true end
        for _,card in ipairs(b.cards) do
            if card.kind~="attack" then continue end
            local after=(b.deckAfter or {})[((b.team or {}).atk or {})[card.slot]]
            if after and after.id==card.id then
                card.hpAfter=if after.dead then 0 else after.hp
                if not last.firstFall and not card.rearHelper and P.border(card)>=3 and (card.hp or 1)>0 and card.hpAfter==0 then
                    last.firstFall={fight=#last.fights5+1,name=card.name,step=fight.step}
                end
            end
        end
        table.insert(last.fights5,fight)
        statsDirty=true
    end
    local function reconcileBattle(s)
        local b, r = history.active, s.run
        if not b then return end
        -- Stage and cumulative wins cannot go backwards within a run.
        -- Discard a stale pending result before attributing any win or loss.
        local function regressed(current, prior)
            return tonumber(current) and tonumber(prior) and tonumber(current) < tonumber(prior)
        end
        if not r or s.dungeonKey ~= b.dungeon or regressed(r.stage, b.stage)
            or regressed(r.wins, b.wins) then
            history.active = nil; saveHistory(); return
        end
        local currentNode = (r.nodes or {})[b.node]
        if b.encounter == "mystery" and currentNode and currentNode.outcome and currentNode.outcome ~= "fight" then
            history.active = nil; saveHistory(); return
        end
        if r.inFight then b.sawFight = true; observeEnemies(b); return end
        local won
        if tonumber(r.lives) and tonumber(b.lives) and r.lives < b.lives then won = false
        elseif (tonumber(r.wins) or 0) > b.wins or (tonumber(r.stage) or 1) > b.stage
            or (r.concluded == true and r.endReason == "cleared") then won = true end
        if won ~= nil then
            local prior = if memory.lossStage == b.stage then memory.lossStreak or 0 else 0
            memory.lossStage, memory.lossStreak = b.stage, if won then 0 else prior + 1
            b.stageAfter = r.stage
            if not won then
                if b.encounter == "boss" then
                    memory.bossCaps[b.stage] = math.max(1, b.level - 1)
                else
                    local key = tostring(b.stage) .. ":" .. tostring(b.node)
                    memory.nodeLosses[key] = (memory.nodeLosses[key] or 0) + 1
                end
            end
            b.livesAfter, b.deckAfter, b.supportsAfter = r.lives, r.deck, r.supDeck
            if b.record and P.recordBattleResult(history, b, won) then
                fifthResult(b,won,currentNode)
                state.lastResult = if won then "Won" else "Lost"
            end
            history.active = nil; saveHistory()
        elseif b.sawFight or workspace:GetServerTimeNow() - b.startedAt > 30 then
            -- A closed battle without authoritative win/life progress is not training evidence.
            halt("Battle result could not be confirmed. Check the run, then toggle Auto Dungeon off/on.")
        end
    end
    local function recordBattle(s, action, runId)
        local r = s.run
        local n = r and (r.nodes or {})[action.args[1].nodeId]
        if not runId and (not n or (n.t ~= "boss" and n.t ~= "normal" and n.t ~= "elite" and n.t ~= "mystery")) then return end
        local level = action.args[1].difficulty or 1
        local cards = {}
        local function add(c, slot, kind)
            if not c then return end
            local d = P.definition(c, defs)
            table.insert(cards, {id = c.id, name = d.name, border = c.border, up = c.up,
                hp = c.hp, slot = slot, kind = kind, rearHelper = P.rear(c, defs)})
            if runId or state.settings.record then history.definitions[tostring(c.id)] = {name = d.name, type = d.type,
                abilityName = d.abilityName, abilityDesc = d.abilityDesc} end
        end
        for slot, idx in ipairs((r.team or {}).atk or {}) do add((r.deck or {})[idx], slot, "attack") end
        for slot, idx in pairs((r.team or {}).sup or {}) do add((r.supDeck or {})[idx], tonumber(slot), "attached support") end
        local battle = {source = if runId then "manual" else "auto", runId = runId or (r.endless and stats.depth[#stats.depth] and stats.depth[#stats.depth].id), key = http:GenerateGUID(false), dungeon = s.dungeonKey,
            depthId=stats.depth[#stats.depth] and stats.depth[#stats.depth].id,step=n and n.col,
            node = action.args[1].nodeId, stage = tonumber(r.stage) or 1, encounter = n and n.t or "unknown",
            version = ctx.version, endless = r.endless,
            level = level, lives = r.lives, wins = tonumber(r.wins) or 0, startedAt = workspace:GetServerTimeNow(),
            team = r.team, fates = r.slots, cards = cards, record = runId ~= nil or state.settings.record}
        if runId then return battle end
        memory.lastTeam = r.team
        history.active = battle
        saveHistory()
    end
    local function logDecision(s, action, source, runId)
        local r = s.run or {}
        local entry = {source = source, runId = runId or (r.endless and stats.depth[#stats.depth] and stats.depth[#stats.depth].id), version = ctx.version, reviveLeft = r.reviveLeft, respiteLeft = r.respiteLeft,
            reachable = if action.key == "DungeonNodeSelect" then r.reachable else nil, at = workspace:GetServerTimeNow(), dungeon = s.dungeonKey,
            action = action.key, args = action.args, reason = action.note, stage = r.stage, endless = r.endless,
            lives = r.lives, coins = r.coins, fates = r.slots, deck = r.deck, supports = r.supDeck,
            offers = r.pendingHand or r.draft, team = r.team}
        local last=stats.depth[#stats.depth]
        if r.endless and r.stage==5 and last and (entry.offers or action.key=="DungeonShopBuy") then
            last.choices5=last.choices5 or {}
            table.insert(last.choices5,{at=entry.at,action=entry.action,offers=entry.offers,args=entry.args,coins=entry.coins})
            if #last.choices5>50 then table.remove(last.choices5,1) end
            statsDirty=true
        end
        table.insert(history.decisions, entry)
        while #history.decisions > 150 do table.remove(history.decisions, 1) end
        for _, group in ipairs({r.deck or {}, r.supDeck or {}, (entry.offers or {}).offers or {}}) do
            for _, card in ipairs(group) do
                local d = P.definition(card, defs)
                local id = if type(card) == "table" then card.id else card
                history.definitions[tostring(id)] = {name = d.name, type = d.type,
                    abilityName = d.abilityName, abilityDesc = d.abilityDesc}
            end
        end
    end
    local previous, manualId, manualBattle
    local function observe()
        local s = api.state()
        if not s or s == previous then return end
        local old = previous
        trackRun(s)
        previous, state.server = s, s
        local r, before = s.run, old and old.run
        if not r then
            if before then saveHistory() end
            manualId, manualBattle = nil, nil
            state.note = "Manual recording: waiting for a run"
            return
        end
        state.note = "Manual recording: observing your run"
        local fresh = not before or old.dungeonKey ~= s.dungeonKey or (before.concluded and not r.concluded)
            or (r.stage or 1) < (before.stage or 1)
        if fresh then
            manualId, manualBattle = http:GenerateGUID(false), nil
            before, old = r, s
        end
        local changed = false
        local function log(key, data, snapshot)
            logDecision(snapshot or old, {key = key, args = {data}, note = "Observed in dungeon UI"}, "manual", manualId)
            changed = true
        end
        if fresh then log("RunObserved", {endless = r.endless, inFight = r.inFight}) end
        local function differs(x,y) return http:JSONEncode(x or {}) ~= http:JSONEncode(y or {}) end
        if differs(before.slots,r.slots) then log("FatesChanged", r.slots) end
        if differs(before.team,r.team) then log("TeamChanged", r.team) end
        local offer = before.pendingHand or before.draft
        local nextOffer = r.pendingHand or r.draft
        if offer and not r.concluded and differs(offer,nextOffer) then
            local pick = {offerId = offer.offerId, unknown = true}
            for _, field in ipairs({"deck","supDeck"}) do
                for i,c in ipairs(r[field] or {}) do
                    local prior = (before[field] or {})[i]
                    if not prior or prior.id ~= c.id then
                        pick.card, pick.deck, pick.index = c, field, i
                        local matches = 0
                        for j,o in ipairs(offer.offers or {}) do
                            if tostring(type(o)=="table" and o.id or o) == tostring(c.id) then
                                matches += 1; pick.option = j
                            end
                        end
                        if matches ~= 1 then pick.option = nil end
                        pick.unknown = matches == 0
                    end
                end
            end
            log(before.pendingHand and "DungeonHandPick" or "DungeonDraftPick", pick)
        end
        for i,c in ipairs(r.deck or {}) do
            local prior = (before.deck or {})[i]
            if prior and prior.id == c.id and P.border(c) > P.border(prior) then
                log("Upgrade", {index = i, card = c})
            end
        end
        for item,count in pairs((r.shop or {}).buys or {}) do
            local prior = ((before.shop or {}).buys or {})[item] or 0
            if count > prior then log("DungeonShopBuy", {item = item, count = count-prior, coinsAfter = r.coins}) end
        end
        -- During combat current can still point at the last cleared room (even a shop).
        -- Preserve the team on entry and assign the encounter only upon confirmation.
        if r.inFight and (fresh or not before.inFight) then
            local target = before.current ~= r.current and r.current or nil
            if not target and #(before.reachable or {}) == 1 then target = before.reachable[1] end
            manualBattle = recordBattle(s, {args = {{nodeId = target}}}, manualId)
            observeEnemies(manualBattle)
            manualBattle.start = s
            manualBattle.level = r.difficulty
        elseif manualBattle and r.inFight then observeEnemies(manualBattle)
        elseif manualBattle and not r.inFight then
            local battle = manualBattle
            local lost = r.lives and battle.lives and r.lives < battle.lives
            local advanced = (r.stage or 1) > battle.stage or r.endReason == "cleared"
            local won = (r.wins or 0) > battle.wins or advanced
            if lost or won then
                local start = battle.start
                battle.start = nil
                local nodes = start.run.nodes or {}
                if advanced then
                    battle.encounter = "boss"
                    for id, node in pairs(nodes) do
                        if node.t == "boss" then battle.node = id; break end
                    end
                    local result = (r.bossResults or {})[battle.stage]
                    if type(result) == "table" then battle.level = result.difficulty or battle.level end
                elseif r.current and (r.current ~= start.run.current or (not battle.node and not start.run.reachable)) then
                    battle.node = r.current
                    battle.encounter = ((r.nodes or {})[r.current] or nodes[r.current] or {}).t or "unknown"
                end
                if battle.encounter ~= "boss" then battle.level = nil end
                log("DungeonNodeSelect", {nodeId = battle.node, encounter = battle.encounter, difficulty = battle.level}, start)
                battle.stageAfter = r.stage
                battle.livesAfter, battle.deckAfter, battle.supportsAfter = r.lives, r.deck, r.supDeck
                if P.recordBattleResult(history,battle,not lost) then fifthResult(battle,not lost,nodes[battle.node]) end
                changed = true
                manualBattle = nil
            end
        elseif not r.inFight and r.current and r.current ~= before.current then
            local node = (r.nodes or {})[r.current]
            if node then log("DungeonNodeSelect", {nodeId = r.current, encounter = node.t}, s) end
        end
        if r.concluded and not before.concluded then log("RunEnded", {reason = r.endReason}, s) end
        if changed then saveHistory() end
    end
    local lastAccepted, acceptedAt
    local function tick()
        if not state.enabled and state.settings.manual then observe(); return end
        if not state.enabled or state.halted or os.clock() < nextAt then return end
        local token = revision
        local s = pull()
        if not s or not live() or not state.enabled or token ~= revision then return end
        trackRun(s)
        reconcileBattle(s)
        if state.halted then return end
        if history.active and s.run and not s.run.inFight then
            state.note = "Waiting for authoritative battle result"
            return
        end
        -- P.plan computes the path only when visiting a node.
        local opts = optionsFor(s)
        local action, note = P.plan(s, opts, defs, config, memory)
        if not action then
            state.note = note
            return
        end
        -- Only world movement conflicts with a pending boss. Dungeon actions use their own API.
        if state.settings.travel and not travelled and ctx.bossPending() then
            state.note = "Waiting for Auto Boss before travelling to Dungeons"
            return
        end
        local transition=action.key=="DungeonNodeSelect" or action.key=="DungeonEnter"
        if transition and ctx.bossStarting and ctx.bossStarting() then
            state.note="Waiting for boss start confirmation"
            nextAt=os.clock()+0.25
            return
        end
        local fp = fingerprint(s, action)
        if fp == lastAccepted and os.clock()-acceptedAt < 1.2 then
            nextAt = acceptedAt+1.2
            return
        end
        if uncertain then
            if fp == uncertain then halt("Previous action unconfirmed. Check the run, then toggle off/on to reconcile."); return end
            uncertain = nil
        end
        if fp == lastFingerprint then repeats += 1 else lastFingerprint, repeats = fp, 0 end
        if repeats >= 3 then halt("No server progress: " .. action.key .. ". Check the run, then toggle off/on."); return end
        if state.settings.travel and not travelled then
            ctx.cancelWalk()
            packets.WorldTeleportRequest:Fire("Dungeons")
            travelled, nextAt, state.note = true, os.clock() + 2, "Teleporting to Dungeons"
            return
        end
        if not state.settings.hideUI and not native.IsOpen() and os.clock() - lastOpen > 5 then
            native.Open(); lastOpen = os.clock()
            nextAt = os.clock() + 1
            return
        end
        if not allow[action.key] then error("Unsupported dungeon action: " .. tostring(action.key)) end
        if action.key == "DungeonAbandon" then
            -- Re-evaluate from a fresh state. Only the explicitly selected stage threshold permits abandonment.
            s = pull()
            if not s or not live() or not state.enabled or token ~= revision then return end
            local checked = P.plan(s, optionsFor(s), defs, config, memory)
            if not checked or checked.key ~= "DungeonAbandon" then state.note = "Stage completion changed; synchronizing"; return end
            action = checked
        end
        if action.key == "DungeonShopBuy" and not ({support = true, respite = true, buff = true})[action.args[1]] then
            error("Unsupported merchant item")
        end
        if action.key == "DungeonEnter" then
            -- Recheck immediately before entry: a daily attempt may have recharged since the previous poll.
            s = pull()
            if not s or not live() or not state.enabled or token ~= revision then return end
            local checked, why = P.plan(s, optionsFor(s), defs, config, memory)
            if not checked or checked.key ~= "DungeonEnter" then state.note = why or "Entry state changed; rechecking"; return end
            action = checked
            memory.bossCaps = {}
            memory.lossStage, memory.lossStreak = nil, 0
            memory.lastTeam = nil
            memory.nodeLosses = {}
            memory.rerolled = false
        elseif action.key == "DungeonSlotReroll" then
            memory.rerolled = true
        elseif action.key == "DungeonDraftPick" and not state.settings.hideUI then
            api.enter() -- Advance only the native intro UI, without consuming another run.
        elseif action.key == "DungeonNodeSelect" then
            state.starting=true
            recordBattle(s, action)
        end
        if not live() or not state.enabled or token ~= revision then state.starting=false; return end
        if action.key=="DungeonEnter" and ctx.bossStarting and ctx.bossStarting() then
            lastFingerprint=nil
            nextAt=os.clock()+0.25
            return
        end
        state.starting=transition
        local ok, result = pcall(api.invoke, action.key, table.unpack(action.args))
        state.starting=false
        if transition then state.settleUntil=os.clock()+0.45 end
        if not live() then return end
        nextAt = os.clock() + 1.2
        state.lastChoice = action.note
        if ok and type(result) == "table" and result.ok ~= false then
            lastAccepted,acceptedAt = fp,os.clock()
            nextAt = acceptedAt + (if action.key=="DungeonNodeSelect" then 0.55 else 0.25)
            state.actions += 1
            state.note = action.note
            if type(result.state) == "table" then
                state.server = result.state
                trackRun(result.state,action.key=="DungeonEnter")
            elseif action.key=="DungeonEnter" or action.key=="DungeonAckEnd" then
                trackRun({ready=true},true)
            end
            if state.settings.record then
                logDecision(s, action, "auto")
                if action.key == "DungeonEnter" or action.key == "DungeonAckEnd" or action.key == "DungeonAbandon" then saveHistory() end
            end
        elseif ok and type(result) == "table" and result.ok == false then
            state.note = "Server rejected " .. action.key .. ": " .. tostring(result.reason or "unknown")
            state.lastRejection = state.note
            if action.key == "DungeonNodeSelect" then history.active = nil; saveHistory() end
            nextAt = os.clock() + math.max(3, tonumber(result.secondsLeft or result.retryAfter) or 0)
        else
            -- Re-query before deciding anything else; never blindly repeat an uncertain purchase/entry.
            uncertain = fp
            state.note = "Action unconfirmed; synchronizing before continuing"
        end
    end
    local function onSetting(key, value)
        if key == "manual" then
            previous, manualId, manualBattle = nil, nil, nil
            if not state.enabled then state.note = value and "Manual recording: waiting for dungeon UI" or "Off" end
        end
        state.settings[key] = value
        revision += 1; nextAt = 0; lastFingerprint = nil; repeats = 0
    end
    tab:AddParagraph({Title = "Dungeon automation", Content = "Drafts by ability/border/team role; keeps rear helpers and attaches supports to carries. No Robux purchases or Banish. Abandon is used only when entering your selected end stage."})
    local function toggle(id, title, key, default, description)
        local option = tab:AddToggle(id, {Title = title, Default = default, Description = description})
        option:OnChanged(function(v) onSetting(key, v == true) end)
        options[key] = option
        return option
    end
    local enable = tab:AddToggle("CCAutoDungeon", {Title = "Auto Dungeon", Default = false})
    local hideOption = tab:AddToggle("CCDungeonHideUI", {Title="Hide Dungeon UI", Default=false,
        Description="Hide the map, choices, popups and dungeon fights while Auto Dungeon runs."})
    local function updateVisibility()
        if not ctx.visibility then return end
        local watching=state.enabled and live()
        local ok,err=pcall(ctx.visibility, watching and state.settings.hideUI and not state.halted, native, watching)
        if not ok then
            pcall(ctx.visibility,false,native,false)
            state.settings.hideUI=false
            warn("[CC Dungeon UI] "..tostring(err))
        end
    end
    options.hideUI=hideOption
    hideOption:OnChanged(function(v)
        state.settings.hideUI=v==true
        updateVisibility()
    end)
    runSummary = tab:AddParagraph({Title="Run results • Last 20", Content="Loading run results"})
    options.enabled = enable
    enable:OnChanged(function(v)
        previous, manualId, manualBattle = nil, nil, nil
        state.enabled = v == true; state.halted = false
        updateVisibility()
        state.ownsCombat = false; travelled = false
        revision += 1; nextAt = 0; lastFingerprint = nil; repeats = 0
        state.note = if state.enabled then "Synchronizing dungeon" else "Off (current battle continues)"
        if not state.enabled and state.settings.record then saveHistory() end
    end)
    toggle("CCDungeonProtectDaily", "Protect daily attempts", "protect", true,
        "Resume existing runs. Start a new run only when the server says Endless is next and daily attempts are zero.")
    toggle("CCDungeonTravel", "Auto travel and reopen dungeon", "travel", true)
    local dungeonNames = { ["Magical Leyline"] = "MagicalLeyline", ["Dragon's Den"] = "DragonsDen" }
    local dungeonOption = tab:AddDropdown("CCDungeonMap", {Title = "Dungeon", Values = {"Magical Leyline", "Dragon's Den"}, Default = 1})
    dungeonOption:OnChanged(function(v) onSetting("dungeon", dungeonNames[v] or "MagicalLeyline") end)
    options.dungeon = dungeonOption
    local levelOption = tab:AddSlider("CCDungeonBossLevel", {Title = "Maximum boss level", Default = 4, Min = 1, Max = 4, Rounding = 0})
    levelOption:OnChanged(function(v) memory.bossCaps = {}; onSetting("bossLevel", math.clamp(math.floor(v), 1, 4)) end)
    options.bossLevel = levelOption
    toggle("CCDungeonPush", "Endless: push past Stage 5", "push", true,
        "Climb until defeat. Ignore End on entering stage in Endless. Boss level caps: 3 / 2 / 1 from Stage 3 onward.")
    toggle("CCDungeonStrongStart","Stage 5+: strongest first","strongStart",true,
        "Endless push only. Start normal fights with the strongest healthy attacker. Turn off for conservative opening order.")
    depthSummary=tab:AddParagraph({Title="Endless depth",Content="Waiting for an Endless run"})
    local endOption = tab:AddInput("CCDungeonEndOnStage", {Title = "End on entering stage",
        Description = "Ignored in Endless push mode. Otherwise 4 ends on entering stage 4. 0 disables Auto End.",
        Default = "0", Placeholder = "0, 1, 2, 3, 4, 5, ...", Finished = true})
    endOption:OnChanged(function(v)
        local n = tonumber(v)
        if n and n == n and n >= 0 and n <= 9999 then onSetting("endAt", math.floor(n)) end
    end)
    options.endAt = endOption
    for _, row in ipairs({{"feature", "Feature Fate", config.SLOT_FEATURES}, {"pack", "Pack Fate", config.SLOT_PACKS},
        {"weather", "Weather Fate", config.SLOT_WEATHERS}}) do
        local key = row[1]
        local labels = {animeGame = "Game", monochrome = "Monochrome", tagteam = "Tag-Team", villain = "Villain",
            limited = "Limited Event", raid = "Raid Cards", worldTower = "World Boss + Tower", bosses = "Boss + Hidden Boss",
            GreatCataclysm = "Great Cataclysm", ["Celestial'sDomain"] = "Celestial's Domain"}
        local values, reverse = {}, {}
        for _, value in ipairs(row[3] or {}) do
            local label = labels[value] or value; table.insert(values, label); reverse[label] = value
        end
        local option = tab:AddDropdown("CCDungeonFate_" .. key, {Title = row[2] .. " preferences", Values = values, Multi = true, Default = {}})
        option:OnChanged(function(v)
            local selected = {}
            for label, on in pairs(v or {}) do if on and reverse[label] then selected[reverse[label]] = true end end
            state.settings.fates[key] = selected; revision += 1
        end)
        options["fate_" .. key] = option
    end
    tab:AddParagraph({Title = "Fate rerolls", Content = "Empty preferences use card ratings. One free opening reroll targets the largest improvement. Selected preferences take priority."})
    tab:AddParagraph({Title = "Team and route", Content = "Automatic carry, rear helper and support selection. Stage 2: seek elites when healthy, recover before the boss. Stage 3+: avoid elites and seek campfires. Injuries lower boss difficulty. Endless push builds a third carry after two Chronicle attackers."})
    toggle("CCDungeonRecord", "Record dungeon history", "record", true,
        "Save choices, offers, teams, Fates and battle results locally. Export the file for manual review; ratings never change automatically.")
    toggle("CCDungeonManual", "Record Manual Runs", "manual", false,
        "Observe dungeon UI changes while Auto Dungeon is off. Works independently of automatic history. Export both with Export dungeon history.")
    summary = tab:AddParagraph({Title = "Dungeon status", Content = "Off"})
    historySummary = tab:AddParagraph({Title = "History status", Content = "Loading local history"})
    function state.exportHistory()
        local exported = folder .. "/dungeon-history-export.json"
        if saveHistory(true) then
            local copy = table.clone(history); copy.seen = nil; copy.endlessDepth=stats.depth
            local ok, err = pcall(writefile, exported, http:JSONEncode(copy))
            state.storage = if ok then "Attach workspace/" .. exported .. " in chat." else "Export failed: " .. tostring(err)
            render(true)
            return {ok = ok, path = if ok then exported else nil, error = if ok then nil else tostring(err)}
        end
        render(true)
        return {ok = false, error = state.storage}
    end
    tab:AddButton({Title = "Export dungeon history", Callback = state.exportHistory})
    tab:AddButton({Title = "Reset dungeon history", Callback = function()
        previous, manualId, manualBattle = nil, nil, nil
        history = emptyHistory()
        memory.bossCaps = {}; saveHistory(true); render(true)
    end})
    tab:AddButton({Title = "Refresh dungeon status", Callback = function() pull(); render(true) end})
    function state.configure(args)
        for key, value in pairs(args) do
            if key ~= "enabled" and options[key] then options[key]:SetValue(value) end
        end
        if args.enabled ~= nil then enable:SetValue(args.enabled == true) end
    end
    function state.status()
        local s, r = state.server or {}, state.server and state.server.run
        return {enabled = state.enabled, halted = state.halted, note = state.note, ownsCombat = state.ownsCombat, runStats=totals(),endlessDepth=depthTotals(),push=state.settings.push,
            attempts = s.attempts, endlessNext = s.endlessNext, actions = state.actions,
            stage = r and r.stage, lives = r and r.lives, inFight = r and r.inFight, lastChoice = state.lastChoice,
            manual = state.settings.manual, decisions = #history.decisions, recordedBattles = history.battles, storage = state.storage, bossCaps = memory.bossCaps,
            endOnStage = if state.settings.push and r and r.endless then 0 else state.settings.endAt, bossLevel = state.settings.bossLevel,
            selectedDungeon = state.settings.dungeon, fates = state.settings.fates,
            protectDaily = state.settings.protect, lastRejection = state.lastRejection}
    end
    table.insert(ctx.cleanup, function()
        state.enabled = false; state.ownsCombat = false; revision += 1
        updateVisibility()
        if state.settings.record then saveHistory() end
    end)
    task.spawn(function()
        while live() do
            setthreadidentity(8)
            local ok, err = pcall(tick)
            if not ok then
                state.starting=false
                if state.enabled then halt("Dungeon paused: " .. tostring(err))
                else state.note = "Manual recording error: " .. tostring(err) end
                warn("[CC Dungeon] " .. tostring(err))
            end
            if state.settings.hideUI then updateVisibility() end
            render(false)
            local delay = if state.enabled then 1.2 elseif state.settings.manual then 0.25 else 3
            if state.enabled and not state.halted and nextAt>os.clock() then
                delay=math.clamp(nextAt-os.clock(),0.05,1.2)
            end
            task.wait(delay)
        end
    end)
    render(true)
    return state
end
-- END DUNGEON RUNTIME
    end)()
    phase = "Dungeon"
    dungeonAutomation = initialize({renderer=fightRenderer, policy = policy, tab = dungeonTab, visibility = visibility, packets = packets, shared = RS.Shared,
        modules = modules, player = player, cleanup = cleanupTasks, version = SCRIPT_VERSION,
        alive = function() return alive and not Kamio.Unloaded end,
        bossPending = function() return pending ~= nil end,
        bossStarting = function() return bossTickets.lock or (pending and pending.starting) end,
        cancelWalk = function()
            if giftPickup.busy then giftPickup.cancel("Travelling to Dungeons") end
            cancelWalk()
        end})
    phase = "Tournament"
    local tourPolicy = (function()
-- BEGIN TOURNAMENT POLICY
-- Tournament decisions only. Uses the weekly pool, not the account inventory.
local P = {}
P.targetRank=2
function P.floorTarget(s)
    if tonumber(s.week)==24 then return 600 end
end
local rating = {
    ["Hamon Practitioners"]=325, ["The Last Vampire"]=348, ["Grim Reaper"]=315,
    ["The Miracle"]=275, ["Star Of Ruin"]=327, ["Star Swordsmasters"]=279,
    ["Restructurer"]=307, ["Mother Shadow"]=326,
    ["Hunter Chairman"]=285, ["Red Judas"]=263, ["White Tiger"]=272,
    ["Sword Saint"]=246, ["The Balance"]=254, ["Majin Warrior"]=287,
    ["Ogre Princess"]=255, ["Nameless Monster"]=285,
    ["Aeon Robot"]=255, ["Human Typhoon"]=237, ["Six Path"]=234,
    ["Witch of Envy"]=370, ["Turbo Granny"]=311, ["Calligraphy Brush"]=300,
    ["Cavalry Captain"]=272, ["Scales of Balance"]=239, ["Sage's inheritance"]=0,
}
local builds = {
    {name="Sustain", boost={["The Last Vampire"]=32,["Hamon Practitioners"]=28,["Star Of Ruin"]=42}},
    {name="Guard", boost={["Mother Shadow"]=85,["White Tiger"]=65}},
    {name="Burst", boost={["Hunter Chairman"]=72,["Grim Reaper"]=50,["Aeon Robot"]=68}},
    {name="Attrition", boost={["Restructurer"]=62,["The Miracle"]=76,["Nameless Monster"]=55}},
    {name="Pressure", boost={["Red Judas"]=72,["Majin Warrior"]=62,["Hunter Chairman"]=52}},
    {name="Control", boost={["Nameless Monster"]=88,["The Balance"]=98,["Mother Shadow"]=81,["Restructurer"]=73}},
    {name="Counter", boost={["White Tiger"]=90,["Restructurer"]=80,["Grim Reaper"]=56,["Hunter Chairman"]=85}},
    {name="Disrupt", boost={["Six Path"]=104,["Human Typhoon"]=95,["Hunter Chairman"]=42}},
}
local EVOLUTION="relic_evolution"
local branches={"DMG_MAIN","DMG_CRIT","DMG_LIFESTEAL","HP_MAIN","HP_DODGE","HP_REDUC"}
local function remainingStars(loadout)
    local used=0
    for _,key in ipairs(branches) do used+=loadout.const[key] or 0 end
    return 25-math.max(used,tonumber(loadout.constUsed) or 0)
end
-- Keep every existing level, including paths outside the preferred build.
function P.nextGear(plan,loadout)
    if plan.adaptive and (loadout.const.HP_REDUC or 0)>0 then
        return "TournamentConstRefund"
    end
    local left=remainingStars(loadout)
    if left>0 then
        for _,key in ipairs(branches) do
            local current=loadout.const[key] or 0
            if current<5 then
                return "TournamentConstPurchase",{key=key,level=math.min(5,current+left)}
            end
        end
    end
    local relic=if plan.adaptive and plan.relic=="relic_wrath" then "relic_wrath" else EVOLUTION
    if loadout.relic~=relic then return "TournamentRelicEquip",relic end
end

local function sortScore(a,b)
    if a.score==b.score then return a.id<b.id end
    return a.score>b.score
end
local traits={
    solid_frame_1={0,1},solid_frame_2={0,3},solid_frame_3={0,5},
    sharp_edge_1={1,0},sharp_edge_2={3,0},sharp_edge_3={5,0},
    reinforced_body={2.5,2.5},focused_strength={3.75,3.75},storm_vanguard={5,5},
    fortune_infusion={5,5},void_hunter={7.5,7.5},divine_blessing={10,10},
    abyss_sovereign={15,15},astral_overlord={20,20},seraphim={25,25},nephilim={30,30},chrono_breaker={35,35},
}
local function traitBoost(trait)
    local t=traits[trait]
    if t then return 1+t[1]/100,1+t[2]/100 end
    return 1,1
end
-- Use the same stats as the tournament history panel for the last defeat.
-- Only compare a wave if it is still the next fight and its IDs match.
function P.matchup(s,api,tags)
    local deaths=s.deaths or {}
    local last=deaths[#deaths]
    if not last or last.f~=s.floor+1 or not last.w then return end
    local wave=api.RollWave(s.week,last.f,s.modifier)
    if not wave or #wave==0 or #wave~=#last.w then return end
    local info={total=0,size=#wave,opening=wave[1].damage,names={},stats={},monsters={},villains={},
        enemies={},front=wave[1].def and wave[1].def.name}
    for i,v in ipairs(wave) do
        if not v.def or tonumber(v.def.id)~=tonumber(last.w[i]) then return end
        info.total+=v.damage+v.maxHp
        info.names[v.def.name]=true
        info.enemies[v.def.name]={monster=tags and tags.HasTag(v.def.id,"monster"),
            villain=tags and tags.HasTag(v.def.id,"villain"),position=i}
        if i==2 then info.second=v.def.name elseif i==3 then info.third=v.def.name end
        local text=string.lower(v.def.abilityDesc or "")
        local enemy=info.enemies[v.def.name]
        if text:find("damage reduction",1,true) or text:find("shield",1,true) then info.armor=true end
        if text:find("every turn",1,true) or text:find("each turn",1,true) then info.scaling=true end
        if text:find("reduce their max hp",1,true) then info.maxCut=true end
        if text:find("dodge",1,true) or text:find("negate incoming",1,true) or text:find("negate the first",1,true) then
            enemy.avoidance=true
            info.avoidance=(info.avoidance or 0)+1
        end
        if text:find("stun",1,true) or text:find("freeze",1,true) then info.control=true end
        if text:find("on entry",1,true) and (text:find("stun the",1,true) or text:find("freeze the",1,true)
            or text:find("time stop the",1,true)) then enemy.entryControl=true end
        if text:find("overkill",1,true) then info.overkill=true end
        if text:find("every time this card is hit",1,true) or text:find("whenever this card is hit",1,true)
            or text:find("every other time this card is hit",1,true) or text:find("each time this card is hit",1,true) then
            enemy.punishHits=true
            info.punishHits=true
        end
    end
    local totals=(s.draft or {}).totals or {}
    local axes={}
    for _,a in ipairs(s.axes or {}) do
        local mult=a.mult+math.sign(a.mult-1)*(totals.axisAmplify or 0)/100
        if mult<1 then mult+= (1-mult)*(totals.axisSoftenPct or 0)/100 end
        table.insert(axes,{axis=a.axis,mult=mult})
    end
    for _,card in ipairs(s.pool) do
        if tags and tags.HasTag(card.id,"monster") then info.monsters[card.id]=true end
        if tags and info.names["Hero of Humanity"] and tags.HasTag(card.id,"villain") then
            info.villains[card.id]=true
        end
        local dmg,hp=api.FinalCardStats(card.atk,card.hp,card.id,axes,false,(s.loadout or {}).const or {DMG_MAIN=5,HP_MAIN=5})
        local trait=((s.draft or {}).traits or {})[tostring(card.id)]
        local dmgMult,hpMult=traitBoost(trait)
        dmg*=dmgMult
        hp*=hpMult
        local power=dmg*(1+((totals.dmgPct or 0)+(totals.momentumPct or 0))/100)+hp*(1+(totals.hpPct or 0)/100)
        info.stats[card.id]={power=power,hp=hp*(1+(totals.hpPct or 0)/100)}
    end
    info.support=1.1+(totals.attunedPct or 0)/100
    return info
end
-- Exclude only our automatic picks. Enemy waves and locked decks remain intact.
local function excludedAttacker(id,name)
    return id==1000000046 or id==1000000035 or name=="Smoke Admiral" or name=="Kazutrash" or name=="Kazuma"
end
local function pool(s,defs,base,axis)
    local attacks,supports,seen={},{},{}
    local mod=(s.modifier or {}).id
    local function add(card,sup)
        local id=tonumber(card.id)
        if not id or seen[id] or (s.usedUp or {})[tostring(id)] or (s.usedUp or {})[id] then return end
        seen[id]=true
        local d=defs[id]
        if not d or (not sup and excludedAttacker(id,d.name)) then return end
        local score=base.score(card,defs,{})
        if score<=0 and s.adaptive and not sup then score=80 end
        if score<=0 then return end
        local name=d.name
        score=rating[name] or score
        if score<=0 then return end
        if sup then
            table.insert(supports,{id=id,name=name,score=score})
            return
        end
        local text=string.lower(d.abilityDesc or "")
        local mult=axis(id,s.axes or {}) or 1
        local totals=(s.draft or {}).totals or {}
        local effective=mult+math.sign(mult-1)*(totals.axisAmplify or 0)/100
        if effective<1 then effective+=(1-effective)*(totals.axisSoftenPct or 0)/100 end
        local power=math.sqrt(math.max(1,card.atk or 1)*math.max(1,(card.hp or 2)/2))*effective
        local rear=base.rear(card,defs) or name=="Red Judas"
        local first=name=="Hamon Practitioners" or name=="Apprentice Mage" or text:find("run to the end of the deck",1,true)~=nil
        local bonus=0
        if mod=="boss_rush" then
            if name=="Grim Reaper" or name=="The Last Vampire" then bonus+=52 end
            if name=="Red Judas" or name=="Six Path" then bonus-=75 end
        elseif mod=="frozen_tundra" or mod=="raging_inferno" then
            if text:find("immune to status",1,true) then bonus+=40 end
        end
        local trait=((s.draft or {}).traits or {})[tostring(id)]
        if trait then bonus+=if trait=="abyss_sovereign" then 75 elseif trait=="divine_blessing" then 50 elseif trait=="solid_frame_2" then 8 else 22 end
        local dmgMult,hpMult=traitBoost(trait)
        local donorPower=power*(dmgMult+2*hpMult)/3
        table.insert(attacks,{id=id,name=name,donorPower=donorPower,score=score+bonus+(power-750)*0.22,
            rear=rear,first=first,mult=mult})
    end
    for _,v in ipairs(s.pool or {}) do add(v,false) end
    for _,id in ipairs(s.supports or {}) do add({id=id,kind="sup"},true) end
    table.sort(supports,sortScore)
    return attacks,supports
end
local function planFor(attacks,available,cap,mod,build,variant)
    local supports=table.clone(available)
    local chosen,back={},0
    for i,v in ipairs(attacks) do
        if #chosen==cap then break end
        if variant>0 and variant<=cap and i==cap+1-variant and #attacks>cap then continue end
        if variant>cap and (i==cap or i==variant-cap) then continue end
        if v.rear and back>=math.floor(cap/2) then continue end
        if v.rear then back+=1 end
        table.insert(chosen,table.clone(v))
    end
    for _,v in ipairs(attacks) do
        if #chosen>=cap then break end
        local found=false
        for _,c in ipairs(chosen) do if c.id==v.id then found=true end end
        if not found then table.insert(chosen,table.clone(v)) end
    end
    -- Rank support targets before ordering the party. The opener can retreat
    -- and the off-field helpers keep their bonuses while the carry attacks.
    local targets=table.clone(chosen)
    local function target(v)
        if v.finisher then return math.huge end
        return v.score - (if v.rear then 230 elseif v.first then 100 elseif v.badLead then 85 else 0)
    end
    table.sort(targets,function(a,b)
        if target(a)==target(b) then return a.id<b.id end
        return target(a)>target(b)
    end)
    local carry=targets[1]
    for i,v in ipairs(targets) do
        local best,bestScore=nil,-math.huge
        for j,sup in ipairs(supports) do
            local score=sup.score
            if sup.name=="Witch of Envy" and i==1 then score+=150 end
            if sup.name=="Calligraphy Brush" and (v.first or v.name=="Restructurer" or v.name=="The Last Vampire") then score-=100 end
            if sup.name=="Cavalry Captain" and (build.name=="Burst" or build.name=="Counter") and not v.rear then score+=45 end
            if sup.name=="Turbo Granny" and mod=="boss_rush" then score-=80 end
            if v.outmatched then
                if sup.name=="Scales of Balance" then score-=160 end
                if sup.name=="Cavalry Captain" and v.burst then score+=65 end
                if sup.name=="Calligraphy Brush" and not v.survives then score+=38 end
                if sup.name=="Turbo Granny" and v.survives then score+=30 end
            end
            if score>bestScore then best,bestScore=j,score end
        end
        if best then v.support=table.remove(supports,best) end
    end
    local function order(v)
        if v.finisher then return 6 end
        if not v.support then return 5 end -- same packing as the in-game picker
        if v.badLead then return if v.fast and v.needHits and v.name~="Majin Warrior" then 2.5 else 3.5 end
        if v.first then return 1 end
        if v.rear then return 4 end
        return if v==carry then 2 else 3
    end
    table.sort(chosen,function(a,b)
        if order(a)==order(b) then return sortScore(a,b) end
        return order(a)<order(b)
    end)
    local plan={attack={},support={},targets={},lines={},name=build.name,
        quality=0,tags=0,carry=carry.name}
    local fast,guards=0,0
    for _,v in ipairs(targets) do table.insert(plan.targets,v.id) end
    for i,v in ipairs(chosen) do
        table.insert(plan.attack,v.id)
        if v.support then table.insert(plan.support,v.support.id) end
        table.insert(plan.lines,("%d. %s  +  %s"):format(i,v.name,if v.support then v.support.name else "No support"))
        plan.quality+=v.score/cap
        if v.fast then fast+=1 end
        if v.survives then guards+=1 end
        plan.tags+=math.sign(v.mult-1)
    end
    if chosen[1].badLead then plan.quality-=160 end
    if chosen[1].outmatched then
        if guards==0 then plan.quality-=55 end
        if guards>=2 then plan.quality+=15 end
        if chosen[1].survives or chosen[1].burst then plan.quality+=12 end
    end
    if chosen[1].needHits then
        plan.quality+=if fast==0 then -100 elseif fast==1 then 24 else 36
    end
    plan.key=plan.name.."/"..table.concat(plan.attack,",").."/"..table.concat(plan.support,",")
    return plan
end

local function teamKey(sequence)
    local ids=string.split(sequence,",")
    table.sort(ids)
    return table.concat(ids,",")
end
local function setbacks(s,history)
    local stats={count=0,miracleLosses=0,cards={},openers={},teams={},orders={},last={},clears={},streak={},results={}}
    for i,h in ipairs(history) do
        if h.gain>0 then
            local credit=math.min(3,h.gain)*0.85^(#history-i)
            for id in h.attack:gmatch("%d+") do
                local n=tonumber(id)
                stats.clears[n]=math.min(3,(stats.clears[n] or 0)+credit)
            end
        end
    end
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or stats.count>=20 then break end
        if h.name=="Miracle" and h.gain==0 then stats.miracleLosses+=1 end
        local weight=0.78^stats.count
        local key=teamKey(h.attack)
        stats.orders[h.attack]=true
        stats.teams[key]=(stats.teams[key] or 0)+math.max(0.55,weight)
        local first=tonumber(h.attack:match("^%d+"))
        if first then stats.openers[first]=(stats.openers[first] or 0)+weight end
        for str in h.attack:gmatch("%d+") do
            local id=tonumber(str)
            stats.cards[id]=(stats.cards[id] or 0)+weight
            local o=h.outcome
            if o and o.floor==s.floor+1 and o.total>0 then
                local evidence=stats.results[id] or {sum=0,n=0}
                evidence.sum+=0.65*o.down/o.total+0.35*(1-o.hpLeft)
                evidence.n+=1
                stats.results[id]=evidence
            end
            if (stats.streak[id] or 0)==stats.count then stats.streak[id]=stats.count+1 end
            if stats.count==0 then stats.last[id]=true end
        end
        if h.name=="Last Stand" then stats.lastStand=true end
        stats.count+=1
    end
    return stats
end

-- Score role coverage against the wave that ended the last attempt.
-- A hit counter favors one big attack, while avoidance favors several hits.
local function counterScore(v,match)
    if not match then return end
    local name=v.name
    local stat=match.stats[v.id]
    v.outmatched=stat and match.opening>=stat.hp*match.support*0.8
    v.fast=name=="The Last Vampire" or name=="Majin Warrior" or name=="Human Typhoon" or name=="Star Swordsmasters"
    v.survives=v.first or name=="Restructurer" or name=="White Tiger" or name=="The Last Vampire"
    v.burst=name=="Hunter Chairman" or name=="Grim Reaper" or name=="Aeon Robot"
    v.needHits=(match.avoidance or 0)>0 and not match.punishHits
    if v.needHits and v.fast then v.score+=math.min(42,21*match.avoidance) end
    if match.punishHits and v.fast then v.score-=48 end
    if match.punishHits and v.burst then v.score+=35 end
    if match.control and name=="Aeon Robot" then v.score+=80 end
    if match.overkill and (name=="White Tiger" or name=="Mother Shadow" or name=="Restructurer") then v.score+=42 end
    if v.outmatched and (v.survives or name=="Nameless Monster") then v.score+=30 end
    if match.front=="Goblin Slayer" and (match.monsters or {})[v.id] then
        v.badLead=true
        v.score-=18
    end
    -- Hero of Humanity deals 1.65x damage to Villains. Keep them eligible
    -- in small pools, but avoid stacking them against this wave.
    if (match.villains or {})[v.id] then v.score-=105 end
    if match.front=="Demon Emperor" then
        if name=="Hero of Humanity" then v.score+=85 end
        if name=="Hunter Chairman" or name=="Restructurer" then v.score+=45 end
    end
end
local function compareStats(p,match)
    if not match or not match.stats then return end
    local power=0
    for i,id in ipairs(p.attack) do
        local stat=match.stats[id]
        if not stat then return end
        power+=stat.power*(if p.support[i] then match.support else 1)
    end
    if power>0 then p.comparison=("Estimated enemy / team stats: %.2fx"):format(match.total/power) end
end

local finishers={
    ["Grim Reaper"]=35, ["The Last Vampire"]=38, ["Majin Warrior"]=55,
    ["Restructurer"]=40, ["Star Of Ruin"]=30, ["The Struggler"]=25,
    ["Blood Reaper"]=30, Noir=35, ["Cosmic Entity"]=35,
}
local function lastStand(cards,supports,cap,mod,loss,match)
    if cap<4 or #supports<cap or loss.count<2 or loss.lastStand then return end
    local candidates,carry,high={},nil,-math.huge
    for _,card in ipairs(cards) do
        -- Retreating openers can move behind the intended finisher.
        if card.first then continue end
        local v=table.clone(card)
        counterScore(v,match)
        v.score-=math.min(48,12*(loss.cards[v.id] or 0))
        local weight=finishers[v.name]
        if weight and not v.rear and v.score+weight>high then
            carry,high=v,v.score+weight
        end
        table.insert(candidates,v)
    end
    if not carry or #candidates<cap then return end
    carry.finisher=true
    for _,v in ipairs(candidates) do
        if v~=carry then
            if v.survives or v.name=="Nameless Monster" then v.score+=48 end
            if v.badLead then v.score-=28 end
        end
    end
    table.sort(candidates,function(a,b)
        if a.finisher~=b.finisher then return a.finisher==true end
        return sortScore(a,b)
    end)
    local p=planFor(candidates,supports,cap,mod,{name="Last Stand"},0)
    if p.attack[cap]~=carry.id or p.targets[1]~=carry.id or #p.support~=cap then return end
    p.comparison="Carry in slot "..cap
    return p
end

-- Keep the inheritance chain intact. Circle and Pitou are only eligible
-- in the opening pair of this formation, never in the general scorer.
local function miraclePlan(s,defs,axis,history,match,loss,cap,cards,skipShort)
    if cap<4 then return end
    local attack,support={},{}
    local function eligible(id)
        local used=s.usedUp or {}
        return defs[id] and not used[id] and not used[tostring(id)]
    end
    for _,v in ipairs(s.pool or {}) do
        if eligible(v.id) and not excludedAttacker(tonumber(v.id),defs[v.id].name) then attack[defs[v.id].name]=v.id end
    end
    for _,id in ipairs(s.supports or {}) do
        if eligible(id) then support[defs[id].name]=id end
    end
    local miracle,monster,dio=attack["The Miracle"],attack["Nameless Monster"],attack["The Last Vampire"]
    local circle,sword,witch,brush,captain=support["Alchemy Circle"],support["Holy Sword"],
        support["Witch of Envy"],support["Calligraphy Brush"],support["Cavalry Captain"]
    if not (miracle and monster and circle and sword and witch and brush) then return end
    local openers={"Mother Shadow","Restructurer","Six Path","Chimera Puppeteer","Majin Warrior"}
    local tried={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or h.gain>0 then break end
        if h.name=="Miracle" then tried[h.attack]=true end
    end
    local function formation(lead,useDio)
        local donor,high=nil,-math.huge
        for _,v in ipairs(cards) do
            if v.id==lead or v.id==miracle or v.id==monster or (useDio and v.id==dio) or v.first then continue end
            local power=v.donorPower
            if power>high or (power==high and v.id<donor) then donor,high=v.id,power end
        end
        if not donor then return end
        local ids={lead,donor,miracle,monster}
        local gear={circle,sword,witch,brush}
        if useDio then table.insert(ids,dio); table.insert(gear,captain) end
        local sequence=table.concat(ids,",")
        if tried[sequence] then return end
        local p={name="Miracle",carry="The Miracle",attack=ids,support=gear,targets={miracle,monster,donor,lead},
            tags=0,lines={},key="Miracle/"..sequence.."/"..table.concat(gear,",")}
        if useDio then table.insert(p.targets,dio) end
        for i,id in ipairs(ids) do
            p.tags+=math.sign((axis(id,s.axes or {}) or 1)-1)
            table.insert(p.lines,("%d. %s  +  %s"):format(i,defs[id].name,defs[gear[i]].name))
        end
        compareStats(p,match)
        return p
    end
    local full=cap>=5 and dio~=nil and captain~=nil
    if cap>=5 and not full and skipShort then return end
    for _,name in ipairs(openers) do
        if name=="Six Path" and match and match.second=="Deer Girl" then continue end
        local lead=attack[name]
        if lead then
            local p=formation(lead,full)
            if p then return p end
        end
    end
    if full and not skipShort and attack["Mother Shadow"] then return formation(attack["Mother Shadow"],false) end
end

-- Against a Villain opener followed by Hero of Humanity, test different
-- opening bursts and keep a multi-hit attacker for late damage negation.
-- Only use complete, eligible pairs. No substitutions into a partial team.
local emperorTrials={
    {{"Hunter Chairman","Witch of Envy"},{"White Tiger","Holy Sword"},{"Restructurer","Cavalry Captain"},
        {"Human Typhoon","Calligraphy Brush"},{"Mother Shadow","Turbo Granny"}},
    {{"Hero of Humanity","Witch of Envy"},{"White Tiger","Holy Sword"},{"Restructurer","Cavalry Captain"},
        {"Six Path","Calligraphy Brush"},{"Human Typhoon","Turbo Granny"}},
    {{"Hamon Practitioners","Turbo Granny"},{"Hunter Chairman","Holy Sword"},{"Hero of Humanity","Witch of Envy"},
        {"White Tiger","Calligraphy Brush"},{"Human Typhoon","Cavalry Captain"}},
}
-- When raw HP cannot absorb a hit, try shields, forced enemy attacks and
-- fatal-hit effects. Brush protects the controller even if its damage falls.
local reversalTrials={
    {{"White Tiger","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},{"Restructurer","Cavalry Captain"},
        {"Grim Reaper","Turbo Granny"},{"The Last Vampire","Ninja Mice"}},
    {{"Six Path","Holy Sword"},{"Nameless Monster","Witch of Envy"},{"White Tiger","Calligraphy Brush"},
        {"Restructurer","Cavalry Captain"},{"The Last Vampire","Turbo Granny"}},
    {{"Hamon Practitioners","Turbo Granny"},{"Mother Shadow","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Hunter Chairman","Cavalry Captain"},{"Grim Reaper","Ninja Mice"}},
    {{"Majin Warrior","Holy Sword"},{"The Last Vampire","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Restructurer","Cavalry Captain"},{"Mother Shadow","Turbo Granny"}},
}
-- Keep the player's Holy Sword -> Miracle pairing. Pushing Soul Warrior
-- back here would bring Deer Girl and her summon into play immediately.
local deerTrials={
    {{"Hunter Chairman","Holy Sword"},{"The Miracle","Witch of Envy"},{"Restructurer","Ninja Mice"},
        {"The Last Vampire","Cavalry Captain"},{"Mother Shadow","Alchemy Circle"}},
    {{"Restructurer","Holy Sword"},{"The Miracle","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"The Last Vampire","Cavalry Captain"},{"Mother Shadow","Turbo Granny"}},
    {{"Grim Reaper","Holy Sword"},{"The Miracle","Witch of Envy"},{"Restructurer","Ninja Mice"},
        {"The Last Vampire","Cavalry Captain"},{"Mother Shadow","Turbo Granny"}},
    {{"Hunter Chairman","Holy Sword"},{"The Miracle","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Restructurer","Cavalry Captain"},{"The Last Vampire","Turbo Granny"}},
}
-- Blue Judas dodges the first two attacks. Try the three-hit Vampire
-- around the middle of the deck, with Majin Warrior as a second option.
local dodgeTrials={
    {{"Restructurer","Holy Sword"},{"The Miracle","Witch of Envy"},{"The Last Vampire","Cavalry Captain"},
        {"Majin Warrior","Ninja Mice"},{"Mother Shadow","Death Surgeon"}},
    {{"Hunter Chairman","Holy Sword"},{"The Miracle","Witch of Envy"},{"The Last Vampire","Cavalry Captain"},
        {"Restructurer","Ninja Mice"},{"Mother Shadow","Turbo Granny"}},
    {{"Restructurer","Ninja Mice"},{"The Last Vampire","Cavalry Captain"},{"Majin Warrior","Holy Sword"},
        {"The Miracle","Witch of Envy"},{"Mother Shadow","Death Surgeon"}},
    {{"Grim Reaper","Holy Sword"},{"The Miracle","Witch of Envy"},{"The Last Vampire","Cavalry Captain"},
        {"Restructurer","Ninja Mice"},{"Mother Shadow","Turbo Granny"}},
}
-- A forced attack can hit the current enemy or another random enemy.
-- Try a later entry and an earlier one. There is no target selector.
local monsterTrials={
    {{"Hamon Practitioners","Ninja Mice"},{"The Last Vampire","Witch of Envy"},{"Restructurer","Turbo Granny"},
        {"Nameless Monster","Calligraphy Brush"},{"Mother Shadow","Cavalry Captain"}},
    {{"Hamon Practitioners","Ninja Mice"},{"The Last Vampire","Witch of Envy"},{"Nameless Monster","Calligraphy Brush"},
        {"Majin Warrior","Turbo Granny"},{"Mother Shadow","Cavalry Captain"}},
}
local monsterCoreTrials={
    {{"The Last Vampire","Ninja Mice"},{"Majin Warrior","Holy Sword"},{"The Miracle","Witch of Envy"},
        {"Nameless Monster","Calligraphy Brush"},{"Mother Shadow","Death Surgeon"}},
    {{"The Last Vampire","Ninja Mice"},{"Nameless Monster","Calligraphy Brush"},{"The Miracle","Witch of Envy"},
        {"Restructurer","Cavalry Captain"},{"Mother Shadow","Death Surgeon"}},
}
local function hasCircle(s)
    local used=s.usedUp or {}
    return table.find(s.supports or {},1000000060) and not used[1000000060] and not used["1000000060"]
end
local function makePairs(name,pairsList,available,gear)
    local p={name=name,attack={},support={},lines={},tags=0}
    for i,pair in ipairs(pairsList) do
        local card,sup=available[pair[1]],gear[pair[2]]
        if not card or not sup then return end
        p.attack[i],p.support[i]=card.id,sup
        p.tags+=math.sign(card.mult-1)
        if pair[2]=="Witch of Envy" then p.carry=card.name end
        p.lines[i]=("%d. %s  +  %s"):format(i,pair[1],pair[2])
    end
    p.targets=table.clone(p.attack)
    local lead=table.find(p.support,gear["Witch of Envy"])
    p.targets[1],p.targets[lead]=p.targets[lead],p.targets[1]
    p.key=name.."/"..table.concat(p.attack,",").."/"..table.concat(p.support,",")
    return p
end
local function pairedPlan(cards,supports,match,loss,trials,s)
    local reversal=trials==reversalTrials
    local relay=trials==deerTrials or trials==dodgeTrials
    local monster=trials==monsterTrials or trials==monsterCoreTrials
    local available,gear={},{}
    for _,v in ipairs(cards) do
        if monster or reversal or relay or not match.villains[v.id] then available[v.name]=v end
    end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    -- Only this exact Mother Shadow pairing uses Circle in the rear.
    if trials==deerTrials and hasCircle(s) then gear["Alchemy Circle"]=1000000060 end
    local name=if relay then "Relay" elseif reversal then "Reversal" else "Vanguard"
    if monster then name=if trials==monsterCoreTrials then "Core" else "Monster" end
    for _,pairsList in ipairs(trials) do
        local p=makePairs(name,pairsList,available,gear)
        if not p then continue end
        local order=table.concat(p.attack,",")
        if not monster and (loss.orders[order] or (not relay and loss.teams[teamKey(order)])) then continue end
        if monster then
            if loss[p.key] then continue end
            p.comparison="Brush + Nameless Monster • Random forced attacks"
            return p
        end
        compareStats(p,match)
        if relay then
            p.comparison=if trials==deerTrials then "Keep Deer Girl behind the opener" else "Multi-hit attacks for Blue Judas"
        end
        return p
    end
end

-- Grim Reaper's mark is random. Compare repeated finishes across build names
-- instead of discarding the strongest lineup after six accumulated losses.
local function reaperPlan(cards,supports,history,floor)
    local available,gear,results={},{},{}
    for _,v in ipairs(cards) do available[v.name]=v end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    local reports,streak=0,0
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor or h.gain~=0 then break end
        if h.name=="Reaper" and streak==#history-i then streak+=1 end
        local o=h.outcome
        if not o or o.total~=5 or o.floor~=floor+1 or h.relic~=EVOLUTION or not h.support then continue end
        reports+=1
        local key=h.attack.."/"..table.concat(h.support,",")
        local r=results[key] or {n=0,finals=0,lowest=1,total=0,consecutive=0}
        results[key]=r
        r.n+=1
        if r.consecutive==#history-i then r.consecutive+=1 end
        if o.down==4 then r.finals+=1 end
        r.lowest=math.min(r.lowest,o.hpLeft)
        r.total+=o.hpLeft
    end
    -- Leave room for the other strategies and for missing battle reports.
    if reports<2 or streak>=9 then return end
    local best,high=nil,-math.huge
    for i,pair in ipairs({{"Turbo Granny","Cavalry Captain"},{"Holy Sword","Cavalry Captain"},
        {"Turbo Granny","Magic Library"}}) do
        local p=makePairs("Reaper",{{"Hamon Practitioners","Ninja Mice"},{"The Last Vampire","Witch of Envy"},
            {"Restructurer",pair[1]},{"Grim Reaper","Calligraphy Brush"},{"Mother Shadow",pair[2]}},available,gear)
        if not p then continue end
        local r=results[table.concat(p.attack,",").."/"..table.concat(p.support,",")]
        local score=if i==1 then 0.72 else 0.55
        if r then
            if r.consecutive>=4 or (r.n>=3 and r.finals==0) then continue end
            score=0.45*(1-r.lowest)+0.3*(1-r.total/r.n)+0.25*r.finals/r.n
            -- Give the original lineup a sample before judging one unlucky mark.
            if i==1 and r.n<3 then score=math.max(score,0.6) end
            p.comparison=("Reaper • 4/5 down in %d/%d • Best %.1f%% enemy HP left"):format(
                r.finals,r.n,r.lowest*100)
        else
            p.comparison="Grim Reaper + Brush • "..pair[1].." / "..pair[2]
        end
        if score>high then best,high=p,score end
    end
    return best
end

-- Six Path pushes a defense-piercing opener to the back. Compare attempts
-- with the same support order and gear, including earlier Disrupt runs.
local function pushbackPlan(cards,supports,history,floor)
    local byName,byId,gear={},{},{}
    for _,v in ipairs(cards) do byName[v.name]=v.id; byId[v.id]=v end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    local names={"Witch of Envy","Calligraphy Brush","Turbo Granny","Ninja Mice","Cavalry Captain"}
    local attached={}
    for i,name in ipairs(names) do
        if not gear[name] then return end
        attached[i]=gear[name]
    end
    local lead=byName["Six Path"]
    if not lead then return end
    local supportKey=table.concat(attached,",")
    local results={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor or h.gain~=0 then break end
        if h.relic~=EVOLUTION or not h.support
            or table.concat(h.support,",")~=supportKey or tonumber(h.attack:match("^%d+"))~=lead then continue end
        local r=results[h.attack] or {used=0,samples=0,score=0}
        results[h.attack]=r
        r.used+=1
        local o=h.outcome
        if o and o.floor==floor+1 and o.total==5 then
            r.samples+=1
            r.score+=0.55*o.down/5+0.45*(1-o.hpLeft)
        end
    end
    local best,high=nil,0
    for sequence,r in pairs(results) do
        local score=(r.score+0.4)/(r.samples+1)
        local ids={}
        for str in sequence:gmatch("%d+") do
            local id=tonumber(str)
            if byId[id] and not table.find(ids,id) then table.insert(ids,id) end
        end
        if #ids==5 and (score>high or (score==high and sequence<best.sequence)) then
            best,high={ids=ids,sequence=sequence,used=r.used},score
        end
    end
    local function lineup(ids,description)
        local p={name="Pushback",attack=ids,support=attached,targets=table.clone(ids),lines={},tags=0,
            carry="Six Path",comparison=description,
            key="Pushback/"..table.concat(ids,",").."/"..supportKey}
        for i,id in ipairs(ids) do
            local v=byId[id]
            p.tags+=math.sign(v.mult-1)
            p.lines[i]=("%d. %s  +  %s"):format(i,v.name,names[i])
        end
        return p
    end
    local seed={lead,byName["The Miracle"],byName["White Tiger"],byName["The Last Vampire"],byName.Restructurer}
    for i=1,5 do if not seed[i] then return end end
    if not best then return lineup(seed,"Move Shining One to the back") end
    if high>=0.5 and best.used<3 then return lineup(best.ids,"Retry • best average against this wave") end
    local parent=if high>=0.45 then best.ids else seed
    -- Try a single heavy hit instead of several small hits against Witch of
    -- Dreams and Ice Captain. Preserve the other four pairs for comparison.
    local changes={{4,"Hunter Chairman"},{4,"Grim Reaper"},{2,"Nameless Monster"},{3,"Grim Reaper"},
        {4,"The Last Vampire"},{2,"The Miracle"},{3,"Majin Warrior"},{3,"White Tiger"},
        {5,"Hunter Chairman"},{5,"Restructurer"},{2,"White Tiger"},{4,"Nameless Monster"}}
    for _,change in ipairs(changes) do
        local slot,id=change[1],byName[change[2]]
        if not id or table.find(parent,id) then continue end
        local ids=table.clone(parent)
        ids[slot]=id
        if not results[table.concat(ids,",")] then
            return lineup(ids,("Testing slot %d • %s"):format(slot,change[2]))
        end
    end
end

-- Compare the actual lineup across build labels, including after a reload.
local function loadoutKey(h)
    if h.attack and h.support and h.omit and h.relic then
        return h.attack.."/"..table.concat(h.support,",").."/"..h.omit.."/"..h.relic
    end
    return h.key
end
-- Find a recurring survivor and a lineup that has already reached it.
-- Keep the opener, its backup, rear helpers, gear and support order intact.
local function refineFinish(history,floor,match,cards,supports,loss)
    local groups,seen,survivors={},{},{}
    local samples,trials=0,0
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor then break end
        local key=loadoutKey(h)
        if key then seen[key]=true end
        if h.name=="Adapt" then trials+=1 end
        local o=h.outcome
        if not o or o.floor~=floor+1 or o.total~=5 or not o.survivors or #o.survivors~=5-o.down then continue end
        samples+=1
        local counted={}
        for _,v in ipairs(o.survivors) do
            if match.enemies[v.name] and not counted[v.name] then
                survivors[v.name]=(survivors[v.name] or 0)+1
                counted[v.name]=true
            end
        end
        if not h.omit or not h.support or #h.support~=5 or not h.targets or #h.targets~=5
            or h.relic~=EVOLUTION then continue end
        local g=groups[key] or {n=0,sum=0,peak=0}
        groups[key]=g
        local score=0.55*o.down/5+0.45*(1-o.hpLeft)
        g.n+=1
        g.sum+=score
        if score>g.peak then g.peak,g.row=score,h end
    end
    if samples<3 or trials>=8 then return end
    local target,hits=nil,0
    for name,n in pairs(survivors) do
        if n>hits or (n==hits and match.enemies[name].position>match.enemies[target].position) then
            target,hits=name,n
        end
    end
    if hits<3 or hits/samples<0.6 then return end
    local byId,gear={},{}
    for _,v in ipairs(cards) do byId[v.id]=v end
    for _,v in ipairs(supports) do gear[v.id]=v.name end
    local best,high=nil,-math.huge
    for _,g in pairs(groups) do
        local h=g.row
        if not h or h.outcome.down<3 or g.peak<0.6 then continue end
        local ids={}
        for str in h.attack:gmatch("%d+") do
            local id=tonumber(str)
            if byId[id] and not table.find(ids,id) then table.insert(ids,id) end
        end
        if #ids~=5 or not table.find(ids,h.targets[1]) then continue end
        local legal=true
        for _,id in ipairs(h.support) do if not gear[id] then legal=false; break end end
        if not legal then continue end
        -- A lucky result alone shouldn't outweigh repeated progress.
        local quality=0.55*g.peak+0.45*(g.sum+0.45)/(g.n+1)
        if quality>high or (quality==high and h.attack<best.row.attack) then
            best,high={row=h,ids=ids},quality
        end
    end
    if not best then return end
    local h,ids=best.row,best.ids
    local enemy=match.enemies[target]
    local chosen,top=nil,-math.huge
    for slot=5,3,-1 do
        local old=byId[ids[slot]]
        if old.rear or old.id==h.targets[1] or gear[h.support[slot]]=="Holy Sword" then continue end
        for _,v in ipairs(cards) do
            if v.first or v.rear or table.find(ids,v.id) then continue end
            local trial=table.clone(ids)
            trial[slot]=v.id
            local sequence=table.concat(trial,",")
            local key=sequence.."/"..table.concat(h.support,",").."/"..h.omit.."/"..h.relic
            if seen[key] then continue end
            local score=v.score+slot*15
            if old.name=="Restructurer" or old.name=="The Last Vampire" then score-=75 end
            if v.name=="Nameless Monster" and target=="Noir" then
                score+=if gear[h.support[slot]]=="Calligraphy Brush" then 200 else 115
            elseif v.name=="Hunter Chairman" and enemy.monster then score+=115
            elseif v.name=="Hero of Humanity" and enemy.villain then score+=140
            elseif v.name=="Majin Warrior" and slot>=4 and not match.punishHits then score+=80
            elseif v.name=="The Last Vampire" and not match.punishHits then score+=45 end
            if v.name=="Six Path" then score-=95 end
            local evidence=loss.results[v.id]
            if evidence then score+=70*(evidence.sum-0.5*evidence.n)/(evidence.n+2) end
            if score>top or (score==top and v.id<chosen.id) then
                chosen,top={ids=trial,slot=slot,id=v.id,key=key},score
            end
        end
    end
    if not chosen then return end
    local targets=table.clone(h.targets)
    local index=table.find(targets,ids[chosen.slot])
    if not index then return end
    targets[index]=chosen.id
    local p={name="Adapt",key="Adapt/"..chosen.key,attack=chosen.ids,support=table.clone(h.support),
        targets=targets,tags=0,lines={},carry=byId[targets[1]].name,
        comparison=("%s survived %d/%d • testing %s in slot %d"):format(target,hits,samples,byId[chosen.id].name,chosen.slot)}
    for i,id in ipairs(p.attack) do
        p.tags+=math.sign(byId[id].mult-1)
        p.lines[i]=("%d. %s  +  %s"):format(i,byId[id].name,gear[p.support[i]])
    end
    return p
end
-- Allow up to six attempts for a very close finish, otherwise three.
local function retryBest(history,s,cards,supports,cap)
    local counts,best,high,close={},nil,0,false
    local available,gear={},{}
    for _,v in ipairs(cards) do available[v.id]=true end
    for _,v in ipairs(supports) do gear[v.id]=true end
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or h.gain~=0 then break end
        local key=loadoutKey(h)
        if key then counts[key]=(counts[key] or 0)+1 end
    end
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor or h.gain~=0 then break end
        local o=h.outcome
        if not o or o.floor~=s.floor+1 or o.total<3 or o.down/o.total<0.6 then continue end
        local near=o.down==o.total-1 and o.hpLeft<=0.12
        if not h.key or counts[loadoutKey(h)]>=(if near then 6 else 3) then continue end
        if not h.support or not h.targets or not h.omit or not h.carry or not h.lines then continue end
        if h.relic~=EVOLUTION then continue end
        local ids={}
        for str in h.attack:gmatch("%d+") do
            if available[tonumber(str)] then table.insert(ids,tonumber(str)) end
        end
        if #ids~=cap or #h.support~=cap then continue end
        local ok=true
        for slot,id in ipairs(h.support) do
            if not gear[id] and not (h.name=="Relay" and slot==5 and ids[slot]==1000000095
                and id==1000000060 and hasCircle(s)) then ok=false; break end
        end
        local score=o.down/o.total+0.5*(1-o.hpLeft)+(if near then 1 else 0)
        if ok and score>high then
            close=near
            best={name=h.name,attack=ids,support=h.support,targets=h.targets,tags=h.tags or 0,lines=h.lines,
                key=h.key,carry=h.carry,
                comparison=("Retry • %d/%d down, %.1f%% enemy HP left"):format(o.down,o.total,o.hpLeft*100)}
            high=score
        end
    end
    return best,close
end

local coreNames={"The Last Vampire","Majin Warrior","The Miracle","Restructurer","Mother Shadow"}
local coreGear={"Ninja Mice","Holy Sword","Witch of Envy","Cavalry Captain","Death Surgeon"}
local coreSlots={{3},{1,3},{1,3,5},{1,2,3,5},{1,2,3,4,5}}

-- Compare only teams rebuilt from the current pool. Old strategies and unavailable
-- cards must never re-enter through a saved close loss.
local function coreResults(history,floor,mode)
    local results={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=floor or h.gain~=0 then break end
        if h.name~=(mode or "Core") or not h.key then continue end
        local r=results[h.key] or {count=0,limit=1,peak=0,sum=0,reports=0,last=i}
        results[h.key]=r
        r.count+=1
        local o=h.outcome
        if not o or o.floor~=floor+1 or o.total<1 then continue end
        local score=0.55*o.down/o.total+0.45*(1-o.hpLeft)
        r.peak=math.max(r.peak,score)
        r.sum+=score
        r.reports+=1
        if o.total>=3 and o.down/o.total>=0.6 then
            r.limit=math.max(r.limit,if o.down==o.total-1 and o.hpLeft<=0.12 then 6 else 3)
        end
    end
    return results
end

-- Only counter a verified rematch. Keep the original support slots and let
-- the normal history scores decide when a close result deserves a retry.
local function coreCounters(match,last,floor,main,bench,highStat,consider)
    local names,enemies=match.names or {},match.enemies or {}
    local front=enemies[match.front] or {}
    local threat=front
    local o=last and last.finish==floor and last.outcome
    if o and o.floor==floor+1 and o.survivors and o.survivors[1] then
        threat=enemies[o.survivors[1].name] or front
    end
    local available={}
    for i,v in ipairs(bench) do
        if i>4 or not highStat(v) then break end
        available[v.name]=v
    end
    local dio,majin,miracle,restructurer,mother=table.unpack(main)
    local hamon,six=available["Hamon Practitioners"],available["Six Path"]
    local tornado=match.front=="Terrible Tornado" and match.second=="Zenin Woman"
        and match.third=="Gunmaster" and names["The Phoenix"] and names["Number 8"]
    local push=tornado or front.entryControl or match.front=="Shining One"
    if push and six and match.second~="Deer Girl" then
        local reason="Push "..match.front.." to the back"
        consider({six,dio,miracle,restructurer,mother},reason)
        consider({six,majin,miracle,dio,mother},reason)
    end
    if threat.punishHits or (match.punishHits and not threat.avoidance) then
        local heavy=available["Grim Reaper"] or available["Sword Saint"]
        if heavy then
            consider({heavy,restructurer,miracle,dio,mother},"Delay multi-hit attacks against hit reactions")
            consider({restructurer,heavy,miracle,dio,mother},"Use a single-hit Holy Sword donor")
        else
            consider({restructurer,dio,miracle,majin,mother},"Delay multi-hit attacks against hit reactions")
        end
    elseif threat.avoidance or (match.avoidance or 0)>0 then
        consider({dio,restructurer,miracle,majin,mother},"Multi-hit attacks against dodge and shields")
        consider({restructurer,dio,miracle,majin,mother},"Save multi-hit attacks for later slots")
    end
    if hamon and (push or match.overkill or names["Hero of Humanity"]) then
        consider({hamon,dio,miracle,restructurer,mother},"Hamon opens before The Last Vampire")
    end
end

local function corePlan(s,cards,supports,cap,history,match)
    cap=math.min(cap,#cards)
    if cap==0 then return end
    local slots=coreSlots[cap]
    local main,bench,gear={},{},{}
    local stats=match and match.stats or {}
    local function power(v) return (stats[v.id] or {}).power or v.donorPower end
    local strongest=0
    for _,v in ipairs(cards) do
        strongest=math.max(strongest,power(v))
        local slot=table.find(coreNames,v.name)
        if slot then main[slot]=v else table.insert(bench,v) end
    end
    table.sort(bench,function(a,b)
        if power(a)==power(b) then return a.id<b.id end
        return power(a)>power(b)
    end)
    for _,v in ipairs(supports) do gear[v.name]=v end
    local lineup,equipped,used,missing={},{},{},{}
    for i,slot in ipairs(slots) do
        lineup[i]=main[slot]
        if not lineup[i] then table.insert(missing,i) end
        local item=gear[coreGear[if cap<=3 and slot==1 then 2 else slot]]
        if item then equipped[i]=item; used[item.id]=true end
    end
    -- Reserve the pictured pairs before filling any holes in the weekly pool.
    for i=1,cap do
        if equipped[i] then continue end
        for _,item in ipairs(supports) do
            if not used[item.id] then equipped[i]=item; used[item.id]=true; break end
        end
    end
    -- The server accepts only a dense prefix. Move an otherwise unreachable
    -- support forward if there are fewer supports than attackers.
    local support={}
    for i=1,math.min(cap,#supports) do
        if not equipped[i] then
            for j=cap,i+1,-1 do
                if equipped[j] then equipped[i],equipped[j]=equipped[j],nil; break end
            end
        end
        support[i]=equipped[i].id
    end
    local results=coreResults(history,s.floor)
    local best,high=nil,-math.huge
    local function consider(team,reason)
        local ids={}
        for i=1,cap do ids[i]=team[i].id end
        local key="Core/"..table.concat(ids,",").."/"..table.concat(support,",")
        local r=results[key]
        local score=1
        if r then
            score=(r.peak+r.sum/math.max(1,r.reports))/2
            if r.count<r.limit then score+=2
            else score-=0.08*r.count+0.01*r.last end
        end
        if score<=high then return end
        high=score
        local p={name="Core",key=key,attack=ids,support=support,targets={},lines={},tags=0,
            comparison=reason}
        if r then p.comparison="Retry • Attempts on this wave: "..r.count end
        for i,v in ipairs(team) do
            p.tags+=math.sign(v.mult-1)
            p.lines[i]=("%d. %s  +  %s"):format(i,v.name,if support[i] then equipped[i].name else "No support")
        end
        for _,slot in ipairs({3,1,2,4,5}) do
            local i=table.find(slots,slot)
            if i then
                table.insert(p.targets,ids[i])
                p.carry=p.carry or team[i].name
            end
        end
        best=p
    end
    -- A reduced cap may leave another original attacker available as a fill.
    for _,slot in ipairs({2,4,5,1}) do
        if main[slot] and not table.find(slots,slot) and #missing>0 then
            lineup[table.remove(missing,1)]=main[slot]
        end
    end
    local function fill(team,index,v)
        team[index]=v
        -- Retreating openers cannot reliably pass Holy Sword to The Miracle.
        if v.first and index~=1 and team[1] and not team[1].first then
            team[1],team[index]=v,team[1]
        end
    end
    local replacements={}
    local function highStat(v)
        return power(v)>=math.max(0.9*power(bench[1]),0.85*strongest)
    end
    if #missing==0 then
        if cap==5 and match and match.size==5 then
            coreCounters(match,history[#history],s.floor,main,bench,highStat,consider)
        end
        consider(lineup)
        for _,slot in ipairs({4,2}) do
            local index=table.find(slots,slot)
            if index then table.insert(replacements,index) end
        end
    else
        for i=1,#missing-1 do fill(lineup,missing[i],bench[i]) end
        replacements[1]=missing[#missing]
    end
    for i=math.max(1,#missing),math.min(#bench,math.max(4,#missing)) do
        local v=bench[i]
        if best and not highStat(v) then break end
        for _,index in ipairs(replacements) do
            local team=table.clone(lineup)
            fill(team,index,v)
            consider(team)
        end
    end
    return best
end

-- Week 24: preserve the opening carry and change one supporting pair at a time.
local function shiningPlan(cards,supports,history,floor)
    local available,gear={},{}
    for _,v in ipairs(cards) do available[v.name]=v end
    for _,v in ipairs(supports) do gear[v.name]=v.id end
    local results=coreResults(history,floor,"Shining")
    local shield={"Double seven","Raccoon"}
    local heal={"False Archon","Calligraphy Brush"}
    local guard={"Guardian Of Secrets","Mysterious Elixir"}
    local buff={"Celeb 17","Raccoon"}
    local best,high=nil,-math.huge
    local function try(a,b,c,reason)
        local p=makePairs("Shining",{{"Shining One","Witch of Envy"},a,b,c},available,gear)
        if not p then return end
        local r=results[p.key]
        local score=1
        if r then
            score=(r.peak+r.sum/math.max(1,r.reports))/2
            if r.count<r.limit then score+=2
            else score-=0.08*r.count+0.01*r.last end
        end
        if score>high then
            p.comparison=reason
            best,high=p,score
        end
    end
    try(shield,heal,guard,"Opening shield, healing and fatal hit protection")
    try(shield,{"Celeb 17","Calligraphy Brush"},guard,"Opening shield and team stat boost")
    try(buff,heal,guard,"Team stat boost and healing")
    try(shield,heal,{"Celeb 17","Mysterious Elixir"},"Opening shield and bonus HP")
    try(shield,{"Japan's Defense","Calligraphy Brush"},guard,"Share incoming damage")
    try(buff,{"Japan's Defense","Calligraphy Brush"},guard,"Boost stats and share damage")
    return best
end

-- Compare candidates only against attempts that ended on this exact wave.
local anchors={["Shining One"]=455,["Sovereign of Dawn"]=392,["Magic Emperor"]=366,
    ["Gothic Idol"]=338,["Solar Archer"]=323,["The Miracle"]=363,["The Last Vampire"]=361,
    ["Cosmic Entity"]=390,["Blood Reaper"]=344,Noir=350}
local helpers={["Guardian Of Secrets"]=376,["Double seven"]=355,["False Archon"]=350,
    ["Celeb 17"]=332,["Japan's Defense"]=325,["Mother Shadow"]=345}
function P.priority(s,defs,base,axis)
    local result={}
    local cards=pool(s,defs,base,axis)
    for _,v in ipairs(cards) do
        result[v.id]=(anchors[v.name] and anchors[v.name]+(v.donorPower-750)*0.19 or v.score)
            -(if helpers[v.name] or v.rear then 185 else 0)
    end
    return result
end
local function adaptive(s,defs,base,axis,history,match)
    local cards,supports=pool(s,defs,base,axis)
    if #cards==0 then return end
    local cap=math.min(#cards,math.clamp(tonumber(s.attackerCap) or 5,1,5))
    local loss=setbacks(s,history)
    local runHistory={}
    local survivors={}
    for i=#history,1,-1 do
        local h=history[i]
        if h.finish~=s.floor then break end
        local record=table.clone(h)
        record.gain=0
        table.insert(runHistory,1,record)
        local o=h.outcome
        if match and o and o.floor==s.floor+1 then
            for _,enemy in ipairs(o.survivors or {}) do
                if match.names[enemy.name] then
                    survivors[enemy.name]=(survivors[enemy.name] or 0)+1
                end
            end
        end
    end
    local trials=coreResults(runHistory,s.floor,"Adaptive")
    local wall,hits=nil,1
    for name,n in pairs(survivors) do
        if n>hits or (n==hits and wall and name<wall) then wall,hits=name,n end
    end
    local pinned
    for _,v in ipairs(cards) do
        local text=(defs[v.id].abilityDesc or ""):lower()
        local name=v.name
        local stat=(v.donorPower-750)*0.19
        if anchors[name] then v.score=anchors[name]+stat end
        if helpers[name] then v.score=helpers[name]+stat*0.45; v.rear=true end
        if name==s.preferred then pinned=v end
        if v.rear and helpers[name] then v.score+=12 end
        counterScore(v,match)
        v.pierce=text:find("ignor",1,true) and text:find("defens",1,true)
        v.revive=text:find("fatal hit",1,true) or text:find("revive",1,true)
        v.splash=text:find("all other enemies",1,true) or text:find("all enemies",1,true)
        if match then
            if wall then
                local enemy=match.enemies[wall]
                if enemy and enemy.punishHits and v.pierce then v.score+=42 end
                if enemy and enemy.avoidance and v.fast and not match.punishHits then v.score+=32 end
                if enemy and enemy.position>1 and v.splash then v.score+=32 end
                if enemy and enemy.position==1 and v.burst then v.score+=32 end
            end
            if match.armor and v.pierce then v.score+=48 end
            if match.scaling and (v.burst or name=="Gothic Idol" or name=="Shining One") then v.score+=27 end
            if match.control and text:find("immune",1,true) then v.score+=34 end
            if match.punishHits and v.pierce then v.score+=22 end
            if match.avoidance and match.avoidance>0 and name=="Double seven" then v.score+=35 end
            if match.maxCut and (name=="False Archon" or name=="Japan's Defense") then v.score-=28 end
        end
        local evidence=loss.results[v.id]
        if evidence then v.score+=35*(evidence.sum/evidence.n-0.5) end
        v.score-=math.min(45,(loss.streak[v.id] or 0)*7)
        local openerPenalty=math.min(95, (loss.openers[v.id] or 0)*math.max(0,loss.count-2)*5)
        v.lead=v.score-openerPenalty-(if v.rear then 185 elseif v.badLead then 90 elseif v.first then 55 else 0)
    end
    table.sort(cards,function(a,b) if a.lead==b.lead then return a.id<b.id end return a.lead>b.lead end)
    local best,high=nil,-math.huge
    local function candidate(lead,variant,swap)
        local ranked={}
        for _,v in ipairs(cards) do
            if v==lead then continue end
            local x=table.clone(v)
            if variant=="Escort" and helpers[x.name] then x.score+=240 end
            if variant=="Guard" and (x.revive or x.name=="Double seven" or x.name=="Guardian Of Secrets") then x.score+=60 end
            if variant=="Burst" and (x.burst or x.pierce or x.name=="Celeb 17") then x.score+=80 end
            if variant=="Pressure" and (x.splash or x.name=="Magic Emperor" or x.name=="Gothic Idol") then x.score+=95 end
            if variant=="Sustain" and (x.name=="Japan's Defense" or x.name=="False Archon") then x.score+=65 end
            table.insert(ranked,x)
        end
        table.sort(ranked,sortScore)
        if swap and ranked[cap] then
            local depth=math.min(#ranked-cap,math.floor(loss.count/4))
            ranked[swap]=ranked[cap+depth]
        end
        local party={lead}
        for i=1,cap-1 do table.insert(party,ranked[i]) end
        local p={name="Adaptive",attack={},support={},targets={},lines={},tags=0,carry=lead.name,adaptive=true}
        local gear=table.clone(supports)
        local score=lead.lead*0.55
        local sins,backline=0,0
        local frontThreat=match and (match.avoidance or 0)>0
        for i,v in ipairs(party) do
            if helpers[v.name] and i>1 then
                backline+=1
                if backline<=2 then score+=if lead.name=="Shining One" then 21 else 10 end
                if frontThreat and v.name=="Double seven" then score+=15 end
                if v.name=="Guardian Of Secrets" and not lead.revive then score+=15 end
            end
            local idx,weight=nil,-math.huge
            for j,g in ipairs(gear) do
                local w=g.score
                if i==1 and g.name=="Witch of Envy" then w+=200 end
                if v.name=="Double seven" and g.name=="Raccoon" then w+=200 end
                if v.name=="False Archon" and g.name=="Calligraphy Brush" then w+=180 end
                if v.name=="Guardian Of Secrets" and g.name=="Mysterious Elixir" then w+=200 end
                if v.revive and g.name=="Calligraphy Brush" then w-=120 end
                if variant=="Pressure" and i==1 and frontThreat and g.name=="Turbo Granny" then w+=310 end
                if variant=="Burst" and g.name=="Cavalry Captain" and not v.rear then w+=80 end
                if w>weight then idx,weight=j,w end
            end
            local g=idx and table.remove(gear,idx)
            p.attack[i],p.targets[i]=v.id,v.id
            if g then p.support[i]=g.id end
            p.tags+=math.sign(v.mult-1)
            if s.sinIds and s.sinIds[v.id] then sins+=1 end
            p.lines[i]=("%d. %s  +  %s"):format(i,v.name,g and g.name or "No support")
            score+=(v.baseScore or v.score)/cap
        end
        p.relic=if sins>=2 then "relic_wrath" else EVOLUTION
        p.key="Adaptive/"..table.concat(p.attack,",").."/"..table.concat(p.support,",")
        local composition=teamKey(table.concat(p.attack,","))
        score-=math.min(45,(loss.teams[composition] or 0)*19)
        local r=trials[p.key]
        if r then
            local quality=if r.reports>0 then (r.peak+r.sum/r.reports)/2 else 0
            score+=if r.count<math.min(r.limit,3) and quality>=0.75 then 65 else 45*quality-75-18*r.count
        end
        if score>high then
            high,best=score,p
            p.comparison=("Floor %d | %s | %s | %d setbacks"):format(s.floor+1,
                match and match.front or "Unverified wave",variant,loss.count)
            if wall then p.comparison..=" | Survivor: "..wall.." x"..hits end
        end
    end
    for _,v in ipairs(cards) do v.baseScore=v.score end
    for i=1,if pinned then 1 else math.min(4,#cards) do
        local lead=pinned or cards[i]
        for _,kind in ipairs({"Balanced","Escort","Guard","Burst","Pressure","Sustain"}) do
            candidate(lead,kind)
        end
        if loss.count>0 and cap<#cards then
            for j=1,cap-1 do candidate(lead,"Balanced",j) end
        end
    end
    return best
end

local function selectTeam(s,defs,base,axis,history,match,skipLastStand,preferMiracle,skipShort,coreOnly)
    local best,high=nil,-math.huge
    local cap=math.clamp(tonumber(s.attackerCap) or 5,1,5)
    local cards,supports=pool(s,defs,base,axis)
    if P.floorTarget(s) then
        if cap~=4 then return end
        return shiningPlan(cards,supports,history,s.floor)
    end
    local shining=match and match.enemies and match.enemies["Shining One"]
    if not s.deckLocked and cap==5 and shining and shining.position==4 and match.size==5 then
        local tried={}
        local mode=if coreOnly then "Core" else "Monster"
        for i=#history,1,-1 do
            local h=history[i]
            if h.finish~=s.floor or h.gain~=0 then break end
            if h.name==mode and h.key then tried[h.key]=true end
        end
        local retry,close=retryBest(history,s,cards,supports,cap)
        if close and (not coreOnly or retry.name=="Core") then return retry end
        if not coreOnly and match.front=="The Vandal" and match.second=="Terrible Tornado"
            and match.third=="Primera Espada" and match.names["Psychic Girl"] then
            local reaper=reaperPlan(cards,supports,history,s.floor)
            if reaper then return reaper end
        end
        if retry and retry.name==mode then return retry end
        local p=pairedPlan(cards,supports,match,tried,if coreOnly then monsterCoreTrials else monsterTrials,s)
        if p then return p end
    end
    if coreOnly then return corePlan(s,cards,supports,cap,history,match) end
    local mod=(s.modifier or {}).id
    local last=history[#history]
    local single=last and last.finish==s.floor and last.enemies==1
    local loss=setbacks(s,history)
    local opp=match and match.names or {}
    local stalled=last and last.finish==s.floor and last.gain==0 and history[#history-1]
        and history[#history-1].finish==s.floor and history[#history-1].gain==0
    local counter=stalled and opp["Hero of Humanity"] and next(match.villains or {})
    local relay
    if match and match.size==5 and cap==5 and not s.deckLocked then
        if match.front=="Soul Warrior" and match.second=="Deer Girl" and opp["Camera Girl"] then
            relay=deerTrials
        elseif match.third=="Blue Judas" and opp["Fairy Tactician"] then
            relay=dodgeTrials
        end
    end
    local relayRetry=relay and last and last.name=="Relay" and last.finish==s.floor and last.gain==0
    if (stalled or relayRetry) and not s.deckLocked and match and s.loadoutEnabled then
        local retry,close=retryBest(history,s,cards,supports,cap)
        if close then return retry end
        if cap==5 and match.size==5 and match.front=="Shining One" and
            (opp["Witch of Dreams"] or opp["Ice Captain"]) then
            local p=pushbackPlan(cards,supports,history,s.floor)
            if p then return p end
        end
        if retry then return retry end
        if cap==5 and match.size==5 and match.enemies then
            local p=refineFinish(history,s.floor,match,cards,supports,loss)
            if p then return p end
        end
    end
    if relay then
        local p=pairedPlan(cards,supports,match,loss,relay,s)
        if p then return p end
    end
    local lethal=stalled and match and loss.count>=5 and cap==5 and not s.deckLocked
    if lethal then
        for _,v in ipairs(cards) do
            local stats=match.stats[v.id]
            if not stats or match.opening<=stats.hp*match.support then lethal=false; break end
        end
    end
    if lethal and (not preferMiracle or counter) and (opp["Demon Emperor"] or opp["Celeb 17"]) then
        local p=pairedPlan(cards,supports,match,loss,reversalTrials)
        if p then return p end
    end
    if counter and cap==5 and match.front=="Demon Emperor" and not s.deckLocked then
        local p=pairedPlan(cards,supports,match,loss,emperorTrials)
        if p then return p end
    end
    if preferMiracle and not (counter and loss.miracleLosses>=2 and #cards>=cap) then
        local lineup=miraclePlan(s,defs,axis,history,match,loss,cap,cards,skipShort)
        if lineup then return lineup end
    end
    if #cards<cap then return nil end
    if not skipLastStand and not s.deckLocked and s.loadoutEnabled and stalled then
        local trial=lastStand(cards,supports,cap,mod,loss,match)
        if trial then return trial end
    end
    for i,build in ipairs(builds) do
        if i>5 and loss.count==0 then continue end
        if build.name=="Disrupt" and loss.count<3 then continue end
        local attacks={}
        for _,card in ipairs(cards) do
            local v=table.clone(card)
            counterScore(v,match)
            if relay==deerTrials and v.name=="Six Path" then v.badLead=true; v.score-=90 end
            v.score+=(build.boost[v.name] or 0)+math.min(35,16*(loss.clears[v.id] or 0))
            local evidence=loss.results[v.id]
            if evidence then
                v.score+=math.clamp(110*(evidence.sum-0.35*evidence.n)/(evidence.n+2),-35,55)
            end
            if lethal then
                if v.name=="Nameless Monster" then v.score+=125 end
                if v.name=="Grim Reaper" then v.score+=60 end
            end
            -- Repeated one-shot losses favor control, hit negation and fatal-hit
            -- survival. Rotate the actual core, not only the order or build name.
            if loss.count>=2 then
                v.score-=math.min(90,22*(loss.cards[v.id] or 0))
                if v.first then v.score-=18*(loss.openers[v.id] or 0) end
                if #cards>=cap+2 and (loss.streak[v.id] or 0)>=4 then v.score-=145 end
            end
            if opp.Pantera and (v.name=="Nameless Monster" or v.name=="The Balance" or v.name=="Restructurer") then v.score+=55 end
            if opp["Control Devil"] and (v.name=="Hunter Chairman" or v.name=="Grim Reaper") then v.score+=28 end
            if opp["Fairy Tactician"] and (v.name=="Mother Shadow" or v.name=="White Tiger") then v.score+=42 end
            if single and mod~="boss_rush" then
                if v.name=="Grim Reaper" or v.name=="The Last Vampire" then v.score+=50 end
                if v.name=="Red Judas" or v.name=="Six Path" then v.score-=70 end
            end
            table.insert(attacks,v)
        end
        table.sort(attacks,sortScore)
        local variants=if loss.count>=3 and #attacks>=cap+2 then cap*2-1 elseif loss.count>0 then cap else 2
        for variant=0,variants do
            local p=planFor(attacks,supports,cap,if single then "boss_rush" else mod,build,variant)
            local score=p.quality*0.23-(i-1)*(if loss.count>=2 then 0.8 else 3)-math.min(variant,cap)*2
            local overlap=0
            for _,id in ipairs(p.attack) do if loss.last[id] then overlap+=1 end end
            score-=60*(loss.teams[teamKey(table.concat(p.attack,","))] or 0)
            score-=6*(loss.openers[p.attack[1]] or 0)
            if loss.count>=2 and overlap>cap-2 then score-=30 end
            for j,h in ipairs(history) do
                local weight=0.87^(#history-j)
                local same=h.key==p.key
                local reward=if h.finish==s.floor then 0 else math.min(8,h.gain)*1.4
                if h.gain==0 then reward=if h.finish==s.floor then -55 else -9 end
                if same then score+=weight*reward
                elseif h.name==p.name then score+=weight*reward*0.28 end
                if j==#history and h.gain<=1 and h.attack==table.concat(p.attack,",") then score-=22 end
            end
            if score>high then best,high=p,score end
        end
    end
    compareStats(best,match)
    return best
end

function P.select(s,defs,base,axis,history,match,skipLastStand,preferMiracle,skipShort,coreOnly)
    local p
    if s.adaptive then
        p=adaptive(s,defs,base,axis,history,match)
    else
        p=selectTeam(s,defs,base,axis,history,match,skipLastStand,preferMiracle,skipShort,coreOnly)
    end
    if not p then return end
    if not p.adaptive then p.relic=EVOLUTION end
    -- Record the omitted branch for run comparisons.
    p.omit="HP_REDUC"
    local gear=s.loadout
    if not p.adaptive and gear and gear.const and remainingStars(gear)<=0 then
        p.omit="mixed"
        for _,key in ipairs(branches) do
            if (gear.const[key] or 0)==0 then p.omit=key; break end
        end
    end
    return p
end

function P.outcome(state)
    local enemies=state.roster and state.roster.p2
    local floor=tonumber(state.floor)
    if state.fightType~="tournament" or not floor or not enemies or #enemies==0 then return end
    local left,max,down,survivors=0,0,0,{}
    local deerGirl,angryDeer=false,false
    for _,v in ipairs(enemies) do
        if v.name=="Deer Girl" then deerGirl=true end
        if v.name=="Angry Deer" then angryDeer=true end
        local hp,maximum=tonumber(v.currentHp),tonumber(v.maxHp)
        if not hp or not maximum or maximum<=0 then return end
        max+=maximum
        if v.isDead or hp<=0 then
            down+=1
        else
            left+=math.min(hp,maximum)
            if type(v.name)=="string" then
                table.insert(survivors,{name=v.name,hp=math.min(1,hp/maximum)})
            end
        end
    end
    if down==#enemies then return end
    return {floor=floor,total=#enemies,down=down,hpLeft=left/max,survivors=survivors,deerSummoned=deerGirl and angryDeer}
end

function P.observe(memory,s)
    local a=memory.active
    if not a then return "idle" end
    local deaths=s.deaths or {}
    local last=deaths[#deaths]
    -- Manual fights can advance the server history while automation is off.
    -- Don't credit those floors to an old pending team on the next load.
    if a.previous and last and last.t~=a.previous and #deaths>=2 and deaths[#deaths-1].t~=a.previous then
        memory.active=nil
        return "changed"
    end
    if s.deckLocked then
        if s.deck and s.deck.attack and table.concat(s.deck.attack,",")~=a.attack then
            memory.active=nil
            return "changed"
        end
        a.locked=true
        return "running"
    end
    if last and (last.t~=a.previous or #deaths>a.count) then
        memory.active=nil
        local finish=tonumber(s.floor) or a.start
        local row={key=a.key,name=a.name,attack=a.attack,start=a.start,finish=finish,
            gain=math.max(0,finish-a.start),time=last.t,wave=last.f,enemies=if type(last.w)=="table" then #last.w else nil,
            lines=a.lines,relic=a.relic,omit=a.omit}
        local o=a.outcome
        local summoned=o and o.deerSummoned and row.enemies and o.total==row.enemies+1
            and table.find(last.w,1000000044) and not table.find(last.w,1000000131)
        if o and o.floor==last.f and (o.total==row.enemies or summoned) then
            row.outcome=a.outcome
            row.support,row.carry,row.targets,row.tags=a.support,a.carry,a.targets,a.tags
        end
        table.insert(memory.recent,row)
        if #memory.recent>20 then table.remove(memory.recent,1) end
        return "lost"
    end
    return "waiting"
end
function P.start(p,s)
    local deaths=s.deaths or {}
    return {name=p.name,key=p.key,attack=table.concat(p.attack,","),start=s.floor or 0,
        count=#deaths,previous=(deaths[#deaths] or {}).t,targets=p.targets,tags=p.tags,lines=p.lines,
        support=p.support,carry=p.carry,relic=p.relic,omit=p.omit,comparison=p.comparison}
end

-- The deck can remain locked outside combat. A hidden battle is still a
-- battle, and Infinite may own the other slot throughout the entire climb.
function P.battle(renderer,inspect)
    local busy=0
    local states
    if inspect then
        local ok,values=pcall(inspect,renderer.HasFight)
        if ok and type(values)=="table" then
            for _,value in pairs(values) do
                if type(value)=="table" then
                    for slot=1,2 do
                        local state=value[slot]
                        if type(state)=="table" and state.fightType and state.fightId then states=value; break end
                    end
                end
                if states then break end
            end
        end
    end
    local unknown=false
    for slot=1,2 do
        if renderer.HasFight(slot) then
            busy+=1
            local state=states and states[slot]
            if type(state)~="table" or not state.fightType then unknown=true
            elseif state.fightType=="tournament" then return "running" end
        elseif renderer.IsExpectingNextFloor and renderer.IsExpectingNextFloor(slot) then
            busy+=1
        end
    end
    if busy==2 then return "full" end
    return if unknown then "unknown" else "free"
end

function P.adopt(s,defs,base,axis,history,coreOnly)
    local deck=s.deck
    if not deck or not deck.attack or #deck.attack==0 then return end
    local plan=P.select(s,defs,base,axis,history,nil,false,false,false,coreOnly)
    local support=deck.support or {}
    local gear=s.loadout or {}
    if not plan or table.concat(plan.attack,",")~=table.concat(deck.attack,",")
        or table.concat(plan.support,",")~=table.concat(support,",") or plan.relic~=gear.relic
        or ((gear.const or {})[plan.omit] or 0)>0 then
        local function label(id)
            local d=defs[tonumber(id)]
            return if d then d.name else tostring(id or "No support")
        end
        plan={name="Current team",attack=deck.attack,targets=table.clone(deck.attack),lines={},tags=0,
            relic=gear.relic or "relic_none",carry=label(deck.attack[1]),
            key="Current/"..table.concat(deck.attack,",").."/"..table.concat(support,",")}
        for i,id in ipairs(deck.attack) do
            table.insert(plan.lines,("%d. %s  +  %s"):format(i,label(id),label(support[i])))
            plan.tags+=math.sign((axis(id,s.axes or {}) or 1)-1)
        end
    end
    local active=P.start(plan,s)
    active.locked=true
    return active
end
function P.ranking(board,userId)
    local rank,cut
    for i,row in ipairs(board.rows or {}) do
        local r=tonumber(row.rank) or i
        if tonumber(row.userId)==userId then rank=r end
        if r==P.targetRank then cut=tonumber(row.floor) end
    end
    return rank,cut
end
local values={momentum=98,attuned=93,executioner=76,opening_strike=56,bloodletter=80,ironhide=69,
    whetstone=50,bulwark=43,duelist_focus=57,lone_blade=-10,twin_focus=-20,clear_mind=58,
    relic_echo=82,fireproof=28,thermal_core=33,titan_slayer=54,zealot=44,contrarian=15}
function P.draft(row,s,plan,rules,rejected)
    if row.taken then return nil end
    local choice,value=nil,-math.huge
    local mod=(s.modifier or {}).id
    local draft=s.draft or {}
    local totals=draft.totals or {}
    local counts={}
    for _,other in ipairs(draft.rows or {}) do
        if other.taken then counts[other.taken]=(counts[other.taken] or 0)+1 end
    end
    local deck=if s.deckLocked and s.deck then s.deck else plan
    local size=math.max(1,#(deck.attack or plan.targets or {}))
    local coverage=math.min(1,#(deck.support or {})/size)
    local function remaining(key,amount)
        local cap=rules and rules.StatCaps and rules.StatCaps[key]
        return if cap then math.clamp((cap-(totals[key] or 0))/amount,0,1) else 1
    end
    for i,o in ipairs(row.offers or {}) do
        if o.blocked or (rejected and rejected[o.id]) then continue end
        local def=rules and rules.GetUpgrade and rules.GetUpgrade(o.id)
        if def and def.maxStacks and (counts[o.id] or 0)>=def.maxStacks then continue end
        local n=values[o.id] or 35
        if s.adaptive then
            n=({whetstone=123,duelist_focus=121,momentum=117,opening_strike=88,executioner=87,
                attuned=91,relic_echo=81,ironhide=25,bulwark=12,bloodletter=53})[o.id] or n
            if o.id=="duelist_focus" and (totals.dmgPct or 0)>(totals.dodgePct or 0)*4 then n+=6 end
        end
        local card
        if o.id=="attuned" then n*=coverage end
        if o.id=="zealot" then n+=plan.tags*14 end
        if o.id=="contrarian" then n+=math.max(0,-plan.tags)*15 end
        if o.id=="bloodletter" then
            n=(n+(if plan.name=="Sustain" or plan.name=="Burst" then 11 else 0))*remaining("lifestealPct",8)
        elseif o.id=="ironhide" then
            n=(n+(if plan.name=="Guard" then 14 else 0))*remaining("reductionPct",6)
        elseif o.id=="duelist_focus" then n*=remaining("dodgePct",6)
        elseif o.id=="whetstone" then n*=remaining("dmgPct",15)
        elseif o.id=="executioner" then n-=math.min(24,(totals.executePct or 0)/35*12)
        elseif o.id=="relic_echo" and (not plan.relic or plan.relic=="relic_none") then n=0 end
        if (o.id=="thermal_core" and mod=="frozen_tundra") or (o.id=="fireproof" and mod=="raging_inferno")
            or (o.id=="titan_slayer" and mod=="boss_rush") then n=105 end
        if o.needsCard or o.id=="trait_draft" then
            local targets=table.clone(plan.targets or {})
            for i,id in ipairs(targets) do
                if id==s.favoriteId then table.remove(targets,i); table.insert(targets,1,id); break end
            end
            local new=traits[o.trait]
            local function merit(t) return t[1]+0.55*t[2] end
            for _,id in ipairs(targets) do
                local old=(draft.traits or {})[tostring(id)] or (draft.traits or {})[id]
                    or (row.traits or {})[tostring(id)] or (row.traits or {})[id]
                if not old or (new and traits[old] and merit(new)>merit(traits[old])
                    and new[1]>=traits[old][1] and new[2]>=traits[old][2]) then
                    card=id
                    break
                end
            end
            if not card then continue end
            n=if new then math.min(165,39+merit(new)*4) else
                ({Mythic=135,Legendary=89,Epic=69,Rare=56})[o.tier] or 45
            if new and new[1]>=10 and card==targets[1] then n+=25 end
            if not new then
                local pct=(o.blurb or ""):lower():match("^%+([%d%.]+)%% damage")
                if tonumber(pct) then n=math.min(130,35+tonumber(pct)*3) end
            end
        end
        if n>value then
            choice={milestone=row.milestone,option=o.index or i,card=card}
            value=n
        end
    end
    if value>0 then return choice end
end
return P
-- END TOURNAMENT POLICY
    end)()
    local tourInit = (function()
-- BEGIN TOURNAMENT RUNTIME
-- One worker per script. No requests until explicitly enabled.
return function(ctx)
    local P,tab,packets=ctx.policy,ctx.tab,ctx.packets
    local adaptive=tab:AddToggle("CCTournamentAdaptive",{Title="Adaptive DMG / Dodge",Default=true,
        Description="Build from this bracket's weekly pool. Adjust on losses. Refund misplaced free stars only before entry."})
    local favorite=tab:AddDropdown("CCTournamentFavorite",{Title="Carry and trait priority",Values={"Auto"},Default="Auto",Multi=false})
    local core=tab:AddToggle("CCTournamentCore",{Title="Core team (Adaptive off)",Default=true,
        Description="Start with The Last Vampire, Majin Warrior, The Miracle, Restructurer and Mother Shadow. Rotate one high-stat attacker after losses."})
    local preferMiracle=tab:AddToggle("CCPreferMiracle",{Title="Prefer The Miracle (Adaptive and Core off)",Default=false,
        Description="Only when Core team is off. Rotate openers, then try four cards. Allows Alchemy Circle and Pitou in slot 1."})
    local enable=tab:AddToggle("CCAutoTournament",{Title="Auto Tournament",Default=false,
        Description="Week 24: floor 600. Other weeks: top 2. Picks open drafts only. No rerolls."})
    local status=tab:AddParagraph({Title="Tournament status",Content="Off"})
    local progress=tab:AddParagraph({Title="Bracket standings",Content="Waiting for a leaderboard update."})
    local upgrades=tab:AddParagraph({Title="Tournament upgrades",Content="Waiting for draft milestones."})
    local team=tab:AddParagraph({Title="Lineup and supports",Content="Waiting for the weekly pool."})
    local gear=tab:AddParagraph({Title="Tournament loadout",Content="DMG / Dodge | Waiting for weekly pool"})
    local learning=tab:AddParagraph({Title="Recent attempts",Content="No tracked results yet."})
    local memory,week,rank,cut,boardTime,defs,axis
    local pending,rankChecked,unconfirmed,failed={},false,0,0
    local drafts,rules={},nil
    local waveFloor,match,shortRejected
    local liveOffer,link
    local quietSince,lastFloor,resumeAfter=nil,nil,0
    local poolKey
    local function updatePool(s)
        if not defs then defs,axis=ctx.cards() end
        local choices,ids={"Auto"},{}
        s.sinIds={}
        for _,card in ipairs(s.pool or {}) do
            local id=tonumber(card.id)
            local d=defs[id]
            if d and d.name~="Smoke Admiral" and d.name~="Kazuma" and d.name~="Kazutrash" then
                if not (s.usedUp or {})[tostring(id)] and not (s.usedUp or {})[id] then
                    table.insert(choices,d.name)
                    ids[d.name]=id
                end
                if ctx.sin and ctx.sin(id) then s.sinIds[id]=true end
            end
        end
        table.sort(choices,function(a,b) return a~=b and (a=="Auto" or (b~="Auto" and a<b)) end)
        local key=table.concat(choices,"|")
        if key~=poolKey then
            favorite:SetValues(choices)
            if not ids[favorite.Value] and favorite.Value~="Auto" and #choices>1 then favorite:SetValue("Auto") end
            poolKey=key
        end
        s.adaptive=adaptive.Value
        s.favoriteId=ids[favorite.Value]
        s.preferred=if s.favoriteId and s.adaptive then favorite.Value else nil
    end
    tab:AddButton({Title="Refresh weekly cards",Callback=function()
        local ok,s=pcall(function()return packets.TournamentGetState:Fire()end)
        if ok and s and s.pool and ctx.alive() then
            updatePool(s)
            status:SetDesc("Weekly cards refreshed | Bracket "..tostring(s.bracketLabel or s.bracket))
        else status:SetDesc("Weekly pool unavailable") end
    end})
    local function live() return ctx.alive() and enable.Value==true end
    if ctx.results then
        ctx.results.defeat=function(state)
            if live() and memory and memory.active then
                memory.active.outcome=P.outcome(state)
            end
        end
    end
    local function note(message)
        if live() then status:SetDesc(message) end
    end
    local function save()
        local ok,result=pcall(ctx.save,memory)
        if not ok or not result then memory.volatile=true else memory.volatile=nil end
    end
    local function displayResults()
        local h=memory.recent
        local last=h[#h]
        local best
        for _,v in ipairs(h) do if not best or v.gain>best.gain then best=v end end
        local line=if last then ("Last • %s  +%d floors (%d → %d)\nBest gain • %s  +%d  |  %d/20 results")
            :format(last.name,last.gain,last.start,last.finish,best.name,best.gain,#h) else "No tracked results yet."
        if last and last.outcome then
            local o=last.outcome
            line..=("\nFloor %d • %d/%d enemies down • %.1f%% enemy HP left")
                :format(o.floor,o.down,o.total,o.hpLeft*100)
            local remaining={}
            for _,v in ipairs(o.survivors or {}) do
                table.insert(remaining,("%s %.1f%%"):format(v.name,v.hp*100))
            end
            if #remaining>0 then line..="\nSurvivors • "..table.concat(remaining," | ") end
        end
        learning:SetDesc(line..(if memory.volatile then "\nFile unavailable • session only" else ""))
    end
    local function showPlan(p)
        team:SetDesc(table.concat(p.lines,"\n"))
        if not p.omit then
            gear:SetDesc("Current team • "..p.relic:sub(7).." • Keeping equipped stars")
            return
        end
        gear:SetDesc(p.name.." • Carry: "..p.carry.."\nRelic: "..p.relic:sub(7)..
            "\nDMG / Dodge • Free stars only"..(if p.comparison then "\n"..p.comparison else ""))
    end
    local function call(name,arg)
        if not live() then return end
        local ok,v=pcall(function()
            if arg==nil then return packets[name]:Fire() end
            return packets[name]:Fire(arg)
        end)
        if not ok or type(v)~="table" or v.ok==false or (name~="TournamentGetState" and v.ok~=true) then
            local reason=if type(v)=="table" then v.reason else nil
            note(name.." • "..tostring(reason or "Waiting for server confirmation"))
            return nil,reason
        end
        return v
    end
    local function reset(s)
        week=s.week
        local ok,data=pcall(ctx.load,s.week,s.bracket)
        if ok and type(data)=="table" and data.week==week and data.bracket==s.bracket and type(data.recent)=="table" then
            memory=data
        else
            memory={week=week,bracket=s.bracket,recent={}}
        end
        liveOffer=nil
        table.clear(pending)
        table.clear(drafts)
        waveFloor,match,shortRejected=nil,nil,nil
        quietSince,lastFloor,resumeAfter=nil,nil,0
        rank,cut,boardTime,rankChecked,unconfirmed=nil,nil,nil,false,0
        displayResults()
    end
    -- The live popup can omit blocked options' reasons. Prefer the latest
    -- server row for each milestone, including after rerolls and rejections.
    local function draftRows(s)
        if s.draft and s.draft.enabled==false then return {} end
        local rows=table.clone((s.draft or {}).rows or {})
        local lines={}
        for _,row in ipairs(rows) do
            local id=row.milestone
            if liveOffer and liveOffer.milestone==id then liveOffer=nil end
            local state=drafts[id]
            local label=state and state.message or "Pending"
            if row.taken then
                label=tostring(row.taken)
                for _,offer in ipairs(row.offers or {}) do
                    if offer.id==row.taken then label=offer.name or label; break end
                end
                label="Confirmed • "..label
            end
            table.insert(lines,("Floor %s • %s • %s rolls left"):format(id,label,row.rerollsLeft or 0))
        end
        if liveOffer and liveOffer.week==week and liveOffer.milestone and (not liveOffer.bracket or liveOffer.bracket==s.bracket) then
            table.insert(rows,liveOffer)
            table.insert(lines,"Floor "..liveOffer.milestone.." • Awaiting server update")
        end
        upgrades:SetDesc(if #lines>0 then table.concat(lines,"\n") else "First upgrade at floor 25.")
        table.sort(rows,function(a,b) return a.milestone<b.milestone end)
        return rows
    end
    local function draft(s,p,rows)
        for i=#rows,1,-1 do
            local row=rows[i]
            local id=row.milestone
            if not id or not row.offers then continue end
            if row.taken then drafts[id]=nil; continue end
            local state=drafts[id]
            local signature=""
            for _,o in ipairs(row.offers) do signature..="/"..tostring(o.id)..":"..tostring(o.trait) end
            if not state or state.signature~=signature or state.left~=row.rerollsLeft then
                state={signature=signature,left=row.rerollsLeft,blocked={},nextAt=0}
                drafts[id]=state
            end
            if ctx.now()<state.nextAt then continue end
            if not rules and ctx.draftRules then rules=ctx.draftRules() end
            local choice=P.draft(row,s,p,rules,state.blocked)
            if not choice or not choice.option or choice.reroll then
                if not row.taken then state.message="No suitable option • review manually" end
                continue
            end
            local selected
            for index,offer in ipairs(row.offers) do
                if (offer.index or index)==choice.option then selected=offer; break end
            end
            local result,reason=call("TournamentDraftChoose",choice)
            if liveOffer and liveOffer.milestone==id then liveOffer=nil end
            if not result then
                state.message=tostring(reason or "Waiting for server confirmation")
                if selected and state.message:find("as many times as you can",1,true) then
                    state.blocked[selected.id]=true
                    state.nextAt=ctx.now()+2
                else
                    state.nextAt=ctx.now()+10
                end
            else
                state.message="Verifying "..(selected.name or selected.id)..(if choice.card then " → "..defs[choice.card].name else "")
                state.nextAt=math.huge
            end
            note("Floor "..id.." • "..state.message)
            return 2
        end
    end
    local function standings(s)
        if not rankChecked or not boardTime or ctx.now()-boardTime>=35 then
            local b=call("TournamentGetLeaderboard")
            if not b or not live() or not b.rows or (b.bracket and b.bracket~=s.bracket) then
                rankChecked=false
                return false
            end
            rank,cut=P.ranking(b,ctx.userId)
            boardTime,rankChecked=ctx.now(),true
        end
        local goal=""
        local target=P.floorTarget(s)
        if target then
            goal=("\nTarget floor %d • %d more to clear"):format(target,math.max(0,target-(s.floor or 0)))
        elseif cut and (not rank or rank>P.targetRank) then
            goal=("\nTarget floor %d • %d more to clear"):format(cut+1,math.max(0,cut+1-(s.floor or 0)))
        end
        progress:SetDesc(("Week %s • Group %s • %s\nFloor %d  |  Best %d  |  Rank %s\n2nd place: %s • Attempts: %d")
            :format(s.week,s.bracketLabel or s.bracket,(s.modifier or {}).name or "Classic",s.floor or 0,s.bestFloor or 0,
            if rank then "#"..rank else "—",cut or "—",s.attempts or 0)..goal)
        return true
    end
    local function continueRun(s,rows)
        if not s.deck or not s.deck.attack or #s.deck.attack==0 then
            note("Waiting for the locked team")
            return 3
        end
        if not memory.active then
            if not defs then defs,axis=ctx.cards() end
            memory.active=P.adopt(s,defs,ctx.base,axis,memory.recent,core.Value)
            save()
            displayResults()
        end
        showPlan(memory.active)
        local locked=table.clone(memory.active)
        locked.targets=table.clone(s.deck.attack)
        if s.adaptive then
            local order=P.priority(s,defs,ctx.base,axis)
            table.sort(locked.targets,function(a,b) return (order[a] or 0)>(order[b] or 0) end)
        end
        local delay=draft(s,locked,rows)
        if delay then quietSince=nil; return delay end
        if not standings(s) or not live() then return 5 end
        local mode=ctx.battle()
        local now=ctx.now()
        if mode=="running" or mode=="full" or lastFloor~=s.floor then quietSince=nil end
        lastFloor=s.floor
        if mode=="running" then
            note(if not P.floorTarget(s) and rank and rank<=P.targetRank then "Top 2 reached • finishing the current run" else "Fighting • Floor "..(s.floor+1))
            return 3
        end
        if mode=="full" then note("Waiting for a free battle slot"); return 3 end
        if not P.floorTarget(s) and rank and rank<=P.targetRank then note("Top 2 reached • watching standings"); return 12 end
        if not s.ready or not s.submitOpen then note("Waiting for Tournament entry"); return 6 end
        -- Allow transitions, a delayed first wave and server-side draft settlement.
        -- When the renderer cannot identify a fight, require a longer stall.
        quietSince=quietSince or now
        if now<resumeAfter or now-quietSince<(if mode=="unknown" then 30 else 6) then
            note("Checking for the next fight • Floor "..(s.floor+1))
            return 3
        end
        local deck=s.pendingDeck or s.deck
        if not deck.attack or #deck.attack==0 then return 3 end
        resumeAfter=now+15
        note("Resuming • Floor "..(s.floor+1))
        local entry=call("TournamentEnterRun",{attack=deck.attack,support=deck.support or {}})
        if not entry then return 12 end
        return 3
    end
    local function tick()
        local s=call("TournamentGetState")
        if s then s=table.clone(s) end
        if not s or not live() then return 7 end
        if not s.enabled or not s.access or not s.week then note("Tournament closed or access unavailable"); return 30 end
        if not memory or week~=s.week or memory.bracket~=s.bracket then reset(s) end
        updatePool(s)
        local rows=draftRows(s)
        local previous=memory.active
        local wasLocked=previous and previous.locked
        local result=P.observe(memory,s)
        if result=="changed" or result=="lost" or (result=="running" and not wasLocked) then
            save()
            displayResults()
            rankChecked=false
        end
        local target=P.floorTarget(s)
        if target and math.max(s.floor or 0,s.bestFloor or 0)>=target then
            note("Floor "..target.." cleared • No more entries")
            return 30
        end
        if result=="waiting" then
            unconfirmed+=1
            if unconfirmed>=6 then
                note("Run not confirmed • paused to prevent duplicate entries")
                return 12
            end
            note("Waiting for run or death confirmation")
            return 3
        end
        unconfirmed=0
        if s.deckLocked then return continueRun(s,rows) end
        quietSince,lastFloor,resumeAfter=nil,nil,0
        if not standings(s) or not live() then return 8 end
        if not target and rank and rank<=P.targetRank then note("Top 2 reached • watching standings"); return 12 end
        if not s.submitOpen then note("Entries closed • waiting"); return 30 end
        if not s.ready then note("Waiting for Tournament readiness"); return 6 end
        local deaths=s.deaths or {}
        local waveKey=tostring(s.floor).."/"..tostring(s.runs).."/"..tostring((deaths[#deaths] or {}).t)
            .."/"..tostring((s.loadout or {}).constUsed)
        for _,row in ipairs(rows) do waveKey..="/"..tostring(row.taken) end
        if ctx.matchup and waveKey~=waveFloor then
            local ok,info=pcall(ctx.matchup,s)
            waveFloor,match=waveKey,if ok then info else nil
        end
        local p=P.select(s,defs,ctx.base,axis,memory.recent,match,false,
            preferMiracle.Value,shortRejected==s.floor,core.Value)
        if not p then note("Not enough eligible attackers"); return 15 end
        showPlan(p)
        local delay=draft(s,p,rows)
        if delay then return delay end
        if s.loadoutEnabled then
            if type(s.loadout)~="table" or type(s.loadout.const)~="table" then note("Waiting for loadout"); return 6 end
            local name,arg=P.nextGear(p,s.loadout)
            if name=="TournamentConstRefund" and (s.deckLocked or not packets.TournamentConstRefund) then
                note("Cannot refund this tree safely")
                return 10
            end
            if name then
                if name=="TournamentConstRefund" and pending.action=="TournamentConstRefund/nil" then
                    note("Waiting for free refund confirmation | Check Tournament stars")
                    return 8
                end
                local signature=name.."/"..tostring(if type(arg)=="table" then arg.key.."/"..arg.level else arg)
                if pending.action==signature and ctx.now()-pending.at<12 then
                    note("Waiting for loadout confirmation")
                    return 3
                end
                pending={action=signature,at=ctx.now()}
                note("Preparing "..p.name.." • "..tostring(s.loadout.constUsed or 0).."/25 stars")
                if not call(name,arg) then return 12 end
                return 1.5
            end
        end
        pending={}
        local mode=ctx.battle()
        if mode=="full" or mode=="running" then note("Waiting for a free battle slot"); return 3 end
        note("Entering • "..p.name)
        local entry,reason=call("TournamentEnterRun",{attack=p.attack,support=p.support})
        if not entry then
            if reason and p.name=="Miracle" and #p.attack<(s.attackerCap or 5) then shortRejected=s.floor end
            return 10
        end
        memory.active=P.start(p,s)
        save()
        displayResults()
        return 3
    end
    enable:OnChanged(function(on)
        rankChecked=false
        quietSince=nil
        if not on then
            liveOffer=nil
            status:SetDesc("Off")
            if link then link:Disconnect(); link=nil end
        else
            status:SetDesc("Reading tournament state…")
            if not link then
                pcall(function()
                    link=packets.TournamentDraftShow.OnClientEvent:Connect(function(row)
                        if live() and memory and memory.active and type(row)=="table" then liveOffer=row end
                    end)
                end)
            end
        end
    end)
    table.insert(ctx.cleanup,function() if link then link:Disconnect(); link=nil end end)
    ctx.spawn(function()
        while ctx.alive() do
            if not live() then ctx.wait(0.75); continue end
            local ok,delay=pcall(tick)
            if ok then failed=0 else
                failed+=1
                note("Tournament paused • "..tostring(delay):sub(1,120))
                delay=math.min(60,5*failed)
            end
            ctx.wait(delay)
        end
    end)
end
-- END TOURNAMENT RUNTIME
    end)()
    local folder = "CardChronicles/MultiBoss/" .. tostring(player.UserId)
    local path = folder .. "/tournament.json"
    local function historyFile(week,bracket)
        return folder.."/tournament-"..tostring(week).."-"..tostring(bracket)..".json"
    end
    local tourTags=importModule(RS.Shared.CardTags)
    local http = game:GetService("HttpService")
    tourInit({policy=tourPolicy, base=policy, tab=tournamentTab, packets=packets, userId=player.UserId,results=tournamentResults,
        battle=function() return tourPolicy.battle(fightRenderer,getupvalues) end,
        sin=function(id)return tourTags.HasTag(id,"sin")end,
        draftRules=function() return importModule(RS.Shared.TournamentDraftConfig) end,
        matchup=function(state)
            return tourPolicy.matchup(state,importModule(RS.Shared.TournamentPool),importModule(RS.Shared.CardTags))
        end,
        cleanup=cleanupTasks, alive=function() return alive and not Kamio.Unloaded end,
        now=os.clock, wait=task.wait, spawn=task.spawn,
        cards=function()
            return importModule(RS.Shared.CardData).CardsById, importModule(RS.Shared.TournamentPool).AxisMultiplierFor
        end,
        load=function(week,bracket)
            local scoped=historyFile(week,bracket)
            if isfile(scoped) then return http:JSONDecode(readfile(scoped)) end
            if isfile(path) then return http:JSONDecode(readfile(path)) end
        end,
        save=function(data)
            for _,dir in ipairs({"CardChronicles","CardChronicles/MultiBoss",folder}) do
                if not isfolder(dir) then makefolder(dir) end
            end
            writefile(historyFile(data.week,data.bracket),http:JSONEncode(data))
            return true
        end})
end
if not alive or Kamio.Unloaded then return end
phase = "Account settings"
local configOK, configError = pcall(function()
    saveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"))()
    saveManager:SetLibrary(Kamio)
    saveManager.Ignore["TransferJSON"] = true
    -- Upstream Load schedules every option with task.spawn, allowing sort/list rebuilds
    -- to race multi-select restores. Load in deterministic passes and start Auto Boss last.
    function saveManager:Load(name)
        if not name then return false, "no config file is selected" end
        local path = self.Folder .. "/settings/" .. name .. ".json"
        if not isfile(path) then return false, "invalid file" end
        local ok, decoded = pcall(function()
            return game:GetService("HttpService"):JSONDecode(readfile(path))
        end)
        if not ok or type(decoded) ~= "table" or type(decoded.objects) ~= "table" then return false, "decode error" end
        if name == "__autosave" then
            local paused = {}
            for _, item in ipairs(decoded.objects) do
                if type(item.idx) == "string" and item.idx:sub(1,11) == "CCPotential" then table.insert(paused,item) end
            end
            if #paused > 0 then
                writefile(self.Folder .. "/potential-paused.json", game:GetService("HttpService"):JSONEncode({objects = paused}))
            end
        end
        return self:ApplyObjects(decoded.objects,name)
    end
    function saveManager:ApplyObjects(objects,source)
        local function priority(option)
            -- Legacy Elf and Krampus switches must never enable the new spending loop.
            if option.idx == "CCAutoKrampus" or (type(option.idx) == "string" and option.idx:match("^CCBoss_Event_")) then return 0 end
            -- Retired dungeon controls can still be present in pre-1.8 account files.
            if option.idx == "CCDungeonRearSlots" or option.idx == "CCDungeon_carryPriority"
                or option.idx == "CCDungeon_rearPriority" or option.idx == "CCDungeon_supportPriority" then return 0 end
            if option.idx == "CCMultiEnabled" then return 4 end
            if option.idx == "CCAutoTournament" or option.idx == "CCAutoDungeon" or option.idx == "CCAutoEventBoss" or option.idx == "CCAutoGiftPickup" then return 3 end
            if option.idx == "CCExpeditionWeathers" or option.idx == "CCWeatherNotifyTypes" or option.idx == "CCInfiniteEndWeathers"
                or option.idx == "CCInfiniteRollWeathers" or option.idx=="CCInfiniteAutoRoll" or option.idx=="CCAutoEvoQuest" then return 3 end
            if option.idx == "CCWeatherSort" then return 1 end
            return 2
        end
        for pass = 1, 4 do
            for _, option in ipairs(objects) do
                local parser = self.Parser[option.type]
                if priority(option) == pass and parser and not self.Ignore[option.idx] then
                    if option.idx == "CCDungeonBossLevel" and (tonumber(option.value) or 0) > 4 then
                        option.value = "4"
                    end
                    if option.idx=="CCInfiniteAutoEnd" and infiniteTools.audit then
                    infiniteTools.configSource="config "..tostring(source or "import"):sub(1,64)
                    infiniteTools.audit(infiniteTools.configSource.." requested="..tostring(option.value))
                end
                local loaded, err = pcall(parser.Load, option.idx, option)
                infiniteTools.configSource=nil
                    if not loaded then return false, "Could not load " .. tostring(option.idx) .. ": " .. tostring(err) end
                end
            end
        end
        return true
    end
    saveManager:SetFolder("CardChronicles/MultiBoss/" .. tostring(player.UserId))
    saveManager:BuildConfigSection(settingsTab)
    if isfile(saveManager.Folder .. "/settings/__autosave.json") then
        local loaded, loadError = saveManager:Load("__autosave")
        assert(loaded, tostring(loadError))
    else
        saveManager:LoadAutoloadConfig()
    end
end)
if player:GetAttribute("CCResumeAfterTeleport") then
    player:SetAttribute("CCResumeAfterTeleport",nil)
    antiAfkOption:SetValue(true)
end
if not configOK then
    settingsTab:AddParagraph({Title = "Config unavailable", Content = tostring(configError)})
end

if configOK then
    local transfer = (function()
-- BEGIN CONFIG TRANSFER
local T = {}
local file = "CardChronicles/MultiBoss/transfer.json"
local function included(id, manager)
    return type(id) == "string" and (id == "MenuKeybind" or id:sub(1,2) == "CC")
        and not id:find("Webhook", 1, true) and not id:find("Potential", 1, true)
        and not manager.Ignore[id] and manager.Options[id] ~= nil
end

function T.export(manager)
    local objects = {}
    for id, option in pairs(manager.Options) do
        local parser = manager.Parser[option.Type]
        if included(id, manager) and parser then
            table.insert(objects, parser.Save(id, option))
        end
    end
    table.sort(objects, function(a,b) return a.idx < b.idx end)
    return {format = "CC-config-1", objects = objects}
end

local function valid(item, option)
    if item.type ~= option.Type then return false end
    local v = item.value
    if item.type == "Toggle" then return type(v) == "boolean" end
    if item.type == "Slider" then
        local n = tonumber(v)
        return n and n == n and math.abs(n) < math.huge
            and (not option.Min or n >= option.Min) and (not option.Max or n <= option.Max)
    end
    if item.type == "Input" then
        return type(item.text) == "string" and #item.text <= 12 and item.text:match("^%d+$") ~= nil
    end
    if item.type == "Keybind" then
        return item.mode == option.Mode and type(item.key) == "string" and #item.key <= 50
            and item.key:match("^[%w]+$") ~= nil
    end
    if item.type ~= "Dropdown" then return false end
    if not option.Multi then return type(v) == "string" and table.find(option.Values, v) ~= nil end
    if type(v) ~= "table" then return false end
    for key, on in pairs(v) do
        if type(on) ~= "boolean" or not table.find(option.Values, key) then return false end
    end
    return true
end

function T.prepare(data, manager)
    assert(type(data) == "table" and (data.format == nil or data.format == "CC-config-1")
        and type(data.objects) == "table" and #data.objects <= 512, "Invalid config")
    local objects, seen = {}, {}
    for _, item in ipairs(data.objects) do
        assert(type(item) == "table" and type(item.idx) == "string", "Invalid config entry")
        local id = item.idx
        if included(id, manager) then
            assert(not seen[id] and valid(item, manager.Options[id]), "Invalid setting: " .. id)
            seen[id] = item
            table.insert(objects, item)
        end
    end
    assert(#objects > 0, "No compatible settings")
    local function flag(id)
        if not seen[id] then return "unchanged" end
        return if seen[id].value then "ON" else "OFF"
    end
    return objects, string.format("Apply %d settings?\nAuto Boss: %s | Event Boss: %s\nGift pickup: %s | Dungeon: %s | Tournament: %s\nDaily protection: %s | Boss tickets: %s\nAuto end Infinite: %s | Expedition: %s\nWeather potions: %s | Max per run: %s",
        #objects, flag("CCMultiEnabled"), flag("CCAutoEventBoss"), flag("CCAutoGiftPickup"), flag("CCAutoDungeon"), flag("CCAutoTournament"), flag("CCDungeonProtectDaily"),
        flag("CCAutoBossTickets"), flag("CCInfiniteAutoEnd"), flag("CCAutoExpedition"),flag("CCInfiniteAutoRoll"),
        if seen.CCInfiniteRollMax then seen.CCInfiniteRollMax.text else "unchanged")
end

function T.apply(manager, objects)
    local backed = manager:Save("__before_import")
    assert(backed, "Backup failed. No changes applied.")
    local ok, saved = pcall(function()
        assert(manager:ApplyObjects(objects))
        return manager:Save("__autosave")
    end)
    if not ok or not saved then
        local success, restored = pcall(manager.Load, manager, "__before_import")
        if success and restored then error("Import failed. Previous settings restored.", 0) end
        error("Import failed. Load __before_import to recover.", 0)
    end
end

function T.install(tab, window, manager, http, alive)
    tab:AddSection("Config transfer")
    local status = tab:AddParagraph({Title = "Share settings", Content = "Export excludes webhook credentials and history. File: " .. file})
    local function report(callback)
        if not alive() then return end
        setthreadidentity(8)
        local ok, message = pcall(callback)
        if alive() then status:SetDesc(if ok then message else "Error: " .. tostring(message):sub(1,160)) end
    end
    tab:AddButton({Title = "Export config", Description = "Copy JSON and replace transfer.json.", Callback = function()
        report(function()
            local body = http:JSONEncode(T.export(manager))
            local copied = type(setclipboard) == "function" and pcall(setclipboard, body)
            local written = pcall(writefile, file, body)
            assert(copied or written, "Clipboard and file export unavailable")
            return (if copied then "Copied JSON. " else "Clipboard unavailable. ")
                .. (if written then "Saved " .. file else "File save failed.")
        end)
    end})
    local input = tab:AddInput("TransferJSON", {Title = "Config JSON", Default = "", Placeholder = "Paste exported JSON here", Finished = false})
    local function preview(fromFile)
        report(function()
            if fromFile then assert(isfile(file), "No file at " .. file) end
            local body = if fromFile then readfile(file) else input.Value
            assert(type(body) == "string" and #body > 0 and #body <= 65536, "Expected 1 to 65536 bytes of JSON")
            local ok, data = pcall(http.JSONDecode, http, body)
            assert(ok, "Invalid JSON. Paste the entire export.")
            local objects, summary = T.prepare(data, manager)
            window:Dialog({Title = "Import config?", Content = summary, Buttons = {
                {Title = "Import", Callback = function()
                    report(function()
                        T.apply(manager, objects)
                        if not fromFile then input:SetValue("") end
                        return "Imported and saved. Previous settings: __before_import."
                    end)
                end},
                {Title = "Cancel", Callback = function()
                    if alive() then status:SetDesc("Import cancelled.") end
                end},
            }})
            return "Review settings before applying."
        end)
    end
    tab:AddButton({Title = "Import from text", Callback = function() preview(false) end})
    tab:AddButton({Title = "Import from file", Description = file, Callback = function() preview(true) end})
end
return T
-- END CONFIG TRANSFER
    end)()
    transfer.install(settingsTab, window, saveManager, game:GetService("HttpService"),
        function() return alive and not Kamio.Unloaded end)
end

-- Save only when user settings change, including the Auto Boss toggle; cooldowns are excluded.
local autoSaveStatus = settingsTab:AddParagraph({
    Title = "Auto save", Content = "Settings save automatically after changes and restore on next execution."
})
local function configSnapshot()
    local function stable(value)
        if type(value) ~= "table" then return tostring(value) end
        local parts = {}
        for key, item in pairs(value) do
            table.insert(parts, tostring(key) .. "=" .. stable(item))
        end
        table.sort(parts)
        return "{" .. table.concat(parts, ",") .. "}"
    end
    local parts = {}
    for optionIndex, option in pairs(Kamio.Options) do
        local index = tostring(optionIndex)
        if index == "MenuKeybind" or index:sub(1, 2) == "CC" then
            table.insert(parts, index .. "=" .. stable(option.Value) .. ":" .. tostring(option.Mode))
        end
    end
    table.sort(parts)
    return table.concat(parts, "|")
end
local savedSnapshot = nil
local function saveChangedConfig()
    if not configOK or not saveManager then return end
    local snapshot = configSnapshot()
    if snapshot == savedSnapshot then return end
    local ok, err = saveManager:Save("__autosave")
    if infiniteTools.audit and (not ok or infiniteTools.lastSavedEnd~=infiniteTools.enabled) then
        infiniteTools.audit(if ok then "autosave succeeded" else "autosave failed")
        if ok then infiniteTools.lastSavedEnd=infiniteTools.enabled end
    end
    if ok then
        savedSnapshot = snapshot
        autoSaveStatus:SetDesc("Saved automatically for " .. player.Name .. ". Restores on next execution.")
    else
        autoSaveStatus:SetDesc("Auto save failed: " .. tostring(err))
    end
end
table.insert(cleanupTasks, function()
    setthreadidentity(8)
    saveChangedConfig()
end)
task.spawn(function()
    while alive and not Kamio.Unloaded do
        task.wait(2)
        if not alive or Kamio.Unloaded then break end
        setthreadidentity(8)
        local ok, err = pcall(saveChangedConfig)
        if not ok then warn("[CC Auto Save] " .. tostring(err)) end
    end
end)

-- Manual server hopping: search only public instances of this place.
do
    local teleport = game:GetService("TeleportService")
    local http = game:GetService("HttpService")
    local hopStatus = settingsTab:AddParagraph({Title = "Server hop status", Content = "Ready"})
    local busy = false
    local destination = nil
    local hopAttempt = 0
    local visited = {[game.JobId] = true}
    local monitor = (function()
-- BEGIN RECONNECT
-- Network retries stay on the same instance. Shutdowns require a fresh one.
return function(rejoin)
    local attempts, due, fresh = 0, nil, false
    return function(enabled, now, message, code, updates)
        if not enabled and not updates then attempts,due,fresh=0,nil,false; return "Off" end
        local text=tostring(message or ""):lower()
        local number=tonumber(code)
        if not number or number<260 then number=tonumber(text:match("%f[%d](%d%d%d)%f[%D]")) end
        local shutdown=number==288 or number==274 or (not number and
            (text:find("server has shut down",1,true) or text:find("server is restarting",1,true)))
        if text:find("kick",1,true) or text:find("ban",1,true) or text:find("moderation",1,true)
            or (not shutdown and number and number>=260 and number~=277 and number~=279) then
            due=nil
            return "No retry for this disconnect"
        end
        if shutdown and updates then
            if not fresh then attempts,due,fresh=0,now+6,true end
        elseif enabled and not shutdown and (number==277 or number==279 or text:find("lost connection",1,true)
            or text:find("connection lost",1,true) or text:find("mất kết nối",1,true)) then
            due=due or now+3
        end
        if not due then return if updates then "Watching for server restarts" else "Watching for network disconnects" end
        if attempts>=5 then return "Retry limit reached. Rejoin manually." end
        if now<due then return (if fresh then "New server in " else "Same server retry in ")..math.ceil(due-now).."s" end
        attempts+=1
        due=now+math.min(60,12*2^(attempts-1))
        local ok=pcall(rejoin,fresh)
        return (if ok then "Rejoin requested" else "Rejoin failed").." ("..attempts.."/5)"
    end
end
-- END RECONNECT
    end)()
    local guiService=game:GetService("GuiService")
    local serverId=game.JobId
    local queue=queue_on_teleport or queueonteleport
    local queued,travelling=false,false
    local function prepare()
        if queued or not updateRecovery.Value or type(queue)~="function" then return end
        queued=true
        local ok=pcall(queue,([=[
task.spawn(function()
    if not game:IsLoaded() then game.Loaded:Wait() end
    if game.GameId~=9844129216 or game.PlaceId~=%d then return end
    local players=game:GetService("Players")
    local user=players.LocalPlayer
    if not user or user.UserId~=%d or user:GetAttribute("CCResumeStarted") then return end
    user:SetAttribute("CCResumeStarted",true)
    local scripts=user:WaitForChild("PlayerScripts",60)
    local mods=scripts and scripts:WaitForChild("Modules",60)
    if not mods or not mods:WaitForChild("BossUI",60) then return end
    for i=1,4 do
        if user:FindFirstChild("_CCMultiBossStop") then return end
        local ok,err=pcall(function()
            local src=game:HttpGet("https://raw.githubusercontent.com/aquapy1075-blip/cardchronicles/master/multi-boss-fluent.luau",true)
            local run=assert(loadstring(src))
            if user:FindFirstChild("_CCMultiBossStop") then return end
            user:SetAttribute("CCResumeAfterTeleport",true)
            run()
        end)
        if ok then return end
        warn("[CC Update Recovery] "..tostring(err))
        task.wait(i*3)
    end
end)
]=]):format(game.PlaceId,player.UserId))
        if not ok then queued=false; warn("[CC] Could not queue automatic reload") end
    end
    table.insert(connections,player.OnTeleport:Connect(function(state)
        if state==Enum.TeleportState.Failed then travelling=false; return end
        if travelling or not alive or Kamio.Unloaded then return end
        travelling=true
        prepare()
        pcall(saveChangedConfig)
    end))
    local check=monitor(function(fresh)
        prepare()
        pcall(saveChangedConfig)
        if fresh then teleport:Teleport(game.PlaceId,player)
        else teleport:TeleportToPlaceInstance(game.PlaceId,serverId,player) end
    end)
    local function resetMonitor()
        check(false)
        reconnectStatus:SetDesc("Checking recovery settings")
    end
    reconnectOption:OnChanged(resetMonitor)
    updateRecovery:OnChanged(resetMonitor)
    task.spawn(function()
        while alive and not Kamio.Unloaded do
            task.wait(3)
            if not alive or Kamio.Unloaded then break end
            if busy or travelling or serverId=="" then continue end
            local network,updates=reconnectOption.Value,updateRecovery.Value
            if not network and not updates then reconnectStatus:SetDesc("Off"); continue end
            local ok,msg=pcall(function() return guiService:GetErrorMessage() end)
            local codeOK,code=pcall(function() return guiService:GetErrorCode().Value end)
            local note=check(network,os.clock(),if ok then msg else "",if codeOK then code else nil,updates)
            if not ok and not codeOK then note="Disconnect detection unavailable on this client" end
            if updates and type(queue)~="function" then note..=" | Auto reload unsupported" end
            if alive and not Kamio.Unloaded then reconnectStatus:SetDesc(note) end
        end
    end)
    local function showHopStatus(text)
        setthreadidentity(8)
        if alive and not Kamio.Unloaded then hopStatus:SetDesc(text) end
    end
    local function chooseServer(rows)
        for _, server in ipairs(rows) do
            if type(server) == "table" and type(server.id) == "string" and server.id ~= ""
                and server.id ~= game.JobId and not visited[server.id] then
                local count, capacity = tonumber(server.playing), tonumber(server.maxPlayers)
                if count and capacity and count >= 0 and capacity > count then return server.id end
            end
        end
        return nil
    end
    local function fetchPage(cursor)
        local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
            .. "/servers/Public?sortOrder=Asc&excludeFullGames=true&limit=50"
        if cursor then url ..= "&cursor=" .. http:UrlEncode(cursor) end
        local sender = if type(request) == "function" then request else http_request
        local body
        if type(sender) == "function" then
            local response = sender({Url = url, Method = "GET"})
            local code = type(response) == "table" and tonumber(response.StatusCode or response.Status) or 0
            if code ~= 200 then
                error(if code == 429 then "Server list rate limited. Wait before retrying." else "Server list HTTP " .. code, 0)
            end
            body = response.Body
        else
            body = game:HttpGet(url)
        end
        local decoded = http:JSONDecode(body)
        assert(type(decoded) == "table" and type(decoded.data) == "table", "Invalid server list response")
        return decoded
    end
    local function findServer()
        local cursor = nil
        local cursors = {}
        for page = 1, 5 do
            if not alive or Kamio.Unloaded then return nil end
            showHopStatus("Searching public servers (page " .. page .. "/5)...")
            local result = fetchPage(cursor)
            local id = chooseServer(result.data)
            if id then return id end
            local nextCursor = result.nextPageCursor
            if type(nextCursor) ~= "string" or nextCursor == "" or cursors[nextCursor] then break end
            cursors[nextCursor] = true
            cursor = nextCursor
            task.wait(0.5)
        end
        return nil
    end
    local function startHop()
        if busy or not alive or Kamio.Unloaded then return end
        busy = true
        hopAttempt += 1
        local attempt = hopAttempt
        task.spawn(function()
            setthreadidentity(8)
            local ok, err = pcall(function()
                local id = findServer()
                if not alive or Kamio.Unloaded then return end
                if not id then showHopStatus("No other available server found. Try again later."); return end
                if configOK and saveManager then
                    local saved, saveError = saveManager:Save("__autosave")
                    assert(saved, "Could not save config: " .. tostring(saveError))
                end
                visited[id] = true
                destination = id
                showHopStatus("Teleport requested. Waiting for Roblox...")
                teleport:TeleportToPlaceInstance(game.PlaceId, id, player)
                task.delay(45, function()
                    if alive and not Kamio.Unloaded and attempt == hopAttempt and destination == id then
                        destination = nil
                        busy = false
                        showHopStatus("Teleport has not completed. If still in this server, press Server hop to retry.")
                    end
                end)
            end)
            if not ok then
                destination = nil
                showHopStatus("Hop failed: " .. tostring(err))
            end
            if not destination then busy = false end
        end)
    end
    table.insert(connections, teleport.TeleportInitFailed:Connect(function(who, result, _, placeId, options)
        if who ~= player or not destination or placeId ~= game.PlaceId then return end
        if options and options.ServerInstanceId ~= "" and options.ServerInstanceId ~= destination then return end
        destination = nil
        busy = false
        showHopStatus("Teleport failed: " .. tostring(result) .. ". Press Server hop to try another server.")
    end))
    settingsTab:AddButton({Title = "Server hop", Description = "Join another public server. Saves config first. Execute the loader again after joining.", Callback = startHop})
    table.insert(cleanupTasks, function() busy = false; destination = nil end)
end

control.OnInvoke = function(action, arg)
    setthreadidentity(8)
    if action == "status" then return status() end
    if action == "esp_status" then return espState end
    if action == "configure_expedition" and type(arg) == "table" then expedition.configure(arg); return true end
    if action == "configure_dungeon" and type(arg) == "table" then dungeonAutomation.configure(arg); return true end
    if action == "export_dungeon_history" then return dungeonAutomation.exportHistory() end
    if action == "configure_weather" and type(arg) == "table" then weatherTools.configure(arg); return true end
    if action == "configure_sealed" and type(arg) == "table" then
        if arg.enabled ~= nil then sealedOption:SetValue(arg.enabled == true) end
        if arg.smart ~= nil then smartSealedOption:SetValue(arg.smart == true) end
        if arg.border and table.find(borders, arg.border) then manualSealedBorder:SetValue(arg.border) end
        return true
    end
    if action == "enable_event" then eventOption:SetValue(arg == true); return true end
    if action == "enable_tournament" and type(arg)=="boolean" then
        Kamio.Options.CCAutoTournament:SetValue(arg)
        return Kamio.Options.CCAutoTournament.Value
    end
    if action == "tournament_enabled" then return Kamio.Options.CCAutoTournament.Value end
    if action == "enable_recovery" then
        antiAfkOption:SetValue(true)
        reconnectOption:SetValue(true)
        updateRecovery:SetValue(true)
        saveChangedConfig()
        return idleGuard.active()
    end
    if action == "hide_rewards" then hideRewardsOption:SetValue(arg == true); return true end
    if action == "hide_battle" then hideBattleOption:SetValue(arg == true); return true end
    if action == "configure_esp" and type(arg) == "table" then
        if arg.enabled ~= nil then giftEnabledOption:SetValue(arg.enabled == true) end
        if type(arg.types) == "table" then giftTypeOption:SetValue(arg.types) end
        if arg.pickup ~= nil then pickupOption:SetValue(arg.pickup == true) end
        return true
    end
    if action == "configure" and type(arg) == "table" then
        local opt = optionsByFolder[arg.folder]
        if not opt then return false end
        if arg.border and table.find(opt.dropdown.Values, arg.border) then opt.dropdown:SetValue(arg.border) end
        if arg.selected ~= nil and opt.toggle then opt.toggle:SetValue(arg.selected == true) end
        return true
    end
    if action == "enable" then
        master:SetValue(arg == true)
        return true
    end
    return false
end

table.insert(connections, packets.BossUIData.OnClientEvent:Connect(function(data)
    if alive and type(data) == "table" then
        setCooldown(data.folderName, data.bossCooldownRemaining)
    end
end))

-- BEGIN BOSS DUNGEON GATE
function bossTickets.snapshot()
    local ok,s=pcall(function() return packets.DungeonGetState:Fire() end)
    if not ok or type(s)~="table" or s.ok==false or s.ready~=true or s.enabled==nil then return nil end
    local r=s.run
    if r~=nil and type(r)~="table" then return nil end
    return {at=os.time(),stage=r and r.stage,node=r and r.current,
        phase=if not r then "idle" elseif r.concluded then "ended" elseif r.inFight then "fight"
            elseif r.pendingReward then "reward" elseif r.pendingHand or r.draft then "draft" else "map"}
end
function bossTickets.waiting()
    if dungeonAutomation.starting or os.clock()<(dungeonAutomation.settleUntil or 0) then return true end
    local r=dungeonAutomation.server and dungeonAutomation.server.run
    return dungeonAutomation.enabled and not dungeonAutomation.halted and r and r.inFight and not r.concluded
end
function bossTickets.busy(row,reason,seconds)
    if reason~="dungeon_busy" then return false end
    local now=os.clock()
    row.busyCount=math.min(4,(row.busyCount or 0)+1)
    local delay=math.max(tonumber(seconds) or 0,0.8*2^(row.busyCount-1))
    row.nextAt=now+delay
    bossTickets.retryAt=row.nextAt
    bossTickets.blocked=true
    local before=row.beforeStart or {}
    local audit={at=os.time(),boss=row.name or "Sealed",border=row.sentBorder or row.border,
        before=before,ticket=not not row.skipReserved,reason=reason,retry=delay}
    task.spawn(function()
        setthreadidentity(8)
        audit.after=bossTickets.snapshot()
        pcall(function()
            local http=game:GetService("HttpService")
            local path="CardChronicles/MultiBoss/"..player.UserId.."/boss-dungeon.json"
            local log=if isfile(path) then http:JSONDecode(readfile(path)) else {}
            table.insert(log,audit)
            while #log>30 do table.remove(log,1) end
            writefile(path,http:JSONEncode(log))
        end)
    end)
    return true
end
-- END BOSS DUNGEON GATE
-- BEGIN MINI RESULTS
table.insert(connections,packets.MiniBossUIData.OnClientEvent:Connect(function(data)
    if not alive or type(data)~="table" then return end
    for _,row in ipairs(rows) do
        if row.mini and row.name==(data.minibossCardName or data.cardName)
            and (not data.worldFolderName or data.worldFolderName==row.mini) then
            setCooldown(row.folder,data.cooldownRemaining)
            break
        end
    end
end))
table.insert(connections,packets.MiniBossFightResult.OnClientEvent:Connect(function(result)
    if not alive or type(result)~="table" or not pending or not pending.mini then return end
    local row=pending
    local name=result.minibossCardName or result.cardName
    if (name and name~=row.name) or (result.worldFolderName and result.worldFolderName~=row.mini)
        or (result.border and result.border~=row.sentBorder and not result.rejected) then return end
    if not result.rejected and (not name or type(result.won)~="boolean") then return end
    pending=nil
    row.starting=false
    lastFinished=os.clock()
    finishDelay=0.8
    local cd=tonumber(result.cooldownRemaining or result.remaining)
    if cd then setCooldown(row.folder,cd) end
    if result.rejected then
        row.note=tostring(result.reason or "Rejected")
        if bossTickets.busy(row,row.note,result.secondsLeft or result.retryAfter) then return end
        local locked=row.note=="progression" or row.note:find("border") or row.note:find("locked")
        row.nextAt=lastFinished+(if locked then 60 elseif cd and cd>0 then 1 else 6)
    else
        row.busyCount=0
        if result.won then wins+=1 else losses+=1 end
        row.note=if result.won then "Won" else "Lost"
        row.nextAt=lastFinished+2
        if not cd then row.cooldownKnown=false end
    end
    setMessage(row.name.." ["..row.sentBorder.."]: "..row.note)
end))
-- END MINI RESULTS
table.insert(connections, packets.BossFightResult.OnClientEvent:Connect(function(result)
    setthreadidentity(8)
    if not alive or type(result) ~= "table" then return end
    if pending and pending.mini then return end
    setCooldown(result.bossFolderName or (pending and pending.folder), result.bossCooldownRemaining)
    if not pending then return end
    if pending.sealed then return end
    if result.bossFolderName and result.bossFolderName ~= pending.folder then return end
    local row = pending
    pending = nil
    lastFinished = os.clock()
    finishDelay = if bossTickets.enabled then 0.6 else 4
    if result.bossCooldownRemaining then
        row.nextAt = os.clock() + math.max(0, tonumber(result.bossCooldownRemaining) or 0)
    end
    if result.rejected then
        row.note = tostring(result.reason or "rejected")
        if bossTickets.busy(row,row.note,result.secondsLeft or result.retryAfter) then
            finishDelay=0.6
            setMessage(row.name.." | Dungeon busy; retry without another ticket")
            return
        end
        row.nextAt = math.max(row.nextAt, os.clock() + 10)
    else
        bossTickets.blocked=false
        row.skipReserved,row.busyCount=nil,0
        if result.won then wins += 1 else losses += 1 end
        row.note = if result.won then "Won" else "Lost"
    end
    setMessage(row.name .. " [" .. row.border .. "]: " .. row.note)
end))


-- BEGIN SEALED SMART POLICY
local function sealedHistory()
    return {ceiling = 6, challengeLosses = {}, borderLosses = {}, challengeWon = {},
        probe = {}, lastHighest = 0}
end
local function sealedHighest(unlocks)
    local highest = 1
    for index, name in ipairs(borders) do if unlocks[name] == true then highest = index end end
    return highest
end
local function sealedChoose(history, unlocks, challengeCleared, smart, manualBorder)
    local highest = sealedHighest(unlocks)
    local previousHighest = tonumber(history.lastHighest) or 0
    history.lastHighest = math.max(previousHighest, highest)
    local index = if smart then math.min(highest, tonumber(history.ceiling) or 6)
        else math.min(table.find(borders, manualBorder) or 1, highest)
    index = math.max(1, index)
    local border = borders[index]
    local challenge = smart and index == highest and index < #borders
        and (history.challengeLosses[border] or 0) < 2
        and challengeCleared[border] ~= true and history.challengeWon[border] ~= true
    return {border = border, index = index, challenge = challenge == true}
end
local function sealedApplyOutcome(history, action, won)
    local border = action.border
    if action.challenge then
        if won then history.challengeWon[border] = true
        else history.challengeLosses[border] = (history.challengeLosses[border] or 0) + 1 end
    elseif won then
        history.probe[border] = nil
    else
        history.borderLosses[border] = (history.borderLosses[border] or 0) + 1
        if history.borderLosses[border] >= 2 and action.index > 1 then
            history.ceiling = math.min(tonumber(history.ceiling) or 6, action.index - 1)
        end
    end
end
local function sealedActionReady(action, farmUntil, challengeUntil, now)
    return now >= (if action.challenge then challengeUntil else farmUntil)
end
-- END SEALED SMART POLICY

local function sealedActiveHistory(baseId)
    local key = tostring(baseId)
    local history = sealed.histories[key]
    if type(history) ~= "table" then history = sealedHistory(); sealed.histories[key] = history end
    for _, field in ipairs({"challengeLosses", "borderLosses", "challengeWon", "probe"}) do
        if type(history[field]) ~= "table" then history[field] = {} end
    end
    return history
end
local sealedHistoryDirty = false
local function saveSealedHistory()
    if not sealedHistoryDirty or not configOK or not saveManager then return end
    local json = game:GetService("HttpService"):JSONEncode({version = 1, bosses = sealed.histories})
    writefile(saveManager.Folder .. "/sealed-smart-history.json", json)
    sealedHistoryDirty = false
end
if configOK and saveManager then
    local ok, data = pcall(function()
        local path = saveManager.Folder .. "/sealed-smart-history.json"
        if not isfile(path) then return nil end
        return game:GetService("HttpService"):JSONDecode(readfile(path))
    end)
    if ok and type(data) == "table" and type(data.bosses) == "table" then
        sealed.histories = data.bosses
    end
end
table.insert(cleanupTasks, saveSealedHistory)
local function applySealedData(data, fresh)
    if type(data) ~= "table" or tonumber(data.baseCardId) == nil then return end
    local baseId = tonumber(data.baseCardId)
    local changed = not sealed.data or sealed.data.baseCardId ~= baseId
    if changed then
        sealed.cooldownUntil, sealed.challengeCooldownUntil, sealed.nextAt = 0, 0, 0
        sealed.nativeCleared = false
    end
    local incoming = if type(data.progress) == "table" then data.progress else {}
    local progress = {
        clears = type(incoming.clears) == "table" and table.clone(incoming.clears) or {},
        challengeCleared = type(incoming.challengeCleared) == "table" and table.clone(incoming.challengeCleared) or {},
        highestBorder = incoming.highestBorder or "Base", clearsRequired = tonumber(incoming.clearsRequired) or 10
    }
    local unlocks = type(data.borderUnlocks) == "table" and table.clone(data.borderUnlocks) or {Base = true}
    if not changed then
        local previous = sealed.data.progress
        for _, border in ipairs(borders) do
            progress.clears[border] = math.max(tonumber(progress.clears[border]) or 0,
                tonumber((previous.clears or {})[border]) or 0)
            progress.challengeCleared[border] = progress.challengeCleared[border] == true
                or (previous.challengeCleared or {})[border] == true
            unlocks[border] = unlocks[border] == true or sealed.data.borderUnlocks[border] == true
        end
    end
    progress.highestBorder = borders[sealedHighest(unlocks)]
    sealed.data = {
        baseCardId = baseId, displayName = data.displayName or sealedConfig.displayNameForBaseId(baseId),
        borderUnlocks = unlocks, progress = progress
    }
    if fresh or (type(data.progress) == "table" and type(data.progress.highestBorder) == "string") then
        sealed.needsSync = false
    end
    local history = sealedActiveHistory(baseId)
    -- A first valid server snapshot establishes the starting tier without inventing progression.
    if (history.lastHighest or 0) == 0 then history.lastHighest = sealedHighest(sealed.data.borderUnlocks) end
    history.snapshot = sealed.data
    sealedHistoryDirty = true
    if fresh and tonumber(data.cooldownRemaining) then
        sealed.cooldownUntil = os.clock() + math.max(0, tonumber(data.cooldownRemaining) or 0)
    end
end
local function readNativeSealedData()
    local inspectUpvalues = getupvalues
    if type(inspectUpvalues) ~= "function" then return end
    local signal = packets.UnsealedTrialUIData.OnClientEvent
    local node = signal.Next
    local expected = sealedConfig.pickBaseCardIdForHour(sealedConfig.globalHourId())
    for _ = 1, 64 do
        if not node or node == signal then break end
        if type(node.Function) == "function" then
            local ok, values = pcall(inspectUpvalues, node.Function)
            if ok then
                for _, value in pairs(values) do
                    if type(value) == "table" and value.baseCardId == expected
                        and type(value.borderUnlocks) == "table" and type(value.progress) == "table" then
                        applySealedData(value, false)
                        return
                    end
                end
            end
        end
        node = node.Next
    end
end
table.insert(connections, packets.UnsealedTrialUIData.OnClientEvent:Connect(function(data)
    if alive then applySealedData(data, true) end
end))
pcall(readNativeSealedData)
local function renderSealedStatus()
    if not sealedSummary then return end
    local text = sealed.note
    if sealed.data then
        local data = sealed.data
        local history = sealedActiveHistory(data.baseCardId)
        local progress = data.progress or {}
        local action = sealedChoose(history, data.borderUnlocks, progress.challengeCleared or {},
            sealed.smart, sealed.manualBorder)
        local border = action.border
        sealed.mode = if action.challenge then "Challenge" else "Manual farm"
        text = data.displayName .. " | " .. border .. " | "
            .. (if sealed.smart then "Smart: " .. sealed.mode else "Manual farm") .. "\n" .. sealed.note
        text ..= string.format("\nClears: %d/10 | Challenge losses: %d/2 | Border losses: %d/2",
            (progress.clears or {})[border] or 0, history.challengeLosses[border] or 0,
            history.borderLosses[border] or 0)
        text ..= "\nSmart farm limit: " .. borders[math.clamp(history.ceiling or 6, 1, 6)]
        if sealed.cooldownUntil > os.clock() then
            text ..= "\nFarm cooldown: " .. formatTime(sealed.cooldownUntil - os.clock())
        end
        if action.challenge then
            text ..= if sealed.challengeCooldownUntil > os.clock() then
                "\nServer Challenge cooldown: " .. formatTime(sealed.challengeCooldownUntil - os.clock())
                else "\nChallenge ready: farm cooldown does not apply"
        end
    end
    if sealedSummary.LastSummary ~= text then
        sealedSummary.LastSummary = text
        sealedSummary:SetDesc(text)
    end
end
local function trySealed()
    sealed.ticketId=nil
    if not sealed.selected then return false end
    if os.clock() < sealed.nextAt then return false end
    local activeId = sealedConfig.pickBaseCardIdForHour(sealedConfig.globalHourId())
    if not sealed.data or sealed.data.baseCardId ~= activeId then
        pcall(readNativeSealedData)
        if not sealed.data or sealed.data.baseCardId ~= activeId then
            local history = sealedActiveHistory(activeId)
            if type(history.snapshot) == "table" then applySealedData(history.snapshot, false)
            else
                applySealedData({baseCardId = activeId, borderUnlocks = {Base = true},
                    progress = {clears = {}, challengeCleared = {}}}, false)
                sealed.needsSync = true
            end
        end
    end
    local data = sealed.data
    local history = sealedActiveHistory(data.baseCardId)
    local action = sealedChoose(history, data.borderUnlocks, data.progress.challengeCleared or {},
        sealed.smart, sealed.manualBorder)
    if sealed.needsSync then action.challenge = false end
    if not sealedActionReady(action, sealed.cooldownUntil, sealed.challengeCooldownUntil, os.clock()) then
        if not action.challenge and not sealed.needsSync then sealed.ticketId=data.baseCardId end
        sealed.note = if action.challenge then "Server Challenge cooldown" else "Farm cooldown (Challenge limit reached or already cleared)"
        return false
    end
    if bossTickets.waiting() then return true end
    bossTickets.lock=true
    sealed.sentBorder=action.border
    if not sealed.nativeCleared then
        if packets.UnsealedAutoSelectionClear then packets.UnsealedAutoSelectionClear:Fire() end
        sealed.nativeCleared = true
    end
    local fight = {sealed = true, folder = "SealedTrial", name = data.displayName,
        baseCardId = data.baseCardId, border = action.border, challenge = action.challenge,
        index = action.index, smart = sealed.smart, startedAt = os.clock(),
        clearsAtStart = tonumber((data.progress.clears or {})[action.border]) or 0}
    pending = fight
    fight.starting=true
    lastAttempt = os.clock()
    sealed.note = "Starting " .. action.border .. (if action.challenge then " Challenge" else " farm")
    setMessage("Sealed: " .. data.displayName .. " - " .. sealed.note)
    local ok, response = pcall(function()
        return packets.UnsealedTrialFightAttempt:Fire(action.border, action.challenge)
    end)
    fight.starting=false
    if not alive then return true end
    if pending ~= fight then return true end
    if ok and type(response) == "table" and response.ok == true then
        sealed.note = "In battle: " .. action.border .. (if action.challenge then " Challenge" else "")
        return true
    end
    pending = nil
    local reason = if ok and type(response) == "table" then tostring(response.reason or "rejected") else tostring(response)
    sealed.note = reason
    if bossTickets.busy(sealed,reason,ok and type(response)=="table" and response.secondsLeft) then return true end
    sealed.nextAt = os.clock() + 5
    if reason == "cooldown" then
        local untilTime = os.clock() + math.max(1, tonumber(response.secondsLeft) or 5)
        if action.challenge then sealed.challengeCooldownUntil = untilTime else sealed.cooldownUntil = untilTime end
    elseif reason == "whitebeard" or reason == "locked" then
        sealed.nextAt = os.clock() + 30
    end
    pcall(readNativeSealedData)
    return false
end
local function recordConfirmedSealedWin(fight, history)
    local data = if sealed.data and sealed.data.baseCardId == fight.baseCardId then sealed.data else history.snapshot
    if not data then return end
    local progress = data.progress
    progress.clears[fight.border] = math.max(tonumber(progress.clears[fight.border]) or 0, fight.clearsAtStart + 1)
    if fight.challenge then progress.challengeCleared[fight.border] = true end
    if progress.challengeCleared[fight.border] == true
        or progress.clears[fight.border] >= (tonumber(progress.clearsRequired) or 10) then
        data.borderUnlocks[borders[math.min(#borders, fight.index + 1)]] = true
    end
    progress.highestBorder = borders[sealedHighest(data.borderUnlocks)]
    history.snapshot = data
end
table.insert(connections, packets.UnsealedTrialFightResult.OnClientEvent:Connect(function(result)
    setthreadidentity(8)
    if not alive or type(result) ~= "table" or not pending or not pending.sealed then return end
    local fight = pending
    if result.baseCardId and tonumber(result.baseCardId) ~= fight.baseCardId then return end
    if result.border and result.border ~= fight.border then return end
    pending = nil
    lastFinished, finishDelay = os.clock(), 0.8
    if type(result.won) ~= "boolean" or result.rejected == true then
        sealed.note = tostring(result.reason or "Fight rejected")
        if bossTickets.busy(sealed,sealed.note,result.secondsLeft or result.retryAfter) then return end
        sealed.nextAt = os.clock() + 5
        return
    end
    bossTickets.blocked=false
    sealed.busyCount=0
    if sealed.skipReserved==fight.baseCardId and not fight.challenge then sealed.skipReserved=nil end
    local history = sealedActiveHistory(fight.baseCardId)
    if result.won then recordConfirmedSealedWin(fight, history) end
    if fight.smart then sealedApplyOutcome(history, fight, result.won) end
    sealedHistoryDirty = true
    if result.won then wins += 1 else losses += 1 end
    sealed.note = (if result.won then "Won " else "Lost ") .. fight.border
        .. (if fight.challenge then " Challenge" else "")
    if not result.won and fight.smart then
        if fight.challenge and (history.challengeLosses[fight.border] or 0) >= 2 then
            sealed.note ..= " - Challenge skipped; farming this border"
        elseif not fight.challenge and (history.borderLosses[fight.border] or 0) >= 2 then
            sealed.note ..= " - falling back to " .. borders[math.max(1, fight.index - 1)]
        end
    end
    local cooldown = tonumber(result.cooldownRemaining or result.trialCooldownRemaining)
    if cooldown then sealed.cooldownUntil = os.clock() + math.max(0, cooldown) end
    sealed.nextAt = os.clock() + 0.8
    setMessage("Sealed: " .. sealed.note)
    task.defer(function() if alive then pcall(readNativeSealedData) end end)
end))
sealed.resetHistory = function()
    sealed.histories = {}
    sealedHistoryDirty = true
    sealed.nextAt = 0
    sealed.note = "Smart history reset"
    if sealed.data then
        sealedActiveHistory(sealed.data.baseCardId).lastHighest = sealedHighest(sealed.data.borderUnlocks)
    end
end
task.spawn(function()
    while alive and not Kamio.Unloaded do
        setthreadidentity(8)
        local ok, err = pcall(renderSealedStatus)
        if not ok then warn("[CC Sealed UI] " .. tostring(err)) end
        local saved, saveError = pcall(saveSealedHistory)
        if not saved then warn("[CC Sealed history] " .. tostring(saveError)) end
        task.wait(1)
    end
end)

local function tryBossTicket()
    if not bossTickets.enabled or not enabled or pending or os.clock() < bossTickets.nextAt then return nil end
    local ticketId=sealed.ticketId
    if ticketId and sealed.skipReserved==ticketId then ticketId=nil end
    local hasSelected = ticketId~=nil
    for _, row in ipairs(rows) do
        if row.selected and not row.elf and not row.mini and not row.skipReserved then hasSelected = true; break end
    end
    if not hasSelected then return nil end
    bossTickets.nextAt = os.clock() + 10
    local ok, data = pcall(function() return packets.CooldownSkipGetOptions:Fire() end)
    if not ok or type(data) ~= "table" or data.ok ~= true then
        bossTickets.note = "Could not read tickets; retry in 10 seconds"
        renderBossTickets()
        return nil
    end
    bossTickets.remaining = tonumber(data.tickets) or 0
    if bossTickets.remaining < 1 then
        bossTickets.note = "No cooldown tickets"
        bossTickets.nextAt = os.clock() + 30
        renderBossTickets()
        return nil
    end
    -- The server's options are authoritative; local cooldown estimates alone never spend a ticket.
    local function eligible(id)
        if not sealed.selected or not id or sealed.needsSync or not sealed.data or sealed.data.baseCardId~=id
            or sealedConfig.pickBaseCardIdForHour(sealedConfig.globalHourId())~=id
            or os.clock()<sealed.nextAt or os.clock()>=sealed.cooldownUntil then return false end
        local d=sealed.data
        return not sealedChoose(sealedActiveHistory(id),d.borderUnlocks,d.progress.challengeCleared or {},
            sealed.smart,sealed.manualBorder).challenge
    end
    local options=if type(data.options)=="table" then data.options else {}
    local function redeem(option,row)
        if not alive or Kamio.Unloaded or not enabled or not bossTickets.enabled or pending
            or event.evoStarting or event.namesStarting or (event.pending and event.pending.starting)
            or not notifications.CanStartFight() then return nil end
        -- Reserve only the start window. Dungeon drafting and an accepted boss fight can overlap.
        bossTickets.lock=true
        bossTickets.nextAt=os.clock()+(if bossTickets.blocked then 3 else 1)
        local snapshot=bossTickets.snapshot()
        if snapshot and (snapshot.phase=="idle" or snapshot.phase=="ended") then bossTickets.blocked=false end
        if not snapshot or snapshot.phase=="fight" or bossTickets.blocked or bossTickets.waiting() then
            bossTickets.note=if snapshot then "Waiting for Dungeon; ticket held" else "Dungeon state unknown; ticket held"
            renderBossTickets()
            return nil
        end
        if not enabled or not alive or Kamio.Unloaded or not bossTickets.enabled or pending or event.evoStarting
            or event.namesStarting or (event.pending and event.pending.starting) or not notifications.CanStartFight() then return nil end
        for _,other in ipairs(rows) do if storyReady(other,os.clock()) then return nil end end
        if row then
            if not row.selected or row.skipReserved then return nil end
        elseif not eligible(ticketId) then return nil end
        local target=row or sealed
        target.beforeStart=snapshot
        target.skipReserved=if row then true else ticketId
        bossTickets.nextAt=os.clock()+30
        local redeemed,result=pcall(function()
            return packets.CooldownSkipRedeem:Fire({kind=option.kind,key=option.key})
        end)
        if not redeemed or type(result)~="table" or result.ok~=true then
            if redeemed and type(result)=="table" and result.ok==false then target.skipReserved=nil end
            bossTickets.note="Ticket not confirmed; waiting for server cooldown"
            renderBossTickets()
            return nil
        end
        bossTickets.nextAt=os.clock()+0.6
        bossTickets.used+=1
        bossTickets.remaining=tonumber(result.tickets) or math.max(0,bossTickets.remaining-1)
        bossTickets.note="Used ticket: "..(if row then row.name else "Sealed farm")
        renderBossTickets()
        if row then
            setCooldown(row.folder,0)
            row.nextAt=0
            if alive and not Kamio.Unloaded and enabled and bossTickets.enabled and row.selected then return row end
        elseif sealed.data and sealed.data.baseCardId==ticketId then
            sealed.cooldownUntil=0
            sealed.ticketId=nil
            if enabled and alive and not Kamio.Unloaded and not pending and not event.evoStarting
                and not event.namesStarting and not (event.pending and event.pending.starting)
                and notifications.CanStartFight() then trySealed() end
        end
        return nil
    end
    if eligible(ticketId) then
        for _,option in ipairs(options) do
            local kind=string.lower(tostring(option.kind))
            local key=string.lower(tostring(option.key)):gsub("[^%w]","")
            local trial=kind=="sealed" or kind=="unsealed" or kind=="sealedtrial" or kind=="unsealedtrial"
                or (kind=="boss" and (key=="sealedtrial" or key=="unsealedtrial" or key=="sealed" or key=="sealedboss"))
            if trial and option.key and (tonumber(option.remaining) or 0)>0
                and (not option.baseCardId or tostring(option.baseCardId)==tostring(ticketId))
                and not key:find("challenge",1,true) then return redeem(option,nil) end
        end
    end
    for offset=1,#rows do
        local row=rows[(cursor+offset-1)%#rows+1]
        if row.selected and not row.elf and not row.mini and not row.skipReserved and (os.clock()>=row.nextAt
            or (row.cooldownKnown and row.cooldownUntil>os.clock() and row.nextAt<=row.cooldownUntil+1)) then
            for _,option in ipairs(options) do
                if option.kind=="boss" and option.key==row.folder and (tonumber(option.remaining) or 0)>0 then
                    return redeem(option,row)
                end
            end
        end
    end
    bossTickets.nextAt=os.clock()+2
    bossTickets.note = "Waiting for an eligible selected boss cooldown"
    renderBossTickets()
    return nil
end

task.spawn(function()
    while alive and not Kamio.Unloaded do
        if giftPickup.enabled then
            setthreadidentity(8)
            local ok,err=pcall(giftPickup.tick)
            if not alive or Kamio.Unloaded then break end
            if not ok then
                pickupOption:SetValue(false)
                giftPickup.note="Paused: "..tostring(err)
                warn("[CC Gift pickup] "..tostring(err))
            end
            if pickupSummary.LastSummary~=giftPickup.note then
                pickupSummary.LastSummary=giftPickup.note
                pickupSummary:SetDesc(giftPickup.note)
            end
        end
        task.wait(if giftPickup.busy then 0.1 else 0.5)
    end
end)

-- The factory worker never owns the world/Sealed battle handle or cooldown clock.
task.spawn(function()
    while alive and not Kamio.Unloaded do
        if event.enabled and not event.evoStarting and not event.namesStarting and (not giftPickup.busy or event.pending) then
            setthreadidentity(8)
            local ok,err=pcall(event.tick)
            if not ok and alive and not Kamio.Unloaded then
                eventOption:SetValue(false)
                event.note="Paused: "..tostring(err)
                warn("[CC Event Boss] "..tostring(err))
            end
        end
        task.wait(event.nextDelay())
    end
end)

local function tickRotation()
    setthreadidentity(8)
    if not enabled then return end
    if pending then
        if pending.mini and os.clock()-pending.startedAt>20 and not fightRenderer.HasFight(1) and not fightRenderer.HasFight(2) then
            pending.note="No Mini Boss result; retry later"
            pending.nextAt=os.clock()+10
            pending.starting=false
            pending=nil
            return
        end
        if os.clock() - pending.startedAt > 180 then
            if fightRenderer.HasFight(1) or fightRenderer.HasFight(2) then
                master:SetValue(false)
                setMessage("Paused: battle still active after 180 seconds. Check or resume the battle, then enable Auto Boss again.")
            else
                -- Missing result callbacks must not leave a permanent pending lock.
                -- No win/loss is inferred; the next attempt remains server-validated.
                local stale = pending
                pending = nil
                stale.note = "Result missing; retrying after battle closed"
                stale.nextAt = os.clock() + 5
                if stale.sealed then
                    sealed.note = stale.note
                    sealed.nextAt = stale.nextAt
                    pcall(readNativeSealedData)
                end
                lastFinished = os.clock()
                setMessage(stale.note)
            end
        end
        return
    end
    if os.clock() - lastFinished < finishDelay then return end
    if event.evoStarting or event.namesStarting or (event.pending and event.pending.starting) then return end
    if not notifications.CanStartFight() then return end
    if rewards.IsOpen and rewards.IsOpen() then
        rewards.Close()
        return
    end
    if bossTickets.waiting() or os.clock()<(bossTickets.retryAt or 0) then
        event.evoFreeUntil=os.clock()+0.4
        setMessage("Waiting for Dungeon combat to finish")
        return
    end
    event.evoFreeUntil=nil
    if trySealed() then return end
    event.evoFreeUntil=os.clock()+0.4
    local candidate
    for _ = 1, #rows do
        cursor = cursor % #rows + 1
        local row = rows[cursor]
        if storyReady(row,os.clock()) then
            candidate = row
            break
        end
    end
    if os.clock()-lastAttempt < (if bossTickets.enabled then 0.6 else 2) then return end
    if not candidate then candidate = tryBossTicket() end
    if pending or bossTickets.waiting() then return end
    if event.evoStarting or event.namesStarting or (event.pending and event.pending.starting) then return end
    if not candidate or not candidate.selected or not enabled or not alive or Kamio.Unloaded or not notifications.CanStartFight() then return end
    local row = candidate
    bossTickets.lock=true
    if not row.skipReserved or (row.busyCount or 0)>0 or not row.beforeStart then
        local r=dungeonAutomation.server and dungeonAutomation.server.run
        row.beforeStart={at=os.time(),stage=r and r.stage,node=r and r.current,phase=if r and r.inFight then "fight" else "cached"}
    end
    pending = row
    row.starting=true
    row.startedAt = os.clock()
    lastAttempt = os.clock()
    setMessage("Starting " .. row.name .. " [" .. row.border .. "]")
    if row.mini then
        row.sentBorder=row.border
        local sent=pcall(function()
            packets.MiniBossFightRequest:Fire(row.mini,row.name,row.sentBorder)
        end)
        if pending~=row then return end
        if not sent then
            pending=nil
            row.starting=false
            row.note="Request failed"
            row.nextAt=os.clock()+8
            return
        end
        row.note="Awaiting Mini Boss result"
        local started=row.startedAt
        task.delay(4,function()
            if pending==row and row.startedAt==started then row.starting=false end
        end)
        return
    end
    local ok, response = pcall(function()
        return packets.BossFightAttempt:Fire(row.folder, row.border)
    end)
    row.starting=false
    if not alive or pending~=row then return end
    if ok and type(response) == "table" and response.ok == true then
        row.note = "In battle"
        return
    end
    if pending == row then pending = nil end
    local reason = if ok and type(response) == "table" then tostring(response.reason or "unknown") else tostring(response)
    row.note = reason
    if bossTickets.busy(row,reason,ok and type(response)=="table" and (response.secondsLeft or response.retryAfter)) then
        setMessage(row.name.." | Dungeon busy; retry without another ticket")
        return
    end
    local delaySeconds = 15
    if reason == "cooldown" then
        setCooldown(row.folder, response.secondsLeft)
        delaySeconds = math.max(2, tonumber(response.secondsLeft) or 10) + 1
    elseif reason == "fight_limit" or reason == "guard_failed" or reason == "throttled" then
        delaySeconds = 5
    elseif reason == "progression" or reason:lower():find("lock") or reason:lower():find("border") then
        delaySeconds = 60
    end
    row.nextAt = os.clock() + delaySeconds
    setMessage(row.name .. " [" .. row.border .. "]: " .. reason)
end

task.spawn(function()
    while alive and not Kamio.Unloaded do
        local ok, err = pcall(tickRotation)
        bossTickets.lock=false
        if not ok then
            master:SetValue(false)
            setMessage("Stopped due to an error: " .. tostring(err))
            warn("[CC Multi Boss] " .. tostring(err))
        end
        task.wait(0.2)
    end
    stop()
end)
task.spawn(function()
    while alive and not Kamio.Unloaded do
        local ok, err = pcall(renderStatus)
        if not ok then
            warn("[CC Multi Boss UI] " .. tostring(err))
            break
        end
        task.wait(0.5)
    end
end)
task.spawn(function()
    while alive and not Kamio.Unloaded do
        local ok, err = pcall(renderGiftESP)
        if not ok then
            clearGiftMarks()
            warn("[CC Gift ESP] " .. tostring(err))
            break
        end
        task.wait(0.15)
    end
end)
Kamio:Notify({Title = "Card Chronicles", Content = "Loaded v" .. SCRIPT_VERSION .. ". Tap CC to toggle the menu. Drag to move it. Keyboard: Right Ctrl.", Duration = 6})
end)
complete=true
if infiniteTools.audit then infiniteTools.audit("startup complete") end
if not initialized and not Kamio.Unloaded then
    local message="Setup failed at "..phase..": "..tostring(startupError):sub(1,220)
    startupReport(message)
    window:Dialog({Title="Setup error",Content=message,Buttons={{Title="Close"}}})
end

