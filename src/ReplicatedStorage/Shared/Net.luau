local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local REMOTES = {
	"ReadyToggle",
	"SelectClass",
	"Interact",
	"Drop",
	"SetSprint",
	"SetFlashlight",
	"ChooseContinue",
	"ReturnLobby",
	"RoomLeave",
	"RoomCapacity",
	"RoomStart",
	"BuyClass",
	"Fx",
	"Notify",
}

local Net = {}

local function folder(): Folder
	local existing = ReplicatedStorage:FindFirstChild("Net")
	if existing and existing:IsA("Folder") then
		return existing
	end
	if RunService:IsServer() then
		local created = Instance.new("Folder")
		created.Name = "Net"
		created.Parent = ReplicatedStorage
		return created
	end
	return ReplicatedStorage:WaitForChild("Net") :: Folder
end

function Net.serverInit()
	local netFolder = folder()
	for _, name in ipairs(REMOTES) do
		if not netFolder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = netFolder
		end
	end
end

function Net.event(name: string): RemoteEvent
	local netFolder = folder()
	local remote = netFolder:WaitForChild(name, 30)
	assert(remote and remote:IsA("RemoteEvent"), "Missing remote " .. name)
	return remote
end

return Net
