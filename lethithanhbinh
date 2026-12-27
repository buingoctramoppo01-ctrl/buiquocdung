local function popup(text) -- on-screen notification, used only for the boss level notice
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", { Title = "LTTB HUB", Text = text, Duration = 8 })
    end)
    print("[LTTB]", text)
end
local function notify(text) print("[LTTB]", text) end -- console only
notify("Script started")

local function main()
-- Blox Fruits auto farm, Sea 1 (level 1-700). Delta build: touch menu with Auto Farm Level.
-- NOT tested in game. Every game name in CFG.Game and in the farm code is from memory: verify on your build.

local CFG = {
    Weapon = "Melee",      -- Tool.ToolTip: "Melee", "Sword", "Blox Fruit"
    Speed = 170,           -- studs/s
    Height = 12,           -- hover height above the mob; lower it if hits miss
    Bring = true,          -- pull mobs together; ones that take no damage are put back
    GroupRadius = 25,      -- with Bring off, hover over the middle of mobs this close to the target
    BringRadius = 300,     -- farthest a mob is pulled (public README says hubs use 250-350)
    BringStep = 40,        -- studs per 0.1 s while pulling, uncalibrated
    PileMax = 2,           -- mobs gathered per group, hit in turns
    PileRefill = 0,        -- 0: gather a new pair only after both are dead
    AttackReach = 15,      -- start hitting this far beyond Height, uncalibrated
    FastAttack = true,     -- remote hits; names and arguments unverified on this build
    HitRange = 60,         -- studs around the target included in one hit, uncalibrated
    MaxLevel = 700,
    -- fixed farm spots by mob name, read in game by the user; only X and Z are used
    FarmSpots = { Pirate = Vector3.new(-1227.02, 17.37, 3959.57) },
    -- starter mob each team must NOT farm ("Trainee" is from memory)
    SkipByTeam = { Pirates = "Trainee", Marines = "Bandit" },
    AutoTeam = "Marines",  -- only used when no team is chosen yet
    AttackDelay = 0.03,    -- seconds between remote hit rounds, untested; 0.045 if hits stop landing
    HitBurst = 1,          -- keep 1: with 2 the pair stopped taking turns in game
    SwingArg = 0.08,       -- argument of RegisterAttack, kept at the value that was hitting
    TurnTimeout = 0.06,    -- longest stay on one mob of the pair before switching, uncalibrated
    OrbitRadius = 14,      -- circle flown around a boss
    DodgeRadius = 32,      -- distance and height used while dodging, uncalibrated
    DodgeTime = 1.2,       -- seconds spent away from the boss
    ClickDelay = 0.4,      -- seconds between simulated clicks while FastAttack is on
    QuestPos = {},         -- manual override: GroupName = Vector3.new(x, y, z)
    -- Far areas (Upper Skylands, Underwater City) need a teleport entrance. UNSET on purpose.
    -- [GroupName] = Vector3 argument of CommF_("requestEntrance", v), captured with a remote spy.
    Entrances = {},
    Game = { PlaceId = 2753915549, Remote = "CommF_", QuestModule = "Quests", GuideModule = "GuideModule" },
}

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local VU = game:GetService("VirtualUser")
local LP = Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end

local env = (getgenv and getgenv()) or _G
if env.BF_Unload then env.BF_Unload() end

local alive, enabled = true, false
local conns = {}

local status -- on-screen label, mobile has no handy console
local titleBar
local function show(msg)
    if status then status.Text = msg end
    if titleBar then titleBar.Text = "LTTB | " .. msg end
end
local lastLog
local function log(...)
    local t = {}
    for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
    local msg = table.concat(t, " ")
    if msg == lastLog then return end
    lastLog = msg
    print("[BF]", msg) show(msg)
end
local function need(v, what) if not v then error("[BF] missing: " .. what, 0) end return v end

if game.PlaceId ~= CFG.Game.PlaceId then
    warn("[BF] PlaceId " .. game.PlaceId .. " differs from expected Sea 1 id; continuing, verify")
end

---------------------------------------------------------------- GUI
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "BF_Farm", false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- the open list must cover the card below
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
    gui.Parent = LP:WaitForChild("PlayerGui")
end
local UIS = game:GetService("UserInputService")
local BG, CARD, ACCENT = Color3.fromRGB(32, 32, 34), Color3.fromRGB(48, 48, 52), Color3.fromRGB(96, 190, 255)
local function make(class, parent, pos, size, props)
    local o = Instance.new(class)
    o.Position, o.Size, o.BorderSizePixel, o.BackgroundColor3 = pos, size, 0, CARD
    if class == "TextLabel" or class == "TextButton" then
        o.Text, o.TextColor3, o.TextSize, o.Font = "", Color3.new(1, 1, 1), 13, Enum.Font.GothamMedium
        o.TextXAlignment = Enum.TextXAlignment.Left
    end
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r) Instance.new("UICorner", o).CornerRadius = UDim.new(0, r or 6) return o end
local U, O = UDim2.new, UDim2.fromOffset
local NORMAL, BIG = O(440, 310), O(540, 360)

local win = round(make("Frame", gui, U(0.5, -253, 0.5, -174), NORMAL,
    { BackgroundColor3 = BG, BackgroundTransparency = 0.08, ClipsDescendants = true }), 10)
Instance.new("UIScale", win).Scale = 1.15
local bar = make("TextLabel", win, O(14, 0), U(1, -120, 0, 36), { Text = "LTTB HUB", BackgroundTransparency = 1, Active = true })
bar.TextTruncate = Enum.TextTruncate.AtEnd
titleBar = bar
local function barButton(offset, text)
    return make("TextButton", win, U(1, offset, 0, 3), O(32, 30),
        { Text = text, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center, TextSize = 16 })
end
local minBtn, maxBtn, closeBtn = barButton(-104, "-"), barButton(-70, "□"), barButton(-36, "X")
make("Frame", win, O(0, 36), U(1, 0, 0, 1))

