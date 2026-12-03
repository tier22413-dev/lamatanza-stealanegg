--!nonstrict
-- probe4_exact.lua - Exact Remote Args, Carry/Place/Hatch/Coins/Treadmill/Areas Inspector
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer

local out = {}
local totalBytes = 0
local MAX_BYTES = 34000

local function add(s)
    if totalBytes >= MAX_BYTES then return end
    local line = tostring(s)
    totalBytes = totalBytes + #line + 1
    table.insert(out, line)
end

local function showBanner(msg)
    pcall(function()
        local sg = Instance.new("ScreenGui")
        sg.Name = "LMProbeBanner"
        sg.DisplayOrder = 999999
        sg.ResetOnSpawn = false
        local okH, h = pcall(function() return gethui and gethui() end)
        sg.Parent = (okH and h) or (lp and lp:FindFirstChildOfClass("PlayerGui"))
        local f = Instance.new("Frame")
        f.Size = UDim2.fromOffset(560, 36)
        f.Position = UDim2.new(0.5, -280, 0, 18)
        f.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        f.BorderSizePixel = 1
        f.BorderColor3 = Color3.fromRGB(123, 194, 21)
        f.Parent = sg
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -16, 1, 0)
        lbl.Position = UDim2.fromOffset(8, 0)
        lbl.BackgroundTransparency = 1
        lbl.Font = Enum.Font.Code
        lbl.TextSize = 13
        lbl.TextColor3 = Color3.fromRGB(123, 194, 21)
        lbl.Text = msg
        lbl.Parent = f
        task.delay(7, function() pcall(function() sg:Destroy() end) end)
    end)
end

