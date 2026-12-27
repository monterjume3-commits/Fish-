-- 2K | ซอยนี้มีผีบุก — Master Hub (Verified Actions)
if getgenv().TwoK then pcall(getgenv().TwoK.Stop) end

local Players = game:GetService("Players")
local LP      = Players.LocalPlayer
local RS      = game:GetService("ReplicatedStorage")
local VUS     = game:GetService("VirtualUser")

local Net = RS:WaitForChild("Net")
local Act = Net:WaitForChild("Act")

local Hub = { Running = true, Flags = {}, Conns = {} }
getgenv().TwoK = Hub

Hub.Flags = {
    -- Auto Up
    AutoUp     = false,
    AutoStar   = false,
    TargetHero = "All",
    UpCount    = 1,
    -- Auto Team
    AutoTeam   = false,
    -- Auto Gacha / Roll
    AutoRoll   = false,
    AutoSkip   = true,
    RollType   = "ticket", -- ticket / gem
    -- Auto Farm & Daily
    AutoDaily  = false,
    AutoQuest  = false,
    AutoAlbum  = false,
    -- Auto Fish
    AutoFish   = false,
    FishZone   = 2,
    CastDelay  = 2.2,
    ReelInterval = 0.18,
    MaxReel    = 14,
    ReelFalse  = false,
    AutoZone   = true,
    FishRest   = 1.0,
}

