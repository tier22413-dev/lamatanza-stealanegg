--!nonstrict
-- run_tests.luau - Mock Roblox/Potassium test suite for LaMatanza_StealAnEgg.lua

local function makeVec3(x, y, z)
    local v = { X = x or 0, Y = y or 0, Z = z or 0 }
    return setmetatable(v, {
        __add = function(a, b) return makeVec3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end,
        __sub = function(a, b) return makeVec3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end,
        __mul = function(a, k) return makeVec3(a.X * k, a.Y * k, a.Z * k) end,
        __index = function(t, k)
            if k == "Magnitude" then
                return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
            elseif k == "Unit" then
                local m = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z)
                return m > 0 and makeVec3(t.X / m, t.Y / m, t.Z / m) or makeVec3(0, 0, 0)
            end
            return nil
        end,
    })
end

local function makeCF(x, y, z)
    local pos = makeVec3(x or 0, y or 0, z or 0)
    local cf = { Position = pos }
    function cf:ToObjectSpace(other)
        return makeCF(other.Position.X - self.Position.X, other.Position.Y - self.Position.Y, other.Position.Z - self.Position.Z)
    end
    return setmetatable(cf, {
        __add = function(a, v) return makeCF(a.Position.X + v.X, a.Position.Y + v.Y, a.Position.Z + v.Z) end,
        __mul = function(a, b)
            if type(b) == "table" and b.Position then
                return makeCF(a.Position.X + b.Position.X, a.Position.Y + b.Position.Y, a.Position.Z + b.Position.Z)
            end
            return a
        end,
    })
end

local function makeSignal()
    local listeners = {}
    return {
        Connect = function(_, fn)
            table.insert(listeners, fn)
            return { Disconnect = function() end }
        end,
        Fire = function(_, ...)
            for _, fn in ipairs(listeners) do fn(...) end
        end,
    }
end

local function makeInst(className, name)
    local inst = {
        ClassName = className,
        Name = name or className,
        Parent = nil,
        Position = makeVec3(0, 0, 0),
        Size = makeVec3(10, 1, 10),
        CFrame = makeCF(0, 0, 0),
        AssemblyLinearVelocity = makeVec3(0, 0, 0),
        AssemblyAngularVelocity = makeVec3(0, 0, 0),
        WalkSpeed = 16,
        JumpPower = 50,
        _children = {},
        _attrs = {},
    }
    function inst:IsA(cn) return self.ClassName == cn or (cn == "BasePart" and (self.ClassName == "Part" or self.ClassName == "BasePart")) end
    function inst:FindFirstChild(n)
        for _, c in ipairs(self._children) do if c.Name == n then return c end end
        return nil
    end
    function inst:FindFirstChildOfClass(cn)
        for _, c in ipairs(self._children) do if c.ClassName == cn then return c end end
        return nil
    end
    function inst:GetChildren() return self._children end
    function inst:GetDescendants()
        local out = {}
        local function walk(p)
            for _, c in ipairs(p._children) do
                table.insert(out, c)
                walk(c)
            end
        end
        walk(self)
        return out
    end
    function inst:GetAttribute(k) return self._attrs[k] end
    function inst:SetAttribute(k, v) self._attrs[k] = v end
    function inst:GetPivot() return self.CFrame end
    function inst:Destroy() self.Parent = nil end
    inst.InputBegan = makeSignal()
    inst.MouseButton1Click = makeSignal()
    return setmetatable(inst, {
        __newindex = function(t, k, v)
            if k == "Parent" then
                rawset(t, k, v)
                if type(v) == "table" and v._children then
                    table.insert(v._children, t)
                end
            else
                rawset(t, k, v)
            end
        end,
    })
end

