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

Hub.Stats = { sold = 0, roll = 0, raid = 0, lv = 0 }
Hub.Logs = {}
function Hub.Log(msg)
    table.insert(Hub.Logs, os.date("%H:%M:%S") .. "  " .. msg)
    if #Hub.Logs > 100 then table.remove(Hub.Logs, 1) end
end

local function act(...)
    while not allow(8) do
        if not Hub.Running then return false end
        task.wait()
    end
    local args = table.pack(...)
    local st = Hub.Stats
    if args[1] == "roll" then
        st.roll = st.roll + (args[2] or 1)
        Hub.Log("สุ่ม " .. (args[2] or 1) .. " ครั้ง")
    end
    if args[1] == "sellbag" then
        st.sold = st.sold + #args[2]
        Hub.Log("ขายของ " .. #args[2] .. " ชิ้น")
    end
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
local UI = (function()
    local Input = game:GetService("UserInputService")
    local PG = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
    local rgb = Color3.fromRGB
    local BG, CARD, ROW = rgb(20, 22, 34), rgb(30, 33, 49), rgb(42, 46, 67)
    local GOLD, TXT, DIM, RED = rgb(255, 204, 102), rgb(255, 255, 255), rgb(108, 103, 145), rgb(196, 62, 72)

    local function new(class, props, parent)
        local o = Instance.new(class)
        if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
        for k, v in pairs(props) do o[k] = v end
        o.Parent = parent
        return o
    end
    local function round(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) return o end
    local function list(o, gap, dir)
        new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder,
            FillDirection = dir or Enum.FillDirection.Vertical }, o)
    end
    local ON = rgb(64, 196, 128)
    local offs = {}
    local NAMES = { HERO = "ฮีโร่", ["GACHA & DAILY"] = "สุ่ม & เรด", FISH = "ตกปลา" }
    local order = 0
    local function nextOrder() order = order + 1 return order end
    local function text(class, parent, str, props)
        local o = new(class, { Text = str, Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = TXT,
            BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true }, parent)
        for k, v in pairs(props or {}) do o[k] = v end
        return o
    end

    local old = PG:FindFirstChild("TwoKHub")
    if old then old:Destroy() end
    local gui = new("ScreenGui", { Name = "TwoKHub", ResetOnSpawn = false, DisplayOrder = 999998 }, PG)

    local win = round(new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(470, 330), BackgroundColor3 = BG, Active = true }, gui), 14)
    new("UIStroke", { Color = GOLD, Thickness = 1, Transparency = 0.5 }, win)
    local scale = new("UIScale", {}, win)
    local cam = workspace.CurrentCamera
    scale.Scale = math.min(1, (cam.ViewportSize.Y - 40) / 330, (cam.ViewportSize.X - 20) / 470)

    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Active = true }, win)
    local title = text("TextLabel", header, "", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -60, 1, 0),
        Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = GOLD })
    local hide = round(text("TextButton", header, "—", { Position = UDim2.new(1, -40, 0, 6), Size = UDim2.fromOffset(32, 30),
        BackgroundTransparency = 0, BackgroundColor3 = ROW, TextXAlignment = Enum.TextXAlignment.Center }))

    local open = round(text("TextButton", gui, "2K", { Position = UDim2.new(0, 10, 0.35, 0), Size = UDim2.fromOffset(48, 48),
        BackgroundTransparency = 0, BackgroundColor3 = BG, TextColor3 = GOLD, Font = Enum.Font.GothamBlack,
        TextSize = 18, Visible = false, TextXAlignment = Enum.TextXAlignment.Center }), 24)
    new("UIStroke", { Color = GOLD, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, open)

    local api = {}
    function api:Toggle(v)
        if v == nil then v = not win.Visible end
        win.Visible, open.Visible = v, not v
    end
    hide.Activated:Connect(function() api:Toggle(false) end)
    local moved = false -- ลากปุ่มลอยอยู่ ไม่ให้นับเป็นการแตะเปิดเมนู
    open.Activated:Connect(function() if not moved then api:Toggle(true) end end)

    -- ลากหน้าต่าง
    local conns, drag, slide = {}, nil, nil
    local function isPress(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end
    header.InputBegan:Connect(function(i)
        if isPress(i) then drag = { at = i.Position, pos = win.Position, obj = win } end
    end)
    open.InputBegan:Connect(function(i)
        if isPress(i) then
            moved = false
            drag = { at = i.Position, pos = open.Position, obj = open }
        end
    end)
    conns[1] = Input.InputChanged:Connect(function(i)
        if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
        if drag then
            local d = i.Position - drag.at
            if drag.obj == open then
                if math.abs(d.X) + math.abs(d.Y) > 8 then moved = true end
                if not moved then return end
            end
            drag.obj.Position = drag.pos + UDim2.fromOffset(d.X, d.Y)
        elseif slide then
            slide(i.Position.X)
        end
    end)
    conns[2] = Input.InputEnded:Connect(function(i)
        if isPress(i) then drag, slide = nil, nil end
    end)

    local tabBar = new("Frame", { Position = UDim2.fromOffset(10, 46), Size = UDim2.fromOffset(112, 224), BackgroundTransparency = 1 }, win)
    list(tabBar, 6)
    local body = new("Frame", { Position = UDim2.fromOffset(130, 46), Size = UDim2.new(1, -138, 1, -54), BackgroundTransparency = 1 }, win)

    local stop = round(text("TextButton", win, "ปิดออโต้ทั้งหมด", { Position = UDim2.new(0, 10, 1, -48),
        Size = UDim2.fromOffset(112, 40), BackgroundTransparency = 0, BackgroundColor3 = RED, TextSize = 15,
        Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center }))
    stop.Activated:Connect(function() for _, f in ipairs(offs) do f() end end)

    local pages = {}
    local function select(t)
        for _, p in ipairs(pages) do
            local on = p == t
            p.page.Visible = on
            p.btn.BackgroundColor3 = on and GOLD or CARD
            p.btn.TextColor3 = on and BG or TXT
        end
    end

    function api:SetTitle(s) title.Text = s end

    function api:Tab(name)
        local t = {}
        t.btn = round(text("TextButton", tabBar, NAMES[name] or name, { LayoutOrder = nextOrder(), BackgroundTransparency = 0,
            Font = Enum.Font.GothamBold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center }))
        t.page = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScrollBarThickness = 3,
            ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y }, body)
        list(t.page, 8)
        table.insert(pages, t)
        t.btn.Size = UDim2.new(1, 0, 0, 42)
        t.btn.Activated:Connect(function() select(t) end)
        select(pages[1])

        function t:Section(secName)
            local card = round(new("Frame", { Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = CARD, LayoutOrder = nextOrder() }, t.page), 10)
            list(card, 6)
            new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, card)
            text("TextLabel", card, secName, { Size = UDim2.new(1, 0, 0, 20), Font = Enum.Font.GothamBold,
                TextColor3 = GOLD, LayoutOrder = nextOrder() })

            local function row(h)
                return round(new("Frame", { Size = UDim2.new(1, 0, 0, h or 42), BackgroundColor3 = ROW,
                    LayoutOrder = nextOrder() }, card))
            end
            local function label(r, str, w)
                return text("TextLabel", r, str, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(w or 1, -20, 0, 42) })
            end
            local function hit(r)
                return text("TextButton", r, "", { Size = UDim2.new(1, 0, 0, 42) })
            end

            local S = {}
            function S:Toggle(o)
                local r, on = row(), o.Default == true
                label(r, o.Name).Size = UDim2.new(1, -70, 1, 0)
                local track = round(new("Frame", { Position = UDim2.new(1, -52, 0.5, -11), Size = UDim2.fromOffset(42, 22) }, r), 11)
                local knob = round(new("Frame", { Size = UDim2.fromOffset(18, 18), BackgroundColor3 = TXT }, track), 9)
                local function draw()
                    track.BackgroundColor3 = on and ON or DIM
                    knob.Position = UDim2.fromOffset(on and 22 or 2, 2)
                end
                draw()
                hit(r).Activated:Connect(function() on = not on draw() o.Callback(on) end)
                if not o.Default then
                    table.insert(offs, function() if on then on = false draw() o.Callback(false) end end)
                end
            end
            function S:Label(str, h)
                local r = row(h or 42)
                local l = text("TextLabel", r, str, { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 1, 0) })
                if h then l.TextSize, l.TextYAlignment = 13, Enum.TextYAlignment.Top end
                return function(v) l.Text = v end
            end
            function S:Button(o)
                local r = row()
                r.BackgroundColor3 = rgb(70, 58, 130)
                local b = hit(r)
                b.Text, b.TextXAlignment = o.Name, Enum.TextXAlignment.Center
                b.Activated:Connect(function() task.spawn(o.Callback) end)
            end
            function S:Dropdown(o)
                local r = row()
                r.ClipsDescendants = true
                label(r, o.Name, 0.45)
                local value = text("TextLabel", r, tostring(o.Default), { Position = UDim2.fromScale(0.45, 0),
                    Size = UDim2.new(0.55, -10, 0, 42), TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right })
                local box = new("ScrollingFrame", { Position = UDim2.fromOffset(6, 44),
                    BackgroundTransparency = 1, ScrollBarThickness = 3, Visible = false }, r)
                list(box, 0)
                local function show(v)
                    box.Visible = v
                    r.Size = UDim2.new(1, 0, 0, v and (50 + box.Size.Y.Offset) or 42)
                end
                hit(r).Activated:Connect(function() show(not box.Visible) end)
                local function setOptions(options)
                    for _, c in ipairs(box:GetChildren()) do
                        if c:IsA("TextButton") then c:Destroy() end
                    end
                    box.Size = UDim2.new(1, -12, 0, math.min(#options, 4) * 30)
                    box.CanvasSize = UDim2.fromOffset(0, #options * 30)
                    for i, opt in ipairs(options) do
                        local b = text("TextButton", box, "   " .. opt, { Size = UDim2.new(1, -6, 0, 30), LayoutOrder = i })
                        b.Activated:Connect(function() value.Text = opt show(false) o.Callback(opt) end)
                    end
                    show(box.Visible)
                end
                setOptions(o.Options)
                return setOptions
            end
            function S:Slider(o)
                local r = row(60)
                local l = label(r, "")
                l.Size = UDim2.new(1, -20, 0, 30)
                local track = round(new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.new(0, 12, 0, 40),
                    Size = UDim2.new(1, -24, 0, 10), BackgroundColor3 = DIM }, r), 5)
                local fill = round(new("Frame", { BackgroundColor3 = GOLD }, track), 5)
                local value
                local function set(v, fire)
                    v = math.clamp(o.Min + math.floor((v - o.Min) / o.Step + 0.5) * o.Step, o.Min, o.Max)
                    if v == value then return end
                    value = v
                    l.Text = o.Name .. " : " .. v
                    fill.Size = UDim2.fromScale((v - o.Min) / (o.Max - o.Min), 1)
                    if fire then o.Callback(v) end
                end
                set(o.Default)
                track.InputBegan:Connect(function(i)
                    if not isPress(i) then return end
                    t.page.ScrollingEnabled = false
                    slide = function(x)
                        set(o.Min + (o.Max - o.Min) * math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1), true)
                    end
                    slide(i.Position.X)
                end)
                conns[#conns + 1] = Input.InputEnded:Connect(function(i)
                    if isPress(i) then t.page.ScrollingEnabled = true end
                end)
            end
            return S
        end
        return t
    end

    function api:Destroy()
        for _, c in ipairs(conns) do c:Disconnect() end
        gui:Destroy()
    end

    function api:AddSettingsTab()
        local t = self:Tab("ตั้งค่า")
        local s = t:Section("หน้าต่าง")
        s:Slider({ Name = "ขนาด (%)", Min = 60, Max = 130, Step = 10,
            Default = math.floor(scale.Scale * 10 + 0.5) * 10, Callback = function(v) scale.Scale = v / 100 end })
        s:Button({ Name = "ปิดสคริปต์", Callback = function() getgenv().TwoK.Stop() end })
        return t
    end

    return api
