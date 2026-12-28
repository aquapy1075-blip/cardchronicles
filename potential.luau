-- Decisions use a fresh snapshot for every action. Never toggle a locked stat.
local P = {}
local stats = {"DMG", "HP", "DEF", "LUCK", "BD"}
local function check(ok, msg)
    if not ok then error(msg, 0) end
end

function P.plan(snapshot, goals, config)
    local grades = config.VARIANTS
    local needed, lock, selected = {}, nil, 0
    local count = tonumber(snapshot.eliminations)
    check(count and count >= 0, "Missing elimination count")
    for _, key in ipairs(stats) do
        local row = snapshot.stats and snapshot.stats[key]
        local rank = row and table.find(grades, row.grade)
        check(rank, "Unknown grade for " .. key)
        local goal = goals[key]
        if goal and goal ~= "Off" then
            selected += 1
            local target = table.find(grades, goal)
            check(target, "Unknown target for " .. key)
            if rank < target then
                check(not row.locked, key .. " is locked below target. Unlock it manually.")
                table.insert(needed, key)
            elseif not row.locked and not lock then
                lock = key
            end
        end
    end
    check(selected > 0, "Choose at least one target grade.")
    if #needed == 0 then return "done" end
    if count < math.max(2500, tonumber(config.CULTIVATION_MAX_ELIMINATIONS) or 2500) then return "farm" end
    if #needed == 1 then return "PotentialRerollOne", needed[1] end
    if lock then return "PotentialToggleLock", lock end
    return "PotentialRerollAll"
end

function P.slot(layout, card)
    local index = layout and tonumber(layout.activeTeamIndex) or 1
    local teams = layout and layout.teams
    local team = teams and (teams[index] or teams[tostring(index)])
    check(team and type(team.attack) == "table", "Waiting for team data. Refresh cards and try again.")
    for i = 1, 5 do
        local c = team.attack[i] or team.attack[tostring(i)]
        if type(c) == "table" and (c.border or "Base") == card.border
            and (if c.id then tonumber(c.id) == tonumber(card.id) else c.name == card.name) then
            return i, index
        end
    end
    return 0, index
end

