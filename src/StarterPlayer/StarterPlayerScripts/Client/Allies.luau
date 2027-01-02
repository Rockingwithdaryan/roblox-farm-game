-- How players look with a weapon out, on every screen but their own first person view. The server welds the weapon to the right arm.
-- This says where the weapon is (aimed where they look, kicking, reloading, swinging, running) and lays both arms along to it.
-- Client.Body moves the rest of the body and asks for the arms here.
local Players = game:GetService("Players")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Body = require(script.Parent.Body)
local Motions = require(script.Parent.Motions)
local Slash = require(script.Parent.SlashFx)
local rad = math.rad
local V, CF = Vector3.new, CFrame.new
local function turn(x, y, z) return CFrame.Angles(rad(x), rad(y), rad(z)) end
local A = {}
local rigs = {} -- player -> the weapon being held
local UP = turn(90, 0, 0) -- a blade stands up out of the fist
local SWING = 0.5
local PALM = 0.85 -- from the middle of an arm to the palm

local function pick(plr, held)
	local d = C.Weapons[held:GetAttribute("Weapon") or ""]
	local grip = held.PrimaryPart
	if not d or not grip then return nil end
	local pivot = held:GetPivot()
	local box, size = held:GetBoundingBox()
	local r = { held = held, d = d, welds = {}, kick = 0, swung = -9, side = 1, tuck = 0, tall = Motions[held:GetAttribute("Weapon")] and Motions[held:GetAttribute("Weapon")].upright, pitch = 0, size = size }
	r.ahead = -pivot:PointToObjectSpace(box.Position).Z + size.Z / 2 -- from the grip to the muzzle
	r.reach = held:GetAttribute("Left")
	r.id, r.time = held:GetAttribute("Weapon"), math.min(SWING, (d.rate or SWING) * 1.3)
	-- a pair: Off is how far the left one is modeled from the right one
	local off = held:GetAttribute("Off")
	if off then r.off, r.blow, r.fists = CF(-off), { [1] = -9, [-1] = -9 }, d.finish and d.finish.blast ~= nil end
	-- every piece is welded to the arm. Measured from the grip, so that the weapon can be moved about in the hand
	local own = grip:FindFirstChildOfClass("Weld")
	if not own then return nil end
	local back = (own.C0 * grip.PivotOffset):Inverse()
	for _, p in held:GetDescendants() do if p:IsA("Weld") then table.insert(r.welds, { p, back * p.C0, p.Parent.Name:sub(1, 4) == "left" }) end end
	return r
end

-- someone else fired or swung
function A.fired(plr)
	local r = rigs[plr]
	if not r then return end
	if r.d.melee then
		r.swung, r.side = os.clock() - math.min(0.12, r.time * 0.25), -r.side
		if r.off then r.blow[r.side] = r.swung end
		Slash.other(r.held, r.id, r.side)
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
-- an arm whose palm is at a point, laid back from there past the shoulder. up: where the thumb side points
local function arm(palm: Vector3, shoulder: Vector3, up: Vector3): CFrame
	local far = shoulder - palm
	-- a hand out of reach stays on the line to it
	if far.Magnitude > 2.35 then palm = shoulder - far.Unit * 2.35 end
	local y = far.Unit
	local z = -(up - y * up:Dot(y)).Unit
	return CFrame.fromMatrix(palm + y * PALM, y:Cross(z), y, z)
end

-- how far the chest turns away behind the weapon, and how far up the head looks. nil: no weapon out
local function stance(plr)
	local held = plr.Character and plr.Character:FindFirstChild("HeldWeapon")
	local r = rigs[plr]
	if r and r.held ~= held then r = nil end
	if held and not r then r = pick(plr, held) end
	rigs[plr] = r
	if not r then return nil end
	local long = not r.d.melee and r.size.Z > 2.3
	return (long and -26 or r.d.melee and -8 or -6) * (1 - r.tuck * 0.6), r.pitch
end

-- One weapon in each hand, raised before the chest. They strike in turn
local function pair(r, aim: CFrame, chest: CFrame, now: number)
	local arms = {}
	for _, s in { 1, -1 } do
		local at = CF(0.75 * s, r.fists and -0.35 or -0.55, -1.15) * turn(r.fists and 14 or 40, 10 * s, 0)
		local rest, t = at, (now - r.blow[s]) / r.time
		if t < 1 then
			-- a fist goes straight out, a blade comes in from the side
			local back = r.fists and CF(0.9 * s, -0.4, -0.5) * turn(8, 0, 0) or CF(1.05 * s, 0.1, -0.75) * turn(60, -50 * s, 0)
			local through = r.fists and CF(0.25 * s, 0, -1.9) * turn(4, 4 * s, 0) or CF(-0.1 * s, -0.5, -1.65) * turn(-6, 52 * s, 0)
			if t < 0.25 then at = rest:Lerp(back, ease(t / 0.25)) elseif t < 0.55 then at = back:Lerp(through, ease((t - 0.25) / 0.3)) else at = through:Lerp(rest, ease((t - 0.55) / 0.45)) end
		else at = at:Lerp(CF(1 * s, -0.95, -0.55) * turn(-12, 0, 0), r.tuck) end
		local gun = aim * at
		arms[s] = arm(gun.Position, chest * V(1.25 * s, 0.55, 0), gun.UpVector)
		-- the server welds both to the right arm. The left one is carried over to the left hand here
		local hold = arms[1]:ToObjectSpace(gun) * (s < 0 and r.off or CFrame.identity)
		for _, w in r.welds do if w[3] == (s < 0) then w[1].C0 = hold * w[2] end end
	end
	return arms[1], arms[-1]