end)()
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
local setQueueOptions = {}
for i = 1, 4 do
    setQueueOptions[i] = SQ:Dropdown({ Name = "คิว " .. i .. " : ฮีโร่", Options = options, Default = NONE, Callback = function(v) queue[i].id = heroIds[v] end })
end

S1:Toggle({ Name = "จัดทีมอัตโนมัติ (ตัวเลเวลสูงสุด)", Default = false, Callback = function(v) Hub.Flags.AutoTeam = v end })
S1:Button({ Name = "กดอัปเลเวลตามคิว 1 ครั้ง", Callback = function() try(levelStep) end })

-- รีเฟรชรายชื่อฮีโร่ในคิวตลอด (อัปเดตเมื่อรายชื่อเปลี่ยน)
table.insert(Hub.Conns, task.spawn(function()
    local last = table.concat(options, "\n")
    while Hub.Running do
        try(function()
            local now = heroList()
            local key = table.concat(now, "\n")
            if #now > 1 and key ~= last then
                last = key
                for _, set in ipairs(setQueueOptions) do set(now) end
            end
        end)
        task.wait(3)
    end
end))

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
local S2 = T2:Section("สุ่ม")

S2:Button({ Name = "ทดสอบสุ่ม 1 ครั้ง (ใช้ตั๋ว 1 ใบ)", Callback = function() act("roll", 1, false) end })
S2:Button({ Name = "ทดสอบเปิดหน้าสุ่ม", Callback = function() if Hub.OpenGacha then print("[2K] เปิดหน้าสุ่ม:", Hub.OpenGacha()) end end })
S2:Toggle({ Name = "ข้ามคัทซีนอัตโนมัติ", Default = true, Callback = function(v) Hub.Flags.AutoSkip = v end })
S2:Toggle({ Name = "สุ่มอัตโนมัติ x10 (ตั๋ว แล้วเพชร)", Default = false, Callback = function(v) Hub.Flags.AutoRoll = v end })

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
    if Hub.InRaid then return false end
    local ok, err = pcall(a.show, "capsule")
    if not ok then warn("[2K] เปิดหน้าสุ่มไม่ได้:", err) return false end
    task.wait(1)
    return true
