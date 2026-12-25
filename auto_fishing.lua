-- 2K AUTO FISH | Custom Mobile UI
if getgenv().TwoK then
    pcall(getgenv().TwoK.Stop)
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local VUS = game:GetService("VirtualUser")
local UIS = game:GetService("UserInputService")

local LP = Players.LocalPlayer
local Net = RS:WaitForChild("Net")
local Act = Net:WaitForChild("Act")

local Hub = {
    Running = true,
    Flags = {
        Auto = false,
        AutoZone = true,
        Zone = 2,
        CastDelay = 2.2,
        ReelInterval = 0.18,
        MaxReel = 14,
        Cooldown = 1,
        Guard = 8,
        ReelFalse = false
    },
    Conns = {},
    zoneDone = false
}

getgenv().TwoK = Hub

-- Rate limiter
local calls = {}

local function allow()
    local now = os.clock()

    for i = #calls, 1, -1 do
        if now - calls[i] > 1 then
            table.remove(calls, i)
        end
    end

    if #calls >= Hub.Flags.Guard then
        return false
    end

    table.insert(calls, now)
    return true
end

local function act(...)
    if not allow() then return false end

    local args = table.pack(...)

    return pcall(function()
        Act:FireServer(table.unpack(args, 1, args.n))
    end)
end

-- Remove previous GUI
pcall(function()
    local old = LP:FindFirstChildOfClass("PlayerGui")
        :FindFirstChild("TwoKCustomFishing")
    if old then old:Destroy() end
end)

-- GUI
local PlayerGui = LP:WaitForChild("PlayerGui")

local Gui = Instance.new("ScreenGui")
Gui.Name = "TwoKCustomFishing"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 330, 0, 420)
Main.Position = UDim2.new(0.5, -165, 0.5, -210)
Main.BackgroundColor3 = Color3.fromRGB(19, 22, 30)
Main.BorderSizePixel = 0
Main.Parent = Gui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 12)
MainCorner.Parent = Main

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(65, 85, 115)
Stroke.Thickness = 1.3
Stroke.Parent = Main

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 43)
Header.BackgroundColor3 = Color3.fromRGB(29, 37, 52)
Header.BorderSizePixel = 0
Header.Parent = Main

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 12)
HeaderCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -95, 1, 0)
Title.Position = UDim2.new(0, 13, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "2K  /  AUTO FISH"
Title.TextColor3 = Color3.fromRGB(235, 242, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 15
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local function makeButton(parent, text, size, position, color)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = position
    b.BackgroundColor3 = color or Color3.fromRGB(48, 59, 78)
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = Color3.fromRGB(245, 247, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.AutoButtonColor = true
    b.Parent = parent

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 7)
    c.Parent = b

    return b
end

local MinButton = makeButton(
    Header, "—",
    UDim2.new(0, 32, 0, 29),
    UDim2.new(1, -75, 0, 7)
)

local CloseButton = makeButton(
    Header, "X",
    UDim2.new(0, 32, 0, 29),
    UDim2.new(1, -38, 0, 7),
    Color3.fromRGB(155, 54, 60)
)

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -20, 0, 28)
Status.Position = UDim2.new(0, 10, 0, 49)
Status.BackgroundColor3 = Color3.fromRGB(29, 34, 45)
Status.BorderSizePixel = 0
Status.Text = "สถานะ: หยุดทำงาน"
Status.TextColor3 = Color3.fromRGB(190, 205, 225)
Status.Font = Enum.Font.Gotham
Status.TextSize = 12
Status.Parent = Main

local StatusCorner = Instance.new("UICorner")
StatusCorner.CornerRadius = UDim.new(0, 6)
StatusCorner.Parent = Status

local Scroll = Instance.new("ScrollingFrame")
Scroll.Size = UDim2.new(1, -20, 1, -91)
Scroll.Position = UDim2.new(0, 10, 0, 85)
Scroll.BackgroundTransparency = 1
Scroll.BorderSizePixel = 0
Scroll.ScrollBarThickness = 4
Scroll.ScrollBarImageColor3 = Color3.fromRGB(95, 120, 155)
Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
Scroll.Parent = Main

local Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0, 8)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Scroll

local Padding = Instance.new("UIPadding")
Padding.PaddingTop = UDim.new(0, 4)
Padding.PaddingBottom = UDim.new(0, 8)
Padding.Parent = Scroll

local function makeLabel(text, height)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, height or 25)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(155, 177, 205)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = Scroll
    return label
end

local function makeAction(text, color, callback)
    local b = makeButton(
        Scroll,
        text,
        UDim2.new(1, 0, 0, 39),
        UDim2.new(0, 0, 0, 0),
        color
    )
    b.MouseButton1Click:Connect(callback)
    return b
end

local function setStatus(text)
    Status.Text = "สถานะ: " .. tostring(text)
end

local function refreshStartButton()
    if Hub.Flags.Auto then
        StartButton.Text = "หยุดตกปลา"
        StartButton.BackgroundColor3 = Color3.fromRGB(155, 54, 60)
    else
        StartButton.Text = "เริ่มตกปลา"
        StartButton.BackgroundColor3 = Color3.fromRGB(35, 135, 91)
    end
end

makeLabel("ควบคุมระบบ")

StartButton = makeAction(
    "เริ่มตกปลา",
    Color3.fromRGB(35, 135, 91),
    function()
        Hub.Flags.Auto = not Hub.Flags.Auto
        Hub.zoneDone = false
        refreshStartButton()
        setStatus(Hub.Flags.Auto and "กำลังทำงาน" or "หยุดทำงาน")
    end
)