end

local function pose(plr, b, chest: CFrame, dt: number)
	local r = rigs[plr]
	if not r then return end
	local now = os.clock()
	r.pitch += ((plr:GetAttribute("Aim") or 0) - r.pitch) * math.min(1, dt * 12)
	local speed = (b.root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude
	r.tuck += ((speed > 21 and 1 or 0) - r.tuck) * math.min(1, dt * 9)
	r.kick = math.max(0, r.kick - dt * (2.5 + r.kick * 7))
	local bob = math.sin(now * 1.7) * 0.02
	-- the point the weapon turns round: between the shoulders. It follows the bounce of the chest, not its twist
	local aim = CF(chest * V(0, 0.5, 0) + V(0, bob, 0)) * turn(r.pitch * 0.9, 0, 0)
	if r.off then return pair(r, aim, chest, now) end
	local gun, grab
	if r.d.melee then
		-- upright in both fists before the chest
		local at = CF(0.45, -0.75, -1.15) * turn(-12, 0, 14)
		local rest = at
		local t = (now - r.swung) / r.time
		if t < 1 then
			-- drawn back over one shoulder, across the body, and home again
			local s = r.side
			local back = CF(0.75 * s, 0.35, -0.85) * turn(28, -50 * s, -50 * s)
			local through = CF(-0.6 * s, -0.85, -1.45) * turn(-96, 58 * s, 20 * s)
			if t < 0.25 then at = rest:Lerp(back, ease(t / 0.25)) elseif t < 0.55 then at = back:Lerp(through, ease((t - 0.25) / 0.3)) else at = through:Lerp(rest, ease((t - 0.55) / 0.45)) end
		else at = at:Lerp(CF(0.95, -0.8, -0.7) * turn(24, 0, -10), r.tuck) end
		-- the scythe and the hammer are modeled standing up, the axe lying down
		gun = aim * at * (r.tall and CFrame.identity or UP)
		grab = r.tall and V(0, -0.8, 0) or V(0, 0, 0.8) -- lower down the handle
	else
		local long = r.size.Z > 2.3
		local at = long and CF(0.72, -0.42, -0.95) or CF(0.2, -0.05, -1.75)
		-- running: across the chest, or down by the hip
		at = at:Lerp(long and CF(0.75, -0.85, -0.85) * turn(-24, 46, 0) or CF(0.95, -0.8, -0.95) * turn(-38, 12, 0), r.tuck)
		at *= CF(0, r.kick * 0.05, r.kick * 0.22) * turn(r.kick * 9, 0, 0)
		grab = long and V(-0.1, r.reach and math.min(0.45, r.reach.Y - 0.12) or -0.12, -math.clamp(r.reach and -r.reach.Z or r.ahead * 0.5, 0.5, 1.5)) or V(-0.22, -0.18, 0.02)
		-- reloading: the gun tips over while the free hand goes down to the belt and comes back
		local began = plr:GetAttribute("ReloadAt")
		local t = began and (workspace:GetServerTimeNow() - began) / math.max(0.3, plr:GetAttribute("ReloadFor") or 1) or 2
		if t >= 0 and t < 1 then
			local tip = ease(t / 0.15) * ease((1 - t) / 0.15)
			at *= CF(0, 0.12 * tip, 0.1 * tip) * turn(18 * tip, 10 * tip, -24 * tip)
			local well = grab:Lerp(V(-0.05, -0.5, long and -0.6 or 0.05), ease(t / 0.18))
			local belt = V(-0.7, -1.3, 0.35)
			local down = ease((t - 0.2) / 0.18) * ease((0.72 - t) / 0.18)
			grab = well:Lerp(belt, down):Lerp(grab, ease((t - 0.84) / 0.14))
		end
		gun = aim * at
	end
	local up = r.tall and -gun.LookVector or gun.UpVector
	local right = arm(gun.Position, chest * V(1.25, 0.55, 0), up)
	local left = arm(gun * grab, chest * V(-1.25, 0.55, 0), up)
	-- the arm may point anywhere, the weapon stays as it was meant
	local hold = right:ToObjectSpace(gun)
	for _, w in r.welds do w[1].C0 = hold * w[2] end
	return right, left
end

function A.start()
	Body.stance, Body.arms = stance, pose
	Body.start()
	Players.PlayerRemoving:Connect(function(plr) rigs[plr] = nil end)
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
