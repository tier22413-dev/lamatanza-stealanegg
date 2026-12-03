--!nonstrict
-- 03_base.lua - BAC-Safe Away Collect, Treadmill, WearBest & Upgrades (NO remote touch abuse)
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local function createBaseModule(Compat, State, Game)
    local B = {}

    local lastAwayAt = 0
    local lastWearBestAt = 0
    local lastUpgradeAt = 0
    local lastTreadmillAt = 0
    local treadmillActive = false

    function B.collectAwayEarnings()
        local rem = Game.Remotes()
        if not rem or not rem.AwayEarnings or not rem.AwayEarnings.AskCollect then return false end
        local data = Game.getSaveData()
        if data and (tonumber(data.PendingOfflineMoney) or 0) <= 0 then
            return false
        end
        local ok = pcall(function()
            rem.AwayEarnings.AskCollect:InvokeServer()
        end)
        return ok
    end

    function B.wearBestNow()
        local rem = Game.Remotes()
        if not rem or not rem.Haul or not rem.Haul.WearBest then return false end
        local ok, res = pcall(function()
            return rem.Haul.WearBest:InvokeServer()
        end)
        return ok and res == true
    end

    function B.stopTreadmill()
        if not treadmillActive then return end
        treadmillActive = false
        local rem = Game.Remotes()
        if rem and rem.Treadmill and rem.Treadmill.AskDoff then
            pcall(function() rem.Treadmill.AskDoff:InvokeServer() end)
        end
    end

    local function treadmillStep(enabled)
        local rem = Game.Remotes()
        if not rem or not rem.Treadmill then return end
        if not enabled then
            B.stopTreadmill()
            return
        end
        if treadmillActive then return end

        local now = os.clock()
        if (now - lastTreadmillAt) < 5.0 then return end
        lastTreadmillAt = now

        -- Walk near our TreadmillBottom before invoking AskWearStill
        local plot = Game.getMyPlot()
        local tb = plot and plot:FindFirstChild("TreadmillBottom")
        local _, hrp = Game.getCharAndRoot()
        if tb and tb:IsA("BasePart") and hrp and (hrp.Position - tb.Position).Magnitude > 14 then
            Game.walkRoute(tb.Position + Vector3.new(0, 2, 0), 8, false)
        end

        if rem.Treadmill.AskWearStill then
            local ok, res = pcall(function()
                return rem.Treadmill.AskWearStill:InvokeServer()
            end)
            if ok and res == true then
                treadmillActive = true
            end
        end
    end

    local function tryUpgradeBase(data, budget)
        local bases = Game.BasesData()
        local rem = Game.Remotes()
        local lp = Game.getLocalPlayer()
        if not bases or not rem or not rem.Homestead or not rem.Homestead.AskBaseTierRaise then return end
        local lvl = tonumber(data.BaseUpgradeLevel) or 0
        local nextTier = lvl + 1
        if type(bases.BASES) == "table" and bases.BASES[nextTier] == nil then return end
        local okC, cost = pcall(function()
            return type(bases.GetCost) == "function" and bases.GetCost(lp, nextTier) or nil
        end)
        if okC and type(cost) == "number" and budget >= cost then
            pcall(function() rem.Homestead.AskBaseTierRaise:FireServer() end)
        end
    end

    local function tryUpgradeTreadmill(data, budget)
        local tms = Game.TreadmillsData()
        local rem = Game.Remotes()
        if not tms or not rem or not rem.Treadmill or not rem.Treadmill.AskTierRaise then return end
        local nextIdx = (tonumber(data.TreadmillUpgradeLevel) or 0) + 1
        local list = tms.TREADMILLS or tms.Configs or tms
        if type(list) ~= "table" then return end
        local nextCfg = list[nextIdx]
        if type(nextCfg) == "table" then
            local cost = tonumber(nextCfg.Cost or nextCfg.Price)
            local id = nextCfg._id or nextCfg.Id or nextCfg.Name
            if cost and id and budget >= cost then
                pcall(function() rem.Treadmill.AskTierRaise:InvokeServer(id) end)
            end
        end
    end

    function B.refreshRuntimeStats()
        local lp = Game.getLocalPlayer()
        local data = Game.getSaveData()
        if data then
            State.runtime.money = tonumber(data.Money) or 0
        end
        if lp then
            State.runtime.moneyPerSec = tonumber(lp:GetAttribute("MoneyPerSecond")) or 0
            local ls = lp:FindFirstChild("leaderstats")
            local sp = ls and ls:FindFirstChild("Speed")
            if sp and sp:IsA("ValueBase") then
                State.runtime.speedPower = tostring((sp :: any).Value)
            elseif data then
                State.runtime.speedPower = Compat.formatNum(data.SpeedPower or 0)
            end
        end
        State.runtime.localSlot = Game.getMySlot()
    end

    function B.step(cfg)
        local now = os.clock()
        B.refreshRuntimeStats()

        if cfg.auto_away_collect and (now - lastAwayAt) >= 8.0 then
            lastAwayAt = now
            B.collectAwayEarnings()
        end

        treadmillStep(cfg.auto_treadmill)

        if cfg.auto_wear_best and (now - lastWearBestAt) >= math.max(5, tonumber(cfg.wear_best_interval) or 12) then
            lastWearBestAt = now
            B.wearBestNow()
        end

        if (cfg.auto_upgrade_base or cfg.auto_upgrade_treadmill) and (now - lastUpgradeAt) >= 2.0 then
            lastUpgradeAt = now
            local data = Game.getSaveData()
            if data then
                local budget = math.max(0, (tonumber(data.Money) or 0) - (tonumber(cfg.cash_reserve) or 0))
                if cfg.auto_upgrade_base then tryUpgradeBase(data, budget) end
                if cfg.auto_upgrade_treadmill then tryUpgradeTreadmill(data, budget) end
            end
        end
    end

    return B
end

return createBaseModule
