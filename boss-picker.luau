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
