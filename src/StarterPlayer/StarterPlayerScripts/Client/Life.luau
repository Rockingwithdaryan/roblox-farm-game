-- Small life in the world: crows, vultures, rats, deer and tumbleweeds, and a sound for every kind of place.
-- All of it is on this player's own screen, near this player, by day. Nothing here can be hit or blocks the way.
-- A model named LF_CROW, LF_VULTURE, LF_RAT, LF_DEER or LF_TUMBLEWEED in Assets replaces the simple one made here.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local P = require(RS.Shared.Places)
local Kit = require(script.Parent.Kit)
local G = require(script.Parent.Glow)
local Weather = require(script.Parent.Weather)
local V, CF, rgb, rad = Vector3.new, CFrame.new, Color3.fromRGB, math.rad
local M = {}
local bin = Instance.new("Folder")
bin.Name, bin.Parent = "Life", workspace

-- THE SIMPLE MODELS: { piece, size, middle, color, joint, turn }
local BLACK, BROWN, GREY, FAWN = rgb(34, 34, 40), rgb(74, 58, 46), rgb(104, 96, 90), rgb(146, 108, 72)
local function bird(body: Color3, head: Color3, k: number)
	return {
		{ "body", V(0.7, 0.7, 1.5) * k, V(0, 0.95, 0) * k, body }, { "body", V(0.5, 0.18, 0.9) * k, V(0, 0.95, 1) * k, body },
		{ "head", V(0.5, 0.5, 0.55) * k, V(0, 1.45, -0.8) * k, head }, { "head", V(0.16, 0.16, 0.45) * k, V(0, 1.4, -1.25) * k, rgb(150, 130, 90) },
		{ "wing_left", V(1.9, 0.1, 0.9) * k, V(-1.25, 1.2, 0) * k, body, V(-0.3, 1.2, 0) * k }, { "wing_right", V(1.9, 0.1, 0.9) * k, V(1.25, 1.2, 0) * k, body, V(0.3, 1.2, 0) * k },
		{ "wings_folded", V(0.95, 0.5, 1.5) * k, V(0, 1.02, 0.2) * k, body:Lerp(Color3.new(1, 1, 1), 0.05) },
		{ "leg_left", V(0.1, 0.65, 0.1) * k, V(-0.18, 0.32, 0) * k, rgb(90, 80, 60), V(-0.18, 0.65, 0) * k }, { "leg_right", V(0.1, 0.65, 0.1) * k, V(0.18, 0.32, 0) * k, rgb(90, 80, 60), V(0.18, 0.65, 0) * k },
	}
end
local function beast(color, body, height, thin, neck, extra)
	local list = { { "body", body, V(0, height + body.Y / 2, 0), color } }
	for i, n in { "leg_front_left", "leg_front_right", "leg_back_left", "leg_back_right" } do
		local x, z = (i % 2 == 1 and -1 or 1) * (body.X / 2 - thin / 2), (i < 3 and -1 or 1) * (body.Z / 2 - thin)
		table.insert(list, { n, V(thin, height + 0.2, thin), V(x, height / 2, z), color:Lerp(Color3.new(), 0.25), V(x, height, z) })
	end
	for _, q in extra do table.insert(list, q) end
	return list