makeLabel("ตั้งค่าการตกปลา")

local ZoneButton
ZoneButton = makeAction("", Color3.fromRGB(48, 70, 100), function()
    Hub.Flags.AutoZone = not Hub.Flags.AutoZone
    Hub.zoneDone = false
    ZoneButton.Text = "เปลี่ยนโซนอัตโนมัติ: "
        .. (Hub.Flags.AutoZone and "เปิด" or "ปิด")
end)

ZoneButton.Text = "เปลี่ยนโซอัตโนมัติ: เปิด"

local function makeSetting(name, key, min, max, step, format)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 42)
    row.BackgroundColor3 = Color3.fromRGB(29, 35, 47)
    row.BorderSizePixel = 0
    row.Parent = Scroll

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = row

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -120, 1, 0)
    label.Position = UDim2.new(0, 9, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = name
    label.TextColor3 = Color3.fromRGB(220, 228, 240)
    label.Font = Enum.Font.Gotham
    label.TextSize = 11
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row

    local value = Instance.new("TextLabel")
    value.Size = UDim2.new(0, 48, 1, 0)
    value.Position = UDim2.new(1, -103, 0, 0)
    value.BackgroundTransparency = 1
    value.TextColor3 = Color3.fromRGB(110, 205, 255)
    value.Font = Enum.Font.GothamBold
    value.TextSize = 12
    value.Parent = row

    local minus = makeButton(
        row, "-",
        UDim2.new(0, 25, 0, 27),
        UDim2.new(1, -54, 0, 7)
    )

    local plus = makeButton(
        row, "+",
        UDim2.new(0, 25, 0, 27),
        UDim2.new(1, -27, 0, 7),
        Color3.fromRGB(45, 105, 145)
    )

    local function update()
        value.Text = format(Hub.Flags[key])
    end

    local function change(direction)
        local nextValue = Hub.Flags[key] + step * direction
        nextValue = math.max(min, math.min(max, nextValue))

        if step >= 1 then
            nextValue = math.floor(nextValue + 0.5)
        else
            nextValue = math.floor(nextValue * 100 + 0.5) / 100
        end

        Hub.Flags[key] = nextValue

        if key == "Zone" then
            Hub.zoneDone = false
        end

        update()
    end

    minus.MouseButton1Click:Connect(function()
        change(-1)
    end)

    plus.MouseButton1Click:Connect(function()
        change(1)
    end)

    update()
end

makeSetting("โซนตกปลา", "Zone", 1, 8, 1, function(v)
    return tostring(v)
end)

makeSetting("เวลารอหลัง Cast", "CastDelay", 0.5, 6, 0.1, function(v)
    return string.format("%.1fs", v)
end)

makeSetting("ความเร็ว Reel", "ReelInterval", 0.05, 0.6, 0.01, function(v)
    return string.format("%.2fs", v)
end)

makeSetting("จำนวน Reel", "MaxReel", 1, 30, 1, function(v)
    return tostring(v)
end)

makeSetting("เวลาพักระหว่างรอบ", "Cooldown", 0.2, 5, 0.1, function(v)
    return string.format("%.1fs", v)
end)

Hub.UI = {
    SetStatus = setStatus,
    Destroy = function()
        if Gui then Gui:Destroy() end
    end
}

function Hub.Stop()
    Hub.Running = false
    Hub.Flags.Auto = false

    for _, connection in ipairs(Hub.Conns) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    pcall(function()
        Gui:Destroy()
    end)
end

-- Minimize / Restore
local minimized = false
local oldSize = Main.Size

MinButton.MouseButton1Click:Connect(function()
    minimized = not minimized

    if minimized then
        Scroll.Visible = false
        Status.Visible = false
        Main.Size = UDim2.new(0, 330, 0, 43)
        MinButton.Text = "+"
    else
        Scroll.Visible = true
        Status.Visible = true
        Main.Size = oldSize
        MinButton.Text = "—"
    end
end)

CloseButton.MouseButton1Click:Connect(function()
    Hub.Stop()
end)

-- Drag window (touch + mouse)
local dragging = false
local dragStart
local startPosition
local dragInput

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = Main.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

Header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UIS.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart

        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

-- Anti AFK
Hub.Conns[#Hub.Conns + 1] = LP.Idled:Connect(function()
    pcall(function()
        VUS:CaptureController()
        VUS:ClickButton2(Vector2.new(0, 0))
    end)
end)

-- Main fishing loop
task.spawn(function()
    local round = 0

    while Hub.Running do
        if Hub.Flags.Auto then
            if Hub.Flags.AutoZone and not Hub.zoneDone then
                Hub.zoneDone = true
                setStatus("กำลังเปลี่ยนโซน")
                act("town", Hub.Flags.Zone)
                task.wait(0.6)
            end

            if Hub.Running and Hub.Flags.Auto then
                round = round + 1
                setStatus("รอบ #" .. round .. " : Cast")

                act("cast")
                task.wait(Hub.Flags.CastDelay)

                for i = 1, Hub.Flags.MaxReel do
                    if not Hub.Flags.Auto or not Hub.Running then
                        break
                    end

                    act("reel", true)
                    task.wait(Hub.Flags.ReelInterval)
                end

                if Hub.Flags.ReelFalse then
                    act("reel", false)
                end

                if Hub.Flags.Auto then
                    setStatus("รอบ #" .. round .. " : พัก")
                end

                task.wait(Hub.Flags.Cooldown)
            end
        else
            Hub.zoneDone = false
            task.wait(0.2)
        end
    end
end)

setStatus("พร้อมใช้งาน")
