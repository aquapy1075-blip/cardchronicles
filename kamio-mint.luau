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
        local group=({[1]="AUTOMATION",[5]="MONITOR",[7]="ACTIVITIES",[10]="SYSTEM"})[index]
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