end
local weed = {}
for i = 1, 18 do table.insert(weed, { "ball", V(2.9, 0.13, 0.13), V(0, 1.4, 0), rgb(150, 116, 70):Lerp(rgb(98, 74, 48), i % 3 / 2), V(0, 1.4, 0), CFrame.Angles(i * 1.3, i * 2.1, i * 0.7) * CF(0, 0, (i % 5 - 2) * 0.32) }) end
local SIMPLE = {
	LF_CROW = bird(BLACK, BLACK, 0.95), LF_VULTURE = bird(BROWN, rgb(196, 132, 116), 2.4),
	LF_RAT = beast(GREY, V(0.6, 0.55, 1.3), 0.25, 0.14, 0, { { "head", V(0.42, 0.4, 0.6), V(0, 0.55, -0.85), GREY }, { "tail", V(0.1, 0.1, 1.3), V(0, 0.45, 1.25), rgb(176, 130, 122), V(0, 0.45, 0.65) } }),
	LF_DEER = beast(FAWN, V(1.4, 1.6, 3.6), 2.6, 0.38, 0, { { "head", V(0.7, 2.2, 0.7), V(0, 4.9, -1.8), FAWN, V(0, 3.9, -1.6) }, { "head", V(0.7, 0.75, 1.4), V(0, 5.9, -2.2), FAWN, V(0, 3.9, -1.6) },
		{ "antlers", V(0.12, 1.5, 0.12), V(-0.35, 6.9, -1.8), rgb(196, 176, 146), V(0, 3.9, -1.6) }, { "antlers", V(0.12, 1.5, 0.12), V(0.35, 6.9, -1.8), rgb(196, 176, 146), V(0, 3.9, -1.6) }, { "body", V(0.5, 0.7, 0.3), V(0, 3.7, 1.9), rgb(226, 214, 196) } }),
	LF_TUMBLEWEED = weed,
}
local function make(kind: string)
	local r = { parts = {}, model = nil }
	local from = RS.Assets:FindFirstChild(kind)
	local m = from and from:Clone() or Instance.new("Model")
	if from then
		m:PivotTo(CFrame.identity)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then table.insert(r.parts, { p = d, piece = d.Name:gsub("^" .. kind .. "_", ""), joint = d:GetPivot(), rest = d.PivotOffset:Inverse() }) end
		end
	else
		for _, q in SIMPLE[kind] do
			local p = Instance.new("Part")
			p.Size, p.Color, p.Material = q[2], q[4], Enum.Material.SmoothPlastic
			local joint = CF(q[5] or q[3])
			p.Parent = m
			table.insert(r.parts, { p = p, piece = q[1], joint = joint, rest = joint:ToObjectSpace(CF(q[3]) * (q[6] or CFrame.identity)) })
		end
	end
	r.list, r.frames = {}, {}
	for i, q in r.parts do
		q.p.Anchored, q.p.CanCollide, q.p.CanQuery, q.p.CanTouch, q.p.CastShadow = true, false, false, false, kind == "LF_DEER"
		r.list[i] = q.p
	end
	m.Name, m.Parent = kind, bin
	r.model = m
	return r
end
local function put(r, cf: CFrame, pose)
	for i, q in r.parts do
		local a = pose[q.piece]
		r.frames[i] = cf * q.joint * (a or CFrame.identity) * q.rest
	end
	workspace:BulkMoveTo(r.list, r.frames, Enum.BulkMoveMode.FireCFrameChanged)
end
local function wings(r, flying: boolean)
	if r.flying == flying then return end
	r.flying = flying
	for _, q in r.parts do
		if q.piece == "wings_folded" then q.p.LocalTransparencyModifier = flying and 1 or 0
		elseif q.piece:find("^wing_") then q.p.LocalTransparencyModifier = flying and 0 or 1 end
	end
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local function floor(at: Vector3, up: number?): RaycastResult?
	return workspace:Raycast(at + V(0, up or 6, 0), V(0, -40 - (up or 6), 0), ray)
end
local rng = Random.new()
local all = {}
local count = {}
local function add(kind: string, a)
	a.r, a.kind, a.t = make(kind), kind, rng:NextNumber(0, 9)
	count[kind] = (count[kind] or 0) + 1
	table.insert(all, a)
end
local function drop(i: number)
	local a = all[i]
	count[a.kind] -= 1
	a.r.model:Destroy()
	table.remove(all, i)
end
-- free ground some way off, seen or not
local function ground(from: Vector3, lo: number, hi: number, wild: boolean): Vector3?
	local a, d = rng:NextNumber(0, 6.283), rng:NextNumber(lo, hi)
	local at = from + V(math.cos(a) * d, 0, math.sin(a) * d)
	local hit = floor(at, 30)
	if not hit or hit.Normal.Y < 0.9 or hit.Material == Enum.Material.Water or math.abs(hit.Position.Y - from.Y) > 14 or C.inArena(hit.Position) then return nil end
	if wild and (hit.Instance ~= workspace.Terrain or Weather.sheltered(hit.Position)) then return nil end
	return hit.Position
end
local function ruin(at: Vector3)
	for _, p in P.Points do if (V(p.x, 0, p.z) - V(at.X, 0, at.Z)).Magnitude < p.r + 20 then return p end end
	return nil
end

