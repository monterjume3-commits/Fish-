-- Fish UI Diagnostic / Mobile UI
-- Standalone interface for a Roblox experience you own.
-- UI only: does not call RemoteEvents, automate fishing, or bypass game rules.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

if not player then
    warn("[Fish UI] LocalPlayer not available.")
    return
end

local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then
    warn("[Fish UI] PlayerGui not found.")
    return
end

-- Remove an older copy so rerunning the UI does not stack windows.
local old = playerGui:FindFirstChild("FishMobileUI")
if old then
    old:Destroy()
end

local function make(className, parent, properties)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    make("UICorner", parent, {
        CornerRadius = UDim.new(0, radius or 12)
    })
end

local function stroke(parent, color, transparency)
    make("UIStroke", parent, {
        Color = color or Color3.fromRGB(75, 91, 110),
        Thickness = 1,
        Transparency = transparency or 0.2
    })
end

local gui = make("ScreenGui", playerGui, {
    Name = "FishMobileUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 50
})

local palette = {
    background = Color3.fromRGB(22, 29, 39),
    panel = Color3.fromRGB(31, 41, 54),
    control = Color3.fromRGB(49, 63, 80),
    green = Color3.fromRGB(37, 135, 83),
    red = Color3.fromRGB(174, 62, 69),
    text = Color3.fromRGB(245, 247, 250),
    muted = Color3.fromRGB(170, 183, 198),
    accent = Color3.fromRGB(93, 160, 230)
}

local state = {
    running = false,
    settingsOpen = false,
    zone = 2,
    castDelay = 2.2,
    reelInterval = 0.18,
    maxReel = 14,
    cooldown = 1.0
}

local main = make("Frame", gui, {
    Name = "Main",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -14, 0.52, 0),
    Size = UDim2.fromOffset(250, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = palette.background,
    BorderSizePixel = 0
})
corner(main, 14)
stroke(main)

make("UIPadding", main, {
    PaddingTop = UDim.new(0, 12),
    PaddingBottom = UDim.new(0, 12),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12)
})

make("UIListLayout", main, {
    FillDirection = Enum.FillDirection.Vertical,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 8)
})

local header = make("TextLabel", main, {
    Name = "Header",
    LayoutOrder = 1,
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundTransparency = 1,
    Text = "FISH CONTROL",
    TextColor3 = palette.text,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left
})

local status = make("TextLabel", main, {
    Name = "Status",
    LayoutOrder = 2,
    Size = UDim2.new(1, 0, 0, 22),
    BackgroundTransparency = 1,
    Text = "สถานะ UI: พร้อมใช้งาน",
    TextColor3 = palette.muted,
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left
})

local actions = make("Frame", main, {
    LayoutOrder = 3,
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundTransparency = 1
})

local startButton = make("TextButton", actions, {
    Name = "StartStop",
    Size = UDim2.new(1, -54, 1, 0),
    Position = UDim2.fromOffset(0, 0),
    BackgroundColor3 = palette.green,
    BorderSizePixel = 0,
    Text = "▶  เริ่ม",
    TextColor3 = palette.text,
    Font = Enum.Font.GothamBold,
    TextSize = 15,
    AutoButtonColor = true
})
corner(startButton, 11)

local settingsButton = make("TextButton", actions, {
    Name = "Settings",
    Size = UDim2.fromOffset(46, 44),
    Position = UDim2.new(1, -46, 0, 0),
    BackgroundColor3 = palette.control,
    BorderSizePixel = 0,
    Text = "⚙",
    TextColor3 = palette.text,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    AutoButtonColor = true
})
corner(settingsButton, 11)

local settings = make("Frame", main, {
    Name = "SettingsPanel",
    LayoutOrder = 4,
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = palette.panel,
    BorderSizePixel = 0,
    Visible = false
})
corner(settings, 11)

make("UIPadding", settings, {
    PaddingTop = UDim.new(0, 10),
    PaddingBottom = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 10),
    PaddingRight = UDim.new(0, 10)
})
make("UIListLayout", settings, {
    FillDirection = Enum.FillDirection.Vertical,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 7)
})

