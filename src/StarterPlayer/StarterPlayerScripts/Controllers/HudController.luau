local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local ClassConfig = require(ReplicatedStorage.Configs.ClassConfig)
local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)

local HudController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local state: Folder

local function safeFont(weight: Enum.FontWeight): Font
	for _, family in ipairs({
		"rbxasset://fonts/families/BuilderSans.json",
		"rbxasset://fonts/families/GothamSSm.json",
		"rbxasset://fonts/families/SourceSansPro.json",
	}) do
		local ok, font = pcall(function()
			return Font.new(family, weight)
		end)
		if ok then
			return font
		end
	end
	return Font.fromEnum(Enum.Font.Gotham)
end

local FONT = safeFont(Enum.FontWeight.Medium)
local FONT_BOLD = safeFont(Enum.FontWeight.Bold)

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, transparency: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Transparency = transparency
	s.Thickness = 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function label(parent, name, text, size, pos, bold, textSize)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.FontFace = if bold then FONT_BOLD else FONT
	t.Text = text
	t.TextColor3 = Color3.fromRGB(236, 228, 210)
	t.TextSize = textSize or 16
	t.TextScaled = false
	t.TextWrapped = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextYAlignment = Enum.TextYAlignment.Center
	t.Parent = parent
	return t
end

local function setShown(frame: GuiObject, shown: boolean)
	frame.Visible = shown
	local shadow = frame:FindFirstChild("Drop")
	if shadow and shadow:IsA("GuiObject") then
		shadow.Visible = shown
	end
end

local function panel(parent, name, size, pos)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = Color3.fromRGB(16, 18, 20)
	f.BackgroundTransparency = 0.42
	f.BorderSizePixel = 0
	f.ClipsDescendants = false
	f.Parent = parent
	corner(f, 18)
	stroke(f, Color3.fromRGB(214, 196, 150), 0.62)

	local shadow = Instance.new("Frame")
	shadow.Name = "Drop"
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.72
	shadow.BorderSizePixel = 0
	shadow.Size = UDim2.new(1, 10, 1, 10)
	shadow.Position = UDim2.fromOffset(-5, 4)
	shadow.ZIndex = 0
	shadow.Parent = f
	corner(shadow, 20)

	local wash = Instance.new("Frame")
	wash.Name = "Wash"
	wash.BackgroundColor3 = Color3.fromRGB(28, 32, 34)
	wash.BackgroundTransparency = 0.55
	wash.BorderSizePixel = 0
	wash.Size = UDim2.fromScale(1, 1)
	wash.ZIndex = 1
	wash.Parent = f
	corner(wash, 18)
	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 0.55),
	})
	grad.Rotation = 90
	grad.Parent = wash

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.BackgroundColor3 = Color3.fromRGB(196, 168, 104)
	accent.BackgroundTransparency = 0.25
	accent.BorderSizePixel = 0
	accent.Size = UDim2.new(0, 3, 1, -18)
	accent.Position = UDim2.fromOffset(8, 9)
	accent.ZIndex = 2
	accent.Parent = f
	corner(accent, 2)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 18)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = f
	return f
end

local function button(parent, name, text, size, pos, color)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.22
	b.TextColor3 = Color3.fromRGB(240, 234, 220)
	b.FontFace = FONT_BOLD
	b.Text = text
	b.TextSize = 16
	b.TextScaled = false
	b.AutoButtonColor = true
	b.ZIndex = 3
	b.Parent = parent
	corner(b, 12)
	stroke(b, Color3.fromRGB(226, 208, 160), 0.5)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = b
	return b
end

