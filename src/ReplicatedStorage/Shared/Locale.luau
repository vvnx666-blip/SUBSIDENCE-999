-- Client and server helper around the in-experience localization table.
-- English is the source. Manual table entries win over Roblox automatic translation.
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocaleData = require(script.Parent.LocaleData)

local Locale = {}

local translator: Translator? = nil
local installed = false

local SUFFIXES = {
	{ " connected the elevator battery.", "msg.battery" },
	{ " secured the cargo in the hold.", "msg.stowed" },
	{ " is down. Move close and use the interact control.", "msg.downed" },
	{ " did not survive this floor.", "msg.lost" },
	{ " removed a support column. Stability dropped.", "msg.column" },
}

function Locale.installTable()
	if installed then
		return
	end
	local existing = LocalizationService:FindFirstChild("SubsidenceTable")
	local localizationTable: LocalizationTable
	if existing and existing:IsA("LocalizationTable") then
		localizationTable = existing
	else
		localizationTable = Instance.new("LocalizationTable")
		localizationTable.Name = "SubsidenceTable"
		localizationTable.Parent = LocalizationService
	end
	pcall(function()
		localizationTable.SourceLocaleId = LocaleData.SourceLocale
	end)
	localizationTable:SetEntries(LocaleData.entries())
	installed = true
end

function Locale.bindClient()
	Locale.installTable()
	local player = Players.LocalPlayer
	local ok, result = pcall(function()
		return LocalizationService:GetTranslatorForPlayerAsync(player)
	end)
	if ok then
		translator = result
	end
end

local function playerLocale(): string
	local locale = "en-us"
	if RunService:IsClient() then
		locale = string.lower(Players.LocalPlayer.LocaleId or "en-us")
	end
	if string.sub(locale, 1, 7) == "zh-hans" or locale == "zh-cn" or locale == "zh" then
		return "zh-cn"
	end
	if string.sub(locale, 1, 7) == "zh-hant" or locale == "zh-tw" or locale == "zh-hk" then
		return "zh-tw"
	end
	if string.sub(locale, 1, 2) == "pt" then
		return "pt-br"
	end
	if string.sub(locale, 1, 2) == "es" then
		return "es-es"
	end
	if string.sub(locale, 1, 2) == "en" then
		return "en-us"
	end
	return locale
end

local function fromTable(key: string): string?
	local locale = playerLocale()
	for _, row in ipairs(LocaleData.Rows) do
		if row[1] == key then
			if locale == "en-us" then
				return row[2]
			end
			for index, code in ipairs(LocaleData.Locales) do
				if locale == code then
					return row[index + 2]
				end
			end
			local lang = string.sub(locale, 1, 2)
			if lang ~= "zh" then
				for index, code in ipairs(LocaleData.Locales) do
					if string.sub(code, 1, 2) == lang then
						return row[index + 2]
					end
				end
			end
			return row[2]
		end
	end
	return nil
end

function Locale.text(key: string): string
	local source = LocaleData.sourceOf(key) or key
	if translator then
		local ok, translated = pcall(function()
			return translator:Translate(game, source)
		end)
		if ok and typeof(translated) == "string" and translated ~= "" then
			return translated
		end
	end
	return fromTable(key) or source
end

function Locale.source(key: string): string
	return LocaleData.sourceOf(key) or key
end

function Locale.fromSource(text: string): string
	if text == "" then
		return text
	end
	for _, row in ipairs(LocaleData.Rows) do
		if row[2] == text then
			return Locale.text(row[1])
		end
	end
	for _, pair in ipairs(SUFFIXES) do
		local suffix = pair[1]
		if string.sub(text, -#suffix) == suffix then
			local name = string.sub(text, 1, #text - #suffix)
			return name .. Locale.text(pair[2])
		end
	end
	local revivedAt = string.find(text, " revived ", 1, true)
	if revivedAt then
		local medic = string.sub(text, 1, revivedAt - 1)
		local target = string.sub(text, revivedAt + 9)
		return medic .. Locale.text("msg.revived") .. target
	end
	local joinedAt = string.find(text, "Joined room ", 1, true)
	if joinedAt == 1 then
		return Locale.text("msg.joined") .. string.sub(text, 13)
	end
	local roomId, roomCount, roomCap = string.match(text, "^Room (%d+)\n(%d+)/(%d+)$")
	if roomId then
		return Locale.text("ui.room") .. " " .. roomId .. "\n" .. roomCount .. "/" .. roomCap
	end
	local boughtAt = string.find(text, "Purchased ", 1, true)
	if boughtAt == 1 then
		return Locale.text("msg.purchased") .. Locale.fromSource(string.sub(text, 11))
	end
	local payoutAt = string.find(text, " Each player received ", 1, true)
	if payoutAt then
		local head = string.sub(text, 1, payoutAt - 1)
		local amount = string.match(text, "Each player received (%d+) points%.")
		if amount then
			return Locale.fromSource(head) .. " " .. Locale.text("msg.payoutEach") .. amount .. Locale.text("msg.payoutEachEnd")
		end
	end
	local costAt = string.find(text, " costs ", 1, true)
	if costAt then
		local className = string.sub(text, 1, costAt - 1)
		local rest = string.sub(text, costAt + 7)
		local amount = string.match(rest, "^(%d+) points%. Open the character shop to buy this character%.$")
		if amount then
			return Locale.fromSource(className) .. Locale.text("msg.costs") .. amount .. Locale.text("msg.costsEnd")
		end
	end
	if string.sub(text, -#(" Points were not written to the save.")) == " Points were not written to the save." then
		return Locale.fromSource(string.sub(text, 1, #text - #" Points were not written to the save.")) .. " " .. Locale.text("msg.payoutNone")
	end
	if string.sub(text, -#(" Some players' points were not written to the save.")) == " Some players' points were not written to the save." then
		return Locale.fromSource(string.sub(text, 1, #text - #" Some players' points were not written to the save.")) .. " " .. Locale.text("msg.payoutPartial")
	end
	local choseAt = string.find(text, " selected ", 1, true)
	if choseAt then
		local name = string.sub(text, 1, choseAt - 1)
		local className = string.sub(text, choseAt + 10)
		return name .. Locale.text("msg.selected") .. Locale.fromSource(className)
	end
	if translator then
		local ok, translated = pcall(function()
			return translator:Translate(game, text)
		end)
		if ok and typeof(translated) == "string" and translated ~= "" then
			return translated
		end
	end
	return text
end

return Locale
