-- UI only: LocalScript in StarterPlayerScripts (Roblox Studio)
local player = game:GetService('Players').LocalPlayer
local gui = Instance.new('ScreenGui')
gui.Name = 'FishControls'
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild('PlayerGui')
local function make(class, parent, props)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function round(obj) make('UICorner',obj,{CornerRadius=UDim.new(0,12)}) end
local function button(parent, text, size, pos, color)
    local b = make('TextButton',parent,{Size=size,Position=pos,BackgroundColor3=color,Text=text,TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextSize=16})
    round(b)
    return b
end
local green=Color3.fromRGB(36,122,70)
local red=Color3.fromRGB(163,59,66)
local dark=Color3.fromRGB(28,37,48)
local gray=Color3.fromRGB(65,77,90)
local start=button(gui,'▶ เริ่ม',UDim2.fromOffset(112,48),UDim2.new(1,-176,0.5,0),green)
local gear=button(gui,'⚙',UDim2.fromOffset(48,48),UDim2.new(1,-56,0.5,0),dark)
local panel=make('Frame',gui,{Size=UDim2.fromOffset(240,190),Position=UDim2.new(1,-12,0.5,-8),AnchorPoint=Vector2.new(1,1),BackgroundColor3=dark,Visible=false})
round(panel)
local function label(text,y,h)
    return make('TextLabel',panel,{Size=UDim2.new(1,-24,0,h),Position=UDim2.fromOffset(12,y),BackgroundTransparency=1,Text=text,TextColor3=Color3.new(1,1,1),Font=Enum.Font.Gotham,TextSize=15,TextXAlignment=Enum.TextXAlignment.Left})
end
label('ตั้งค่า Auto Fish',8,28)
local zoneLabel=label('โซน: 2',42,34)
local delayLabel=label('รอหลัง Cast: 2.2 s',88,28)
local zone,delay=2,2.2
local minus=button(panel,'−',UDim2.fromOffset(36,34),UDim2.fromOffset(148,42),gray)
local plus=button(panel,'+',UDim2.fromOffset(36,34),UDim2.fromOffset(192,42),gray)
local less=button(panel,'− 0.1',UDim2.fromOffset(100,34),UDim2.fromOffset(12,122),gray)
local more=button(panel,'+ 0.1',UDim2.fromOffset(100,34),UDim2.fromOffset(128,122),gray)
local close=button(panel,'ปิด',UDim2.fromOffset(216,26),UDim2.fromOffset(12,158),gray)
local running=false
start.Activated:Connect(function()
    running=not running
    start.Text=running and '■ หยุด' or '▶ เริ่ม'
    start.BackgroundColor3=running and red or green
end)
gear.Activated:Connect(function() panel.Visible=not panel.Visible end)
close.Activated:Connect(function() panel.Visible=false end)
local function changeZone(n)
    zone=math.clamp(zone+n,1,8)
    zoneLabel.Text='โซน: '..zone
end
local function changeDelay(n)
    delay=math.clamp(delay+n,0.5,6)
    delayLabel.Text=string.format('รอหลัง Cast: %.1f s',delay)
end
minus.Activated:Connect(function() changeZone(-1) end)
plus.Activated:Connect(function() changeZone(1) end)
less.Activated:Connect(function() changeDelay(-0.1) end)
more.Activated:Connect(function() changeDelay(0.1) end)
