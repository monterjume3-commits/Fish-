-- 2K AUTO FISH | UI สร้างเอง (มือถือ + PC)
if getgenv().TwoK then
    pcall(getgenv().TwoK.Stop)
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VUS = game:GetService("VirtualUser")
local UIS = game:GetService("UserInputService")

local LP = Players.LocalPlayer
local PlayerGui = LP:WaitForChild("PlayerGui")
local Act = RS:WaitForChild("Net"):WaitForChild("Act")

local Flags = {
    Auto = false, AutoZone = true, Zone = 2,
    CastDelay = 2.2, ReelInterval = 0.18, MaxReel = 14,
    Cooldown = 1, Guard = 8, ReelFalse = false,
}

local Hub = { Running = true, Flags = Flags, Conns = {} }
getgenv().TwoK = Hub

local zoneDone = false
local session = 0 -- เปลี่ยนทุกครั้งที่กดเริ่ม/หยุด
local round = 0

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Hub.Conns, c)
    return c
end

local function alive(id)
    return Hub.Running and Flags.Auto and id == session
end

-- รอแบบยกเลิกได้ทันทีเมื่อกดหยุด
local function sleep(seconds, id)
    local finish = os.clock() + seconds
    while alive(id) and os.clock() < finish do
        task.wait()
    end
    return alive(id)
end

-- จำกัดจำนวนคำสั่งต่อวินาที (เต็มแล้วรอ ไม่ทิ้งคำสั่ง)
local calls = {}
local function act(id, ...)
    while alive(id) do
        local now = os.clock()
        while calls[1] and now - calls[1] > 1 do
            table.remove(calls, 1)
        end
        if #calls < Flags.Guard then
            table.insert(calls, now)
            local args = table.pack(...)
            return pcall(function()
                Act:FireServer(table.unpack(args, 1, args.n))
            end)
        end
        task.wait()
    end
    return false
end

---------------- UI ----------------
local GREEN = Color3.fromRGB(35, 140, 92)
local RED = Color3.fromRGB(165, 58, 64)
local BLUE = Color3.fromRGB(45, 110, 165)
local GREY = Color3.fromRGB(45, 54, 72)
local DARK = Color3.fromRGB(19, 22, 30)
local WHITE = Color3.fromRGB(240, 245, 255)

local old = PlayerGui:FindFirstChild("TwoKCustomFishing")
if old then old:Destroy() end

local Gui = Instance.new("ScreenGui")
Gui.Name = "TwoKCustomFishing"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 999999 -- ให้อยู่เหนือ UI ของเกม
Gui.Parent = PlayerGui

local function make(class, parent, props)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local function round_(o, r)
    make("UICorner", o, { CornerRadius = UDim.new(0, r or 8) })
end

local function box(class, parent, x, y, w, h, color)
    local o = make(class, parent, {
        Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h),
        BackgroundColor3 = color or GREY,
        BorderSizePixel = 0,
    })
    round_(o)
    return o
end

local function text(class, parent, str, x, y, w, h, color, size)
    local o = box(class, parent, x, y, w, h, color)
    o.Text = str
    o.TextColor3 = WHITE
    o.Font = Enum.Font.GothamBold
    o.TextSize = size or 13
    return o
end

local function button(parent, str, x, y, w, h, color, fn, size)
    local b = text("TextButton", parent, str, x, y, w, h, color, size)
    b.Activated:Connect(fn)
    return b
end

local function caption(parent, str, y)
    local l = text("TextLabel", parent, str, 0, y, 280, 18, DARK, 12)
    l.BackgroundTransparency = 1
    l.TextXAlignment = Enum.TextXAlignment.Left
    return l
end

local WIDTH, HEIGHT = 300, 340
local Main = box("Frame", Gui, 0, 0, WIDTH, HEIGHT, DARK)
Main.AnchorPoint = Vector2.new(0.5, 0)
Main.Position = UDim2.new(0.5, 0, 0, 10)
Main.Active = true

-- ย่อขนาดอัตโนมัติให้พอดีจอ
local Scale = make("UIScale", Main, {})
local function fit()
    local s = Gui.AbsoluteSize
    if s.X > 0 and s.Y > 0 then
        Scale.Scale = math.min(1, (s.X - 20) / WIDTH, (s.Y - 20) / HEIGHT)
    end
