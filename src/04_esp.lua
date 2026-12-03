--!nonstrict
-- 04_esp.lua - 3-tier ESP (DrawingImmediate -> Drawing.new -> BillboardGui) + Watermark
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local function createEspModule(Compat, State, Game)
    local V = {}

    local Workspace = Compat.service("Workspace")
    local RunService = Compat.service("RunService")

    local paintConn = nil
    local drawPool = {}
    local billboardMap = {}
    local wmGui, wmLabel = nil, nil
    local frameCounter, fpsClock = 0, os.clock()

    local function clearDrawPool()
        for _, obj in ipairs(drawPool) do
            pcall(function()
                if obj.Remove then obj:Remove() elseif obj.Destroy then obj:Destroy() end
            end)
        end
        table.clear(drawPool)
    end

    local function clearBillboards()
        for _, bb in pairs(billboardMap) do
            pcall(function() bb:Destroy() end)
        end
        table.clear(billboardMap)
    end

    local function getVisibleEggs()
        local cfg = State.cfg
        if not cfg.esp_eggs then return {} end
        local cam = Workspace.CurrentCamera
        if not cam then return {} end
        local minRank = Game.rarityRank(cfg.esp_min_rarity)
        local maxDist = tonumber(cfg.esp_max_distance) or 5000
        local _, hrp = Game.getCharAndRoot()
        local origin = hrp and hrp.Position or cam.CFrame.Position

        local eggs = Game.getFieldEggs()
        local out = {}
        for _, egg in ipairs(eggs) do
            if egg.rank >= minRank and (not cfg.esp_mutations_only or egg.mutCount > 0) then
                local dist = (egg.pos - origin).Magnitude
                if dist <= maxDist then
                    egg.dist = dist
                    table.insert(out, egg)
                end
            end
        end
        return out
    end

    local function setupWatermark()
        local sg = Instance.new("ScreenGui")
        sg.Name = "LM_SAE_Watermark"
        sg.ResetOnSpawn = false
        sg.IgnoreGuiInset = true
        sg.DisplayOrder = 99998

        local frame = Instance.new("Frame")
        frame.Position = UDim2.fromOffset(14, 14)
        frame.Size = UDim2.fromOffset(470, 24)
        frame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
        frame.BorderSizePixel = 1
        frame.BorderColor3 = Color3.fromRGB(50, 50, 50)
        frame.Parent = sg

        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, 0, 0, 2)
        bar.BorderSizePixel = 0
        bar.BackgroundColor3 = Color3.fromRGB(123, 194, 21)
        bar.Parent = frame

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -10, 1, -2)
        lbl.Position = UDim2.fromOffset(6, 2)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextColor3 = Color3.fromRGB(235, 235, 235)
        lbl.Text = "LA MATANZA // STEAL AN EGG"
        lbl.Parent = frame

        Compat.mountGui(sg)
        wmGui = sg
        wmLabel = lbl
    end

    function V.init()
        setupWatermark()

        local frameConn = RunService.RenderStepped:Connect(function()
            if not State.running then return end
            frameCounter = frameCounter + 1
            local now = os.clock()
            if (now - fpsClock) >= 0.5 then
                State.runtime.fps = math.floor(frameCounter / (now - fpsClock) + 0.5)
                frameCounter = 0
                fpsClock = now
            end
            if wmGui and wmLabel then
                wmGui.Enabled = State.cfg.show_watermark == true
                if wmGui.Enabled then
                    wmLabel.Text = string.format(
                        "LA MATANZA // STEAL AN EGG | %d FPS | $/s: %s | %s",
                        State.runtime.fps,
                        Compat.formatNum(State.runtime.moneyPerSec),
                        tostring(State.runtime.status)
                    )
                end
            end
        end)
        table.insert(State.connections, frameConn)

        if Compat.hasDrawingImmediate() then
            local okSig, sig = pcall(DrawingImmediate.GetPaint, 2)
            if okSig and sig then
                paintConn = sig:Connect(function()
                    if not State.running or not State.cfg.esp_eggs then return end
                    local cam = Workspace.CurrentCamera
                    if not cam then return end
                    for _, egg in ipairs(getVisibleEggs()) do
                        local screenPos, onScreen = cam:WorldToViewportPoint(egg.pos + Vector3.new(0, 2.5, 0))
                        if onScreen and screenPos.Z > 0 then
                            local p2 = Vector2.new(screenPos.X, screenPos.Y)
                            local mutTag = egg.mutCount > 0 and (" [" .. egg.mutText .. "]") or ""
                            local txt = string.format("%s [%s%s] %.1fx (%.0fm)", egg.displayName, egg.rarity, mutTag, egg.scale, egg.dist)
                            DrawingImmediate.Circle(p2, 5, egg.color, 0.95, 12, 2)
                            DrawingImmediate.Text(p2 + Vector2.new(0, -14), 1, 13, egg.color, 1, txt, true)
                        end
                    end
                end)
                return
            end
        end

        if Compat.hasDrawing() then
            local conn = RunService.RenderStepped:Connect(function()
                if not State.running then return end
                local list = getVisibleEggs()
                for i = 1, #list do
                    local egg = list[i]
                    local lbl = drawPool[i]
                    if not lbl then
                        local okD, d = pcall(Drawing.new, "Text")
                        if okD and d then
                            d.Size = 14
                            d.Center = true
                            d.Outline = true
                            drawPool[i] = d
                            lbl = d
                        end
                    end
                    if lbl then
                        local cam = Workspace.CurrentCamera
                        if cam then
                            local sp, on = cam:WorldToViewportPoint(egg.pos + Vector3.new(0, 2.5, 0))
                            if on and sp and sp.Z > 0 then
                                lbl.Visible = true
                                lbl.Position = Vector2.new(sp.X, sp.Y)
                                lbl.Color = egg.color
                                lbl.Text = string.format("%s [%s] %.1fx (%.0fm)", egg.displayName, egg.rarity, egg.scale, egg.dist)
                            else
                                lbl.Visible = false
                            end
                        else
                            lbl.Visible = false
                        end
                    end
                end
                for j = #list + 1, #drawPool do
                    if drawPool[j] then drawPool[j].Visible = false end
                end
            end)
            table.insert(State.connections, conn)
        end
    end

    function V.cleanup()
        if paintConn then
            pcall(function() paintConn:Disconnect() end)
            paintConn = nil
        end
        clearDrawPool()
        clearBillboards()
        if wmGui then
            pcall(function() wmGui:Destroy() end)
            wmGui = nil
        end
    end

    return V
end

return createEspModule
