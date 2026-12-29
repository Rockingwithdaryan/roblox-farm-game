-- The five mini bosses: their special attacks, being knocked off balance, and the places they walk by day.
-- Every attack is drawn on the ground before it lands and always leaves a way out. Client.TitanFx draws them, Shared.BossTracks moves the bodies.
-- After an attack a boss is open for a moment: it takes half as much damage again, and enough of it makes the boss stagger.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Z = require(script.Parent.Zombies)
local Roam = require(script.Parent.Roam)
local State, Net = RS.State, RS.Net
local V = Vector3.new

local T = { extra = {} }
local function flat(v: Vector3) return V(v.X, 0, v.Z) end
local function tell(...) Net.Fx:FireAllClients("Titan", ...) end
local function turned(dir: Vector3, degrees: number) return CFrame.Angles(0, math.rad(degrees), 0) * dir end

local function clip(z, name: string) z.root:SetAttribute("Act", name .. "|" .. workspace:GetServerTimeNow()) end
-- waits, then says whether the attack is still going on
local function hold(z, turn: number, t: number): boolean
	task.wait(t)
	return not z.dead and z.turn == turn
end
local function open(z, t: number) z.openUntil, z.openHurt = os.clock() + t, 0 end
local function hurt(q, n: number, from: Vector3)
	if q.hum.Health <= 0 then return end
	q.hum:TakeDamage(n * C.hurtScale(State:GetAttribute("Day")))
	q.plr:SetAttribute("HitAt", os.clock())
	Net.Fx:FireClient(q.plr, "Hurt", from)
end
-- Everyone inside a shape. Plants are never hit. test is given the way from the place the attack started. Returns how many players were hit
local function sweep(z, from: Vector3, n: number, test: (Vector3) -> boolean, done: { [any]: boolean }?): number
	local hits = 0
	for _, q in Z.people() do
		if math.abs(q.pos.Y - from.Y) < 13 and test(flat(q.pos - from)) and not (done and done[q.plr]) then
			if done then done[q.plr] = true end
			hurt(q, n, from)
			hits += 1
		end
	end
	return hits
end
local function lane(dir: Vector3, long: number, wide: number)
	local side = V(-dir.Z, 0, dir.X)
	return function(d) return d:Dot(dir) > -2 and d:Dot(dir) < long and math.abs(d:Dot(side)) < wide / 2 + 0.6 end
end
local function sector(dir: Vector3, long: number, half: number)
	return function(d) return d.Magnitude < long and (d.Magnitude < 3 or math.deg(math.acos(math.clamp(d.Unit:Dot(dir), -1, 1))) < half) end
end

local function stagger(z)
	z.turn += 1
	z.busy, z.nextSig = os.clock() + 2, os.clock() + 4.5
	open(z, 2)
	z.openHurt = -math.huge -- once is enough
	clip(z, "Stagger")
	tell("Stagger", z.pos, z.def.height)
end
local function guard(z, amount: number): number
	if os.clock() > (z.openUntil or 0) then return amount end
	amount *= 1.5
	z.openHurt += amount
	if z.openHurt > z.max * 0.13 then
		z.openHurt = -math.huge
		task.defer(function() if not z.dead then stagger(z) end end)
	end
	return amount
end

-- THE ATTACKS. Each runs by itself; dir points at the target when it starts --------------------------------
local sig = {}
local function late(z): boolean return z.hp < z.max * 0.5 end -- each attack gets worse at half health

-- a crack runs down a straight lane. The drill stays stuck for a moment
function sig.Derail(z, turn, dir)
	local from, test = z.pos, lane(dir, 48, 9)
	z.busy = os.clock() + 3.3
	tell("Lane", from, dir, 48, 9, 1.06)
	if not hold(z, turn, 1.06) then return end
	tell("Crack", from, dir, 48)
	sweep(z, from, z.def.hurt, test)
	open(z, 2.2)
	if late(z) then
		tell("Lane", from, dir, 48, 9, 1.2)
		if not hold(z, turn, 1.2) then return end
		tell("Crack", from + dir * 48, -dir, 48)
		sweep(z, from, z.def.hurt * 0.8, test)
	end
end

