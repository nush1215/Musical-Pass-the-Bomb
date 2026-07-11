-- Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Player
local PlayerGui = Players.LocalPlayer.PlayerGui

-- Shared
local RandomAbility = require(ReplicatedStorage.Shared.Config.RandomAbility)

--
local UIController

--
local OddsController = {
	_populated = false,
}

-- Builds one row per rollable ability (icon + name + drop chance). Odds are
-- static, so this only runs once.
function OddsController:_populate()
	if self._populated then
		return
	end
	self._populated = true

	local scrollingFrame = self.UI.Holder.Container.ScrollingFrame

	for i, entry in RandomAbility.GetOdds() do
		local item = self._entryTemplate:Clone()
		item.Icon.Image = entry.Config.Icon or ""
		item.BrainrotName.Text = entry.Config.Name or entry.Ability
		item.Odds.Text = string.format("%.1f%%", entry.Chance * 100)
		item.LayoutOrder = i
		item.Visible = true
		item.Parent = scrollingFrame
	end
end

function OddsController:Open()
	self:_populate()
	UIController:OpenFrame(self.UI.Holder)
end

function OddsController:OnInit()
	UIController = require(script.Parent.UIController)

	self.UI = PlayerGui:WaitForChild("OddsUI")

	-- Pull the template out of the grid so it isn't rendered as a real row; keep a
	-- reference to clone from.
	local scrollingFrame = self.UI.Holder.Container.ScrollingFrame
	self._entryTemplate = scrollingFrame:WaitForChild("EntryTemplate")
	self._entryTemplate.Parent = nil
end

function OddsController:OnStart()
	local oddsButton = PlayerGui:WaitForChild("GameUI"):WaitForChild("RandomAbility"):WaitForChild("Odds")

	UIController:BindButtonClick(oddsButton, function()
		self:Open()
	end, true)

	UIController:BindButtonClick(self.UI.Holder.Exit, function()
		UIController:CloseFrame(self.UI.Holder)
	end, true)
end

return OddsController
