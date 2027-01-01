-- Builds CC0 PBR skins and Blender hero meshes at runtime.
-- The place ships the pixel and mesh data; Studio does not need an upload for this path.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Base64 = require(ReplicatedStorage.Shared.Base64)
local PbrMaps = require(ReplicatedStorage.Assets.PbrMaps)
local HeroMeshes = require(ReplicatedStorage.Assets.HeroMeshes)

local PbrRuntime = {}

local ready = false
local images: { [string]: { Color: any, Normal: any, Roughness: any, Metalness: any? } } = {}
local cubeMesh: MeshPart? = nil
local heroTemplates: { [string]: MeshPart } = {}

local MATERIAL_MAP = {
	[Enum.Material.Concrete] = "Concrete",
	[Enum.Material.Slate] = "Concrete",
	[Enum.Material.Marble] = "Concrete",
	[Enum.Material.Mud] = "Concrete",
	[Enum.Material.Metal] = "Metal",
	[Enum.Material.DiamondPlate] = "Metal",
	[Enum.Material.Foil] = "Metal",
	[Enum.Material.CorrodedMetal] = "PaintedMetal",
	[Enum.Material.Fabric] = "Carpet",
	[Enum.Material.Wood] = "Wood",
	[Enum.Material.WoodPlanks] = "Wood",
	[Enum.Material.Cardboard] = "Wood",
}

local function makeImage(encoded: string)
	local size = Vector2.new(PbrMaps.Size, PbrMaps.Size)
	local image = AssetService:CreateEditableImage({ Size = size })
	if not image then
		return nil
	end
	image:WritePixelsBuffer(Vector2.zero, size, Base64.decode(encoded))
	local ok, result, content = pcall(function()
		return AssetService:CreateDataModelContentAsync(Content.fromObject(image))
	end)
	if ok and result == Enum.CreateContentResult.Success then
		return content
	end
	return Content.fromObject(image)
end

local function bakeMesh(editable)
	local content = Content.fromObject(editable)
	local ok, result, baked = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	if ok and result == Enum.CreateContentResult.Success then
		content = baked
	end
	return AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
end

local function unitCube(): MeshPart?
	local editable = AssetService:CreateEditableMesh()
	if not editable then
		return nil
	end
	-- 1x1x1 cube centered at origin, with per-face UVs.
	local faces = {
		{ Vector3.new(-0.5, -0.5, 0.5), Vector3.new(0.5, -0.5, 0.5), Vector3.new(0.5, 0.5, 0.5), Vector3.new(-0.5, 0.5, 0.5) },
		{ Vector3.new(0.5, -0.5, -0.5), Vector3.new(-0.5, -0.5, -0.5), Vector3.new(-0.5, 0.5, -0.5), Vector3.new(0.5, 0.5, -0.5) },
		{ Vector3.new(-0.5, -0.5, -0.5), Vector3.new(-0.5, -0.5, 0.5), Vector3.new(-0.5, 0.5, 0.5), Vector3.new(-0.5, 0.5, -0.5) },
		{ Vector3.new(0.5, -0.5, 0.5), Vector3.new(0.5, -0.5, -0.5), Vector3.new(0.5, 0.5, -0.5), Vector3.new(0.5, 0.5, 0.5) },
		{ Vector3.new(-0.5, 0.5, 0.5), Vector3.new(0.5, 0.5, 0.5), Vector3.new(0.5, 0.5, -0.5), Vector3.new(-0.5, 0.5, -0.5) },
		{ Vector3.new(-0.5, -0.5, -0.5), Vector3.new(0.5, -0.5, -0.5), Vector3.new(0.5, -0.5, 0.5), Vector3.new(-0.5, -0.5, 0.5) },
	}
	for _, face in ipairs(faces) do
		local ids = {}
		local uvs = {
			editable:AddUV(Vector2.new(0, 1)),
			editable:AddUV(Vector2.new(1, 1)),
			editable:AddUV(Vector2.new(1, 0)),
			editable:AddUV(Vector2.new(0, 0)),
		}
		for _, pos in ipairs(face) do
			table.insert(ids, editable:AddVertex(pos))
		end
		local f1 = editable:AddTriangle(ids[1], ids[2], ids[3])
		local f2 = editable:AddTriangle(ids[1], ids[3], ids[4])
		editable:SetFaceUVs(f1, { uvs[1], uvs[2], uvs[3] })
		editable:SetFaceUVs(f2, { uvs[1], uvs[3], uvs[4] })
	end
	return bakeMesh(editable)
