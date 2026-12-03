--!nonstrict
-- 06_main.lua - Entrypoint & runtime orchestrator for LA MATANZA // Steal An Egg
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local function bootstrap(Modules)
    local Compat = type(Modules["00_compat"]) == "function" and Modules["00_compat"]() or Modules["00_compat"]
    local env = Compat.getEnv()

    if type(env.LaMatanzaSAE) == "table" and type(env.LaMatanzaSAE.Unload) == "function" then
        pcall(env.LaMatanzaSAE.Unload)
    end

    local RunService = Compat.service("RunService")
    local UIS = Compat.service("UserInputService")
    local Workspace = Compat.service("Workspace")
    local VirtualUser = nil
    pcall(function() VirtualUser = Compat.service("VirtualUser") end)

    local State = Compat.createState()
    local Game = Modules["01_game"](Compat)
    local Eggs = Modules["02_eggs"](Compat, State, Game)
    local Base = Modules["03_base"](Compat, State, Game)
    local Esp = Modules["04_esp"](Compat, State, Game)

    Compat.loadConfig("default", State.cfg)
    State.cfg.menu_visible = true

    local ui = nil
    local flyBV, flyBG = nil, nil

    local function clearFly()
        if flyBV then pcall(function() flyBV:Destroy() end); flyBV = nil end
        if flyBG then pcall(function() flyBG:Destroy() end); flyBG = nil end
        local _, _, hum = Game.getCharAndRoot()
        if hum then pcall(function() hum.PlatformStand = false end) end
    end

    local function unloadAll()
        if not State.running then return end
        State.running = false
        State.cfg.auto_steal = false
        State.cfg.auto_treadmill = false
        State.cfg.fly_enabled = false
        State.cfg.noclip = false

        pcall(Base.stopTreadmill)
        pcall(clearFly)
        pcall(Esp.cleanup)

        for _, conn in ipairs(State.connections) do
            pcall(function() conn:Disconnect() end)
        end
        table.clear(State.connections)

        for _, fn in ipairs(State.cleanupFns) do
            pcall(fn)
        end
        table.clear(State.cleanupFns)

        if ui then pcall(ui.destroy) end
        if env.LaMatanzaSAE and env.LaMatanzaSAE.State == State then
            env.LaMatanzaSAE = nil
        end
    end

    local Actions = {
        unload = unloadAll,
        stealBestNow = function()
            local ok, err = Eggs.stealBestOnce()
            if ui then ui.setStatus(ok and State.runtime.lastEggAction or ("Steal failed: " .. tostring(err))) end
        end,
        placeOneNow = function()
            local n = Eggs.placeUnplacedStep()
            if ui then ui.setStatus("Placed " .. tostring(n) .. " egg(s)") end
        end,
        hatchNow = function()
            local n = Eggs.hatchReadyStep()
            if ui then ui.setStatus("Hatched " .. tostring(n) .. " egg(s)") end
        end,
        collectNow = function()
            local n = Base.collectCoinsNow()
            Base.collectAwayEarnings()
            if ui then ui.setStatus("Touched " .. tostring(n) .. " pad(s)") end
        end,
        wearBestNow = function()
            local ok = Base.wearBestNow()
            if ui then ui.setStatus(ok and "Equipped best pets!" or "WearBest failed") end
        end,
        stopTreadmill = Base.stopTreadmill,
        tpMyPlot = function()
            local cf = Game.getPlotSafeCFrame()
            if cf then Game.teleportTo(cf) end
        end,
    }

    Esp.init()
    ui = Modules["05_ui"](Compat, State, Game, Actions)

    -- Hotkey toggle
    table.insert(State.connections, UIS.InputBegan:Connect(function(inp, gp)
        if gp then return end
        local want = tostring(State.cfg.hotkey or "RightShift")
        if inp.KeyCode and inp.KeyCode.Name == want then
            ui.setVisible(not State.cfg.menu_visible)
        end
    end))

    -- Anti-AFK
    local lp = Game.getLocalPlayer()
    if lp then
        table.insert(State.connections, lp.Idled:Connect(function()
            if State.running and State.cfg.anti_afk and VirtualUser then
                pcall(function()
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new(0, 0))
                end)
            end
        end))
    end

    -- Movement / Fly / Noclip loop
    table.insert(State.connections, RunService.Stepped:Connect(function()
        if not State.running then return end
        local char, hrp, hum = Game.getCharAndRoot()
        if not char or not hrp or not hum then return end

        if State.cfg.walkspeed_enabled then
            hum.WalkSpeed = tonumber(State.cfg.walkspeed_value) or 300
        end
        if State.cfg.jumppower_enabled then
            hum.UseJumpPower = true
            hum.JumpPower = tonumber(State.cfg.jumppower_value) or 80
        end

        if State.cfg.noclip then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end

        if State.cfg.fly_enabled then
            if not flyBV or flyBV.Parent ~= hrp then
                clearFly()
                local bv = Instance.new("BodyVelocity")
                bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
                bv.Velocity = Vector3.zero
                bv.Parent = hrp
                local bg = Instance.new("BodyGyro")
                bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
                bg.P = 9e4
                bg.CFrame = hrp.CFrame
                bg.Parent = hrp
                flyBV, flyBG = bv, bg
                hum.PlatformStand = true
            end
            local cam = Workspace.CurrentCamera
            if cam and flyBV and flyBG then
                local dir = Vector3.zero
                if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + cam.CFrame.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - cam.CFrame.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + cam.CFrame.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - cam.CFrame.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
                if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
                local spd = tonumber(State.cfg.fly_speed) or 180
                flyBV.Velocity = (dir.Magnitude > 0) and (dir.Unit * spd) or Vector3.zero
                flyBG.CFrame = cam.CFrame
            end
        elseif flyBV then
            clearFly()
        end
    end))

    -- Background automation loops (never block RenderStepped)
    task.spawn(function()
        while State.running do
            pcall(Eggs.step, State.cfg)
            task.wait(0.15)
        end
    end)

    task.spawn(function()
        while State.running do
            pcall(Base.step, State.cfg)
            if ui then
                ui.setStatus(string.format(
                    "Slot:%s | Field:%d | Owned:%d | Stolen:%d | %s",
                    tostring(State.runtime.localSlot or "?"),
                    State.runtime.fieldEggCount,
                    State.runtime.ownedEggCount,
                    State.runtime.eggsStolen,
                    State.runtime.lastEggAction
                ))
            end
            task.wait(0.4)
        end
    end)

    env.LaMatanzaSAE = {
        State = State,
        Game = Game,
        Eggs = Eggs,
        Base = Base,
        Unload = unloadAll,
    }

    return env.LaMatanzaSAE
end

return bootstrap
