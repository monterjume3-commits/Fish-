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
    UpCount    = 1,
    -- Auto Team
    AutoTeam   = false,
    -- Auto Gacha / Roll
    AutoRoll   = false,
    AutoSkip   = true,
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

-- หาตัวคุมหน้าจอของเกม แล้วใช้ show("capsule") เปิดหน้าตู้หมุนไข่
local app
local function findApp()
    if app then return app end
    if not getgc then return nil end
    for _, v in pairs(getgc(true)) do
        if type(v) == "table" and type(rawget(v, "show")) == "function" then
            local pages = rawget(v, "p")
            if type(pages) == "table" and rawget(pages, "capsule") and rawget(v, "tabs") then
                app = v
                return app
            end
        end
    end
    return nil
end

local cached, cachedAt = nil, 0
local function getProfile()
    local a = findApp()
    if a and a.P then return a.P end -- ข้อมูลล่าสุดของเกม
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

local function shared(name)
    local ok, m = pcall(function() return require(RS.Shared[name]) end)
    return ok and m or nil
end
local Config, Eco = shared("Config"), shared("Eco")

local NONE = "ไม่เลือก"
local heroIds = {} -- ชื่อในเมนู -> รหัสฮีโร่
local queue = {}
for i = 1, 4 do queue[i] = { id = nil, target = 100 } end

local function heroList()
    local list = {}
    local p = getProfile()
    if p and p.lv then
        for id in pairs(p.lv) do
            local h = Config and Config.HEROES and Config.HEROES[id]
            local label = h and h.name and (h.name .. " [" .. tostring(id) .. "]") or tostring(id)
            heroIds[label] = id
            table.insert(list, label)
        end
        table.sort(list)
    end
    table.insert(list, 1, NONE)
    return list
end

-- อัปตัวแรกในคิวที่ยังไม่ถึงเป้าหมาย
local function levelStep()
    local p = getProfile()
    if not p or not p.lv then return end
    for i, q in ipairs(queue) do
        local lv = q.id and p.lv[q.id]
        if lv and lv < q.target then
            local n = math.min(Hub.Flags.UpCount, q.target - lv)
            -- เหรียญไม่พอสำหรับหลายเลเวล ให้อัปทีละ 1
            if n > 1 and Eco and Eco.upN and p.coin then
                local got, cost = Eco.upN(lv, n)
                n = (got > 0 and cost <= p.coin) and got or 1
            end
            act("up", q.id, n)
            return
        end
    end
end

-- เพิ่มดาวทุกตัวที่ตัวซ้ำพอ
local function starAll()
    local p = getProfile()
    if not p or not p.dup or not p.lv then return end
    if not (Eco and Eco.starCost and Config and Config.INFO) then
        warn("[2K] อ่านเงื่อนไขเพิ่มดาวของเกมไม่ได้")
        return
    end
    for id, dup in pairs(p.dup) do
        if not Hub.Running or not Hub.Flags.AutoStar then return end
        local lv, info = p.lv[id], Config.INFO[id]
        if lv and info then
            local need = Eco.starCost(info.tier, ((p.star and p.star[id]) or 0) + 1, lv)
            if need and dup >= need then
                act("star", id)
                task.wait(0.5)
            end
        end
    end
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

S1:Toggle({ Name = "เพิ่มดาวอัตโนมัติ (ทุกตัวที่เพิ่มได้)", Default = false, Callback = function(v) Hub.Flags.AutoStar = v end })
S1:Toggle({ Name = "อัปเลเวลตามคิว", Default = false, Callback = function(v) Hub.Flags.AutoUp = v end })
S1:Dropdown({ Name = "จำนวนครั้งต่อรอบ", Options = { "1", "50" }, Default = "1", Callback = function(v) Hub.Flags.UpCount = tonumber(v) or 1 end })

local SQ = T1:Section("คิวอัปเลเวล (สูงสุด 4 ตัว)")
local options = heroList()
for i = 1, 4 do
    SQ:Dropdown({ Name = "คิว " .. i .. " : ฮีโร่", Options = options, Default = NONE, Callback = function(v) queue[i].id = heroIds[v] end })
end

S1:Toggle({ Name = "จัดทีมอัตโนมัติ (ตัวเลเวลสูงสุด)", Default = false, Callback = function(v) Hub.Flags.AutoTeam = v end })
S1:Button({ Name = "กดอัปเลเวลตามคิว 1 ครั้ง", Callback = function() try(levelStep) end })

-- ===== หน้าต่างเช็ก/พิมพ์เลเวลเป้าหมาย =====
local function make(class, parent, props)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local oldLv = LP.PlayerGui:FindFirstChild("TwoKLevels")
if oldLv then oldLv:Destroy() end

local lvGui = make("ScreenGui", LP:WaitForChild("PlayerGui"), {
    Name = "TwoKLevels", ResetOnSpawn = false, DisplayOrder = 999999, Enabled = false,
})
local panel = make("Frame", lvGui, {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20),
    Size = UDim2.fromOffset(360, 200), BackgroundColor3 = Color3.fromRGB(19, 22, 30),
})
make("UICorner", panel, {})