function P.init(ctx)
    local tab, state, cfg, packets = ctx.tab, ctx.state, ctx.config, ctx.packets
    local cards, labels, goals = {}, {}, {}
    local function refresh()
        local nextCards, names = {}, {}
        local excluded = {devCards = true, summons = true, TutorialStarters = true, CodeRewards = true}
        for _, row in ipairs(ctx.rows()) do
            if not tonumber(row.id) then continue end
            local def, group = ctx.find(tonumber(row.id))
            if def and def.type == "Attack" and not excluded[group] and not (def.isSummon or def.isCustom or def.isDev
                or def.devOnly or def.isDeveloperOnly or def.isDeveloperCard or def.isSupport) then
                local border = row.border or "Base"
                local label = def.name .. " [" .. border .. "]"
                if not nextCards[label] then table.insert(names, label) end
                nextCards[label] = {id = tostring(row.id), name = row.name or def.name, border = border}
            end
        end
        table.sort(names)
        cards, labels = nextCards, names
    end
    refresh()
    local picker = tab:AddDropdown("CCPotentialCard", {Title = "Attack card", Values = labels, AllowNull = true})
    tab:AddButton({Title = "Refresh cards", Callback = function()
        if state.enabled then return end
        refresh()
        picker:SetValues(labels)
    end})
    local grades = {"Off"}
    local purple = "Purple (above S+)"
    local function display(grade) return if grade == "誤" then purple else grade end
    for i = #cfg.VARIANTS, 1, -1 do table.insert(grades, display(cfg.VARIANTS[i])) end
    for _, key in ipairs(stats) do
        goals[key] = tab:AddDropdown("CCPotentialGoal" .. key, {Title = key .. " minimum", Values = grades, Default = 1})
    end
    local cap = tab:AddInput("CCPotentialLimit", {Title = "Roll limit per start (0 = unlimited)", Default = "0", Numeric = true, Finished = true})
    tab:AddParagraph({Title = "Tower of Beginnings", Content = "Moves the card to attack slot 1. Rolls only at 2,500 eliminations. Off skips the target, but Reroll All changes every unlocked stat, including S+ or higher. Uses existing items only."})
    local toggle = tab:AddToggle("CCAutoPotential", {Title = "Auto Potential", Default = false})
    local info = tab:AddParagraph({Title = "Potential status", Content = "Off"})
    local revision, session = 0, nil
    local function show(text)
        info:SetDesc(text .. (session and session.summary or ""))
    end
    local function stop(text)
        toggle:SetValue(false)
        show(text)
    end
    local function settingsChanged()
        if state.enabled then stop("Settings changed. Start again to apply.") end
    end
    picker:OnChanged(settingsChanged)
    cap:OnChanged(settingsChanged)
    for _, item in pairs(goals) do item:OnChanged(settingsChanged) end
    toggle:OnChanged(function(on)
        revision += 1
        state.enabled = on == true
        if not state.enabled then show("Off"); return end
        local target = cards[picker.Value]
        if not target then stop("Select an owned attack card."); return end
        local limit = tonumber(cap.Value)
        if not limit or limit < 0 or limit % 1 ~= 0 then stop("Enter a whole roll limit."); return end
        session = {card = target, goals = {}, locks = {}, rolls = 0, limit = limit, summary = ""}
        for key, option in pairs(goals) do
            session.goals[key] = if option.Value == purple then "誤" else option.Value
        end
        show("Checking " .. target.name)
    end)
    local function valid(token)
        return ctx.alive() and state.enabled and revision == token
    end
    local function tick(token)
        local run = session
        local card = run.card
        if ctx.busy() then show("Waiting for combat or Auto Dungeon"); return end
        local snap = packets.PotentialStateRequest:Fire(card.id)
        if not valid(token) then return end
        check(type(snap) == "table" and snap.ok == true, type(snap) == "table" and snap.reason or "Potential unavailable")
        check(snap.cardId == nil or tostring(snap.cardId) == card.id, "Wrong card response")
        check(not snap.pending and not snap.pendingConfirmation, "Finish the pending roll in game first.")
        local action, key = P.plan(snap, run.goals, cfg)
        local summary = {}
        for _, stat in ipairs(stats) do
            local v = snap.stats[stat]
            check(not run.locks[stat] or v.locked == true, "Lock changed for " .. stat .. ". Check Potential.")
            if v.locked then run.locks[stat] = true end
            table.insert(summary, stat .. " " .. (if v.grade == "誤" then "Purple" else v.grade) .. (if v.locked then " [L]" else ""))
        end
        run.summary = "\n" .. card.name .. " | " .. snap.eliminations .. "/2500 | Rolls: " .. run.rolls
            .. "\n" .. table.concat(summary, "  ")
        if action == "done" then stop("All targets reached"); return end
        if run.limit > 0 and run.rolls >= run.limit then stop("Roll limit reached"); return end
        if ctx.busy() or not valid(token) then return end
        if action == "farm" then
            local slot, team = P.slot(ctx.layout(), card)
            if run.team then check(team == run.team, "Active team changed") end
            run.team = team
            if slot ~= 1 then
                check(not run.equipping or os.clock() - run.equipping < 10, "Slot 1 equip not confirmed")
                if run.equipping then show("Waiting for slot 1"); return end
                run.equipping = os.clock()
                show("Equipping slot 1")
                if slot > 1 then
                    packets.HotbarUnequipSlot:Fire("SwapAttack" .. slot, 1)
                else
                    packets.HotbarEquip:Fire(card.name, card.border, "Attack", 1)
                end
                return
            end
            run.equipping = nil
            if run.lastCount and tonumber(snap.eliminations) <= run.lastCount then
                if os.clock() - run.lastFight < 6 then show("Waiting for Tower result"); return end
                run.stalled = (run.stalled or 0) + 1
                check(run.stalled < 3, "No elimination progress. Check the team or Tower.")
            else
                run.stalled = 0
            end
            local tower = packets.TowerStateRequest:Fire("Base")
            if not valid(token) or ctx.busy() then return end
            check(type(tower) == "table" and tower.ok ~= false, "Tower unavailable")
            check(not tower.autoEnabled, "Turn off the game's Auto Tower first.")
            local current, active = P.slot(ctx.layout(), card)
            check(current == 1 and active == run.team, "Slot 1 changed")
            ctx.cancelWalk()
            local result = packets.TowerFightAttempt:Fire(1, "Base")
            if not valid(token) then return end
            check(type(result) == "table" and result.ok == true, type(result) == "table" and result.err or "Tower start unconfirmed")
            run.lastFight, run.lastCount = os.clock(), tonumber(snap.eliminations)
            show("Farming Tower of Beginnings")
            return
        end
        run.lastCount = nil
        local lock = action == "PotentialToggleLock"
        show(if lock then "Locking " .. key elseif key then "Reroll One: " .. key else "Reroll All")
        local result = if key then packets[action]:Fire(card.id, key) else packets[action]:Fire(card.id)
        if not valid(token) then return end
        check(type(result) == "table" and result.ok == true, type(result) == "table" and result.reason or "Action unconfirmed")
        local after = result.snapshot
        check(type(after) == "table" and type(after.stats) == "table"
            and (after.cardId == nil or tostring(after.cardId) == card.id), "Check the new stats in game")
        if lock then
            check(after.stats[key] and after.stats[key].locked == true, "Lock not confirmed")
            run.locks[key] = true
        else
            check(result.committed == true, "Roll not confirmed. Check Potential in game.")
            run.rolls += 1
            packets.InventoryRequest:Fire()
        end
    end
    return function()
        if state.enabled then
            local token = revision
            local ok, err = pcall(tick, token)
            if not ok and valid(token) then stop("Stopped: " .. tostring(err)) end
        end
    end
end
return P
