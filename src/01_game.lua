--!nonstrict
-- 01_game.lua - Bridge to Steal An Egg modules + BAC-safe Humanoid:MoveTo navigator
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local function createGameBridge(Compat, State)
    local G = {}

    local Players = Compat.service("Players")
    local Workspace = Compat.service("Workspace")
    local ReplicatedStorage = Compat.service("ReplicatedStorage")
    local PathfindingService = nil
    pcall(function() PathfindingService = Compat.service("PathfindingService") end)

    local lp = Players.LocalPlayer

    local RARITY_ORDER = {
        Common = 1, Uncommon = 2, Rare = 3, SuperRare = 4, Epic = 5,
        Legendary = 6, Mythic = 7, BrainrotGod = 8, Cosmic = 9, Secret = 10,
        Titan = 11, Rainbow = 12, LightDark = 13, Eternal = 14, Divine = 15,
        Transcendent = 16, Limited = 17,
    }

    local RARITY_COLORS = {
        Common = Color3.fromRGB(185, 185, 185),
        Uncommon = Color3.fromRGB(115, 220, 120),
        Rare = Color3.fromRGB(70, 165, 255),
        SuperRare = Color3.fromRGB(60, 215, 255),
        Epic = Color3.fromRGB(185, 95, 255),
        Legendary = Color3.fromRGB(255, 195, 50),
        Mythic = Color3.fromRGB(255, 70, 110),
        BrainrotGod = Color3.fromRGB(255, 115, 210),
        Cosmic = Color3.fromRGB(130, 120, 255),
        Secret = Color3.fromRGB(255, 45, 45),
        Titan = Color3.fromRGB(255, 145, 40),
        Rainbow = Color3.fromRGB(255, 160, 255),
        LightDark = Color3.fromRGB(220, 220, 255),
        Eternal = Color3.fromRGB(80, 255, 225),
        Divine = Color3.fromRGB(255, 245, 130),
        Transcendent = Color3.fromRGB(255, 90, 245),
        Limited = Color3.fromRGB(123, 194, 21),
    }

    G.RARITY_LIST = {
        "Common", "Uncommon", "Rare", "SuperRare", "Epic", "Legendary",
        "Mythic", "Cosmic", "Secret", "Titan", "Eternal", "Divine", "Transcendent", "Limited",
    }

    function G.rarityRank(name)
        return RARITY_ORDER[tostring(name or "")] or 1
    end

    function G.rarityColor(name)
        return RARITY_COLORS[tostring(name or "")] or Color3.fromRGB(200, 200, 200)
    end

    local cachedMods = {}
    local function getMod(key, finder)
        if cachedMods[key] ~= nil then
            return cachedMods[key] or nil
        end
        local ok, res = pcall(function()
            local inst = finder()
            if inst and inst:IsA("ModuleScript") then
                return require(inst)
            end
            return nil
        end)
        cachedMods[key] = (ok and res) or false
        return (ok and res) or nil
    end

    function G.EggState()
        return getMod("EggState", function() return ReplicatedStorage.Client.EggState end)
    end

    function G.PlotState()
        return getMod("PlotState", function() return ReplicatedStorage.Client.PlotState end)
    end

    function G.Remotes()
        return getMod("Remotes", function() return ReplicatedStorage.Shared.Remotes end)
    end

    function G.Save()
        return getMod("Save", function() return ReplicatedStorage.Shared.Save end)
    end

    function G.Directory()
        local assets = getMod("Assets", function() return ReplicatedStorage.Data.Assets end)
        return type(assets) == "table" and assets.Directory or nil
    end

    function G.AreaEggSlotIdentity()
        return getMod("AreaEggSlotIdentity", function() return ReplicatedStorage.Shared.Util.AreaEggSlotIdentity end)
    end

    function G.BasesData()
        return getMod("Bases", function() return ReplicatedStorage.Data.Bases end)
    end

    function G.TreadmillsData()
        return getMod("Treadmills", function() return ReplicatedStorage.Data.Treadmills end)
    end

    function G.getLocalPlayer()
        return lp
    end

    function G.getCharAndRoot()
        local char = lp and lp.Character
        if not char then return nil, nil, nil end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        return char, hrp, hum
    end

    function G.getSaveData()
        local Save = G.Save()
        if not Save then return nil end
        local ok, data = pcall(function()
            if type(Save.Peek) == "function" then
                local d = Save.Peek(lp)
                if type(d) == "table" then return d end
            end
            if type(Save.Await) == "function" then
                return Save.Await(lp)
            end
            return nil
        end)
        return (ok and type(data) == "table") and data or nil
    end

    function G.getMySlot()
        local ps = G.PlotState()
        if ps and type(ps.ResolveLocalSlot) == "function" then
            local ok, slot = pcall(ps.ResolveLocalSlot)
            if ok and slot ~= nil then return slot end
        end
        return nil
    end

    function G.getMyPlot()
        local slot = G.getMySlot()
        local plots = Workspace:FindFirstChild("Plots")
        if plots and slot ~= nil then
            local found = plots:FindFirstChild(tostring(slot))
            if found then return found end
        end
        local ps = G.PlotState()
        if ps and type(ps.ResolvePlot) == "function" then
            local ok, plot = pcall(ps.ResolvePlot)
            if ok and typeof(plot) == "Instance" then return plot end
        end
        return nil
    end

    function G.getPetAreaPart(plot)
        if not plot then return nil end
        local toUp = plot:FindFirstChild("ToUpdate")
        if toUp then
            local pa = toUp:FindFirstChild("PetArea")
            if pa and pa:IsA("BasePart") then return pa end
        end
        local pa = plot:FindFirstChild("PetArea", true)
        return (pa and pa:IsA("BasePart")) and pa or nil
    end

    function G.getPlotSafePos()
        local plot = G.getMyPlot()
        if not plot then return nil end
        local center = plot:FindFirstChild("CenterPoint")
        if center and center:IsA("BasePart") then
            return center.Position + Vector3.new(0, 2, 0)
        end
        local spawn = plot:FindFirstChild("SpawnPoint")
        if spawn and spawn:IsA("BasePart") then
            return spawn.Position + Vector3.new(0, 2, 0)
        end
        return nil
    end

    -- Gateway position right at StartArea / SeparationLine opening to avoid WallStartCollision
    function G.getGatewayPos()
        local world = Workspace:FindFirstChild("World")
        local areas = world and world:FindFirstChild("Areas")
        local sa = areas and areas:FindFirstChild("StartArea")
        if sa and sa:IsA("BasePart") then
            return sa.Position + Vector3.new(0, 2, 0)
        end
        local sep = areas and areas:FindFirstChild("SeparationLine")
        if sep and sep:IsA("BasePart") then
            return sep.Position + Vector3.new(0, 2, 0)
        end
        return Vector3.new(545, 68, -363)
    end

    function G.cancelMove()
        State.moveCancelToken = State.moveCancelToken + 1
        local _, hrp, hum = G.getCharAndRoot()
        if hum and hrp then
            pcall(function() hum:MoveTo(hrp.Position) end)
        end
    end

    local function findNearbyGuardRoot(myPos, radius)
        local world = Workspace:FindFirstChild("World")
        local areas = world and world:FindFirstChild("Areas")
        local ga = areas and areas:FindFirstChild("GuardAreas")
        if not ga then return nil end
        local bestPos, bestD = nil, radius
        for _, area in ipairs(ga:GetChildren()) do
            for _, d in ipairs(area:GetDescendants()) do
                if d:IsA("BasePart") and d.Name == "HumanoidRootPart" then
                    local dist = (Vector3.new(d.Position.X, 0, d.Position.Z) - Vector3.new(myPos.X, 0, myPos.Z)).Magnitude
                    if dist < bestD then
                        bestD = dist
                        bestPos = d.Position
                    end
                end
            end
        end
        return bestPos
    end

    -- Pure Humanoid:MoveTo navigation: ZERO CFrame writes, ZERO BodyMovers, 100% legit physics
    function G.walkSegment(targetPos, reachDist, timeoutSec, dodgeGuards)
        local myToken = State.moveCancelToken
        local reach = reachDist or 6.5
        local deadline = os.clock() + (timeoutSec or 25)
        local lastProgPos = nil
        local lastProgAt = os.clock()

        while State.running and State.moveCancelToken == myToken and os.clock() < deadline do
            local _, hrp, hum = G.getCharAndRoot()
            if not hrp or not hum or hum.Health <= 0 then
                return false, "no char"
            end

            local pos = hrp.Position
            local flatDist = Vector3.new(targetPos.X - pos.X, 0, targetPos.Z - pos.Z).Magnitude
            if flatDist <= reach then
                return true, nil
            end

            local moveTarget = targetPos
            if dodgeGuards then
                local gPos = findNearbyGuardRoot(pos, 16)
                if gPos then
                    local away = Vector3.new(pos.X - gPos.X, 0, pos.Z - gPos.Z)
                    local toGoal = Vector3.new(targetPos.X - pos.X, 0, targetPos.Z - pos.Z)
                    local awayU = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
                    local goalU = toGoal.Magnitude > 0.1 and toGoal.Unit or Vector3.new(1, 0, 0)
                    local steer = (goalU + awayU * 1.35)
                    if steer.Magnitude > 0.1 then
                        moveTarget = pos + steer.Unit * 18
                    end
                end
            end

            hum:MoveTo(moveTarget)

            if not lastProgPos or (pos - lastProgPos).Magnitude > 2.0 then
                lastProgPos = pos
                lastProgAt = os.clock()
            elseif (os.clock() - lastProgAt) > 0.75 then
                hum.Jump = true
                lastProgAt = os.clock()
            end

            task.wait(0.12)
        end

        return false, (State.moveCancelToken ~= myToken) and "cancelled" or "timeout"
    end

    -- Safe route across StartArea/SeparationLine gateway (avoids WallStartCollision)
    function G.walkRoute(targetPos, reachDist, dodgeGuards)
        local _, hrp = G.getCharAndRoot()
        if not hrp then return false, "no char" end
        local gw = G.getGatewayPos()
        local myX = hrp.Position.X
        local goalX = targetPos.X

        -- Crossing between safe plot zone (X < gw.X - 5) and biome zone (X > gw.X + 5)
        if (myX < gw.X - 5 and goalX > gw.X + 5) or (myX > gw.X + 5 and goalX < gw.X - 5) then
            local okGw, errGw = G.walkSegment(gw, 10, 18, dodgeGuards)
            if not okGw then return false, errGw end
        end

        -- Use PathfindingService if available for long/obstructed paths, else direct walkSegment
        if PathfindingService and (hrp.Position - targetPos).Magnitude > 80 then
            local path = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true })
            local okC = pcall(function() path:ComputeAsync(hrp.Position, targetPos) end)
            if okC and path.Status == Enum.PathStatus.Success then
                local wps = path:GetWaypoints()
                for i = 2, #wps do
                    if State.moveCancelToken == nil or not State.running then return false, "stopped" end
                    local wp = wps[i]
                    local okStep, errStep = G.walkSegment(wp.Position, (i == #wps) and (reachDist or 6.5) or 7, 10, dodgeGuards)
                    if not okStep then return false, errStep end
                end
                return true, nil
            end
        end

        return G.walkSegment(targetPos, reachDist or 6.5, 35, dodgeGuards)
    end

    function G.getAssetMeta(category)
        local dir = G.Directory()
        if not dir or not category then
            return { rarity = "Common", rank = 1, displayName = tostring(category or "Egg"), color = G.rarityColor("Common") }
        end
        local entry = dir[category]
        if type(entry) ~= "table" then
            return { rarity = "Common", rank = 1, displayName = tostring(category), color = G.rarityColor("Common") }
        end
        local rName = "Common"
        if type(entry.Rarity) == "table" then
            rName = tostring(entry.Rarity.Id or entry.Rarity.Name or entry.Rarity.DisplayName or "Common")
        elseif type(entry.Rarity) == "string" then
            rName = entry.Rarity
        end
        local disp = tostring(category)
        if type(entry.Egg) == "table" and type(entry.Egg.DisplayName) == "string" then
            disp = entry.Egg.DisplayName
        elseif type(entry.DisplayName) == "string" then
            disp = entry.DisplayName
        end
        return {
            rarity = rName,
            rank = G.rarityRank(rName),
            displayName = disp,
            color = G.rarityColor(rName),
        }
    end

    function G.countMutations(muts)
        if type(muts) ~= "table" then return 0, "" end
        local list = {}
        for k, v in pairs(muts) do
            if type(k) == "number" then
                table.insert(list, tostring(v))
            elseif v == true or type(v) == "number" or type(v) == "string" then
                table.insert(list, tostring(k))
            end
        end
        return #list, table.concat(list, "+")
    end

    function G.getFieldEggs()
        local es = G.EggState()
        if not es or type(es.ReadFieldEggs) ~= "function" then return {} end
        local ok, snap = pcall(es.ReadFieldEggs)
        if not ok or type(snap) ~= "table" or type(snap.Records) ~= "table" then return {} end

        local list = {}
        for _, rec in ipairs(snap.Records) do
            if type(rec) == "table" and rec.Uid then
                local cf = rec.BottomCFrame or rec.BoundsCFrame
                local pos = (typeof(cf) == "CFrame") and cf.Position or nil
                if pos then
                    local meta = G.getAssetMeta(rec.AssetCategory)
                    local mutCount, mutText = G.countMutations(rec.Mutations)
                    table.insert(list, {
                        uid = rec.Uid,
                        areaId = tostring(rec.AreaId or "?"),
                        nestId = rec.NestId,
                        category = tostring(rec.AssetCategory or "Egg"),
                        displayName = meta.displayName,
                        rarity = meta.rarity,
                        rank = meta.rank,
                        color = meta.color,
                        scale = tonumber(rec.AssetScale) or 1,
                        mutCount = mutCount,
                        mutText = mutText,
                        pos = pos,
                        cf = cf,
                    })
                end
            end
        end
        return list
    end

    function G.getMyOwnedEggs()
        local es = G.EggState()
        if not es or type(es.ReadOwnerEggs) ~= "function" or not lp then return {} end
        local ok, tbl = pcall(es.ReadOwnerEggs, lp.UserId)
        if not ok or type(tbl) ~= "table" then return {} end
        local out = {}
        for uid, rec in pairs(tbl) do
            if type(rec) == "table" then
                local ready = false
                if rec.Placement ~= nil and type(es.IsReadyToHatch) == "function" then
                    local okR, r = pcall(es.IsReadyToHatch, uid)
                    ready = (okR and r == true)
                end
                table.insert(out, {
                    uid = tostring(uid),
                    category = tostring(rec.AssetCategory or "Egg"),
                    scale = tonumber(rec.AssetScale) or 1,
                    placed = (rec.Placement ~= nil),
                    ready = ready,
                    placement = rec.Placement,
                })
            end
        end
        return out
    end

    function G.getAreasList()
        local out = {}
        local world = Workspace:FindFirstChild("World")
        local areas = world and world:FindFirstChild("Areas")
        local guardAreas = areas and areas:FindFirstChild("GuardAreas")
        if not guardAreas then return out end
        for _, m in ipairs(guardAreas:GetChildren()) do
            local okP, piv = pcall(function() return m:GetPivot() end)
            if okP and typeof(piv) == "CFrame" then
                table.insert(out, { name = m.Name, pos = piv.Position })
            end
        end
        table.sort(out, function(a, b) return a.pos.X < b.pos.X end)
        return out
    end

    return G
end

return createGameBridge
