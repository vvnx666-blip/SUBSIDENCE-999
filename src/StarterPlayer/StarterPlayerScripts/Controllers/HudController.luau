local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)
local ClassConfig = require(ReplicatedStorage.Configs.ClassConfig)
local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)

local HudController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local state: Folder

local function safeFont(weight: Enum.FontWeight): Font
	local ok, font = pcall(function()
		return Font.new("rbxasset://fonts/families/GothamSSm.json", weight)
	end)
	if ok then
		return font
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
	s.Parent = parent
	return s
end

local function label(parent, name, text, size, pos, bold)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.FontFace = if bold then FONT_BOLD else FONT
	t.Text = text
	t.TextColor3 = Color3.fromRGB(232, 226, 210)
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = parent
	return t
end

local function panel(parent, name, size, pos)
	local shadow = Instance.new("Frame")
	shadow.Name = name .. "Shadow"
	shadow.BackgroundColor3 = Color3.new(0, 0, 0)
	shadow.BackgroundTransparency = 0.55
	shadow.BorderSizePixel = 0
	shadow.Size = size
	shadow.Position = pos + UDim2.fromOffset(0, 6)
	shadow.Parent = parent
	corner(shadow, 16)

	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = Color3.fromRGB(12, 14, 16)
	f.BackgroundTransparency = 0.28
	f.BorderSizePixel = 0
	f.Parent = parent
	corner(f, 16)
	stroke(f, Color3.fromRGB(214, 196, 150), 0.55)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.fromRGB(28, 32, 34), Color3.fromRGB(8, 10, 12))
	grad.Rotation = 90
	grad.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.Parent = f
	f:SetAttribute("Shadow", shadow.Name)
	return f
end

local function button(parent, name, text, size, pos, color)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.12
	b.TextColor3 = Color3.fromRGB(236, 232, 220)
	b.FontFace = FONT_BOLD
	b.Text = text
	b.TextScaled = true
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 12)
	stroke(b, Color3.fromRGB(230, 214, 170), 0.45)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = b
	return b
end

local function meter(parent, name, y, color)
	local wrap = Instance.new("Frame")
	wrap.Name = name
	wrap.BackgroundTransparency = 1
	wrap.Size = UDim2.new(1, 0, 0, 26)
	wrap.Position = UDim2.fromOffset(0, y)
	wrap.Parent = parent
	label(wrap, "Caption", name, UDim2.new(0.34, 0, 1, 0), UDim2.fromScale(0, 0), false)
	local barBg = Instance.new("Frame")
	barBg.Name = "Bg"
	barBg.BackgroundColor3 = Color3.fromRGB(18, 20, 22)
	barBg.BackgroundTransparency = 0.2
	barBg.BorderSizePixel = 0
	barBg.Size = UDim2.new(0.42, 0, 0.38, 0)
	barBg.Position = UDim2.new(0.36, 0, 0.32, 0)
	barBg.Parent = wrap
	corner(barBg, 6)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = barBg
	corner(fill, 6)
	label(wrap, "Value", "0", UDim2.new(0.2, 0, 1, 0), UDim2.new(0.8, 0, 0, 0), true)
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