local calls = {}
local function allow(limit)
    local now = os.clock()
    for i = #calls, 1, -1 do
        if now - calls[i] > 1 then table.remove(calls, i) end
    end
    if #calls >= (limit or 10) then return false end
    calls[#calls + 1] = now
    return true
end

local function act(...)
    while not allow(8) do
        if not Hub.Running then return false end
        task.wait()
    end
    local args = table.pack(...)
    return (pcall(function()
        Act:FireServer(table.unpack(args, 1, args.n))
    end))
end

-- Find profile data in GC
local function findProfile()
    for _, v in pairs(getgc(true)) do
        if type(v) == "table" then
            local lv, star, team = rawget(v, "lv"), rawget(v, "star"), rawget(v, "team")
            if type(lv) == "table" and type(star) == "table" and type(team) == "table"
                and type(rawget(v, "ticket")) == "number" and type(rawget(v, "gem")) == "number" then
                return v
            end
        end
    end
    return nil
end

local cached, cachedAt = nil, 0
local function getProfile()
    if cached and os.clock() - cachedAt < 3 then return cached end
    if not getgc then warn("[2K] ตัวรันไม่รองรับ getgc") return nil end
    cached, cachedAt = findProfile(), os.clock()
    if not cached then warn("[2K] หาข้อมูลผู้เล่นไม่เจอ") end
    return cached
end

local function try(f)
    local ok, err = pcall(f)
    if not ok then warn("[2K] error:", err) end
end

-- ฮีโร่ที่จะอัป: ตัวที่เลือก หรือทุกตัว
local function targets(p)
    local t = Hub.Flags.TargetHero
    local out = {}
    for id in pairs(p.lv) do
        if t == "All" or tostring(id) == t then table.insert(out, id) end
    end
    return out
end

local function heroList()
    local list = { "All" }
    local p = getProfile()
    if p and p.lv then
        for id in pairs(p.lv) do table.insert(list, tostring(id)) end
        table.sort(list)
    end
    return list
end

-- ===== LOADING =====
do
    local gui = Instance.new("ScreenGui")
    gui.Name = "TwoKLoading"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999999
    gui.Parent = LP:WaitForChild("PlayerGui")

    local function box(class, parent, size, pos, color)
        local o = Instance.new(class)
        o.Size, o.Position = size, pos
        o.BackgroundColor3 = color
        o.BorderSizePixel = 0
        Instance.new("UICorner", o)
        o.Parent = parent
        return o
    end

    local frame = box("Frame", gui, UDim2.fromOffset(240, 90), UDim2.new(0.5, -120, 0.5, -45), Color3.fromRGB(19, 22, 30))
    local label = box("TextLabel", frame, UDim2.fromOffset(240, 30), UDim2.fromOffset(0, 14), Color3.fromRGB(19, 22, 30))
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(240, 245, 255)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    local track = box("Frame", frame, UDim2.fromOffset(200, 12), UDim2.fromOffset(20, 56), Color3.fromRGB(45, 54, 72))
    local bar = box("Frame", track, UDim2.fromScale(0, 1), UDim2.new(), Color3.fromRGB(35, 140, 92))

    local start = os.clock()
    repeat
        local t = math.min((os.clock() - start) / 2, 1)
        bar.Size = UDim2.fromScale(t, 1)
        label.Text = "กำลังโหลด... " .. math.floor(t * 100) .. "%"
        task.wait()
    until t >= 1
    gui:Destroy()
end

-- ===== UI (2K Prism) =====
local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI
UI:SetTitle("2K | ซอยนี้มีผีบุก — Master Hub")

function Hub.Stop()
    Hub.Running = false
    for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
    pcall(function() UI:Destroy() end)
end

-- Tabs
local T1 = UI:Tab("HERO")
local S1 = T1:Section("อัปเกรด & จัดทีม")

S1:Dropdown({ Name = "ฮีโร่ที่จะอัป", Options = heroList(), Default = "All", Callback = function(v) Hub.Flags.TargetHero = v end })
S1:Toggle({ Name = "เพิ่มดาวอัตโนมัติ", Default = false, Callback = function(v) Hub.Flags.AutoStar = v end })
S1:Toggle({ Name = "อัปเลเวลฮีโร่อัตโนมัติ", Default = false, Callback = function(v) Hub.Flags.AutoUp = v end })
S1:Dropdown({ Name = "จำนวนครั้งต่อรอบ", Options = { "1", "50" }, Default = "1", Callback = function(v) Hub.Flags.UpCount = tonumber(v) or 1 end })
S1:Toggle({ Name = "จัดทีมอัตโนมัติ (ตัวเลเวลสูงสุด)", Default = false, Callback = function(v) Hub.Flags.AutoTeam = v end })
S1:Button({ Name = "กดอัปเลเวลทันที 1 ครั้ง", Callback = function()
    local p = getProfile()
    if not p then return end
    for _, id in ipairs(targets(p)) do act("up", id, Hub.Flags.UpCount) task.wait(0.1) end
end })

local T2 = UI:Tab("GACHA & DAILY")
local S2 = T2:Section("สุ่ม & เควสประจำวัน")

S2:Dropdown({ Name = "ประเภทสุ่ม", Options = { "ticket", "gem" }, Default = "ticket", Callback = function(v) Hub.Flags.RollType = v end })
S2:Button({ Name = "ทดสอบสุ่ม 1 ครั้ง (ใช้ตั๋ว 1 ใบ)", Callback = function() act("roll", 1, false) end })
S2:Toggle({ Name = "ข้ามคัทซีนอัตโนมัติ", Default = true, Callback = function(v) Hub.Flags.AutoSkip = v end })
S2:Toggle({ Name = "สุ่มกาชาอัตโนมัติ (x10)", Default = false, Callback = function(v) Hub.Flags.AutoRoll = v end })
S2:Toggle({ Name = "รับของรางวัลรายวัน", Default = false, Callback = function(v) Hub.Flags.AutoDaily = v end })
S2:Toggle({ Name = "เคลมเควสอัตโนมัติ", Default = false, Callback = function(v) Hub.Flags.AutoQuest = v end })
S2:Toggle({ Name = "เคลมอัลบั้มอัตโนมัติ", Default = false, Callback = function(v) Hub.Flags.AutoAlbum = v end })

local T3 = UI:Tab("FISH")
local S3 = T3:Section("ระบบตกปลาอัตโนมัติ")

S3:Toggle({ Name = "Auto ตกปลา", Default = false, Callback = function(v) Hub.Flags.AutoFish = v end })
S3:Slider({ Name = "Zone ตกปลา", Min = 1, Max = 8, Step = 1, Default = 2, Callback = function(v) Hub.Flags.FishZone = v; Hub.ZoneDone = false end })
S3:Toggle({ Name = "เปลี่ยนโซนอัตโนมัติ", Default = true, Callback = function(v) Hub.Flags.AutoZone = v; Hub.ZoneDone = false end })
S3:Toggle({ Name = "ส่ง reel(false) หลังดึงครบ", Default = false, Callback = function(v) Hub.Flags.ReelFalse = v end })

-- หารหัสอัลบั้ม (s_...) จากโมดูลของเกม
local albumCache
local function albumKeys()
    if albumCache then return albumCache end
    local found, seen = { s_pE = true }, {}
    local function scan(t, depth)
        if seen[t] or depth > 5 then return end
        seen[t] = true
        for k, v in pairs(t) do
            for _, x in ipairs({ k, v }) do
                if type(x) == "string" and x:match("^s_%w+$") then found[x] = true end
                if type(x) == "table" then scan(x, depth + 1) end
            end
        end
    end
    for _, name in ipairs({ "Meta", "Config" }) do
        local ok, m = pcall(function() return require(RS.Shared[name]) end)
        if ok and type(m) == "table" then scan(m, 1) end
    end
    albumCache = {}
    for k in pairs(found) do table.insert(albumCache, k) end
    print("[2K] รหัสอัลบั้มที่เจอ:", table.concat(albumCache, ", "))
    return albumCache
end

-- กดแท็บ "สุ่ม" ด้านล่างเพื่อเข้าหน้าตู้กาชา
local function openGacha()
    if not firesignal then warn("[2K] ตัวรันไม่รองรับ firesignal") return end
    for _, o in ipairs(LP.PlayerGui:GetDescendants()) do
        if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text == "สุ่ม" then
            local node = o
            for _ = 1, 3 do
                if not node then break end
                local b = node:IsA("TextButton") and node or node:FindFirstChildOfClass("TextButton")
                if b then
                    firesignal(b.Activated)
                    firesignal(b.MouseButton1Click)
                    return
                end
                node = node.Parent
            end
        end
    end
    warn("[2K] หาปุ่มแท็บสุ่มไม่เจอ")
end

-- ตอนนี้อยู่หน้าตู้หมุนไข่หรือยัง
local function onGachaPage()
    for _, o in ipairs(LP.PlayerGui:GetDescendants()) do
        if o:IsA("TextLabel") and o.Text:find("ตู้หมุนไข่") then
            local n = o
            while n and n:IsA("GuiObject") and n.Visible do n = n.Parent end
            if n and not n:IsA("GuiObject") then return true end
        end
    end
    return false
end

-- ===== LOOPS =====

-- 1. Auto Up & Team
table.insert(Hub.Conns, task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoUp then
            try(function()
                local p = getProfile()
                if p and p.lv then
                    for _, id in ipairs(targets(p)) do
                        if not Hub.Running or not Hub.Flags.AutoUp then break end
                        act("up", id, Hub.Flags.UpCount)
                        task.wait(0.2)
                    end
                end
            end)
        end
        if Hub.Flags.AutoStar then
            try(function()
                local p = getProfile()
                if p then
                    for _, id in ipairs(targets(p)) do
                        if not Hub.Running or not Hub.Flags.AutoStar then break end
                        act("star", id)
                        task.wait(0.3)
                    end
                end
            end)
        end
        if Hub.Flags.AutoTeam then
            try(function()
                local p = getProfile()
                if p and p.lv then
                    local best = {}
                    for id, lv in pairs(p.lv) do table.insert(best, {id = id, lv = lv}) end
                    table.sort(best, function(a, b) return a.lv > b.lv end)
                    local list = {}
                    for i = 1, math.min(4, #best) do table.insert(list, best[i].id) end
                    if #list > 0 then act("team", list) end
                end
            end)
        end
        task.wait(3)
    end
end))

-- 2. Auto Roll & Daily/Quest/Album
table.insert(Hub.Conns, task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoRoll then
            -- ไม่เช็กยอดเอง ให้เซิร์ฟเวอร์เป็นคนตรวจ
            local useGem = Hub.Flags.RollType == "gem"
            print("[2K] ส่งคำสั่งสุ่ม 10 ครั้ง ด้วย", useGem and "เพชร" or "ตั๋ว")
            try(function()
                if not onGachaPage() then
                    openGacha()
                    task.wait(1)
                end
                if not onGachaPage() then
                    warn("[2K] ยังไม่อยู่หน้าสุ่ม จึงยังไม่สุ่ม (กดแท็บสุ่มเองได้)")
                elseif Hub.Running and Hub.Flags.AutoRoll then
                    act("roll", 10, useGem)
                end
            end)
            task.wait(8) -- รอคัทซีนจบ
        end
        if Hub.Flags.AutoDaily then pcall(function() act("daily") end); task.wait(1) end
        if Hub.Flags.AutoQuest then
            pcall(function() for i = 1, 20 do act("goal", i) task.wait(0.2) end end)
            task.wait(5)
        end
        if Hub.Flags.AutoAlbum then
            pcall(function()
                for _, k in ipairs(albumKeys()) do
                    act("album", k)
                    task.wait(0.2)
                end
            end)
            task.wait(8)
        end
        task.wait(1)
    end
end))

