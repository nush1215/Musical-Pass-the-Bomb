-- Services
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Packages
local Packages = ReplicatedStorage.Packages
local Signal = require(Packages.Signal)

-- Local Player
local LocalPlayer = Players.LocalPlayer

-- The policy dictionary returned by PolicyService:GetPolicyInfoForPlayerAsync.
export type PolicyInfo = {
	AreAdsAllowed: boolean,
	ArePaidRandomItemsRestricted: boolean,
	IsContentSharingAllowed: boolean,
	IsEligibleToPurchaseCommerceProduct: boolean,
	IsEligibleToPurchaseSubscription: boolean,
	IsPaidItemTradingAllowed: boolean,
	IsPhotoToAvatarAllowed: boolean,
	IsSubjectToChinaPolicies: boolean,
	AllowedExternalLinkReferences: { string },
}

-- How many times to retry the (web-backed) policy fetch before giving up.
local MAX_ATTEMPTS = 3
local RETRY_DELAY = 2

-- Conservative fallback used only if every fetch attempt fails. Defaults are the most
-- restrictive/compliance-safe choice so a failed lookup never accidentally unlocks a gated feature.
-- Tune here if a different failure behaviour is wanted.
local DEFAULTS: PolicyInfo = {
	AreAdsAllowed = false,
	ArePaidRandomItemsRestricted = true,
	IsContentSharingAllowed = false,
	IsEligibleToPurchaseCommerceProduct = false,
	IsEligibleToPurchaseSubscription = false,
	IsPaidItemTradingAllowed = false,
	IsPhotoToAvatarAllowed = false,
	IsSubjectToChinaPolicies = false,
	AllowedExternalLinkReferences = {},
}

--
local PolicyController = {
	-- Cached policy dictionary; nil until the first successful (or exhausted) fetch.
	_info = nil :: PolicyInfo?,
	-- Fires once with the policy dictionary when it becomes available.
	Loaded = Signal.new(),
}

-- Fetches (with retries) the local player's policy info, caches it, then fires Loaded.
function PolicyController:_fetch()
	local info: PolicyInfo?

	for attempt = 1, MAX_ATTEMPTS do
		local success, result = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(LocalPlayer)
		end)

		if success and result then
			info = result
			break
		end

		warn(`[PolicyController] policy fetch attempt {attempt}/{MAX_ATTEMPTS} failed: {result}`)
		if attempt < MAX_ATTEMPTS then
			task.wait(RETRY_DELAY)
		end
	end

	if not info then
		warn("[PolicyController] using conservative DEFAULTS after exhausting retries")
		info = DEFAULTS
	end

	self._info = info
	self.Loaded:Fire(info)
end

-- Returns the cached policy dictionary, yielding until it is available (instant once loaded).
function PolicyController:GetPolicyInfo(): PolicyInfo
	if self._info then
		return self._info
	end
	return self.Loaded:Wait()
end

-- Generic accessor for any policy field (e.g. "IsEligibleToPurchaseCommerceProduct").
function PolicyController:Get(key: string): any
	return self:GetPolicyInfo()[key]
end

-- Whether the player may interact with paid random-item generators (lucky blocks / loot boxes).
function PolicyController:CanRandomItem(): boolean
	return not self:GetPolicyInfo().ArePaidRandomItemsRestricted
end

-- Whether the player may share UGC features within the experience.
function PolicyController:CanShareContent(): boolean
	return self:GetPolicyInfo().IsContentSharingAllowed
end

-- Whether the player may trade purchased virtual items.
function PolicyController:CanTradePaidItems(): boolean
	return self:GetPolicyInfo().IsPaidItemTradingAllowed
end

-- Whether the player is eligible to purchase subscriptions in-experience.
function PolicyController:CanPurchaseSubscription(): boolean
	return self:GetPolicyInfo().IsEligibleToPurchaseSubscription
end

-- Whether the player might see immersive ads.
function PolicyController:AreAdsAllowed(): boolean
	return self:GetPolicyInfo().AreAdsAllowed
end

-- Whether the experience should enforce China compliance for this player.
function PolicyController:IsSubjectToChinaPolicies(): boolean
	return self:GetPolicyInfo().IsSubjectToChinaPolicies
end

function PolicyController:OnStart()
	-- Fetch off the loader thread so a slow web call doesn't block the rest of the Start phase.
	task.spawn(PolicyController._fetch, self)
end

return PolicyController