local function cell(class, str, x, y, w, color)
    local o = make(class, panel, {
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 32),
        BackgroundColor3 = color or Color3.fromRGB(45, 54, 72), BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(240, 245, 255),
        Text = str,
    })
    make("UICorner", o, {})
    return o
end

cell("TextLabel", "คิว : เลเวลตอนนี้ → พิมพ์เป้าหมาย", 10, 8, 300)
local close = cell("TextButton", "X", 318, 8, 32, Color3.fromRGB(165, 58, 64))
close.Activated:Connect(function()
    lvGui.Enabled = false
    UI:Toggle(true)
end)

local infoLabels = {}
for i = 1, 4 do
    local y = 8 + i * 37
    infoLabels[i] = cell("TextLabel", "", 10, y, 240)
    infoLabels[i].TextTruncate = Enum.TextTruncate.AtEnd
    local box = cell("TextBox", tostring(queue[i].target), 258, y, 92, Color3.fromRGB(45, 110, 165))
    box.ClearTextOnFocus = false
    box.FocusLost:Connect(function()
        local n = tonumber((box.Text:gsub("%D", "")))
        if n and n > 0 then queue[i].target = n end
        box.Text = tostring(queue[i].target)
    end)
end

local function refreshLevels()
    local p = getProfile()
    for i, q in ipairs(queue) do
        local text = "คิว " .. i .. " : ยังไม่เลือกฮีโร่"
        if q.id and p and p.lv then
            local h = Config and Config.HEROES and Config.HEROES[q.id]
            local lv = p.lv[q.id] or 1
            text = "คิว " .. i .. " : " .. (h and h.name or tostring(q.id)) .. "  Lv." .. lv
            if lv >= q.target then text = text .. " ✓" end
        end
        infoLabels[i].Text = text
    end
end

task.spawn(function()
    while Hub.Running do
        if lvGui.Enabled then try(refreshLevels) end
        task.wait(0.5)
    end
    lvGui:Destroy()
end)

SQ:Button({ Name = "เช็กเลเวล / พิมพ์เป้าหมาย", Callback = function()
    UI:Toggle(false)
    refreshLevels()
    lvGui.Enabled = true
end })

local T2 = UI:Tab("GACHA & DAILY")
local S2 = T2:Section("สุ่ม & เควสประจำวัน")

S2:Button({ Name = "ทดสอบสุ่ม 1 ครั้ง (ใช้ตั๋ว 1 ใบ)", Callback = function() act("roll", 1, false) end })
S2:Button({ Name = "ทดสอบเปิดหน้าสุ่ม", Callback = function() if Hub.OpenGacha then print("[2K] เปิดหน้าสุ่ม:", Hub.OpenGacha()) end end })
S2:Toggle({ Name = "ข้ามคัทซีนอัตโนมัติ", Default = true, Callback = function(v) Hub.Flags.AutoSkip = v end })
S2:Toggle({ Name = "สุ่มอัตโนมัติ x10 (ตั๋ว แล้วเพชร)", Default = false, Callback = function(v) Hub.Flags.AutoRoll = v end })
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

local function openGacha()
    local a = findApp()
    if not a then warn("[2K] หาตัวคุมหน้าจอของเกมไม่เจอ") return false end
    if a.page ~= "capsule" then
        local ok, err = pcall(a.show, "capsule")
        if not ok then warn("[2K] เปิดหน้าสุ่มไม่ได้:", err) end
        task.wait(1)
    end
    return a.page == "capsule"
end

Hub.OpenGacha = openGacha

-- ===== LOOPS =====

-- 1. อัปเลเวลตามคิว
table.insert(Hub.Conns, task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoUp then try(levelStep) end
        task.wait(0.5)
    end
end))

-- เพิ่มดาว & จัดทีม
table.insert(Hub.Conns, task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoStar then try(starAll) end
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
            try(function()
                local a = findApp()
                local d = a and a.P -- ข้อมูลล่าสุดที่เกมใช้อยู่
                if not d then warn("[2K] อ่านยอดตั๋ว/เพชรไม่ได้") return end

                local useGem
                if (d.ticket or 0) >= 10 then
                    useGem = false
                elseif (d.gem or 0) >= 10000 then
                    useGem = true
                end

                if useGem == nil then
                    -- ไม่พอทั้งคู่: ออกจากหน้าสุ่มกลับหน้าแรก
                    if a.page == "capsule" then a.show("home") end
                elseif openGacha() and Hub.Running and Hub.Flags.AutoRoll then
                    print("[2K] สุ่ม 10 ครั้ง ด้วย", useGem and "เพชร" or "ตั๋ว")
                    act("roll", 10, useGem)
                    task.wait(8) -- รอคัทซีนจบ
                end
            end)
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