end

Hub.OpenGacha = openGacha

-- หาปุ่ม "ตกลง" หน้าผลสุ่มที่กำลังแสดงอยู่ (หาทุกที่ที่เกมวาง UI ได้)
local function findOk()
    local roots = { LP.PlayerGui }
    pcall(function() table.insert(roots, game:GetService("CoreGui")) end)
    pcall(function() table.insert(roots, gethui()) end)
    for _, root in ipairs(roots) do
        local ok, all = pcall(root.GetDescendants, root)
        for _, o in ipairs(ok and all or {}) do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and not o:FindFirstAncestor("TwoKHub") then
                local text = o.Text:gsub("<[^>]->", "")
                if #text < 60 and text:find("ตกลง", 1, true) then
                    local n, visible = o, true
                    while n and n:IsA("GuiObject") do
                        visible = visible and n.Visible
                        n = n.Parent
                    end
                    if n and n:IsA("ScreenGui") and not n.Enabled then visible = false end
                    if visible then return o end
                end
            end
        end
    end
end

-- หาด้วยข้อความไม่เจอ: แตะตามตำแหน่งปุ่มตกลงบนจอ (วัดจากภาพหน้าผลสุ่ม)
local function tapOkPosition()
    local size = workspace.CurrentCamera.ViewportSize
    local x, y = size.X * 0.603, size.Y * 0.923
    local hub = LP.PlayerGui:FindFirstChild("TwoKHub")
    if hub then hub.Enabled = false end
    task.wait(0.2)
    pcall(function()
        local vim = game:GetService("VirtualInputManager")
        vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
        task.wait(0.1)
        vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
    end)
    if hub then hub.Enabled = true end
    print("[2K] แตะตำแหน่งปุ่มตกลงที่", math.floor(x), math.floor(y), "จอ", math.floor(size.X), math.floor(size.Y))
    Hub.Log("หาปุ่มตกลงไม่เจอ ใช้การแตะตามตำแหน่ง")
