-- Real DataStore access. Studio without API access fails closed; callers must not invent a save.
local DataStoreServiceRoblox = game:GetService("DataStoreService")

local DataStoreService = {}

local STORE_NAME = "Subsidence999_Profiles_v1"
local store: DataStore? = nil
local lastError = ""

local function getStore(): DataStore?
	if store then
		return store
	end
	local ok, result = pcall(function()
		return DataStoreServiceRoblox:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
		return store
	end
	lastError = tostring(result)
	return nil
end

function DataStoreService.lastError(): string
	return lastError
end

function DataStoreService.load(userId: number): (boolean, any)
	local dataStore = getStore()
	if not dataStore then
		return false, nil
	end
	local ok, result = pcall(function()
		return dataStore:GetAsync("u_" .. tostring(userId))
	end)
	if not ok then
		lastError = tostring(result)
		return false, nil
	end
	return true, result
end

function DataStoreService.save(userId: number, payload: any): boolean
	local dataStore = getStore()
	if not dataStore then
		return false
	end
	local ok, err = pcall(function()
		dataStore:UpdateAsync("u_" .. tostring(userId), function()
			return payload
		end)
	end)
	if not ok then
		lastError = tostring(err)
		return false
	end
	return true
end

return DataStoreService
