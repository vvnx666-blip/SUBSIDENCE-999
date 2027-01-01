local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local Locale = require(ReplicatedStorage.Shared.Locale)
local ClassConfig = require(ReplicatedStorage.Configs.ClassConfig)
local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local ItemConfig = require(ReplicatedStorage.Configs.ItemConfig)

local HudController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local state: Folder

local function safeFont(weight: Enum.FontWeight): Font
	for _, family in ipairs({
		"rbxasset://fonts/families/Montserrat.json",
		"rbxasset://fonts/families/BuilderSans.json",
		"rbxasset://fonts/families/GothamSSm.json",
		"rbxasset://fonts/families/SourceHanSansCN.json",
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
	t.AutoLocalize = true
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
	f.BackgroundColor3 = Color3.fromRGB(232, 236, 238)
	f.BackgroundTransparency = 0.46
	f.BorderSizePixel = 0
	f.ClipsDescendants = false
	f.Parent = parent
	corner(f, 18)
	stroke(f, Color3.fromRGB(236, 232, 220), 0.42)

	local shadow = Instance.new("Frame")
	shadow.Name = "Drop"
	shadow.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
	shadow.BackgroundTransparency = 0.55
	shadow.BorderSizePixel = 0
	shadow.Size = UDim2.new(1, 14, 1, 14)
	shadow.Position = UDim2.fromOffset(-7, 6)
	shadow.ZIndex = 0
	shadow.Parent = f
	corner(shadow, 22)

	local wash = Instance.new("Frame")
	wash.Name = "Wash"
	wash.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
	wash.BackgroundTransparency = 0.38
	wash.BorderSizePixel = 0
	wash.Size = UDim2.fromScale(1, 1)
	wash.ZIndex = 1
	wash.Parent = f
	corner(wash, 18)
	local grad = Instance.new("UIGradient")
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.08),
		NumberSequenceKeypoint.new(1, 0.42),
	})
	grad.Rotation = 90
	grad.Parent = wash

	local accent = Instance.new("Frame")
	accent.Name = "Accent"
	accent.BackgroundColor3 = Color3.fromRGB(196, 168, 104)
	accent.BackgroundTransparency = 0.12
	accent.BorderSizePixel = 0
	accent.Size = UDim2.new(0, 3, 1, -18)
	accent.Position = UDim2.fromOffset(8, 9)
	accent.ZIndex = 2
	accent.Parent = f
	corner(accent, 2)

	local hairline = Instance.new("Frame")
	hairline.Name = "Hairline"
	hairline.BackgroundColor3 = Color3.fromRGB(214, 196, 150)
	hairline.BackgroundTransparency = 0.42
	hairline.BorderSizePixel = 0
	hairline.Size = UDim2.new(1, -28, 0, 1)
	hairline.Position = UDim2.fromOffset(16, 26)
	hairline.ZIndex = 2
	hairline.Parent = f

	return f
end

local function button(parent, name, text, size, pos, color)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 0.12
	b.TextColor3 = Color3.fromRGB(240, 234, 220)
	b.FontFace = FONT_BOLD
	b.Text = text
	b.AutoLocalize = true
	b.TextSize = 16
	b.TextScaled = false
	b.AutoButtonColor = true
	b.Active = true
	b.Interactable = true
	b.Selectable = true
	b.ZIndex = 3
	b.Parent = parent
	corner(b, 12)
	stroke(b, Color3.fromRGB(226, 208, 160), 0.38)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = b
	return b
end

