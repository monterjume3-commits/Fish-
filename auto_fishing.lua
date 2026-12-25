-- 2K | ซอยนี้มีผีบุก — Auto Fishing (act: town / cast / reel)
if getgenv().TwoK then pcall(getgenv().TwoK.Stop) end

local Players = game:GetService("Players")
local LP      = Players.LocalPlayer
local RS      = game:GetService("ReplicatedStorage")
local VUS     = game:GetService("VirtualUser")

local Net = RS:WaitForChild("Net")
local Act = Net:WaitForChild("Act")   -- RemoteEvent: client -> server

local Hub = { Running = true, Flags = {}, Conns = {}, zoneDone = false }
getgenv().TwoK = Hub

Hub.Flags = {
	Auto         = false,
	AutoZone     = true,
	Zone         = 2,      -- โซนตกปลา
	CastDelay    = 2.2,    -- รอหลัง cast ก่อนเริ่ม reel
	ReelInterval = 0.18,   -- ระยะห่างการส่ง reel(true)
	MaxReel      = 14,     -- จำนวน reel ต่อรอบ
	Cooldown     = 1.0,    -- พักระหว่างรอบ
	Guard        = 8,      -- rate limit (calls/วินาที)
	ReelFalse    = false,  -- ส่ง reel=false ท้ายรอบ (ปลดสถานะค้าง)
	Sniff        = false,  -- log outgoing Act args
}

-- ===== rate limit =====
local calls = {}
local function allow()
	local now = os.clock()
	for i = #calls, 1, -1 do
		if now - calls[i] > 1 then table.remove(calls, i) end
	end
	if #calls >= Hub.Flags.Guard then return false end
	calls[#calls + 1] = now
	return true
end

local function act(...)
	if not allow() then return false end
	local args = table.pack(...)
	return (pcall(function()
		Act:FireServer(table.unpack(args, 1, args.n))
	end))
end

-- ===== optional sniffer (ยืนยัน arg ของ remote) =====
if hookmetamethod then
	local oldNC
	oldNC = hookmetamethod(game, "__namecall", function(self, ...)
		if not checkcaller() and self == Act and Hub.Flags.Sniff then
			local m = getnamecallmethod()
			if m == "FireServer" or m == "InvokeServer" then
				local args = table.pack(...)
				print("[2K Sniff] Act:" .. m, table.unpack(args, 1, args.n))
			end
		end
		return oldNC(self, ...)
	end)
end

-- ===== UI (2K Prism) =====
local UI = loadstring(game:HttpGet("https://ai.zeinstore.xyz/prism.luau"))()
Hub.UI = UI
UI:SetTitle("2K | ซอยนี้มีผีบุก — Auto Fish")

function Hub.Stop()
	Hub.Running = false
	Hub.Flags.Auto = false
	for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
	pcall(function() UI:Destroy() end)
end

local F = UI:Tab("FISH")
local S = F:Section("AUTO FISHING")

S:Toggle({ Name = "Auto ตกปลา", Desc = "cast -> รอ -> reel(true) วนซ้ำ", Default = false,
	Callback = function(v) Hub.Flags.Auto = v; Hub.zoneDone = false end })

S:Toggle({ Name = "เข้าโซนตกปลาอัตโนมัติ", Desc = "ยิง act('town', Zone) ก่อนเริ่ม", Default = true,
	Callback = function(v) Hub.Flags.AutoZone = v end })

S:Slider({ Name = "Zone", Min = 1, Max = 8, Step = 1, Default = 2,
	Callback = function(v) Hub.Flags.Zone = v end })

S:Slider({ Name = "รอหลัง cast", Min = 0.5, Max = 6, Step = 0.1, Default = 2.2, Suffix = "s",
	Callback = function(v) Hub.Flags.CastDelay = v end })

S:Slider({ Name = "ระยะส่ง reel", Min = 0.05, Max = 0.6, Step = 0.01, Default = 0.18, Suffix = "s",
	Callback = function(v) Hub.Flags.ReelInterval = v end })

S:Slider({ Name = "จำนวน reel / รอบ", Min = 1, Max = 30, Step = 1, Default = 14,
	Callback = function(v) Hub.Flags.MaxReel = v end })

S:Slider({ Name = "พักระหว่างรอบ", Min = 0.2, Max = 5, Step = 0.1, Default = 1.0, Suffix = "s",
	Callback = function(v) Hub.Flags.Cooldown = v end })

S:Slider({ Name = "Rate limit", Min = 2, Max = 20, Step = 1, Default = 8, Suffix = "/s",
	Callback = function(v) Hub.Flags.Guard = v end })

S:Toggle({ Name = "ส่ง reel=false ท้ายรอบ", Desc = "กันสถานะค้าง/ถูก cancel", Default = false,
	Callback = function(v) Hub.Flags.ReelFalse = v end })

S:Toggle({ Name = "Sniff Act (log console)", Default = false,
	Callback = function(v) Hub.Flags.Sniff = v end })

S:Button({ Name = "Cast 1 ครั้ง", Callback = function()
	act("cast"); UI:Notify({ Title = "Cast", Text = "ส่ง act('cast')", Duration = 2 })
end })

S:Button({ Name = "Reel(true) 1 ครั้ง", Callback = function()
	act("reel", true); UI:Notify({ Title = "Reel", Text = "ส่ง act('reel', true)", Duration = 2 })
end })

S:Label("โซนตกปลา = 2 • ต้องมีเหยื่อ (bait) และช่องว่างในกระเป๋าปลา")

-- ===== anti-afk =====
Hub.Conns[#Hub.Conns + 1] = LP.Idled:Connect(function()
	pcall(function()
		VUS:CaptureController()
		VUS:ClickButton2(Vector2.new(0, 0))
	end)
end)

-- ===== main loop =====
task.spawn(function()
	local n = 0
	while Hub.Running do
		if Hub.Flags.Auto then
			if Hub.Flags.AutoZone and not Hub.zoneDone then
				Hub.zoneDone = true
				act("town", Hub.Flags.Zone)
				task.wait(0.6)
			end
			if Hub.Running and Hub.Flags.Auto then
				n = n + 1
				pcall(function() UI:SetStatus(("รอบ #%d: cast"):format(n)) end)
				act("cast")
				task.wait(Hub.Flags.CastDelay)
				for _ = 1, Hub.Flags.MaxReel do
					if not Hub.Flags.Auto or not Hub.Running then break end
					act("reel", true)
					task.wait(Hub.Flags.ReelInterval)
				end
				if Hub.Flags.ReelFalse then act("reel", false) end
				pcall(function() UI:SetStatus(("รอบ #%d: พัก"):format(n)) end)
				task.wait(Hub.Flags.Cooldown)
			end
		else
			Hub.zoneDone = false
			task.wait(0.2)
		end
	end
end)

UI:AddSettingsTab()
UI:Toggle(true)