end

local function meshFromData(data): MeshPart?
	local editable = AssetService:CreateEditableMesh()
	if not editable then
		return nil
	end
	local vertIds = {}
	local uvIds = {}
	for i = 1, #data.verts, 3 do
		table.insert(vertIds, editable:AddVertex(Vector3.new(data.verts[i], data.verts[i + 1], data.verts[i + 2])))
	end
	for i = 1, #data.uvs, 2 do
		table.insert(uvIds, editable:AddUV(Vector2.new(data.uvs[i], data.uvs[i + 1])))
	end
	for i = 1, #data.tris, 3 do
		local a, b, c = data.tris[i], data.tris[i + 1], data.tris[i + 2]
		local face = editable:AddTriangle(vertIds[a], vertIds[b], vertIds[c])
		editable:SetFaceUVs(face, { uvIds[a], uvIds[b], uvIds[c] })
	end
	return bakeMesh(editable)
end

local function appearance(mapName: string): SurfaceAppearance?
	local maps = images[mapName]
	if not maps then
		return nil
	end
	local surface = Instance.new("SurfaceAppearance")
	pcall(function()
		surface.ColorMapContent = maps.Color
	end)
	pcall(function()
		surface.NormalMapContent = maps.Normal
	end)
	pcall(function()
		surface.RoughnessMapContent = maps.Roughness
	end)
	if maps.Metalness then
		pcall(function()
			surface.MetalnessMapContent = maps.Metalness
		end)
	end
	return surface
end

function PbrRuntime.init(): boolean
	if ready then
		return true
	end
	local ok, err = pcall(function()
		for _, name in ipairs({ "Concrete", "PaintedMetal", "Metal", "Carpet", "Wood" }) do
			local src = PbrMaps[name]
			images[name] = {
				Color = makeImage(src.Color),
				Normal = makeImage(src.Normal),
				Roughness = makeImage(src.Roughness),
				Metalness = if src.Metalness then makeImage(src.Metalness) else nil,
			}
		end
		cubeMesh = unitCube()
		for _, name in ipairs({ "ElevatorDoor", "SupplyCrate", "FluorescentLamp", "DebrisCluster" }) do
			local data = HeroMeshes[name]
			if data then
				heroTemplates[name] = meshFromData(data)
			end
		end
	end)
	if not ok then
		warn("[SUBSIDENCE 999] PBR runtime unavailable: ", err)
		return false
	end
	ready = cubeMesh ~= nil
	return ready
end

function PbrRuntime.skinPart(part: BasePart)
	if not ready or not cubeMesh then
		return
	end
	if part:GetAttribute("PbrSkinned") == true or part.Transparency >= 1 then
		return
	end
	local mapName = MATERIAL_MAP[part.Material]
	if not mapName then
		return
	end
	if part.Size.X * part.Size.Y * part.Size.Z < 0.4 then
		return
	end
	local skin = cubeMesh:Clone()
	skin.Name = part.Name .. "_PBR"
	skin.Anchored = true
	skin.CanCollide = false
	skin.CanQuery = false
	skin.CanTouch = false
	skin.CastShadow = part.CastShadow
	skin.Size = part.Size
	skin.CFrame = part.CFrame
	skin.Color = part.Color
	skin.Material = part.Material
	local surface = appearance(mapName)
	if surface then
		surface.Parent = skin
	end
	skin.Parent = part
	-- Unanchor and weld so door tweens carry the skin. Static parts stay anchored.
	skin.Anchored = false
	skin.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part
	weld.Part1 = skin
	weld.Parent = skin
	part.Transparency = 1
	part:SetAttribute("PbrSkinned", true)
end

function PbrRuntime.skinTree(root: Instance)
	if not PbrRuntime.init() then
		return
	end
	for _, inst in ipairs(root:GetDescendants()) do
		if inst:IsA("BasePart") and not inst:IsA("MeshPart") then
			PbrRuntime.skinPart(inst)
		end
	end
end

function PbrRuntime.placeHero(name: string, cf: CFrame, scale: number, mapName: string, parent: Instance): MeshPart?
	if not PbrRuntime.init() then
		return nil
	end
	local template = heroTemplates[name]
	if not template then
		return nil
	end
	local mesh = template:Clone()
	mesh.Name = name
	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CFrame = cf
	mesh.Size = template.Size * scale
	local surface = appearance(mapName)
	if surface then
		surface.Parent = mesh
	end
	mesh.Parent = parent
	return mesh
end

return PbrRuntime