local function settingRow(title, initialText, order)
    local row = make("Frame", settings, {
        LayoutOrder = order,
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1
    })
    local name = make("TextLabel", row, {
        Size = UDim2.new(1, -94, 1, 0),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = palette.text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    local value = make("TextLabel", row, {
        Position = UDim2.new(1, -92, 0, 0),
        Size = UDim2.fromOffset(34, 36),
        BackgroundTransparency = 1,
        Text = initialText,
        TextColor3 = palette.accent,
        Font = Enum.Font.GothamBold,
        TextSize = 13
    })
    local minus = make("TextButton", row, {
        Position = UDim2.new(1, -56, 0, 2),
        Size = UDim2.fromOffset(26, 32),
        BackgroundColor3 = palette.control,
        BorderSizePixel = 0,
        Text = "−",
        TextColor3 = palette.text,
        Font = Enum.Font.GothamBold,
        TextSize = 18
    })
    corner(minus, 7)
    local plus = make("TextButton", row, {
        Position = UDim2.new(1, -27, 0, 2),
        Size = UDim2.fromOffset(26, 32),
        BackgroundColor3 = palette.control,
        BorderSizePixel = 0,
        Text = "+",
        TextColor3 = palette.text,
        Font = Enum.Font.GothamBold,
        TextSize = 18
    })
    corner(plus, 7)
    return value, minus, plus
end

local zoneValue, zoneMinus, zonePlus = settingRow("โซน", "2", 1)
local delayValue, delayMinus, delayPlus = settingRow("รอหลัง Cast", "2.2s", 2)
local intervalValue, intervalMinus, intervalPlus = settingRow("ช่วง Reel", "0.18s", 3)
local countValue, countMinus, countPlus = settingRow("Reel / รอบ", "14", 4)
local cooldownValue, cooldownMinus, cooldownPlus = settingRow("พักระหว่างรอบ", "1.0s", 5)

local note = make("TextLabel", settings, {
    LayoutOrder = 6,
    Size = UDim2.new(1, 0, 0, 34),
    BackgroundTransparency = 1,
    Text = "หน้าจอนี้เป็น UI ตัวอย่าง ค่าที่ปรับยังไม่เชื่อมกับระบบเกม",
    TextColor3 = palette.muted,
    Font = Enum.Font.Gotham,
    TextSize = 10,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left
})

local closeButton = make("TextButton", settings, {
    LayoutOrder = 7,
    Size = UDim2.new(1, 0, 0, 32),
    BackgroundColor3 = palette.control,
    BorderSizePixel = 0,
    Text = "ปิดการตั้งค่า",
    TextColor3 = palette.text,
    Font = Enum.Font.GothamBold,
    TextSize = 12
})
corner(closeButton, 8)

local function refreshValues()
    zoneValue.Text = tostring(state.zone)
    delayValue.Text = string.format("%.1fs", state.castDelay)
    intervalValue.Text = string.format("%.2fs", state.reelInterval)
    countValue.Text = tostring(state.maxReel)
    cooldownValue.Text = string.format("%.1fs", state.cooldown)
end

local function bindAdjust(minus, plus, callback)
    minus.Activated:Connect(function() callback(-1) end)
    plus.Activated:Connect(function() callback(1) end)
end

bindAdjust(zoneMinus, zonePlus, function(step)
    state.zone = math.clamp(state.zone + step, 1, 8)
    refreshValues()
end)

bindAdjust(delayMinus, delayPlus, function(step)
    state.castDelay = math.clamp(
        math.floor((state.castDelay + step * 0.1) * 10 + 0.5) / 10,
        0.5, 6
    )
    refreshValues()
end)

bindAdjust(intervalMinus, intervalPlus, function(step)
    state.reelInterval = math.clamp(
        math.floor((state.reelInterval + step * 0.01) * 100 + 0.5) / 100,
        0.05, 0.6
    )
    refreshValues()
end)

bindAdjust(countMinus, countPlus, function(step)
    state.maxReel = math.clamp(state.maxReel + step, 1, 30)
    refreshValues()
end)

bindAdjust(cooldownMinus, cooldownPlus, function(step)
    state.cooldown = math.clamp(
        math.floor((state.cooldown + step * 0.1) * 10 + 0.5) / 10,
        0.2, 5
    )
    refreshValues()
end)

startButton.Activated:Connect(function()
    state.running = not state.running
    if state.running then
        startButton.Text = "■  หยุด"
        startButton.BackgroundColor3 = palette.red
        status.Text = "สถานะ UI: เปิดโหมดตัวอย่าง"
    else
        startButton.Text = "▶  เริ่ม"
        startButton.BackgroundColor3 = palette.green
        status.Text = "สถานะ UI: หยุดแล้ว"
    end
end)

settingsButton.Activated:Connect(function()
    state.settingsOpen = not state.settingsOpen
    settings.Visible = state.settingsOpen
end)

closeButton.Activated:Connect(function()
    state.settingsOpen = false
    settings.Visible = false
end)

-- Drag the panel using its header; touch and mouse are supported.
local dragging = false
local dragInput
local dragStart
local startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

refreshValues()
print("[Fish UI] Loaded successfully. UI only; no game remotes are called.")