-- HOW THEY MOVE: each returns false when it is time to go
local act = {}
local function flap(t: number, wide: number) return { wing_left = CFrame.Angles(0, 0, math.sin(t) * wide), wing_right = CFrame.Angles(0, 0, -math.sin(t) * wide), leg_left = CFrame.Angles(rad(-75), 0, 0), leg_right = CFrame.Angles(rad(-75), 0, 0) } end
function act.LF_CROW(a, dt, me, speed)
	local gap = (a.at - me).Magnitude
	if not a.up and gap < (speed > 26 and 30 or 19) then
		a.up = 0
		local away = (a.at - me) * V(1, 0, 1)
		a.v = (away.Magnitude > 0.1 and away.Unit or V(1, 0, 0)) * rng:NextNumber(17, 24) + V(rng:NextNumber(-6, 6), rng:NextNumber(9, 14), rng:NextNumber(-6, 6))
		if not a.flock.told then a.flock.told = true Kit.sound("caw", a.at, rng:NextNumber(0.9, 1.1)) end
	end
	wings(a.r, a.up ~= nil)
	if a.up then
		a.up += dt
		a.at += a.v * dt
		put(a.r, CFrame.lookAlong(a.at, a.v), flap(a.t * 19, 0.75))
		return a.up < 7
	end
	-- pecking, a step now and then
	if a.t > (a.next or 0) then a.next = a.t + rng:NextNumber(1.5, 5) a.yaw += rng:NextNumber(-1.2, 1.2) a.hop = a.t end
	local h = math.clamp((a.t - (a.hop or -9)) / 0.35, 0, 1)
	if h < 1 then a.at += (CFrame.Angles(0, a.yaw, 0)).LookVector * dt * 2.4 end
	local peck = math.max(0, math.sin(a.t * 2.3 + a.yaw)) ^ 6
	put(a.r, CF(a.at + V(0, math.sin(h * math.pi) * 0.5, 0)) * CFrame.Angles(-peck * 0.75, a.yaw, 0, Enum.RotationOrder.YXZ), {})
	return gap < 190
end
function act.LF_VULTURE(a, _dt, me)
	wings(a.r, true)
	local w = a.t * 0.32 * a.way + a.off
	local at = a.mid + V(math.cos(w) * a.wide, math.sin(a.t * 0.4) * 5, math.sin(w) * a.wide)
	local ahead = V(-math.sin(w), 0, math.cos(w)) * a.way
	put(a.r, CFrame.lookAlong(at, ahead) * CFrame.Angles(0, 0, 0.3 * a.way), flap(a.t * 5, math.sin(a.t * 0.5 + a.off) > 0.7 and 0.4 or 0.05))
	return (V(a.mid.X, me.Y, a.mid.Z) - me).Magnitude < 420
end
local function trot(a, swing: number)
	local s = math.sin(a.t * a.beat) * swing
	return { leg_front_left = CFrame.Angles(s, 0, 0), leg_back_right = CFrame.Angles(s, 0, 0), leg_front_right = CFrame.Angles(-s, 0, 0), leg_back_left = CFrame.Angles(-s, 0, 0) }
end
-- walks on the ground, turns away from walls and drops
local function walk(a, dt, pace: number): boolean
	local dir = CFrame.Angles(0, a.yaw, 0).LookVector
	local new = a.at + dir * pace * dt
	if a.t > (a.feel or 0) then
		a.feel = a.t + 0.12
		local hit = floor(new, 3)
		if not hit or math.abs(hit.Position.Y - a.at.Y) > 1.8 or hit.Material == Enum.Material.Water or workspace:Raycast(a.at + V(0, 1.2, 0), dir * 4, ray) then a.yaw += rng:NextNumber(1.2, 2.4) a.stuck = (a.stuck or 0) + 1 return a.stuck < 25 end
		a.floor, a.stuck = hit.Position.Y, 0
	end
	a.at = V(new.X, a.at.Y + ((a.floor or a.at.Y) - a.at.Y) * math.min(1, dt * 10), new.Z)
	return true