-- pods land round the target. Shoot them before they burst: losing all of them knocks her off balance
function sig.Sporefall(z, turn, dir, at)
	z.busy = os.clock() + 2.1
	local n = late(z) and 4 or 3
	local spots, first = { at }, math.random() * math.pi * 2
	for i = 2, n do
		local a = first + i / (n - 1) * math.pi * 2
		table.insert(spots, at + V(math.cos(a), 0, math.sin(a)) * math.random(13, 17))
	end
	for i, s in spots do spots[i] = V(s.X, Roam.floor(s, z.pos.Y), s.Z) end
	tell("Pods", z.pos, z.def.height, spots)
	if not hold(z, turn, 1.85) then return end
	open(z, 1.6)
	local left = n
	for _, s in spots do
		local pod = Z.make("pod", State:GetAttribute("Day"), s, dir)
		pod.root:SetAttribute("Fuse", 2.8)
		pod.roam = function()
			left -= 1
			tell("Pop", s)
			if left == 0 and not z.dead then stagger(z) end
		end
		task.delay(2.8, function()
			if pod.dead then return end
			pod.dead = true
			Z.alive[tostring(pod.id)] = nil
			pod.root:Destroy()
			tell("Spores", s, 10, 4)
			for i = 0, 7 do
				for _, q in Z.people() do
					if flat(q.pos - s).Magnitude < 10 and math.abs(q.pos.Y - s.Y) < 11 then
						hurt(q, i == 0 and z.def.hurt or 4, s)
						q.plr:SetAttribute("SlowUntil", workspace:GetServerTimeNow() + 0.9)
					end
				end
				task.wait(0.5)
			end
		end)
	end
end

-- a ring of dead air runs outward. Two wedges stay quiet: stand in one
function sig.Blackout(z, turn, dir)
	local half, from = 27, z.pos
	local function safe(way) return function(d) return d.Magnitude > 0.1 and math.abs(d.Unit:Dot(way)) > math.cos(math.rad(half)) end end
	local first = turned(dir, math.random() < 0.5 and 48 or -48)
	local second = turned(first, 62)
	local again = late(z)
	z.busy = os.clock() + (again and 4.6 or 3)
	tell("Quiet", from, first, half, 46, 2.1)
	for i = 1, again and 2 or 1 do
		if not hold(z, turn, i == 1 and 1.05 or 0.6) then return end
		tell("Ring", from + V(0, 1, 0), 46, 1)
		if i == 1 and again then tell("Quiet", from, second, half, 46, 2.7) end
		local quiet, done = safe(i == 1 and first or second), {}
		for step = 1, 10 do
			if not hold(z, turn, 0.1) then return end
			local r = step * 4.6
			sweep(z, from, z.def.hurt, function(d) return d.Magnitude < r and d.Magnitude > r - 7 and not quiet(d) end, done)
		end
	end
	open(z, 1.6)
end

-- a straight jab, then a wide hook. If both miss he is thrown off balance
function sig.DoubleTake(z, turn, dir, _, again)
	local from = z.pos
	z.busy = os.clock() + 2.6
	tell("Lane", from, dir, 20, 7, 0.93)
	if not hold(z, turn, 0.93) then return end
	tell("Punch", from + dir * 13 + V(0, 5, 0), dir)
	local hits = sweep(z, from, z.def.hurt * 0.8, lane(dir, 20, 7))
	tell("Fan", from, dir, 17, 66, 0.52)
	if not hold(z, turn, 0.52) then return end
	tell("Punch", from + dir * 9 + V(0, 5, 0), turned(dir, 80))
	hits += sweep(z, from, z.def.hurt, sector(dir, 17, 66))
	if hits == 0 and not again then
		open(z, 2)
		z.busy = os.clock() + 1.9
	elseif late(z) and not again and hold(z, turn, 0.4) then
		clip(z, "DoubleTake")
		sig.DoubleTake(z, turn, dir, nil, true)
	end
end