local tab = round(make("TextLabel", win, O(8, 46), O(120, 32), { Text = "    Main Farm" }))
round(make("Frame", tab, O(0, 8), O(3, 16), { BackgroundColor3 = ACCENT }), 2)

local page = make("Frame", win, O(140, 42), U(1, -148, 1, -50), { BackgroundTransparency = 1 })
local card = round(make("Frame", page, O(0, 74), U(1, 0, 0, 60))) -- below the weapon list header
make("TextLabel", card, O(12, 10), U(1, -80, 0, 20), { Text = "Auto Farm Level", BackgroundTransparency = 1 })
make("TextLabel", card, O(12, 30), U(1, -80, 0, 20), { Text = "Level 1-700", TextColor3 = Color3.fromRGB(160, 160, 165), TextSize = 11, BackgroundTransparency = 1 })
local toggle = round(make("TextButton", card, U(1, -56, 0.5, -11), O(44, 22), { BackgroundColor3 = Color3.fromRGB(90, 90, 95) }), 11)
local knob = round(make("Frame", toggle, O(2, 2), O(18, 18), { BackgroundColor3 = Color3.new(1, 1, 1) }), 9)

-- BEGIN weapon card
-- "Gun" and "Blox Fruit" ToolTip values are from memory: verify by equipping on your build.
make("TextLabel", page, O(0, 4), U(1, 0, 0, 20), { Text = "Setting Farm", Font = Enum.Font.GothamBold, TextSize = 14,
    TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 1 })