local function meter(parent, name, caption, y, color)
	local wrap = Instance.new("Frame")
	wrap.Name = name
	wrap.BackgroundTransparency = 1
	wrap.Size = UDim2.new(1, -20, 0, 24)
	wrap.Position = UDim2.fromOffset(16, y)
	wrap.ZIndex = 3
	wrap.Parent = parent
	label(wrap, "Caption", caption, UDim2.new(0.32, 0, 1, 0), UDim2.fromScale(0, 0), false, 14)
	local barBg = Instance.new("Frame")
	barBg.Name = "Bg"
	barBg.BackgroundColor3 = Color3.fromRGB(10, 12, 14)
	barBg.BackgroundTransparency = 0.25
	barBg.BorderSizePixel = 0
	barBg.Size = UDim2.new(0.44, 0, 0, 8)
	barBg.Position = UDim2.new(0.34, 0, 0.5, -4)
	barBg.ZIndex = 3
	barBg.Parent = wrap
	corner(barBg, 4)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BackgroundTransparency = 0.04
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
			if inst:GetAttribute("KeepVisible") == true then
				inst.Enabled = true
			else
				inst.Enabled = not hidden
			end
		end
	end
end

local function phoneView(): boolean
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	return view.X < 900 or view.Y < 520
end

local function refreshClassLabels()
	local phone = phoneView()
	local lobby = Workspace:FindFirstChild("SubsidenceWorld")
	lobby = lobby and lobby:FindFirstChild("Lobby")
	if not lobby then
		return
	end
	for _, pad in ipairs(lobby:GetChildren()) do
		if pad:IsA("BasePart") then
			local classId = pad:GetAttribute("ClassId")
			local gui = pad:FindFirstChild("Label")
			local labelGui = gui and gui:FindFirstChildOfClass("TextLabel")
			if typeof(classId) == "string" and labelGui then
				labelGui.AutoLocalize = false
				labelGui.Text = if phone then Locale.text("classShort." .. classId) else Locale.text("class." .. classId)
			end
		end
	end
end

local function className(classId: string): string
	return Locale.text("class." .. classId)
end

