--!nonstrict
-- 00_compat.lua - Potassium & Luau compatibility layer + config + state
-- Brand: LA MATANZA // dev h4h4hh4h4hh4

local M = {}

function M.safeCall(fn, ...)
    if type(fn) ~= "function" then
        return false, nil
    end
    return pcall(fn, ...)
end

function M.getEnv()
    if type(getgenv) == "function" then
        local ok, res = pcall(getgenv)
        if ok and type(res) == "table" then
            return res
        end
    end
    return _G
end

function M.cloneref(obj)
    if obj == nil then return nil end
    if type(cloneref) == "function" then
        local ok, ref = pcall(cloneref, obj)
        if ok and ref ~= nil then
            return ref
        end
    end
    return obj
end

function M.service(name)
    return M.cloneref(game:GetService(name))
end

function M.executorName()
    if type(identifyexecutor) == "function" then
        local ok, n = pcall(identifyexecutor)
        if ok and type(n) == "string" and #n > 0 then return n end
    end
    if type(getexecutorname) == "function" then
        local ok, n = pcall(getexecutorname)
        if ok and type(n) == "string" and #n > 0 then return n end
    end
    return "Universal"
end

function M.getPlayerGui(lp)
    if not lp then return nil end
    local ok, pg = pcall(function() return lp:FindFirstChildOfClass("PlayerGui") end)
    if ok and pg then return pg end
    local okW, w = pcall(function() return lp:WaitForChild("PlayerGui", 3) end)
    return (okW and w) or nil
end

function M.getUiContainers()
    local list = {}
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h ~= nil then table.insert(list, h) end
    end
    local okC, core = pcall(function() return M.service("CoreGui") end)
    if okC and core ~= nil then table.insert(list, core) end
    local okP, players = pcall(function() return M.service("Players") end)
    if okP and players and players.LocalPlayer then
        local pg = M.getPlayerGui(players.LocalPlayer)
        if pg ~= nil then table.insert(list, pg) end
    end
    return list
end

function M.findExistingGui(name)
    for _, c in ipairs(M.getUiContainers()) do
        local ok, found = pcall(function() return c:FindFirstChild(name) end)
        if ok and found then return found end
    end
    return nil
end

function M.mountGui(gui)
    if not gui then return nil end
    for _, container in ipairs(M.getUiContainers()) do
        local ok = pcall(function() gui.Parent = container end)
        -- NOTE: Never compare `gui.Parent == container` (gethui/cloneref proxy inequality)
        if ok and gui.Parent ~= nil then
            return gui.Parent
        end
    end
    return nil
end

function M.touchPart(targetPart, rootPart)
    if not targetPart or not rootPart then return false end
    if type(firetouchinterest) == "function" then
        local ok1 = pcall(firetouchinterest, targetPart, rootPart, 0)
        pcall(firetouchinterest, targetPart, rootPart, 1)
        if ok1 then return true end
    end
    return false
end

function M.triggerPrompt(prompt)
    if not prompt then return false end
    if type(fireproximityprompt) == "function" then
        local ok = pcall(fireproximityprompt, prompt)
        if ok then return true end
    end
    local okH = pcall(function()
        prompt:InputHoldBegin()
        task.wait(math.min(prompt.HoldDuration or 0.1, 0.35))
        prompt:InputHoldEnd()
    end)
    return okH
end

function M.hasDrawingImmediate()
    return type(DrawingImmediate) == "table" and type(DrawingImmediate.GetPaint) == "function"
end

function M.hasDrawing()
    return type(Drawing) == "table" and type(Drawing.new) == "function"
end

local CFG_DIR = "lamatanza_stealanegg"
local function cfgPath(name)
    return CFG_DIR .. "/cfg_" .. tostring(name or "default") .. ".json"
end

function M.saveConfig(name, cfg)
    if type(writefile) ~= "function" then return false end
    local okH, http = pcall(function() return M.service("HttpService") end)
    if not okH or not http then return false end
    if type(isfolder) == "function" and type(makefolder) == "function" then
        local okF, ex = pcall(isfolder, CFG_DIR)
        if okF and not ex then pcall(makefolder, CFG_DIR) end
    end
    local okE, json = pcall(function() return http:JSONEncode(cfg) end)
    if not okE or type(json) ~= "string" then return false end
    local okW = pcall(writefile, cfgPath(name), json)
    return okW
end

function M.loadConfig(name, targetCfg)
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return false end
    local path = cfgPath(name)
    local okEx, exists = pcall(isfile, path)
    if not okEx or not exists then return false end
    local okR, raw = pcall(readfile, path)
    if not okR or type(raw) ~= "string" then return false end
    local okH, http = pcall(function() return M.service("HttpService") end)
    if not okH or not http then return false end
    local okD, decoded = pcall(function() return http:JSONDecode(raw) end)
    if not okD or type(decoded) ~= "table" then return false end
    for k, v in pairs(decoded) do
        if targetCfg[k] ~= nil and type(targetCfg[k]) == type(v) then
            targetCfg[k] = v
        end
    end
    return true
end

function M.formatNum(n)
    local v = tonumber(n) or 0
    local abs = math.abs(v)
    if abs >= 1e12 then return string.format("%.2fT", v / 1e12) end
    if abs >= 1e9 then return string.format("%.2fB", v / 1e9) end
    if abs >= 1e6 then return string.format("%.2fM", v / 1e6) end
    if abs >= 1e3 then return string.format("%.1fK", v / 1e3) end
    return string.format("%.0f", v)
end

function M.defaultConfig()
    return {
        menu_visible = true,
        hotkey = "RightShift",

        -- EGGS tab
        auto_steal = false,
        steal_min_rarity = "Rare",
        steal_mutations_only = false,
        steal_min_scale = 0,
        steal_area_filter = "ALL",
        steal_delay = 0.25,
        auto_place_eggs = false,
        auto_hatch_eggs = false,

        -- BASE tab
        auto_collect_coins = false,
        auto_away_collect = true,
        auto_treadmill = false,
        auto_wear_best = false,
        wear_best_interval = 8,
        auto_upgrade_base = false,
        auto_upgrade_treadmill = false,
        cash_reserve = 0,

        -- VISUALS tab
        esp_eggs = true,
        esp_min_rarity = "Rare",
        esp_mutations_only = false,
        esp_max_distance = 5000,
        esp_guards = false,
        show_watermark = true,

        -- PLAYER tab
        walkspeed_enabled = false,
        walkspeed_value = 300,
        jumppower_enabled = false,
        jumppower_value = 80,
        fly_enabled = false,
        fly_speed = 180,
        noclip = false,
        anti_afk = true,
    }
end

function M.createState()
    return {
        running = true,
        cfg = M.defaultConfig(),
        connections = {},
        cleanupFns = {},
        runtime = {
            status = "Idle",
            lastEggAction = "-",
            eggsStolen = 0,
            eggsHatched = 0,
            money = 0,
            moneyPerSec = 0,
            speedPower = 0,
            localSlot = nil,
            fieldEggCount = 0,
            ownedEggCount = 0,
            fps = 60,
        },
    }
end

return M
