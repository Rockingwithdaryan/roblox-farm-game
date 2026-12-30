-- How other players look with a weapon out. The server welds the weapon to their right hand; this moves both arms on every screen but their own:
-- aiming where they look, kicking with each shot, reloading, swinging and running. It uses IKControl, so any R15 body works.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local rad = math.rad
local V, CF = Vector3.new, CFrame.new
local function turn(x, y, z) return CFrame.Angles(rad(x), rad(y), rad(z)) end
local A = {}
local rigs = {} -- player -> what is being moved
local FORWARD = turn(90, 0, 0) -- a hand held straight out: fingers to the front, thumb side up
local SWING = 0.5

local function drop(plr)
	local r = rigs[plr]
	if not r then return end
	rigs[plr] = nil
	for _, o in r.made do o:Destroy() end
end
local function make(class: string, props, into)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	table.insert(into, o)
	return o
end
local function pick(plr, char, held)
	drop(plr)
	local hum, root = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
	local parts = {}
	for _, name in { "UpperTorso", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand" } do
		parts[name] = char:FindFirstChild(name)
		if not parts[name] then return end
	end
	local d = C.Weapons[held:GetAttribute("Weapon") or ""]
	if not hum or not root or not d or not held:FindFirstChildWhichIsA("BasePart", true) then return end
	local box, size = held:GetBoundingBox()
	local made = {}
	local r = { hum = hum, root = root, held = held, d = d, made = made, size = size, kick = 0, swung = -9, side = 1, tuck = 0, pitch = 0 }
	r.ahead = -held:GetPivot():PointToObjectSpace(box.Position).Z + size.Z / 2 -- from the grip to the muzzle
	r.up = held:GetPivot():PointToObjectSpace(box.Position).Y
	r.reach = held:GetAttribute("Left")
	r.arm = parts.RightUpperArm.Size.Y * 0.85 + parts.RightLowerArm.Size.Y * 0.85 + parts.RightHand.Size.Y * 0.5
	r.high = root.CFrame:PointToObjectSpace(parts.UpperTorso.Position).Y + parts.UpperTorso.Size.Y * 0.3
	r.wide = parts.UpperTorso.Size.X / 2
	for _, side in { "Right", "Left" } do
		local at = make("Attachment", { Name = side .. "Aim", Parent = root }, made)
		local elbow = make("Attachment", { Name = side .. "Elbow", Position = V(side == "Right" and 3 or -3, r.high - 4, 0.5), Parent = root }, made)
		r[side] = at
		r[side .. "Ik"] = make("IKControl", { Name = side .. "Hold", Type = Enum.IKControlType.Transform, ChainRoot = parts[side .. "UpperArm"], EndEffector = parts[side .. "Hand"], Target = at, Pole = elbow, SmoothTime = 0, Priority = 5, Parent = hum }, made)
	end
	rigs[plr] = r
end

-- someone else fired or swung
function A.fired(plr)
	local r = rigs[plr]
	if not r then return end
	if r.d.melee then r.swung, r.side = os.clock() - 0.12, -r.side
	else r.kick = math.min(1.6, r.kick + 0.35 + (r.d.recoil or 1) * 0.14) end
end
-- where the front of their gun is
function A.muzzle(plr): Vector3?
	local held = plr and plr.Character and plr.Character:FindFirstChild("HeldWeapon")
	if not held then return nil end
	local r = rigs[plr]
	return (held:GetPivot() * CF(held:GetAttribute("Nose") or V(0, 0.1, -(r and r.ahead or 1)))).Position
end
Fx.fired, Fx.gunpoint = A.fired, A.muzzle

local function ease(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function pose(plr, r, dt: number, now: number)
	local far = (r.root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 260
	local on = r.hum.Health > 0 and not far
	r.RightIk.Enabled, r.LeftIk.Enabled = on, on
	if not on then return end
	local quick = math.min(1, dt * 12)
	r.pitch += ((plr:GetAttribute("Aim") or 0) - r.pitch) * quick
	local speed = (r.root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude
	r.tuck += ((speed > 21 and 1 or 0) - r.tuck) * math.min(1, dt * 9)
	r.kick = math.max(0, r.kick - dt * (2.5 + r.kick * 7))
	local L, bob = r.arm, math.sin(now * (speed > 2 and 11 or 1.7)) * (speed > 2 and 0.05 or 0.02)
	-- the point both arms turn round: between the shoulders
	local aim = CF(0, r.high + bob, 0) * turn(r.pitch * 0.9, 0, 0)
	local right, left
	if r.d.melee then
		-- upright in both fists before the chest
		local at = CF(r.wide * 0.55, -L * 0.38, -L * 0.55) * turn(-12, 0, 14)
		local t = (now - r.swung) / SWING
		if t < 1 then
			-- drawn back over one shoulder, across the body, and home again
			local s = r.side
			local back = CF(r.wide * 0.6 * s, L * 0.1, -L * 0.45) * turn(28, -50 * s, -50 * s)
			local through = CF(-r.wide * 0.5 * s, -L * 0.45, -L * 0.72) * turn(-96, 58 * s, 20 * s)
			if t < 0.25 then at = at:Lerp(back, ease(t / 0.25)) elseif t < 0.55 then at = back:Lerp(through, ease((t - 0.25) / 0.3)) else at = through:Lerp(at, ease((t - 0.55) / 0.45)) end
		else at = at:Lerp(CF(r.wide * 0.9, -L * 0.45, -L * 0.3) * turn(24, 0, -10), r.tuck) end
		right = aim * at * FORWARD
		left = right * CF(-0.05, 0.05, 0.75) -- lower down the handle, which runs along the hand's front and back
	else
		local long = r.size.Z > 2.3
		local at = long and CF(r.wide * 0.55, -L * 0.2, -L * 0.42) or CF(r.wide * 0.15, -L * 0.06, -L * 0.88)
		-- running: across the chest, or down by the hip
		at = at:Lerp(long and CF(r.wide * 0.7, -L * 0.42, -L * 0.42) * turn(-28, 48, 0) or CF(r.wide * 0.8, -L * 0.4, -L * 0.5) * turn(-38, 12, 0), r.tuck)
		at *= CF(0, r.kick * 0.05, r.kick * 0.22) * turn(r.kick * 9, 0, 0)
		local grab = long and CF(-0.12, r.reach and math.min(0.45, r.reach.Y - 0.12) or -0.12, -math.clamp(r.reach and -r.reach.Z or r.ahead * 0.5, 0.5, L * 0.75)) or CF(-0.28, -0.12, 0.02)
		-- reloading: the gun tips over while the free hand goes down to the belt and comes back
		local began = plr:GetAttribute("ReloadAt")
		local t = began and (workspace:GetServerTimeNow() - began) / math.max(0.3, plr:GetAttribute("ReloadFor") or 1) or 2
		if t >= 0 and t < 1 then
			local tip = ease(t / 0.15) * ease((1 - t) / 0.15)
			at *= CF(0, 0.12 * tip, 0.1 * tip) * turn(18 * tip, 10 * tip, -24 * tip)
			local well = grab:Lerp(CF(-0.05, -0.5, long and -0.45 or 0.05), ease(t / 0.18))
			local belt = CF(-0.55, -L * 0.75, 0.25)
			local down = ease((t - 0.2) / 0.18) * ease((0.72 - t) / 0.18)
			grab = well:Lerp(belt, down):Lerp(grab, ease((t - 0.84) / 0.14))
		end
		right = aim * at * FORWARD
		left = aim * at * grab * FORWARD
	end
	r.Right.CFrame, r.Left.CFrame = right, left
end

function A.start()
	RunService.PreAnimation:Connect(function(dt)
		local now = os.clock()
		for _, plr in Players:GetPlayers() do
			if plr == Kit.player then continue end
			local char = plr.Character
			local held = char and char:FindFirstChild("HeldWeapon")
			local r = rigs[plr]
			if r and (r.held ~= held or not r.root.Parent) then drop(plr) r = nil end
			if held and not r then pick(plr, char, held) r = rigs[plr] end
			if r then pose(plr, r, dt, now) end
		end
	end)
	Players.PlayerRemoving:Connect(drop)
	-- tell the others where this player looks
	task.spawn(function()
		local last = 0
		while true do
			task.wait(0.12)
			if Kit.armed() then
				local n = math.round(math.deg(math.asin(math.clamp(workspace.CurrentCamera.CFrame.LookVector.Y, -1, 1))))
				if math.abs(n - last) >= 2 then last = n Kit.Net.Aim:FireServer(n) end
			end
		end
	end)
end
return A
