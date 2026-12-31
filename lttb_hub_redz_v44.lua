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
    Speed = 200,           -- studs/s when 200 studs or more away
    NearSpeed = 220,       -- studs/s closer than that
    AutoBuso = true,       -- turn Buso Haki on when the character does not have it
    MobDodge = true,       -- rise 20 studs while a quest mob plays an attack animation
    Height = 15,           -- as redz
    Bring = true,          -- pull mobs together; ones that take no damage are put back
    MaxBring = 8,          -- never gather or hit more than this many mobs
    BringRadius = 300,     -- around the gather spot
    SkipPlayers = true,    -- true: do not gather when another player is within 60 studs of the spot
    FetchStrays = true,    -- fly once to a mob this client does not control, then come back
    CenterFarm = true,     -- hover fixed at the spawn centre (false = old way, flies to the mobs)
    StayWhenWaiting = true, -- wait for respawns where the last fight was
    MiddleRadius = 40,     -- the gather spot is the middle of the mobs this close to the aimed one
    Alternate = true,      -- take the two mob quests of the island in turn
    FarmY = 25,            -- lowest hover above a quest mob; taller mobs raise it
    FastAttack = true,     -- remote hits; names and arguments unverified on this build
    HitRange = 90,         -- attack mobs within this range of the character (Windy Hub)
    MaxLevel = 700,
    -- starter mob each team must NOT farm ("Trainee" is from memory)
    SkipByTeam = { Pirates = "Trainee", Marines = "Bandit" },
    AutoTeam = "Marines",  -- only used when no team is chosen yet
    AttackDelay = 0,       -- seconds between attacks; 0 = once per frame (original 0.1)
    AttackLength = 0,      -- swing length sent to RegisterAttack; nil = animation length (original). Untested
    -- coordinates from the redz file (CFrameQuest / CFrameMon), Pirate Village
    QuestPos = { BuggyQuest1 = Vector3.new(-1141.07483, 4.10001802, 3831.5498) },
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

-- square logo button: tap to show or hide the menu, hold and drag to move it
do
    local DATA = table.concat({
        "iVBORw0KGgoAAAANSUhEUgAAAKAAAACgCAAAAACupDjxAAABCGlDQ1BJQ0MgUHJvZmlsZQAAeJxjYGA8wQAELAYMDLl5JUVB7k4KEZFRCuwPGBiBEAwSk4sL",
        "GHADoKpv1yBqL+viUYcLcKakFicD6Q9ArFIEtBxopAiQLZIOYWuA2EkQtg2IXV5SUAJkB4DYRSFBzkB2CpCtkY7ETkJiJxcUgdT3ANk2uTmlyQh3M/Ck5oUG",
        "A2kOIJZhKGYIYnBncAL5H6IkfxEDg8VXBgbmCQixpJkMDNtbGRgkbiHEVBYwMPC3MDBsO48QQ4RJQWJRIliIBYiZ0tIYGD4tZ2DgjWRgEL7AwMAVDQsIHG5T",
        "ALvNnSEfCNMZchhSgSKeDHkMyQx6QJYRgwGDIYMZAKbWPz9HbOBQAAAHsUlEQVR42u3YeXCV1RnH8e95772J4NZRwrCkSoSyG6UiuwvtQFVEHauttR27uFRs",
        "sR2r7bRTt+kydnVGx1ZrZ1xqi9o6I5YqasVikABFIDUJSRAIKEuCGCUBcu97zvPrHzcBgsRxaDvSmfP558577nOeed5zz3vOeS9EURRFURRFURRFURRFURRF",
        "URRFURRFURRFURRF0f8b9590rjzW51qbjtybO3uPpIuP4NFfrU7dewTXd4d267Ujcg5+4Tgl+YdmvADpuUs/fLerp+Xee2E+MEoNH75XtsfV5GGnl1qyYdU/",
        "PqjLPXMBTmid13HUwkPXd1FGoESwrm5f4yNXATesrdp1wuzPNRzWYA78Ub2pqHZu72HPKC/l850Teo34jPbZvfJb3a1vSkoLkvTW4f3YFzRLwadpmvog/a6X",
        "qIpXtVfz71OnGvr1lumWkPddJC3qD8AkbVrTKEmp/n5Y9V2SVz7IfOpNCnt00yGjprZIWgLNkh7vLdUT8pKlaRqk0KmFAMz6dhmc/cu1LVtfmHY4D8nQ6n4h",
        "iyVdl8YbIw4VPv7E7eRWwuBBHMPLveSsG92dRw58dvaC/8JT/MhVPoslrdUtI6dkAWnqslmVqVNuSRWfnBkylnv9GYBpU8Yef5R/r+r5Dd0pLp4yPJeEXcsX",
        "1xSvh6/pI9zeJzv6nlsBhOTRr5RdXkqiMK+VL38slOCeXTtlsnfKLMjNmHQsux6fD8DYC88sTbY/+OZlknNPN/eoc1SHl4L+Mhi40YIUNJOVkqRr4WFJ0gPA",
        "1eu6p3+ha4m+ZWN3S/tpxZbLFBS0Cuj3qry8nmdaMWAgA9olSVOZJ0navLvYdS7AL/YWn6s6SfKn9BzI25XKrLitDtwtU7BP05IW0nTPGFia5n3efx7ul4JP",
        "Owvep9L9AM9J3vt8Pp9Ptw4o5rpLqbweAvihUnm9wvW+0+fTv8HZaSEt+A1Qkxa897LUe5+39cACWerTfF5K03y6pLuyrskyUwnBPQJAiQBc28T+SS7Jbqmj",
        "/BPZXFJSqOP7Xy9Y4rKlOZKs/HUT4dnz8pYhU1JSUpKt317MNRoHrAbogwM6mZTJZJJsLYzNumySaeCUimw2kwGXdZlMzg0+lTtmFcgm2ZISs2w2ydb1XKjL",
        "RzrIsLj4vPSVk9v11mWERNTCqBNDxtyW2hE/CDlnSfMrwyeCc27a8pvOL5RimbalbZlh42u7Up5KQqIagDIE7OQ0Ehz/gvGAWMXYYy1BmZ2Nw/oBdO4c+p00",
        "5+S2vDRifAKOlQct/RZk2lpcsb4nr6AVzJOX121ws1J5zefXShVC/cnQpKDUfsU6Cwr24lCACV1TcFzeZHp7AMAyeXl9g3aZWfsoqFFQ0OXcKq9g1UO4SV5B",
        "NV1zbMNwyt+VSf7MniNY5gy59lYALsQhqhiHw1EDZ+CA5ZyvBGXu3QS7AedqThtKIrdnznqAFV0Zx5T4rGVqtwNjKknIsHjqMXKWbF5LxRCckvbXGQdY9slm",
        "jkZYUstFSrDMg00M6guWtPyz5xwsR0BfAK6YYgmJnhh4Ek5JeyOMxZFQPWSoc0ryy6D/IByOhknOMLfmjZ5LJSDqAa7rE5ypqfYsDNEEI44zJzY1MAqHs303",
        "/yrDnVOiKqjMBSf2b+HFAttwJBr4s48POPnG3yaO4JavmNynK9kpQ3FyHbXlOTlcx2q4oH9w5ravqDywsEFdn2fgSHgZuPkGJQT3GBMAUQUTEaKJygoSZd7d",
        "0H3zK0b1kcPZZqgExMHHuEvkJQXtan1Xxf3yUn6qVGZvX/HZxTIF1TBdJpm/c8J1LRaU6jfcZ14yu++cKefcsOjHxVT9tskkW77o5WZJ8mou4zUFBS2ccesO",
        "M3l9lyvkFVQN4/Iy006mK0hmP5k0Z7OZvK48qMCyraFYoRRMVtDv4R5L959KUv2JkR3BpK4Dj9eO4VylVPtavlRMdW7oPhIpSKnCbMo2an9HBZ3Pz5XK6wG4",
        "Ul5eSxiz17q/N5l1jj7oJ95xd6IgEklOXrknr4FmJ0DeezMzVdPwXJIamAUzn/Fzmni0KVsQeFPI717d9Yzgzcx8mnr5kN1zzV/ZsdkCIqRpMAtqq+cMk5lW",
        "w+lmZraGukaXmuR9kENuff379uQ7DxiutjsAKnbI72/TNKhY03WHkjbPBpjwRvE6SJu6Ej2mA700GWDu/vGTtBq2S5KmwPLu3fRT7+0P8Dbv/Sfq2xdeP3VI",
        "BsKOdQufagTYeOnd46Cj5qmZJweStnWw8fTbLhld6rB3ahf+YRvAinO+OWtEiUNbXn+4O2GDTwBcsG2rFr4CwL395pShbc+v/apkpQuobN0p5VqXwp5Gj3PL",
        "YdHom6cO0bq1M07COff0Id9JJlclcnXnbdnfMq5vvr2x50iP7tt3b7rzzQNaTj3q6F2hddsHH5rKB7vObS0fEDC2sr5t5OD2s64tdSFTP+aQMWcGkxVWrvjf",
        "v6kdwl1S+zt5SVawMKuXoCblfZCe+SgKfC6fSirkU1N6TW9BX+yUJN35URS4c9/a9OL0Xl87/7j+a8Ocf/vPH0F95cuOH3RcaGt5p7qq+oj9p6KsLP6XF0VR",
        "FEVRFEVRFEVRFEVRFEVRFEVRFEVRFEVRFEVRFB0J/g2BeCYfu8yfLAAAAABJRU5ErkJggg==",
    })
    local ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local function decode(text)
        local value = {}
        for i = 1, #ABC do value[ABC:sub(i, i)] = i - 1 end
        local out, buffer, bits = {}, 0, 0
        for c in text:gmatch("[%w+/]") do
            buffer, bits = buffer * 64 + value[c], bits + 6
            if bits >= 8 then
                bits = bits - 8
                out[#out + 1] = string.char(math.floor(buffer / 2 ^ bits))
                buffer = buffer % 2 ^ bits
            end
        end
        return table.concat(out)
    end

    local logo = round(make("ImageButton", gui, U(0, 14, 0.3, 0), O(56, 56),
        { BackgroundColor3 = Color3.new(0, 0, 0), AutoButtonColor = false }), 8)
    local ok, asset = pcall(function()
        local custom = getcustomasset or getsynasset
        writefile("lttb_logo.png", decode(DATA))
        return custom("lttb_logo.png")
    end)
    if ok and asset then
        logo.Image = asset
    else -- executor without writefile or getcustomasset: write the name instead
        make("TextLabel", logo, O(0, 0), U(1, 0, 1, 0), { Text = "Quốc\nDũng", TextSize = 15, Font = Enum.Font.GothamBlack,
            TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 1 })
    end

    local from, origin, dragged
    logo.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            from, origin, dragged = input.Position, logo.Position, false
            local changed
            changed = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    if from and not dragged then win.Visible = not win.Visible end
                    from = nil
                    changed:Disconnect()
                end
            end)
        end
    end)
    -- tracked through UserInputService so a fast drag does not slip off the button
    conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
        if from and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = input.Position - from
            if dragged or d.Magnitude > 8 then
                dragged = true
                logo.Position = U(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
            end
        end
    end)
end

local tab = round(make("TextLabel", win, O(8, 122), O(120, 32), { Text = "    Main Farm" }))
-- marker of the open tab: a child of the window, so it can slide between the tabs
local marker = round(make("Frame", win, O(8, 130), O(3, 16), { BackgroundColor3 = ACCENT, ZIndex = 2 }), 2)