local function meter(parent, name, y, color)
	local wrap = Instance.new("Frame")
	wrap.Name = name
	wrap.BackgroundTransparency = 1
	wrap.Size = UDim2.new(1, 0, 0, 24)
	wrap.Position = UDim2.fromOffset(0, y)
	wrap.ZIndex = 3
	wrap.Parent = parent
	label(wrap, "Caption", name, UDim2.new(0.32, 0, 1, 0), UDim2.fromScale(0, 0), false, 14)
	local barBg = Instance.new("Frame")
	barBg.Name = "Bg"
	barBg.BackgroundColor3 = Color3.fromRGB(10, 12, 14)
	barBg.BackgroundTransparency = 0.35
	barBg.BorderSizePixel = 0
	barBg.Size = UDim2.new(0.44, 0, 0, 8)
	barBg.Position = UDim2.new(0.34, 0, 0.5, -4)
	barBg.ZIndex = 3
	barBg.Parent = wrap
	corner(barBg, 4)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BackgroundTransparency = 0.08
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = 4
	fill.Parent = barBg
	corner(fill, 4)
	label(wrap, "Value", "0", UDim2.new(0.2, 0, 1, 0), UDim2.new(0.8, 0, 0, 0), true, 14)
	return wrap
end

local function setMeter(wrap: Frame, value: number, maxValue: number, text: string?)
	local fill = wrap.Bg.Fill
	local ratio = math.clamp(value / math.max(1, maxValue), 0, 1)
	TweenService:Create(fill, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(ratio, 1),
	}):Play()
	wrap.Value.Text = text or tostring(math.floor(value))
end

local function owns(classId: string): boolean
	local owned = tostring(player:GetAttribute("OwnedClasses") or "Hauler")
	return string.find("," .. owned .. ",", "," .. classId .. ",", 1, true) ~= nil
end

local function setWorldLabelsHidden(hidden: boolean)
	for _, inst in ipairs(Workspace:GetDescendants()) do
		if inst:IsA("BillboardGui") then
			inst.Enabled = not hidden
		end
	end
end

