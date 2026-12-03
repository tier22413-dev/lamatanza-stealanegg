--!nonstrict
-- 05_ui.lua - LA MATANZA GameSense/Skeet UI for Steal An Egg
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local function createUi(Compat, State, Game, Actions)
    local UIS = Compat.service("UserInputService")
    local Workspace = Compat.service("Workspace")
    local cfg = State.cfg

    local prev = Compat.findExistingGui("LaMatanza_SAE_UI")
    if prev then pcall(function() prev:Destroy() end) end
    local prevPill = Compat.findExistingGui("LaMatanza_SAE_Pill")
    if prevPill then pcall(function() prevPill:Destroy() end) end

    local LIME = Color3.fromRGB(123, 194, 21)
    local BG_MAIN = Color3.fromRGB(20, 20, 20)
    local BG_PANEL = Color3.fromRGB(15, 15, 15)
    local BG_ITEM = Color3.fromRGB(28, 28, 28)
    local BORDER = Color3.fromRGB(48, 48, 48)
    local TXT = Color3.fromRGB(235, 235, 235)
    local TXT_DIM = Color3.fromRGB(155, 155, 155)

    local gui = Instance.new("ScreenGui")
    gui.Name = "LaMatanza_SAE_UI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100000

    local cam = Workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local winW = math.clamp(vp.X - 40, 340, 600)
    local winH = math.clamp(vp.Y - 80, 320, 440)

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.fromOffset(winW, winH)
    main.Position = UDim2.fromOffset(math.floor((vp.X - winW) * 0.5), math.floor((vp.Y - winH) * 0.5))
    main.BackgroundColor3 = BG_MAIN
    main.BorderSizePixel = 1
    main.BorderColor3 = BORDER
    main.Parent = gui

    -- Rainbow Skeet top bar
    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(1, 0, 0, 3)
    topBar.BorderSizePixel = 0
    topBar.BackgroundColor3 = Color3.new(1, 1, 1)
    topBar.Parent = main
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(123, 194, 21)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(50, 195, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 70, 255)),
    })
    grad.Parent = topBar

    -- Header (draggable)
    local header = Instance.new("Frame")
    header.Position = UDim2.fromOffset(0, 3)
    header.Size = UDim2.new(1, 0, 0, 30)
    header.BackgroundColor3 = BG_PANEL
    header.BorderSizePixel = 0
    header.Parent = main

    local title = Instance.new("TextLabel")
    title.Position = UDim2.fromOffset(10, 0)
    title.Size = UDim2.new(1, -90, 1, 0)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.Code
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = LIME
    title.Text = "LA MATANZA // dev h4h4hh4h4hh4  |  STEAL AN EGG"
    title.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Position = UDim2.new(1, -28, 0, 4)
    closeBtn.Size = UDim2.fromOffset(22, 22)
    closeBtn.BackgroundColor3 = BG_ITEM
    closeBtn.BorderColor3 = BORDER
    closeBtn.Font = Enum.Font.Code
    closeBtn.TextSize = 12
    closeBtn.TextColor3 = TXT
    closeBtn.Text = "X"
    closeBtn.Parent = header

    -- Dragging logic
    do
        local dragging, dragStart, startPos = false, Vector2.zero, main.Position
        header.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = Vector2.new(inp.Position.X, inp.Position.Y)
                startPos = main.Position
            end
        end)
        table.insert(State.connections, UIS.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                local d = Vector2.new(inp.Position.X, inp.Position.Y) - dragStart
                main.Position = UDim2.fromOffset(startPos.X.Offset + d.X, startPos.Y.Offset + d.Y)
            end
        end))
        table.insert(State.connections, UIS.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
    end

    -- Tab bar
    local tabBar = Instance.new("Frame")
    tabBar.Position = UDim2.fromOffset(0, 33)
    tabBar.Size = UDim2.new(1, 0, 0, 28)
    tabBar.BackgroundColor3 = BG_PANEL
    tabBar.BorderSizePixel = 1
    tabBar.BorderColor3 = BORDER
    tabBar.Parent = main

    local tabLayout = Instance.new("UIListLayout")
    tabLayout.FillDirection = Enum.FillDirection.Horizontal
    tabLayout.Padding = UDim.new(0, 2)
    tabLayout.Parent = tabBar

    local body = Instance.new("Frame")
    body.Position = UDim2.fromOffset(8, 68)
    body.Size = UDim2.new(1, -16, 1, -96)
    body.BackgroundColor3 = BG_PANEL
    body.BorderSizePixel = 1
    body.BorderColor3 = BORDER
    body.Parent = main

    local statusLbl = Instance.new("TextLabel")
    statusLbl.Position = UDim2.fromOffset(10, winH - 24)
    statusLbl.Size = UDim2.new(1, -20, 0, 20)
    statusLbl.BackgroundTransparency = 1
    statusLbl.Font = Enum.Font.Code
    statusLbl.TextSize = 11
    statusLbl.TextXAlignment = Enum.TextXAlignment.Left
    statusLbl.TextColor3 = TXT_DIM
    statusLbl.Text = "Ready"
    statusLbl.Parent = main

    local pages = {}
    local tabBtns = {}

    local function selectTab(name)
        for tName, page in pairs(pages) do
            page.Visible = (tName == name)
        end
        for tName, btn in pairs(tabBtns) do
            btn.TextColor3 = (tName == name) and LIME or TXT_DIM
            btn.BackgroundColor3 = (tName == name) and BG_MAIN or BG_PANEL
        end
    end

    local function makeTab(name)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.2, -2, 1, 0)
        btn.BackgroundColor3 = BG_PANEL
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.Code
        btn.TextSize = 12
        btn.TextColor3 = TXT_DIM
        btn.Text = name
        btn.Parent = tabBar
        tabBtns[name] = btn

        local scroll = Instance.new("ScrollingFrame")
        scroll.Size = UDim2.fromScale(1, 1)
        scroll.CanvasSize = UDim2.fromOffset(0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.ScrollBarThickness = 4
        scroll.ScrollBarImageColor3 = LIME
        scroll.BackgroundTransparency = 1
        scroll.BorderSizePixel = 0
        scroll.Visible = false
        scroll.Parent = body

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 8)
        pad.PaddingBottom = UDim.new(0, 8)
        pad.PaddingLeft = UDim.new(0, 8)
        pad.PaddingRight = UDim.new(0, 8)
        pad.Parent = scroll

        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, 6)
        lay.Parent = scroll

        pages[name] = scroll
        btn.MouseButton1Click:Connect(function() selectTab(name) end)
        return scroll
    end

    local function addSection(parent, text)
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 0, 18)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextColor3 = LIME
        lbl.Text = "-- " .. text .. " --"
        lbl.Parent = parent
    end

    local function addToggle(parent, label, key, onChange)
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, 26)
        row.BackgroundColor3 = BG_ITEM
        row.BorderColor3 = BORDER
        row.Text = ""
        row.AutoButtonColor = false
        row.Parent = parent

        local box = Instance.new("Frame")
        box.Position = UDim2.fromOffset(6, 5)
        box.Size = UDim2.fromOffset(16, 16)
        box.BorderColor3 = BORDER
        box.Parent = row

        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.fromOffset(28, 0)
        lbl.Size = UDim2.new(1, -34, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextColor3 = TXT
        lbl.Text = label
        lbl.Parent = row

        local function sync()
            box.BackgroundColor3 = cfg[key] and LIME or BG_PANEL
        end
        sync()
        row.MouseButton1Click:Connect(function()
            cfg[key] = not cfg[key]
            sync()
            if onChange then pcall(onChange, cfg[key]) end
        end)
    end

    local function addCycle(parent, label, key, options)
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, 26)
        row.BackgroundColor3 = BG_ITEM
        row.BorderColor3 = BORDER
        row.Font = Enum.Font.Code
        row.TextSize = 12
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextColor3 = TXT
        row.Parent = parent

        local function sync()
            row.Text = "  " .. label .. ": " .. tostring(cfg[key])
        end
        sync()
        row.MouseButton1Click:Connect(function()
            local opts = type(options) == "function" and options() or options
            if #opts == 0 then return end
            local idx = 1
            for i, v in ipairs(opts) do
                if tostring(v) == tostring(cfg[key]) then idx = i; break end
            end
            cfg[key] = opts[(idx % #opts) + 1]
            sync()
        end)
    end

    local function addStepper(parent, label, key, step, minV, maxV)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 26)
        row.BackgroundColor3 = BG_ITEM
        row.BorderColor3 = BORDER
        row.Parent = parent

        local lbl = Instance.new("TextLabel")
        lbl.Position = UDim2.fromOffset(8, 0)
        lbl.Size = UDim2.new(1, -76, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextColor3 = TXT
        lbl.Parent = row

        local minus = Instance.new("TextButton")
        minus.Position = UDim2.new(1, -58, 0, 3)
        minus.Size = UDim2.fromOffset(24, 20)
        minus.BackgroundColor3 = BG_PANEL
        minus.BorderColor3 = BORDER
        minus.Font = Enum.Font.Code
        minus.TextSize = 13
        minus.TextColor3 = TXT
        minus.Text = "-"
        minus.Parent = row

        local plus = Instance.new("TextButton")
        plus.Position = UDim2.new(1, -30, 0, 3)
        plus.Size = UDim2.fromOffset(24, 20)
        plus.BackgroundColor3 = BG_PANEL
        plus.BorderColor3 = BORDER
        plus.Font = Enum.Font.Code
        plus.TextSize = 13
        plus.TextColor3 = LIME
        plus.Text = "+"
        plus.Parent = row

        local function sync()
            lbl.Text = label .. ": " .. tostring(cfg[key])
        end
        sync()
        minus.MouseButton1Click:Connect(function()
            cfg[key] = math.clamp((tonumber(cfg[key]) or 0) - step, minV, maxV)
            sync()
        end)
        plus.MouseButton1Click:Connect(function()
            cfg[key] = math.clamp((tonumber(cfg[key]) or 0) + step, minV, maxV)
            sync()
        end)
    end

    local function addButton(parent, label, danger, fn)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 26)
        btn.BackgroundColor3 = danger and Color3.fromRGB(70, 22, 22) or BG_ITEM
        btn.BorderColor3 = danger and Color3.fromRGB(170, 50, 50) or BORDER
        btn.Font = Enum.Font.Code
        btn.TextSize = 12
        btn.TextColor3 = danger and Color3.fromRGB(255, 160, 160) or LIME
        btn.Text = label
        btn.Parent = parent
        btn.MouseButton1Click:Connect(function() task.spawn(fn) end)
    end

    local tabEggs = makeTab("EGGS")
    local tabBase = makeTab("BASE")
    local tabVis = makeTab("VISUALS")
    local tabPlr = makeTab("PLAYER")
    local tabCfg = makeTab("CONFIG")

    -- EGGS TAB
    addSection(tabEggs, "Auto Steal Field Eggs")
    addToggle(tabEggs, "Auto Steal Matching Eggs", "auto_steal")
    addCycle(tabEggs, "Min Rarity", "steal_min_rarity", Game.RARITY_LIST)
    addToggle(tabEggs, "Only Mutated Eggs", "steal_mutations_only")
    addStepper(tabEggs, "Min Scale", "steal_min_scale", 0.5, 0, 20)
    addCycle(tabEggs, "Area Filter", "steal_area_filter", function()
        local opts = { "ALL" }
        for _, a in ipairs(Game.getAreasList()) do table.insert(opts, a.name) end
        return opts
    end)
    addSection(tabEggs, "Base Incubator")
    addToggle(tabEggs, "Auto Place Unplaced Eggs", "auto_place_eggs")
    addToggle(tabEggs, "Auto Hatch Ready Eggs", "auto_hatch_eggs")
    addButton(tabEggs, "Steal Best Egg Now", false, Actions.stealBestNow)
    addButton(tabEggs, "Place 1 Egg Now", false, Actions.placeOneNow)
    addButton(tabEggs, "Hatch Ready Eggs Now", false, Actions.hatchNow)

    -- BASE TAB
    addSection(tabBase, "Money & Pets")
    addToggle(tabBase, "Auto Collect Plot Coins", "auto_collect_coins")
    addToggle(tabBase, "Auto Collect Offline Money", "auto_away_collect")
    addToggle(tabBase, "Auto Equip Best Pets (WearBest)", "auto_wear_best")
    addStepper(tabBase, "WearBest Interval (s)", "wear_best_interval", 2, 2, 60)
    addSection(tabBase, "Speed & Upgrades")
    addToggle(tabBase, "Auto Train Treadmill", "auto_treadmill", function(on)
        if not on then Actions.stopTreadmill() end
    end)
    addToggle(tabBase, "Auto Upgrade Base", "auto_upgrade_base")
    addToggle(tabBase, "Auto Upgrade Treadmill", "auto_upgrade_treadmill")
    addButton(tabBase, "Collect Coins Now", false, Actions.collectNow)
    addButton(tabBase, "Equip Best Pets Now", false, Actions.wearBestNow)
    addButton(tabBase, "Teleport To My Plot", false, Actions.tpMyPlot)

    -- VISUALS TAB
    addSection(tabVis, "Field Egg ESP")
    addToggle(tabVis, "Enable Egg ESP", "esp_eggs")
    addCycle(tabVis, "ESP Min Rarity", "esp_min_rarity", Game.RARITY_LIST)
    addToggle(tabVis, "ESP Mutations Only", "esp_mutations_only")
    addStepper(tabVis, "ESP Max Distance", "esp_max_distance", 500, 500, 15000)
    addToggle(tabVis, "Show Watermark", "show_watermark")

    -- PLAYER TAB
    addSection(tabPlr, "Movement & Utility")
    addToggle(tabPlr, "Override WalkSpeed", "walkspeed_enabled")
    addStepper(tabPlr, "WalkSpeed", "walkspeed_value", 50, 16, 2000)
    addToggle(tabPlr, "Override JumpPower", "jumppower_enabled")
    addStepper(tabPlr, "JumpPower", "jumppower_value", 10, 50, 400)
    addToggle(tabPlr, "Fly (WASD + Space/Ctrl)", "fly_enabled")
    addStepper(tabPlr, "Fly Speed", "fly_speed", 30, 30, 1000)
    addToggle(tabPlr, "Noclip", "noclip")
    addToggle(tabPlr, "Anti-AFK", "anti_afk")
    addSection(tabPlr, "Biome Teleports")
    for _, area in ipairs(Game.getAreasList()) do
        addButton(tabPlr, "TP -> " .. area.name, false, function()
            Game.teleportTo(CFrame.new(area.pos + Vector3.new(0, 6, 0)))
        end)
    end

    -- CONFIG TAB
    addSection(tabCfg, "Profile & Lifecycle")
    addButton(tabCfg, "Save Config (JSON)", false, function()
        local ok = Compat.saveConfig("default", cfg)
        statusLbl.Text = ok and "Config saved!" or "Save failed"
    end)
    addButton(tabCfg, "Load Config (JSON)", false, function()
        local ok = Compat.loadConfig("default", cfg)
        statusLbl.Text = ok and "Config loaded!" or "No saved config"
    end)
    addButton(tabCfg, "UNLOAD SCRIPT COMPLETELY", true, Actions.unload)

    -- Floating [LM] MENU pill (mobile + quick toggle)
    local pillGui = Instance.new("ScreenGui")
    pillGui.Name = "LaMatanza_SAE_Pill"
    pillGui.ResetOnSpawn = false
    pillGui.DisplayOrder = 100001
    local pill = Instance.new("TextButton")
    pill.Position = UDim2.fromOffset(14, 44)
    pill.Size = UDim2.fromOffset(96, 26)
    pill.BackgroundColor3 = BG_PANEL
    pill.BorderColor3 = LIME
    pill.Font = Enum.Font.Code
    pill.TextSize = 12
    pill.TextColor3 = LIME
    pill.Text = "[LM] MENU"
    pill.Parent = pillGui

    local function setVisible(vis)
        cfg.menu_visible = vis
        main.Visible = vis
    end
    pill.MouseButton1Click:Connect(function() setVisible(not cfg.menu_visible) end)
    closeBtn.MouseButton1Click:Connect(function() setVisible(false) end)

    selectTab("EGGS")
    Compat.mountGui(gui)
    Compat.mountGui(pillGui)
    setVisible(cfg.menu_visible)

    return {
        gui = gui,
        pillGui = pillGui,
        setVisible = setVisible,
        setStatus = function(txt)
            pcall(function() statusLbl.Text = txt end)
        end,
        destroy = function()
            pcall(function() gui:Destroy() end)
            pcall(function() pillGui:Destroy() end)
        end,
    }
end

return createUi