make("Frame", page, O(0, 28), U(1, 0, 0, 2), { BackgroundColor3 = Color3.fromRGB(220, 165, 70) })
local WEAPONS = { "Melee", "Sword", "Gun", "Blox Fruit" }
local dropHead = round(make("TextButton", page, O(0, 36), U(1, 0, 0, 30), { AutoButtonColor = false }))
local dropText = make("TextLabel", dropHead, O(12, 0), U(1, -44, 1, 0), { BackgroundTransparency = 1, Font = Enum.Font.GothamBold })
local arrow = make("TextLabel", dropHead, U(1, -30, 0, 5), O(20, 20), { Text = ">", TextSize = 18, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 1 })
local dropList = round(make("Frame", page, O(0, 68), U(1, 0, 0, #WEAPONS * 22), { Visible = false, ZIndex = 2, Active = true }))
local weaponBtns = {}
local function setOpen(open)
    dropList.Visible = open
    arrow.Rotation = open and 90 or 0
end
local function selectWeapon(choice)
    CFG.Weapon = choice
    dropText.Text = "Select Weapon: " .. choice
    for id, btn in pairs(weaponBtns) do
        btn.TextColor3 = (id == choice) and ACCENT or Color3.new(1, 1, 1)
    end
    setOpen(false)
end
for i, id in ipairs(WEAPONS) do
    local btn = make("TextButton", dropList, O(12, (i - 1) * 22), U(1, -24, 0, 22),
        { Text = id, Font = Enum.Font.GothamBold, BackgroundTransparency = 1, ZIndex = 3 })
    weaponBtns[id] = btn
    btn.Activated:Connect(function() selectWeapon(id) end)
end
dropHead.Activated:Connect(function() setOpen(not dropList.Visible) end)
selectWeapon(CFG.Weapon)
-- END weapon card

status = make("TextLabel", page, O(0, 142), U(1, 0, 0, 60), { Text = "Starting...", TextWrapped = true, TextSize = 12, BackgroundTransparency = 1 })

---------------------------------------------------------------- TEAM
local team
local function currentTeam()
    local t = LP.Team
    if t and (t.Name == "Pirates" or t.Name == "Marines") then return t.Name end
end
local commF
local function invoke(...)
    local ok, result = pcall(commF.InvokeServer, commF, ...)
    if not ok then log("remote error:", result) end
    return ok, result
end
local function ensureTeam()
    local remotes = need(RS:WaitForChild("Remotes", 30), "Remotes")
    commF = need(remotes:WaitForChild(CFG.Game.Remote, 30), CFG.Game.Remote)
    local graceEnd = os.clock() + 2
    while alive and not currentTeam() and os.clock() < graceEnd do task.wait(0.1) end
    for _ = 1, 10 do
        if not alive or currentTeam() then break end
        invoke("SetTeam", CFG.AutoTeam)
        task.wait(1)
    end
    return currentTeam()
end

---------------------------------------------------------------- CHARACTER
local function parts(model)
    local hum = model and model:FindFirstChildOfClass("Humanoid")
    local root = model and model:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return hum, root end
end
local goal, face -- where the Heartbeat mover takes the character
local function upright(pos, look)
    local flat = Vector3.new(look.X, 0, look.Z)
    flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
    return CFrame.lookAt(pos, pos + flat)
end

---------------------------------------------------------------- BRING
local inTurn = {} -- mobs being hit now
local Bring = {}
do
    local TIMEOUT = 2.5      -- seconds of hitting without damage before a mob is put back
    local spot, name, lastHit, noPullUntil = nil, nil, 0, 0
    local pulled = {}
    local lastStep = 0
    local filling = true
    local skipped = setmetatable({}, { __mode = "k" }) -- mob -> time it may be pulled again

    local homes = setmetatable({}, { __mode = "k" }) -- mob -> where it was first pulled from
    local function solidParts(mob) -- body parts that collide before the pull
        local list = {}
        for _, p in ipairs(mob.GetDescendants and mob:GetDescendants() or {}) do
            if p:IsA("BasePart") and p.CanCollide then list[#list + 1] = p end
        end
        return list
    end
    -- mobs are not thrown back; restore is used only when nothing on the spot takes damage
    local function release(entry, restore)
        if entry.root.Parent then
            entry.root.CanCollide = entry.collide
            for _, p in ipairs(entry.solid) do p.CanCollide = true end
            entry.hum.WalkSpeed = entry.speed
            if restore and not entry.damaged and entry.hum.Health > 0 then entry.root.CFrame = entry.home end
        end
    end
    local function releaseAll(restore)
        for _, entry in pairs(pulled) do release(entry, restore) end
        table.clear(pulled)
    end

    -- middle of this mob's spawn points near the target, at the target's height
    local function campSpot(target, targetRoot)
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local spawns = origin and origin:FindFirstChild("EnemySpawns")
        local mob = target.Name:gsub("%s*%[.*$", "")
        local x, z, n = 0, 0, 0
        for _, p in ipairs(spawns and spawns:GetChildren() or {}) do
            if p:IsA("BasePart") and p.Name:gsub("%s*%[.*$", "") == mob
                and (p.Position - targetRoot.Position).Magnitude <= CFG.BringRadius then
                x, z, n = x + p.Position.X, z + p.Position.Z, n + 1
            end
        end
        if n == 0 then return targetRoot.CFrame end
        return CFrame.new(x / n, targetRoot.Position.Y, z / n)
    end

    -- middle of the whole farm area: all spawn points of this mob, else every place one was first seen
    local centers, seen = {}, {}
    local function middle(points)
        local x0, x1, z0, z1
        for _, p in pairs(points) do
            x0, x1 = math.min(x0 or p.X, p.X), math.max(x1 or p.X, p.X)
            z0, z1 = math.min(z0 or p.Z, p.Z), math.max(z1 or p.Z, p.Z)
        end
        if x0 then return Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2) end
    end
    function Bring.center(mobName)
        local bare = mobName:gsub("%s*%[.*$", "")
        if CFG.FarmSpots[bare] then return CFG.FarmSpots[bare] end
        if centers[bare] then return centers[bare] end
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local spawns = origin and origin:FindFirstChild("EnemySpawns")
        local points = {}
        for _, p in ipairs(spawns and spawns:GetChildren() or {}) do
            if p:IsA("BasePart") and p.Name:gsub("%s*%[.*$", "") == bare then points[#points + 1] = p.Position end
        end
        if #points > 0 then
            centers[bare] = middle(points)
            notify(string.format("%s center from %d spawns: %.0f, %.0f", bare, #points, centers[bare].X, centers[bare].Z))
            return centers[bare]
        end
        seen[bare] = seen[bare] or setmetatable({}, { __mode = "k" })
        local folder = workspace:FindFirstChild("Enemies")
        for _, mob in ipairs(folder and folder:GetChildren() or {}) do
            local hum, root = parts(mob)
            if hum and mob.Name:gsub("%s*%[.*$", "") == bare and not seen[bare][mob] and not pulled[mob] then
                seen[bare][mob] = (homes[mob] or root.CFrame).Position
            end
        end
        return middle(seen[bare])
    end

    function Bring.isPulled(mob) return pulled[mob] ~= nil end
    function Bring.isSkipped(mob) return (skipped[mob] or 0) > os.clock() end

    function Bring.hold()
        if not spot then return end
        for _, entry in pairs(pulled) do
            if entry.root.Parent and entry.hum.Health > 0 then
                for _, p in ipairs(entry.solid) do p.CanCollide = false end
                entry.hum.WalkSpeed = 0 -- stop them walking against the hold
                entry.root.CFrame = spot
                entry.root.AssemblyLinearVelocity = Vector3.zero
                entry.root.AssemblyAngularVelocity = Vector3.zero
            end
        end
    end

    function Bring.reset()
        releaseAll()
        spot, name, filling = nil, nil, true
        table.clear(inTurn)
    end

    -- keeps one fixed spot, drags same-name mobs onto it and returns the spot
    function Bring.step(target, hitting)
        local _, targetRoot = parts(target)
        if not targetRoot then return spot end
        local folder, now = target.Parent, os.clock()
        if now - lastStep > 1 then
            -- time spent waiting for respawns or travelling is not "hitting without damage"
            lastHit = now
            for _, entry in pairs(pulled) do entry.lastDrop = now end
        end
        lastStep = now
        if name ~= target.Name then Bring.reset() end
        if spot then
            local occupied = false
            for _, mob in ipairs(folder:GetChildren()) do
                local hum, root = parts(mob)
                if hum and mob.Name == name and (root.Position - spot.Position).Magnitude <= CFG.BringRadius then
                    occupied = true
                    break
                end
            end
            if not occupied then Bring.reset() end
        end
        if not spot then spot, name, lastHit = campSpot(target, targetRoot), target.Name, now end
        -- always farm in the middle of the area, unless the target is out of reach of it
        local mid = Bring.center(name)
        if mid then
            local at = Vector3.new(mid.X, targetRoot.Position.Y, mid.Z)
            if (at - targetRoot.Position).Magnitude <= CFG.BringRadius then spot = CFrame.new(at) end
        end
        if not CFG.Bring or now < noPullUntil then
            spot = targetRoot.CFrame
            return spot
        end
        if (skipped[target] or 0) > now then
            spot = targetRoot.CFrame -- fight it where it stands, keep pulling the others to it
        end
        if sethiddenproperty then pcall(sethiddenproperty, LP, "SimulationRadius", math.huge) end

        -- a small pile: fill to PileMax, refill only when PileRefill or fewer are left
        local count = 0
        for mob in pairs(pulled) do
            if parts(mob) then count = count + 1 else pulled[mob] = nil end
        end
        if count <= CFG.PileRefill then filling = true end
        -- gather only after arriving: a pile pulled while still flying in does not hold
        if filling and hitting then
            local waiting = {}
            for _, mob in ipairs(folder:GetChildren()) do
                local hum, root = parts(mob)
                if hum and mob.Name == name and not pulled[mob] and now >= (skipped[mob] or 0) then
                    local dist = (root.Position - spot.Position).Magnitude
                    if dist <= CFG.BringRadius then waiting[#waiting + 1] = { mob = mob, hum = hum, root = root, dist = dist } end
                end
            end
            table.sort(waiting, function(a, b) return a.dist < b.dist end)
            for _, w in ipairs(waiting) do
                if count >= CFG.PileMax then break end
                homes[w.mob] = homes[w.mob] or w.root.CFrame
                pulled[w.mob] = { solid = solidParts(w.mob), speed = w.hum.WalkSpeed, hum = w.hum, root = w.root, home = homes[w.mob], collide = w.root.CanCollide,
                    health = w.hum.Health, lastDrop = now, damaged = false }
                count = count + 1
            end
            if count >= CFG.PileMax then filling = false end
        end

        for _, mob in ipairs(folder:GetChildren()) do
            local hum, root = parts(mob)
            if hum and mob.Name == name and now >= (skipped[mob] or 0) then
                local entry = pulled[mob]
                if entry then
                    if hum.Health < entry.health then
                        entry.health, entry.lastDrop, entry.damaged, lastHit = hum.Health, now, true, now
                    end
                    -- a mob left out of the hit is not "taking no damage"
                    if not hitting or (next(inTurn) and not inTurn[mob]) then entry.lastDrop = now end
                    root.CanCollide = false
                    root.CFrame = spot
                    root.AssemblyLinearVelocity = Vector3.zero
                end
            end
        end
        -- never more than PileMax on the spot: send earlier-pulled leftovers back
        if not filling then -- a pair is being finished: keep earlier-pulled mobs away
            for _, mob in ipairs(folder:GetChildren()) do
                local hum, root = parts(mob)
                if hum and mob.Name == name and not pulled[mob] and homes[mob]
                    and (root.Position - spot.Position).Magnitude < 10 then
                    root.CFrame = homes[mob]
                    root.AssemblyLinearVelocity = Vector3.zero
                end
            end
        end
        if not hitting then lastHit = now end

        if now - lastHit > TIMEOUT then
            -- nothing on the spot takes damage: fight the target where it really is for a while
            releaseAll(true)
            noPullUntil, spot = now + 3, nil
            name = nil
            return targetRoot.CFrame
        end
        for mob, entry in pairs(pulled) do
            if not parts(mob) then
                pulled[mob] = nil
            elseif now - entry.lastDrop > TIMEOUT then
                skipped[mob] = now + 6
                release(entry, true)
                pulled[mob] = nil
            end
        end
        return spot
    end
end

---------------------------------------------------------------- QUESTS
local Quests, Guide
local function loadData()
    Quests = require(need(RS:FindFirstChild(CFG.Game.QuestModule), CFG.Game.QuestModule))
    Guide = require(need(RS:FindFirstChild(CFG.Game.GuideModule), CFG.Game.GuideModule))
    need(Guide.Data and Guide.Data.NPCList, "GuideModule.Data.NPCList")
end

local function bareName(name) return (name:gsub("%s*%[.*$", "")) end

local function pickQuest(level)
    local best
    for group, list in pairs(Quests) do
        for index, q in pairs(list) do
            if type(q) == "table" and type(q.LevelReq) == "number" and type(q.Task) == "table"
                and q.LevelReq <= level and group ~= "CitizenQuest" then
                local mob, count = next(q.Task)
                if mob and count > 1 and mob ~= CFG.SkipByTeam[team]
                    and (not best or q.LevelReq > best.level) then
                    best = { group = group, index = index, level = q.LevelReq, mob = mob, count = count, team = team }
                end
            end
        end
    end
    return best
end

-- Boss models may sit in ReplicatedStorage while far away (from memory, verify).
local bossSeen, bossBlocked = {}, {}
local function bossModel(name)
    local enemies = workspace:FindFirstChild("Enemies")
    for _, folder in ipairs({ enemies or RS, RS }) do
        for _, m in ipairs(folder:GetChildren()) do
            if m:IsA("Model") and bareName(m.Name) == name then
                local hum = m:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 and m:FindFirstChild("HumanoidRootPart") then return m end
            end
        end
    end
end
local bossScan = {} -- last time each boss was searched for
local function bossAlive(name)
    local now = os.clock()
    if now - (bossScan[name] or -10) >= 0.5 then
        bossScan[name] = now
        if bossModel(name) then bossSeen[name] = now end
    end
    return now - (bossSeen[name] or -10) < 3 -- grace, so the kill is credited first
end
local bossTold = {} -- bosses already reported as above our level
-- boss quest (kill count 1) of the island being farmed, only while that boss is up
local function bossQuest(base, level)
    for index, q in pairs(Quests[base.group] or {}) do
        if type(q) == "table" and type(q.LevelReq) == "number" and type(q.Task) == "table" then
            local mob, count = next(q.Task)
            if mob and count == 1 and q.LevelReq > level then
                if not bossTold[mob] and bossAlive(mob) then
                    bossTold[mob] = true
                    popup("Boss " .. mob .. " cần cấp " .. q.LevelReq .. ", bạn đang cấp " .. level)
                end
            elseif mob and count == 1 and os.clock() >= (bossBlocked[mob] or 0) and bossAlive(mob) then
                return { group = base.group, index = index, level = q.LevelReq, mob = mob, count = 1, team = team, boss = true }
            end
        end
    end
end

local function spawnPosition(mob)
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")
    if not spawns then return end
    for _, p in ipairs(spawns:GetChildren()) do
        if bareName(p.Name) == mob and p:IsA("BasePart") then return p.Position end
    end
end

local function giverPosition(quest)
    if CFG.QuestPos[quest.group] then return CFG.QuestPos[quest.group] end
    local near = spawnPosition(quest.mob)
    if not near and quest.boss then
        local m = bossModel(quest.mob)
        near = m and m.HumanoidRootPart.Position
    end
    local best, bestDist
    for npc, info in pairs(Guide.Data.NPCList) do
        if type(info) == "table" and type(info.Levels) == "table" and table.find(info.Levels, quest.level) then
            local pos
            if typeof(npc) == "Instance" and npc:IsA("BasePart") then pos = npc.Position
            elseif typeof(npc) == "Instance" and npc:IsA("Model") then pos = npc:GetPivot().Position
            elseif typeof(info.Position) == "Vector3" then pos = info.Position end
            if pos then
                local dist = near and (pos - near).Magnitude or 0
                if not best or dist < bestDist then best, bestDist = pos, dist end
            end
        end
    end
    return best
end

local function findMob(name, from)
    local folder = workspace:FindFirstChild("Enemies")
    local best, bestDist
    if folder then
        for _, mob in ipairs(folder:GetChildren()) do
            local hum, root = parts(mob)
            if hum and bareName(mob.Name) == name then
                local dist = (root.Position - from).Magnitude
                if not best or dist < bestDist then best, bestDist = mob, dist end
            end
        end
    end
    return best
end

---------------------------------------------------------------- ATTACK
local function attack()
    local char = LP.Character
    local hum = parts(char)
    if not hum then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not (tool and tool.ToolTip == CFG.Weapon) then
        tool = nil
        for _, item in ipairs(LP.Backpack:GetChildren()) do
            if item:IsA("Tool") and item.ToolTip == CFG.Weapon then tool = item break end
        end
        if not tool then log("No weapon of type", CFG.Weapon) return end
        hum:EquipTool(tool)
    end
    tool:Activate()
    VU:CaptureController()
    VU:ClickButton1(Vector2.new(851, 158), workspace.CurrentCamera.CFrame)
end

-- Whole-pile hit through the Net remotes (public scripts use these names; argument layout from memory).
local warnedNet, reportedRoute = false, nil
-- The game's own hit sender (_G.SendHitsToServer, seen in a public script) adds whatever the server expects.
local function gameSender()
    if getrenv then
        local ok, f = pcall(function() return getrenv()._G.SendHitsToServer end)
        if ok and type(f) == "function" then return f end
    end
    if getsenv then
        local scripts = LP:FindFirstChild("PlayerScripts")
        for _, o in ipairs(scripts and scripts:GetChildren() or {}) do
            if o:IsA("LocalScript") then
                local ok, f = pcall(function() return getsenv(o)._G.SendHitsToServer end)
                if ok and type(f) == "function" then return f end
            end
        end
    end
end
local sender, senderTried = nil, -10
-- Session id as built by a public script: UserId chars 2-4 + combat thread chars 11-15.
local function sessionId()
    local upvalues = getupvalues or (debug and debug.getupvalues)
    local send = gameSender()
    if not (send and upvalues) then return end
    local ok, thread = pcall(function() return upvalues(send)[1] end)
    if ok and type(thread) == "thread" then
        return tostring(LP.UserId):sub(2, 4) .. tostring(thread):sub(11, 15)
    end
end
local report, lastSample = {}, 0
local tags, tagCount = setmetatable({}, { __mode = "k" }), 0
local function tag(mob) -- short stable label per mob instance
    if not tags[mob] then tagCount = tagCount + 1 tags[mob] = "m" .. tagCount end
    return tags[mob]
end
local function sample(mobTarget, hits) -- one line per second, copied after 30 lines
    local now = os.clock()
    if #report >= 30 or now - lastSample < 1 then return end
    lastSample = now
    local function describe(mob)
        local hum, root = parts(mob)
        local _, mainRoot = parts(mobTarget)
        if not (hum and mainRoot) then return "gone" end
        local owner = "?"
        if isnetworkowner then
            local ok, v = pcall(isnetworkowner, root)
            if ok then owner = tostring(v) end
        end
        return string.format("%s hp=%d d=%d own=%s", tag(mob), hum.Health,
            (root.Position - mainRoot.Position).Magnitude, owner)
    end
    local ok, line = pcall(function()
        local t = { string.format("%.0f v42 turns", now), "main " .. describe(mobTarget) }
        for _, entry in ipairs(hits) do t[#t + 1] = describe(entry[1]) end
        return table.concat(t, " | ")
    end)
    report[#report + 1] = ok and line or ("sample error: " .. tostring(line))
    if #report == 30 then
        local text = table.concat(report, "\n")
        if setclipboard then pcall(setclipboard, text) end
        print(text)
        notify("AoE log copied, paste it to the chat")
    end
end
local cachedId, idTime = nil, -10
local order, orderCount = setmetatable({}, { __mode = "k" }), 0
local turn = 0 -- which mob of the group leads the next hit
-- BEGIN pair pick
-- every gathered mob, oldest first, up to PileMax
local function pickPair(pile)
    -- mobs still waiting at their own place are not part of this turn
    local gathered = {}
    for _, entry in ipairs(pile) do
        if Bring.isPulled(entry[1]) then gathered[#gathered + 1] = entry end
    end
    if #gathered > 0 then pile = gathered end
    local list = {}
    for _, entry in ipairs(pile) do
        if not Bring.isSkipped(entry[1]) then list[#list + 1] = entry end
    end
    if #list == 0 then list = pile end
    for _, entry in ipairs(list) do
        if not order[entry[1]] then orderCount = orderCount + 1 order[entry[1]] = orderCount end
    end
    table.sort(list, function(a, b) return order[a[1]] < order[b[1]] end)
    local group = {}
    for i = 1, math.min(#list, CFG.PileMax) do group[i] = list[i] end
    table.clear(inTurn)
    for _, entry in ipairs(group) do inTurn[entry[1]] = true end
    return group
end
-- END pair pick
local function cachedSession()
    if os.clock() - idTime > 5 then cachedId, idTime = sessionId(), os.clock() end
    return cachedId
end
local function fastHit(mobTarget)
    local modules = RS:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    local registerAttack = net and net:FindFirstChild("RE/RegisterAttack")
    local registerHit = net and net:FindFirstChild("RE/RegisterHit")
    if not (registerAttack and registerHit) then
        if not warnedNet then warnedNet = true notify("Fast attack: Net remotes not found") end
        return
    end
    local _, targetRoot = parts(mobTarget)
    if not targetRoot then return end
    local hits, first = {}, nil
    for _, mob in ipairs(mobTarget.Parent:GetChildren()) do
        local hum, root = parts(mob)
        if hum and mob.Name == mobTarget.Name and (root.Position - targetRoot.Position).Magnitude <= CFG.HitRange then
            local part = mob:FindFirstChild("Head") or root
            if mob == mobTarget then first = part else hits[#hits + 1] = { mob, part } end
        end
    end
    if first then
        sample(mobTarget, hits)
        if not sender and os.clock() - senderTried > 5 then
            sender, senderTried = gameSender(), os.clock()
        end
        local route = sender and "game sender" or "raw remote"
        local id = not sender and cachedSession() or nil
        if id then route = "raw remote with session id" end
        local function send(part, others)
            if sender then
                local f = sender
                task.spawn(function()
                    local ok, err = pcall(f, part, others)
                    if not ok then log("sender error:", err) end
                end)
            elseif id then
                registerHit:FireServer(part, others, nil, id)
            else
                registerHit:FireServer(part, others)
            end
        end
        -- not true area damage: each round hits the next mob of the pile, one by one
        local pile = { { mobTarget, first } }
        for _, entry in ipairs(hits) do pile[#pile + 1] = entry end
        local group = pickPair(pile)
        registerAttack:FireServer(CFG.SwingArg)
        -- take turns: each attack leads with the next mob, the rest ride along in the list
        turn = turn % #group + 1
        local others = {}
        for i, entry in ipairs(group) do
            if i ~= turn then others[#others + 1] = entry end
        end
        send(group[turn][2], others)
        local report = "Hit " .. (#hits + 1) .. " mobs via " .. route
        if #hits > 0 and reportedRoute ~= route then reportedRoute = route notify(report) end
    end
end

---------------------------------------------------------------- FARM LOOP
local target, nextAttack, nextClick = nil, 0, 0
local hitTarget, hitUntil = nil, 0

local function stopFarm()
    goal, face, target, hitTarget = nil, nil, nil, nil
    Bring.reset()
end

-- The quest panel is found by its "(2/5)" progress text, not by a fixed GUI path.
local questLabel, nextScan, lastSeen = nil, 0, 0
local function isProgress(o)
    if not (o.Parent and (o:IsA("TextLabel") or o:IsA("TextButton"))) then return false end
    if not o.Text:match("%(%s*%d+%s*/%s*%d+%s*%)") then return false end
    local node = o
    while node and not node:IsA("LayerCollector") do
        if node:IsA("GuiObject") and not node.Visible then return false end
        node = node.Parent
    end
    return node ~= nil and node.Enabled
end
local function questActive()
    if questLabel and isProgress(questLabel) then return true end
    questLabel = nil
    if os.clock() < nextScan then return false end
    nextScan = os.clock() + 0.3
    local playerGui = LP:FindFirstChildOfClass("PlayerGui")
    if not playerGui then return false end
    for _, o in ipairs(playerGui:GetDescendants()) do
        if o ~= status and isProgress(o) then questLabel = o return true end
    end
    return false
end
local function questTotal()
    return questLabel and tonumber(questLabel.Text:match("%(%s*%d+%s*/%s*(%d+)%s*%)"))
end

-- BEGIN quest memory
-- env.BF_Quest survives OFF/ON and re-executing, so a quest in progress is finished, even after a level up.
local cachedLevel, cachedQuest
local function chooseQuest(active, total, level)
    local saved = env.BF_Quest
    if saved and saved.team ~= team then saved = nil end
    if level ~= cachedLevel or not cachedQuest then cachedLevel, cachedQuest = level, pickQuest(level) end
    local picked = need(cachedQuest, "quest for level " .. level)
    local left = false -- holding the boss quest of an island we have moved on from
    if saved and saved.boss then
        left = saved.group ~= picked.group
        if not left and active and total == 1 and bossAlive(saved.mob) then return saved, true end
        saved = nil -- boss dead, gone or left behind: back to level farming
    end
    -- only the boss of the island that fits the current level
    local boss = bossQuest(picked, level)
    if left then return boss or picked, false end
    if boss then
        if active and not saved and total == 1 then env.BF_Quest = boss return boss, true end
        return boss, false -- drops the mob quest at once
    end
    if active and saved and saved.count == total then return saved, true end
    -- nothing remembered: keep a quest already on screen if its kill count matches
    if active and not saved and picked.count == total then
        env.BF_Quest = picked
        return picked, true
    end
    return picked, false
end
-- END quest memory

-- BEGIN boss dodge
local dodgeUntil, watched, lastHealth, toldWarning = 0, nil, 0, false
local function startDodge(now)
    if now > dodgeUntil + 1 then dodgeUntil = now + CFG.DodgeTime end -- always leaves time to attack
end
local function bossGoal(center, now, dodging)
    local angle = now * 2.5
    local radius = dodging and CFG.DodgeRadius or CFG.OrbitRadius
    local height = dodging and CFG.DodgeRadius or CFG.Height
    return center + Vector3.new(math.cos(angle) * radius, height, math.sin(angle) * radius)
end
-- END boss dodge
-- early warning: a sign added to the boss (assumed, not confirmed). Backup: we just lost health.
local function watchBoss(boss, hum)
    if watched ~= boss then
        watched, lastHealth = boss, hum.Health
        conns[#conns + 1] = boss.DescendantAdded:Connect(function(o)
            if not o:IsA("BillboardGui") then return end
            startDodge(os.clock())
            if not toldWarning then toldWarning = true notify("Né theo cảnh báo: " .. o.Name) end
        end)
    end
    if hum.Health < lastHealth then startDodge(os.clock()) end
    lastHealth = hum.Health
end

local cachedGiver, giverKey
local function farmTick()
    local hum, root = parts(LP.Character)
    if not hum then stopFarm() return end
    local level = LP.Data.Level.Value
    if level >= CFG.MaxLevel then stopFarm() log("Max level reached") return end

    local active = questActive()
    if active then
        lastSeen = os.clock()
    elseif env.BF_Quest and os.clock() - lastSeen < 1 then
        return -- panel may be hidden for a moment
    end

    local quest, holding = chooseQuest(active, questTotal(), level)
    local key = quest.group .. ":" .. quest.index

    if not holding then
        target, hitTarget = nil, nil
        Bring.reset()
        if active then env.BF_Quest = nil invoke("AbandonQuest") task.wait(0.5) return end
        env.BF_Quest = nil
        if giverKey ~= key then giverKey, cachedGiver = key, nil end
        cachedGiver = cachedGiver or giverPosition(quest)
        local giver = need(cachedGiver, "quest giver position for " .. quest.group)
        local entrance = CFG.Entrances[quest.group]
        if entrance and (root.Position - giver).Magnitude > 3000 then
            invoke("requestEntrance", entrance)
            task.wait(1)
            return
        end
        goal, face = giver, root.CFrame.LookVector
        log("Going to quest:", quest.mob)
        if (root.Position - giver).Magnitude < 8 then
            local ok, reply = invoke("StartQuest", quest.group, quest.index)
            task.wait(2)
            nextScan = 0
            if ok and questActive() then
                env.BF_Quest, lastSeen = quest, os.clock()
            elseif enabled and quest.boss then
                bossBlocked[quest.mob] = os.clock() + 60
                log("boss quest refused:", quest.mob, tostring(reply))
            elseif enabled then
                error("quest not detected: " .. key .. " reply=" .. tostring(reply), 0)
            end
        end
        return
    end

    local entrance, spawnPos = CFG.Entrances[quest.group], spawnPosition(quest.mob)
    if entrance and spawnPos and (root.Position - spawnPos).Magnitude > 3000 then
        invoke("requestEntrance", entrance)
        task.wait(1)
        return
    end

    local mobHum, mobRoot = parts(target)
    if not (mobHum and target.Parent and bareName(target.Name) == quest.mob) then
        target = findMob(quest.mob, goal or root.Position)
        mobHum, mobRoot = parts(target)
    end
    if not mobHum and quest.boss then
        local far = bossModel(quest.mob)
        if far then spawnPos = far.HumanoidRootPart.Position end
    end
    if not mobHum then
        hitTarget = nil
        local rest, mid = spawnPos, Bring.center(quest.mob)
        if mid and spawnPos and (Vector3.new(mid.X, spawnPos.Y, mid.Z) - spawnPos).Magnitude <= CFG.BringRadius then
            rest = Vector3.new(mid.X, spawnPos.Y, mid.Z) -- wait for respawns in the middle
        end
        goal = rest and rest + Vector3.new(0, CFG.Height, 0) or goal or root.Position
        face = root.CFrame.LookVector
        log("Waiting for:", quest.mob)
        return
    end

    local atSpot = goal ~= nil and (root.Position - goal).Magnitude < 8
    local spot
    if quest.boss then Bring.reset() spot = mobRoot.CFrame else spot = Bring.step(target, atSpot) or mobRoot.CFrame end
    goal, face = spot.Position + Vector3.new(0, CFG.Height, 0), spot.LookVector
    if quest.boss then
        watchBoss(target, hum)
        goal = bossGoal(spot.Position, os.clock(), os.clock() < dodgeUntil)
        face = spot.Position - goal
    end
    if (root.Position - spot.Position).Magnitude <= CFG.Height + CFG.AttackReach then
        hitTarget, hitUntil = target, os.clock() + 0.3
        log("Farming:", quest.mob, "Lv", level)
    end
end

-- BEGIN glide
-- distance to move this frame: full speed far away, slowing down on arrival
local function glide(dist, dt)
    local eased = math.min(dist * math.min(1, 10 * dt), CFG.Speed * dt)
    return math.max(eased, math.min(dist, 20 * dt))
end
-- END glide
conns[#conns + 1] = Run.Heartbeat:Connect(function(dt)
    if not (enabled and goal) then return end
    local hum, root = parts(LP.Character)
    if not hum then return end
    local delta = goal - root.Position
    local step = glide(delta.Magnitude, dt)
    local pos = delta.Magnitude > 0.01 and root.Position + delta.Unit * step or goal
    hum.PlatformStand, hum.Sit = false, false
    local look = root.CFrame.LookVector
    local want = face or look
    if look:Dot(want) > -0.95 then want = look:Lerp(want, math.min(1, 10 * dt)) end
    root.CFrame = upright(pos, want)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
end)

local bodyParts, bodyOwner, bodyTime = {}, nil, 0
conns[#conns + 1] = Run.Stepped:Connect(function()
    local char = LP.Character
    if not (enabled and char) then return end
    Bring.hold()
    if char ~= bodyOwner or os.clock() - bodyTime > 1 then
        bodyOwner, bodyTime = char, os.clock()
        table.clear(bodyParts)
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then bodyParts[#bodyParts + 1] = p end
        end
    end
    for _, p in ipairs(bodyParts) do p.CanCollide = false end
end)

conns[#conns + 1] = Run.Heartbeat:Connect(function()
    local now = os.clock()
    if not (enabled and hitTarget and hitTarget.Parent and now < hitUntil) then return end
    if now >= nextClick then
        nextClick = now + (CFG.FastAttack and CFG.ClickDelay or CFG.AttackDelay)
        attack()
    end
    if CFG.FastAttack and now >= nextAttack then
        nextAttack = math.max(nextAttack, now - CFG.AttackDelay) + CFG.AttackDelay
        for _ = 1, CFG.HitBurst do
            local ok, err = pcall(fastHit, hitTarget)
            if not ok then CFG.FastAttack = false notify("Fast attack off: " .. tostring(err)) break end
        end
    end
end)

---------------------------------------------------------------- CONTROLS
local function setEnabled(on)
    enabled = on
    toggle.BackgroundColor3 = on and ACCENT or Color3.fromRGB(90, 90, 95)
    knob.Position = on and O(24, 2) or O(2, 2)
    if on then nextScan, lastSeen = 0, os.clock() else stopFarm() end
end

toggle.Activated:Connect(function()
    if enabled then setEnabled(false) log("Stopped") return end
    team = currentTeam()
    if not team then log("No team yet, wait or pick one") notify("No team: " .. tostring(LP.Team)) return end
    local ok, err = pcall(loadData)
    if not ok then log("Load failed:", err) notify("Load failed: " .. tostring(err)) return end
    cachedQuest = nil
    setEnabled(true)
end)

local minimized, big = false, false
minBtn.Activated:Connect(function()
    minimized = not minimized
    win.Size = minimized and UDim2.fromOffset(win.Size.X.Offset, 36) or (big and BIG or NORMAL)
end)
maxBtn.Activated:Connect(function()
    big, minimized = not big, false
    win.Size = big and BIG or NORMAL
end)

local dragStart, winStart
bar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragStart, winStart = input.Position, win.Position
        local changed
        changed = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragStart = nil
                changed:Disconnect()
            end
        end)
    end
end)
conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
    if dragStart and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
        local d = input.Position - dragStart
        win.Position = U(winStart.X.Scale, winStart.X.Offset + d.X, winStart.Y.Scale, winStart.Y.Offset + d.Y)
    end
end)

---------------------------------------------------------------- STATS
-- Stat ids, "AddPoint" and Data.Points are from memory: verify on your build.
do
    local STATS = {
        { id = "Melee", text = "Cận chiến" },
        { id = "Defense", text = "Phòng thủ" },
        { id = "Sword", text = "Kiếm" },
        { id = "Gun", text = "Súng" },
        { id = "Demon Fruit", text = "Trái Blox" },
    }
    local selected = {}

    local statTab = round(make("TextButton", win, O(8, 84), O(120, 32), { Text = "    Stats", AutoButtonColor = false }))
    local mainHit = make("TextButton", tab, O(0, 0), U(1, 0, 1, 0), { BackgroundTransparency = 1 })
    local statPage = make("Frame", win, O(140, 42), U(1, -148, 1, -50), { BackgroundTransparency = 1, Visible = false })
    make("TextLabel", statPage, O(0, 0), U(1, 0, 0, 30), { Text = "Stats", TextSize = 18, Font = Enum.Font.GothamBold, BackgroundTransparency = 1 })

    local perTick = 1 -- points added to each chosen stat every second
    make("TextLabel", statPage, O(12, 24), U(1, -90, 0, 24), { Text = "Số điểm mỗi giây", BackgroundTransparency = 1 })
    local box = round(make("TextBox", statPage, U(1, -70, 0, 24), O(70, 24), {
        Text = "1", ClearTextOnFocus = false, TextColor3 = Color3.new(1, 1, 1), TextSize = 14, Font = Enum.Font.GothamMedium }))
    box.FocusLost:Connect(function()
        local value = tonumber(box.Text)
        if value and value >= 1 and value <= 1000 then perTick = math.floor(value) end
        box.Text = tostring(perTick)
    end)

    for index, stat in ipairs(STATS) do
        local row = round(make("Frame", statPage, O(0, 52 + (index - 1) * 29), U(1, 0, 0, 26)))
        make("TextLabel", row, O(12, 0), U(1, -70, 1, 0), { Text = stat.text, BackgroundTransparency = 1 })
        local switch = round(make("TextButton", row, U(1, -52, 0.5, -10), O(40, 20),
            { BackgroundColor3 = Color3.fromRGB(90, 90, 95), AutoButtonColor = false }), 10)
        local dot = round(make("Frame", switch, O(2, 2), O(16, 16), { BackgroundColor3 = Color3.new(1, 1, 1) }), 8)
        switch.Activated:Connect(function()
            selected[stat.id] = not selected[stat.id] or nil
            switch.BackgroundColor3 = selected[stat.id] and ACCENT or Color3.fromRGB(90, 90, 95)
            dot.Position = selected[stat.id] and O(22, 2) or O(2, 2)
        end)
    end

    local function openStats(on)
        statPage.Visible, page.Visible = on, not on
    end
    statTab.Activated:Connect(function() openStats(true) end)
    mainHit.Activated:Connect(function() openStats(false) end)

    local warned, turn = false, 0
    task.spawn(function()
        while alive do
            task.wait(1)
            local data = LP:FindFirstChild("Data")
            local points = data and data:FindFirstChild("Points")
            local chosen = {}
            for _, stat in ipairs(STATS) do
                if selected[stat.id] then chosen[#chosen + 1] = stat.id end
            end
            if commF and #chosen > 0 then
                if not points then
                    if not warned then warned = true notify("Stats: Data.Points not found") end
                elseif points.Value > 0 then
                    local before = points.Value
                    -- a few points per second; rotate the start so a lone point is shared fairly
                    local left = before
                    turn = turn + 1
                    for i = 0, #chosen - 1 do
                        local id = chosen[(turn + i) % #chosen + 1]
                        local amount = math.min(perTick, left)
                        if amount > 0 then
                            invoke("AddPoint", id, amount)
                            left = left - amount
                        end
                    end
                    task.wait(1)
                    if points.Value >= before and not warned then
                        warned = true
                        notify("Stats: server did not add points")
                    end
                end
            end
        end
    end)
end

local function unload()
    alive = false
    setEnabled(false)
    for _, c in ipairs(conns) do c:Disconnect() end
    gui:Destroy()
    env.BF_Unload = nil
end
env.BF_Unload = unload
closeBtn.Activated:Connect(unload)

task.spawn(function()
    local ok, result = pcall(ensureTeam)
    if ok and result then log("Team:", result) else log("Team not set:", result) end
    local failures = 0
    while alive do
        if enabled then
            local fine, err = pcall(farmTick)
            if fine then
                failures = 0
            else
                failures = failures + 1
                log("Error:", err)
                if failures == 1 then notify("Error: " .. tostring(err)) end
                if failures >= 5 then setEnabled(false) notify("Stopped: " .. tostring(err)) end
                task.wait(1)
            end
        end
        task.wait(0.05)
    end
end)
end

local ok, err = pcall(main)
if not ok then notify("Error: " .. tostring(err)) warn(err) end