-- a cone of flame. His core stays open afterwards, and later the ground keeps burning
function sig.Boilover(z, turn, dir)
	z.busy = os.clock() + 3.2
	local from, test = z.pos, sector(dir, 32, 29)
	tell("Fan", from, dir, 32, 29, 1.05)
	if not hold(z, turn, 1.05) then return end
	tell("Flames", from + V(0, 8, 0), dir)
	for _ = 1, 4 do
		sweep(z, from, z.def.hurt, test)
		if not hold(z, turn, 0.15) then return end
	end
	open(z, 2)
	if late(z) then
		for _, d in { 12, 24 } do
			local s = from + turned(dir, d == 12 and 14 or -12) * d
			s = V(s.X, Roam.floor(s, from.Y), s.Z)
			tell("Burn", s, 7, 5)
			task.spawn(function()
				for _ = 1, 10 do
					task.wait(0.5)
					for _, q in Z.people() do if flat(q.pos - s).Magnitude < 7 and math.abs(q.pos.Y - s.Y) < 8 then hurt(q, 6, s) end end
				end
			end)
		end
	end
end

-- MORE ATTACKS. They use no baked clip (Client.BossMoves moves the body), so any boss can have them ------------------
local solid = RaycastParams.new()
solid.FilterType, solid.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map }
local function disc(r: number) return function(d) return d.Magnitude < r end end
local function ground(z, at: Vector3): Vector3 return V(at.X, Roam.floor(at, z.pos.Y), at.Z) end
-- may a boss stand here? At night it stays on its own side of the hedge and off the tree
local function free(z, p: Vector3): boolean
	local far = flat(p).Magnitude
	if z.roam then return flat(p - z.home).Magnitude < ((z.huntUntil or 0) > os.clock() and 300 or 110) and math.abs(Roam.floor(p, z.pos.Y) - z.pos.Y) < 7 end
	if flat(z.pos).Magnitude > C.WallRadius - 6 then return far > C.WallRadius + 8 end
	if far > C.WallRadius - 12 or far < C.TreeRadius + 14 then return false end
	for _, o in C.Obstacles do if flat(p - V(o[1], 0, o[2])).Magnitude < o[3] + 4 then return false end end
	return true
end
-- the furthest place on the way to a goal that it can reach
local function reachable(z, goal: Vector3, wall: boolean?): Vector3
	local way, last = flat(goal - z.pos), z.pos
	if way.Magnitude < 1 then return z.pos end
	for d = 2, way.Magnitude, 2 do
		local p = z.pos + way.Unit * d
		if not free(z, p) or wall and workspace:Raycast(last + V(0, 4, 0), way.Unit * 5, solid) then return last end
		last = ground(z, p)
	end
	return last
end
local function place(z, p: Vector3)
	z.pos = p
	z.root.CFrame = CFrame.lookAlong(p, z.face)
end
-- everyone near enough to be aimed at
local function marks(z, reach: number): { Vector3 }
	local out = {}
	for _, q in Z.people() do if flat(q.pos - z.pos).Magnitude < reach and math.abs(q.pos.Y - z.pos.Y) < 16 then table.insert(out, q.pos) end end
	return out
end

-- jumps high and comes down on the mark. The ring on the ground fills up as it falls
function sig.Leap(z, turn, dir, at)
	z.busy = os.clock() + 2.6
	local from, to = z.pos, reachable(z, at - dir * 2)
	tell("Disc", to, 14, 1.35)
	if not hold(z, turn, 0.55) then return end
	tell("Hop", from)
	for i = 1, 16 do
		if not hold(z, turn, 0.05) then return end
		place(z, from:Lerp(to, i / 16))
	end
	tell("Land", to, 14, (z.def.glow or z.def.tint))
	sweep(z, to, z.def.hurt * 1.15, disc(14))
	open(z, 1.7)
end
-- three fast punches that keep turning towards the target
function sig.Flurry(z, turn, dir)
	z.busy = os.clock() + 3.6
	local hits = 0
	for i, wait in { 0.55, 0.45, 0.45 } do
		local best, at = 40, nil
		for _, p in marks(z, 40) do local d = flat(p - z.pos).Magnitude if d < best then best, at = d, p end end
		if at and flat(at - z.pos).Magnitude > 0.5 then dir = flat(at - z.pos).Unit end
		z.face = dir
		place(z, z.pos)
		tell("Fan", z.pos, dir, 19, 34, wait)
		if not hold(z, turn, wait) then return end
		tell("Punch", z.pos + dir * 12 + V(0, 5, 0), dir)
		hits += sweep(z, z.pos, z.def.hurt * 0.75, sector(dir, 19, 34))
		if i < 3 then place(z, reachable(z, z.pos + dir * 4, true)) end
	end
	open(z, hits == 0 and 2.4 or 1.4)
