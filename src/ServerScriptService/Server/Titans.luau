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
	q.hum:TakeDamage(n)
	q.plr:SetAttribute("HitAt", os.clock())
	Net.Fx:FireClient(q.plr, "Hurt", from)
end
-- Everyone and every plant inside a shape. test is given the way from the place the attack started. Returns how many players were hit
local function sweep(z, from: Vector3, n: number, test: (Vector3) -> boolean, done: { [any]: boolean }?): number
	local hits = 0
	for _, q in Z.people() do
		if math.abs(q.pos.Y - from.Y) < 13 and test(flat(q.pos - from)) and not (done and done[q.plr]) then
			if done then done[q.plr] = true end
			hurt(q, n, from)
			hits += 1
		end
	end
	if not z.roam and Z.turrets then
		for _, t in table.clone(Z.turrets.list) do
			if test(flat(t.pos - from)) and not (done and done[t]) then
				if done then done[t] = true end
				Z.turrets.hurt(t, n * 1.3, z)
			end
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
				if i == 0 and not z.roam and Z.turrets then
					for _, t in table.clone(Z.turrets.list) do if flat(t.pos - s).Magnitude < 10 then Z.turrets.hurt(t, z.def.hurt, nil) end end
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
		if i == 1 and not z.roam and Z.turrets then
			local t = Z.turrets.nearest(z.pos, 46)
			if t then
				t.next = math.max(t.next, os.clock() + 4)
				tell("Jam", t.pos, 4)
			end
		end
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

-- Called for every mini boss ten times a second, before it walks. Returns true while an attack keeps it in place
function T.step(z, now: number, people): boolean
	if not z.turn then z.turn, z.busy, z.nextSig, z.guard = 0, 0, now + 2.5, guard end
	if now < z.busy then
		z.root.CFrame = CFrame.lookAlong(z.pos, z.face)
		return true
	end
	if now < z.nextSig then return false end
	local best, at = z.def.near, nil
	for _, q in people do
		local d = flat(q.pos - z.pos).Magnitude
		if d < best and math.abs(q.pos.Y - z.pos.Y) < 14 then best, at = d, q.pos end
	end
	if not at and not z.roam and Z.turrets then
		local t = Z.turrets.nearest(z.pos, z.def.near * 0.7)
		at = t and t.pos
	end
	if not at then return false end
	local dir = flat(at - z.pos)
	if dir.Magnitude < 0.5 then return false end
	z.face = dir.Unit
	z.root.CFrame = CFrame.lookAlong(z.pos, z.face)
	z.nextSig = now + 2 + z.def.cool
	z.turn += 1
	clip(z, z.def.sig)
	z.busy = now + 2
	task.spawn(sig[z.def.sig], z, z.turn, z.face, at)
	return true
end
Z.titan = T.step

-- BY DAY ------------------------------------------------------------------------------------------
-- Puts a mini boss somewhere to walk about. gone is called when it is beaten
function T.release(kind: string, at: Vector3, tough: number, gone: (any) -> ())
	local z = Z.make(kind, State:GetAttribute("Day"), at, V(0, 0, 1), tough)
	z.home, z.stage, z.wait = at, "roam", 0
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
	if near > 300 then return end
	if near > 170 and z.hp < z.max then -- everyone left, so it heals
		z.hp = z.max
		z.root:SetAttribute("HP", 1)
	end
	Roam.step(z, dt, now, people)
end
local lairs = {}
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
				if lairs[i] then continue end
				local here = V(l.x, 0, l.z)
				local near = false
				for _, q in people do near = near or flat(q.pos - here).Magnitude < 210 end
				local at = near and Roam.spot(l, 13)
				if at then
					local mine = {}
					lairs[i] = mine
					mine.z = T.release(l.kind, at, C.LairHP, function() mine.z = nil end)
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
