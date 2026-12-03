--!nonstrict
-- probe_mechanics.lua - Passive reader for SafeZoneBarriers, GuardEscape, and Plot TouchTransmitters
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

local function dumpRange(inst, a, b)
    if not inst or not inst:IsA("LuaSourceContainer") then return end
    local ok, src = pcall(decompile, inst)
    if not ok or type(src) ~= "string" then return end
    local lines = string.split(src, "\n")
    add("\n=== " .. inst:GetFullName() .. " [" .. a .. ".." .. math.min(b, #lines) .. "/" .. #lines .. "] ===")
    for i = math.max(1, a), math.min(#lines, b) do
        add(string.format("%d: %s", i, lines[i]))
    end
end

add("=== PROBE MECHANICS ===")

-- 1) My Plot TouchTransmitters & ProximityPrompts
pcall(function()
    local PlotState = require(ReplicatedStorage.Client.PlotState)
    local plot = PlotState.ResolvePlot and PlotState.ResolvePlot()
    add("\n-- My Plot: " .. tostring(plot and plot:GetFullName()) .. " --")
    if plot then
        for _, d in ipairs(plot:GetDescendants()) do
            if d:IsA("TouchTransmitter") and d.Parent then
                add("  [TOUCH] " .. d.Parent:GetFullName() .. " Pos=" .. tostring((d.Parent :: BasePart).Position))
            elseif d:IsA("ProximityPrompt") then
                add("  [PROMPT] " .. d:GetFullName() .. " Action='" .. tostring(d.ActionText) .. "'")
            end
        end
    end
end)

-- 2) SafeZoneBarriers (120..330) + GuardEscape + GuardAreaGeometry + AreaEggCycle
local sh = ReplicatedStorage:FindFirstChild("Shared")
if sh then
    local util = sh:FindFirstChild("Util")
    local utils = sh:FindFirstChild("Utils")
    if util then
        dumpRange(util:FindFirstChild("SafeZoneBarriers"), 121, 330)
        dumpRange(util:FindFirstChild("GuardAreaGeometry"), 1, 140)
    end
    if utils then
        dumpRange(utils:FindFirstChild("GuardEscape"), 1, 140)
    end
end

-- 3) AreaConfigs required speeds (first 6 areas)
pcall(function()
    local Areas = require(ReplicatedStorage.Data.Areas)
    add("\n-- Areas Data --")
    local list = Areas.AREAS or Areas.Configs or Areas
    if type(list) == "table" then
        for k, v in pairs(list) do
            if type(v) == "table" then
                add(string.format("  %s: ReqSpeed=%s Pos=%s", tostring(k), tostring(v.RequiredSpeed or v.SpeedRequirement or v.MinSpeed or "?"), tostring(v.Position or v.Center or "?")))
            end
        end
    end
end)

local report = table.concat(out, "\n")
if type(writefile) == "function" then pcall(writefile, "lamatanza_stealanegg_mech.txt", report) end
local okClip = (type(setclipboard) == "function") and pcall(setclipboard, report) or false
local msg = string.format("PROBE MECH OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_mech.txt")
print(msg)
showBanner(msg)
