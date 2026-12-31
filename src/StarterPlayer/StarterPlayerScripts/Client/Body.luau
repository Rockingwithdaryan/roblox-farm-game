-- Moves every player's R6 character on this screen: standing, walking, running, sprinting, jumping, falling, landing, climbing.
-- There are no uploaded animations. Each pose is worked out from numbers, made in Blender (project files, r6_animations/source/body.py).
-- To change a movement, change its numbers here. Feet move as fast as the ground goes by, so any walking speed looks right.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local rad, sin, cos, abs, clamp, TAU = math.rad, math.sin, math.cos, math.abs, math.clamp, math.pi * 2
local CF, A = CFrame.new, CFrame.Angles
local Body = {
	arms = nil, -- set by Client.Allies: function(player, state, chest) that returns the right and left arm when a weapon is out
	stance = nil, -- set by Client.Allies: function(player) that returns how far the chest turns and the head looks while a weapon is out
}

-- the angles were made with z up and y forward: turns round x, y and z of that space
local function X(d) return A(rad(d), 0, 0) end
local function Y(d) return A(0, 0, -rad(d)) end
local function Z(d) return A(0, rad(d), 0) end

-- a smooth line through keys that never overshoots them
local function flow(k, i: number, t: number): number
	local n = #k
	local function d(j) return (k[j + 1][2] - k[j][2]) / (k[j + 1][1] - k[j][1]) end
	local function m(j)
		if j == 1 or j == n then return 0 end
		local a, b = d(j - 1), d(j)
		if a * b <= 0 then return 0 end
		local h0, h1 = k[j][1] - k[j - 1][1], k[j + 1][1] - k[j][1]
		local w1, w2 = 2 * h1 + h0, h1 + 2 * h0
		return (w1 + w2) / (w1 / a + w2 / b)
	end
	local h = k[i + 1][1] - k[i][1]
	local u = (t - k[i][1]) / h
	return (2 * u ^ 3 - 3 * u ^ 2 + 1) * k[i][2] + (u ^ 3 - 2 * u ^ 2 + u) * h * m(i) + (-2 * u ^ 3 + 3 * u ^ 2) * k[i + 1][2] + (u ^ 3 - u ^ 2) * h * m(i + 1)
end
-- a loop through keys (0 to 1), worked out once in 128 steps
local function loop(keys)
	local k, out = {}, {}
	for turn = -1, 1 do for _, q in keys do table.insert(k, { q[1] + turn, q[2] }) end end
	for s = 0, 127 do
		local i = 1
		while s / 128 >= k[i + 1][1] do i += 1 end
		out[s] = flow(k, i, s / 128)
	end
	return function(u: number): number
		local s = u % 1 * 128
		local i = math.floor(s)
		return out[i % 128] + (out[(i + 1) % 128] - out[i % 128]) * (s - i)
	end
end
local function held(x: number, k: number): number return math.tanh(k * x) / math.tanh(k) end -- lingers at both ends

-- lean, yaw, roll: the chest. hp, hy, hr: the head. la, ls: left arm forward and out. ll, lls, llu, lly: left leg forward, out, lifted, turned
local CH = { "lean", "yaw", "roll", "hp", "hy", "hr", "la", "ls", "ra", "rs", "ll", "lls", "llu", "rl", "rls", "rlu", "hop", "dip", "lly", "rly" }
local function mix(a, b, w: number)
	local o = {}
	for _, c in CH do
		local p = a[c] or 0
		o[c] = p + ((b[c] or 0) - p) * w
	end
	return o
end
local function idle(t: number)
	local b, lag, s = sin(TAU * t / 3.6), sin(TAU * t / 3.6 - 0.8), sin(TAU * t / 7.2)
	return { lean = 1.5 - 1.2 * b, yaw = -5 + 1.6 * s, roll = 0.8 * s, hp = -1 + 1.8 * lag, hy = 6 - 3 * sin(TAU * t / 7.2 - 0.9), hr = -1.2 * s, la = 5 + 2.2 * lag, ls = 5 + 2.6 * lag, ra = 2 + 2.2 * lag, rs = 6 + 2.6 * lag, ll = 5, lls = 4, rl = -5, rls = 5, dip = 0.055 - 0.05 * b, lly = 14, rly = -12 }