end
connect(Gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
fit()

local Header = box("Frame", Main, 0, 0, WIDTH, 40, Color3.fromRGB(29, 37, 52))
Header.Active = true
local Title = text("TextLabel", Header, "2K  AUTO FISH", 12, 0, 200, 40, GREY, 15)
Title.BackgroundTransparency = 1
Title.TextXAlignment = Enum.TextXAlignment.Left

local Body = make("Frame", Main, {
    Position = UDim2.fromOffset(0, 40),
    Size = UDim2.fromOffset(WIDTH, HEIGHT - 40),
    BackgroundTransparency = 1,
})

local function page()
    return make("Frame", Body, {
        Position = UDim2.fromOffset(10, 40),
        Size = UDim2.fromOffset(280, 252),
        BackgroundTransparency = 1,
    })
end
local Home, Settings = page(), page()

local homeTab, setTab
local function showTab(isHome)
    Home.Visible = isHome
    Settings.Visible = not isHome
    homeTab.BackgroundColor3 = isHome and BLUE or GREY
    setTab.BackgroundColor3 = isHome and GREY or BLUE
end
homeTab = button(Body, "หน้าหลัก", 10, 6, 137, 28, GREY, function() showTab(true) end)
setTab = button(Body, "ตั้งค่า", 153, 6, 137, 28, GREY, function() showTab(false) end)
showTab(true)

-- หน้าหลัก
local Status = text("TextLabel", Home, "พร้อมใช้งาน", 0, 0, 280, 36,
    Color3.fromRGB(29, 34, 45), 12)
local function setStatus(s)
    Status.Text = s
end

local Start
local function toggle()
    Flags.Auto = not Flags.Auto
    session = session + 1
    zoneDone = false
    Start.Text = Flags.Auto and "■  หยุดตกปลา" or "▶  เริ่มตกปลา"
    Start.BackgroundColor3 = Flags.Auto and RED or GREEN
    setStatus(Flags.Auto and "กำลังเริ่ม..." or ("หยุดแล้ว (ทำไป " .. round .. " รอบ)"))
end
Start = button(Home, "▶  เริ่มตกปลา", 0, 42, 280, 52, GREEN, toggle, 18)

caption(Home, "เลือกโซน", 100)
local zoneButtons = {}
local function selectZone(n)
    Flags.Zone = n
    zoneDone = false
    for i, b in ipairs(zoneButtons) do
        b.BackgroundColor3 = i == n and BLUE or GREY
    end
end
for i = 1, 8 do
    local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
    zoneButtons[i] = button(Home, tostring(i), col * 71, 120 + row * 40, 67, 34, GREY,
        function() selectZone(i) end, 15)
end
selectZone(Flags.Zone)

-- ตั้งค่า
local refreshers = {}
local presetButtons = {}
local function markPreset(n)
    for i, b in ipairs(presetButtons) do
        b.BackgroundColor3 = i == n and BLUE or GREY
    end
end

local presets = {
    { name = "ช้า", CastDelay = 3, ReelInterval = 0.25, Cooldown = 1.5 },
    { name = "ปกติ", CastDelay = 2.2, ReelInterval = 0.18, Cooldown = 1 },
    { name = "เร็ว", CastDelay = 1.8, ReelInterval = 0.14, Cooldown = 0.6 },
}
caption(Home, "ความเร็ว", 200)
for i, p in ipairs(presets) do
    presetButtons[i] = button(Home, p.name, (i - 1) * 95, 220, 90, 32, GREY, function()
        Flags.CastDelay = p.CastDelay
        Flags.ReelInterval = p.ReelInterval
        Flags.Cooldown = p.Cooldown
        for _, refresh in ipairs(refreshers) do refresh() end
        markPreset(i)
    end)
end
markPreset(2)

local function stepper(index, name, key, min, max, step, fmt)
    local row = box("Frame", Settings, 0, (index - 1) * 36, 280, 32,
        Color3.fromRGB(29, 35, 47))
    local label = text("TextLabel", row, name, 8, 0, 140, 32, GREY, 12)
    label.BackgroundTransparency = 1
    label.TextXAlignment = Enum.TextXAlignment.Left
    local value = text("TextLabel", row, "", 180, 0, 58, 32, GREY, 13)
    value.BackgroundTransparency = 1
    local function refresh()
        value.Text = string.format(fmt, Flags[key])
    end
    local function change(dir)
        local v = math.clamp(Flags[key] + step * dir, min, max)
        Flags[key] = math.floor(v * 100 + 0.5) / 100
        refresh()
        markPreset(0)
    end
    button(row, "−", 148, 2, 30, 28, GREY, function() change(-1) end, 18)
    button(row, "+", 248, 2, 30, 28, BLUE, function() change(1) end, 18)
    table.insert(refreshers, refresh)
    refresh()
end

stepper(1, "รอหลังเหวี่ยง (วิ)", "CastDelay", 0.5, 6, 0.1, "%.1f")
stepper(2, "ช่วงห่างการดึง (วิ)", "ReelInterval", 0.13, 0.6, 0.01, "%.2f")
stepper(3, "จำนวนครั้งที่ดึง", "MaxReel", 1, 30, 1, "%d")
stepper(4, "พักระหว่างรอบ (วิ)", "Cooldown", 0.2, 5, 0.1, "%.1f")

local function switch(y, name, key)
    local b
    local function paint()
        b.Text = name .. ": " .. (Flags[key] and "เปิด" or "ปิด")
        b.BackgroundColor3 = Flags[key] and GREEN or GREY
    end
    b = button(Settings, "", 0, y, 280, 32, GREY, function()
        Flags[key] = not Flags[key]
        if key == "AutoZone" then zoneDone = false end
        paint()
    end)
    paint()
end
switch(146, "เปลี่ยนโซนอัตโนมัติ", "AutoZone")
switch(182, "ส่ง reel(false) หลังดึงครบ", "ReelFalse")

-- ย่อ / ปิด
local MinButton
MinButton = button(Header, "—", 224, 6, 32, 28, GREY, function()
    Body.Visible = not Body.Visible
    Main.Size = UDim2.fromOffset(WIDTH, Body.Visible and HEIGHT or 40)
    MinButton.Text = Body.Visible and "—" or "+"
end)

function Hub.Stop()
    Hub.Running = false
    Flags.Auto = false
    for _, c in ipairs(Hub.Conns) do
        c:Disconnect()
    end
    Gui:Destroy()
end
button(Header, "X", 262, 6, 32, 28, RED, function() Hub.Stop() end)

-- ลากหน้าต่าง
local dragInput, dragStart, startPos
connect(Header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput, dragStart, startPos = input, input.Position, Main.Position
    end
end)
connect(UIS.InputChanged, function(input)
    if not dragInput then return end
    local mouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement
    if mouse or input == dragInput then
        local d = input.Position - dragStart
        Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
connect(UIS.InputEnded, function(input)
    if dragInput and (input == dragInput
        or input.UserInputType == dragInput.UserInputType) then
        dragInput = nil
    end
end)

-- กันหลุดเพราะ AFK
connect(LP.Idled, function()
    pcall(function()
        VUS:CaptureController()
        VUS:ClickButton2(Vector2.new(0, 0))
    end)
end)

---------------- ลูปตกปลา ----------------
local function fishOnce(id)
    if Flags.AutoZone and not zoneDone then
        zoneDone = true
        setStatus("กำลังไปโซน " .. Flags.Zone)
        act(id, "town", Flags.Zone)
        if not sleep(0.6, id) then return end
    end

    round = round + 1
    setStatus("รอบ " .. round .. " : เหวี่ยงเบ็ด")
    act(id, "cast")
    if not sleep(Flags.CastDelay, id) then return end

    for i = 1, Flags.MaxReel do
        setStatus("รอบ " .. round .. " : ดึง " .. i .. "/" .. Flags.MaxReel)
        act(id, "reel", true)
        if not sleep(Flags.ReelInterval, id) then return end
    end

    if Flags.ReelFalse then
        act(id, "reel", false)
    end

    setStatus("รอบ " .. round .. " : พัก")
    sleep(Flags.Cooldown, id)
end

task.spawn(function()
    while Hub.Running do
        if Flags.Auto then
            fishOnce(session)
        else
            task.wait(0.2)
        end
    end
end)

---------------- LOADING ----------------
task.spawn(function()
    Main.Visible = false

    local Load = box("Frame", Gui, 0, 0, 240, 90, DARK)
    Load.AnchorPoint = Vector2.new(0.5, 0.5)
    Load.Position = UDim2.fromScale(0.5, 0.5)

    local label = text("TextLabel", Load, "กำลังโหลด... 0%", 0, 14, 240, 30, DARK, 14)
    label.BackgroundTransparency = 1

    local track = box("Frame", Load, 20, 56, 200, 12, GREY)
    local bar = box("Frame", track, 0, 0, 0, 12, GREEN)

    local DURATION = 2 -- วินาที
    local start = os.clock()
    while Hub.Running do
        local p = math.min((os.clock() - start) / DURATION, 1)
        bar.Size = UDim2.fromScale(p, 1)
        label.Text = "กำลังโหลด... " .. math.floor(p * 100) .. "%"
        if p >= 1 then break end
        task.wait()
    end

    if Hub.Running then
        Load:Destroy()
        Main.Visible = true
    end
end)
