--!nonstrict
-- probe5_runtime.lua - Live State Tables (EggState, PlotState, Save, PlantEgg, Coins)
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

local function dumpVal(v, depth)
    depth = depth or 0
    local t = typeof(v)
    if t ~= "table" then
        return tostring(v)
    end
    if depth >= 2 then return "{...}" end
    local parts = {}
    local n = 0
    for k, val in pairs(v) do
        n = n + 1
        if n > 14 then table.insert(parts, "...(+more)"); break end
        table.insert(parts, tostring(k) .. "=" .. dumpVal(val, depth + 1))
    end
    return "{" .. table.concat(parts, ", ") .. "}"
end

add("=== PROBE 5: LIVE RUNTIME & PLACE/COIN LOGIC ===")

-- 1) Live require(EggState)
pcall(function()
    local EggState = require(ReplicatedStorage.Client.EggState)
    local keys = {}
    for k, v in pairs(EggState) do table.insert(keys, tostring(k) .. ":" .. typeof(v)) end
    table.sort(keys)
    add("\n-- EggState exports -- " .. table.concat(keys, ", "))
    local f = EggState.ReadFieldEggs()
    add("-- FieldEggs count=" .. tostring(f and f.Records and #f.Records or 0) .. " --")
    if f and f.Records then
        for i = 1, math.min(3, #f.Records) do
            add("  [" .. i .. "] " .. dumpVal(f.Records[i], 0))
        end
    end
    local o = EggState.ReadOwnedEggs()
    add("-- OwnedEggs rows=" .. tostring(o and #o or 0) .. " --")
    if o then
        for _, row in ipairs(o) do
            if row.OwnerUserId == lp.UserId then
                local cnt = 0
                for uid, rec in pairs(row.Records or {}) do
                    cnt = cnt + 1
                    if cnt <= 3 then add("  [MINE " .. tostring(uid) .. "] " .. dumpVal(rec, 0)) end
                end
                add("  My total owned/placed eggs=" .. tostring(cnt))
            end
        end
    end
end)

-- 2) Live require(PlotState) & Save
pcall(function()
    local PlotState = require(ReplicatedStorage.Client.PlotState)
    local keys = {}
    for k, v in pairs(PlotState) do table.insert(keys, tostring(k) .. ":" .. typeof(v)) end
    table.sort(keys)
    add("\n-- PlotState exports -- " .. table.concat(keys, ", "))
    if type(PlotState.ResolveLocalSlot) == "function" then
        add("  ResolveLocalSlot()=" .. tostring(PlotState.ResolveLocalSlot()))
    end
end)

pcall(function()
    local Save = require(ReplicatedStorage.Shared.Save)
    local sk = {}
    for k, v in pairs(Save) do table.insert(sk, tostring(k) .. ":" .. typeof(v)) end
    add("\n-- Save exports -- " .. table.concat(sk, ", "))
    local data = Save.Get and Save.Get(lp) or (Save.Await and Save.Await(lp))
    if type(data) == "table" then
        local dkeys = {}
        for k, v in pairs(data) do
            table.insert(dkeys, tostring(k) .. "=" .. (type(v) == "table" and ("table(#" .. tostring(#v) .. ")") or tostring(v)))
        end
        table.sort(dkeys)
        add("  SaveData keys: " .. table.concat(dkeys, ", "))
    end
end)

-- 3) Find PlantEgg callers and ActiveAssetsController coin collection + hatch trigger
if type(getscripts) == "function" and type(getscriptbytecode) == "function" and type(decompile) == "function" then
    local kws = { "PlantEgg", "BeginHatch", "FinishHatch", "CoinsGathered", "CollectCoins", "PadTouched", "EggPlacement" }
    local okS, scripts = pcall(getscripts)
    if okS and type(scripts) == "table" then
        local seen = {}
        for _, s in ipairs(scripts) do
            if totalBytes >= MAX_BYTES then break end
            if typeof(s) == "Instance" and (s:IsA("LocalScript") or s:IsA("ModuleScript")) then
                local full = ""
                pcall(function() full = s:GetFullName() end)
                local lf = string.lower(full)
                if not seen[full] and not string.find(lf, "playermodule") and not string.find(lf, "chat") and not string.find(lf, "rbx") and not string.find(lf, "eggstate") then
                    local okB, bc = pcall(getscriptbytecode, s)
                    if okB and type(bc) == "string" then
                        for _, kw in ipairs(kws) do
                            if string.find(bc, kw, 1, true) then
                                seen[full] = true
                                local okD, src = pcall(decompile, s)
                                if okD and type(src) == "string" then
                                    local lines = string.split(src, "\n")
                                    local keep = {}
                                    for i, ln in ipairs(lines) do
                                        if string.find(ln, "PlantEgg", 1, true) or string.find(ln, "BeginHatch", 1, true)
                                            or string.find(ln, "FinishHatch", 1, true) or string.find(ln, "CoinsGathered", 1, true)
                                            or string.find(ln, "LocalCFrame", 1, true) or string.find(ln, "Collect", 1, true)
                                            or string.find(ln, "AskPlaceEgg", 1, true) then
                                            for k = math.max(1, i - 3), math.min(#lines, i + 5) do keep[k] = true end
                                        end
                                    end
                                    add("\n=== SCRIPT: " .. full .. " ===")
                                    local n, prev = 0, -10
                                    for i = 1, #lines do
                                        if keep[i] then
                                            if i > prev + 1 and prev > 0 then add("  ...") end
                                            add(string.format("%d: %s", i, lines[i]))
                                            prev = i
                                            n = n + 1
                                            if n >= 70 then add("... (cap)"); break end
                                        end
                                    end
                                end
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
if type(writefile) == "function" then pcall(writefile, "lamatanza_stealanegg_probe5.txt", report) end
local okClip = (type(setclipboard) == "function") and pcall(setclipboard, report) or false
local msg = string.format("PROBE 5 OK (%d bytes) | %s", #report, okClip and "COPIADO -> Ctrl+V!" or "Ver lamatanza_stealanegg_probe5.txt")
print(msg)
showBanner(msg)
