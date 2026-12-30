-- ServerScriptService.Server.Powers
-- The right click abilities of the crate weapons (alt in Config.Weapons). They use no ammo. Server.Combat checks the cooldown, this does the damage.
-- Each function gets the player, the weapon, where the player's eyes were, the point aimed at and the weapon's damage.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Z = require(script.Parent.Zombies)
local Net = RS.Net
local V = Vector3.new
local rng = Random.new()

return function(tools) -- from Server.Arcana: near, burn, slow, pool, floor, own, where
	local near, burn, slow, pool, floor, own, where = tools.near, tools.burn, tools.slow, tools.pool, tools.floor, tools.own, tools.where
	local alt = {}
	local function flat(v) return V(v.X, 0, v.Z) end
	local function mid(z) return z.pos + V(0, z.def.height * 0.5, 0) end
	local function fx(...) Net.Fx:FireAllClients(...) end
	-- which way the player looks, along the ground
	local function level(origin, tip)
		local l = flat(tip - origin)
		return l.Magnitude > 0.05 and l.Unit or V(0, 0, -1)
	end
	local function standing(plr)
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		return hum ~= nil and hum.Health > 0
	end
	local function hold(z, time) -- it can't move or strike. Bosses are only slowed
		if z.dead then return end
		if z.def.boss then return slow(z, 0.6, time) end
		slow(z, 0.02, time)
		z.next = math.max(z.next, os.clock() + time)
	end

	-- BASILISK, Stone Gaze: everyone in front turns to stone
	function alt.glob(plr, d, origin, tip, dmg)
		local look, seen = level(origin, tip), {}
		for _, z in near(origin, 46, nil, 60) do
			local gap = flat(z.pos - origin)
			if #seen < 16 and (gap.Magnitude < 8 or gap.Unit:Dot(look) > 0.62) then
				Z.damage(z, dmg, plr, {})
				if not z.dead then
					hold(z, 3)
					table.insert(seen, { z.pos, z.def.height, z.def.boss == true, z.id })
				end
			end
		end
		fx("Stone", plr, origin, look, seen, 3)
	end

	-- RIPSAW, Saw Ring: three blades circle the player
	function alt.blade(plr, _, _, _, dmg)
		fx("SawRing", plr, 5)
		task.spawn(function()
			for _ = 1, 20 do
				task.wait(0.25)
				local at = where(plr)
				if not at or not standing(plr) then break end
				local cuts = {}
				for _, z in near(at, 11, nil, 12) do
					Z.damage(z, dmg * 0.32, plr, {})
					if #cuts < 4 then table.insert(cuts, mid(z)) end
				end
				if #cuts > 0 then fx("Cuts", cuts) end
			end
		end)
	end

	-- LEVIATHAN, Tidal Wave: rolls forward and takes everyone along
	function alt.hook(plr, _, origin, tip, dmg)
		local look = level(origin, tip)
		local base = floor(origin)
		local side = V(-look.Z, 0, look.X)
		fx("Tide", plr, base, look, 62, 1.2)
		task.spawn(function()
			local hit = {}
			for i = 1, 12 do
				task.wait(0.1)
				local front = i * 5.2
				for _, z in near(base + look * front, 24, nil, 40) do
					local gap = flat(z.pos - base)
					local far = gap:Dot(look)
					if far > front - 7 and far < front + 4 and math.abs(gap:Dot(side)) < 14 then
						if not hit[z] then
							hit[z] = true
							Z.damage(z, dmg * 0.9, plr, {})
							if not z.dead then slow(z, 0.3, 2) z.next = math.max(z.next, os.clock() + 1.4) end
						end
						Z.shove(z, look * 5)
					end
				end
			end
		end)
	end

	-- REQUIEM, Grand Chord: six notes at once, no marking needed
	function alt.lock(plr, d, origin, tip, dmg)
		local list = near(origin, 75, nil, 6)
		fx("Chord", plr, origin)
		for i = 1, 6 do
			local z = #list > 0 and list[(i - 1) % #list + 1] or nil
			local to = z and mid(z) or tip + V(rng:NextNumber(-9, 9), 0, rng:NextNumber(-9, 9))
			fx("Note", plr, origin, to, 0.6, i)
			task.delay(0.6 + i * 0.03, function()
				local at = z and not z.dead and mid(z) or to
				Z.splash(at, d.splash, dmg, plr, {})
				fx("Boom", at, d.splash, d.color)
			end)
		end
	end

	-- CINDERMAW, Fireball: one big blast, and the ground burns on
	function alt.breath(plr, d, origin, tip, dmg)
		local way = tip - origin
		if way.Magnitude > 110 then tip = origin + way.Unit * 110 end
		local time = math.clamp((tip - origin).Magnitude / 105, 0.12, 1.05)
		fx("Fireball", plr, origin, tip, time)
		task.delay(time, function()
			Z.splash(tip, 15, dmg * 18, plr, {}, function(z) burn(z, dmg * 3, 4, plr) end)
			pool(plr, tip, 10, 5, dmg * 2.5, d.color)
		end)
	end

	-- EVENTIDE, Dark Step: the player's own screen does the blink. What stays behind is a small black hole
	function alt.orb(plr, _, origin, _, dmg)
		local at = floor(origin) + V(0, 4, 0)
		fx("Rift", plr, at, 13, 0.9)
		task.spawn(function()
			for _ = 1, 9 do
				task.wait(0.1)
				for _, z in near(at, 24, nil, 30) do
					local gap = flat(at - z.pos)
					if gap.Magnitude > 2.5 then Z.shove(z, gap.Unit * math.min(3, gap.Magnitude - 2)) end
					slow(z, 0.4, 0.4)
				end
			end
			Z.splash(at, 13, dmg * 0.6, plr, {})
		end)
	end

	-- SUNFALL, Phoenix: a bird of fire goes straight through the horde
	function alt.rain(plr, _, origin, tip, dmg)
		local look = level(origin, tip)
		local side = V(-look.Z, 0, look.X)
		fx("Phoenix", plr, origin, look, 92, 1.1)
		task.spawn(function()
			local hit = {}
			for i = 1, 11 do
				task.wait(0.1)
				local front = i * 8.4
				for _, z in near(origin + look * front, 14, hit, 40) do
					local gap = flat(z.pos - origin)
					if math.abs(gap:Dot(side)) < 8 then
						hit[z] = true
						Z.damage(z, dmg * 2.4, plr, {})
						if not z.dead then burn(z, dmg * 0.5, 4, plr) Z.shove(z, look * 4) end
					end
				end
			end
		end)
	end

	-- ENCORE, Bass Drop: a shockwave all around
	function alt.beat(plr, _, origin, _, dmg)
		local at = floor(origin)
		fx("Bass", plr, at, 30)
		for _, z in near(at, 30) do
			local gap = flat(z.pos - at)
			Z.damage(z, dmg * 3 * (1 - 0.4 * gap.Magnitude / 30), plr, {})
			if not z.dead then
				if gap.Magnitude > 0.5 then Z.shove(z, gap.Unit * 15) end
				hold(z, 2)
			end
		end
	end

	-- HIVEQUEEN, Swarm: every hive bursts and all its bees hunt at once. With no hives out, the swarm comes from the gun
	function alt.hive(plr, d, origin, _, dmg)
		local mine = own(plr)
		local spots = {}
		for _, hive in mine.hives do
			if hive.at and hive.till > os.clock() then
				table.insert(spots, hive.at + V(0, 2, 0))
				hive.till = 0
				Z.splash(hive.at, 12, dmg * 2.5, plr, {})
			end
		end
		local home = #spots == 0
		if home then spots[1] = origin end
		fx("Swarm", plr, spots, home)
		for _, from in spots do
			task.spawn(function()
				for _ = 1, home and 12 or 10 do
					task.wait(0.07)
					local list = near(from, 60, nil, 10)
					local z = #list > 0 and list[rng:NextInteger(1, #list)]
					if not z then break end
					fx("Bee", from, mid(z))
					Z.damage(z, dmg * 1.6, plr, {})
					if not z.dead then slow(z, 0.5, 1.2) end
				end
			end)
		end
	end
	return alt
end
