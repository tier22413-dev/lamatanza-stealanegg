--!nonstrict
-- 02_eggs.lua - BAC-Safe Auto Steal, Auto Place & Auto Hatch (Humanoid:MoveTo only)
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local function createEggsModule(Compat, State, Game)
    local E = {}

    local lastStealAt = 0
    local lastPlaceAt = 0
    local lastHatchAt = 0
    local busySteal = false
    local gridIdx = 0

    local function matchesFilter(egg, cfg)
        if egg.rank < Game.rarityRank(cfg.steal_min_rarity) then
            return false
        end
        if cfg.steal_mutations_only and egg.mutCount <= 0 then
            return false
        end
        if egg.scale < (tonumber(cfg.steal_min_scale) or 0) then
            return false
        end
        local areaF = tostring(cfg.steal_area_filter or "ALL")
        if areaF ~= "ALL" and areaF ~= "" and egg.areaId ~= areaF then
            return false
        end
        return true
    end

    local function scoreEgg(egg)
        return (egg.rank * 1000) + (egg.mutCount * 500) + (egg.scale * 100)
    end

    function E.pickBestEgg(cfg, ignoreFilter)
        local eggs = Game.getFieldEggs()
        State.runtime.fieldEggCount = #eggs
        local best, bestScore = nil, -1
        for _, egg in ipairs(eggs) do
            if ignoreFilter or matchesFilter(egg, cfg) then
                local sc = scoreEgg(egg)
                if sc > bestScore then
                    bestScore = sc
                    best = egg
                end
            end
        end
        return best
    end

    local function resolveSlotKey(egg)
        local ident = Game.AreaEggSlotIdentity()
        if not ident then return nil end
        local okL, isFirst = pcall(ident.LooksLikeFirstAreaUid, egg.uid)
        if okL and isFirst and type(ident.SlotKey) == "function" then
            local okK, key = pcall(ident.SlotKey, egg.areaId, egg.nestId)
            if okK then return key end
        end
        return nil
    end

    function E.stealEgg(egg)
        if not egg or busySteal then return false, "busy" end
        local es = Game.EggState()
        if not es or type(es.CarryFieldEgg) ~= "function" then
            return false, "no EggState"
        end
        local safePos = Game.getPlotSafePos()
        if not safePos then
            return false, "no Plot"
        end

        busySteal = true
        local dodge = State.cfg.dodge_guards == true
        local okAll, success, reason = pcall(function()
            local carry = type(es.ReadCarryState) == "function" and es.ReadCarryState() or nil
            if carry and carry.IsCarrying then
                State.runtime.status = "Returning carried egg..."
                Game.walkRoute(safePos, 8, dodge)
                return false, "returned existing egg"
            end

            State.runtime.status = "Walking to " .. egg.displayName .. " (" .. egg.areaId .. ")"
            local okWalk, errWalk = Game.walkRoute(egg.pos, 6.5, dodge)
            if not okWalk then
                return false, tostring(errWalk or "walk failed")
            end

            task.wait(0.08)
            local slotKey = resolveSlotKey(egg)
            local okCarry, errCarry = es.CarryFieldEgg(egg.uid, slotKey)
            if not okCarry then
                return false, tostring(errCarry or "carry denied")
            end

            State.runtime.status = "Carrying " .. egg.displayName .. " -> Base"
            Game.walkRoute(safePos, 8, dodge)

            local deadline = os.clock() + 3.0
            while os.clock() < deadline and State.running do
                local st = type(es.ReadCarryState) == "function" and es.ReadCarryState() or nil
                if not st or not st.IsCarrying then break end
                local plot = Game.getMyPlot()
                local pa = Game.getPetAreaPart(plot)
                if pa then
                    Game.walkSegment(pa.Position + Vector3.new(0, 2, 0), 6, 3, false)
                end
                task.wait(0.15)
            end
            return true, nil
        end)
        busySteal = false

        if not okAll then
            return false, tostring(success)
        end
        if success then
            State.runtime.eggsStolen = State.runtime.eggsStolen + 1
            State.runtime.lastEggAction = string.format("Stole %s (%s)", egg.displayName, egg.rarity)
            State.runtime.status = "Idle (BAC-Safe)"
        end
        return success == true, reason
    end

    local function computeLocalSpot(plot, existingEggs)
        local center = plot:FindFirstChild("CenterPoint")
        local pa = Game.getPetAreaPart(plot)
        if not center or not center:IsA("BasePart") then return nil, nil end
        if not pa then
            gridIdx = (gridIdx + 1) % 16
            local col = gridIdx % 4
            local row = math.floor(gridIdx / 4)
            local lcf = CFrame.new(-12 + col * 8, 0, -12 + row * 8)
            return lcf, (center.CFrame * lcf).Position
        end

        local spanX = math.max(8, pa.Size.X - 10)
        local spanZ = math.max(8, pa.Size.Z - 10)
        local cols = math.max(2, math.floor(spanX / 10))
        local rows = math.max(2, math.floor(spanZ / 10))

        for _ = 1, 24 do
            gridIdx = (gridIdx + 1) % (cols * rows)
            local c = gridIdx % cols
            local r = math.floor(gridIdx / cols)
            local lx = -spanX * 0.5 + 5 + c * 10
            local lz = -spanZ * 0.5 + 5 + r * 10
            local worldPos = (pa.CFrame * CFrame.new(lx, 0, lz)).Position
            local localCF = center.CFrame:ToObjectSpace(CFrame.new(worldPos))

            local occupied = false
            for _, oe in ipairs(existingEggs) do
                if oe.placed and oe.placement and typeof(oe.placement.LocalCFrame) == "CFrame" then
                    if (oe.placement.LocalCFrame.Position - localCF.Position).Magnitude < 6.5 then
                        occupied = true
                        break
                    end
                end
            end
            if not occupied then
                return localCF, worldPos
            end
        end
        return center.CFrame:ToObjectSpace(pa.CFrame), pa.Position
    end

    function E.placeUnplacedStep()
        if busySteal then return 0 end
        local es = Game.EggState()
        local plot = Game.getMyPlot()
        if not es or not plot then return 0 end

        local owned = Game.getMyOwnedEggs()
        State.runtime.ownedEggCount = #owned

        for _, oe in ipairs(owned) do
            if not oe.placed then
                local spotCF, worldPos = computeLocalSpot(plot, owned)
                if spotCF and worldPos then
                    local _, hrp = Game.getCharAndRoot()
                    if hrp and (hrp.Position - worldPos).Magnitude > 22 then
                        Game.walkRoute(worldPos, 14, false)
                    end
                    pcall(es.WearEggTool, oe.uid)
                    task.wait(0.25)
                    local okP = pcall(es.PlantEgg, oe.uid, spotCF, 0)
                    if okP then
                        State.runtime.lastEggAction = "Placed " .. oe.category
                        return 1
                    end
                end
                break
            end
        end
        return 0
    end

    function E.hatchReadyStep()
        if busySteal then return 0 end
        local es = Game.EggState()
        local plot = Game.getMyPlot()
        if not es then return 0 end
        local center = plot and plot:FindFirstChild("CenterPoint")
        local owned = Game.getMyOwnedEggs()
        local hatched = 0

        for _, oe in ipairs(owned) do
            if oe.placed and oe.ready then
                if center and center:IsA("BasePart") and oe.placement and typeof(oe.placement.LocalCFrame) == "CFrame" then
                    local eggPos = (center.CFrame * oe.placement.LocalCFrame).Position
                    local _, hrp = Game.getCharAndRoot()
                    if hrp and (hrp.Position - eggPos).Magnitude > 14 then
                        Game.walkRoute(eggPos, 10, false)
                    end
                end
                local okB, bRes = pcall(es.BeginHatch, oe.uid)
                if okB and bRes then
                    task.wait(0.25)
                    local okF, fRes = pcall(es.FinishHatch, oe.uid)
                    if okF and fRes then
                        hatched = hatched + 1
                        State.runtime.eggsHatched = State.runtime.eggsHatched + 1
                        State.runtime.lastEggAction = "Hatched " .. oe.category
                    end
                end
                task.wait(0.4)
            end
        end
        return hatched
    end

    function E.stealBestOnce()
        local egg = E.pickBestEgg(State.cfg, false) or E.pickBestEgg(State.cfg, true)
        if not egg then return false, "no eggs" end
        return E.stealEgg(egg)
    end

    function E.step(cfg)
        local now = os.clock()
        if cfg.auto_steal and not busySteal and (now - lastStealAt) >= 0.5 then
            lastStealAt = now
            local target = E.pickBestEgg(cfg, false)
            if target then
                E.stealEgg(target)
            else
                State.runtime.status = "Scanning eggs..."
            end
        end

        if cfg.auto_place_eggs and not busySteal and (now - lastPlaceAt) >= 1.2 then
            lastPlaceAt = now
            E.placeUnplacedStep()
        end

        if cfg.auto_hatch_eggs and not busySteal and (now - lastHatchAt) >= 1.2 then
            lastHatchAt = now
            E.hatchReadyStep()
        end
    end

    return E
end

return createEggsModule