end

local function clickGui(o)
    local b, node = nil, o
    for _ = 1, 3 do
        if not node then break end
        b = node:IsA("GuiButton") and node or node:FindFirstChildWhichIsA("GuiButton")
        if b then break end
        node = node.Parent
    end
    if b and firesignal then
        firesignal(b.Activated)
        task.wait(0.5)
        if not findOk() then return end
    end
    local t = b or o
    local at, size = t.AbsolutePosition, t.AbsoluteSize
    local inset = game:GetService("GuiService"):GetGuiInset()
    local x, y = at.X + size.X / 2, at.Y + size.Y / 2 + inset.Y
    local vim = game:GetService("VirtualInputManager")
    vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
    task.wait(0.1)
    vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
end

-- รอผลสุ่ม กดตกลง แล้วกลับหน้าหลัก
local function closeResult(a)
    local finish = os.clock() + 10
    local ok = findOk()
    while not ok and Hub.Running and os.clock() < finish do
        task.wait(0.5)
        ok = findOk()
    end
    if ok then
        print("[2K] เจอปุ่มตกลง:", ok:GetFullName())
        clickGui(ok)
    elseif Hub.Running and not Hub.InRaid then
        tapOkPosition()
    end
    task.wait(1)
    if not Hub.InRaid then pcall(a.show, "home") end
