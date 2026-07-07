-- Bat combat tuning shared by the client hitbox (Client/Components/Bat.luau)
-- and server validation (Server/Managers/BatManager.luau).
--
-- The client box and server range must stay consistent:
-- max reach = |HITBOX_OFFSET.Z| + HITBOX_SIZE.Z / 2 (= 7.5)
-- VALID_RANGE >= reach + ~2 (target limb-to-root) + ~1.5 (RTT drift)
return {
	-- Client swing hitbox: oriented box swept in front of the HumanoidRootPart
	-- every Heartbeat while a swing is active.
	HITBOX_SIZE = Vector3.new(5, 4, 4),
	HITBOX_OFFSET = CFrame.new(0, 0, -4), -- box center, root-relative; spans 0.5-7.5 studs ahead
	SWING_DURATION = 0.35,

	-- Server validation.
	VALID_RANGE = 11,
	MIN_FORWARD_DOT = 0.2,
	-- Inside this flat distance the facing-dot check is skipped: the server's
	-- lagged view of the attacker's facing is noise at melee range, and the
	-- client box is already front-only.
	CLOSE_RANGE_DOT_BYPASS = 3.5,
}