local function dumpRange(inst, startLine, endLine)
    if not inst or not inst:IsA("LuaSourceContainer") then return end
    local ok, src = pcall(decompile, inst)
    if not ok or type(src) ~= "string" then return end
    local lines = string.split(src, "\n")
    add("\n=== RANGE: " .. inst:GetFullName() .. " [" .. startLine .. ".." .. math.min(endLine, #lines) .. "/" .. #lines .. "] ===")
    for i = math.max(1, startLine), math.min(#lines, endLine) do
        add(string.format("%d: %s", i, lines[i]))
    end
end

local function dumpMatches(inst, patterns, beforeCtx, afterCtx, minLine, maxOut)
    if not inst or not inst:IsA("LuaSourceContainer") then return end
    local ok, src = pcall(decompile, inst)
    if not ok or type(src) ~= "string" then return end
    local lines = string.split(src, "\n")
    local keep = {}
    for i = (minLine or 1), #lines do
        local ln = lines[i]
        for _, pat in ipairs(patterns) do
            if string.find(ln, pat, 1, true) then
                for k = math.max(1, i - (beforeCtx or 2)), math.min(#lines, i + (afterCtx or 4)) do
                    keep[k] = true
                end
                break
            end
        end
    end
    add("\n=== MATCH: " .. inst:GetFullName() .. " ===")
    local n, prev = 0, -10
    for i = 1, #lines do
        if keep[i] then
            if i > prev + 1 and prev > 0 then add("  ...") end
            add(string.format("%d: %s", i, lines[i]))
            prev = i
            n = n + 1
            if n >= (maxOut or 90) then add("... (cap)"); break end
        end
    end
end

add("=== PROBE 4: EXACT CALLS & WORLD LAYOUT ===")

-- 1) World.Areas & GuardAreas layout
local world = Workspace:FindFirstChild("World")
local areas = world and world:FindFirstChild("Areas")
if areas then
    add("\n-- Workspace.World.Areas --")
    for _, c in ipairs(areas:GetChildren()) do
        if c:IsA("BasePart") then
            add(string.format("  %s <BasePart> Pos=(%.1f,%.1f,%.1f) Size=(%.1f,%.1f,%.1f)", c.Name, c.Position.X, c.Position.Y, c.Position.Z, c.Size.X, c.Size.Y, c.Size.Z))
        else
            add("  " .. c.Name .. " <" .. c.ClassName .. "> kids=" .. tostring(#c:GetChildren()))
            if c.Name == "GuardAreas" then
                for _, ga in ipairs(c:GetChildren()) do
                    local okP, cf = pcall(function() return (ga :: any):GetPivot() end)
                    local posStr = okP and string.format("(%.1f,%.1f,%.1f)", cf.Position.X, cf.Position.Y, cf.Position.Z) or "?"
                    add("    [AREA] " .. ga.Name .. " Pivot=" .. posStr)
                end
            end
        end
    end
end

local cg = ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game")
local cl = ReplicatedStorage:FindFirstChild("Client")
local plotsCtrl = cg and cg:FindFirstChild("Plots")

-- 2) Exact remote calls in EggState (lines 285..520)
if cl then
    dumpRange(cl:FindFirstChild("EggState"), 285, 480)
    dumpMatches(cl:FindFirstChild("PlotState"), { "ResolveLocalSlot", "LocalPlot", "GetSlot", "Owner", "PetArea", "StarterPen", "Plot" }, 1, 5, 650, 85)
end

-- 3) AreaEggsController trigger block (300..355) & placed/hatch scripts
if cg then
    dumpRange(cg:FindFirstChild("AreaEggsController"), 300, 355)
    local aec = cg:FindFirstChild("AreaEggsController")
    if aec then
        dumpMatches(aec:FindFirstChild("NestResolver"), { "function", "Slot", "Area", "World" }, 0, 5, 1, 50)
    end
end

-- 4) ActiveAssetsController (placed eggs hatch + coins gather!) & TreadmillStaticController
if plotsCtrl then
    dumpMatches(plotsCtrl:FindFirstChild("ActiveAssetsController"), { "CoinsGathered", "AskHatch", "AskFinishHatch", "AskPlaceEgg", "ProximityPrompt", "Triggered", "Touched", "FireServer", "InvokeServer" }, 2, 5, 1, 110)
    dumpMatches(plotsCtrl:FindFirstChild("TreadmillStaticController"), { "AskWearStill", "AskDoff", "SpeedGained", "Treadmill", "Triggered", "Touched", "FireServer", "InvokeServer" }, 2, 5, 1, 80)
end

-- 5) Find any other scripts using CoinsGathered, AskPlaceEgg, AskWearStill, WearBest
if type(getscripts) == "function" and type(getscriptbytecode) == "function" then
    local kws = { "CoinsGathered", "AskPlaceEgg", "AskHatch", "AskWearStill", "WearBest", "AskSell", "OfferFullSatchelSale" }
    local okS, scripts = pcall(getscripts)
    if okS and type(scripts) == "table" then
        local done = {}
        for _, s in ipairs(scripts) do
            if totalBytes >= MAX_BYTES then break end
            if typeof(s) == "Instance" and (s:IsA("LocalScript") or s:IsA("ModuleScript")) then
                local full = ""
                pcall(function() full = s:GetFullName() end)
                local lf = string.lower(full)
                if not done[full] and not string.find(lf, "playermodule") and not string.find(lf, "chat") and not string.find(lf, "rbx") and not string.find(lf, "shared.remotes") and not string.find(lf, "eggstate") and not string.find(lf, "activeassetscontroller") then
                    local okB, bc = pcall(getscriptbytecode, s)
                    if okB and type(bc) == "string" then
                        for _, kw in ipairs(kws) do
                            if string.find(bc, kw, 1, true) then
                                done[full] = true
                                dumpMatches(s, { kw, "FireServer", "InvokeServer" }, 2, 4, 1, 45)
                                break
                            end
                        end
                    end
                end
            end
        end
    end
end

local report = table.concat(out, "\n")
if type(writefile) == "function" then pcall(writefile, "lamatanza_stealanegg_probe4.txt", report) end
local okClip = (type(setclipboard) == "function") and pcall(setclipboard, report) or false
local msg = string.format("PROBE 4 OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_probe4.txt")
print(msg)
showBanner(msg)
