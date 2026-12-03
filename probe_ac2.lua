--!nonstrict
-- probe_ac2.lua - Inspects Kernel, UserGenerated, Character scripts, Environment, Cmdr strikes, SafeZoneBarriers
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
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

local function dumpFull(inst, maxL)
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
    for i = 1, math.min(#lines, maxL or 120) do
        add(string.format("%d: %s", i, lines[i]))
    end
    if #lines > (maxL or 120) then add("... (+" .. tostring(#lines - (maxL or 120)) .. " lines)") end
end

add("=== PROBE AC2: DEEP CLIENT & ANTICHEAT CHECK ===")

local ps = lp and lp:FindFirstChild("PlayerScripts")
local ch = lp and lp.Character

dumpFull(ReplicatedFirst:FindFirstChild("UserGenerated"), 90)
if ps then dumpFull(ps:FindFirstChild("Kernel"), 100) end
if ch then
    dumpFull(ch:FindFirstChild("AntiCollisionHighSeedPushBack"), 90)
    dumpFull(ch:FindFirstChild("FixCollisions"), 70)
end

local sh = ReplicatedStorage:FindFirstChild("Shared")
if sh then
    local mods = sh:FindFirstChild("Modules")
    if mods then dumpFull(mods:FindFirstChild("Environment"), 90) end
    local util = sh:FindFirstChild("Util")
    if util then dumpFull(util:FindFirstChild("SafeZoneBarriers"), 120) end
end

local cl = ReplicatedStorage:FindFirstChild("Client")
if cl then
    dumpFull(cl:FindFirstChild("HiddenUIHandler"), 70)
    dumpFull(cl:FindFirstChild("ToolGameplayGuard"), 70)
end

local cmdr = ReplicatedStorage:FindFirstChild("CmdrClient") and ReplicatedStorage.CmdrClient:FindFirstChild("Commands")
if cmdr then
    dumpFull(cmdr:FindFirstChild("testCheatRun"), 60)
    dumpFull(cmdr:FindFirstChild("getStrikes"), 60)
    dumpFull(cmdr:FindFirstChild("addStrike"), 60)
end

local report = table.concat(out, "\n")
if type(writefile) == "function" then pcall(writefile, "lamatanza_stealanegg_ac2.txt", report) end
local okClip = (type(setclipboard) == "function") and pcall(setclipboard, report) or false
local msg = string.format("PROBE AC2 OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_ac2.txt")
print(msg)
showBanner(msg)
