-- The hands and the gun in first person: springs, the run, shots, reloads and the pieces of each gun.
-- The motion itself is numbers in Client.Motions, made from the animation files. This only plays them, so a changed animation needs no change here.
-- Everything below is in the space of those files: x right, y forward, z up, seen from the camera. Hands.world turns it into Roblox's axes.
local Motions = require(script.Parent.Motions)
local Hands = { motions = Motions }
local V, T = Vector3.new, CFrame.new
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local ZERO, STILL = Vector3.zero, CFrame.identity
local WIDE, LONG, OVER = 0.62, 3, 0.3 -- an arm: how thick, how long, and how far the hand reaches past what it holds
Hands.ArmSize = V(WIDE, LONG, WIDE)
local INTO = CFrame.Angles(-pi / 2, 0, 0)
local BACK = INTO:Inverse()
function Hands.world(m: CFrame): CFrame return INTO * m * BACK end
function Hands.file(p: Vector3): Vector3 return V(p.X, -p.Z, p.Y) end -- a point in a model's own axes, in the files' axes

local function X(d) return CFrame.Angles(rad(d), 0, 0) end
local function Y(d) return CFrame.Angles(0, rad(d), 0) end
local function Z(d) return CFrame.Angles(0, 0, rad(d)) end
-- pitch up, turn left, top to the right
local function rot(p, y, r) return Z(y) * X(p) * Y(r) end
local function around(p: Vector3, m: CFrame) return T(p) * m * T(-p) end

-- Flows through the keys without stopping at each one. It stops only where the direction turns.
local function slope(a: number, b: number, h0: number, h1: number): number
	if a * b <= 0 then return 0 end
	local w1, w2 = 2 * h1 + h0, h1 + 2 * h0
	return (w1 + w2) / (w1 / a + w2 / b)
end
local function flow(times, points, t: number): Vector3
	local n = #times
	if t <= times[1] then return points[1] end
	if t >= times[n] then return points[n] end
	local i = 1
	while t >= times[i + 1] do i += 1 end
	local h = times[i + 1] - times[i]
	local d = (points[i + 1] - points[i]) / h
	local m0, m1 = ZERO, ZERO
	if i > 1 then
		local h0 = times[i] - times[i - 1]
		local c = (points[i] - points[i - 1]) / h0
		m0 = V(slope(c.X, d.X, h0, h), slope(c.Y, d.Y, h0, h), slope(c.Z, d.Z, h0, h))
	end
	if i + 1 < n then
		local h1 = times[i + 2] - times[i + 1]
		local c = (points[i + 2] - points[i + 1]) / h1
		m1 = V(slope(d.X, c.X, h, h1), slope(d.Y, c.Y, h, h1), slope(d.Z, c.Z, h, h1))
	end
	local u = (t - times[i]) / h
	local u2, u3 = u * u, u * u * u
	return points[i] * (2 * u3 - 3 * u2 + 1) + m0 * ((u3 - 2 * u2 + u) * h) + points[i + 1] * (3 * u2 - 2 * u3) + m1 * ((u3 - u2) * h)
end
-- a list of keys { time, point } is split into times and points once, the first time it is used
local split = setmetatable({}, { __mode = "k" })
local function parts(keys, at: number)
	local s = split[keys]
	if not s then
		s = { {}, {} }
		for i, k in keys do s[1][i], s[2][i] = k[1], k[at] end
		split[keys] = s
	end
	return s
end
local function key(keys, t: number): Vector3 local s = parts(keys, 2) return flow(s[1], s[2], t) end

-- a spring for a place and a turn: { x, v } as two Vector3 each
local function spring(f: number, damp: number) return { p = ZERO, a = ZERO, vp = ZERO, va = ZERO, w = 2 * pi * f, z = damp } end
local function step(s, p: Vector3, a: Vector3, dt: number)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		s.vp += ((p - s.p) * (s.w * s.w) - s.vp * (2 * s.z * s.w)) * h
		s.va += ((a - s.a) * (s.w * s.w) - s.va * (2 * s.z * s.w)) * h
		s.p += s.vp * h
		s.a += s.va * h
	end
end