end
local W_LEG = loop({ { 0, 29 }, { 0.25, 1 }, { 0.5, -29 }, { 0.62, -26 }, { 0.8, 14 }, { 0.93, 31 } })
local W_UP = loop({ { 0, 0 }, { 0.5, 0 }, { 0.68, 0.26 }, { 0.85, 0.12 }, { 0.96, 0 } })
local function walk(u: number)
	local c, s, a = cos(TAU * u), sin(TAU * u), cos(TAU * (u - 0.045))
	return { lean = 4 + 1.6 * cos(2 * TAU * (u - 0.08)), yaw = 8 * c, roll = 2.6 * sin(TAU * (u + 0.02)), hp = -1.2 * cos(2 * TAU * (u - 0.16)), hy = -5.5 * c, hr = -1.6 * s, la = 2 - 27 * a, ls = 5 + 2 * abs(a), ra = 2 + 27 * a, rs = 5 + 2 * abs(a), ll = W_LEG(u), rl = W_LEG(u + 0.5), llu = W_UP(u), rlu = W_UP(u + 0.5), lls = 1, rls = 1 }
end
local TONE = 0.9 -- running with a tenth less bounce and swing, on the owner's wish
local function toned(p) for c, v in p do p[c] = v * TONE end return p end
local J_LEG = loop({ { 0, 26 }, { 0.13, 4 }, { 0.28, -28 }, { 0.42, -52 }, { 0.52, -58 }, { 0.64, -44 }, { 0.78, -4 }, { 0.91, 25 } })
local function run(u: number)
	local c, a, air = cos(TAU * u), held(cos(TAU * (u - 0.035)), 0.9), sin(TAU * u) ^ 2
	return toned({ lean = 12 + 3 * cos(2 * TAU * (u - 0.1)), yaw = 12 * c, roll = 3.5 * sin(TAU * (u + 0.03)), hp = -2.4 * cos(2 * TAU * (u - 0.18)), hy = -9 * cos(TAU * (u - 0.04)), hr = -2 * sin(TAU * u), la = 6 - 56 * a, ls = 9 + 7 * (1 - abs(a)), ra = 6 + 56 * a, rs = 9 + 7 * (1 - abs(a)), ll = J_LEG(u), rl = J_LEG(u + 0.5), hop = 0.24 * air, lls = 1.5, rls = 1.5 })
end
local R_LEG = loop({ { 0, 20 }, { 0.12, 3 }, { 0.25, -34 }, { 0.38, -74 }, { 0.5, -88 }, { 0.62, -80 }, { 0.75, -32 }, { 0.88, 14 } })
local function sprint(u: number)
	local c, a, air = cos(TAU * u), held(cos(TAU * (u - 0.03)), 1.5), sin(TAU * u) ^ 2
	return toned({ lean = 23 + 4 * cos(2 * TAU * (u - 0.1)), yaw = 17 * held(c, 1.2), roll = 4.5 * sin(TAU * (u + 0.03)), hp = -3.5 * cos(2 * TAU * (u - 0.18)), hy = -13 * held(cos(TAU * (u - 0.05)), 1.2), hr = -3 * sin(TAU * u), la = 4 - 90 * a, ls = 15 + 12 * (1 - abs(a)), ra = 4 + 90 * a, rs = 15 + 12 * (1 - abs(a)), ll = R_LEG(u), rl = R_LEG(u + 0.5), hop = 0.52 * air, lls = 2, rls = 2 })
end
local RISE = { lean = 9, hp = -12, la = 150, ls = 22, ra = 132, rs = 22, ll = 48, llu = 0.75, rl = -26, rlu = 0.05, lls = 3, rls = 3, yaw = 6 }
local TOP = { lean = 12, hp = 2, la = 70, ls = 62, ra = 60, rs = 66, ll = 34, llu = 0.45, rl = -34, rlu = 0.15, lls = 5, rls = 5, yaw = 2 }
local function fall(t: number)
	local a, b = sin(TAU * t / 0.42), sin(TAU * t / 0.42 + 1.3)
	return { lean = 15 + 2 * b, hp = 8, la = 18 + 13 * a, ls = 128 + 9 * b, ra = 18 - 13 * a, rs = 128 - 9 * b, ll = 20 + 7 * a, llu = 0.35, rl = -24 + 7 * a, rlu = 0.15, lls = 10, rls = 10, roll = 3 * a, yaw = 3 * b }
end
local CROUCH = { lean = 33, hp = 6, la = 48, ls = 34, ra = 40, rs = 36, ll = 22, lls = 12, rl = -20, rls = 12, dip = 0.95 }
local SIT = { lean = 0, la = 32, ls = 4, ra = 32, rs = 4, ll = 88, lls = 5, rl = 88, rls = 5 }
local function climb(u: number)
	local s = sin(TAU * u)
	return { lean = 4, hp = -14, la = 148 + 24 * s, ls = 4, ra = 148 - 24 * s, rs = 4, ll = 22 - 20 * s, rl = 22 + 20 * s, llu = 0.3 - 0.3 * s, rlu = 0.3 + 0.3 * s, roll = 3 * s }