local page = make("Frame", win, O(140, 42), U(1, -148, 1, -50), { BackgroundTransparency = 1 })
local card = round(make("Frame", page, O(0, 38), U(1, 0, 0, 60))) -- below the weapon list header
make("TextLabel", card, O(12, 10), U(1, -80, 0, 20), { Text = "Auto Farm Level", BackgroundTransparency = 1 })
make("TextLabel", card, O(12, 30), U(1, -80, 0, 20), { Text = "Level 1-700", TextColor3 = Color3.fromRGB(160, 160, 165), TextSize = 11, BackgroundTransparency = 1 })
local toggle = round(make("TextButton", card, U(1, -56, 0.5, -11), O(44, 22), { BackgroundColor3 = Color3.fromRGB(90, 90, 95) }), 11)
local knob = round(make("Frame", toggle, O(2, 2), O(18, 18), { BackgroundColor3 = Color3.new(1, 1, 1) }), 9)

-- BEGIN weapon card
-- "Gun" and "Blox Fruit" ToolTip values are from memory: verify by equipping on your build.
local WEAPONS = { "Melee", "Sword", "Gun", "Blox Fruit" }
local dropHead = round(make("TextButton", page, O(0, 0), U(1, 0, 0, 30), { AutoButtonColor = false }))
local dropText = make("TextLabel", dropHead, O(12, 0), U(1, -44, 1, 0), { BackgroundTransparency = 1, Font = Enum.Font.GothamBold })
local arrow = make("TextLabel", dropHead, U(1, -30, 0, 5), O(20, 20), { Text = ">", TextSize = 18, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 1 })
local dropList = round(make("Frame", page, O(0, 32), U(1, 0, 0, #WEAPONS * 22), { Visible = false, ZIndex = 2, Active = true }))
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
local waitAt = {} -- [mob name] = where it was last fought
local trip = { on = false, busy = false } -- gacha flight; busy = a farm tick is running
local function upright(pos, look)
    local flat = Vector3.new(look.X, 0, look.Z)
    flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
    return CFrame.lookAt(pos, pos + flat)
end

---------------------------------------------------------------- BRING
-- At most CFG.MaxBring mobs are held. A dead one is replaced by exactly one new mob.
-- Only held mobs are ever hit. Moving them is done as in the redz file.
local function bareName(name) return (name:gsub("%s*%[.*$", "")) end
-- Gathering and farm position follow the Night Hub aura farm: mobs are pulled onto the spot of
-- the aimed mob, only while this client owns their physics, and the character hovers above it.
local Bring = {}
do
    local held = {} -- [mob] = state
    local list = {} -- mobs picked by the last scan, anchor first
    local ghosts = setmetatable({}, { __mode = "k" }) -- [mob] = time it may be picked again
    local heights = setmetatable({}, { __mode = "k" })
    local anchor, spot, scanned = nil, nil, 0

    local function near(position, range)
        local _, root = parts(LP.Character)
        return root ~= nil and (root.Position - position).Magnitude <= range
    end

    local function owns(part)
        if type(isnetworkowner) == "function" then
            local ok, result = pcall(isnetworkowner, part)
            if ok then return result == true end
        end
        return part.ReceiveAge == 0
    end

    local function claimRadius()
        if type(sethiddenproperty) == "function" then
            pcall(sethiddenproperty, LP, "MaxSimulationRadius", 5000)
            pcall(sethiddenproperty, LP, "SimulationRadius", 5000)
        end
        if type(setsimulationradius) == "function" then pcall(setsimulationradius, 5000, 5000) end
    end

    local function stateOf(mob, hum)
        local state = held[mob]
        if not state then
            local now = os.clock()
            state = { hum = hum, speed = hum.WalkSpeed, health = hum.Health, changed = now, lost = 0, lostAt = 0 }
            held[mob] = state
        end
        return state
    end

    local function release(mob)
        local state = held[mob]
        if state and state.frozen and state.hum.Parent then
            state.hum.WalkSpeed, state.hum.JumpPower, state.hum.PlatformStand = state.speed, state.jump, state.stand
            for part, was in pairs(state.parts or {}) do
                if part.Parent then part.CanCollide = was end
            end
        end
        held[mob] = nil
    end

    local function releaseAll()
        for mob in pairs(held) do release(mob) end
    end

    function Bring.reset()
        releaseAll()
        table.clear(list)
        anchor, spot, scanned = nil, nil, 0
    end

    local function valid(mob, name)
        local folder = workspace:FindFirstChild("Enemies")
        return mob and mob.Parent == folder and parts(mob) and bareName(mob.Name) == name
    end

    local function playerNear(position)
        for _, player in ipairs(Players:GetPlayers()) do
            local root = player ~= LP and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if root and (root.Position - position).Magnitude < 60 then return true end
        end
        return false
    end

    local function nearest(name, from)
        local folder = workspace:FindFirstChild("Enemies")
        local best, bestDist = nil, math.huge
        for _, mob in ipairs(folder and folder:GetChildren() or {}) do
            local hum, root = parts(mob)
            if hum and bareName(mob.Name) == name then
                local dist = (root.Position - from).Magnitude
                if dist < bestDist then best, bestDist = mob, dist end
            end
        end
        return best
    end

    local function scan(name)
        table.clear(list)
        list[1] = anchor
        if not CFG.Bring or (CFG.SkipPlayers and playerNear(spot.Position)) then return end
        local folder = workspace:FindFirstChild("Enemies")
        local found = {}
        for _, mob in ipairs(folder and folder:GetChildren() or {}) do
            local hum, root = parts(mob)
            if hum and mob ~= anchor and bareName(mob.Name) == name and os.clock() >= (ghosts[mob] or 0)
                and not hum.DisplayName:find("Boss") then
                local dist = (root.Position - spot.Position).Magnitude
                if dist <= CFG.BringRadius then found[#found + 1] = { mob = mob, dist = dist } end
            end
        end
        table.sort(found, function(a, b) return a.dist < b.dist end)
        for i = 1, math.min(#found, CFG.MaxBring - 1) do list[#list + 1] = found[i].mob end
    end

    -- centre of the living mobs of this name around a point (Windy Hub: tbl16.Middle)
    local function middle(name, around)
        local folder = workspace:FindFirstChild("Enemies")
        local sum, count = Vector3.zero, 0
        for _, mob in ipairs(folder and folder:GetChildren() or {}) do
            local hum, root = parts(mob)
            if hum and bareName(mob.Name) == name and (root.Position - around).Magnitude <= CFG.MiddleRadius then
                sum, count = sum + root.Position, count + 1
            end
        end
        return count > 0 and sum / count or around
    end

    -- fixed camp: X/Z = average of this mob's spawn parts, Y = ground height of a living mob
    local camps = {}
    local function center(name)
        if camps[name] then return camps[name] end
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local spawns = origin and origin:FindFirstChild("EnemySpawns")
        local sum, count = Vector3.zero, 0
        for _, p in ipairs(spawns and spawns:GetChildren() or {}) do
            if p:IsA("BasePart") and bareName(p.Name) == name then sum, count = sum + p.Position, count + 1 end
        end
        if count == 0 then return nil end
        local mid = sum / count
        local _, root = parts(nearest(name, mid))
        if not root or (root.Position - mid).Magnitude > CFG.BringRadius then return mid end
        camps[name] = Vector3.new(mid.X, root.Position.Y, mid.Z)
        return camps[name]
    end

    -- nearest living mob inside the camp, one that may be picked if there is one
    local function campMob(name, from)
        local folder = workspace:FindFirstChild("Enemies")
        local best, bestDist = nil, math.huge
        for _, mob in ipairs(folder and folder:GetChildren() or {}) do
            local hum, root = parts(mob)
            if hum and bareName(mob.Name) == name then
                local dist = (root.Position - from).Magnitude
                if dist <= CFG.BringRadius then
                    if os.clock() < (ghosts[mob] or 0) then dist = dist + 100000 end
                    if dist < bestDist then best, bestDist = mob, dist end
                end
            end
        end
        return best
    end

    -- returns the gather CFrame and the aimed mob
    function Bring.step(name, from)
        for mob in pairs(held) do
            if not valid(mob, name) then release(mob) end
        end
        local camp = CFG.CenterFarm and CFG.Bring and center(name)
        if camp then
            spot = CFrame.new(camp)
            if not valid(anchor, name) or os.clock() < (ghosts[anchor] or 0)
                or (anchor.HumanoidRootPart.Position - camp).Magnitude > CFG.BringRadius then
                anchor, scanned = campMob(name, camp), 0
            end
            if not anchor then table.clear(list) return spot, nil end
            if os.clock() - scanned > 0.3 then
                scanned = os.clock()
                claimRadius()
                scan(name)
            end
            return spot, anchor
        end
        if not valid(anchor, name) then
            local nextMob = spot and nearest(name, spot.Position)
            local _, nextRoot = parts(nextMob)
            if nextRoot and (nextRoot.Position - spot.Position).Magnitude <= 12 then
                anchor = nextMob -- mobs still gathered here: stay where we are
            else
                anchor, spot = nearest(name, from), nil
            end
            scanned = 0
        end
        local _, anchorRoot = parts(anchor)
        if not anchorRoot then table.clear(list) return nil, nil end
        -- the spot is fixed until the gathered mobs are gone, so the character does not drift
        if not spot then
            spot = CFrame.new(CFG.Bring and middle(name, anchorRoot.Position) or anchorRoot.Position)
        end
        if os.clock() - scanned > 0.3 then
            scanned = os.clock()
            claimRadius()
            scan(name)
        end
        return spot, anchor
    end

    function Bring.height()
        local height = heights[anchor]
        if not height then
            local ok, size = pcall(anchor.GetExtentsSize, anchor)
            height = (ok and size.Y or 10) * 0.5
            heights[anchor] = height
        end
        if CFG.Weapon == "Blox Fruit" then return math.clamp(height + 6, 10, 20) end
        return math.max(CFG.FarmY, height + 5)
    end

    function Bring.targets()
        local out = {}
        for _, mob in ipairs(list) do
            if parts(mob) then out[#out + 1] = mob end
        end
        return out
    end

    -- what the gathering is doing, for the status line
    function Bring.info(name)
        local folder = workspace:FindFirstChild("Enemies")
        local alive_, mine, there = 0, 0, 0
        for _, mob in ipairs(folder and folder:GetChildren() or {}) do
            local hum, root = parts(mob)
            if hum and bareName(mob.Name) == name then
                alive_ = alive_ + 1
                if owns(root) then mine = mine + 1 end
                if spot and (root.Position - spot.Position).Magnitude <= 15 then there = there + 1 end
            end
        end
        local text = string.format("quái %d | điều khiển được %d | tại điểm gom %d", alive_, mine, there)
        if CFG.SkipPlayers and spot and playerNear(spot.Position) then text = text .. " | có người gần: tạm không gom" end
        return text
    end

    -- the listed mob closest to the gather spot, so the hit lands on the pile
    function Bring.aim()
        local best, bestDist = nil, math.huge
        for _, mob in ipairs(list) do
            local hum, root = parts(mob)
            if hum and spot and (root.Position - spot.Position).Magnitude < bestDist then
                best, bestDist = mob, (root.Position - spot.Position).Magnitude
            end
        end
        return best
    end

    -- as tbl16.Stray in the reference script: a listed mob that is not ours yet. It gets 2 s of
    -- the character next to it, then is left alone for 15 s.
    local chased = setmetatable({}, { __mode = "k" })
    function Bring.stray()
        if not (CFG.FetchStrays and spot) then return nil end
        local now = os.clock()
        for _, mob in ipairs(list) do
            local hum, root = parts(mob)
            if hum and not owns(root) and now >= (ghosts[mob] or 0)
                and (root.Position - spot.Position).Magnitude > 12 and near(root.Position, 150) then
                local since = chased[mob]
                if not since or now - since > 15 then chased[mob] = now return mob end
                if now - since < 2 then return mob end
            end
        end
        return nil
    end

    function Bring.hold()
        if not (spot and CFG.Bring) then return end
        if not near(spot.Position, CFG.BringRadius + 50) then releaseAll() return end
        local now = os.clock()
        for _, mob in ipairs(list) do
            local hum, root = parts(mob)
            if hum and now >= (ghosts[mob] or 0) then
                local state = stateOf(mob, hum)
                local mine = owns(root)
                if state.owned and not mine then
                    state.lost = (now - state.lostAt < 5) and state.lost + 1 or 1
                    state.lostAt = now
                end
                state.owned = mine
                if state.lost >= 3 then
                    ghosts[mob] = now + 15
                    release(mob)
                elseif not mine then
                    state.changed = now
                else
                    local atSpot = (root.Position - spot.Position).Magnitude <= 12
                    if hum.Health ~= state.health or not atSpot or not near(spot.Position, 60) then
                        state.health, state.changed = hum.Health, now
                    end
                    if now - state.changed > 4 then
                        ghosts[mob] = now + 10
                        release(mob)
                    else
                        if not state.frozen then
                            state.frozen, state.jump, state.stand, state.parts = true, hum.JumpPower, hum.PlatformStand, {}
                            for _, p in ipairs(mob:GetDescendants()) do
                                if p:IsA("BasePart") then state.parts[p] = p.CanCollide end
                            end
                        end
                        -- as the reference script: no walking, jumping or pushing each other
                        hum.WalkSpeed, hum.JumpPower, hum.PlatformStand = 0, 0, true
                        for p in pairs(state.parts) do p.CanCollide = false end
                        if (root.Position - spot.Position).Magnitude >= 1 then root.CFrame = spot end
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.AssemblyAngularVelocity = Vector3.zero
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------- QUESTS
local Quests, Guide
local function loadData()
    Quests = require(need(RS:FindFirstChild(CFG.Game.QuestModule), CFG.Game.QuestModule))
    Guide = require(need(RS:FindFirstChild(CFG.Game.GuideModule), CFG.Game.GuideModule))
    need(Guide.Data and Guide.Data.NPCList, "GuideModule.Data.NPCList")
end

local questBlocked = {} -- ["group:index"] = time it may be taken again (Windy Hub: 120 s)
local questFails = {}
local function blocked(group, index) return os.clock() < (questBlocked[group .. ":" .. index] or 0) end

local function pickQuest(level)
    local best, fallback
    for group, list in pairs(Quests) do
        for index, q in pairs(list) do
            if type(q) == "table" and type(q.LevelReq) == "number" and type(q.Task) == "table"
                and q.LevelReq <= level and group ~= "CitizenQuest" then
                local mob, count = next(q.Task)
                if mob and count > 1 and mob ~= CFG.SkipByTeam[team]
                    then
                    local found = { group = group, index = index, level = q.LevelReq, mob = mob, count = count, team = team }
                    if not fallback or found.level > fallback.level then fallback = found end
                    if not blocked(group, index) and (not best or found.level > best.level) then best = found end
                end
            end
        end
    end
    return best or fallback -- everything skipped: take the best one anyway
end

-- the other mob quest of the same island, or nil
local function otherQuest(base, level)
    local best
    for index, q in pairs(Quests[base.group] or {}) do
        if index ~= base.index and not blocked(base.group, index) and type(q) == "table" and type(q.LevelReq) == "number" and type(q.Task) == "table"
            and q.LevelReq <= level then
            local mob, count = next(q.Task)
            if mob and count > 1 and mob ~= CFG.SkipByTeam[team] and (not best or q.LevelReq > best.level) then
                best = { group = base.group, index = index, level = q.LevelReq, mob = mob, count = count, team = team }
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

---------------------------------------------------------------- ATTACK
local function equip()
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
end

-- Fast attack as in the Night Hub script: one swing every AttackDelay, one hit that carries
-- every listed mob near the aimed one, sent through the game's own SendHitsToServer.
local attackList = {} -- the only mobs that may be hit
local comboSize = setmetatable({}, { __mode = "k" }) -- [tool] = swings in its basic combo
local combat, comboIndex, hitSender, warnedSender = nil, 0, nil, false

local function getCombat()
    if combat then return combat end
    local modules = need(RS:FindFirstChild("Modules"), "Modules")
    local net = need(modules:FindFirstChild("Net"), "Modules.Net")
    local found = {
        net = net,
        registerAttack = need(net:FindFirstChild("RE/RegisterAttack"), "RE/RegisterAttack"),
        registerHit = need(net:FindFirstChild("RE/RegisterHit"), "RE/RegisterHit"),
    }
    local ok, util = pcall(require, modules:FindFirstChild("CombatUtil"))
    if ok then found.util = util end
    local fine, global = pcall(require, RS:FindFirstChild("Global"))
    if fine then found.global = global end
    combat = found
    return found
end

local function hitPart(model)
    return model:FindFirstChild("Head") or model:FindFirstChild("UpperTorso") or model:FindFirstChild("ModelHitbox")
        or model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
end

local function sendHits(c, part, others)
    local send = c.global and c.global.SendHitsToServer
    if send and pcall(send, part, others) then return end
    if hitSender == nil then
        hitSender = false
        pcall(function() hitSender = (getsenv or getmenv)(c.net)._G.SendHitsToServer or false end)
    end
    if hitSender and pcall(hitSender, part, others) then return end
    if not warnedSender then
        warnedSender = true
        notify("Fast attack: SendHitsToServer not found, sending the bare remote")
    end
    c.registerHit:FireServer(part, others)
end

local function attack(aim)
    local char = LP.Character
    local hum, myRoot = parts(char)
    local tool = char and char:FindFirstChildOfClass("Tool")
    if not (hum and tool) then return end
    local kind = tool:GetAttribute("WeaponType") or tool.ToolTip
    if kind ~= "Melee" and kind ~= "Sword" then return end

    local function inReach(mob)
        local mobHum, root = parts(mob)
        return mobHum ~= nil and (root.Position - myRoot.Position).Magnitude <= CFG.HitRange
    end
    if not (aim and inReach(aim)) then
        aim = nil
        for _, mob in ipairs(attackList) do
            if inReach(mob) then aim = mob break end
        end
    end
    local main = aim and hitPart(aim)
    if not main then return end

    local c = getCombat()
    -- combo size is looked up once per tool; animation length only when AttackLength is nil
    local length = CFG.AttackLength
    local size = comboSize[tool]
    if not size then
        pcall(function()
            size = math.clamp(#c.util:GetWeaponData(c.util:GetWeaponName(tool)).Moveset.Basic, 1, 3)
            comboSize[tool] = size
        end)
    end
    comboIndex = comboIndex % (size or 3) + 1
    if not length then
        length = 0.5
        pcall(function()
            local weapon = c.util:GetWeaponName(tool)
            local cache = c.util:GetMovesetAnimCache(hum) or {}
            local track = cache[c.util:GetPureWeaponName(weapon) .. "-basic" .. comboIndex]
            if track and track.Length > 0 then length = track.Length / (track:GetAttribute("SpeedMult") or 1) end
        end)
    end
    c.registerAttack:FireServer(length, comboIndex)

    local others = {}
    for _, mob in ipairs(attackList) do
        local part = mob ~= aim and parts(mob) and hitPart(mob)
        if part and (part.Position - main.Position).Magnitude < 60 then others[#others + 1] = { mob, part } end
    end
    sendHits(c, main, others)
end

---------------------------------------------------------------- FARM LOOP
local hitTarget, hitUntil = nil, 0
local unwatchAll

-- Character state while flying, as the Windy Hub tween; everything is put back afterwards.
local FLY_OFF = { Enum.HumanoidStateType.Freefall, Enum.HumanoidStateType.FallingDown,
    Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Swimming,
    Enum.HumanoidStateType.Seated, Enum.HumanoidStateType.Jumping }
local posed, unseatAt = nil, 0 -- what the current humanoid was like before

local function releasePose()
    local was = posed
    posed = nil
    if not (was and was.hum.Parent) then return end
    for state, on in pairs(was.states) do was.hum:SetStateEnabled(state, on) end
    was.hum.AutoRotate, was.hum.PlatformStand = was.autoRotate, was.platformStand
    was.hum:ChangeState(Enum.HumanoidStateType.GettingUp)
end

local function holdPose(hum, root)
    if hum.SeatPart and os.clock() - unseatAt > 0.5 then
        unseatAt = os.clock()
        local weld = hum.SeatPart:FindFirstChild("SeatWeld")
        hum.Sit = false
        if weld then weld:Destroy() end
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
        root.CFrame = root.CFrame + Vector3.new(0, 8, 0)
    end
    if not posed or posed.hum ~= hum then
        releasePose()
        posed = { hum = hum, autoRotate = hum.AutoRotate, platformStand = hum.PlatformStand, states = {} }
        for _, state in ipairs(FLY_OFF) do posed.states[state] = hum:GetStateEnabled(state) end
    end
    for _, state in ipairs(FLY_OFF) do hum:SetStateEnabled(state, false) end
    hum.AutoRotate, hum.PlatformStand = false, false
    if hum:GetState() ~= Enum.HumanoidStateType.Running then hum:ChangeState(Enum.HumanoidStateType.Running) end
    hum:Move(Vector3.zero, false)
end

local function stopFarm()
    goal, face, hitTarget = nil, nil, nil
    releasePose()
    table.clear(attackList)
    Bring.reset()
    if unwatchAll then unwatchAll() end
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
    local last = env.BF_Last
    if CFG.Alternate and last == picked.group .. ":" .. picked.index then
        return otherQuest(picked, level) or picked, false
    end
    return picked, false
end
-- END quest memory

-- BEGIN travel and dodge (values and timing from the Night Hub level farm)
-- requestEntrance points found in BTnZRa.txt
local SKY_GATE = Vector3.new(-7894, 5547, -380)
local SEA_GATE = Vector3.new(61163.85, 11.68, 1819.78) -- Underwater City
local SEA_EXIT = Vector3.new(3864.69, 6.74, -1926.21)  -- back up to the whirlpool
local gateAt = 0
-- true while a teleport was just asked for
local function useGate(from, to)
    local below = (to - SEA_GATE).Magnitude < 3000
    local inside = (from - SEA_GATE).Magnitude < 3000
    local gate
    if below and not inside then gate = SEA_GATE
    elseif inside and not below then gate = SEA_EXIT
    elseif to.Y > 4000 and from.Y < 4000 then gate = SKY_GATE end
    if not gate then return false end
    if os.clock() - gateAt > 5 then
        gateAt = os.clock()
        goal = nil
        invoke("requestEntrance", gate)
        task.wait(1)
    end
    return true
end

local patrolMob, patrolIndex, patrolSince, patrolList = nil, 1, 0, {}
-- no quest mob alive: visit its spawn points one after another
local function patrol(mob, from)
    if patrolMob ~= mob or #patrolList == 0 then
        patrolMob, patrolIndex, patrolSince = mob, 1, os.clock()
        table.clear(patrolList)
        local origin = workspace:FindFirstChild("_WorldOrigin")
        local spawns = origin and origin:FindFirstChild("EnemySpawns")
        for _, p in ipairs(spawns and spawns:GetChildren() or {}) do
            if bareName(p.Name) == mob and p:IsA("BasePart") then patrolList[#patrolList + 1] = p.Position end
        end
    end
    if #patrolList == 0 then return nil end
    local point = patrolList[patrolIndex]
    local flat = Vector3.new(point.X - from.X, 0, point.Z - from.Z)
    if flat.Magnitude <= 40 or os.clock() - patrolSince > 15 then
        patrolIndex, patrolSince = patrolIndex % #patrolList + 1, os.clock()
    end
    return point
end

local dodgeUntil, mobDodgeUntil = 0, 0
local watching = setmetatable({}, { __mode = "k" })
local IGNORE_ANIMS = { ["8349216001"] = true, ["8349203203"] = true }
local function watchAnims(model, boss)
    if watching[model] then return end
    local animator = model:FindFirstChildWhichIsA("Animator", true)
    if not animator then return end
    watching[model] = animator.AnimationPlayed:Connect(function(track)
        if track.Looped or track.Length < 1 then return end
        local hold = math.clamp(track.Length, 1, 2.5)
        if boss then
            local value = track.Priority.Value
            if value < 2 or value > 5 then return end
            if IGNORE_ANIMS[string.match(track.Animation.AnimationId, "%d+$") or ""] then return end
            dodgeUntil = math.max(dodgeUntil, os.clock() + hold)
        elseif CFG.MobDodge and track.Priority == Enum.AnimationPriority.Action then
            local _, mine = parts(LP.Character)
            local _, root = parts(model)
            if mine and root and (mine.Position - root.Position).Magnitude <= 80 then
                mobDodgeUntil = math.max(mobDodgeUntil, os.clock() + hold)
            end
        end
    end)
end
local function unwatch()
    for model, conn in pairs(watching) do conn:Disconnect() watching[model] = nil end
    dodgeUntil, mobDodgeUntil = 0, 0
end
unwatchAll = unwatch

local function bossHeight(model)
    local ok, size = pcall(model.GetExtentsSize, model)
    return math.max(CFG.FarmY, (ok and size.Y or 10) * 0.5 + 5)
end

local busoAt = 0
local function ensureBuso()
    local char = LP.Character
    if CFG.AutoBuso and char and not char:FindFirstChild("HasBuso") and os.clock() - busoAt > 10 then
        busoAt = os.clock()
        invoke("Buso")
    end
end
-- END travel and dodge

local cachedGiver, giverKey
local emptyKey, emptySince, emptyTick = nil, nil, 0
local function skipQuest(key, why)
    questBlocked[key], questFails[key] = os.clock() + 120, nil
    env.BF_Quest, env.BF_Last, cachedQuest = nil, nil, nil
    log("Skip quest " .. key .. " 120 s:", why)
end
local function farmTick()
    local hum, root = parts(LP.Character)
    if not hum then stopFarm() return end
    local level = LP.Data.Level.Value
    if level >= CFG.MaxLevel then stopFarm() log("Max level reached") return end

    local active = questActive()
    if active then
        lastSeen = os.clock()
    elseif env.BF_Quest and os.clock() - lastSeen < 0.5 then
        return -- panel may be hidden for a moment
    end

    local quest, holding = chooseQuest(active, questTotal(), level)
    local key = quest.group .. ":" .. quest.index

    if not holding then
        hitTarget = nil
        table.clear(attackList)
        Bring.reset()
        if active then env.BF_Quest = nil invoke("AbandonQuest") task.wait(0.5) return end
        env.BF_Quest = nil
        if giverKey ~= key then giverKey, cachedGiver = key, nil end
        cachedGiver = cachedGiver or giverPosition(quest)
        local giver = need(cachedGiver, "quest giver position for " .. quest.group)
        if useGate(root.Position, giver) then return end
        goal, face = giver + Vector3.new(0, 3, 0), root.CFrame.LookVector
        log("Going to quest:", quest.mob)
        if (root.Position - giver).Magnitude <= 12 then
            task.wait(0.3) -- settle before asking, as Windy Hub does
            if not (alive and enabled) then return end
            local ok, reply = invoke("StartQuest", quest.group, quest.index)
            -- wait only until the quest panel shows up, 2 s at most
            local started, limit = false, os.clock() + 2
            repeat
                task.wait(0.1)
                nextScan = 0
                started = questActive()
            until started or not (alive and enabled) or os.clock() >= limit
            if ok and started then
                questFails[key] = nil
                env.BF_Quest, lastSeen = quest, os.clock()
                if not quest.boss then env.BF_Last = key end
            elseif enabled and quest.boss then
                bossBlocked[quest.mob] = os.clock() + 60
                log("boss quest refused:", quest.mob, tostring(reply))
            elseif enabled then
                questFails[key] = (questFails[key] or 0) + 1
                log("Quest refused:", key, tostring(reply))
                if (type(reply) == "number" and reply >= 2) or questFails[key] >= 4 then
                    skipQuest(key, "refused")
                else
                    task.wait(0.5)
                end
            end
        end
        return
    end

    local spawnPos = spawnPosition(quest.mob)
    if spawnPos and useGate(root.Position, spawnPos) then return end
    ensureBuso()

    local height = CFG.Height
    local target, spot
    if quest.boss then
        Bring.reset()
        target = bossModel(quest.mob)
        local _, mobRoot = parts(target)
        if mobRoot then spot = mobRoot.CFrame end
    else
        spot, target = Bring.step(quest.mob, root.Position)
        if target then height = Bring.height() end
    end
    if not (target and spot) then
        hitTarget = nil
        table.clear(attackList)
        if emptyKey ~= key or not emptySince or os.clock() - emptyTick > 3 then emptyKey, emptySince = key, os.clock() end
        emptyTick = os.clock()
        if not quest.boss and os.clock() - emptySince > 60 then
            emptySince = nil
            skipQuest(key, "no mob for 60 s")
            invoke("AbandonQuest")
            return
        end
        if CFG.CenterFarm and spot and not quest.boss then
            goal = spot.Position + Vector3.new(0, CFG.FarmY, 0) -- wait here for the respawn
        elseif CFG.StayWhenWaiting and waitAt[quest.mob] then
            goal = waitAt[quest.mob]
        else
            local rest = patrol(quest.mob, root.Position) or spawnPos
            goal = rest and rest + Vector3.new(0, 30, 0) or goal or root.Position
        end
        face = root.CFrame.LookVector
        log("Waiting for:", quest.mob)
        return
    end

    emptySince = nil

    if quest.boss then
        watchAnims(target, true)
        height = bossHeight(target) + (os.clock() < dodgeUntil and 35 or 0)
    else
        for _, mob in ipairs(Bring.targets()) do watchAnims(mob, false) end
        if os.clock() < mobDodgeUntil then height = height + 20 end
    end
    goal = spot.Position + Vector3.new(0, height, 0) -- mobs are brought here, we do not go to them
    if not quest.boss then
        waitAt[quest.mob] = goal
        local stray = Bring.stray()
        if stray then goal = stray.HumanoidRootPart.Position + Vector3.new(0, CFG.FarmY, 0) end
    end
    face = spot.LookVector
    -- attack without waiting to arrive: attack() itself skips mobs beyond HitRange
    table.clear(attackList)
    for i, mob in ipairs(quest.boss and { target } or Bring.targets()) do attackList[i] = mob end
    hitTarget, hitUntil = not quest.boss and Bring.aim() or target, os.clock() + 0.3
    log("Farming: " .. quest.mob .. (quest.boss and "" or "\n" .. Bring.info(quest.mob)))
end

-- Movement as the Windy Hub tween: the target is smoothed (0.075 s), the character moves toward
-- it at a constant speed, and slows to 180 after the server keeps pulling it back.
local smooth, lastSet, pullFrom, pulls, slowed = nil, nil, nil, 0, false
local function resetMover()
    smooth, lastSet, pullFrom, pulls, slowed = nil, nil, nil, 0, false
    releasePose()
end
conns[#conns + 1] = Run.Heartbeat:Connect(function(dt)
    if not ((enabled or trip.on) and goal) then resetMover() return end
    local hum, root = parts(LP.Character)
    if not hum then resetMover() return end
    dt = math.min(dt, 0.1)
    local from = root.Position
    if lastSet and (from - lastSet).Magnitude > 25 then
        if pullFrom and (from - pullFrom).Magnitude <= 50 then
            pulls = pulls + 1
            if pulls > 3 then slowed = true end
        else
            pullFrom, pulls = from, 1
        end
    end
    local speed = (goal - from).Magnitude >= 200 and CFG.Speed or CFG.NearSpeed
    if slowed then speed = math.min(speed, 150) end
    smooth = smooth and smooth:Lerp(goal, 1 - math.exp(-dt / 0.075)) or goal
    local delta = smooth - from
    local pos = delta.Magnitude <= speed * dt and smooth or from + delta.Unit * (speed * dt)
    holdPose(hum, root)
    local look = root.CFrame.LookVector
    local want = face or look
    if look:Dot(want) > -0.95 then want = look:Lerp(want, math.min(1, 10 * dt)) end
    root.CFrame = upright(pos, want)
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    lastSet = pos
end)

local bodyParts, bodyOwner, bodyTime = {}, nil, 0
conns[#conns + 1] = Run.Stepped:Connect(function()
    local char = LP.Character
    if not ((enabled or trip.on) and char) or trip.walk then return end
    if not trip.on then Bring.hold() end
    if char ~= bodyOwner or os.clock() - bodyTime > 1 then
        bodyOwner, bodyTime = char, os.clock()
        table.clear(bodyParts)
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then bodyParts[#bodyParts + 1] = p end
        end
    end
    for _, p in ipairs(bodyParts) do p.CanCollide = false end
end)

task.spawn(function()
    local failures = 0
    while alive do
        task.wait(CFG.AttackDelay)
        if not CFG.FastAttack and enabled and hitTarget and os.clock() < hitUntil then
            pcall(function()
                equip()
                VU:CaptureController()
                VU:Button1Down(Vector2.new(1280, 672))
                VU:Button1Up(Vector2.new(1280, 672))
            end)
            task.wait(0.2)
        end
        if CFG.FastAttack and enabled and hitTarget and hitTarget.Parent and os.clock() < hitUntil then
            local ok, err = pcall(function()
                equip()
                attack(hitTarget)
            end)
            if ok then
                failures = 0
            else
                failures = failures + 1
                if failures == 1 then notify("Fast attack error: " .. tostring(err)) end
                if failures >= 20 then CFG.FastAttack = false notify("Fast attack off: " .. tostring(err)) end
                task.wait(0.2)
            end
        end
    end
end)

---------------------------------------------------------------- ANTI LAG
-- While farming: no animations on the character or mobs, no particles, trails, shadows or
-- post effects. Everything changed is remembered and put back when farming stops.
local boost
do
    local Lighting = game:GetService("Lighting")
    local OFF = { ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true,
        Sparkles = true, BloomEffect = true, BlurEffect = true, SunRaysEffect = true,
        DepthOfFieldEffect = true, ColorCorrectionEffect = true }
    local saved = setmetatable({}, { __mode = "k" }) -- object -> what it was
    local hooks, shadows, active = {}, nil, false

    local function stop(track) pcall(track.Stop, track, 0) end

    local function quiet(o)
        if OFF[o.ClassName] then
            if saved[o] == nil and o.Enabled then
                saved[o] = { Enabled = true }
                o.Enabled = false
                if o.ClassName == "ParticleEmitter" then -- scripts can still call Emit()
                    saved[o].Lifetime = o.Lifetime
                    o.Lifetime = NumberRange.new(0)
                end
            end
        elseif o.ClassName == "Animator" then
            local model = o.Parent and o.Parent.Parent
            local enemies = workspace:FindFirstChild("Enemies")
            if model and (model == LP.Character or model.Parent == enemies) and saved[o] == nil then
                saved[o] = {}
                for _, track in ipairs(o:GetPlayingAnimationTracks()) do stop(track) end
                hooks[#hooks + 1] = o.AnimationPlayed:Connect(stop)
            end
        end
    end

    function boost(on)
        if on == active then return end
        active = on
        if on then
            shadows = Lighting.GlobalShadows
            Lighting.GlobalShadows = false
            hooks[#hooks + 1] = workspace.DescendantAdded:Connect(function(o)
                if OFF[o.ClassName] or o.ClassName == "Animator" then pcall(quiet, o) end
            end)
            task.spawn(function() -- in slices, so turning farm on does not freeze the screen
                for _, root in ipairs({ workspace, Lighting }) do
                    for i, o in ipairs(root:GetDescendants()) do
                        if not active then return end
                        pcall(quiet, o)
                        if i % 2000 == 0 then task.wait() end
                    end
                end
            end)
        else
            for _, hook in ipairs(hooks) do hook:Disconnect() end
            table.clear(hooks)
            Lighting.GlobalShadows = shadows
            for o, was in pairs(saved) do
                pcall(function() for key, value in pairs(was) do o[key] = value end end)
            end
            table.clear(saved)
        end
    end
end

---------------------------------------------------------------- CONTROLS
local function setEnabled(on)
    enabled = on
    boost(on)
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

---------------------------------------------------------------- TABS
local pages = { page }
local function openTab(index)
    for i, p in ipairs(pages) do p.Visible = i == index end
    game:GetService("TweenService"):Create(marker, TweenInfo.new(0.15), { Position = O(8, ({ 130, 168, 206, 54, 244, 92 })[index]) }):Play()
end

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

    local statTab = round(make("TextButton", win, O(8, 160), O(120, 32), { Text = "    Stats", AutoButtonColor = false }))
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

    pages[2] = statPage
    statTab.Activated:Connect(function() openTab(2) end)
    mainHit.Activated:Connect(function() openTab(1) end)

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

---------------------------------------------------------------- FRUIT
-- "Cousin"/"Buy" and "StoreFruit" are the calls the redz file makes.
do
    local fruitTab = round(make("TextButton", win, O(8, 198), O(120, 32), { Text = "    Fruit", AutoButtonColor = false }))
    local fruitPage = make("Frame", win, O(140, 42), U(1, -148, 1, -50), { BackgroundTransparency = 1, Visible = false })
    pages[3] = fruitPage
    fruitTab.Activated:Connect(function() openTab(3) end)

    local roll = round(make("TextButton", fruitPage, O(0, 0), U(1, 0, 0, 36),
        { Text = "Random Fruit", Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center }))
    -- box name measured with lttb_remote_log (Sea 1, buying by hand at Zioles)
    -- only the Beli box; the Candy Corn event box (Halloween26Gacha) is left out on purpose
    local BOXES = { "ZiolesGacha" }
    local function show(v, depth)
        if type(v) ~= "table" then return tostring(v) end
        if depth > 2 then return "{...}" end
        local parts = {}
        for k, x in pairs(v) do parts[#parts + 1] = tostring(k) .. "=" .. show(x, depth + 1) end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    -- BEGIN gacha
    -- Flies to the "Blox Fruit Gacha" NPC like the reference script, then buys through GachaClient.
    local RETRY = 60 -- seconds before asking again when the server gives no end time
    local nextAt, rolling = 0, false
    local price_, readyAt = nil, 0 -- last price and cooldown end the server told us
    local SAVE = "lttb_gacha_" .. LP.UserId .. ".json" -- kept between runs, as the reference script does
    local Http = game:GetService("HttpService")
    pcall(function()
        local data = Http:JSONDecode(readfile(SAVE))
        price_, readyAt = tonumber(data.price), tonumber(data.readyAt) or 0
    end)

    -- "ready", "far" (must stand at the NPC) or "wait" with a message and seconds
    local function check(client, box)
        local ok, info = pcall(client.CheckGachaAsync, box, "Blox Fruit Gacha")
        if not ok or type(info) ~= "table" then return "far", "Không kiểm tra được: " .. tostring(info), 600 end -- try once at the NPC
        print("[LTTB] gacha", box, show(info, 0))
        if tostring(info.ErrorMessage):find("next to the gacha") then return "far", info.ErrorMessage, RETRY end
        local price, cooldown = info.Price or {}, info.Cooldown or {}
        price_ = tonumber(price.Value) or price_
        readyAt = not cooldown.RequirementMet and tonumber(cooldown.TimeEnds) or 0
        pcall(function() writefile(SAVE, Http:JSONEncode({ price = price_, readyAt = readyAt })) end)
        if not cooldown.RequirementMet then
            if type(cooldown.TimeEnds) ~= "number" then return "wait", "Đang hồi (không có giờ kết thúc)", RETRY end
            local left = math.floor(cooldown.TimeEnds - workspace:GetServerTimeNow())
            if left <= 0 then return "wait", "Server báo đang hồi dù đã qua giờ kết thúc", 10 end
            local text = string.format("Đang hồi, còn %d giờ %d phút %d giây", left // 3600, left % 3600 // 60, left % 60)
            return "wait", text, math.max(left, 10)
        end
        if not price.RequirementMet then
            return "wait", "Không đủ tiền: cần " .. tostring(price.Value) .. ", đang có " .. tostring(price.Current), RETRY
        end
        return "ready"
    end

    local function npcPosition()
        local cf
        for _, folder in ipairs({ workspace:FindFirstChild("NPCs") or false, RS:FindFirstChild("NPCs") or false, workspace }) do
            local npc = folder and (folder:FindFirstChild("Blox Fruit Gacha") or folder:FindFirstChild("Blox Fruit Gacha "))
            if npc and npc:IsA("Model") then cf = npc:GetPivot() break end
        end
        if not cf then -- not loaded: ask the game's NPCManager, as the reference script does
            local ok, err = pcall(function()
                local found = require(RS.NPCManager).getNPCsByName("Blox Fruit Gacha")
                local state = found and found[1] and found[1]._modelState
                local model = state and state._instance
                local root = model and model:FindFirstChild("HumanoidRootPart")
                if root then cf = root.CFrame
                elseif model and model:IsA("Model") then cf = model:GetPivot()
                elseif state then cf = state._cframe end
            end)
            if not ok then warn("[LTTB] NPCManager: " .. tostring(err)) end
        end
        return cf and (cf * CFrame.new(0, 0, 5)).Position
    end

    local function flyTo(pos, wanted)
        local limit = os.clock() + 180
        while alive and wanted() and os.clock() < limit do
            local hum, root = parts(LP.Character)
            if not hum then return false end
            if (root.Position - pos).Magnitude <= 8 then return true end
            if not useGate(root.Position, pos) then goal, face = pos, root.CFrame.LookVector end
            task.wait(0.1)
        end
        return false
    end

    -- returns true when bought; otherwise false, a message and seconds to wait
    local function buy(client, box, wanted)
        local state, message, wait = check(client, box)
        if state == "wait" then return false, message, wait end
        if state == "far" then -- cannot ask from here: go by what the last visit said
            local left = math.floor(readyAt - workspace:GetServerTimeNow())
            if left > 0 then return false, "Đang hồi, còn " .. left .. " giây", left end
            if price_ and LP.Data.Beli.Value < price_ then return false, "Không đủ tiền: cần " .. price_, RETRY end
        end
        local pos = npcPosition()
        if not pos then return false, "Không tìm thấy NPC Blox Fruit Gacha", RETRY end

        trip.on, trip.gacha, trip.walk = true, true, false -- farm and chest pause from here
        while alive and trip.busy do task.wait(0.1) end
        stopFarm()
        local done, result, why, after = pcall(function()
            if not flyTo(pos, wanted) then return false, "Chưa bay tới được NPC", RETRY end
            local now, text, secs = check(client, box)
            if now ~= "ready" then return false, text, secs end
            local sent, bought, detail = pcall(client.PurchaseGachaAsync, box)
            if not sent then return false, "Lỗi mua: " .. tostring(bought), RETRY end
            if not bought then
                local reason = type(detail) == "table" and detail.ErrorMessage or show(detail, 1)
                return false, "Server từ chối: " .. tostring(reason), RETRY
            end
            local _, _, cooldown = check(client, box) -- read the new cooldown while still at the NPC
            return true, nil, cooldown
        end)
        goal = nil
        trip.on, trip.gacha = false, false
        if not done then return false, "Lỗi random: " .. tostring(result), RETRY end
        return result, why, after
    end

    -- true when any box sells; otherwise the reason per box and the shortest wait
    local function buyAny(client, wanted)
        local reasons, soonest = {}, nil
        for _, box in ipairs(BOXES) do
            local bought, message, wait = buy(client, box, wanted)
            if bought then return true, nil, wait or RETRY end
            reasons[#reasons + 1] = message
            soonest = math.min(soonest or wait, wait)
        end
        return false, table.concat(reasons, " | "), soonest or RETRY
    end

    local autoRoll = false
    local function doRoll(quiet)
        if rolling then return end
        rolling = true
        local ok, bought, message, wait = pcall(function()
            -- an automatic flight stops when the switch is turned off
            return buyAny(require(RS.Controllers.GachaClient), function() return not quiet or autoRoll end)
        end)
        if not ok then
            nextAt = os.time() + RETRY
            popup("Random fruit lỗi: " .. tostring(bought))
        else
            nextAt = os.time() + wait
            if bought then popup("Random fruit thành công") elseif not quiet then popup(message) end
        end
        rolling = false
    end
    -- END gacha
    roll.Activated:Connect(function() doRoll(false) end)

    local autoRow = round(make("Frame", fruitPage, O(0, 44), U(1, 0, 0, 36)))
    make("TextLabel", autoRow, O(12, 0), U(1, -70, 1, 0), { Text = "Auto Random Fruit", BackgroundTransparency = 1 })
    local autoSwitch = round(make("TextButton", autoRow, U(1, -52, 0.5, -10), O(40, 20),
        { Text = "", BackgroundColor3 = Color3.fromRGB(90, 90, 95), AutoButtonColor = false }), 10)
    local autoDot = round(make("Frame", autoSwitch, O(2, 2), O(16, 16), { BackgroundColor3 = Color3.new(1, 1, 1) }), 8)
    autoSwitch.Activated:Connect(function()
        autoRoll = not autoRoll
        autoSwitch.BackgroundColor3 = autoRoll and ACCENT or Color3.fromRGB(90, 90, 95)
        autoDot.Position = autoRoll and O(22, 2) or O(2, 2)
        if autoRoll then nextAt = 0 end
    end)
    task.spawn(function()
        while alive do
            task.wait(1)
            if autoRoll and os.time() >= nextAt then doRoll(true) end
        end
    end)

    local row = round(make("Frame", fruitPage, O(0, 88), U(1, 0, 0, 36)))
    make("TextLabel", row, O(12, 0), U(1, -70, 1, 0), { Text = "Auto Store Fruit", BackgroundTransparency = 1 })
    local switch = round(make("TextButton", row, U(1, -52, 0.5, -10), O(40, 20),
        { BackgroundColor3 = Color3.fromRGB(90, 90, 95), AutoButtonColor = false }), 10)
    local dot = round(make("Frame", switch, O(2, 2), O(16, 16), { BackgroundColor3 = Color3.new(1, 1, 1) }), 8)
    local storing = false
    local tried = setmetatable({}, { __mode = "k" }) -- one attempt per fruit, no spamming
    switch.Activated:Connect(function()
        storing = not storing
        if storing then table.clear(tried) end
        switch.BackgroundColor3 = storing and ACCENT or Color3.fromRGB(90, 90, 95)
        dot.Position = storing and O(22, 2) or O(2, 2)
    end)

    local function fruitsIn(container, list)
        for _, tool in ipairs(container and container:GetChildren() or {}) do
            if tool:IsA("Tool") and tool.Name:find("Fruit") and not tried[tool] then list[#list + 1] = tool end
        end
    end

    task.spawn(function()
        while alive do
            task.wait(1)
            local held = {}
            if storing and commF then
                fruitsIn(LP:FindFirstChild("Backpack"), held)
                fruitsIn(LP.Character, held)
            end
            if #held > 0 then
                -- every fruit is offered to the server, which refuses what it cannot take. No inventory
                -- check here: a skinned fruit may share its id with the plain one and be skipped wrongly.
                for _, tool in ipairs(held) do
                    local id = tool:GetAttribute("OriginalName")
                    if not id then
                        local base = tool.Name:gsub(" Fruit$", "")
                        id = base .. "-" .. base
                    end
                    tried[tool] = true
                    local sent, reply = invoke("StoreFruit", id, tool)
                    task.wait(0.5)
                    if sent and not tool.Parent then
                        notify("Stored: " .. tool.Name)
                    else
                        notify("Not stored: " .. tool.Name .. " [" .. id .. "] " .. tostring(reply))
                    end
                end
            end
        end
    end)
end

---------------------------------------------------------------- DISCORD
do
    local LINK = "https://discord.gg/AdubmQpK3"
    local discordTab = round(make("TextButton", win, O(8, 46), O(120, 32), { Text = "    Discord", AutoButtonColor = false }))
    local discordPage = make("Frame", win, O(140, 42), U(1, -148, 1, -50), { BackgroundTransparency = 1, Visible = false })
    pages[4] = discordPage
    discordTab.Activated:Connect(function() openTab(4) end)

    -- invite card: banner, round icon over its edge, name, link, join button
    local invite = round(make("Frame", discordPage, O(0, 0), U(1, 0, 0, 150)), 9)
    round(make("Frame", invite, O(0, 0), U(1, 0, 0, 46), { BackgroundColor3 = Color3.fromRGB(88, 101, 242) }), 9)
    round(make("TextLabel", invite, O(10, 26), O(40, 40), { Text = "LT", Font = Enum.Font.GothamBold, TextSize = 16,
        BackgroundColor3 = BG, TextXAlignment = Enum.TextXAlignment.Center }), 20)
    make("TextLabel", invite, O(10, 70), U(1, -20, 0, 18), { Text = "LTTB HUB", Font = Enum.Font.GothamBold,
        TextSize = 15, BackgroundTransparency = 1 })
    make("TextLabel", invite, O(10, 90), U(1, -20, 0, 14), { Text = LINK, TextSize = 11,
        TextColor3 = ACCENT, BackgroundTransparency = 1 })
    local join = round(make("TextButton", invite, O(10, 112), U(1, -20, 0, 30), { Text = "Tham gia",
        Font = Enum.Font.GothamBold, BackgroundColor3 = Color3.fromRGB(67, 181, 129),
        TextXAlignment = Enum.TextXAlignment.Center }))
    join.Activated:Connect(function()
        local copy = setclipboard or toclipboard
        if copy and pcall(copy, LINK) then
            popup("Đã sao chép link Discord, dán vào trình duyệt để tham gia")
        else
            popup("Không sao chép được, hãy gõ: " .. LINK)
        end
    end)
end

---------------------------------------------------------------- CHEST
-- Same controls and rules as the reference script's chest block. "_ChestTagged", "IsDisabled" and
-- "__ServerBrowser" are the names that script uses: not verified on this build.
do
    local chestTab = round(make("TextButton", win, O(8, 236), O(120, 32), { Text = "    Chest", AutoButtonColor = false }))
    local chestPage = make("Frame", win, O(140, 42), U(1, -148, 1, -50), { BackgroundTransparency = 1, Visible = false })
    pages[5] = chestPage
    chestTab.Activated:Connect(function() openTab(5) end)

    local OFF_COLOR, GREY = Color3.fromRGB(90, 90, 95), Color3.fromRGB(160, 160, 165)
    local collecting, autoHop, maxChests = false, false, 45
    local collected, target, since, reached = 0, nil, 0, false
    local hold -- where to hover while no chest is up
    local counter, waiting
    -- the limit only matters with Auto Hop on: without it the count has no end
    local seen = "" -- what the last scan found, shown while waiting
    local function showCount()
        counter.Text = "Đã nhặt: " .. collected .. (autoHop and "/" .. maxChests or "")
            .. (waiting and " (đang chờ rương" .. seen .. ")" or "")
    end
    local skipped = setmetatable({}, { __mode = "k" }) -- chest that did not open within 5 s -> never tried again (reference rule)
    local visited = {}

    local function card(y, title, note)
        local row = round(make("Frame", chestPage, O(0, y), U(1, 0, 0, 54)))
        make("TextLabel", row, O(12, 6), U(1, -70, 0, 18), { Text = title, BackgroundTransparency = 1 })
        if note then
            make("TextLabel", row, O(12, 24), U(1, -70, 0, 28), { Text = note, TextColor3 = GREY, TextSize = 10,
                TextWrapped = true, BackgroundTransparency = 1 })
        end
        return row
    end

    local function switchOn(row, changed)
        local switch = round(make("TextButton", row, U(1, -52, 0.5, -10), O(40, 20),
            { BackgroundColor3 = OFF_COLOR, AutoButtonColor = false }), 10)
        local dot = round(make("Frame", switch, O(2, 2), O(16, 16), { BackgroundColor3 = Color3.new(1, 1, 1) }), 8)
        local on = false
        switch.Activated:Connect(function()
            on = not on
            switch.BackgroundColor3 = on and ACCENT or OFF_COLOR
            dot.Position = on and O(22, 2) or O(2, 2)
            changed(on)
        end)
    end

    local function release()
        target, reached, hold, trip.walk = nil, false, nil, false
        if not (trip.gacha or trip.shop) then goal, trip.on = nil, false end
    end

    switchOn(card(0, "Auto Collect Chest", "Nhặt Rương trong map"), function(on)
        collecting, waiting = on, false
        if on then collected = 0 else release() end
        showCount()
    end)

    -- slider "Chest Limit to Hop", 1 to 72
    local sliderCard = card(60, "Chest Limit to Hop")
    local number = make("TextLabel", sliderCard, U(1, -52, 0, 6), O(40, 18),
        { Text = tostring(maxChests), TextXAlignment = Enum.TextXAlignment.Right, BackgroundTransparency = 1 })
    local track = make("TextButton", sliderCard, O(12, 30), U(1, -24, 0, 18), { BackgroundTransparency = 1, AutoButtonColor = false })
    local rail = round(make("Frame", track, U(0, 0, 0.5, -3), U(1, 0, 0, 6), { BackgroundColor3 = OFF_COLOR }), 3)
    local fill = round(make("Frame", rail, O(0, 0), U((maxChests - 1) / 71, 0, 1, 0), { BackgroundColor3 = ACCENT }), 3)
    local dragging = false
    local function slideTo(x)
        local ratio = math.clamp((x - rail.AbsolutePosition.X) / math.max(rail.AbsoluteSize.X, 1), 0, 1)
        maxChests = 1 + math.floor(ratio * 71 + 0.5)
        fill.Size = U((maxChests - 1) / 71, 0, 1, 0)
        number.Text = tostring(maxChests)
        if counter then showCount() end
    end
    local function isPress(input)
        return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
    end
    track.InputBegan:Connect(function(input)
        if isPress(input) then dragging = true slideTo(input.Position.X) end
    end)
    conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            slideTo(input.Position.X)
        end
    end)
    conns[#conns + 1] = UIS.InputEnded:Connect(function(input)
        if isPress(input) then dragging = false end
    end)

    switchOn(card(120, "Auto Hop Server", "Bật để tự đổi Server khi nhặt đủ số lượng rương"), function(on)
        autoHop = on
        if on then collected = 0 end
        showCount()
    end)

    counter = make("TextLabel", chestPage, O(12, 180), U(1, -24, 0, 20),
        { Text = "Đã nhặt: 0", TextColor3 = GREY, BackgroundTransparency = 1 })

    -- the listed server with the fewest players that still has room
    local function hop()
        local browser = RS:WaitForChild("__ServerBrowser", 10)
        if not browser then popup("Hop: không tìm thấy __ServerBrowser") return end
        local ok, list, own = pcall(browser.InvokeServer, browser, "list")
        if not ok or type(list) ~= "table" then popup("Hop: không lấy được danh sách server") return end
        if own then list[own] = nil end
        list[game.JobId] = nil
        local best, fewest = nil, Players.MaxPlayers
        for id, info in pairs(list) do
            local count = type(info) == "table" and tonumber(info.Count)
            if count and count < fewest and not visited[id] then best, fewest = id, count end
        end
        if not best then popup("Hop: không có server phù hợp") return end
        visited[best] = true
        local sent, err = pcall(browser.InvokeServer, browser, "teleport", best)
        if not sent then popup("Hop lỗi: " .. tostring(err)) end
    end

    local function usable(chest)
        if not chest:IsDescendantOf(workspace) or chest:GetAttribute("IsDisabled") then
            return false
        end
        return not skipped[chest]
    end

    local function nearest(from)
        local best, distance = nil, math.huge
        for _, chest in ipairs(game:GetService("CollectionService"):GetTagged("_ChestTagged")) do
            if usable(chest) then
                local d = (chest:GetPivot().Position - from).Magnitude
                if d < distance then best, distance = chest, d end
            end
        end
        return best
    end

    local function jump(hum)
        local ok = pcall(function()
            local input = game:GetService("VirtualInputManager")
            input:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.05)
            input:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
        if not ok then hum.Jump = true end
        task.wait(0.15)
    end

    local function chestTick()
        if autoHop and collected >= maxChests then
            release()
            hop()
            task.wait(10)
            return
        end
        local hum, root = parts(LP.Character)
        if not hum then trip.walk, hold, goal = false, nil, nil return end
        if not trip.on then
            trip.on = true -- level farm pauses from here
            while alive and trip.busy do task.wait(0.1) end
            if not collecting or trip.gacha or trip.shop then return end
            stopFarm()
            hold = nil
        end
        if hum.Sit then hum.Sit = false end

        if target and not usable(target) then
            if reached and (not target:IsDescendantOf(workspace) or target:GetAttribute("IsDisabled")) then
                collected = collected + 1
                showCount()
            end
            target = nil
        end
        if not target then
            target, since, reached, trip.walk = nearest(root.Position), os.clock(), false, false
            if not target then -- keep this exact position and look again next tick
                hold = hold or root.Position
                goal, face = hold, root.CFrame.LookVector
                waiting = true
                local all, off = game:GetService("CollectionService"):GetTagged("_ChestTagged"), 0
                for _, chest in ipairs(all) do
                    if chest:GetAttribute("IsDisabled") then off = off + 1 end
                end
                seen = ", thấy " .. #all .. ", đã mở " .. off
                showCount()
                return
            end
            waiting = false
            showCount()
        end
        hold = nil

        local pos = target:GetPivot().Position
        local distance = (root.Position - pos).Magnitude
        -- reference rule: within 15 studs counts as reached, give up after 5 s there
        reached = distance < 15
        if not reached then since = os.clock() end
        if os.clock() - since > 5 then
            skipped[target] = true
            target, reached, trip.walk = nil, false, false
        elseif distance <= 4 or (trip.walk and reached) then
            -- on the chest: stop flying so that the jump works
            trip.walk, goal = true, nil
            jump(hum)
        else
            trip.walk = false
            if not useGate(root.Position, pos) then goal, face = pos, root.CFrame.LookVector end
        end
    end

    task.spawn(function()
        local lastError
        while alive do
            task.wait(0.1)
            if collecting and not (trip.gacha or trip.shop) then
                local ok, err = pcall(chestTick)
                if not ok then target = nil end
                if not ok and tostring(err) ~= lastError then
                    lastError = tostring(err)
                    notify("Chest error: " .. lastError)
                end
            end
        end
    end)
end

---------------------------------------------------------------- SHOP
-- Items, prices, remote arguments and NPC positions are copied from the reference script's Shop tab:
-- not verified on this build.
do
    local shopTab = round(make("TextButton", win, O(8, 84), O(120, 32), { Text = "    Shop", AutoButtonColor = false }))
    local shopPage = make("ScrollingFrame", win, O(140, 42), U(1, -148, 1, -50), { BackgroundTransparency = 1,
        Visible = false, ScrollBarThickness = 3, CanvasSize = O(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y })
    pages[6] = shopPage
    shopTab.Activated:Connect(function() openTab(6) end)
    local layout = Instance.new("UIListLayout")
    layout.Padding, layout.SortOrder = UDim.new(0, 4), Enum.SortOrder.LayoutOrder
    layout.Parent = shopPage

    local sea = ({ [2753915549] = 1, [85211729168715] = 1, [4442272183] = 2, [79091703265657] = 2,
        [7449423635] = 3, [100117331123089] = 3 })[game.PlaceId]

    local order = 0
    local function add(class, height, props)
        order = order + 1
        local o = round(make(class, shopPage, O(0, 0), U(1, -6, 0, height), props))
        o.LayoutOrder = order
        return o
    end
    local function section(text)
        add("TextLabel", 22, { Text = "  " .. text, BackgroundTransparency = 1, TextColor3 = ACCENT })
    end
    local function button(text, run)
        local b = add("TextButton", 30, { Text = "   " .. text })
        b.Activated:Connect(function()
            task.spawn(function()
                if not commF then popup("Shop: chưa sẵn sàng") return end
                run()
            end)
        end)
        return b
    end
    local function toggleRow(title, note, changed)
        local row = add("Frame", 46)
        make("TextLabel", row, O(10, 5), U(1, -66, 0, 18), { Text = title, BackgroundTransparency = 1 })
        make("TextLabel", row, O(10, 24), U(1, -66, 0, 16), { Text = note, BackgroundTransparency = 1,
            TextColor3 = Color3.fromRGB(160, 160, 165), TextSize = 10 })
        local switch = round(make("TextButton", row, U(1, -50, 0.5, -10), O(40, 20), { AutoButtonColor = false }), 10)
        local dot = round(make("Frame", switch, O(2, 2), O(16, 16), { BackgroundColor3 = Color3.new(1, 1, 1) }), 8)
        local on = false
        local function set(value)
            on = value
            switch.BackgroundColor3 = on and ACCENT or Color3.fromRGB(90, 90, 95)
            dot.Position = on and O(22, 2) or O(2, 2)
            if changed then changed(on) end
        end
        switch.BackgroundColor3 = Color3.fromRGB(90, 90, 95)
        switch.Activated:Connect(function() set(not on) end)
        return set
    end

    -- fighting styles: where the teacher stands in each sea, and what buys it
    local V = Vector3.new
    local temple = V(-4975.764, 314.554, -3215.620) -- shared Sea 3 position
    local STYLES = {
        ["Black Leg"] = { cmd = "BuyBlackLeg", at = { V(-990.923, 13.792, 3988.411), V(-4752.432, 33.930, -4848.039), temple } },
        ["Electro"] = { cmd = "BuyElectro", at = { V(-4631.24, 13.46, -355.36), V(-4866.150, 33.930, -4767.103), temple } },
        ["Fishman Karate"] = { cmd = "BuyFishmanKarate", at = { V(61701.54, 52.18, 896.02), V(-4957.670, 35.950, -4665.600), temple } },
        ["Dragon Claw"] = { claw = true, at = { [2] = V(699.029, 185.661, 654.895), [3] = temple } },
    }
    local names = {}
    for name in pairs(STYLES) do names[#names + 1] = name end
    table.sort(names)

    local selected = names[1]
    local buying -- true while Auto Buy is flying to a teacher
    local setStyle

    -- BEGIN electro quest (ported from the reference script; Sea 1 only)
    -- quest.done / tries / buys restart each time the switch is turned on
    local quest = { done = false, hunting = false, split = false, emptySince = nil, tries = 0, buys = 0,
        charged = {}, orbs = {}, current = nil }
    local TEACHER = V(-4631.24, 13.46, -355.36)

    local function clearTargets()
        table.clear(quest.charged)
        table.clear(quest.orbs)
        quest.current, quest.split, quest.emptySince = nil, false, nil
    end

    -- the server says which parts to hit
    local function questEvent(moment, action, part, list)
        if moment ~= "Electric Fighting Teacher" then return end
        if action == "Charge" then
            if typeof(part) == "Instance" and part:IsA("BasePart") then quest.charged[part] = true end
        elseif action == "Split" then
            if part == quest.current and type(list) == "table" then
                quest.split = true
                for _, orb in ipairs(list) do
                    if typeof(orb) == "Instance" and orb:IsA("BasePart") and not table.find(quest.orbs, orb) then
                        quest.orbs[#quest.orbs + 1] = orb
                    end
                end
            end
        elseif action == "Pop" then
            local i = table.find(quest.orbs, part)
            if i then table.remove(quest.orbs, i) end
        elseif action == "Discharge" or action == "Break" then
            if part then quest.charged[part] = nil end
            if quest.current == part and #quest.orbs == 0 then quest.current = nil end
        elseif action == "Clear" then
            clearTargets()
        end
    end
    task.spawn(function()
        local remotes = RS:WaitForChild("Remotes", 30)
        local event = remotes and remotes:WaitForChild("BonusMomentsRemoteEvent", 30)
        if event and alive then
            conns[#conns + 1] = event.OnClientEvent:Connect(questEvent)
        else
            notify("Electro quest: BonusMomentsRemoteEvent not found")
        end
    end)

    local function fly(pos, root)
        if not useGate(root.Position, pos) and buying then goal, face = pos, root.CFrame.LookVector end
    end

    local function hitQuestPart(part, hum, root)
        local spot = (part.CFrame * CFrame.new(0, 0, 6)).Position
        fly(spot, root)
        if not buying or (root.Position - part.Position).Magnitude > 12 then return end
        local char = LP.Character
        local tool = char:FindFirstChildOfClass("Tool")
        if not (tool and tool.ToolTip == "Melee") then
            for _, item in ipairs(LP.Backpack:GetChildren()) do
                if item:IsA("Tool") and item.ToolTip == "Melee" then hum:EquipTool(item) break end
            end
            return
        end
        local c = getCombat()
        c.registerAttack:FireServer(0.1)
        c.registerHit:FireServer(part)
        task.wait(0.2)
    end

    local function nextTarget()
        while quest.orbs[1] and not quest.orbs[1].Parent do table.remove(quest.orbs, 1) end
        if quest.orbs[1] then return quest.orbs[1] end
        local now = quest.current
        if now and now.Parent and quest.charged[now] then return now end
        quest.current = nil
        for part in pairs(quest.charged) do
            if part.Parent and part.Transparency < 1
                and game:GetService("CollectionService"):HasTag(part, "M1HitRegistry") then
                quest.current = part
                return part
            end
            quest.charged[part] = nil
        end
    end

    -- true while the quest still needs the character; false = go and buy
    local function questStep(hum, root)
        local target = quest.hunting and nextTarget()
        if target then
            quest.emptySince = nil
            log("Electro: đang đánh", target.Name)
            hitQuestPart(target, hum, root)
            return true
        end
        -- after a split, 4 s with nothing left means the bolt is ready (as in the reference)
        if quest.hunting and quest.split then
            quest.emptySince = quest.emptySince or os.clock()
            if os.clock() - quest.emptySince < 4 then return true end
        end

        if (root.Position - TEACHER).Magnitude > 10 then
            -- while waiting for parts, stay where we are unless the server says it is time to return
            if quest.hunting then
                local ok, state = invoke("ElectroQuestState")
                if ok and state == 1 and not quest.split then
                    log("Electro: chờ server báo mục tiêu")
                    task.wait(1)
                    return true
                end
            end
            fly(TEACHER, root)
            return true
        end

        local ok, state = invoke("ElectroQuestState")
        if not ok then task.wait(2) return true end
        if state == 3 or state == 4 or (quest.split and state == 1) then
            local sent, result = invoke("DeliverLightningBolt")
            if sent and result == 1 then
                quest.done = true
                -- claim the hidden quest reward from the teacher
                pcall(function()
                    RS.Modules.Net["RF/BonusMomentsGuide"]:InvokeServer("InteractQuestGiver", "SkyElectroTeacher")
                end)
                popup("Electro: đã giao tia sét, chuyển sang mua")
                return false
            end
            log("Electro: giao chưa được, trả về", result)
            clearTargets()
            quest.hunting = false
            task.wait(2)
            return true
        elseif state == 1 then
            quest.hunting = true
            log("Electro: chờ server báo mục tiêu")
            task.wait(1)
            return true
        elseif (state == 0 or state == 5) and quest.tries < 3 then
            quest.tries = quest.tries + 1
            invoke("AcceptElectroQuest")
            task.wait(2)
            return true
        end
        -- any other answer: nothing this script knows how to do
        quest.done = true
        popup("Electro: không nhận được quest (trạng thái " .. tostring(state) .. "), thử mua luôn")
        return false
    end
    -- END electro quest

    -- Sea 1 hidden quests that unlock a style (paths as in the reference script)
    quest.paths = {
        ["Electro"] = "Sea1/Sky/Electric Fighting Teacher",
        ["Fishman Karate"] = "Sea1/Underwater City/Fishman Karate",
    }
    -- true = done, false = server lists it as not done, nil = could not tell
    function quest.status(name)
        local ok, response = pcall(function()
            local remote = RS.Modules.Net:WaitForChild("RF/RequestBonusMomentReplication", 5)
            return remote:InvokeServer({ Type = "GetMomentProgress" })
        end)
        if not (ok and type(response) == "table" and type(response.Data) == "table") then
            log("Quest ẩn: không đọc được tiến độ", ok and "" or response)
            return nil
        end
        local entry = response.Data[quest.paths[name]]
        log("Quest ẩn", name, "=", type(entry) == "table" and entry.Completed or entry)
        if entry == nil then return nil end
        return entry == true or (type(entry) == "table" and entry.Completed == true)
    end

    -- BEGIN fishman karate quest (ported from the reference script; Sea 1 only)
    -- push Pillar3 and Pillar4 back into place by walking into them, then claim from the teacher
    quest.pillars = {
        { "Pillar3", V(61661.203, 53.553, 1000.824) },
        { "Pillar4", V(61697.863, 53.556, 1007.930) },
    }
    local function flat(v) return Vector3.new(v.X, 0, v.Z) end
    local function fishActive() return alive and buying and selected == "Fishman Karate" and not trip.gacha end

    -- true when the pillar is within 2 studs of its place
    local function pushPillar(pillar, target)
        local dir = Vector3.zero
        local Run = game:GetService("RunService")
        -- runs after the player controls, which would otherwise reset the walk every frame
        Run:BindToRenderStep("LTTB_Push", Enum.RenderPriority.Character.Value + 1, function()
            local hum = parts(LP.Character)
            if hum then hum:Move(dir, false) end
        end)
        local ok, result = pcall(function()
            local deadline = os.clock() + 30
            while fishActive() and os.clock() < deadline do
                local hum, root = parts(LP.Character)
                if not (hum and pillar.Parent) then return false end
                local left = flat(target - pillar.Position)
                if left.Magnitude <= 2 then return true end
                local behind = pillar.Position - left.Unit * 4.5
                local toBehind = flat(behind - root.Position)
                if toBehind.Magnitude > 3 then
                    dir = toBehind.Unit
                else
                    local look = flat(pillar.Position - root.Position)
                    if look.Magnitude > 0.1 then root.CFrame = CFrame.lookAt(root.Position, root.Position + look) end
                    dir = left.Unit
                end
                log("Fishman: đẩy", pillar.Parent.Name, "còn", math.floor(left.Magnitude), "studs")
                Run.Heartbeat:Wait()
            end
            return false
        end)
        Run:UnbindFromRenderStep("LTTB_Push")
        local hum = parts(LP.Character)
        if hum then hum:Move(Vector3.zero, false) end
        if not ok then error(result, 0) end
        return result
    end

    local function fishCompleted()
        local ok, moment = pcall(function()
            return require(RS.Controllers.BonusMomentsController).GetLoadedMoments()["Fishman Karate"]
        end)
        if not ok then log("Fishman: lỗi BonusMomentsController", moment) return false end
        return moment ~= nil and moment.Completed and true or false
    end

    -- true while the quest still needs the character; false = go and buy
    local function fishStep(root)
        if not quest.serverChecked then
            quest.serverChecked = true
            quest.solved = quest.status("Fishman Karate") == true
            return true
        end

        if quest.solved or fishCompleted() then
            quest.solved, trip.walk = true, false
            local teacher = V(61713, 52.47, 880.85)
            if (root.Position - teacher).Magnitude > 40 then fly(teacher, root) return true end
            local ok, err = pcall(function()
                RS.Modules.Net["RF/BonusMomentsGuide"]:InvokeServer("InteractQuestGiver", "FishmanKarateTeacher")
            end)
            if not ok then log("Fishman: nhận thưởng lỗi", err) end
            quest.done = true
            return false
        end

        local map = workspace:FindFirstChild("Map")
        local area = map and map:FindFirstChild("Fishmen")
        area = area and area:FindFirstChild("FishmanKarate")

        if not quest.arrived then
            local start = V(61709.13, 52.18, 1067.96)
            trip.walk = false
            if (root.Position - start).Magnitude > 10 then fly(start, root) return true end
            quest.arrived, quest.since = true, os.clock()
            goal = nil
            return true
        end

        -- from here the character walks: collisions on, mover off
        goal, trip.walk = nil, true
        for _, p in ipairs(LP.Character:GetChildren()) do
            if p:IsA("BasePart") then p.CanCollide = true end
        end

        local waiting
        for _, info in ipairs(quest.pillars) do
            local model = area and area:FindFirstChild(info[1])
            local pillar = model and model:FindFirstChild("Root")
            if not pillar then
                waiting = "chờ " .. info[1]
                break
            end
            if flat(info[2] - pillar.Position).Magnitude > 2 then
                local near = flat(pillar.Position - root.Position).Magnitude <= 15
                if not near then
                    trip.walk = false
                    local left = flat(info[2] - pillar.Position).Unit
                    fly(pillar.Position - left * 6, root)
                    return true
                end
                task.wait(0.3) -- let the flight pose be released before walking
                if pushPillar(pillar, info[2]) then
                    quest.since = os.clock()
                    return true
                end
                if not fishActive() then return true end
                waiting = "chưa đẩy được " .. info[1]
                break
            end
        end

        -- both in place (or something is missing): give the server 15 s, three times at most
        log("Fishman:", waiting or "chờ server xác nhận quest")
        task.wait(1)
        if os.clock() - quest.since < 15 then return true end
        if quest.status("Fishman Karate") == true then quest.solved = true return true end
        quest.tries, quest.arrived = quest.tries + 1, false
        if quest.tries < 3 then return true end
        popup("Fishman Karate: chưa làm được quest ẩn (" .. (waiting or "server chưa xác nhận") .. ")")
        setStyle(false)
        return true
    end
    -- END fishman karate quest

    local function owns(name)
        local char = LP.Character
        return (char and char:FindFirstChild(name)) or LP.Backpack:FindFirstChild(name)
    end

    local function release()
        buying, trip.shop = false, false
        trip.walk = false
        if not trip.gacha then goal, trip.on = nil, false end
    end

    section("Melee")
    local head = add("TextButton", 30, { Text = "   Chọn Fighting Style: " .. selected })
    local options = {}
    local function showOptions(open)
        for _, option in ipairs(options) do option.Visible = open end
    end
    head.Activated:Connect(function() showOptions(not options[1].Visible) end)
    for _, name in ipairs(names) do
        local option = add("TextButton", 26, { Text = "        " .. name, Visible = false, TextSize = 12 })
        options[#options + 1] = option
        option.Activated:Connect(function()
            -- another choice stops the current purchase, as in the reference
            if name ~= selected and buying then setStyle(false) end
            selected = name
            head.Text = "   Chọn Fighting Style: " .. name
            showOptions(false)
        end)
    end
    setStyle = toggleRow("Auto Buy Fighting Style", "Electro, Fishman: làm quest ẩn rồi mua", function(on)
        if not on then
            if buying then release() end
            return
        end
        if not (sea and STYLES[selected].at[sea]) then
            popup(selected .. " không bán ở Sea này")
            setStyle(false)
            return
        end
        quest.done, quest.hunting, quest.tries, quest.buys = false, false, 0, 0
        quest.checked, quest.unlocked = false, nil
        quest.serverChecked, quest.solved, quest.arrived = false, false, false
        clearTargets()
        buying = true
        popup("Đang mua " .. selected .. ". Vui lòng chờ")
    end)

    section("Sword")
    local function item(label, ...)
        local args = table.pack(...)
        button(label, function() invoke(table.unpack(args, 1, args.n)) end)
    end
    item("Cutlass [ 1,000 Beli ]", "BuyItem", "Cutlass")
    item("Katana [ 1,000 Beli ]", "BuyItem", "Katana")
    item("Iron Mace [ 25,000 Beli ]", "BuyItem", "Iron Mace")
    item("Dual Katana [ 12,000 Beli ]", "BuyItem", "Duel Katana")
    item("Triple Katana [ 60,000 Beli ]", "BuyItem", "Triple Katana")
    item("Pipe [ 100,000 Beli ]", "BuyItem", "Pipe")
    item("Dual-Headed Blade [ 400,000 Beli ]", "BuyItem", "Dual-Headed Blade")
    item("Bisento [ 1,200,000 Beli ]", "BuyItem", "Bisento")
    item("Soul Cane [ 750,000 Beli ]", "BuyItem", "Soul Cane")
    item("Pole v.2 [ 5,000 Fragments ]", "ThunderGodTalk")

    section("Gun")
    item("Slingshot [ 5,000 Beli ]", "BuyItem", "Slingshot")
    item("Musket [ 8,000 Beli ]", "BuyItem", "Musket")
    item("Flintlock [ 10,500 Beli ]", "BuyItem", "Flintlock")
    item("Refined Slingshot [ 30,000 Beli ]", "BuyItem", "Refined Flintlock")
    item("Dual Flintlock [ 65,000 Beli ]", "BuyItem", "Dual Flintlock")
    item("Cannon [ 100,000 Beli ]", "BuyItem", "Cannon")
    button("Kabucha [ 1,500 Fragments ]", function()
        invoke("BlackbeardReward", "Slingshot", "1")
        invoke("BlackbeardReward", "Slingshot", "2")
    end)
    button("Bizarre Rifle [ 250 Ectoplasm ]", function()
        invoke("Ectoplasm", "Buy", 1)
        invoke("Ectoplasm", "Buy", 1)
    end)

    local function buyStyle(name)
        local style = STYLES[name]
        if style.claw then
            invoke("BlackbeardReward", "DragonClaw", "1")
            task.wait(0.5)
            invoke("BlackbeardReward", "DragonClaw", "2")
        else
            local ok, result = invoke(style.cmd)
            return ok and result
        end
    end

    local function shopTick()
        local name = selected
        local hum, root = parts(LP.Character)
        if not hum or not commF then goal = nil return end
        if owns(name) then
            popup("Đã có " .. name)
            setStyle(false)
            return
        end
        -- Sea 2/3: check the Sea 1 hidden quest once, before flying to the teacher
        if quest.paths[name] and sea ~= 1 and not quest.checked then
            local done = quest.status(name)
            if not buying or selected ~= name then return end
            quest.checked, quest.unlocked = true, done
            if done == false then
                popup("Cần về Sea 1 làm nhiệm vụ ẩn để mua " .. name)
                setStyle(false)
                return
            end
        end
        trip.shop = true
        if not trip.on then
            trip.on = true -- level farm and chest pause from here
            while alive and trip.busy do task.wait(0.1) end
            if not buying or trip.gacha then return end
            stopFarm()
        end
        -- stay in walking mode between ticks of the pillar quest
        trip.walk = name == "Fishman Karate" and sea == 1 and quest.arrived == true and not quest.done
        if hum.Sit then hum.Sit = false end

        if name == "Fishman Karate" and sea == 1 and not quest.done then
            if fishStep(root) then return end
            if not buying then return end
        end

        if name == "Electro" and sea == 1 and not quest.done then
            if questStep(hum, root) then return end
            if not buying then return end
        end

        local pos = STYLES[name].at[sea]
        if not useGate(root.Position, pos) then goal, face = pos, root.CFrame.LookVector end
        if not buying then return end
        if (root.Position - pos).Magnitude <= 10 then
            local result = buyStyle(name)
            task.wait(2) -- the reference asks again every 2 s while the switch stays on
            quest.buys = quest.buys + 1
            if buying and quest.buys >= 5 and not owns(name) then
                if quest.paths[name] and sea ~= 1 and not quest.unlocked then
                    popup("Chưa mua được " .. name .. ". Cần về Sea 1 làm nhiệm vụ ẩn (nếu đã làm, kiểm tra Beli)")
                    log("Shop: server trả", result)
                else
                    popup("Chưa mua được " .. name .. " (server trả: " .. tostring(result) .. "). Kiểm tra Beli/yêu cầu")
                end
                setStyle(false)
            end
        end
    end

    task.spawn(function()
        local lastError
        while alive do
            task.wait(0.1)
            if buying and not trip.gacha then
                local ok, err = pcall(shopTick)
                if not ok and tostring(err) ~= lastError then
                    lastError = tostring(err)
                    notify("Shop error: " .. lastError)
                end
            elseif not buying and trip.shop then
                release() -- switched off in the middle of a tick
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
        if enabled and not trip.on then
            trip.busy = true
            local fine, err = pcall(farmTick)
            trip.busy = false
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
