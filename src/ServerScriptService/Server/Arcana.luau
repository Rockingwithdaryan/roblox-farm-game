-- Crate weapons that attack in their own way. The client aims and says when, this decides what gets hurt.
-- act (in Config.Weapons) names the attack: each function here gets the player, the weapon, where the shot came from,
-- where it was aimed, the zombies the client says it struck, x (0 to 1: charge, or how well the beat was kept) and the damage.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Z = require(script.Parent.Zombies)
local Net = RS.Net
local V = Vector3.new

local A = {}
local act = {}
local live = {} -- player -> what they have in the world: orb, hooked, hives
local rng = Random.new()

local function flat(v) return V(v.X, 0, v.Z) end
local function mid(z) return z.pos + V(0, z.def.height * 0.5, 0) end
local function fx(...) Net.Fx:FireAllClients(...) end
local function own(plr) live[plr] = live[plr] or { hives = {} } return live[plr] end
Players.PlayerRemoving:Connect(function(plr) live[plr] = nil end)

-- the living zombies within radius, nearest first
local function near(pos: Vector3, radius: number, skip, most: number?)
	local list = {}
	for _, z in Z.alive do
		local d = flat(z.pos - pos).Magnitude
		if d < radius and not (skip and skip[z]) and math.abs(z.pos.Y - pos.Y) < 26 then table.insert(list, { z, d }) end
	end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	local out = {}
	for i = 1, math.min(most or 99, #list) do out[i] = list[i][1] end
	return out
end
-- the zombies a client named, checked against how far the weapon reaches
local function named(hits, origin: Vector3, reach: number, most: number)
	local out, seen = {}, {}
	for i = 1, math.min(#hits, most) do
		local h = hits[i]
		local z = type(h) == "table" and Z.alive[tostring(h[1])]
		if z and not seen[z] and (z.pos - origin).Magnitude <= reach + z.def.height + 8 then
			seen[z] = true
			table.insert(out, { z = z, head = h[2] == true })
		end
	end
	return out
end
-- the same, plus everyone whose body is within wide studs of the line, so a crowd counts and not only what the crosshair touched
local function along(hits, origin: Vector3, tip: Vector3, reach: number, wide: number, most: number)
	local out, seen = named(hits, origin, reach, most), {}
	for _, h in out do seen[h.z] = true end
	local way = tip - origin
	local look = way.Unit
	for _, z in Z.alive do
		if #out >= most then break end
		local to = mid(z) - origin
		local n = to:Dot(look)
		if not seen[z] and n > 0 and n < math.min(reach, way.Magnitude + 60) and flat(to - look * n).Magnitude < wide then table.insert(out, { z = z, head = false }) end
	end
	return out
end
local function burn(z, amount, time, plr)
	z.burn, z.burnUntil, z.burnBy = math.max(z.burnUntil > os.clock() and z.burn or 0, amount), os.clock() + time, nil
	z.burnFrom = plr
end
local function slow(z, share, time) z.slow, z.slowUntil = z.def.boss and math.max(share, 0.7) or share, os.clock() + time end
local function where(plr): Vector3?
	local char = plr.Character
	return char and char:GetPivot().Position
end
-- the floor under a point
local floorOnly = RaycastParams.new()
local function floor(at: Vector3): Vector3
	local skip = { workspace.Zombies }
	for _, plr in Players:GetPlayers() do if plr.Character then table.insert(skip, plr.Character) end end
	floorOnly.FilterDescendantsInstances = skip
	local r = workspace:Raycast(at + V(0, 1, 0), V(0, -40, 0), floorOnly)
	return r and r.Position or at
end
-- a patch of ground that keeps hurting: every half second for life seconds
local function pool(plr, at, r, life, dps, color, share)
	at = floor(at)
	fx("Pool", at, r, life, color)
	task.spawn(function()
		for _ = 1, life * 2 do
			task.wait(0.5)
			for _, z in near(at, r) do
				Z.damage(z, dps / 2, plr, { dot = true })
				if not z.dead and share then slow(z, share, 0.8) end
			end
		end
	end)
end

-- WHITEOUT: a lance of ice. A full charge goes through everyone and freezes them, and hitting a frozen one shatters it.
function act.charge(plr, d, origin, tip, hits, x, dmg)
	fx("Lance", plr, origin, tip, x)
	for _, h in along(hits, origin, tip, d.range, 1 + 3 * x, 1 + math.floor(x * 9)) do
		local z = h.z
		if (z.iceUntil or 0) > os.clock() then
			z.iceUntil = 0
			fx("Shatter", mid(z), 10)
			Z.splash(z.pos, 10, dmg * 0.5, plr, {})
		end
		Z.damage(z, dmg * (0.25 + 0.75 * x) * (h.head and d.head or 1), plr, { head = h.head, shot = true })
		if not z.dead then
			local time = 0.8 + 2.2 * x
			if z.def.boss then slow(z, 0.6, time)
			else
				slow(z, 0.02, time)
				z.iceUntil, z.next = os.clock() + time, math.max(z.next, os.clock() + time)
				fx("Freeze", z.pos, z.def.height, time)
			end
		end
	end
end

-- BASILISK: lobs venom that bursts into a pool.
function act.glob(plr, d, origin, tip, _, _, dmg)
	local time = math.clamp((tip - origin).Magnitude / 95, 0.12, 1.6)
	fx("Glob", plr, origin, tip, time)
	task.delay(time, function()
		Z.splash(tip, 8, dmg, plr, {})
		pool(plr, tip, 9, 6, dmg * 0.75, d.color, 0.55)
	end)
end

-- RIPSAW: a blade that jumps from zombie to zombie and comes home, back into the gun.
function act.blade(plr, d, origin, tip, hits, _, dmg, gun, push)
	task.spawn(function()
		local at, hit = origin, {}
		local first = named(hits, origin, d.range, 1)[1]
		local function hop(to)
			local time = math.max(0.06, (to - at).Magnitude / 130)
			fx("Hop", "saw", at, to, time)
			task.wait(time)
			at = to
		end
		hop(first and mid(first.z) or tip)
		local z = first and first.z or near(at, 14, hit, 1)[1]
		for i = 1, 7 do
			if not z then break end
			if i > 1 or not first then hop(mid(z)) end
			hit[z] = true
			fx("Sparks", at)
			Z.damage(z, dmg, plr, {shot=true})
			z = near(at, 34, hit, 1)[1]
		end
		local home = where(plr)
		if home and (home - at).Magnitude < 260 then
			hop(home)
			if gun.mag < d.mag then gun.mag += 1 push(plr) end
		end
	end)
end

-- LEVIATHAN: the first shot skewers a line of zombies on a chain, the second reels them all in.
function act.hook(plr, d, origin, tip, hits, _, dmg)
	local mine = own(plr)
	local caught, ids = {}, {}
	for _, h in along(hits, origin, tip, d.range, 4, 5) do
		Z.damage(h.z, dmg * (h.head and d.head or 1), plr, { head = h.head, shot = true })
		if not h.z.dead then
			slow(h.z, 0.12, 3)
			table.insert(caught, h.z)
			table.insert(ids, h.z.id)
		end
	end
	fx("Hook", plr, origin, tip, ids)
	local mark = { zombies = caught, till = os.clock() + 3 }
	mine.hooked = #caught > 0 and mark or nil
end
local function reel(plr, d, dmg)
	local mine = own(plr)
	local h, home = mine.hooked, where(plr)
	mine.hooked = nil
	if not h or h.till < os.clock() or not home then return end
	fx("Reel", plr)
	task.spawn(function()
		for i = 1, 6 do
			for _, z in h.zombies do
				local gap = flat(home - z.pos)
				if gap.Magnitude > 9 then Z.shove(z, gap.Unit * math.min(gap.Magnitude - 7, 13)) end
			end
			task.wait(0.05)
		end
		for _, z in h.zombies do
			if not z.dead then fx("Sparks", mid(z)) Z.damage(z, dmg, plr, {}) slow(z, 0.3, 1.5) end
		end
	end)
end

-- REQUIEM: one note for every zombie that was marked while the pipes filled.
function act.lock(plr, d, origin, tip, hits, _, dmg)
	local list = {}
	for i = 1, math.clamp(#hits, 1, 6) do
		local h = hits[i]
		local z = type(h) == "table" and Z.alive[tostring(h[1])]
		if z and (z.pos - origin).Magnitude > d.range + 12 then z = nil end
		list[i] = z or false
	end
	for i, z in list do
		task.delay((i - 1) * 0.09, function()
			if z and z.dead then z = near(z.pos, 40, nil, 1)[1] end -- its zombie fell first: find another
			local to = z and mid(z) or tip
			local time = 0.35 + (to - origin).Magnitude / 170
			fx("Note", plr, origin, to, time, i)
			task.wait(time)
			local at = z and not z.dead and mid(z) or to
			Z.splash(at, d.splash, dmg, plr, {})
			fx("Boom", at, d.splash, d.color)
		end)
	end
end

-- CINDERMAW: a stream of fire for as long as the trigger is held. The ground it touches keeps burning.
function act.breath(plr, d, origin, tip, _, _, dmg)
	local look = (tip - origin).Unit
	fx("Breath", plr, origin, look)
	for _, z in near(origin, d.range) do
		local to = mid(z) - origin
		if to.Magnitude < 9 or to.Unit:Dot(look) > 0.84 then
			Z.damage(z, dmg, plr, {})
			burn(z, dmg * 3, 4, plr)
		end
	end
	local mine = own(plr)
	if os.clock() > (mine.flame or 0) and (tip - origin).Magnitude < d.range + 4 then
		mine.flame = os.clock() + 0.6
		pool(plr, tip, 6, 4, dmg * 2, d.color)
	end
end

-- EVENTIDE: a slow dark star that drags zombies along. It bursts when the trigger is pulled again.
function act.orb(plr, d, origin, tip, _, _, dmg)
	local mine = own(plr)
	local dir = (tip - origin).Unit
	local far = math.min((tip - origin).Magnitude, d.range)
	local star = { at = origin + dir * 4, burst = false }
	mine.orb = star
	local key = plr.UserId .. ":" .. os.clock()
	fx("Orb", key, star.at, origin + dir * far, far / 34)
	task.spawn(function()
		local gone, began = 4, os.clock()
		while not star.burst and os.clock() - began < 6 do
			local dt = task.wait(0.08)
			gone = math.min(far, gone + 34 * dt)
			star.at = origin + dir * gone
			for _, z in near(star.at, 17, nil, 24) do
				local gap = flat(star.at - z.pos)
				if gap.Magnitude > 2.5 then Z.shove(z, gap.Unit * math.min(2.6, gap.Magnitude - 2)) end
				Z.damage(z, dmg * 0.02, plr, { dot = true })
			end
		end
		if mine.orb == star then mine.orb = nil end
		fx("OrbEnd", key)
		fx("Hole", star.at, d.splash)
		for _ = 1, 4 do
			task.wait(0.1)
			for _, z in near(star.at, d.splash * 1.6, nil, 30) do
				local gap = flat(star.at - z.pos)
				if gap.Magnitude > 2 then Z.shove(z, gap.Unit * math.min(5, gap.Magnitude - 1.5)) end
			end
		end
		Z.splash(star.at, d.splash, dmg, plr, {})
		fx("Nova", star.at, d.splash)
	end)
end

-- SUNFALL: arrows go up, and come down burning all over the marked circle. A longer draw is a wider circle and more arrows.
function act.rain(plr, d, origin, tip, _, x, dmg)
	local r, n = 7 + 13 * x, 5 + math.floor(13 * x)
	fx("Rain", plr, origin, tip, r, 0.7 + n * 0.09)
	task.delay(0.65, function()
		for i = 1, n do
			local a, far = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * r
			local at = tip + V(math.cos(a) * far, 0, math.sin(a) * far)
			-- every other arrow is drawn to a zombie in the circle
			local list = i % 2 == 0 and near(tip, r) or {}
			if #list > 0 then at = V(0, tip.Y, 0) + flat(list[rng:NextInteger(1, #list)].pos) end
			fx("Arrow", at)
			Z.splash(at, 6, dmg, plr, {}, function(z) burn(z, dmg * 0.3, 4, plr) end)
			task.wait(0.09)
		end
	end)
end

-- BLOODMOON: the scythe itself, thrown out and back. (Its swings go through Combat.)
function act.scythe(plr, d, origin, tip, _, _, dmg)
	local out = origin + (tip - origin).Unit * 52
	fx("Hop", "scythe", origin, out, 0.45)
	task.spawn(function()
		for pass = 1, 2 do
			local hit = {}
			local from, to = pass == 1 and origin or out, pass == 1 and out or (where(plr) or origin)
			if pass == 2 then fx("Hop", "scythe", from, to, 0.45) end
			for i = 1, 9 do
				task.wait(0.05)
				local at = from:Lerp(to, i / 9)
				for _, z in near(at, 8, hit) do
					hit[z] = true
					Z.damage(z, dmg * 0.8, plr, {})
					A.feed(plr, d)
				end
			end
		end
	end)
end
-- the scythe gives back a little health for every zombie it cuts
function A.feed(plr, d)
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then hum.Health = math.min(hum.MaxHealth, hum.Health + d.power.feed) end
end

-- ENCORE: a wall of sound. x is the streak of shots fired on the beat.
function act.beat(plr, d, origin, tip, _, x, dmg)
	local look = (tip - origin).Unit
	local reach = d.range * (0.65 + 0.6 * x)
	fx("Pulse", plr, origin, look, reach, x)
	for _, z in near(origin, reach) do
		local to = mid(z) - origin
		if to.Magnitude < 8 or to.Unit:Dot(look) > 0.8 - 0.25 * x then
			Z.damage(z, dmg * (1 + 2.5 * x), plr, {})
			local gap = flat(z.pos - origin)
			if not z.dead and gap.Magnitude > 0.5 then
				Z.shove(z, gap.Unit * (6 + 12 * x))
				slow(z, 0.5, 1 + x)
				if x >= 1 then z.next = math.max(z.next, os.clock() + 1.5) end
			end
		end
	end
end

-- HIVEQUEEN: a hive that sticks where it lands. Its bees hunt on their own.
function act.hive(plr, d, origin, tip, _, _, dmg)
	local mine = own(plr)
	local time = math.clamp((tip - origin).Magnitude / 110, 0.1, 1.4)
	fx("Glob", plr, origin, tip, time, d.color)
	tip = floor(tip)
	task.delay(time, function()
		local hive = { at = tip, till = os.clock() + 10, key = plr.UserId .. ":" .. os.clock() }
		table.insert(mine.hives, hive)
		if #mine.hives > 3 then table.remove(mine.hives, 1).till = 0 end
		fx("Hive", hive.key, tip, 10)
		while os.clock() < hive.till and plr.Parent do
			task.wait(0.22)
			local list = near(tip, 38, nil, 5)
			local z = #list > 0 and list[rng:NextInteger(1, #list)]
			if z then
				fx("Bee", tip + V(0, 2, 0), mid(z))
				Z.damage(z, dmg, plr, {})
				if not z.dead then slow(z, 0.7, 0.6) end
			end
		end
		local i = table.find(mine.hives, hive)
		if i then table.remove(mine.hives, i) end
		fx("HiveEnd", hive.key)
	end)
end

-- STORMBELL: the ground where a leap lands. (Its swings go through Combat.)
function act.hammer(plr, d, origin, _, _, _, dmg)
	local at = V(origin.X, origin.Y - 4, origin.Z)
	local points = { at + V(0, 2, 0) }
	fx("Boom", at + V(0, 1.5, 0), 20, d.color)
	Z.splash(at, 20, dmg * 1.9, plr, {}, function(z)
		local gap = flat(z.pos - at)
		if gap.Magnitude > 0.5 then Z.shove(z, gap.Unit * 9) end
		z.next = math.max(z.next, os.clock() + 1.2)
	end)
	for _, z in near(at, 42, nil, 9) do
		table.insert(points, mid(z))
		Z.damage(z, d.power.storm * dmg / d.damage, plr, {})
	end
	fx("Storm", points)
end

-- The second pull of the trigger, for weapons that have one. It costs no ammo.
function A.again(plr, d, dmg)
	local mine = own(plr)
	if d.act == "orb" and mine.orb then mine.orb.burst = true
	elseif d.act == "hook" then reel(plr, d, dmg) end
end
A.act = act
-- the right click abilities
A.alt = require(script.Parent.Powers)({ near = near, burn = burn, slow = slow, pool = pool, floor = floor, own = own, where = where })
return A
