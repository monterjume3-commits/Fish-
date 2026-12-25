-- FishControls v2 | LocalScript for Roblox Studio
-- UI only: no remote calls or fishing automation.
local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("FishControlsV2")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "FishControlsV2"
gui.ResetOnSpawn = false
gui.Parent = pg
local function make(class, parent, props)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local dark = Color3.fromRGB(28,37,48)
local green = Color3.fromRGB(36,122,70)
local red = Color3.fromRGB(163,59,66)
local function round(obj)
    make("UICorner",obj,{CornerRadius=UDim.new(0,10)})
end
local function btn(parent,txt,x,y,w,h,color)
    local b=make("TextButton",parent,{Text=txt,Size=UDim2.fromOffset(w,h),
        Position=UDim2.fromOffset(x,y),BackgroundColor3=color,
        TextColor3=Color3.new(1,1,1),TextSize=16,Font=Enum.Font.GothamBold})
    round(b)
    return b
end
local dock=make("Frame",gui,{Size=UDim2.fromOffset(168,48),
    Position=UDim2.new(1,-12,0.5,0),AnchorPoint=Vector2.new(1,0.5),
    BackgroundTransparency=1})
local start=btn(dock,"เริ่ม",0,0,112,48,green)
local gear=btn(dock,"⚙",120,0,48,48,dark)
local panel=make("Frame",gui,{Size=UDim2.fromOffset(240,180),
    Position=UDim2.new(1,-12,0.5,-32),AnchorPoint=Vector2.new(1,1),
    BackgroundColor3=dark,Visible=false})
round(panel)
local function label(txt,y)
    return make("TextLabel",panel,{Text=txt,Position=UDim2.fromOffset(12,y),
        Size=UDim2.fromOffset(130,34),BackgroundTransparency=1,
        TextColor3=Color3.new(1,1,1),TextSize=14,Font=Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left})
end
label("ตั้งค่า",4)
local z,d=2,2.2
local zl=label("โซน: 2",42)
local dl=label("รอ: 2.2 s",84)
local c=Color3.fromRGB(65,77,90)
local zm=btn(panel,"−",146,42,36,34,c)
local zp=btn(panel,"+",190,42,36,34,c)
local dm=btn(panel,"−",146,84,36,34,c)
local dp=btn(panel,"+",190,84,36,34,c)
local close=btn(panel,"ปิด",12,132,216,36,c)
local running=false
start.Activated:Connect(function()
    running=not running
    start.Text=running and "หยุด" or "เริ่ม"
    start.BackgroundColor3=running and red or green
end)
gear.Activated:Connect(function() panel.Visible=not panel.Visible end)
close.Activated:Connect(function() panel.Visible=false end)
local function zone(n)
    z=math.clamp(z+n,1,8)
    zl.Text="โซน: "..z
end
local function delay(n)
    d=math.clamp(d+n,0.5,6)
    dl.Text=string.format("รอ: %.1f s",d)
end
zm.Activated:Connect(function() zone(-1) end)
zp.Activated:Connect(function() zone(1) end)
dm.Activated:Connect(function() delay(-0.1) end)
dp.Activated:Connect(function() delay(0.1) end)