-- which way an arm lies: its hand at h, its elbow toward e
local function arm(h: Vector3, e: Vector3, side: Vector3): CFrame
	local z = (e - h).Unit
	local x = side * 0.6 + V(0.6, 0, 0)
	x = (x - z * x:Dot(z)).Unit
	-- the part's own top is the shoulder
	return INTO * CFrame.fromMatrix(h + z * (LONG / 2 - OVER), x, z)
end

-- looking the weapon over
local LOOK = { len = 2.6, pos = { { 0, ZERO }, { 0.47, V(-0.4, -0.1, 0.3) }, { 1.1, V(-0.42, -0.12, 0.32) }, { 1.56, V(-0.45, -0.15, 0.32) }, { 2.1, V(-0.45, -0.15, 0.34) }, { 2.6, ZERO } }, rot = { { 0, ZERO }, { 0.47, V(10, 46, 26) }, { 1.1, V(12, 56, 34) }, { 1.56, V(6, -36, -32) }, { 2.1, V(4, -44, -40) }, { 2.6, ZERO } }, hits = {}, p = {} }

-- the weapons that use this so far. The others move the old way
local ON = {}
local EXTRA = {} -- weapon -> what moves on its own, below
for _, id in { "husker", "ranger", "sunlance", "rattle", "kestrel", "undertow", "breach", "ox", "popper", "latch", "switchback", "deputy", "marshal", "harrow", "gatekeeper", "copperline", "cutdown", "longspur", "longstalk", "lookout", "gourd",
	"basilisk", "cindermaw", "whiteout", "encore", "ripsaw", "leviathan", "requiem", "eventide", "hivequeen", "sunfall",
	"pitchfork", "bloodmoon", "stormbell", "katana", "broadsword", "battleaxe", "hedgefang", "backfire" } do ON[id] = true end
local function flip(v: Vector3, side: number): Vector3 return V(v.X * side, v.Y, v.Z) end
local g, st -- the gun in hand and everything that moves
function Hands.set(id: string?)
	g = id and ON[id] and Motions[id] or nil
	local quick = g and g.kind == "melee" and g.quick or 6
	st = g and { jolt = spring(5.2, 0.34), run = spring(2.3, 0.8), shake = spring(4.2, 0.42), follow = spring(4.6, 0.62), sway = spring(5, 0.75), blade = spring(quick, 0.62), turned = spring(quick, 0.62), phase = 0, pull = 0, id = id, t = 0, shots = 0, shotAt = -9, turn = 0 } or nil
	if g and g.kind == "melee" then st.blade.p, st.turned.p, st.turned.a = g.rest[1], g.rest[2], g.rest[3] end
	if g and g.pair then
		-- one weapon in each hand, each with its own blow. The left one is the mirror of the right one
		st.pair = {}
		for i, side in { 1, -1 } do
			local h = { side = side, blade = spring(quick, 0.62), turned = spring(quick, 0.62) }
			h.blade.p, h.turned.p, h.turned.a = flip(g.rest[1], side), flip(g.rest[2], side), flip(g.rest[3], side)
			st.pair[i] = h
		end
	end
	return g ~= nil
end
-- from the space of a weapon's own model to the space its motion is measured in. A blade's is its right hand, with the head pointing forward
function Hands.base(id: string): CFrame
	local m = Motions[id]
	return m.kind == "melee" and Hands.world(T(-m.grip) * (m.upright and X(-90) or STILL)) or STILL
end
function Hands.has(id: string): boolean return Motions[id] ~= nil end

-- Starts a movement so that it takes this many seconds. back: a movement that a shot, a run or another one may end early
function Hands.play(prog, seconds: number?, kind: string)
	if st then st.act = { prog = prog, t = 0, rate = seconds and prog.len / seconds or 1, kind = kind, last = -1 } return st.act end
	return nil
