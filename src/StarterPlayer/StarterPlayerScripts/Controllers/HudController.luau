local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage.Shared.Net)

local HudController = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local state: Folder

local function safeFont(weight: Enum.FontWeight): Font
	local ok, font = pcall(function()
		return Font.new("rbxasset://fonts/families/SourceHanSansCN.json", weight)
	end)
	if ok then
		return font
	end
	return Font.fromEnum(Enum.Font.Gotham)
end

local FONT = safeFont(Enum.FontWeight.Medium)
local FONT_BOLD = safeFont(Enum.FontWeight.Bold)

local function label(parent, name, text, size, pos, bold)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.FontFace = if bold then FONT_BOLD else FONT
	t.Text = text
	t.TextColor3 = Color3.fromRGB(226, 220, 204)
	t.TextScaled = true
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = parent
	return t
end

local function panel(parent, name, size, pos)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.BackgroundColor3 = Color3.fromRGB(8, 10, 12)
	f.BackgroundTransparency = 0.22
	f.BorderSizePixel = 0
	f.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 108, 78)
	stroke.Thickness = 1
	stroke.Transparency = 0.35
	stroke.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = f
	return f
end

local function meter(parent, name, y, color)
	local wrap = Instance.new("Frame")
	wrap.Name = name
	wrap.BackgroundTransparency = 1
	wrap.Size = UDim2.new(1, 0, 0, 28)
	wrap.Position = UDim2.fromOffset(0, y)
	wrap.Parent = parent
	label(wrap, "Caption", name, UDim2.new(0.38, 0, 1, 0), UDim2.fromScale(0, 0), false)
	local barBg = Instance.new("Frame")
	barBg.Name = "Bg"
	barBg.BackgroundColor3 = Color3.fromRGB(24, 26, 28)
	barBg.BorderSizePixel = 0
	barBg.Size = UDim2.new(0.42, 0, 0.42, 0)
	barBg.Position = UDim2.new(0.38, 0, 0.3, 0)
	barBg.Parent = wrap
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = barBg
	label(wrap, "Value", "0", UDim2.new(0.18, 0, 1, 0), UDim2.new(0.82, 0, 0, 0), true)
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

function HudController.start()
	state = ReplicatedStorage:WaitForChild("RunState") :: Folder
	gui = Instance.new("ScreenGui")
	gui.Name = "SubsidenceHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local top = panel(gui, "Top", UDim2.fromOffset(360, 86), UDim2.new(0.5, -180, 0, 18))
	label(top, "Title", "SUBSIDENCE 999", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 0), true).TextColor3 = Color3.fromRGB(214, 196, 140)
	label(top, "Phase", "", UDim2.new(1, 0, 0, 20), UDim2.fromOffset(0, 24), false)
	label(top, "Timer", "", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 46), true)

	local left = panel(gui, "Rig", UDim2.fromOffset(280, 168), UDim2.new(0, 18, 1, -196))
	label(left, "Head", "THE RIG", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 0), true)
	meter(left, "电量", 24, Color3.fromRGB(120, 196, 150))
	meter(left, "承重", 54, Color3.fromRGB(214, 176, 86))
	meter(left, "缆绳", 84, Color3.fromRGB(196, 92, 72))
	meter(left, "稳定", 114, Color3.fromRGB(120, 168, 196))

	local right = panel(gui, "Raid", UDim2.fromOffset(240, 118), UDim2.new(1, -258, 1, -146))
	label(right, "Exits", "", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 0), true)
	label(right, "Carry", "", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 26), false)
	label(right, "Class", "", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 52), false)
	label(right, "Hint", "WASD 移动  Shift 冲刺  E 交互  F 手电  G 放下", UDim2.new(1, 0, 0, 28), UDim2.fromOffset(0, 76), false)

	local msg = label(gui, "Message", "", UDim2.new(0.6, 0, 0, 28), UDim2.new(0.2, 0, 0, 112), false)
	msg.TextXAlignment = Enum.TextXAlignment.Center
	msg.TextColor3 = Color3.fromRGB(236, 226, 196)

	local overlay = panel(gui, "Overlay", UDim2.fromOffset(420, 240), UDim2.new(0.5, -210, 0.5, -120))
	overlay.Visible = false
	label(overlay, "Head", "", UDim2.new(1, 0, 0, 32), UDim2.fromOffset(0, 8), true).TextXAlignment = Enum.TextXAlignment.Center
	label(overlay, "Body", "", UDim2.new(1, 0, 0, 90), UDim2.fromOffset(0, 50), false).TextXAlignment = Enum.TextXAlignment.Center
	local btnA = Instance.new("TextButton")
	btnA.Name = "Primary"
	btnA.Size = UDim2.new(0.7, 0, 0, 36)
	btnA.Position = UDim2.new(0.15, 0, 1, -88)
	btnA.BackgroundColor3 = Color3.fromRGB(46, 72, 62)
	btnA.TextColor3 = Color3.fromRGB(230, 236, 220)
	btnA.FontFace = FONT_BOLD
	btnA.TextScaled = true
	btnA.Parent = overlay
	local btnB = btnA:Clone()
	btnB.Name = "Secondary"
	btnB.Position = UDim2.new(0.15, 0, 1, -46)
	btnB.BackgroundColor3 = Color3.fromRGB(62, 42, 38)
	btnB.Parent = overlay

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

	local function refresh()
		local phase = tostring(state:GetAttribute("Phase") or "Lobby")
		top.Phase.Text = string.format("%s   第 %s 层", phaseNames[phase] or phase, tostring(state:GetAttribute("Floor") or 0))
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

		right.Exits.Text = string.format("出舱  %s / %s", tostring(state:GetAttribute("ExitsLeft")), tostring(state:GetAttribute("ExitsMax")))
		local carrying = player:GetAttribute("Carrying")
		local weight = player:GetAttribute("CarriedWeight") or 0
		if typeof(carrying) == "string" and carrying ~= "" then
			right.Carry.Text = string.format("负重  %s  %skg", carrying, tostring(weight))
		else
			right.Carry.Text = "负重  空手"
		end
		right.Class.Text = "职业  " .. tostring(player:GetAttribute("ClassId") or "")
		msg.Text = tostring(state:GetAttribute("Message") or "")

		if phase == "Results" then
			overlay.Visible = true
			overlay.Head.Text = if state:GetAttribute("Outcome") == "Failed" then "撤离失败" else "航段结算"
			overlay.Body.Text = string.format(
				"得分  %s\n物资  %s\n缆绳  %s\n\n%s",
				tostring(state:GetAttribute("Score")),
				tostring(state:GetAttribute("LootValue")),
				tostring(state:GetAttribute("Cable")),
				tostring(state:GetAttribute("Message"))
			)
			btnA.Text = "返回大厅，再次下潜"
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
	end

	state.AttributeChanged:Connect(refresh)
	player:GetAttributeChangedSignal("Carrying"):Connect(refresh)
	player:GetAttributeChangedSignal("ClassId"):Connect(refresh)
	refresh()

	Net.event("Notify").OnClientEvent:Connect(function(text)
		if typeof(text) == "string" then
			msg.Text = text
			msg.TextTransparency = 0
			TweenService:Create(msg, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
		end
	end)
end

return HudController