function HudController.start()
	state = ReplicatedStorage:WaitForChild("RunState") :: Folder
	gui = Instance.new("ScreenGui")
	gui.Name = "SubsidenceHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 8
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	local topInset = 8
	pcall(function()
		topInset = math.max(8, GuiService:GetGuiInset().Y > 0 and 8 or 12)
	end)

	local top = panel(gui, "Top", UDim2.fromOffset(390, 86), UDim2.new(0.5, -195, 0, topInset))
	label(top, "Title", "SUBSIDENCE 999", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 0), true, 18).TextColor3 = Color3.fromRGB(226, 206, 154)
	label(top, "Phase", "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 24), false, 15)
	label(top, "Timer", "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 44), true, 15)

	local left = panel(gui, "Rig", UDim2.fromOffset(250, 150), UDim2.new(0, 12, 1, -168))
	label(left, "Head", "THE RIG", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 0), true, 14)
	meter(left, "电量", 22, Color3.fromRGB(120, 196, 150))
	meter(left, "承重", 48, Color3.fromRGB(214, 176, 86))
	meter(left, "缆绳", 74, Color3.fromRGB(196, 92, 72))
	meter(left, "稳定", 100, Color3.fromRGB(120, 168, 196))

	local right = panel(gui, "Raid", UDim2.fromOffset(220, 108), UDim2.new(1, -232, 0, topInset))
	label(right, "Points", "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 0), true, 15)
	label(right, "Exits", "", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 22), false, 14)
	label(right, "Carry", "", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 40), false, 14)
	label(right, "Class", "", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 58), false, 14)

	local msg = label(gui, "Message", "", UDim2.new(0.62, 0, 0, 24), UDim2.new(0.19, 0, 1, -196), false, 15)
	msg.TextXAlignment = Enum.TextXAlignment.Center
	msg.TextColor3 = Color3.fromRGB(236, 226, 196)
	msg.TextStrokeTransparency = 0.45

	local shopBtn = button(gui, "ShopOpen", "职业商店", UDim2.fromOffset(120, 40), UDim2.new(1, -232, 0, topInset + 116), Color3.fromRGB(42, 52, 48))

	local room = panel(gui, "Room", UDim2.fromOffset(320, 236), UDim2.new(0.5, -160, 1, -252))
	setShown(room, false)
	label(room, "Head", "房间", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 0), true, 18).TextXAlignment = Enum.TextXAlignment.Center
	label(room, "Body", "", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 26), false, 14).TextXAlignment = Enum.TextXAlignment.Center
	local capLabel = label(room, "Cap", "人数", UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 70), false, 13)
	capLabel.TextXAlignment = Enum.TextXAlignment.Center
	for i = 1, 4 do
		local cap = button(room, "Cap" .. i, tostring(i), UDim2.fromOffset(54, 36), UDim2.fromOffset((i - 1) * 70, 90), Color3.fromRGB(36, 48, 46))
		cap.MouseButton1Click:Connect(function()
			Net.event("RoomCapacity"):FireServer(i)
		end)
	end
	local startBtn = button(room, "Start", "开始下潜", UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 136), Color3.fromRGB(46, 78, 62))
	local leaveBtn = button(room, "Leave", "离开房间", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 180), Color3.fromRGB(72, 42, 38))
	startBtn.MouseButton1Click:Connect(function()
		Net.event("RoomStart"):FireServer()
	end)
	leaveBtn.MouseButton1Click:Connect(function()
		Net.event("RoomLeave"):FireServer()
	end)

	local shop = panel(gui, "Shop", UDim2.fromOffset(340, 300), UDim2.new(0.5, -170, 0.5, -150))
	setShown(shop, false)
	label(shop, "Head", "职业商店", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 0), true, 18).TextXAlignment = Enum.TextXAlignment.Center
	local shopNote = label(shop, "Note", "", UDim2.new(1, 0, 0, 32), UDim2.fromOffset(0, 26), false, 14)
	shopNote.TextXAlignment = Enum.TextXAlignment.Center
	for index, classId in ipairs(ClassConfig.Order) do
		local info = ClassConfig.get(classId)
		local price = EconomyConfig.priceOf(classId)
		local row = button(shop, "Buy_" .. classId, info.nameZh, UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 64 + (index - 1) * 44), Color3.fromRGB(34, 40, 42))
		row:SetAttribute("ClassId", classId)
		row:SetAttribute("Price", price)
		row.MouseButton1Click:Connect(function()
			if owns(classId) then
				Net.event("SelectClass"):FireServer(classId)
			else
				Net.event("BuyClass"):FireServer(classId)
			end
		end)
	end
	local closeShop = button(shop, "Close", "关闭", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 244), Color3.fromRGB(52, 44, 40))
	shopBtn.MouseButton1Click:Connect(function()
		setShown(shop, not shop.Visible)
		setWorldLabelsHidden(shop.Visible or room.Visible)
	end)
	closeShop.MouseButton1Click:Connect(function()
		setShown(shop, false)
		setWorldLabelsHidden(room.Visible)
	end)

	local overlay = panel(gui, "Overlay", UDim2.fromOffset(400, 236), UDim2.new(0.5, -200, 0.5, -118))
	setShown(overlay, false)
	label(overlay, "Head", "", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 4), true, 20).TextXAlignment = Enum.TextXAlignment.Center
	label(overlay, "Body", "", UDim2.new(1, 0, 0, 96), UDim2.fromOffset(0, 40), false, 15).TextXAlignment = Enum.TextXAlignment.Center
	local btnA = button(overlay, "Primary", "", UDim2.new(0.78, 0, 0, 38), UDim2.new(0.11, 0, 1, -92), Color3.fromRGB(46, 72, 62))
	local btnB = button(overlay, "Secondary", "", UDim2.new(0.78, 0, 0, 36), UDim2.new(0.11, 0, 1, -46), Color3.fromRGB(62, 42, 38))

	btnA.MouseButton1Click:Connect(function()
		local phase = tostring(state:GetAttribute("Phase"))
		if phase == "Interfloor" then
			Net.event("ChooseContinue"):FireServer(true)
		elseif phase == "Results" then
			Net.event("ReturnLobby"):FireServer()
		end
	end)
	btnB.MouseButton1Click:Connect(function()
		if tostring(state:GetAttribute("Phase")) == "Interfloor" then
			Net.event("ChooseContinue"):FireServer(false)
		end
	end)

	local function layout()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local phone = view.X < 900 or view.Y < 520
		if phone then
			top.Size = UDim2.fromOffset(250, 72)
			top.Position = UDim2.new(0.5, -125, 0, 6)
			right.Size = UDim2.fromOffset(168, 92)
			right.Position = UDim2.new(1, -180, 0, 6)
			left.Size = UDim2.fromOffset(196, 128)
			left.Position = UDim2.new(0, 8, 1, -250)
			shopBtn.Position = UDim2.new(0, 8, 0, 84)
			room.Size = UDim2.fromOffset(280, 220)
			room.Position = UDim2.new(0.5, -140, 1, -236)
			shop.Size = UDim2.fromOffset(300, 280)
			shop.Position = UDim2.new(0.5, -150, 0.5, -140)
			overlay.Size = UDim2.fromOffset(300, 220)
			overlay.Position = UDim2.new(0.5, -150, 0.5, -110)
			msg.Position = UDim2.new(0.18, 0, 0, 82)
			msg.Size = UDim2.new(0.64, 0, 0, 22)
		else
			top.Size = UDim2.fromOffset(390, 86)
			top.Position = UDim2.new(0.5, -195, 0, topInset)
			right.Size = UDim2.fromOffset(220, 108)
			right.Position = UDim2.new(1, -232, 0, topInset)
			left.Size = UDim2.fromOffset(250, 150)
			left.Position = UDim2.new(0, 12, 1, -168)
			shopBtn.Position = UDim2.new(1, -232, 0, topInset + 116)
			room.Size = UDim2.fromOffset(320, 236)
			room.Position = UDim2.new(1, -340, 1, -252)
			shop.Size = UDim2.fromOffset(340, 300)
			shop.Position = UDim2.new(0.5, -170, 0.5, -150)
			overlay.Size = UDim2.fromOffset(400, 236)
			overlay.Position = UDim2.new(0.5, -200, 0.5, -118)
			msg.Position = UDim2.new(0.22, 0, 1, -188)
			msg.Size = UDim2.new(0.56, 0, 0, 24)
		end
	end
	layout()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end

	local phaseNames = {
		Lobby = "大厅整备",
		Descent = "下潜",
		RaidOpen = "楼层搜刮",
		CollapseWarning = "坍塌警报",
		Extracting = "撤离",
		Interfloor = "层间整备",
		Results = "结算",
	}

	local function refreshShop()
		local saved = player:GetAttribute("ProfileSaved") == true
		local points = tonumber(player:GetAttribute("Points")) or 0
		shopNote.Text = if saved then ("积分  " .. tostring(points)) else tostring(player:GetAttribute("ProfileNote") or "存档不可用，不能购买。")
		for _, classId in ipairs(ClassConfig.Order) do
			local row = shop:FindFirstChild("Buy_" .. classId)
			if row and row:IsA("TextButton") then
				local info = ClassConfig.get(classId)
				local price = EconomyConfig.priceOf(classId)
				if owns(classId) then
					row.Text = info.nameZh .. "   已拥有"
				elseif price <= 0 then
					row.Text = info.nameZh .. "   免费"
				else
					row.Text = info.nameZh .. "   " .. tostring(price) .. " 积分"
				end
			end
		end
	end

	local function refresh()
		local phase = tostring(state:GetAttribute("Phase") or "Lobby")
		top.Phase.Text = string.format("%s   %s层", phaseNames[phase] or phase, tostring(state:GetAttribute("Floor") or 0))
		local timer = tonumber(state:GetAttribute("Timer")) or 0
		if phase == "CollapseWarning" or phase == "Interfloor" or phase == "Descent" then
			top.Timer.Text = "计时  " .. tostring(timer)
		else
			top.Timer.Text = ""
		end

		setMeter(left["电量"], tonumber(state:GetAttribute("Power")) or 0, 100)
		local loadKg = tonumber(state:GetAttribute("Load")) or 0
		local maxLoad = tonumber(state:GetAttribute("MaxLoad")) or 420
		setMeter(left["承重"], loadKg, maxLoad, string.format("%d/%d", loadKg, maxLoad))
		setMeter(left["缆绳"], tonumber(state:GetAttribute("Cable")) or 0, 100)
		setMeter(left["稳定"], tonumber(state:GetAttribute("Stability")) or 0, 100)

		right.Points.Text = "积分  " .. tostring(player:GetAttribute("Points") or 0)
		right.Exits.Text = string.format("出舱  %s / %s", tostring(state:GetAttribute("ExitsLeft")), tostring(state:GetAttribute("ExitsMax")))
		local carrying = player:GetAttribute("Carrying")
		local weight = player:GetAttribute("CarriedWeight") or 0
		if typeof(carrying) == "string" and carrying ~= "" then
			right.Carry.Text = string.format("负重  %s", carrying)
		else
			right.Carry.Text = "负重  空手"
		end
		right.Class.Text = ClassConfig.get(tostring(player:GetAttribute("ClassId") or "Hauler")).nameZh
		msg.Text = tostring(state:GetAttribute("Message") or "")

		local roomId = tonumber(player:GetAttribute("RoomId")) or 0
		local inLobby = phase == "Lobby"
		shopBtn.Visible = inLobby
		local roomOpen = inLobby and roomId > 0
		setShown(room, roomOpen)
		if roomOpen then
			local host = player:GetAttribute("RoomHost") == true
			room.Head.Text = "房间 " .. tostring(roomId)
			room.Body.Text = string.format("%s\n%d / %d", tostring(player:GetAttribute("RoomNames") or ""), tonumber(player:GetAttribute("RoomCount")) or 0, tonumber(player:GetAttribute("RoomCapacity")) or 0)
			startBtn.Visible = host
			for i = 1, 4 do
				local cap = room:FindFirstChild("Cap" .. i)
				if cap and cap:IsA("GuiObject") then
					cap.Visible = host
				end
			end
			capLabel.Visible = host
		end
		if not inLobby then
			setShown(shop, false)
		end
		refreshShop()

		if phase == "Results" then
			setShown(overlay, true)
			overlay.Head.Text = if state:GetAttribute("Outcome") == "Failed" then "撤离失败" else "航段结算"
			overlay.Body.Text = string.format(
				"得分  %s\n物资  %s\n积分  %s\n%s",
				tostring(state:GetAttribute("Score")),
				tostring(state:GetAttribute("LootValue")),
				tostring(player:GetAttribute("Points") or 0),
				tostring(state:GetAttribute("Message"))
			)
			btnA.Text = "返回大厅"
			btnA.Visible = true
			btnB.Visible = false
		elseif phase == "Interfloor" then
			setShown(overlay, true)
			overlay.Head.Text = "层间整备"
			overlay.Body.Text = "继续下潜会再消耗一次出舱。"
			btnA.Text = "继续下潜"
			btnB.Text = "结束航段"
			btnA.Visible = true
			btnB.Visible = true
		else
			setShown(overlay, false)
		end
		setWorldLabelsHidden(room.Visible or shop.Visible or overlay.Visible)
		local _ = weight
	end

	state.AttributeChanged:Connect(refresh)
	for _, attr in ipairs({ "Carrying", "ClassId", "Points", "OwnedClasses", "ProfileSaved", "ProfileNote", "RoomId", "RoomHost", "RoomCapacity", "RoomCount", "RoomNames", "RoomState" }) do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	refresh()

	Net.event("Notify").OnClientEvent:Connect(function(text)
		if typeof(text) == "string" then
			msg.Text = text
		end
	end)
end

return HudController