end
function Hands.stop(kind: string?) if st and st.act and (not kind or st.act.kind == kind) then st.act = nil end end
function Hands.doing(): string? return st and (st.act and st.act.kind or st.pair and (st.pair[1].act or st.pair[2].act) and "swing") or nil end
-- the reload that fits. loaded: a round is still in. n: how many shells go in
function Hands.reload(seconds: number, loaded: boolean, n: number)
	if g then Hands.play(g.shells and g.shells[math.clamp(n, 1, #g.shells)] or loaded and g.quick or g.full, seconds, "reload") end
end
function Hands.look() if g then Hands.play(LOOK, nil, "look") end end

-- left: rounds still in the gun after this shot
function Hands.shot(rate: number, aim: number, left: number?)
	if not g then return end
	st.shots += 1
	st.shotAt = st.t
	local i, n = st.shots, g.kick
	local s, c = sin(i * 91.7), cos(i * 57.3)
	local a, tw = n ^ 0.75, g.auto and 1 or 0.45
	local calm = 1 - aim * 0.55 -- held against the shoulder, a gun jumps less
	st.jolt.vp += V(0, -6.4 * a, 0.7 * n * calm)
	st.jolt.va += V((g.long and 62 or 105) * n, 16 * s * tw * a, 46 * c * tw * a) * calm
	st.shake.va += V(11 * a, 5 * s * tw * a, 9 * c * tw * a) * calm
	if g.next then
		st.pull = 0
		if left == 0 then Hands.play(g.last, nil, "cycle") else Hands.play(g.next, math.min(g.next.len, rate), "cycle") end
	end
	if g.cycle and not (st.act and st.act.kind == "reload") then Hands.play(g.cycle, math.min(g.cycle.len, rate), "cycle") end
end
-- A blow. which: its number in the combo, or "special" or "raise". Returns how many seconds until it lands
function Hands.swing(which: number | string): number?
	if not g or g.kind ~= "melee" then return nil end
	local p = g.combo[which] or g[which]
	if not p then return nil end
	if st.pair then
		st.act = nil
		for _, h in st.pair do if p.who == "both" or (p.who == "right") == (h.side > 0) then h.act = { prog = p, t = 0, last = -1 } end end
		return p.hit
	end
	Hands.play(p, nil, type(which) == "string" and "special" or "swing")
	return p.hit
end
-- how many blows follow one another before it starts again with the first
function Hands.blows(): number? return g and g.combo and #g.combo end
-- The blade sticks for a moment when it bites. It moves on slowly for so many seconds
function Hands.stick(seconds: number) if st then st.stuck = seconds end end
-- Where a point of the blade is t seconds into a blow, seen from the eye in Roblox's axes, for the light that follows the edge.
-- far, low: how far it is from the hand toward the tip and toward the edge. side: -1 is the left hand of a pair
function Hands.path(id: string, which: number, t: number, far: number, low: number, side: number): Vector3
	local p = Motions[id].combo[which]
	local at = key(p.pos, t) + key(p.d, t).Unit * far + key(p.e, t).Unit * low
	return V(at.X * side, at.Z, -at.Y)
end
function Hands.blow(id: string, which: number) local m = Motions[id] return m and m.combo and m.combo[which] end
-- a push from outside, such as a landing
function Hands.push(p: Vector3, a: Vector3) if st then st.jolt.vp += p st.jolt.va += a end end

-- a weapon that points along d and cuts toward e
local function facing(d: Vector3, e: Vector3): CFrame
	local y = d.Unit
	local z = -(e - y * e:Dot(y)).Unit
	return CFrame.fromMatrix(ZERO, y:Cross(z), y, z)
end
local function bitten(dt: number): number
	if not st.stuck or st.stuck <= 0 then return dt end
	st.stuck -= dt
	return dt * 0.15
end
local function swung(dt: number, q)
	dt = bitten(dt)
	local t, act = st.t, st.act
	if act then
		act.t += dt
		if act.t >= act.prog.len then st.act = nil act = nil end
	end
	local rest, blow = g.rest, act and act.kind ~= "look" and act.prog
	step(st.run, V(q.run and not blow and 1 or 0, 0, 0), ZERO, dt)
	if blow then st.run.p *= math.exp(-14 * dt) end
	local sc = math.clamp(st.run.p.X, 0, 1)
	local w = q.walk * (1 - sc)
	st.phase += dt * 2 * pi / 0.66 * (0.25 + 0.75 * math.max(sc, w * 0.66))
	local phase, b = st.phase, 2 * pi / 4
	if blow and act.last < blow.hit and act.t >= blow.hit then st.shake.va += blow.kick end
	if act then act.last = act.t end
	step(st.blade, blow and key(blow.pos, act.t) or rest[1], ZERO, dt)
	step(st.turned, blow and key(blow.d, act.t) or rest[2], blow and key(blow.e, act.t) or rest[3], dt)
	step(st.shake, ZERO, ZERO, dt)
	step(st.sway, V(q.sway.X * 1.5, 0, q.sway.Y * 1.5), V(q.sway.Y * 40, q.sway.X * -45, q.sway.X * 55), dt)
	local S, st2 = sin(phase), cos(2 * phase - 0.35) + 0.22 * cos(4 * phase - 0.9)
	local go = sc + w * (blow and 0.1 or 0.3)
	local down = q.draw * q.draw
	local p = st.blade.p:Lerp(g.run[1], sc) + V(0.006 * sin(b * t * 0.5 + 0.6), 0.004 * sin(b * t + 0.3), 0.018 * sin(b * t)) * (1 - 0.7 * sc)
		+ V(0.15 * S, 0.05 * cos(2 * phase), -0.09 * st2) * go + st.sway.p + V(0, 0, -2.6 * down)
	local m = facing(st.turned.p, st.turned.a):Lerp(facing(g.run[2], g.run[3]), sc)
	local a = st.sway.a
	local sway = X(0.7 * sin(b * t - 0.7) * (1 - sc) + go * 5 * cos(2 * phase - 1.1)) * Z(go * 6 * sin(phase - 0.45)) * rot(a.X - 40 * down, a.Y, a.Z)
	if act and act.kind == "look" then
		local u = act.t
		p += key(LOOK.pos, u) * 0.5
		m *= Y(key(LOOK.rot, u).Z * 2.6)
	end
	local gun = T(p) * sway * m
	local rh, lh = gun * ZERO, gun * g.left
	-- the elbows follow the hands
	local function elbow(h, home, e)
		e += (h - home) * 0.45
		return V(e.X, math.min(e.Y, h.Y - 0.9), e.Z)
	end
	local side = gun.XVector * 0.25
	local shk = st.shake.a
	local head = { V(-0.05 * cos(2 * phase) * sc, 0.05 * S * sc, 0), V(shk.X + 0.45 * sc * cos(2 * phase - 0.6), shk.Y + 0.35 * sc * S, shk.Z + 0.8 * sc * sin(phase - 0.3)) }
	return INTO * gun * BACK, {}, arm(lh, elbow(lh, V(0.55, 1.7, -1.4), V(-1.2, -0.9, -2.2)), side), arm(rh, elbow(rh, V(0.75, 2, -1.05), V(1.35, -1, -2)), side), head, nil
end

-- The same for a pair: each hand has its own blow, and they pump in turn while running
local function paired(dt: number, q)
	dt = bitten(dt)
	local t, look = st.t, st.act
	if look then
		look.t += dt
		if look.t >= look.prog.len then st.act = nil look = nil end
	end
	local busy = false
	for _, h in st.pair do
		if h.act then
			h.act.t += dt
			if h.act.t >= h.act.prog.len then h.act = nil else busy = true end
		end
	end
	step(st.run, V(q.run and not busy and 1 or 0, 0, 0), ZERO, dt)
	if busy then st.run.p *= math.exp(-14 * dt) end
	local sc = math.clamp(st.run.p.X, 0, 1)
	local w = q.walk * (1 - sc)
	st.phase += dt * 2 * pi / 0.66 * (0.25 + 0.75 * math.max(sc, w * 0.66))
	local phase, b = st.phase, 2 * pi / 4
	local go = sc + w * (busy and 0.1 or 0.3)
	local down = q.draw * q.draw
	for _, h in st.pair do
		local act = h.act
		local blow = act and act.prog
		if blow and act.last < blow.hit and act.t >= blow.hit then
			local k = blow.kick
			-- both at once push the view straight back, and only count once
			if blow.who ~= "both" then st.shake.va += V(k.X, k.Y * h.side, k.Z * h.side) elseif h.side > 0 then st.shake.va += V(k.X, 0, 0) end
		end
		if act then act.last = act.t end
		step(h.blade, flip(blow and key(blow.pos, act.t) or g.rest[1], h.side), ZERO, dt)
		step(h.turned, flip(blow and key(blow.d, act.t) or g.rest[2], h.side), flip(blow and key(blow.e, act.t) or g.rest[3], h.side), dt)
	end
	step(st.shake, ZERO, ZERO, dt)
	step(st.sway, V(q.sway.X * 1.5, 0, q.sway.Y * 1.5), V(q.sway.Y * 40, q.sway.X * -45, q.sway.X * 55), dt)
	local S, st2 = sin(phase), cos(2 * phase - 0.35) + 0.22 * cos(4 * phase - 0.9)
	local a = st.sway.a
	local guns, arms = {}, {}
	for i, h in st.pair do
		local s = h.side
		local sn = S * s -- the other hand is half a step behind
		local p = h.blade.p:Lerp(flip(g.run[1], s), sc) + V(0.006 * sin(b * t * 0.5 + 0.6), 0.004 * sin(b * t + 0.3), 0.018 * sin(b * t + (s < 0 and 0.5 or 0))) * (1 - 0.7 * sc)
			+ V(-0.1 * sn * s, 0.34 * sn, 0.16 * sn - 0.05 * st2) * go + st.sway.p + V(0, 0, -2.6 * down)
		local m = facing(h.turned.p, h.turned.a):Lerp(facing(flip(g.run[2], s), flip(g.run[3], s)), sc)
		local sway = X(0.7 * sin(b * t - 0.7) * (1 - sc) + go * 9 * sn) * Z(go * 6 * sin(phase - 0.45)) * rot(a.X - 40 * down, a.Y, a.Z)
		if look then
			p += flip(key(LOOK.pos, look.t), s) * 0.5
			m *= Y(key(LOOK.rot, look.t).Z * 2.6 * s)
		end
		local gun = T(p) * sway * m
		local hand = gun * ZERO
		local e = (s > 0 and V(1.35, -1, -2) or V(-1.2, -0.9, -2.2)) + (hand - (s > 0 and V(0.75, 2, -1.05) or V(-0.75, 1.7, -1.4))) * 0.45
		guns[i], arms[i] = gun, arm(hand, V(e.X, math.min(e.Y, hand.Y - 0.9), e.Z), gun.XVector * 0.25)
	end
	-- The picture is drawn round the right one, so the left one is told how far it is from there.
	-- Both are modeled side by side, twice the grip's X apart
	local off = guns[1]:Inverse() * guns[2] * T(2 * g.grip.X, 0, 0)
	local pc = { off = INTO * off * BACK }
	if g.ram then
		-- the fists shoot out as they land, and slide home
		local function ram(h)
			local u = h.act and h.act.t - h.act.prog.hit + 0.03 or -1
			return T(0, u < 0 and 0 or g.ram * math.min(1, u / 0.04) * (u < 0.08 and 1 or math.exp(-9 * (u - 0.08))), 0)
		end
		pc.ram, pc.off_ram = INTO * ram(st.pair[1]) * BACK, INTO * off * ram(st.pair[2]) * BACK
	end
	local shk = st.shake.a
	local head = { V(-0.05 * cos(2 * phase) * sc, 0.05 * S * sc, 0), V(shk.X + 0.45 * sc * cos(2 * phase - 0.6), shk.Y + 0.35 * sc * S, shk.Z + 0.8 * sc * sin(phase - 0.3)) }
	return INTO * guns[1] * BACK, pc, arms[2], arms[1], head, nil
end

-- the pieces of the crate weapons. pc: the pieces so far. t: a running clock. u: seconds since the last shot. r: how far into a reload, or false.
-- left: rounds in the gun. A piece set to false is out of sight
local function sm(u: number) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
function EXTRA.ripsaw(pc, t, u, r, left, _, dt)
	local mid, slow = V(0, 1.7, 0.06), Motions.ripsaw.slow
	-- the saw turns slowly in the hand and screams while it cuts
	if not (r and r > 0.26 * slow) then st.saw = (st.saw or 0) - dt * (u < 0.5 and 1500 or 240)
	elseif r > 1.42 * slow then st.saw -= dt * 1500 * (r - 1.42 * slow) end
	local spin = around(mid, X((st.saw or 0) % 360))
	if r then if r < 0.26 * slow then pc.blade = left > 0 and spin or false else pc.blade = (pc.blade or STILL) * spin end return end
	-- it is thrown, and the next one slides on
	if u < 0.08 then pc.blade = T(0, 95 * u, 0) * spin
	elseif left == 0 or u < 0.24 then pc.blade = false
	elseif u < 0.36 then pc.blade = T(0, 40 * (0.36 - u), 0) * spin
	else pc.blade = spin end
end
function EXTRA.leviathan(pc, _, u, r, left)
	local mid, slow = V(0, -0.42, 0.12), Motions.leviathan.slow
	if r then
		if r < 0.88 * slow then pc.harpoon = left > 0 and r < 0.3 and (pc.harpoon or STILL) or false end
		pc.drum = around(mid, X(-300 * sm((r - 1.45 * slow) / 0.5)))
	elseif u < 0.1 then pc.harpoon, pc.drum = T(0, 120 * u, 0), around(mid, X(-2400 * u))
	elseif left == 0 or u < 0.45 then pc.harpoon = false
	elseif u < 0.7 then
		local v = 1 - (u - 0.45) / 0.25
		pc.harpoon, pc.drum = T(0, 1.2 * v * v, 0), around(mid, X(90 * v))
	end
end
function EXTRA.eventide(pc, _, u, r)
	if r or u > 1.5 then return end
	local a = 17 * math.exp(-6 * u) * cos(9 * u) * math.min(1, u / 0.04)
	pc.claw_top, pc.claw_bottom = around(V(0, 1.35, 0.52), X(a)), around(V(0, 1.35, -0.28), X(-a))
end
function EXTRA.hivequeen(pc, t, u, r)
	local mid = V(0, 0.45, 0.65)
	if r then
		-- the queen flies up while her combs are changed
		local up = sm((r - 0.12) / 0.35) * (1 - sm((r - 1.76) / 0.34))
		pc.bee = T(V(0.1 * sin(r * 4.3), 0.1 * sin(r * 3.1), 0.5 + 0.07 * sin(r * 9)) * up) * around(mid, Z(14 * sin(r * 3.4) * up) * X((-8 + 5 * sin(r * 11)) * up))
	else
		local a = 1.6 * sin(t * 2.1) * math.max(0, sin(t * 0.9))
		if u < 0.5 then a += 10 * math.exp(-7 * u) * sin(50 * u) end
		pc.bee = around(mid, X(a))
	end
end
function EXTRA.sunfall(pc, _, _, r, left, act)
	-- the arrow lies on the string wherever the string is
	local on = pc.string or STILL
	if act and act.kind == "cycle" then
		if act.t < 0.1 then pc.arrow = T(0, -1.04 + 130 * act.t, 0)
		elseif act.t < 0.46 or act.prog == g.last then pc.arrow = false end
	elseif r then if r < 1.7 then pc.arrow = false end
	else pc.arrow = left > 0 and on or false end
end

-- One frame. q: run (true while sprinting), walk (0 to 1), aim (0 to 1), eye (the sight, and how far behind it the eye is), sway (how fast the view turns),
-- draw (1 while the weapon is still down, to 0), dry (an empty pistol),
-- pull (how far a shot is held back, 0 to 1), left (rounds in the gun). Returns the gun, its pieces (false hides one), both arms and the camera's own movement.
function Hands.step(dt: number, q, heard: ((number) -> ())?)
	st.t += dt
	if g.kind == "melee" then return (st.pair and paired or swung)(dt, q) end
	local t, act = st.t, st.act
	if act then
		act.t += dt * act.rate
		if act.t >= act.prog.len then st.act = nil act = nil end
	end
	local reloading = act and act.kind == "reload"
	-- how far a shot is held back. It is let down slowly when nothing was fired
	local pull = q.pull or 0
	st.pull = math.max(pull, st.pull - dt * 6)
	if g.draw and not act and st.pull > 0 then act = { prog = g.draw, t = st.pull * g.draw.len, kind = "draw", last = 99 } end
	local still = 1 - q.aim * 0.86
	step(st.run, V(q.run and (reloading and 0.25 or 1) or 0, 0, 0), ZERO, dt)
	local s = st.run.p.X
	local sc = math.clamp(s, 0, 1)
	local w = q.walk * (1 - sc)
	st.phase += dt * 2 * pi / 0.66 * (0.25 + 0.75 * math.max(sc, w * 0.66))
	local phase = st.phase
	local r = act and act.t
	if act then
		for _, h in act.prog.hits do
			if act.last < h[1] and r >= h[1] then
				st.jolt.vp += h[2]
				st.jolt.va += h[3]
				st.shake.va += V(h[3].X * 0.07, 0, h[3].Z * 0.1)
				if heard then heard(h[3].Magnitude) end
			end
		end
		act.last = r
	end
	-- a slow breath, and the figure of eight of a run. A walk is a small run
	local b = 2 * pi / 4
	local S = sin(phase)
	local st2 = cos(2 * phase - 0.35) + 0.22 * cos(4 * phase - 0.9)
	local calm = (1 - 0.7 * sc) * still
	local go = sc + w * 0.3 * still
	local swP = V(0.006 * sin(b * t * 0.5 + 0.6), 0.004 * sin(b * t + 0.3), 0.016 * sin(b * t)) * calm + V(0.165 * S, 0.05 * cos(2 * phase) - 0.02, -0.092 * st2) * go
	local swA = V(0.55 * sin(b * t - 0.7), 0.35 * sin(b * t * 0.5), 0.6 * sin(b * t * 0.5 - 0.5)) * calm + V(4.6 * cos(2 * phase - 1.1), 7.5 * sin(phase - 0.45), 8.5 * sin(phase - 0.7)) * (sc + w * 0.12 * still)
	local toP, toA = act and key(act.prog.pos, r) or ZERO, act and key(act.prog.rot, r) or ZERO
	if not g.draw and st.pull > 0 then
		-- a charged shot: the gun is drawn in and trembles more and more
		local u = st.pull
		toP += V(-0.02, -0.14, 0.05) * u
		toA += V(3, g.kind == "organ" and 6 * sin(2 * pi * u) or 0, -3) * u
		st.jolt.va += V(140 * sin(t * 117), 0, 160 * sin(t * 97 + 1)) * (u * u * dt)
	end
	step(st.follow, toP, toA, dt)
	step(st.jolt, ZERO, ZERO, dt)
	step(st.shake, ZERO, ZERO, dt)
	-- the gun trails behind a quick turn of the view
	step(st.sway, V(q.sway.X * 1.5, 0, q.sway.Y * 1.5) * still, V(q.sway.Y * 40, q.sway.X * -45, q.sway.X * 55) * still, dt)

	local arc = 4 * sc * (1 - sc)
	local down = q.draw * q.draw
	local hip, turn = g.hip, g.hipr
	if q.aim > 0.001 and q.eye then
		hip = hip:Lerp(V(-q.eye.X, q.far - q.eye.Y, -q.eye.Z), q.aim)
		turn = turn:Lerp(q.tilt or ZERO, q.aim)
	end
	local pos = hip + g.run * s + V(0, 0, -0.1 * arc - 1.4 * down) + st.follow.p + swP + st.jolt.p + st.sway.p
	local a = turn + g.runr * s + st.follow.a + swA + st.jolt.a + st.sway.a + V(-50 * down, 0, 9 * arc)
	local piv = g.grip + V(0, g.long and -0.35 or -0.1, 0.2)
	local gun = T(pos + piv) * rot(a.X, a.Y, a.Z) * T(-piv)

	-- the pieces that move on their own
	local pc = {}
	if act then
		for n, k in act.prog.p do
			if k.pos then
				local m = T(key(k.pos, r))
				if k.rot then
					local e = key(k.rot, r)
					m *= around(k.piv, Y(e.Y) * X(e.X))
				end
				pc[n] = m
			end
		end
	end
	local since = t - st.shotAt
	if since < 0.075 and (g.kind == "ak" or g.kind == "rifle" or g.kind == "pistol") then pc.slide = T(0, -0.33 * sin(pi * since / 0.075), 0)
	elseif q.dry and not reloading then pc.slide = T(0, -0.28, 0) end
	if g.kind == "revolver" then
		-- the drum turns by one round with each shot
		if reloading and r > 0.6 then st.turn = st.shots end
		local n = st.shots - st.turn
		if n > 0 then pc.drum = (pc.drum or STILL) * around(V(0, 0.12, 0.1), Y(60 * (n - 1 + math.min(1, since / 0.1)))) end
	end

	local extra = EXTRA[st.id]
	if extra then extra(pc, t, since, reloading and r, q.left or 1, act, dt) end

	local function at(on: string, p: Vector3): Vector3
		if on == "c" then return p end
		return gun * ((pc[on] or STILL) * p)
	end
	local function hand(keys, rest: string, home: Vector3): Vector3
		if not keys then return at(rest, home) end
		if #keys == 1 then return at(keys[1][2], keys[1][3]) end
		local times, points = {}, {}
		for i, k in keys do times[i], points[i] = k[1], at(k[2], k[3]) end
		return flow(times, points, r)
	end
	local prog = act and act.prog
	local lh = hand(prog and prog.L, g.kind == "pump" and "pump" or "g", g.left)
	local rh = hand(prog and prog.R, "g", g.grip)
	local le = prog and prog.le and key(prog.le, r) or V(-1.15, -0.9, -2)
	local re = prog and prog.re and key(prog.re, r) or g.re
	local sw = V(swP.X * 0.5, 0, swP.Z * 0.6)
	le += sw + V(0.25, -0.1, 0.15) * sc
	re += sw + V(0.05, 0, -0.05) * sc
	-- the elbows follow the hands inward while aiming
	le += V(0.35, 0, -0.1) * q.aim
	re += V(-0.35, 0, -0.1) * q.aim

	-- shells, cases and the like
	local props
	if prog and prog.props then
		props = {}
		for i, p in prog.props do
			for k = 2, #p do
				local iv = p[k]
				if r >= iv[1] and r < iv[2] then
					local m
					if iv[3] == "hand" or iv[3] == "rhand" then m = T(iv[3] == "hand" and lh or rh) * gun.Rotation * T(iv[4])
					elseif iv[3] == "gun" then m = gun * T(key(iv[4], r))
					else
						-- let go: it falls from where the gun was
						local d = act.falls and act.falls[p]
						if not d or d.k ~= k then
							act.falls = act.falls or {}
							d = { k = k, gun = gun }
							act.falls[p] = d
						end
						local u = r - iv[1]
						m = T(d.gun * iv[4] + d.gun:VectorToWorldSpace(iv[5]) * u + V(0, 0, -12 * u * u)) * d.gun.Rotation * X(-420 * u)
					end
					props[i] = { p[1], INTO * m * BACK }
				end
			end
		end
	end
	-- the rounds of a launcher sit in its drum, drop out and are pushed in one by one
	local rounds
	if prog and prog.p.round1 then
		rounds = {}
		local drum = pc.drum or STILL
		for i = 1, 6 do
			local k = prog.p["round" .. i]
			local m = gun * drum
			if r >= k.out[1] and r < k.out[2] then
				local u = r - k.out[1]
				m = u < 0.42 and T(0, 0, -14 * u * u) * gun * drum * T(0, -3.2 * u, 0) or false
			elseif r >= k.hand[1] and r < k.hand[2] then m = gun * T(gun:PointToObjectSpace(lh) + k.seat - drum * k.rest) * drum end
			rounds["round" .. i] = m and gun:Inverse() * m
		end
	end
	for n, m in pc do pc[n] = m and INTO * m * BACK end
	for n, m in rounds or {} do pc[n] = m and INTO * m * BACK end
	local side = gun.XVector
	local shk = st.shake.a
	-- how the camera itself moves: aside and up, then pitch, yaw and roll in degrees
	local head = { V(0.05 * S * sc, -0.05 * cos(2 * phase) * sc, 0), V(shk.X + 0.45 * sc * cos(2 * phase - 0.6), shk.Y + 0.35 * sc * S, shk.Z + 0.8 * sc * sin(phase - 0.3)) }
	return INTO * gun * BACK, pc, arm(lh, le, side), arm(rh, re, side), head, props
end
return Hands