end
function act.LF_RAT(a, dt, me)
	a.beat = 26
	local gap = (a.at - me).Magnitude
	if gap < 24 and not a.scared then a.scared = a.t local w = a.at - me a.yaw = math.atan2(-w.X, -w.Z) end
	if a.t > (a.next or 0) then a.next = a.t + rng:NextNumber(0.6, 2.6) a.go = not a.go if a.go then a.yaw += rng:NextNumber(-1.4, 1.4) end end
	local going = a.scared or a.go
	local ok = not going or walk(a, dt, a.scared and 21 or 10)
	local pose = going and trot(a, 0.5) or {}
	pose.tail = CFrame.Angles(0, math.sin(a.t * 6) * 0.35, 0)
	put(a.r, CF(a.at) * CFrame.Angles(0, a.yaw, 0), pose)
	return ok and gap < 130 and not (a.scared and a.t - a.scared > 5)
end
function act.LF_DEER(a, dt, me, speed)
	local gap = (a.at - me).Magnitude
	if gap < (speed > 26 and 62 or 42) and not a.scared then a.scared = a.t local w = a.at - me a.yaw = math.atan2(-w.X, -w.Z) end
	if a.scared then
		a.beat = 13
		local ok = walk(a, dt, 40)
		put(a.r, CF(a.at + V(0, math.abs(math.sin(a.t * 6.5)) * 1.3, 0)) * CFrame.Angles(0, a.yaw, 0), trot(a, 0.75))
		return ok and gap < 230 and a.t - a.scared < 9
	end
	a.beat = 4
	if a.t > (a.next or 0) then a.next = a.t + rng:NextNumber(4, 9) a.go = rng:NextNumber() < 0.45 if a.go then a.yaw += rng:NextNumber(-1, 1) end end
	local ok = not a.go or walk(a, dt, 4)
	local pose = a.go and trot(a, 0.35) or {}
	a.down = (a.down or 0) + ((a.go and 0 or math.sin(a.t * 0.5) > -0.3 and 1 or 0) - (a.down or 0)) * math.min(1, dt * 3)
	pose.head = CFrame.Angles(-1.7 * a.down, 0, 0)
	pose.antlers = pose.head
	put(a.r, CF(a.at) * CFrame.Angles(0, a.yaw, 0), pose)
	return ok and gap < 260
end
function act.LF_TUMBLEWEED(a, dt, me)
	local pace = Kit.State:GetAttribute("Weather") == "dust" and 26 or 12
	a.yaw = a.wind
	local ok = walk(a, dt, pace)
	a.wind = a.yaw
	put(a.r, CF(a.at + V(0, math.abs(math.sin(a.t * 2.2)) * 1.4, 0)) * CFrame.Angles(0, a.yaw, 0), { ball = CFrame.Angles(-a.t * pace * 0.55, 0, 0) })
	return ok and (a.at - me).Magnitude < 190 and a.t < a.long
end

local function fill(me: Vector3)
	local few = G.lowParticles and 0.5 or 1
	local weather = Kit.State:GetAttribute("Weather") or "clear"
	local function n(kind) return count[kind] or 0 end
	local storm = weather == "thunder" or weather == "toxic" or weather == "dust"
	if not storm and n("LF_CROW") < 6 * few then
		local at = ground(me, 48, 115, false)
		if at then
			local flock = {}
			for i = 1, rng:NextInteger(3, 5) do
				local hit = floor(at + V(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6)), 5)
				if hit then add("LF_CROW", { at = hit.Position, yaw = rng:NextNumber(0, 6), flock = flock }) end
			end
		end
	end
	local p = ruin(me)
	if p and n("LF_RAT") < 4 * few then
		local at = ground(me, 24, 62, false)
		if at then add("LF_RAT", { at = at, yaw = rng:NextNumber(0, 6) }) end
	end
	if n("LF_VULTURE") == 0 then M.sky = nil end
	if not storm and n("LF_VULTURE") < 3 * few then
		for _, q in P.Points do
			local mid = V(q.x, me.Y + 105, q.z)
			if q.danger >= 2 and (V(q.x, me.Y, q.z) - me).Magnitude < 330 and not (M.sky and M.sky[q.id]) then
				M.sky = { [q.id] = true }
				for i = 1, 3 * few do add("LF_VULTURE", { mid = mid, wide = 34 + i * 13, off = i * 2.1, way = 1 }) end
				break
			end
		end
	end
	if not p and not Weather.sheltered(me) then
		if not storm and n("LF_DEER") < 2 * few then
			local at = ground(me, 95, 165, true)
			if at and not ruin(at) then
				local yaw = rng:NextNumber(0, 6)
				for i = 1, rng:NextInteger(1, 2) do add("LF_DEER", { at = at + V(i * 6, 0, i * 3), yaw = yaw + i }) end
			end
		end
	end
	if not Weather.sheltered(me) and n("LF_TUMBLEWEED") < (weather == "dust" and 5 or 2) * few then
		local at = ground(me, 40, 110, true)
		if at then add("LF_TUMBLEWEED", { at = at, yaw = 0, wind = -1.9 + rng:NextNumber(-0.3, 0.3), long = rng:NextNumber(14, 26) }) end
	end
