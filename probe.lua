--!nonstrict
-- probe.lua - Zero-Yield Inspector para STEAL AN EGG (Potassium)
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer

local out = {}
local function add(s)
    table.insert(out, tostring(s))
end

local function attrsStr(inst)
    local ok, attrs = pcall(function() return inst:GetAttributes() end)
    if not ok or type(attrs) ~= "table" then return "{}" end
    local parts = {}
    for k, v in pairs(attrs) do
        table.insert(parts, tostring(k) .. "=" .. tostring(v))
    end
    if #parts == 0 then return "{}" end
    return "{" .. table.concat(parts, ", ") .. "}"
end

local function showBanner(msg)
    pcall(function()
        local sg = Instance.new("ScreenGui")
        sg.Name = "LMProbeBanner"
        sg.DisplayOrder = 999999
        sg.ResetOnSpawn = false
        local okH, h = pcall(function() return gethui and gethui() end)
        if okH and h then
            sg.Parent = h
        else
            sg.Parent = lp and lp:FindFirstChildOfClass("PlayerGui")
        end
        local f = Instance.new("Frame")
        f.Size = UDim2.fromOffset(540, 34)
        f.Position = UDim2.new(0.5, -270, 0, 18)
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
        task.delay(6, function() pcall(function() sg:Destroy() end) end)
    end)
end

add("=== LA MATANZA PROBE: STEAL AN EGG (ZERO-YIELD) ===")
add("PlaceId=" .. tostring(game.PlaceId) .. " | JobId=" .. tostring(game.JobId))

