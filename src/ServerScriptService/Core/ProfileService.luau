-- Points and owned characters. A purchase or payout is real only after DataStore accepts the write.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClassConfig = require(ReplicatedStorage.Configs.ClassConfig)
local EconomyConfig = require(ReplicatedStorage.Configs.EconomyConfig)
local DataStoreService = require(script.Parent.DataStoreService)

local ProfileService = {}

type Profile = {
	points: number,
	owned: { [string]: boolean },
	saved: boolean,
	loaded: boolean,
}

local profiles: { [number]: Profile } = {}

local function blank(): Profile
	return {
		points = 0,
		owned = { Hauler = true },
		saved = false,
		loaded = false,
	}
end

local function sanitize(raw: any): Profile
	local profile = blank()
	if typeof(raw) ~= "table" then
		return profile
	end
	if typeof(raw.points) == "number" then
		profile.points = math.max(0, math.floor(raw.points))
	end
	if typeof(raw.owned) == "table" then
		for _, id in ipairs(ClassConfig.Order) do
			if raw.owned[id] == true then
				profile.owned[id] = true
			end
		end
	end
	profile.owned.Hauler = true
	return profile
end

local function payloadOf(profile: Profile)
	local owned = {}
	for _, id in ipairs(ClassConfig.Order) do
		if profile.owned[id] then
			owned[id] = true
		end
	end
	return {
		points = profile.points,
		owned = owned,
	}
end

local function publish(player: Player, profile: Profile)
	player:SetAttribute("Points", profile.points)
	player:SetAttribute("ProfileSaved", profile.saved)
	local owned = {}
	for _, id in ipairs(ClassConfig.Order) do
		if profile.owned[id] then
			table.insert(owned, id)
		end
	end
	player:SetAttribute("OwnedClasses", table.concat(owned, ","))
	local selected = tostring(player:GetAttribute("ClassId") or ClassConfig.Default)
	if not profile.owned[selected] then
		player:SetAttribute("ClassId", ClassConfig.Default)
	end
end

function ProfileService.get(player: Player): Profile
	local profile = profiles[player.UserId]
	if not profile then
		profile = blank()
		profiles[player.UserId] = profile
	end
	return profile
end

function ProfileService.owns(player: Player, classId: string): boolean
	local profile = ProfileService.get(player)
	return profile.owned[classId] == true
end

function ProfileService.load(player: Player)
	local profile = blank()
	profiles[player.UserId] = profile
	local ok, raw = DataStoreService.load(player.UserId)
	if not ok then
		profile.loaded = true
		profile.saved = false
		publish(player, profile)
		player:SetAttribute("ProfileNote", "存档不可用。积分和购买已关闭，免费职业仍可使用。")
		return
	end
	if raw == nil then
		profile.points = EconomyConfig.StartingPoints
		profile.owned.Hauler = true
		profile.loaded = true
		local saved = DataStoreService.save(player.UserId, payloadOf(profile))
		profile.saved = saved
		if not saved then
			profile.points = 0
			player:SetAttribute("ProfileNote", "新存档未能写入。购买已关闭。")
		else
			player:SetAttribute("ProfileNote", "")
		end
		publish(player, profile)
		return
	end
	local loaded = sanitize(raw)
	loaded.loaded = true
	loaded.saved = true
	profiles[player.UserId] = loaded
	player:SetAttribute("ProfileNote", "")
	publish(player, loaded)
end

function ProfileService.purchase(player: Player, classId: string): (boolean, string)
	local info = ClassConfig.Classes[classId]
	if not info then
		return false, "没有这个职业。"
	end
	local profile = ProfileService.get(player)
	if not profile.loaded then
		return false, "存档还在读取。"
	end
	if not profile.saved then
		return false, "存档不可用，购买没有完成。"
	end
	if profile.owned[classId] then
		return false, "已经拥有这个职业。"
	end
	local price = EconomyConfig.priceOf(classId)
	if price <= 0 then
		return false, "这个职业不出售。"
	end
	if profile.points < price then
		return false, "积分不足。"
	end

	local nextProfile = sanitize(payloadOf(profile))
	nextProfile.points -= price
	nextProfile.owned[classId] = true
	nextProfile.loaded = true
	local saved = DataStoreService.save(player.UserId, payloadOf(nextProfile))
	if not saved then
		return false, "存档写入失败，购买没有完成，积分未扣除。"
	end
	nextProfile.saved = true
	profiles[player.UserId] = nextProfile
	publish(player, nextProfile)
	return true, "已购买 " .. info.nameZh
end

function ProfileService.award(player: Player, amount: number): boolean
	if amount <= 0 then
		return true
	end
	local profile = ProfileService.get(player)
	if not profile.saved then
		player:SetAttribute("ProfileNote", "本局积分未能写入存档。")
		return false
	end
	local nextProfile = sanitize(payloadOf(profile))
	nextProfile.points += math.floor(amount)
	nextProfile.loaded = true
	local saved = DataStoreService.save(player.UserId, payloadOf(nextProfile))
	if not saved then
		player:SetAttribute("ProfileNote", "本局积分未能写入存档。")
		return false
	end
	nextProfile.saved = true
	profiles[player.UserId] = nextProfile
	publish(player, nextProfile)
	return true
end

function ProfileService.forget(player: Player)
	profiles[player.UserId] = nil
end

function ProfileService.bind()
	Players.PlayerAdded:Connect(function(player)
		ProfileService.load(player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(ProfileService.load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		ProfileService.forget(player)
	end)
end

return ProfileService