local function itemName(itemId: string): string
	local item = ItemConfig.get(itemId)
	if item then
		return Locale.fromSource(item.name)
	end
	return itemId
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

	local top = panel(gui, "Top", UDim2.fromOffset(420, 108), UDim2.new(0.5, -210, 0, topInset))
	local title = label(top, "Title", "SUBSIDENCE 999", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(16, 4), true, 18)
	title.TextColor3 = Color3.fromRGB(236, 220, 176)
	title.AutoLocalize = false
	local titleGlow = Instance.new("UIStroke")
	titleGlow.Color = Color3.fromRGB(246, 232, 196)
	titleGlow.Transparency = 0.45
	titleGlow.Thickness = 1.2
	titleGlow.Parent = title
	label(top, "Phase", "", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(16, 32), false, 15)
	label(top, "Timer", "", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(16, 54), true, 15)

	local left = panel(gui, "Rig", UDim2.fromOffset(268, 168), UDim2.new(0, 12, 1, -186))
	local rigHead = label(left, "Head", "THE RIG", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(16, 2), true, 14)
	rigHead.AutoLocalize = false
	meter(left, "Power", Locale.source("ui.power"), 28, Color3.fromRGB(120, 196, 150))
	meter(left, "Load", Locale.source("ui.load"), 54, Color3.fromRGB(214, 176, 86))
	meter(left, "Cable", Locale.source("ui.cable"), 80, Color3.fromRGB(196, 92, 72))
	meter(left, "Stability", Locale.source("ui.stability"), 106, Color3.fromRGB(120, 168, 196))

	local right = panel(gui, "Raid", UDim2.fromOffset(228, 128), UDim2.new(0, 292, 1, -176))
	label(right, "Points", "", UDim2.new(1, -22, 0, 20), UDim2.fromOffset(16, 4), true, 16)
	label(right, "Exits", "", UDim2.new(1, -22, 0, 18), UDim2.fromOffset(16, 28), false, 14)
	label(right, "Carry", "", UDim2.new(1, -22, 0, 18), UDim2.fromOffset(16, 50), false, 14)
	label(right, "Class", "", UDim2.new(1, -22, 0, 18), UDim2.fromOffset(16, 72), false, 14)

	local msg = label(gui, "Message", "", UDim2.new(0.72, 0, 0, 78), UDim2.new(0.14, 0, 0, 118), false, 14)
	msg.TextXAlignment = Enum.TextXAlignment.Center
	msg.TextYAlignment = Enum.TextYAlignment.Top
	msg.TextWrapped = true
	msg.TextTruncate = Enum.TextTruncate.None
	msg.ClipsDescendants = true
	msg.AutomaticSize = Enum.AutomaticSize.None
	msg.TextColor3 = Color3.fromRGB(236, 226, 196)
	msg.TextStrokeTransparency = 0.35

	local shopBtn = button(gui, "ShopOpen", Locale.source("ui.shop"), UDim2.fromOffset(156, 42), UDim2.new(1, -176, 1, -176), Color3.fromRGB(42, 52, 48))
	local viewBtn = button(gui, "ViewToggle", Locale.source("ui.view"), UDim2.fromOffset(112, 42), UDim2.new(0, 16, 0, 64), Color3.fromRGB(42, 48, 52))
	viewBtn.Activated:Connect(function()
		require(script.Parent.CameraController).toggle()
	end)

	local room = panel(gui, "Room", UDim2.fromOffset(340, 292), UDim2.new(1, -360, 1, -308))
	setShown(room, false)
	label(room, "Head", Locale.source("ui.room"), UDim2.new(1, -24, 0, 22), UDim2.fromOffset(16, 2), true, 18).TextXAlignment = Enum.TextXAlignment.Center
	local roomBody = label(room, "Body", "", UDim2.new(1, -24, 0, 64), UDim2.fromOffset(16, 28), false, 14)
	roomBody.TextXAlignment = Enum.TextXAlignment.Center
	roomBody.AutoLocalize = false
	local capLabel = label(room, "Cap", Locale.source("ui.capacity"), UDim2.new(1, 0, 0, 16), UDim2.fromOffset(0, 94), false, 13)
	capLabel.TextXAlignment = Enum.TextXAlignment.Center
	for i = 1, 4 do
		local cap = button(room, "Cap" .. i, tostring(i), UDim2.fromOffset(58, 36), UDim2.fromOffset((i - 1) * 74, 114), Color3.fromRGB(36, 48, 46))
		cap.AutoLocalize = false
		cap.Activated:Connect(function()
			Net.event("RoomCapacity"):FireServer(i)
		end)
	end
	local startBtn = button(room, "Start", Locale.source("ui.start"), UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 164), Color3.fromRGB(46, 78, 62))
	local leaveBtn = button(room, "Leave", Locale.source("ui.leave"), UDim2.new(1, 0, 0, 38), UDim2.fromOffset(0, 214), Color3.fromRGB(72, 42, 38))
	startBtn.Activated:Connect(function()
		Net.event("RoomStart"):FireServer()
	end)
	leaveBtn.Activated:Connect(function()
		Net.event("RoomLeave"):FireServer()
	end)

	local shop = panel(gui, "Shop", UDim2.fromOffset(360, 348), UDim2.new(0.5, -180, 0.5, -174))
	setShown(shop, false)
	label(shop, "Head", Locale.source("ui.shop"), UDim2.new(1, -24, 0, 24), UDim2.fromOffset(16, 2), true, 18).TextXAlignment = Enum.TextXAlignment.Center
	local shopNote = label(shop, "Note", "", UDim2.new(1, -28, 0, 40), UDim2.fromOffset(18, 30), false, 14)
	shopNote.TextXAlignment = Enum.TextXAlignment.Center
	shopNote.TextWrapped = true
	for index, classId in ipairs(ClassConfig.Order) do
		local info = ClassConfig.get(classId)
		local price = EconomyConfig.priceOf(classId)
		local row = button(shop, "Buy_" .. classId, info.name, UDim2.new(1, 0, 0, 42), UDim2.fromOffset(0, 72 + (index - 1) * 48), Color3.fromRGB(34, 40, 42))
		row:SetAttribute("ClassId", classId)
		row:SetAttribute("Price", price)
		row.Activated:Connect(function()
			if owns(classId) then
				Net.event("SelectClass"):FireServer(classId)
			else
				Net.event("BuyClass"):FireServer(classId)
			end
		end)
	end
	local closeShop = button(shop, "Close", Locale.source("ui.close"), UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 272), Color3.fromRGB(52, 44, 40))
	shopBtn.Activated:Connect(function()
		setShown(shop, not shop.Visible)
		setWorldLabelsHidden(shop.Visible or room.Visible)
	end)
	closeShop.Activated:Connect(function()
		setShown(shop, false)
		setWorldLabelsHidden(room.Visible)
	end)

	local overlay = panel(gui, "Overlay", UDim2.fromOffset(440, 292), UDim2.new(0.5, -220, 0.5, -146))
	setShown(overlay, false)
	label(overlay, "Head", "", UDim2.new(1, -28, 0, 28), UDim2.fromOffset(18, 6), true, 20).TextXAlignment = Enum.TextXAlignment.Center
	local overlayBody = label(overlay, "Body", "", UDim2.new(1, -36, 0, 128), UDim2.fromOffset(20, 40), false, 15)
	overlayBody.TextXAlignment = Enum.TextXAlignment.Center
	overlayBody.TextWrapped = true
	local btnA = button(overlay, "Primary", "", UDim2.new(0.78, 0, 0, 44), UDim2.new(0.11, 0, 1, -104), Color3.fromRGB(46, 72, 62))
	local btnB = button(overlay, "Secondary", "", UDim2.new(0.78, 0, 0, 42), UDim2.new(0.11, 0, 1, -52), Color3.fromRGB(62, 42, 38))
	local collapseOpen = false
	local extractChosen = false

	btnA.Activated:Connect(function()
		local phase = tostring(state:GetAttribute("Phase"))
		if phase == "Interfloor" then
			Net.event("ChooseContinue"):FireServer(true)
		elseif phase == "Results" then
			Net.event("ReturnLobby"):FireServer()
		elseif phase == "CollapseWarning" then
			collapseOpen = false
			extractChosen = false
			setShown(overlay, false)
			setWorldLabelsHidden(false)
		end
	end)
	btnB.Activated:Connect(function()
		local phase = tostring(state:GetAttribute("Phase"))
		if phase == "Interfloor" then
			Net.event("ChooseContinue"):FireServer(false)
		elseif phase == "CollapseWarning" then
			collapseOpen = false
			extractChosen = true
			setShown(overlay, false)
			setWorldLabelsHidden(false)
		end
	end)

	local function layout()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local phone = view.X < 900 or view.Y < 520
		local tablet = not phone and (view.X < 1180 or view.Y < 760)
		if phone then
			top.Size = UDim2.fromOffset(280, 92)
			top.Position = UDim2.new(0.5, -140, 0, 6)
			msg.Position = UDim2.new(0.06, 0, 0, 100)
			msg.Size = UDim2.new(0.88, 0, 0, 78)
			msg.TextSize = 12
			msg.TextWrapped = true
			local pointsH = 96
			local rigH = 120
			left.Size = UDim2.fromOffset(210, rigH)
			left.Position = UDim2.new(0, 8, 1, -(rigH + 8))
			right.Size = UDim2.fromOffset(210, pointsH)
			local rigTop = view.Y - rigH - 8
			local pointsY = math.max(164, rigTop - pointsH - 8)
			right.Position = UDim2.fromOffset(8, pointsY)
			shopBtn.Size = UDim2.fromOffset(140, 44)
			shopBtn.Position = UDim2.new(0.5, -70, 1, if room.Visible then -304 else -56)
			room.Size = UDim2.fromOffset(280, 268)
			room.Position = UDim2.new(0.5, -140, 1, -284)
			shop.Size = UDim2.fromOffset(300, 320)
			shop.Position = UDim2.new(0.5, -150, 0.5, -160)
			overlay.Size = UDim2.fromOffset(320, 268)
			overlay.Position = UDim2.new(0.5, -160, 0.5, -134)
			overlay.Body.Size = UDim2.new(1, -28, 0, 112)
			overlay.Body.Position = UDim2.fromOffset(16, 38)
			btnA.Size = UDim2.new(0.82, 0, 0, 48)
			btnA.Position = UDim2.new(0.09, 0, 1, -110)
			btnB.Size = UDim2.new(0.82, 0, 0, 46)
			btnB.Position = UDim2.new(0.09, 0, 1, -54)
		else
			top.Size = UDim2.fromOffset(420, 108)
			top.Position = UDim2.new(0.5, -210, 0, topInset)
			right.Size = UDim2.fromOffset(240, 128)
			right.Position = UDim2.new(0, 292, 1, -176)
			left.Size = UDim2.fromOffset(268, 168)
			left.Position = UDim2.new(0, 12, 1, -186)
			shopBtn.Size = UDim2.fromOffset(156, 42)
			shopBtn.Position = UDim2.new(1, -176, 1, -176)
			room.Size = UDim2.fromOffset(340, 268)
			room.Position = UDim2.new(1, -360, 1, -284)
			shop.Size = UDim2.fromOffset(360, 348)
			shop.Position = UDim2.new(0.5, -180, 0.5, -174)
			overlay.Size = UDim2.fromOffset(440, 292)
			overlay.Position = UDim2.new(0.5, -220, 0.5, -146)
			overlay.Body.Size = UDim2.new(1, -36, 0, 128)
			overlay.Body.Position = UDim2.fromOffset(20, 40)
			btnA.Size = UDim2.new(0.78, 0, 0, 44)
			btnA.Position = UDim2.new(0.11, 0, 1, -104)
			btnB.Size = UDim2.new(0.78, 0, 0, 42)
			btnB.Position = UDim2.new(0.11, 0, 1, -52)
			msg.Position = UDim2.new(0.12, 0, 0, topInset + 112)
			msg.Size = UDim2.new(0.76, 0, 0, 82)
			msg.TextSize = if tablet then 14 else 15
			msg.TextWrapped = true
			if tablet then
				room.Size = UDim2.fromOffset(320, 260)
				room.Position = UDim2.new(1, -336, 1, -276)
				shop.Size = UDim2.fromOffset(340, 332)
			end
		end
		if room.Visible and not phone then
			shopBtn.Position = UDim2.new(1, -176, 1, -340)
		end
		viewBtn.Visible = not UserInputService.TouchEnabled
		if phone and viewBtn.Visible then
			viewBtn.Size = UDim2.fromOffset(96, 96)
			viewBtn.Position = UDim2.new(0, 12, 0, 108)
		else
			viewBtn.Size = UDim2.fromOffset(112, 42)
			viewBtn.Position = UDim2.new(0, 16, 0, 64)
		end
		for _, frame in ipairs({ top, left, right, room, shop, overlay }) do
			frame:SetAttribute("BaseY", frame.Position.Y.Offset)
		end
	end
	layout()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end

	local function refreshShop()
		local saved = player:GetAttribute("ProfileSaved") == true
		local points = tonumber(player:GetAttribute("Points")) or 0
		if saved then
			shopNote.Text = Locale.text("ui.points") .. "  " .. tostring(points)
		else
			shopNote.Text = Locale.fromSource(tostring(player:GetAttribute("ProfileNote") or Locale.source("msg.saveBlocked")))
		end
		for _, classId in ipairs(ClassConfig.Order) do
			local row = shop:FindFirstChild("Buy_" .. classId)
			if row and row:IsA("TextButton") then
				local price = EconomyConfig.priceOf(classId)
				if owns(classId) then
					row.Text = className(classId) .. "   " .. Locale.text("ui.owned")
				elseif price <= 0 then
					row.Text = className(classId) .. "   " .. Locale.text("ui.free")
				else
					row.Text = className(classId) .. "   " .. tostring(price) .. " " .. Locale.text("ui.points")
				end
			end
		end
	end

	local function refresh()
		local phase = tostring(state:GetAttribute("Phase") or "Lobby")
		local phaseKey = if phase == "Extracting" then "ui.extracting" else "phase." .. phase
		top.Phase.Text = Locale.text(phaseKey) .. "   " .. Locale.text("ui.floor") .. " " .. tostring(state:GetAttribute("Floor") or 0)
		local timer = tonumber(state:GetAttribute("Timer")) or 0
		if phase == "CollapseWarning" or phase == "Interfloor" or phase == "Descent" then
			top.Timer.Text = Locale.text("ui.timer") .. "  " .. tostring(timer)
		else
			top.Timer.Text = ""
		end

		left.Power.Caption.Text = Locale.text("ui.power")
		left.Load.Caption.Text = Locale.text("ui.load")
		left.Cable.Caption.Text = Locale.text("ui.cable")
		left.Stability.Caption.Text = Locale.text("ui.stability")
		setMeter(left.Power, tonumber(state:GetAttribute("Power")) or 0, 100)
		local loadKg = tonumber(state:GetAttribute("Load")) or 0
		local maxLoad = tonumber(state:GetAttribute("MaxLoad")) or 420
		setMeter(left.Load, loadKg, maxLoad, string.format("%d/%d", loadKg, maxLoad))
		setMeter(left.Cable, tonumber(state:GetAttribute("Cable")) or 0, 100)
		setMeter(left.Stability, tonumber(state:GetAttribute("Stability")) or 0, 100)

		right.Points.Text = Locale.text("ui.points") .. "  " .. tostring(player:GetAttribute("Points") or 0)
		right.Exits.Text = string.format("%s  %s / %s", Locale.text("ui.exits"), tostring(state:GetAttribute("ExitsLeft")), tostring(state:GetAttribute("ExitsMax")))
		local carrying = player:GetAttribute("Carrying")
		local weight = player:GetAttribute("CarriedWeight") or 0
		if typeof(carrying) == "string" and carrying ~= "" then
			right.Carry.Text = Locale.text("ui.carry") .. "  " .. itemName(carrying)
		else
			right.Carry.Text = Locale.text("ui.carryEmpty")
		end
		right.Class.Text = className(tostring(player:GetAttribute("ClassId") or "Hauler"))
		if phase == "CollapseWarning" then
			msg.Text = if extractChosen then Locale.text("msg.extractHint") else Locale.text("msg.collapseChoice")
		else
			collapseOpen = false
			extractChosen = false
			msg.Text = Locale.fromSource(tostring(state:GetAttribute("Message") or ""))
		end

		shopBtn.Text = Locale.text("ui.shop")
		viewBtn.Text = Locale.text("ui.view")
		startBtn.Text = Locale.text("ui.start")
		leaveBtn.Text = Locale.text("ui.leave")
		closeShop.Text = Locale.text("ui.close")
		room.Head.Text = Locale.text("ui.room")
		capLabel.Text = Locale.text("ui.capacity")
		shop.Head.Text = Locale.text("ui.shop")

		local roomId = tonumber(player:GetAttribute("RoomId")) or 0
		local inLobby = phase == "Lobby"
		shopBtn.Visible = inLobby
		local roomOpen = inLobby and roomId > 0
		setShown(room, roomOpen)
		if roomOpen then
			local host = player:GetAttribute("RoomHost") == true
			room.Head.Text = Locale.text("ui.room") .. " " .. tostring(roomId)
			local countdown = tonumber(player:GetAttribute("RoomCountdown")) or 0
			local roster = string.format("%s\n%d / %d", tostring(player:GetAttribute("RoomNames") or ""), tonumber(player:GetAttribute("RoomCount")) or 0, tonumber(player:GetAttribute("RoomCapacity")) or 0)
			if countdown > 0 then
				roster ..= "\n" .. Locale.text("ui.startsIn") .. " " .. tostring(countdown)
			end
			room.Body.Text = roster
			startBtn.Visible = host and countdown <= 0
			for i = 1, 4 do
				local cap = room:FindFirstChild("Cap" .. i)
				if cap and cap:IsA("GuiObject") then
					cap.Visible = host and countdown <= 0
				end
			end
			capLabel.Visible = host and countdown <= 0
		end
		if not inLobby then
			setShown(shop, false)
		end
		refreshShop()

		if phase == "CollapseWarning" then
			if not extractChosen and overlay:GetAttribute("CollapseShown") ~= true then
				collapseOpen = true
				overlay:SetAttribute("CollapseShown", true)
			end
			if collapseOpen then
				setShown(overlay, true)
				overlay.Head.Text = Locale.text("phase.CollapseWarning")
				overlay.Body.Text = Locale.text("msg.collapseChoice") .. "\n" .. Locale.text("msg.extractHint")
				btnA.Text = Locale.text("ui.grabMore")
				btnB.Text = Locale.text("ui.extract")
				btnA.Visible = true
				btnB.Visible = true
			else
				setShown(overlay, false)
			end
		elseif phase == "Results" then
			overlay:SetAttribute("CollapseShown", false)
			setShown(overlay, true)
			overlay.Head.Text = if state:GetAttribute("Outcome") == "Failed" then Locale.text("ui.failed") else Locale.text("ui.results")
			overlay.Body.Text = string.format(
				"%s  %s\n%s  %s\n%s  %s\n%s",
				Locale.text("ui.score"),
				tostring(state:GetAttribute("Score")),
				Locale.text("ui.loot"),
				tostring(state:GetAttribute("LootValue")),
				Locale.text("ui.points"),
				tostring(player:GetAttribute("Points") or 0),
				Locale.fromSource(tostring(state:GetAttribute("Message") or ""))
			)
			btnA.Text = Locale.text("ui.returnLobby")
			btnA.Visible = true
			btnB.Visible = false
		elseif phase == "Interfloor" then
			overlay:SetAttribute("CollapseShown", false)
			setShown(overlay, true)
			overlay.Head.Text = Locale.text("ui.interfloor")
			overlay.Body.Text = Locale.text("ui.continueHint")
			btnA.Text = Locale.text("ui.continue")
			btnB.Text = Locale.text("ui.endRun")
			btnA.Visible = true
			btnB.Visible = true
		else
			overlay:SetAttribute("CollapseShown", false)
			setShown(overlay, false)
		end
		setWorldLabelsHidden(room.Visible or shop.Visible or overlay.Visible)
		layout()
		refreshClassLabels()
		local _ = weight
	end

	state.AttributeChanged:Connect(refresh)
	for _, attr in ipairs({ "Carrying", "ClassId", "Points", "OwnedClasses", "ProfileSaved", "ProfileNote", "RoomId", "RoomHost", "RoomCapacity", "RoomCount", "RoomNames", "RoomState", "RoomCountdown" }) do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	refresh()

	local RunService = game:GetService("RunService")
	RunService.RenderStepped:Connect(function()
		local bob = math.sin(os.clock() * 1.4) * 3
		for _, frame in ipairs({ top, left, right, room, shop, overlay }) do
			local base = frame:GetAttribute("BaseY")
			if typeof(base) == "number" then
				frame.Position = UDim2.new(frame.Position.X.Scale, frame.Position.X.Offset, frame.Position.Y.Scale, base + bob)
			end
		end
	end)

	Net.event("Notify").OnClientEvent:Connect(function(text)
		if typeof(text) == "string" and tostring(state:GetAttribute("Phase")) ~= "CollapseWarning" then
			msg.Text = Locale.fromSource(text)
		end
	end)
end

return HudController