end
-- roots burst out in a line that chases the target
function sig.Vines(z, turn, dir, at)
	z.busy = os.clock() + 3
	if not hold(z, turn, 0.75) then return end
	local p, done = z.pos + dir * 7, {}
	for i = 1, late(z) and 9 or 7 do
		if z.dead or z.turn ~= turn then return end
		local near = marks(z, 80)[1] or at
		local way = flat(near - p)
		if way.Magnitude > 1 then dir = way.Unit end
		p = ground(z, p + dir * math.min(8, math.max(3, way.Magnitude)))
		local s = p
		tell("Disc", s, 6.5, 0.8, (z.def.glow or z.def.tint))
		task.delay(0.8, function()
			if z.dead then return end
			tell("Roots", s, 6.5, (z.def.glow or z.def.tint))
			sweep(z, s, z.def.hurt * 0.9, disc(6.5), done)
		end)
		task.wait(0.27)
	end
	open(z, 1.8)
end
-- six lanes at once, then six more between them
function sig.Star(z, turn, dir)
	local again = late(z)
	z.busy = os.clock() + 3.9
	local from = z.pos
	for i = 1, 2 do
		local first = turned(dir, i == 1 and 0 or 30)
		tell("Star", from, first, 6, 38, 6.5, i == 1 and 1 or 0.9, (z.def.glow or z.def.tint))
		if not hold(z, turn, i == 1 and 1 or 0.9) then return end
		tell("Spikes", from, first, 6, 38, (z.def.glow or z.def.tint))
		sweep(z, from, z.def.hurt, function(d)
			for n = 0, 5 do if lane(turned(first, n * 60), 38, 6.5)(d) then return true end end
			return false
		end)
	end
	open(z, again and 1.5 or 2)
end
-- lowers its head and runs the whole lane down. Missing leaves it dazed
function sig.Charge(z, turn, dir)
	z.busy = os.clock() + 4
	local from = z.pos
	local to = reachable(z, from + dir * 52, true)
	local long = math.max(12, flat(to - from).Magnitude)
	tell("Lane", from, dir, long + 5, 12, 1.1)
	if not hold(z, turn, 1.1) then return end
	local steps, done, hits = math.ceil(long / 2.7), {}, 0
	for i = 1, steps do
		if not hold(z, turn, 0.05) then return end
		place(z, ground(z, from:Lerp(to, i / steps)))
		if i % 2 == 0 then tell("Dust", z.pos, dir) end
		hits += sweep(z, z.pos, z.def.hurt, disc(8), done)
	end
	tell("Land", z.pos + dir * 5, 9, (z.def.glow or z.def.tint))
	if hits == 0 then z.busy = os.clock() + 2.2 open(z, 2.4) else open(z, 1.2) end
end
-- three blows: next to it, then further out, then further still. Walk inwards behind the wave
function sig.Quake(z, turn)
	z.busy = os.clock() + 4
	local from = z.pos
	for i, wait in { 1.2, 0.8, 0.8 } do
		local r0, r1 = (i - 1) * 12, i * 12
		tell("Donut", from, r0, r1, wait)
		if i < 3 then tell("Donut", from, r1, r1 + 12, wait + 0.8, true) end
		if not hold(z, turn, wait) then return end
		tell("Heave", from, r0, r1, (z.def.glow or z.def.tint))
		sweep(z, from, z.def.hurt, function(d) return d.Magnitude < r1 and d.Magnitude >= r0 end)
	end
	open(z, 2.2)
end
-- lightning hunts everyone in reach. Keep moving
function sig.Static(z, turn, _, at)
	local n = late(z) and 7 or 5
	z.busy = os.clock() + 1 + n * 0.45
	if not hold(z, turn, 0.4) then return end
	for _ = 1, n do
		local spots = marks(z, 80)
		for _, p in #spots > 0 and spots or { at } do
			local s = ground(z, p)
			tell("Disc", s, 6, 0.75, (z.def.glow or z.def.tint))
			task.delay(0.75, function()
				if z.dead then return end
				tell("Bolt", s, 6, (z.def.glow or z.def.tint))
				sweep(z, s, z.def.hurt * 0.65, disc(6))
			end)
		end
		if not hold(z, turn, 0.45) then return end
	end
	open(z, 2)