-- 1) LocalPlayer stats, attributes, tools y PlayerGui
if lp then
    add("\n-- LocalPlayer Attrs -- " .. attrsStr(lp))
    local ls = lp:FindFirstChild("leaderstats")
    if ls then
        local stats = {}
        for _, v in ipairs(ls:GetChildren()) do
            local val = pcall(function() return v.Value end) and tostring(v.Value) or "?"
            table.insert(stats, v.Name .. "=" .. val)
        end
        add("-- leaderstats -- " .. table.concat(stats, ", "))
    end
    local char = lp.Character
    if char then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        add("-- Character -- Pos=" .. (hrp and tostring(hrp.Position) or "?")
            .. " WalkSpeed=" .. (hum and tostring(hum.WalkSpeed) or "?")
            .. " attrs=" .. attrsStr(char))
    end
    local bp = lp:FindFirstChildOfClass("Backpack")
    if bp then
        local tools = {}
        for _, t in ipairs(bp:GetChildren()) do table.insert(tools, t.Name .. "<" .. t.ClassName .. ">") end
        add("-- Backpack -- " .. table.concat(tools, ", "))
    end
    local pg = lp:FindFirstChildOfClass("PlayerGui")
    if pg then
        local guis = {}
        for _, g in ipairs(pg:GetChildren()) do table.insert(guis, g.Name .. "<" .. g.ClassName .. ">") end
        add("-- PlayerGui (" .. tostring(#guis) .. ") -- " .. table.concat(guis, ", "))
    end
end

-- 2) Workspace top-level + muestra de hijos importantes (Eggs / Bases / Biomes / Guards)
add("\n-- Workspace Children --")
for _, child in ipairs(Workspace:GetChildren()) do
    add("  " .. child.Name .. " <" .. child.ClassName .. "> kids=" .. tostring(#child:GetChildren()) .. " attrs=" .. attrsStr(child))
    local ln = string.lower(child.Name)
    if string.find(ln, "egg") or string.find(ln, "base") or string.find(ln, "plot")
        or string.find(ln, "biome") or string.find(ln, "zone") or string.find(ln, "guard")
        or string.find(ln, "nest") or string.find(ln, "tread") or string.find(ln, "fuse") then
        local sub = child:GetChildren()
        for i = 1, math.min(#sub, 6) do
            local s = sub[i]
            add("    -> " .. s.Name .. " <" .. s.ClassName .. "> kids=" .. tostring(#s:GetChildren()) .. " attrs=" .. attrsStr(s))
        end
    end
end

-- 3) Sample de ProximityPrompts activos en Workspace (primeros 15)
add("\n-- Sample ProximityPrompts (max 15) --")
local pCount = 0
for _, d in ipairs(Workspace:GetDescendants()) do
    if d:IsA("ProximityPrompt") then
        pCount = pCount + 1
        if pCount <= 15 then
            add("  [PROMPT] " .. d:GetFullName() .. " Action='" .. tostring(d.ActionText) .. "' Obj='" .. tostring(d.ObjectText) .. "' Dist=" .. tostring(d.MaxActivationDistance) .. " attrs=" .. attrsStr(d))
        end
    end
end
add("Total ProximityPrompts=" .. tostring(pCount))

-- 4) ReplicatedStorage: Remotes y Modules
add("\n-- ReplicatedStorage Remotes & Modules --")
local remoteCount = 0
for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
    if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("UnreliableRemoteEvent") then
        remoteCount = remoteCount + 1
        add("  [REMOTE] " .. d:GetFullName() .. " <" .. d.ClassName .. ">")
    elseif d:IsA("ModuleScript") and #d:GetFullName() < 120 then
        add("  [MOD] " .. d:GetFullName())
    end
end
add("Total Remotes=" .. tostring(remoteCount))

-- 5) Bytecode pre-filtered decompile (solo scripts relevantes del juego)
local keywords = { "FireServer", "InvokeServer", "Egg", "Steal", "Hatch", "Base", "Pen", "Treadmill", "Fuse", "Mutation", "Guard", "Biome", "Speed" }
if type(decompile) == "function" and type(getscripts) == "function" then
    local okS, scripts = pcall(getscripts)
    scripts = (okS and type(scripts) == "table") and scripts or {}
    add("\n-- DECOMPILE (scripts scanned=" .. tostring(#scripts) .. ") --")
    local matched = 0
    for _, s in ipairs(scripts) do
        if matched >= 12 then break end
        if typeof(s) == "Instance" and (s:IsA("LocalScript") or s:IsA("ModuleScript")) then
            local full = ""
            pcall(function() full = s:GetFullName() end)
            local lf = string.lower(full)
            if not string.find(lf, "playermodule") and not string.find(lf, "chat") and not string.find(lf, "rbx") and not string.find(lf, "bubble") then
                local hitKw = nil
                if type(getscriptbytecode) == "function" then
                    local okB, bc = pcall(getscriptbytecode, s)
                    if okB and type(bc) == "string" then
                        for _, kw in ipairs(keywords) do
                            if string.find(bc, kw, 1, true) then
                                hitKw = kw
                                break
                            end
                        end
                    end
                end
                if hitKw then
                    local okD, src = pcall(decompile, s)
                    if okD and type(src) == "string" and #src > 0 then
                        matched = matched + 1
                        add("\n=== [" .. hitKw .. "] " .. full .. " ===")
                        local slines = string.split(src, "\n")
                        local maxL = math.min(#slines, 65)
                        for idx = 1, maxL do
                            add(string.format("L%d: %s", idx, slines[idx]))
                        end
                        if #slines > maxL then
                            add("... (" .. tostring(#slines - maxL) .. " lineas mas)")
                        end
                    end
                end
            end
        end
    end
    add("Matched=" .. tostring(matched))
else
    add("\ndecompile() / getscripts() no disponible en este ejecutor")
end

local report = table.concat(out, "\n")
if type(writefile) == "function" then
    pcall(writefile, "lamatanza_stealanegg_probe.txt", report)
end
local okClip = false
if type(setclipboard) == "function" then
    okClip = pcall(setclipboard, report)
end

local msg = string.format("LA MATANZA STEAL AN EGG PROBE OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_probe.txt")
print(msg)
showBanner(msg)
