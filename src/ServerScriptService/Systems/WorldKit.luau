local WorldKit = {}

local WORN: { [Enum.Material]: boolean } = {
	[Enum.Material.Concrete] = true,
	[Enum.Material.Pavement] = true,
	[Enum.Material.Sandstone] = true,
	[Enum.Material.Slate] = true,
	[Enum.Material.Limestone] = true,
	[Enum.Material.Brick] = true,
	[Enum.Material.Plaster] = true,
	[Enum.Material.Fabric] = true,
	[Enum.Material.Carpet] = true,
	[Enum.Material.Wood] = true,
	[Enum.Material.WoodPlanks] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Ground] = true,
}

local function wornColor(color: Color3, key: string): Color3
	local n = 0
	for i = 1, #key do
		n += string.byte(key, i)
	end
	local d = ((n % 11) - 5) / 255
	return Color3.new(math.clamp(color.R + d, 0, 1), math.clamp(color.G + d * 0.92, 0, 1), math.clamp(color.B + d * 0.84, 0, 1))
end

function WorldKit.part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, extra: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = if WORN[material] then wornColor(color, name .. tostring(math.floor(cf.Position.X)) .. tostring(math.floor(cf.Position.Z))) else color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = true
	if material == Enum.Material.Metal or material == Enum.Material.DiamondPlate or material == Enum.Material.Foil then
		p.Reflectance = 0.16
	elseif material == Enum.Material.Glass then
		p.Reflectance = 0.08
	elseif material == Enum.Material.Marble then
		p.Reflectance = 0.06
	elseif material == Enum.Material.Limestone or material == Enum.Material.Slate then
		p.Reflectance = 0.04
	elseif material == Enum.Material.CorrodedMetal then
		p.Reflectance = 0.08
	elseif material == Enum.Material.Wood or material == Enum.Material.WoodPlanks then
		p.Reflectance = 0.04
	elseif material == Enum.Material.Concrete or material == Enum.Material.Pavement or material == Enum.Material.Sandstone or material == Enum.Material.Brick then
		p.Reflectance = 0.02
	end
	if extra then
		for key, value in pairs(extra) do
			(p :: any)[key] = value
		end
	end
	p.Parent = parent
	return p
end

function WorldKit.hazeDisc(parent: Instance, name: string, diameter: number, cf: CFrame, color: Color3, transparency: number): Part
	local disc = WorldKit.part(parent, name, Vector3.new(0.08, diameter, diameter), cf, color, Enum.Material.Neon, {
		CanCollide = false,
		Transparency = transparency,
	})
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.08, diameter, diameter)
	disc.CFrame = cf
	disc.CastShadow = false
	disc.Reflectance = 0
	return disc
end

function WorldKit.softGlow(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local glow = WorldKit.part(parent, name, size, cf, color, Enum.Material.Neon, {
		CanCollide = false,
		Transparency = 0.62,
	})
	glow.CastShadow = false
	glow.Reflectance = 0
	return glow
end

function WorldKit.hazeMist(parent: BasePart, color: Color3)
	local mist = Instance.new("ParticleEmitter")
	mist.Name = "Haze"
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Enabled = true
	mist.Rate = 5
	mist.Lifetime = NumberRange.new(1.6, 2.4)
	mist.Speed = NumberRange.new(0.15, 0.4)
	mist.SpreadAngle = Vector2.new(180, 180)
	mist.EmissionDirection = Enum.NormalId.Top
	mist.Rotation = NumberRange.new(0, 360)
	mist.RotSpeed = NumberRange.new(-12, 12)
	mist.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.1),
		NumberSequenceKeypoint.new(0.45, 2.1),
		NumberSequenceKeypoint.new(1, 2.6),
	})
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.62),
		NumberSequenceKeypoint.new(0.6, 0.78),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Color = ColorSequence.new(color)
	mist.LightEmission = 0.85
	mist.LightInfluence = 0
	mist.ZOffset = 0.4
	mist.Acceleration = Vector3.new(0, 0.25, 0)
	mist.Parent = parent
	return mist
end

function WorldKit.wedge(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): WedgePart
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

function WorldKit.billboard(parent: BasePart, text: string, color: Color3, size: Vector2?)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	-- BillboardGui scale is in studs, so labels stay in the world instead of filling the screen.
	gui.Size = UDim2.fromScale((size and size.X) or 4, (size and size.Y) or 1.05)
	gui.StudsOffset = Vector3.new(0, math.min(parent.Size.Y, 2.2) * 0.5 + 1.1, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 12
	gui.LightInfluence = 0
	gui.ClipsDescendants = false
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Font.new("rbxasset://fonts/families/SourceHanSansCN.json", Enum.FontWeight.Bold)
	label.Text = text
	label.AutoLocalize = string.find(text, "SUBSIDENCE", 1, true) == nil and text ~= "THE RIG"
	label.TextColor3 = color
	label.TextScaled = true
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.None
	label.TextStrokeTransparency = 0.28
	label.Parent = gui
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 18
	limit.MinTextSize = 10
	limit.Parent = label
	return gui
end

function WorldKit.surfaceText(part: BasePart, face: Enum.NormalId, text: string, color: Color3, bg: Color3?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = bg or Color3.fromRGB(12, 14, 16)
	label.BackgroundTransparency = if bg then 0.15 else 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Font.new("rbxasset://fonts/families/SourceHanSansCN.json", Enum.FontWeight.Bold)
	label.Text = text
	label.AutoLocalize = string.find(text, "SUBSIDENCE", 1, true) == nil and text ~= "THE RIG"
	label.TextColor3 = color
	label.TextScaled = true
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.None
	label.Parent = gui
	return gui
end

function WorldKit.pointLight(parent: BasePart, color: Color3, brightness: number, range: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = true
	light.Parent = parent
	return light
end

function WorldKit.spot(parent: BasePart, face: Enum.NormalId, color: Color3, brightness: number, range: number, angle: number): SpotLight
	local light = Instance.new("SpotLight")
	light.Face = face
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Angle = angle
	light.Shadows = true
	light.Parent = parent
	return light
end

function WorldKit.sparks(parent: BasePart, rate: number?)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Enabled = true
	sparks.Rate = rate or 3
	sparks.Lifetime = NumberRange.new(1.4, 2.2)
	sparks.Speed = NumberRange.new(0.15, 0.55)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Rotation = NumberRange.new(0, 360)
	sparks.RotSpeed = NumberRange.new(-20, 20)
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.28),
		NumberSequenceKeypoint.new(0.4, 0.52),
		NumberSequenceKeypoint.new(1, 0.08),
	})
	sparks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.7, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 196, 120), Color3.fromRGB(255, 168, 84))
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.ZOffset = 1
	sparks.Acceleration = Vector3.new(0, 0.15, 0)
	sparks.Parent = parent
	return sparks
end

function WorldKit.sound(parent: Instance, id: string, volume: number, looped: boolean, speed: number?): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.Looped = looped
	sound.PlaybackSpeed = speed or 1
	sound.RollOffMaxDistance = 80
	sound.Parent = parent
	return sound
end

return WorldKit