end
-- the sky falls in three waves of bolts all around
function sig.Storm(z, turn)
	z.busy = os.clock() + 4.4
	local from = z.pos
	for wave = 1, 3 do
		local spots, spin = {}, math.random() * 60
		for ring, count in { 3, 7, 11 } do
			for i = 1, count do
				if math.random() < 0.8 then table.insert(spots, ground(z, from + turned(V(0, 0, 1), spin + i * 360 / count) * (ring * 13 - 2))) end
			end
		end
		tell("Rain", spots, 6, 1.1, (z.def.glow or z.def.tint))
		if not hold(z, turn, 1.1) then return end
		local done = {}
		for _, s in spots do sweep(z, s, z.def.hurt * 0.8, disc(6), done) end
		if wave < 3 and not hold(z, turn, 0.15) then return end
	end
	open(z, 2.2)
end
-- burning rocks are thrown at everyone, and the ground burns where they land
function sig.Meteors(z, turn, dir, at)
	z.busy = os.clock() + 3
	for throw = 1, 2 do
		if not hold(z, turn, throw == 1 and 0.7 or 0.55) then return end
		local spots = marks(z, 80)
		if #spots == 0 then spots[1] = at end
		local a = math.random() * 360
		for i = 1, late(z) and 3 or 2 do table.insert(spots, spots[1] + turned(V(0, 0, 1), a + i * 130) * math.random(11, 17)) end
		for i, p in spots do
			local s = ground(z, p)
			tell("Disc", s, 8, 1.15, (z.def.glow or z.def.tint))
			tell("Meteor", z.pos + V(0, z.def.height * 0.8, 0), s, 1.15, (z.def.glow or z.def.tint))
			task.delay(1.15, function()
				if z.dead then return end
				tell("Land", s, 8, (z.def.glow or z.def.tint))
				sweep(z, s, z.def.hurt * (z.kind == "kiln" and 2.2 or 0.8), disc(8))
				if i > 3 then return end
				tell("Burn", s, 6, 3)
				for _ = 1, 6 do
					task.wait(0.5)
					for _, q in Z.people() do if flat(q.pos - s).Magnitude < 6 and math.abs(q.pos.Y - s.Y) < 8 then hurt(q, 5, s) end end
				end
			end)
		end
	end
	if hold(z, turn, 1) then open(z, 1.8) end
end
-- curls up and blows. Get away from it
function sig.Eruption(z, turn)
	z.busy = os.clock() + 3
	local from = z.pos
	tell("Disc", from, 22, 1.3)
	tell("Gather", from + V(0, z.def.height * 0.5, 0), 1.3, (z.def.glow or z.def.tint))
	if not hold(z, turn, 1.3) then return end
	tell("Erupt", from, 22, (z.def.glow or z.def.tint))
	sweep(z, from, z.def.hurt * 3.4, disc(22))
	open(z, 2.2)
end

-- PROJECTILES. Balls of light fly straight and low at one speed. They can be sidestepped, and walls stop them ------------------
local BALL = 2.4 -- how close is a hit
local function clean(z): number return z.kind == "kiln" and 30 or z.def.hurt end -- Kiln's own number is for each lick of flame
local function shoot(z, from: Vector3, dir: Vector3, speed: number, long: number, n: number)
	local wall = workspace:Raycast(from + V(0, 3.5, 0), dir * long, solid)
	if wall then long = math.max(1, wall.Distance) end
	task.spawn(function()
		local d, began = 0, os.clock()
		while d < long do
			task.wait(0.05)
			local to = math.min(long, (os.clock() - began) * speed)
			for _, q in Z.people() do
				local gap = flat(q.pos - from)
				local along = math.clamp(gap:Dot(dir), d, to) -- the whole stretch flown since the last look
				if (gap - dir * along).Magnitude < BALL and math.abs(q.pos.Y - from.Y - 3) < 5 then
					hurt(q, n, from)
					tell("OrbHit", q.pos, z.def.glow or z.def.tint)
					return
				end
			end
			d = to
		end
	end)
	return long