end

-- how far one cycle (two steps) carries the character: walking, running, sprinting
local STRIDE = { 9 * 0.8, 16 * 40 / 60, 26 * 0.6 }
local ORDER = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local LEGS = { { "Left Leg", -1, "ll", "lls", "llu", "lly" }, { "Right Leg", 1, "rl", "rls", "rlu", "rly" } }

-- a pose turned into places: each body part measured from the ground under the character. twist: how far the legs turn toward the way they walk
local function assemble(p, twist: number, seated: boolean?)
	local chest = CF(0, 2, 0) * Z(p.yaw + twist * 0.35) * Y(p.roll) * X(-p.lean) * CF(0, 1, 0)
	local legs = Z(p.yaw * 0.25 + twist) * Y(p.roll * 0.3)
	local out, low = {}, 0
	for _, q in LEGS do
		local side, a = q[2], p[q[3]]
		local joint = (chest * CF(side * 0.5, -1, 0)).Position
		local k = math.max(0, -sin(rad(a))) -- a leg thrown back starts a little behind the hip, so it doesn't cut through the body
		local m = CF(joint) * legs * CF(0, 0.1 * k + p[q[5]] * 0.75, 0.18 * k) * Z(p[q[6]]) * Y(-side * p[q[4]]) * X(a) * CF(0, -1, 0)
		out[q[1]] = m
		for x = -0.5, 0.5 do for z = -0.5, 0.5 do low += math.exp(-(m * Vector3.new(x, -1, z)).Y / 0.035) end end
	end
	-- the character stands on whichever foot is lowest, without a jolt when the feet change over
	local up = CF(0, (seated and -0.6 or 0.035 * math.log(low)) + p.hop, 0)
	for _, q in LEGS do out[q[1]] = up * out[q[1]] end
	chest = up * CF(0, -p.dip, 0) * chest
	out.Torso = chest
	out["Left Arm"] = chest * CF(-1.5, 0.5, 0) * Y(p.ls) * X(p.la + p.lean) * CF(0, -0.5, 0)
	out["Right Arm"] = chest * CF(1.5, 0.5, 0) * Y(-p.rs) * X(p.ra + p.lean) * CF(0, -0.5, 0)
	out.Head = chest * CF(0, 1, 0) * Z(p.hy) * Y(p.hr - p.roll * 0.6) * X(p.hp + p.lean * 0.82) * CF(0, 0.5, 0)
	return out
end
Body.assemble, Body.idle, Body.mix = assemble, idle, mix

local function spring(f: number, z: number) return { x = 0, v = 0, w = TAU * f, z = z } end
local function step(s, to: number, dt: number): number
	local n = math.ceil(dt * 240)
	local h = dt / n
	for _ = 1, n do
		s.v += (s.w * s.w * (to - s.x) - 2 * s.z * s.w * s.v) * h
		s.x += s.v * h
	end
	return s.x
end

local rigs = {} -- character -> its joints and how it is moving
function Body.rig(char)
	local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
	local torso = char:FindFirstChild("Torso")
	if not root or not hum or not torso then return nil end
	local joints = {}
	for _, n in ORDER do
		local j = n == "RootJoint" and root:FindFirstChild(n) or torso:FindFirstChild(n)
		if not j or not j:IsA("Motor6D") or not j.Part1 then return nil end
		joints[n] = { j, j.C0:Inverse(), j.C1, j.Part1.Name }
	end
	return { char = char, root = root, hum = hum, joints = joints, u = math.random(), t = math.random() * 7, twist = 0, move = spring(1.9, 0.9), pace = spring(1.5, 0.9), land = spring(2.7, 0.52), air = spring(5, 1), armed = spring(3, 1), fell = 0, flying = 0, turnAt = 0 }
end
local ground = RaycastParams.new()
local function onGround(r): boolean
	ground.FilterDescendantsInstances = { r.char }
	return workspace:Spherecast(r.root.Position, 0.6, Vector3.yAxis * -3.4, ground) ~= nil