end

-- SOUNDS OF A PLACE: { sound, softest pitch, loudest pitch, seconds between }
local STEEL = { "creak", 0.7, 1, 16 }
local VOICE = { city = STEEL, crash = STEEL, ship = { "creak", 0.5, 0.7, 11 }, freight = STEEL, heights = { "creak", 0.8, 1.1, 13 }, fair = { "creak", 1, 1.3, 12 }, twin = { "creak", 0.4, 0.6, 14 }, convoy = STEEL,
	radio = { "voice", 0.8, 1, 17 }, drivein = { "static", 0.6, 0.9, 12 }, station = { "static", 0.5, 0.7, 14 }, camp = { "voice", 0.8, 0.95, 22 }, hospital = { "static", 1, 1.3, 19 }, school = { "creak", 1.1, 1.3, 20 }, motel = { "caw", 0.8, 1, 20 }, suburb = { "caw", 0.9, 1.1, 18 }, store = { "static", 0.7, 1, 18 }, fuel = { "creak", 1.1, 1.4, 17 } }

function M.start()
	ray.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("Map"), workspace:WaitForChild("Farm") }
	local crickets, wind = Kit.loop("9112764573"), Kit.loop("9120697823")
	local nextFill, nextVoice, nextBed, nextHit = 0, os.clock() + 6, 0, 0
	RunService.PreRender:Connect(function(dt)
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local now = os.clock()
		local off = not root or Kit.hub()
		local day = not off and not Kit.night()
		if now > nextBed then
			nextBed = now + 1
			local wild = root and not Weather.sheltered(root.Position)
			for p, v in { [crickets] = not off and not day and 0.1 or 0, [wind] = day and (wild and 0.16 or 0.05) or 0 } do
				if v > 0 and not p.IsPlaying then p:Play() elseif v == 0 and p.IsPlaying and p.Volume < 0.01 then p:Stop() end
				if math.abs(p.Volume - v) > 0.004 then Kit.tween(p, 2, { Volume = v }) end
			end
		end
		if not day then
			for i = #all, 1, -1 do drop(i) end
			return
		end
		local me = root.Position
		local speed = (root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude
		if now > nextFill then nextFill = now + 0.9 fill(me) end
		for i = #all, 1, -1 do
			local a = all[i]
			a.t += dt
			local ok, stay = pcall(act[a.kind], a, dt, me, speed)
			if not ok then warn("wildlife", stay) end
			if not ok or not stay then drop(i) end
		end
		if now > nextVoice then
			nextVoice = now + 8
			local p = ruin(me)
			local q = p and VOICE[p.id]
			if q then
				nextVoice = now + q[4] * rng:NextNumber(0.7, 1.4)
				Kit.sound(q[1], me + V(rng:NextNumber(-40, 40), 12, rng:NextNumber(-40, 40)), rng:NextNumber(q[2], q[3]))
			elseif rng:NextNumber() < 0.25 and not Weather.sheltered(me) then Kit.sound("caw", me + V(rng:NextNumber(-60, 60), 30, rng:NextNumber(-60, 60)), 0.9) end
		end
		-- Bram at work outside his forge
		if now > nextHit then
			nextHit = now + 1.1
			for _, r in workspace.Npcs:GetChildren() do
				if r:GetAttribute("Working") and (r.Position - me).Magnitude < 130 then
					local at = r.Position + r.CFrame.LookVector * 2.6 + V(0, 3, 0)
					Kit.sound("anvil", at)
					G.sparks(at, rgb(255, 190, 90), 7, 14, 0.35)
				end
			end
		end
	end)
end
return M