end

-- ===== ขายอุปกรณ์ =====
do
    local S = T1:Section("ขายอุปกรณ์")
    local pick = { C = true, R = true }
    local auto = false
    S:Toggle({ Name = "ขายอัตโนมัติ (คอมมอน+แรร์)", Default = false, Callback = function(v) auto = v end })

    -- ข้ามของที่ล็อก ใส่อยู่ อยู่ในทีม ตีบวกแล้ว หรือมีเลขประจำชิ้น
    local function sellable()
        local p = getProfile()
        local ids = {}
        if not (p and p.bag and Eco and Eco.used) then return nil end
        for _, it in pairs(p.bag) do
            if pick[it.t] and not (it.lock or it.w or it.u or it.no or Eco.used(it))
                and (not it.p or it.p == 0) then
                table.insert(ids, it.id)
            end
        end
        return ids
    end

    table.insert(Hub.Conns, task.spawn(function()
        local at = 0
        while Hub.Running do
            if auto and os.clock() - at > 30 then
                at = os.clock()
                try(function()
                    local ids = sellable()
                    if ids and #ids > 0 then
                        act("sellbag", ids)
                        print("[2K] ขายอัตโนมัติ", #ids, "ชิ้น")
                    end
                end)
            end
            task.wait(1)
        end
    end))
end

-- ===== ลงเรดอัตโนมัติ =====
do
    local S = T2:Section("เรด")
    S:Toggle({ Name = "ลงเรดอัตโนมัติเมื่อบอสมา", Default = false, Callback = function(v) Hub.Flags.AutoRaid = v end })
    local Meta = shared("Meta")

    S:Toggle({ Name = "ลงซ้ำจนบอสตาย", Default = false, Callback = function(v) Hub.Flags.RaidRepeat = v end })

    local joined, done = false, false
    local function goHome()
        local a = findApp()
        if a then pcall(a.show, "home") end
        joined, Hub.InRaid, Hub.ZoneDone = false, false, false
    end

    -- แตะปุ่ม "ลุยเลย!" บนจอ
    local function tapRaid(word)
        for _, o in ipairs(LP.PlayerGui:GetDescendants()) do
            if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text:find(word or "ลุยเลย", 1, true) then
                local n, visible = o, true
                while n and n:IsA("GuiObject") do
                    visible = visible and n.Visible
                    n = n.Parent
                end
                local node = o
                for _ = 1, 3 do
                    if not (visible and node) then break end
                    local b = node:IsA("TextButton") and node or node:FindFirstChildOfClass("TextButton")
                    if b then
                        local at, size = b.AbsolutePosition, b.AbsoluteSize
                        local inset = game:GetService("GuiService"):GetGuiInset()
                        local x, y = at.X + size.X / 2, at.Y + size.Y / 2 + inset.Y
                        local vim = game:GetService("VirtualInputManager")
                        vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
                        task.wait(0.1)
                        vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
                        print("[2K] แตะปุ่มลุยเลยที่", math.floor(x), math.floor(y))
                        return true
                    end
                    node = node.Parent
                end
            end
        end
        print("[2K] หาปุ่มลุยเลยไม่เจอ")
        return false
    end

    -- อ่านเลขรอบ "รอบ N/15" ที่แสดงบนจอ
    local function readRound()
        for _, o in ipairs(LP.PlayerGui:GetDescendants()) do
            if o:IsA("TextLabel") then
                local n = o.Text:gsub("<[^>]->", ""):match("(%d+)%s*/%s*15%f[%D]")
                local g, visible = o, n ~= nil
                while visible and g and g:IsA("GuiObject") do
                    visible = g.Visible
                    g = g.Parent
                end
                if visible then return tonumber(n) end
            end
        end
    end

    -- เลขรอบวนกลับ = จบการตี 1 ครั้ง ให้กดเลิกล่า
    table.insert(Hub.Conns, task.spawn(function()
        local last
        while Hub.Running do
            if Hub.Flags.AutoRaid then
                try(function()
                    local n = readRound()
                    local ended = n and last and n < last
                    if ended then Hub.Stats.raid = Hub.Stats.raid + 1 end
                    if ended and not Hub.Flags.RaidRepeat then
                        print("[2K] จบ 1 ครั้งแล้ว กดเลิกล่า")
                        done = true
                        local ui = Hub.UI
                        ui:Toggle(false)
                        task.wait(0.2)
                        if not tapRaid("เลิกล่า") then act("leave") end
                        task.wait(1.5)
                        if readRound() then act("leave") end
                        ui:Toggle(true)
                        goHome()
                    end
                    last = n
                end)
            else
                last = nil
            end
            task.wait(0.3)
        end
    end))

    table.insert(Hub.Conns, task.spawn(function()
        local lastSee, lastJoin = 0, 0
        while Hub.Running do
            try(function()
                if not Hub.Flags.AutoRaid then
                    joined, done, Hub.InRaid = false, false, false
                    return
                end
                if os.clock() - lastSee > 15 then lastSee = os.clock() act("raidsee") end
                local p = getProfile()
                local raid = p and p.x and p.x.raid
                if not raid then return end
                local open = raid.on and (not (Meta and Meta.open) or Meta.open("raid", p.clr))
                if not open then done = false end

                if joined then
                    if p.mode ~= "raid" then
                        done = true
                        goHome()
                    elseif not open then
                        task.wait(10)
                        act("leave")
                        goHome()
                    end
                elseif open and (Hub.Flags.RaidRepeat or not done) and os.clock() - lastJoin > 15 then
                    lastJoin = os.clock()
                    Hub.InRaid = true
                    local a = findApp()
                    if a and a.mode then
                        a.show("raid")
                        task.wait(1)
                        local ui = Hub.UI
                        ui:Toggle(false) -- ซ่อนเมนูไม่ให้บังปุ่ม
                        task.wait(0.2)
                        if not tapRaid() then act("raid") end
                        task.wait(0.5)
                        ui:Toggle(true)
                    else
                        local ui = Hub.UI
                        ui:Toggle(false) -- ซ่อนเมนูไม่ให้บังปุ่ม
                        task.wait(0.2)
                        if not tapRaid() then act("raid") end
                        task.wait(0.5)
                        ui:Toggle(true)
                    end
                    task.wait(3)
                    p = getProfile()
                    joined = p ~= nil and p.mode == "raid"
                    print("[2K] mode หลังกด:", p and p.mode)
                    if joined then
                        if a then pcall(a.show, "home") end
                    else
                        Hub.InRaid = false
                    end
                end
            end)
            task.wait(2)
        end
    end))
end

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
                    print("[2K] ตั๋ว/เพชรไม่พอสุ่ม 10 ครั้ง")
                    -- ไม่พอทั้งคู่: ออกจากหน้าสุ่มกลับหน้าแรก
                    if a.page == "capsule" then a.show("home") end
                elseif openGacha() and Hub.Running and Hub.Flags.AutoRoll then
                    print("[2K] สุ่ม 10 ครั้ง ด้วย", useGem and "เพชร" or "ตั๋ว")
                    act("roll", 10, useGem)
                    task.wait(2)
                    closeResult(a)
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
    return Hub.Running and Hub.Flags.AutoFish and not Hub.InRaid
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
        if fishing() then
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
        if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text:find("ข้าม", 1, true) and #o.Text < 60
            and not o:FindFirstAncestor("TwoKHub") and shown(o) then
            return o
        end
    end
end

table.insert(Hub.Conns, task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoSkip then
            try(function()
                local o = skipButton()
                if not o then return end
                print("[2K] เจอปุ่มข้าม:", o.Text, o:GetFullName())
                local b, node = nil, o
                for _ = 1, 3 do
                    if not node then break end
                    b = node:IsA("GuiButton") and node or node:FindFirstChildWhichIsA("GuiButton")
                    if b then break end
                    node = node.Parent
                end
                local t = b or o
                if b and firesignal then firesignal(b.Activated) end
                local at, size = t.AbsolutePosition, t.AbsoluteSize
                local inset = game:GetService("GuiService"):GetGuiInset()
                local x, y = at.X + size.X / 2, at.Y + size.Y / 2 + inset.Y
                local vim = game:GetService("VirtualInputManager")
                vim:SendMouseButtonEvent(x, y, 0, true, game, 0)
                task.wait(0.05)
                vim:SendMouseButtonEvent(x, y, 0, false, game, 0)
            end)
        end
        task.wait(0.7)
    end
end))