end
-- a fan of balls, then another through the gaps of the first
function sig.Volley(z, turn, dir)
	local n, waves = late(z) and 9 or 7, late(z) and 3 or 2
	z.busy = os.clock() + 1.2 + waves * 0.7
	tell("Gather", z.pos + V(0, z.def.height * 0.55, 0), 0.8, z.def.glow or z.def.tint)
	if not hold(z, turn, 0.8) then return end
	for w = 1, waves do
		local best, at = 90, nil
		for _, p in marks(z, 90) do local d = flat(p - z.pos).Magnitude if d < best then best, at = d, p end end
		if at and flat(at - z.pos).Magnitude > 0.5 then dir = flat(at - z.pos).Unit end
		z.face = dir
		place(z, z.pos)
		local from, first = z.pos, -(n - 1) * 7 + (w % 2 == 0 and 7 or 0)
		tell("Orbs", from, turned(dir, first), n, 14, 40, 78, z.def.glow or z.def.tint)
		for i = 0, n - 1 do shoot(z, from, turned(dir, first + i * 14), 40, 78, clean(z) * 0.7) end
		if not hold(z, turn, 0.7) then return end
	end
	open(z, 1.8)
end
-- quick shots, one after another, each aimed anew
function sig.Salvo(z, turn, dir)
	local n = late(z) and 7 or 5
	z.busy = os.clock() + 1 + n * 0.32
	tell("Gather", z.pos + V(0, z.def.height * 0.55, 0), 0.7, z.def.glow or z.def.tint)
	if not hold(z, turn, 0.7) then return end
	for _ = 1, n do
		local best, at = 100, nil
		for _, p in marks(z, 100) do local d = flat(p - z.pos).Magnitude if d < best then best, at = d, p end end
		if at and flat(at - z.pos).Magnitude > 0.5 then dir = flat(at - z.pos).Unit end
		z.face = dir
		place(z, z.pos)
		tell("Orbs", z.pos, dir, 1, 0, 62, 96, z.def.glow or z.def.tint)
		shoot(z, z.pos, dir, 62, 96, clean(z) * 0.75)
		if not hold(z, turn, 0.32) then return end
	end
	open(z, 1.8)
end
-- arms of light that turn round the boss. Walk round with them
function sig.Spiral(z, turn, dir)
	local arms, steps = late(z) and 4 or 3, 14
	z.busy = os.clock() + 1.2 + steps * 0.2
	tell("Gather", z.pos + V(0, z.def.height * 0.55, 0), 0.9, z.def.glow or z.def.tint)
	if not hold(z, turn, 0.9) then return end
	local from, way = z.pos, math.random() < 0.5 and 1 or -1
	for s = 0, steps - 1 do
		local first = turned(dir, 40 + s * 13 * way)
		tell("Orbs", from, first, arms, 360 / arms, 34, 62, z.def.glow or z.def.tint)
		for i = 0, arms - 1 do shoot(z, from, turned(first, i * 360 / arms), 34, 62, clean(z) * 0.6) end
		if not hold(z, turn, 0.2) then return end
	end
	open(z, 2)
end

