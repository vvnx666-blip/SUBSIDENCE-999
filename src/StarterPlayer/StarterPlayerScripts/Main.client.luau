local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Locale = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Locale"))

Locale.bindClient()
ReplicatedStorage:WaitForChild("Shared")
ReplicatedStorage:WaitForChild("Net")
ReplicatedStorage:WaitForChild("RunState")

local Controllers = script.Parent:WaitForChild("Controllers")
require(Controllers:WaitForChild("IntroController")).start()
require(Controllers:WaitForChild("HudController")).start()
require(Controllers:WaitForChild("InputController")).start()
require(Controllers:WaitForChild("CameraController")).start()
require(Controllers:WaitForChild("AudioController")).start()
require(Controllers:WaitForChild("TouchController")).start()
require(Controllers:WaitForChild("PromptController")).start()
require(Controllers:WaitForChild("StoryController")).start()

print("[SUBSIDENCE 999] client ready")