-- 3. Auto Fishing Loop (ตามสคริปต์ตกปลาที่ใช้ได้)
local function fishing()
    return Hub.Running and Hub.Flags.AutoFish
end

local function sleep(seconds)
    local finish = os.clock() + seconds
    while fishing() and os.clock() < finish do task.wait() end
    return fishing()
end

local function fishOnce()
    if Hub.Flags.AutoZone and not Hub.ZoneDone then
        Hub.ZoneDone = true
        act("town", Hub.Flags.FishZone)
        if not sleep(0.6) then return end
    end
    act("cast")
    if not sleep(Hub.Flags.CastDelay) then return end
    for _ = 1, Hub.Flags.MaxReel do
        act("reel", true)
        if not sleep(Hub.Flags.ReelInterval) then return end
    end
    if Hub.Flags.ReelFalse then act("reel", false) end
    sleep(Hub.Flags.FishRest)
end

table.insert(Hub.Conns, task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoFish then
            fishOnce()
        else
            Hub.ZoneDone = false
            task.wait(0.3)
        end
    end
end))

-- กดปุ่ม "ข้าม" ของคัทซีน
local function shown(o)
    while o and o:IsA("GuiObject") do
        if not o.Visible then return false end
        o = o.Parent
    end
    return not (o and o:IsA("ScreenGui") and not o.Enabled)
end

local function skipButton()
    for _, o in ipairs(LP.PlayerGui:GetDescendants()) do
        if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text:find("ข้าม") and o.Text:find("▸") and shown(o) then
            local node = o
            for _ = 1, 3 do
                if not node then break end
                if node:IsA("TextButton") then return node end
                local child = node:FindFirstChildOfClass("TextButton")
                if child then return child end
                node = node.Parent
            end
        end
    end
end

table.insert(Hub.Conns, task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoSkip then
            try(function()
                local b = skipButton()
                if not b then return end
                if not firesignal then warn("[2K] ตัวรันไม่รองรับ firesignal") return end
                firesignal(b.Activated)
                firesignal(b.MouseButton1Click)
            end)
        end
        task.wait(0.5)
    end
end))

-- Anti-AFK
Hub.Conns[#Hub.Conns + 1] = LP.Idled:Connect(function()
    pcall(function()
        VUS:CaptureController()
        VUS:ClickButton2(Vector2.new(0, 0))
    end)
end)

UI:AddSettingsTab()
UI:Toggle(true)
