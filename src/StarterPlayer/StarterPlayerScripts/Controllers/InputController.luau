local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Net = require(ReplicatedStorage.Shared.Net)

local InputController = {}

local flashlight = false

function InputController.start()
	local player = Players.LocalPlayer

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			Net.event("SetSprint"):FireServer(true)
		elseif input.KeyCode == Enum.KeyCode.E then
			Net.event("Interact"):FireServer()
		elseif input.KeyCode == Enum.KeyCode.G then
			Net.event("Drop"):FireServer()
		elseif input.KeyCode == Enum.KeyCode.F then
			flashlight = not flashlight
			Net.event("SetFlashlight"):FireServer(flashlight)
		elseif input.KeyCode == Enum.KeyCode.R and player:GetAttribute("Ready") ~= nil then
			-- Ready is E on the console; R is unused on purpose.
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.RightShift then
			Net.event("SetSprint"):FireServer(false)
		end
	end)
end

return InputController
