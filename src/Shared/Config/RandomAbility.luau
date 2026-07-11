-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--
local Abilities = ReplicatedStorage.Shared.Abilities

--
local RandomAbility = {}

RandomAbility.COMMON_WEIGHT = 10 -- Coin-purchasable abilities
RandomAbility.RARE_WEIGHT = 1 -- Robux-only abilities (Nuke, Music Countdown)

export type PoolEntry = {
	Ability: string,
	Config: { [string]: any },
	Weight: number,
	Chance: number,
}

-- Every ability with its roll weight. Single source of truth shared by the
-- server roll (AbilitiesManager:GrantRandomAbility) and the client odds UI.
function RandomAbility.GetPool(): { PoolEntry }
	local entries = {}

	for _, folder in Abilities:GetChildren() do
		local config = require(folder.Config)
		local weight = config.IsRobuxPurchase and RandomAbility.RARE_WEIGHT or RandomAbility.COMMON_WEIGHT
		table.insert(entries, {
			Ability = folder.Name,
			Config = config,
			Weight = weight,
			Chance = 0,
		})
	end

	return entries
end

-- GetPool plus each entry's Chance (0..1), sorted by descending chance.
function RandomAbility.GetOdds(): { PoolEntry }
	local entries = RandomAbility.GetPool()

	local total = 0
	for _, entry in entries do
		total += entry.Weight
	end

	for _, entry in entries do
		entry.Chance = total > 0 and entry.Weight / total or 0
	end

	table.sort(entries, function(a, b)
		return a.Chance > b.Chance
	end)

	return entries
end

return RandomAbility
