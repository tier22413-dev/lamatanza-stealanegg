--!nonstrict
-- probe3.lua - Deep Remote Signatures, Anti-TP & Mechanics Extractor for STEAL AN EGG
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local Players = game:GetService("Players")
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

local function dumpFull(inst, maxLines)
    if not inst or not inst:IsA("LuaSourceContainer") then
        add("[MISSING] " .. tostring(inst))
        return
    end
    local ok, src = pcall(decompile, inst)
    if not ok or type(src) ~= "string" then
        add("[DECOMPILE_FAIL] " .. inst:GetFullName())
        return
    end
    add("\n=== FULL: " .. inst:GetFullName() .. " ===")
    local lines = string.split(src, "\n")
    for i = 1, math.min(#lines, maxLines or 160) do
        add(string.format("%d: %s", i, lines[i]))
    end
    if #lines > (maxLines or 160) then
        add("... (+" .. tostring(#lines - (maxLines or 160)) .. " lines)")
    end
end

local function dumpSnippets(inst, patterns, maxOutLines)
    if not inst or not inst:IsA("LuaSourceContainer") then return end
    local ok, src = pcall(decompile, inst)
    if not ok or type(src) ~= "string" then return end
    local lines = string.split(src, "\n")
    local keep = {}
    for i, ln in ipairs(lines) do
        for _, pat in ipairs(patterns) do
            if string.find(ln, pat, 1, true) then
                for k = math.max(1, i - 1), math.min(#lines, i + 3) do
                    keep[k] = true
                end
                break
            end
        end
    end
    local count = 0
    add("\n=== SNIP: " .. inst:GetFullName() .. " (lines=" .. tostring(#lines) .. ") ===")
    local prev = -10
    for i = 1, #lines do
        if keep[i] then
            if i > prev + 1 and prev > 0 then add("  ...") end
            add(string.format("%d: %s", i, lines[i]))
            prev = i
            count = count + 1
            if count >= (maxOutLines or 80) then
                add("... (snippet cap)")
                break
            end
        end
    end
end

add("=== PROBE 3: STEAL AN EGG SIGNATURES & ANTI-TP ===")

local cg = ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game")
local cl = ReplicatedStorage:FindFirstChild("Client")
local sh = ReplicatedStorage:FindFirstChild("Shared")

-- 1) Anti-TP full check
if cg then
    dumpFull(cg:FindFirstChild("ObbyAntiTPClientController"), 140)
    local ga = cg:FindFirstChild("GuardAreasController")
    if ga then
        dumpSnippets(ga:FindFirstChild("ForestGuardRuntime"), { "FireServer", "InvokeServer", "Strike", "Rouse", "Attack", "Wake", "Distance", "Speed", "function " }, 75)
        dumpSnippets(ga:FindFirstChild("GuardComponent"), { "FireServer", "InvokeServer", "Attack", "Hit", "Touched", "Magnitude", "function " }, 75)
    end
    local aec = cg:FindFirstChild("AreaEggsController")
    if aec then
        dumpSnippets(aec, { "AskFieldEgg", "AskPlace", "AskHatch", "Triggered", "Prompt", "Carry", "Drop", "Remotes", "EggState" }, 110)
    end
end

-- 2) EggState & PlotState remote calls
if cl then
    dumpSnippets(cl:FindFirstChild("EggState"), { "EggWorld", "InvokeServer", "FireServer", "function ", "Carry", "Place", "Hatch", "Skip" }, 110)
    dumpSnippets(cl:FindFirstChild("PlotState"), { "LocalPlot", "Homestead", "PenRoster", "InvokeServer", "FireServer", "function ", "Coins", "Owner" }, 95)
end

-- 3) Scan ALL scripts for specific core mechanics (CoinsGathered, Treadmill, WearBest, BaseUpgrade, Carry/Place/Hatch)
local byteKeywords = {
    "AskFieldEggCarry",
    "AskPlaceEgg",
    "AskHatch",
    "CoinsGathered",
    "AskWearStill",
    "AskTierRaise",
    "WearBest",
    "AskBaseTierRaise",
    "ForestStrike",
}

if type(getscripts) == "function" and type(getscriptbytecode) == "function" then
    local okS, scripts = pcall(getscripts)
    if okS and type(scripts) == "table" then
        add("\n-- BYTECODE MATCHES ACROSS CLIENT SCRIPTS --")
        local seen = {}
        local hits = 0
        for _, s in ipairs(scripts) do
            if hits >= 12 or totalBytes >= MAX_BYTES then break end
            if typeof(s) == "Instance" and (s:IsA("LocalScript") or s:IsA("ModuleScript")) then
                local full = ""
                pcall(function() full = s:GetFullName() end)
                local lf = string.lower(full)
                if not seen[full] and not string.find(lf, "playermodule") and not string.find(lf, "chat") and not string.find(lf, "rbx") and not string.find(lf, "shared.remotes") then
                    local okB, bc = pcall(getscriptbytecode, s)
                    if okB and type(bc) == "string" then
                        for _, kw in ipairs(byteKeywords) do
                            if string.find(bc, kw, 1, true) then
                                seen[full] = true
                                hits = hits + 1
                                dumpSnippets(s, { kw, "FireServer", "InvokeServer", "Triggered", "Touched", "Prompt", "function " }, 45)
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
if type(writefile) == "function" then pcall(writefile, "lamatanza_stealanegg_probe3.txt", report) end
local okClip = (type(setclipboard) == "function") and pcall(setclipboard, report) or false
local msg = string.format("PROBE 3 OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_probe3.txt")
print(msg)
showBanner(msg)
