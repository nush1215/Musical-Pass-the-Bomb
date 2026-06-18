--[[
	GameZoneManager

	Keeps the arena play area (workspace.Main.GameZone) clear of anyone who is
	not an active match participant.

	While a match is active, this sweeps the zone roughly every 0.5s and teleports
	any player inside who is not in the game (e.g. lobby/spectating/"choosing"
	players who wandered in) back to the lobby spawn.

	Detection uses ZonePlus. The GameZone part is created in Studio; if it is
	missing this manager warns and no-ops so nothing errors.
]]

-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Packages
local Packages = ReplicatedStorage.Packages
local Zone = require(Packages.ZonePlus)

-- How often the zone is swept while a match is running.
local SWEEP_INTERVAL = 0.5

--
local RoundManager

--
local GameZoneManager = {}

local function teleportToSpawn(player: Player)
	local character = player.Character
	local lobbySpawn = workspace:FindFirstChild("Spawn")
	if character and lobbySpawn then
		character:PivotTo(lobbySpawn:GetPivot() * CFrame.new(0, 3, 0))
	end
end

function GameZoneManager:_setupZone()
	local main = workspace:FindFirstChild("Main")
	local gameZonePart = main and main:FindFirstChild("GameZone")
	if not gameZonePart then
		warn("GameZoneManager: workspace.Main.GameZone not found; zone disabled")
		return
	end

	local zone = Zone.new(gameZonePart)

	while task.wait(SWEEP_INTERVAL) do
		if not RoundManager:IsMatchActive() then
			continue
		end

		for _, player in zone:getPlayers() do
			if RoundManager:IsPlayerInActiveMatch(player) then
				continue
			end
			-- Leave players alone while they're deciding to respawn / leave.
			if RoundManager:HasPendingEliminationChoice(player) then
				continue
			end
			-- Not in the game / in choosing mode -> eject to spawn.
			teleportToSpawn(player)
		end
	end
end

function GameZoneManager:OnInit()
	RoundManager = require(script.Parent.RoundManager)
end

function GameZoneManager:OnStart()
	task.spawn(self._setupZone, self)
end

return GameZoneManager