end
function Body.pose(r, dt: number, plr: Player?)
	local v = r.root.AssemblyLinearVelocity
	local here = r.root.CFrame:VectorToObjectSpace(v)
	local speed = Vector2.new(here.X, here.Z).Magnitude
	r.t += dt
	local state = r.hum:GetState()
	local climbing = state == Enum.HumanoidStateType.Climbing
	local seated = r.hum.Sit
	local air = not climbing and not seated and abs(v.Y) > 3 and not onGround(r)
	r.flying = air and r.flying + dt or 0
	air = r.flying > 0.05 -- a bump in the ground is not a jump
	-- how much of a walk it is, and which kind
	local w = clamp(step(r.move, speed > 0.7 and math.min(1, speed / 5) or 0, dt), 0, 1)
	local k = clamp(step(r.pace, speed < 16 and math.max(0, (speed - 9) / 7) or math.min(2, 1 + (speed - 16) / 10), dt), 0, 2)
	-- walking sideways turns the legs, walking backward runs the cycle the other way
	local to, way = 0, 1
	if speed > 0.7 and not air then
		to = math.deg(math.atan2(-here.X, -here.Z))
		if abs(to) > 100 then to, way = to - 180 * math.sign(to), -1 end
	end
	r.twist += (to - r.twist) * math.min(1, dt * 9)
	local stride = k < 1 and STRIDE[1] + (STRIDE[2] - STRIDE[1]) * k or STRIDE[2] + (STRIDE[3] - STRIDE[2]) * (k - 1)
	if climbing then r.u += dt * v.Y / 5 elseif not air then r.u += dt * way * speed / stride end
	local p
	if climbing then p = mix(climb(r.u), SIT, 0)
	elseif seated then p = mix(idle(r.t), SIT, 1)
	else
		p = idle(r.t)
		if w > 0.01 then p = mix(p, k < 1 and mix(walk(r.u), run(r.u), k) or mix(run(r.u), sprint(r.u), k - 1), w) end
	end
	if air then
		r.fell = math.min(v.Y, 0)
		r.up = v.Y > 0 and mix(TOP, RISE, clamp(v.Y / 34, 0, 1)) or mix(TOP, fall(r.t), clamp(-v.Y / 38, 0, 1) ^ 0.8)
	elseif r.fell < -12 then
		-- the knees take the landing
		r.land.v = 15.5 * clamp(-r.fell / 110, 0, 1)
		if r.fell < -70 then r.move.x, r.move.v = 0, 0 end
		r.fell = 0
	else r.fell = 0 end
	local a = step(r.air, air and 1 or 0, dt)
	if r.up and a > 0.01 then p = mix(p, r.up, math.min(1, a)) end
	local l = step(r.land, 0, dt)
	if abs(l) > 0.002 then p = mix(p, CROUCH, clamp(l, -0.12, 1)) end
	for _, c in CH do p[c] = p[c] or 0 end
	-- a weapon in hand squares the chest up behind it, and the head looks where the player looks
	local turn, look = nil, 0
	if Body.stance and plr then turn, look = Body.stance(plr, r) end
	local g = clamp(step(r.armed, turn and 1 or 0, dt), 0, 1)
	if g > 0.01 then
		r.turn = turn or r.turn or 0
		local fast = clamp(k - 1, 0, 1) * w
		p.yaw += (r.turn - p.yaw * 0.6) * g
		p.hy += (-r.turn - p.hy * 0.6) * g
		p.lean *= 1 - 0.45 * g * (1 - fast * 0.5)
		p.hp += (look or 0) * 0.75 * g
	end
	local at = assemble(p, r.twist, seated)
	if turn and Body.arms and plr then
		local right, left = Body.arms(plr, r, at.Torso, dt)
		if right then at["Right Arm"], at["Left Arm"] = right, left end
	end
	-- the joints, from these places. The root is 3 above the ground
	local base = CF(0, -3, 0)
	for _, n in ORDER do
		local j = r.joints[n]
		local from = at.Torso
		if n == "RootJoint" then j[1].Transform = j[2] * (base * at.Torso) * j[3]
		else j[1].Transform = j[2] * from:ToObjectSpace(at[j[4]]) * j[3] end
	end
end

function Body.start()
	RunService.PreSimulation:Connect(function(dt)
		dt = clamp(dt, 0.001, 0.05)
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, plr in Players:GetPlayers() do
			local char = plr.Character
			local r = char and rigs[plr]
			if r and r.char ~= char then r = nil end
			if char and not r then r = Body.rig(char) end
			rigs[plr] = r
			if not r or not r.root.Parent or r.hum.Health <= 0 then continue end
			if (r.root.Position - eye).Magnitude < 320 then Body.pose(r, dt, plr) end
		end
	end)
	Players.PlayerRemoving:Connect(function(plr) rigs[plr] = nil end)
end
return Body