-- Anti-AFK
Hub.Conns[#Hub.Conns + 1] = LP.Idled:Connect(function()
    pcall(function()
        VUS:CaptureController()
        VUS:ClickButton2(Vector2.new(0, 0))
    end)
end)

local settings = UI:AddSettingsTab()

-- ===== สรุปงาน (Log) =====
do
    local S = settings:Section("สรุปงาน (Log)")
    local started = os.date("%d/%m %H:%M")
    local file = "2K_log_" .. os.date("%m%d_%H%M") .. ".txt"

    local function summary()
        local st = Hub.Stats
        return "เริ่ม " .. started .. " ถึง " .. os.date("%H:%M")
            .. "\nขายของ " .. st.sold .. " ชิ้น | อัปเลเวล " .. st.lv
            .. "\nจบเรด " .. st.raid .. " ครั้ง | สุ่ม " .. st.roll .. " ครั้ง"
    end
    local function full()
        return summary() .. "\n\n" .. table.concat(Hub.Logs, "\n")
    end

    local showSum = S:Label("", 62)
    local showLog = S:Label("", 200)

    S:Button({ Name = "คัดลอก Log", Callback = function()
        if setclipboard then setclipboard(full()) else print(full()) end
    end })
    S:Button({ Name = "ล้าง Log", Callback = function() table.clear(Hub.Logs) end })

    table.insert(Hub.Conns, task.spawn(function()
        local lastLv, lastRaid, saved, checked = {}, 0, 0, 0
        while Hub.Running do
            try(function()
                if os.clock() - checked > 3 then
                    checked = os.clock()
                    local p = getProfile()
                    for id, lv in pairs(p and p.lv or {}) do
                        local old = lastLv[id]
                        if old and lv > old then
                            local h = Config and Config.HEROES and Config.HEROES[id]
                            Hub.Stats.lv = Hub.Stats.lv + lv - old
                            Hub.Log((h and h.name or tostring(id)) .. " Lv." .. old .. " → " .. lv)
                        end
                        lastLv[id] = lv
                    end
                end
                if Hub.Stats.raid > lastRaid then
                    lastRaid = Hub.Stats.raid
                    Hub.Log("จบเรด ครั้งที่ " .. lastRaid)
                end

                local lines = {}
                for i = #Hub.Logs, math.max(1, #Hub.Logs - 9), -1 do
                    table.insert(lines, Hub.Logs[i])
                end
                showSum(summary())
                showLog(#lines > 0 and table.concat(lines, "\n") or "ยังไม่มีรายการ")

                if writefile and os.clock() - saved > 30 then
                    saved = os.clock()
                    writefile(file, full())
                end
            end)
            task.wait(1)
        end
    end))
end

UI:Toggle(true)
