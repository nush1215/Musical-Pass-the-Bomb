-- Services
local Players = game:GetService("Players")

-- Camera shake for getting smacked by the bat; the attacker's smaller kick
-- is played predictively in Client/Components/Bat.luau.
return function()
	local localPlayer = Players.LocalPlayer
	local CameraController = require(localPlayer.PlayerScripts.Client.Controllers.CameraController)

	CameraController:ShakeCustom(3, 8, 0, 0.6)
end
