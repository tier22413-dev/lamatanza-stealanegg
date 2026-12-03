--!nonstrict
-- 06_main.lua - BAC-Safe Entrypoint & Orchestrator for LA MATANZA // Steal An Egg
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local function bootstrap(Modules)
    local Compat = type(Modules["00_compat"]) == "function" and Modules["00_compat"]() or Modules["00_compat"]
    local env = Compat.getEnv()

    if type(env.LaMatanzaSAE) == "table" and type(env.LaMatanzaSAE.Unload) == "function" then
        pcall(env.LaMatanzaSAE.Unload)
    end

    local UIS = Compat.service("UserInputService")

    local State = Compat.createState()
    local Game = Modules["01_game"](Compat, State)
    local Eggs = Modules["02_eggs"](Compat, State, Game)
    local Base = Modules["03_base"](Compat, State, Game)
    local Esp = Modules["04_esp"](Compat, State, Game)

    Compat.loadConfig("default", State.cfg)
    State.cfg.menu_visible = true

    local ui = nil

    local function unloadAll()
        if not State.running then return end
        State.running = false
        State.cfg.auto_steal = false
        State.cfg.auto_treadmill = false

        pcall(Game.cancelMove)
        pcall(Base.stopTreadmill)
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
        collectAwayNow = function()
            local ok = Base.collectAwayEarnings()
            if ui then ui.setStatus(ok and "Collected offline cash!" or "No offline cash pending") end
        end,
        wearBestNow = function()
            local ok = Base.wearBestNow()
            if ui then ui.setStatus(ok and "Equipped best pets!" or "WearBest failed") end
        end,
        stopTreadmill = Base.stopTreadmill,
        stopWalking = function()
            Game.cancelMove()
            if ui then ui.setStatus("Movement cancelled") end
        end,
        walkMyPlot = function()
            local pos = Game.getPlotSafePos()
            if pos then Game.walkRoute(pos, 8, State.cfg.dodge_guards) end
        end,
    }

    ui = Modules["05_ui"](Compat, State, Game, Actions)
    Esp.attachWatermark(ui.gui)
    Esp.init()

    table.insert(State.connections, UIS.InputBegan:Connect(function(inp, gp)
        if gp then return end
        local want = tostring(State.cfg.hotkey or "RightShift")
        if inp.KeyCode and inp.KeyCode.Name == want then
            ui.setVisible(not State.cfg.menu_visible)
        end
    end))

    task.spawn(function()
        while State.running do
            pcall(Eggs.step, State.cfg)
            task.wait(0.2)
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
            task.wait(0.5)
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
