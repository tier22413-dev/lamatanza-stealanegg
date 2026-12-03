--!nonstrict
-- probe2_decompile.lua - Targeted Decompile & Plot/Egg/Guard Inspector for STEAL AN EGG
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer

local out = {}
local function add(s) table.insert(out, tostring(s)) end

local function attrsStr(inst)
    local ok, attrs = pcall(function() return inst:GetAttributes() end)
    if not ok or type(attrs) ~= "table" then return "{}" end
    local parts = {}
    for k, v in pairs(attrs) do table.insert(parts, tostring(k) .. "=" .. tostring(v)) end
    return #parts == 0 and "{}" or ("{" .. table.concat(parts, ", ") .. "}")
end

local function dumpTree(inst, depth, maxDepth, limitRef)
    if depth > maxDepth or limitRef.n <= 0 then return end
    limitRef.n = limitRef.n - 1
    local indent = string.rep("  ", depth)
    local extra = ""
    if inst:IsA("BasePart") then
        extra = string.format(" Pos=(%.1f,%.1f,%.1f) Size=(%.1f,%.1f,%.1f)", inst.Position.X, inst.Position.Y, inst.Position.Z, inst.Size.X, inst.Size.Y, inst.Size.Z)
    elseif inst:IsA("ProximityPrompt") then
        extra = string.format(" Action='%s' Obj='%s' Dist=%.1f", tostring(inst.ActionText), tostring(inst.ObjectText), inst.MaxActivationDistance)
    elseif inst:IsA("ValueBase") then
        pcall(function() extra = " Val=" .. tostring((inst :: any).Value) end)
    end
    add(indent .. inst.Name .. " <" .. inst.ClassName .. ">" .. extra .. " attrs=" .. attrsStr(inst))
    for _, c in ipairs(inst:GetChildren()) do
        dumpTree(c, depth + 1, maxDepth, limitRef)
    end
end

add("=== PROBE 2: STEAL AN EGG CORE INTERNALS ===")

-- 1) Inspect Plots (find which one is ours and dump 1 plot tree)
local plots = Workspace:FindFirstChild("Plots")
if plots then
    add("\n-- Plots --")
    local dumpedOne = false
    for _, p in ipairs(plots:GetChildren()) do
        local ownerInfo = ""
        for _, d in ipairs(p:GetDescendants()) do
            if (d:IsA("StringValue") or d:IsA("IntValue") or d:IsA("ObjectValue")) and string.find(string.lower(d.Name), "owner") then
                pcall(function() ownerInfo = ownerInfo .. " " .. d.Name .. "=" .. tostring((d :: any).Value) end)
            end
        end
        add("  Plot " .. p.Name .. " attrs=" .. attrsStr(p) .. ownerInfo)
        if not dumpedOne and (ownerInfo ~= "" or tonumber(p.Name) == 5) then
            dumpedOne = true
            dumpTree(p, 2, 4, { n = 60 })
        end
    end
end

-- 2) Sample AreaEggSlotsClient (first 3 children)
local slots = Workspace:FindFirstChild("AreaEggSlotsClient")
if slots then
    add("\n-- AreaEggSlotsClient sample (total=" .. tostring(#slots:GetChildren()) .. ") --")
    local ch = slots:GetChildren()
    for i = 1, math.min(#ch, 3) do
        dumpTree(ch[i], 1, 3, { n = 25 })
    end
end

-- 3) Sample PlacedEggRenders (first 2 children)
local placed = Workspace:FindFirstChild("PlacedEggRenders")
if placed then
    add("\n-- PlacedEggRenders sample (total=" .. tostring(#placed:GetChildren()) .. ") --")
    local ch = placed:GetChildren()
    for i = 1, math.min(#ch, 2) do
        dumpTree(ch[i], 1, 3, { n = 20 })
    end
end

-- 4) Decompile exact target modules
local targets = {
    ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game") and ReplicatedStorage.Controllers.Game:FindFirstChild("AreaEggsController"),
    ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game") and ReplicatedStorage.Controllers.Game:FindFirstChild("GuardAreasController"),
    ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game") and ReplicatedStorage.Controllers.Game:FindFirstChild("UpgradesPadsController"),
    ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game") and ReplicatedStorage.Controllers.Game:FindFirstChild("FuseMachineController"),
    ReplicatedStorage:FindFirstChild("Controllers") and ReplicatedStorage.Controllers:FindFirstChild("Game") and ReplicatedStorage.Controllers.Game:FindFirstChild("AntiAFKController"),
    ReplicatedStorage:FindFirstChild("Client") and ReplicatedStorage.Client:FindFirstChild("PlotState"),
    ReplicatedStorage:FindFirstChild("Client") and ReplicatedStorage.Client:FindFirstChild("EggState"),
    ReplicatedStorage:FindFirstChild("Client") and ReplicatedStorage.Client:FindFirstChild("BaseUpgrade"),
    ReplicatedStorage:FindFirstChild("Client") and ReplicatedStorage.Client:FindFirstChild("SpawnLock"),
    ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Remotes"),
    ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Modules") and ReplicatedStorage.Shared.Modules:FindFirstChild("GuardAreas") and ReplicatedStorage.Shared.Modules.GuardAreas:FindFirstChild("GuardComponent"),
    ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Modules") and ReplicatedStorage.Shared.Modules:FindFirstChild("GuardAreas") and ReplicatedStorage.Shared.Modules.GuardAreas:FindFirstChild("GuardChasePolicy"),
    ReplicatedStorage:FindFirstChild("Shared") and ReplicatedStorage.Shared:FindFirstChild("Util") and ReplicatedStorage.Shared.Util:FindFirstChild("WalkSpeedGovernor"),
}

if type(decompile) == "function" then
    for _, mod in ipairs(targets) do
        if mod and mod:IsA("LuaSourceContainer") then
            local okD, src = pcall(decompile, mod)
            if okD and type(src) == "string" then
                add("\n=== MOD: " .. mod:GetFullName() .. " ===")
                local lines = string.split(src, "\n")
                local maxL = math.min(#lines, 110)
                for i = 1, maxL do
                    add(string.format("%d: %s", i, lines[i]))
                end
                if #lines > maxL then
                    add("... (truncated " .. tostring(#lines - maxL) .. " lines)")
                end
            else
                add("\n=== MOD FAILED: " .. mod:GetFullName() .. " ===")
            end
        end
    end
end

local report = table.concat(out, "\n")
if type(writefile) == "function" then pcall(writefile, "lamatanza_stealanegg_probe2.txt", report) end
local okClip = (type(setclipboard) == "function") and pcall(setclipboard, report) or false
print(string.format("PROBE 2 OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_probe2.txt"))
