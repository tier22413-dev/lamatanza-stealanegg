--!nonstrict
-- probe_ac.lua - 100% PASSIVE Anti-Cheat & Security Inspector (NO movement/UI/remote triggers!)
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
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
    if not inst or not inst:IsA("LuaSourceContainer") then return end
    local ok, src = pcall(decompile, inst)
    if not ok or type(src) ~= "string" then
        add("[DECOMPILE_FAIL] " .. inst:GetFullName())
        return
    end
    add("\n=== FULL: " .. inst:GetFullName() .. " ===")
    local lines = string.split(src, "\n")
    for i = 1, math.min(#lines, maxL or 110) do
        add(string.format("%d: %s", i, lines[i]))
    end
    if #lines > (maxL or 110) then add("... (+" .. tostring(#lines - (maxL or 110)) .. " lines)") end
end

add("=== PROBE AC: STEAL AN EGG SECURITY & ANTI-CHEAT ===")

-- 1) List scripts in ReplicatedFirst, PlayerScripts, Character, StarterPlayer
add("\n-- Client Script Locations --")
local containers = {
    { name = "ReplicatedFirst", inst = ReplicatedFirst },
    { name = "PlayerScripts", inst = lp and lp:FindFirstChild("PlayerScripts") },
    { name = "Character", inst = lp and lp.Character },
    { name = "StarterPlayerScripts", inst = StarterPlayer:FindFirstChild("StarterPlayerScripts") },
}
for _, c in ipairs(containers) do
    if c.inst then
        local list = {}
        for _, d in ipairs(c.inst:GetDescendants()) do
            if d:IsA("LocalScript") or d:IsA("ModuleScript") then
                local fn = d:GetFullName()
                local lf = string.lower(fn)
                if not string.find(lf, "playermodule") and not string.find(lf, "chat") and not string.find(lf, "rbx") then
                    table.insert(list, d.Name .. "<" .. d.ClassName .. ">")
                end
            end
        end
        add("  " .. c.name .. " (" .. tostring(#list) .. "): " .. table.concat(list, ", "))
    end
end

-- 2) Dump known integrity / anti-cheat / strike / barrier modules
if type(decompile) == "function" then
    local targets = {
        ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Types") and ReplicatedStorage.Shared.Types:FindFirstChild("CharacterIntegrity"),
        ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Util") and ReplicatedStorage.Shared.Util:FindFirstChild("SafeZoneBarriers"),
        ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Util") and ReplicatedStorage.Shared.Util:FindFirstChild("GuardEscape"),
        ReplicatedStorage:FindFirstChild("Client") and ReplicatedStorage.Client:FindFirstChild("HiddenUIHandler"),
        ReplicatedStorage:FindFirstChild("Client") and ReplicatedStorage.Client:FindFirstChild("ToolGameplayGuard"),
        ReplicatedStorage:FindFirstChild("CmdrClient") and ReplicatedStorage.CmdrClient:FindFirstChild("Commands") and ReplicatedStorage.CmdrClient.Commands:FindFirstChild("testCheatRun"),
        ReplicatedStorage:FindFirstChild("CmdrClient") and ReplicatedStorage.CmdrClient:FindFirstChild("Commands") and ReplicatedStorage.CmdrClient.Commands:FindFirstChild("getStrikes"),
        ReplicatedStorage:FindFirstChild("CmdrClient") and ReplicatedStorage.CmdrClient:FindFirstChild("Commands") and ReplicatedStorage.CmdrClient.Commands:FindFirstChild("addStrike"),
        ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game") and ReplicatedStorage.Controllers.Game:FindFirstChild("CustomRespawnController"),
        ReplicatedStorage:FindFirstChild("UserGenerated") and ReplicatedStorage.UserGenerated:FindFirstChild("Observability") and ReplicatedStorage.UserGenerated.Observability:FindFirstChild("Motion"),
        ReplicatedStorage:FindFirstChild("UserGenerated") and ReplicatedStorage.UserGenerated:FindFirstChild("Observability") and ReplicatedStorage.UserGenerated.Observability:FindFirstChild("Uplink"),
    }
    for _, t in ipairs(targets) do
        if t then dumpFull(t, 85) end
    end
end

-- 3) Scan ALL scripts for BAC / 4512 / Strike / Cheat / AntiCheat / BodyVelocity / WalkSpeed
if type(getscripts) == "function" and type(getscriptbytecode) == "function" then
    local okS, scripts = pcall(getscripts)
    if okS and type(scripts) == "table" then
        add("\n-- BYTECODE AC KEYWORD SCAN (total=" .. tostring(#scripts) .. ") --")
        local acKeys = { "BAC", "4512", "Strike", "Cheat", "Kick", "Tamper", "BodyVelocity", "BodyGyro", "LinearVelocity", "gethui", "AntiCheat" }
        for _, s in ipairs(scripts) do
            if totalBytes >= MAX_BYTES then break end
            if typeof(s) == "Instance" and (s:IsA("LocalScript") or s:IsA("ModuleScript")) then
                local full = ""
                pcall(function() full = s:GetFullName() end)
                local lf = string.lower(full)
                if not string.find(lf, "playermodule") and not string.find(lf, "chat") and not string.find(lf, "rbx") and not string.find(lf, "cmdrclient") then
                    local okB, bc = pcall(getscriptbytecode, s)
                    if okB and type(bc) == "string" then
                        local hits = {}
                        for _, kw in ipairs(acKeys) do
                            if string.find(bc, kw, 1, true) then table.insert(hits, kw) end
                        end
                        if #hits > 0 then
                            add("  [HIT " .. table.concat(hits, ",") .. "] " .. full)
                        end
                    end
                end
            end
        end
    end
end

local report = table.concat(out, "\n")
if type(writefile) == "function" then pcall(writefile, "lamatanza_stealanegg_ac.txt", report) end
local okClip = (type(setclipboard) == "function") and pcall(setclipboard, report) or false
local msg = string.format("PROBE AC OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_ac.txt")
print(msg)
showBanner(msg)