-- Called for every mini boss ten times a second, before it walks. Returns true while an attack keeps it in place
function T.step(z, now: number, people): boolean
	if not z.turn then z.turn, z.busy, z.nextSig, z.guard = 0, 0, now + 2.5, guard end
	if now < z.busy then
		z.root.CFrame = CFrame.lookAlong(z.pos, z.face)
		return true
	end
	-- half beaten, a boss gets angry: faster, attacks more often, and with one attack more
	if not z.rage and late(z) then
		z.rage = true
		z.speed *= C.Rage.speed
		z.turn += 1
		z.busy, z.nextSig = now + 1.5, now + 1.6
		z.root:SetAttribute("Rage", true)
		clip(z, "Roar")
		tell("Rage", z.pos, z.def.height, z.def.name, (z.def.glow or z.def.tint))
		return true
	end
	if now < math.max(z.nextSig, z.busy + (z.rage and 0.6 or 1.2)) then return false end -- always a breath after an attack
	local best, at = 0, nil
	for _, m in z.def.moves do if not m[3] or z.rage then best = math.max(best, m[2]) end end
	local most = best
	for _, q in people do
		local d = flat(q.pos - z.pos).Magnitude
		if d < best and math.abs(q.pos.Y - z.pos.Y) < 14 then best, at = d, q.pos end
	end
	if not at then return false end
	local dir = flat(at - z.pos)
	if dir.Magnitude < 0.5 then return false end
	z.face = dir.Unit
	z.root.CFrame = CFrame.lookAlong(z.pos, z.face)
	-- the attacks take turns, skipping those that would fall short
	local pick = nil
	for i = 1, #z.def.moves do
		local n = ((z.last or 0) + i - 1) % #z.def.moves + 1
		local m = z.def.moves[n]
		if (not m[3] or z.rage) and dir.Magnitude <= m[2] then pick, z.last = m[1], n break end
	end
	if not pick then return false end
	z.nextSig = now + (2 + z.def.cool) * (z.rage and C.Rage.rest or 1) -- counted from the start of the attack, which always plays out
	z.turn += 1
	clip(z, pick)
	z.busy = now + 2
	task.spawn(sig[pick], z, z.turn, z.face, at)
	return true
end
Z.titan = T.step

-- BY DAY ------------------------------------------------------------------------------------------
-- Puts a mini boss somewhere to walk about. gone is called when it is beaten
function T.release(kind: string, at: Vector3, tough: number, gone: (any) -> ())
	local z = Z.make(kind, State:GetAttribute("Day"), at, V(0, 0, 1), tough)
	z.home, z.stage, z.wait = at, "roam", 0
	z.root:SetAttribute("Ruin", true)
	z.roam = function()
		gone(z)
		for _, q in Z.people() do
			if flat(q.pos - z.pos).Magnitude < 220 then
				Data.give(q.plr, "sunstone", 2)
				Data.note(q.plr, "boss", kind)
				Data.toast(q.plr, z.def.name .. " is beaten! You found 2 Sunstones", "good")
			end
		end
		Z.drop(z.pos, "army")
	end
	return z
end
local function walk(z, dt, now, people)
	local near = math.huge
	for _, q in people do near = math.min(near, flat(q.pos - z.pos).Magnitude) end
	if near > 330 then return end
	if near > 240 and z.hp < z.max and (z.huntUntil or 0) < now then -- everyone left, so it heals
		z.hp = z.max
		z.root:SetAttribute("HP", 1)
	end
	Roam.step(z, dt, now, people)
end
local lairs = {}
T.done = {} -- the bosses beaten at home today
function T.clear()
	for _, z in table.clone(Z.alive) do
		if z.def.mini and z.roam or z.def.prop then
			z.dead = true
			z.root:Destroy()
			Z.alive[tostring(z.id)] = nil
		end
	end
	table.clear(lairs)
	table.clear(T.extra)
end
function T.start()
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.1)
			local now = os.clock()
			local dt = math.min(now - last, 0.3)
			last = now
			if State:GetAttribute("Phase") ~= "Day" or State:GetAttribute("Hour") >= C.DuskHour - 0.05 then continue end
			local people = Z.people()
			for i, l in C.Lairs do
				if lairs[i] or T.done[tostring(i)] then continue end
				local here = V(l.x, 0, l.z)
				local near = false
				for _, q in people do near = near or flat(q.pos - here).Magnitude < 210 end
				local at = near and Roam.spot(l, 13)
				if at then
					local mine = {}
					lairs[i] = mine
					mine.z = T.release(l.kind, at, C.LairHP, function() mine.z = nil T.done[tostring(i)] = true end)
					for _, q in people do if flat(q.pos - here).Magnitude < 260 then Net.Push:FireClient(q.plr, "Lair", mine.z.def.name, l.place) end end
				end
			end
			local walking = table.clone(T.extra)
			for _, l in lairs do if l.z then table.insert(walking, l.z) end end
			for _, z in walking do
				if not z.dead then
					local ok, err = pcall(walk, z, dt, now, people)
					if not ok then warn("mini boss error", err) end
				end
			end
		end
	end)
end
return T