return function(bundleSource)
    local _g: any = setmetatable({}, { __index = _G })
    _g._G = _g
    _g.Vector2 = {
        new = function(x, y) return { X = x or 0, Y = y or 0 } end,
        zero = { X = 0, Y = 0 },
    }
    _g.Vector3 = {
        new = makeVec3,
        zero = makeVec3(0, 0, 0),
    }
    _g.CFrame = { new = makeCF }
    _g.Color3 = {
        fromRGB = function(r, g, b) return { R = r, G = g, B = b } end,
        new = function(r, g, b) return { R = r, G = g, B = b } end,
    }
    _g.UDim = { new = function(s, o) return { s, o } end }
    _g.UDim2 = {
        new = function(xs, xo, ys, yo) return { X = { Scale = xs, Offset = xo }, Y = { Scale = ys, Offset = yo } } end,
        fromOffset = function(xo, yo) return { X = { Scale = 0, Offset = xo }, Y = { Scale = 0, Offset = yo } } end,
        fromScale = function(xs, ys) return { X = { Scale = xs, Offset = 0 }, Y = { Scale = ys, Offset = 0 } } end,
    }
    _g.ColorSequence = { new = function(t) return t end }
    _g.ColorSequenceKeypoint = { new = function(t, c) return { t, c } end }
    _g.Enum = setmetatable({}, {
        __index = function(_, k)
            return setmetatable({}, { __index = function(_, v) return { Name = v, Enum = k } end })
        end,
    })
    _g.Instance = { new = function(cn) return makeInst(cn, cn) end }
    _g.typeof = function(v)
        if type(v) == "table" and v.Position and v.ToObjectSpace then return "CFrame" end
        return type(v)
    end
    _g.task = {
        spawn = function() end,
        wait = function() return 0 end,
        delay = function() end,
    }

    local hui = makeInst("Folder", "HiddenUI")
    _g.gethui = function() return hui end
    _g.getgenv = function() return _g end
    _g.cloneref = function(x) return x end
    _g.identifyexecutor = function() return "PotassiumMock" end
    _g.DrawingImmediate = {
        GetPaint = function() return makeSignal() end,
        Circle = function() end,
        Text = function() end,
    }

    local hrp = makeInst("Part", "HumanoidRootPart")
    local hum = makeInst("Humanoid", "Humanoid")
    local char = makeInst("Model", "Char")
    hrp.Parent = char
    hum.Parent = char
    local lp = makeInst("Player", "LocalPlayer")
    lp.UserId = 12345
    lp.Character = char
    lp.Idled = makeSignal()
    local pg = makeInst("PlayerGui", "PlayerGui")
    pg.Parent = lp

    local ws = makeInst("Workspace", "Workspace")
    ws.CurrentCamera = makeInst("Camera", "CurrentCamera")
    ws.CurrentCamera.ViewportSize = _g.Vector2.new(1280, 720)

    local rs = makeInst("ReplicatedStorage", "ReplicatedStorage")

    local services = {
        Players = { LocalPlayer = lp },
        Workspace = ws,
        ReplicatedStorage = rs,
        RunService = { RenderStepped = makeSignal(), Stepped = makeSignal() },
        UserInputService = {
            InputBegan = makeSignal(),
            InputChanged = makeSignal(),
            InputEnded = makeSignal(),
            IsKeyDown = function() return false end,
        },
        CoreGui = makeInst("CoreGui", "CoreGui"),
        HttpService = {
            JSONEncode = function(_, t) return "{}" end,
            JSONDecode = function(_, s) return {} end,
        },
    }
    _g.game = {
        GetService = function(_, name) return services[name] or makeInst(name, name) end,
    }

    local fn, loadErr = loadstring(bundleSource)
    assert(fn, "Bundle failed to load: " .. tostring(loadErr))
    setfenv(fn, _g)
    local handle = fn()
    assert(type(handle) == "table" and type(handle.Unload) == "function", "Missing handle.Unload")

    -- Test egg scoring & filtering
    local mockEggs = {
        { uid = "1", areaId = "Forest", displayName = "Dog", rarity = "Common", rank = 1, scale = 1, mutCount = 0, mutText = "", pos = makeVec3(10, 0, 10) },
        { uid = "2", areaId = "Cosmic", displayName = "Cyclops", rarity = "Cosmic", rank = 9, scale = 2.0, mutCount = 1, mutText = "Gold", pos = makeVec3(50, 0, 10) },
    }
    handle.Game.getFieldEggs = function() return mockEggs end
    handle.State.cfg.steal_min_rarity = "Rare"
    local picked = handle.Eggs.pickBestEgg(handle.State.cfg, false)
    assert(picked and picked.uid == "2", "Expected Cosmic egg uid=2 to be picked")

    handle.State.cfg.steal_area_filter = "Forest"
    local pickedFiltered = handle.Eggs.pickBestEgg(handle.State.cfg, false)
    assert(pickedFiltered == nil, "Expected nil when Forest has only Common egg and min rarity is Rare")

    -- Test Unload cleans up cleanly
    handle.Unload()
    assert(handle.State.running == false, "Expected State.running == false after Unload")
    assert(_g.LaMatanzaSAE == nil, "Expected getgenv().LaMatanzaSAE cleared after Unload")

    print("ALL_TESTS_OK (Steal An Egg bundle + logic + unload verified)")
end