function HudController.start()
	state = ReplicatedStorage:WaitForChild("RunState") :: Folder
	gui = Instance.new("ScreenGui")
	gui.Name = "SubsidenceHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)

	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function fit()
		local camera = workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local short = math.min(view.X, view.Y)
		scale.Scale = math.clamp(short / 780, 0.78, 1.05)
	end
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end

	local top = panel(gui, "Top", UDim2.fromOffset(420, 92), UDim2.new(0.5, -210, 0, 16))
	label(top, "Title", "SUBSIDENCE 999", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 0), true).TextColor3 = Color3.fromRGB(226, 206, 154)
	label(top, "Phase", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 26), false)
	label(top, "Timer", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 48), true)

	local left = panel(gui, "Rig", UDim2.fromOffset(280, 168), UDim2.new(0, 16, 1, -250))
	label(left, "Head", "THE RIG", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 0), true)
	meter(left, "电量", 24, Color3.fromRGB(120, 196, 150))
	meter(left, "承重", 54, Color3.fromRGB(214, 176, 86))
	meter(left, "缆绳", 84, Color3.fromRGB(196, 92, 72))
	meter(left, "稳定", 114, Color3.fromRGB(120, 168, 196))

	local right = panel(gui, "Raid", UDim2.fromOffset(250, 112), UDim2.new(1, -266, 0, 16))
	label(right, "Points", "", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 0), true)
	label(right, "Exits", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 24), false)
	label(right, "Carry", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 46), false)
	label(right, "Class", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 68), false)

	local msg = label(gui, "Message", "", UDim2.new(0.7, 0, 0, 28), UDim2.new(0.15, 0, 0, 116), false)
	msg.TextXAlignment = Enum.TextXAlignment.Center
	msg.TextColor3 = Color3.fromRGB(236, 226, 196)

	local shopBtn = button(gui, "ShopOpen", "职业商店", UDim2.fromOffset(132, 44), UDim2.new(0, 16, 0, 16), Color3.fromRGB(42, 52, 48))

	local room = panel(gui, "Room", UDim2.fromOffset(340, 250), UDim2.new(0.5, -170, 1, -280))
	room.Visible = false
	label(room, "Head", "房间", UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 0), true).TextXAlignment = Enum.TextXAlignment.Center
	label(room, "Body", "", UDim2.new(1, 0, 0, 48), UDim2.fromOffset(0, 28), false).TextXAlignment = Enum.TextXAlignment.Center
	local capLabel = label(room, "Cap", "人数", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 78), false)
	capLabel.TextXAlignment = Enum.TextXAlignment.Center
	for i = 1, 4 do
		local cap = button(room, "Cap" .. i, tostring(i), UDim2.fromOffset(56, 40), UDim2.fromOffset((i - 1) * 74, 100), Color3.fromRGB(36, 48, 46))
		cap.MouseButton1Click:Connect(function()
			Net.event("RoomCapacity"):FireServer(i)
		end)
	end
	local startBtn = button(room, "Start", "开始下潜", UDim2.new(1, 0, 0, 42), UDim2.fromOffset(0, 150), Color3.fromRGB(46, 78, 62))
	local leaveBtn = button(room, "Leave", "离开房间", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 198), Color3.fromRGB(72, 42, 38))
	startBtn.MouseButton1Click:Connect(function()
		Net.event("RoomStart"):FireServer()
	end)
	leaveBtn.MouseButton1Click:Connect(function()
		Net.event("RoomLeave"):FireServer()
	end)

	local shop = panel(gui, "Shop", UDim2.fromOffset(360, 320), UDim2.new(0.5, -180, 0.5, -160))
	shop.Visible = false
	label(shop, "Head", "职业商店", UDim2.new(1, 0, 0, 26), UDim2.fromOffset(0, 0), true).TextXAlignment = Enum.TextXAlignment.Center
	local shopNote = label(shop, "Note", "", UDim2.new(1, 0, 0, 36), UDim2.fromOffset(0, 28), false)
	shopNote.TextXAlignment = Enum.TextXAlignment.Center
	for index, classId in ipairs(ClassConfig.Order) do
		local info = ClassConfig.get(classId)
		local price = EconomyConfig.priceOf(classId)
		local row = button(shop, "Buy_" .. classId, info.nameZh, UDim2.new(1, 0, 0, 42), UDim2.fromOffset(0, 70 + (index - 1) * 48), Color3.fromRGB(34, 40, 42))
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
	local closeShop = button(shop, "Close", "关闭", UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 268), Color3.fromRGB(52, 44, 40))
	shopBtn.MouseButton1Click:Connect(function()
		shop.Visible = not shop.Visible
	end)
	closeShop.MouseButton1Click:Connect(function()
		shop.Visible = false
	end)

	local overlay = panel(gui, "Overlay", UDim2.fromOffset(440, 250), UDim2.new(0.5, -220, 0.5, -125))
	overlay.Visible = false
	label(overlay, "Head", "", UDim2.new(1, 0, 0, 32), UDim2.fromOffset(0, 8), true).TextXAlignment = Enum.TextXAlignment.Center
	label(overlay, "Body", "", UDim2.new(1, 0, 0, 100), UDim2.fromOffset(0, 48), false).TextXAlignment = Enum.TextXAlignment.Center
	local btnA = button(overlay, "Primary", "", UDim2.new(0.78, 0, 0, 40), UDim2.new(0.11, 0, 1, -96), Color3.fromRGB(46, 72, 62))
	local btnB = button(overlay, "Secondary", "", UDim2.new(0.78, 0, 0, 40), UDim2.new(0.11, 0, 1, -48), Color3.fromRGB(62, 42, 38))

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
					row.Text = info.nameZh .. "   已拥有，点选"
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
		top.Phase.Text = string.format("%s    第 %s 层", phaseNames[phase] or phase, tostring(state:GetAttribute("Floor") or 0))
		local timer = tonumber(state:GetAttribute("Timer")) or 0
		if phase == "CollapseWarning" or phase == "Interfloor" or phase == "Descent" then
			top.Timer.Text = "计时  " .. tostring(timer)
			top.Timer.TextColor3 = if phase == "CollapseWarning" then Color3.fromRGB(255, 110, 80) else Color3.fromRGB(226, 220, 204)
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
			right.Carry.Text = string.format("负重  %s  %skg", carrying, tostring(weight))
		else
			right.Carry.Text = "负重  空手"
		end
		right.Class.Text = "职业  " .. ClassConfig.get(tostring(player:GetAttribute("ClassId") or "Hauler")).nameZh
		msg.Text = tostring(state:GetAttribute("Message") or "")

		local roomId = tonumber(player:GetAttribute("RoomId")) or 0
		local inLobby = phase == "Lobby"
		shopBtn.Visible = inLobby
		room.Visible = inLobby and roomId > 0
		if room.Visible then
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
			shop.Visible = false
		end
		refreshShop()

		local member = roomId > 0 or phase == "Lobby"
		if phase == "Results" then
			overlay.Visible = true
			overlay.Head.Text = if state:GetAttribute("Outcome") == "Failed" then "撤离失败" else "航段结算"
			overlay.Body.Text = string.format(
				"得分  %s\n物资  %s\n缆绳  %s\n积分  %s\n\n%s",
				tostring(state:GetAttribute("Score")),
				tostring(state:GetAttribute("LootValue")),
				tostring(state:GetAttribute("Cable")),
				tostring(player:GetAttribute("Points") or 0),
				tostring(state:GetAttribute("Message"))
			)
			btnA.Text = "返回大厅"
			btnA.Visible = true
			btnB.Visible = false
		elseif phase == "Interfloor" then
			overlay.Visible = true
			overlay.Head.Text = "层间整备"
			overlay.Body.Text = "继续下潜会再消耗一次出舱。全员同意后电梯再次下降。"
			btnA.Text = "继续下潜"
			btnB.Text = "结束航段并结算"
			btnA.Visible = true
			btnB.Visible = true
		else
			overlay.Visible = false
		end
		local _ = member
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

	local _touch = UserInputService.TouchEnabled
end

return HudController
