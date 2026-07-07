-- Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

-- Packages
local Packages = ReplicatedStorage.Packages
local BridgeNet2 = require(Packages.BridgeNet2)
local Component = require(Packages.Component)
local Trove = require(Packages.Trove)

-- Shared
local Shared = ReplicatedStorage.Shared
local Hitbox = require(Shared.Hitbox)
local BatCombat = require(Shared.Config.BatCombat)

-- Local Player
local LocalPlayer = Players.LocalPlayer

local PER_SWING_CD = 0.25
local MAX_SWING_SET = 2
local PER_SET_CD = 1
local SET_ALLOWANCE = 1.5

-- Controllers
local AnimationController = require(script.Parent.Parent.Controllers.AnimationController)
local SoundController = require(script.Parent.Parent.Controllers.SoundController)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)

--
local Bat = Component.new({
	Tag = script.Name,
})

local RequestBatHit = BridgeNet2.ReferenceBridge("RequestBatHit")

function Bat:Construct()
	self._cleaner = Trove.new()
	self._lastSwing = nil
	self._setCooldownEndsAt = 0
	self._swingCount = 0

	local isEquipped = false

	local ownerId = self.Instance:GetAttribute("OwnerId")

	if ownerId and ownerId ~= LocalPlayer.UserId then
		return
	end

	self._swingEndsAt = 0
	self._hitThisSwing = {} :: { [Player]: boolean }

	-- Sweeps a generous box in front of the character and predicts hits:
	-- fires the server request and plays instant local feedback. The server
	-- stays authoritative for the knockback.
	local function performSweep()
		local character = LocalPlayer.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not rootPart then
			return
		end

		local boxCFrame = rootPart.CFrame * BatCombat.HITBOX_OFFSET
		local models = Hitbox.HitBounds(boxCFrame, BatCombat.HITBOX_SIZE, { character })

		for _, model in models do
			local targetPlayer = Players:GetPlayerFromCharacter(model)
			if not targetPlayer or targetPlayer == LocalPlayer or self._hitThisSwing[targetPlayer] then
				continue
			end

			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if not humanoid or humanoid.Health <= 0 then
				continue
			end

			self._hitThisSwing[targetPlayer] = true
			RequestBatHit:Fire({ TargetUserId = targetPlayer.UserId })

			-- Instant local feedback; the server plays the hit sound to
			-- everyone except us.
			SoundController:PlaySound("SwingHit", rootPart, { PlaybackSpeed = Random.new():NextNumber(0.8, 1.2) })
			CameraController:ShakeCustom(1.5, 10, 0, 0.4)
		end
	end

	self._performSweep = performSweep

	self._cleaner:Add(RunService.Heartbeat:Connect(function()
		if not isEquipped or os.clock() > self._swingEndsAt then
			return
		end

		performSweep()
	end))

	local function lockCamera()
		isEquipped = true
		UserInputService.MouseIconEnabled = false
		UserInputService.MouseBehavior = UserInputService.TouchEnabled and Enum.MouseBehavior.Default
			or Enum.MouseBehavior.LockCenter

		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.AutoRotate = false
		end
	end

	local function unlockCamera()
		isEquipped = false
		UserInputService.MouseIconEnabled = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default

		local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.AutoRotate = true
		end
	end

	AnimationController:PlayAnimation("BatIdle")
	self._cleaner:Add(self.Instance.Equipped:Connect(function()
		AnimationController:PlayAnimation("BatIdle")
		lockCamera()
	end))

	self._cleaner:Add(self.Instance.Unequipped:Connect(function()
		AnimationController:StopAnimation("BatIdle")
		self._swingEndsAt = 0
		table.clear(self._hitThisSwing)
		unlockCamera()
	end))

	self._cleaner:Add(function()
		AnimationController:StopAnimation("BatIdle")
		unlockCamera()
	end)

	self._cleaner:Add(RunService.RenderStepped:Connect(function(dt)
		if not isEquipped then
			return
		end

		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end

		local look = workspace.CurrentCamera.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.01 then
			local desired = CFrame.lookAt(root.Position, root.Position + flat)
			root.CFrame = root.CFrame:Lerp(desired, 0.25 * dt * 60)
		end
	end))

	self._cleaner:Add(self.Instance.Activated:Connect(function()
		local now = os.clock()

		if now < self._setCooldownEndsAt then
			return
		end

		if self._lastSwing and now - self._lastSwing < PER_SWING_CD then
			return
		end

		if self._lastSwing and now - self._lastSwing > SET_ALLOWANCE then
			self._swingCount = 0
		end

		local character = LocalPlayer.Character
		local rootPart = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not rootPart then
			return
		end

		self._lastSwing = now
		self._swingCount += 1

		local swingAnim = self._swingCount % 2 == 1 and "BatRightSwing" or "BatLeftSwing"
		AnimationController:PlayAnimation(swingAnim)
		SoundController:PlaySound("Swing", rootPart, { PlaybackSpeed = Random.new():NextNumber(1, 1.2) }, nil, true)

		-- Open the hit window immediately and sweep once right away so
		-- point-blank hits register the same frame as the click.
		table.clear(self._hitThisSwing)
		self._swingEndsAt = now + BatCombat.SWING_DURATION
		self._performSweep()

		if self._swingCount < MAX_SWING_SET then
			return
		end

		self._setCooldownEndsAt = now + PER_SET_CD
		self._swingCount = 0
		self:OnSetCompleted()
	end))
end

-- Hook for future server bat behavior.
function Bat:OnSetCompleted() end

function Bat:Stop()
	self._cleaner:Destroy()
end

return Bat
