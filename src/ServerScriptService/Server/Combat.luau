-- Player weapons. Clients aim and report hits; the server checks and applies them.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Flair = require(RS.Shared.Flair)
local Data = require(script.Parent.Data)
local Z = require(script.Parent.Zombies)
local Arcana = require(script.Parent.Arcana)
local State = RS.State
local Net = RS.Net

local W = { ammo = {} }

local function finite(v) return typeof(v) == "Vector3" and v == v and v.Magnitude < 5000 end

function W.setup(plr)
	local p = Data.get(plr)
	local set = {}
	for id in p.weapons do
		local d = C.Weapons[id]
		if d and not d.melee then set[id] = { mag = d.mag, reserve = C.reserve(id) } end
	end
	W.ammo[plr] = { guns = set, held = C.arsenal(p)[2], tokens = 0, last = os.clock() }
	W.push(plr)
end
function W.push(plr) if W.ammo[plr] then Net.Push:FireClient(plr, "Ammo", W.ammo[plr].guns) end end
function W.refill(plr)
	local a = W.ammo[plr]
	if not a then return end
	for id, g in a.guns do g.mag, g.reserve = C.Weapons[id].mag, C.reserve(id) end
	W.push(plr)
end
Z.refill = function() for _, plr in Players:GetPlayers() do W.refill(plr) end end

-- Spare rounds from a zombie or a box, for the gun in hand or else the other one. False if there is no room for them.
function W.scavenge(plr, pos: Vector3?): boolean
	local a, p = W.ammo[plr], Data.get(plr)
	if not a or not p then return false end
	local id = nil
	local list = { a.held }
	for _, q in C.arsenal(p) do table.insert(list, q) end
	for _, q in list do
		if a.guns[q] and a.guns[q].reserve < C.reserve(q) then id = q break end
	end
	if not id then return false end
	local g = a.guns[id]
	local before = g.reserve
	g.reserve = math.min(C.reserve(id), before + C.ammoPickup(id))
	if pos then Net.Push:FireClient(plr, "Gain", "ammo", g.reserve - before, pos) end
	W.push(plr)
	return true
end
Z.spare = W.scavenge

function W.grant(plr, id)
	local p = Data.get(plr)
	if not p.weapons[id] then p.weapons[id] = 0 end
	if C.keptWeapon(id) and p.vault then p.vault.weapons[id] = true Data.soon(plr) end
	local d = C.Weapons[id]
	if W.ammo[plr] and not d.melee then W.ammo[plr].guns[id] = { mag = d.mag, reserve = C.reserve(id) } end
	-- an empty primary slot takes the first gun that comes along. After that it waits in the inventory
	if not d.melee and not C.slotOf(p, id) then
		if not p.kit.one then p.kit.one = id elseif not p.kit.two then p.kit.two = id end
	end
	Data.touch(plr)
	W.push(plr)
end
-- Puts a weapon in a slot of the loadout. Choosing a gun that is in the other slot swaps the two.
function W.slot(plr, slot: string, id: string): boolean
	local p, a = Data.get(plr), W.ammo[plr]
	if not p or not p.weapons[id] or not C.fits(slot, id) then return false end
	local was, from = p.kit[slot], C.slotOf(p, id)
	if from == slot then return true end
	if from then p.kit[from] = was end
	p.kit[slot] = id
	if a and not table.find(C.arsenal(p), a.held) then
		a.held, a.reloading = id, nil
		if W.armed(plr) then W.hold(plr, id) end
	end
	Data.touch(plr)
	return true
end
-- Takes a weapon in hand on the spot, in place of the gun being held (or the second one while the axe is out).
function W.take(plr, id: string): string?
	local p, a = Data.get(plr), W.ammo[plr]
	if not p or not a or C.slotOf(p, id) then return nil end
	local slot = C.Weapons[id].melee and "melee" or C.slotOf(p, a.held)
	if slot == "melee" and not C.Weapons[id].melee or not slot then slot = "two" end
	local was = p.kit[slot]
	W.slot(plr, slot, id)
	return was
end

-- Shows the held weapon to other players. Client.Allies moves their arms.
function W.hold(plr, id)
	local char = plr.Character
	if not char then return end
	local old = char:FindFirstChild("HeldWeapon")
	if old then old:Destroy() end
	if not id then return end
	local hand = char:FindFirstChild("Right Arm")
	if not hand then return end
	local m = RS.Assets["W_" .. id:upper()]:Clone()
	m.Name = "HeldWeapon"
	m:SetAttribute("Weapon", id)
	plr:SetAttribute("ReloadAt", nil)
	local p = Data.get(plr)
	Flair.paint(m, p and p.wear.wrap, true)
	-- new models keep their pivot at the grip
	local grip = m:GetAttribute("KeepPivot")
	if not grip then m.WorldPivot = m:GetBoundingBox() end
	-- a gun points along the forearm (down the hand), a blade or an axe stands straight up out of the fist
	m:PivotTo(hand.CFrame * CFrame.new(0, -0.85, 0) * (C.Weapons[id].melee and CFrame.identity or CFrame.Angles(math.rad(-90), 0, 0)))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.Massless = false, false, false, true
			-- not a WeldConstraint: that measures the gap anew on every screen, where the hand has moved on, and the gun ended up floating beside the player
			local w = Instance.new("Weld")
			w.C0 = hand.CFrame:ToObjectSpace(d.CFrame)
			w.Part0, w.Part1, w.Parent = hand, d, d
		end
	end
	-- the grip moves along with the gun, for the muzzle flash on other screens
	local grip = m:GetPivot()
	local body = m:FindFirstChild("right") or m:FindFirstChildWhichIsA("BasePart", true) -- of a pair, the one in this hand
	if body then
		body.PivotOffset = body.CFrame:ToObjectSpace(grip)
		m.PrimaryPart = body
	end
	m.Parent = char
end

function W.equip(plr, id)
	local p, a = Data.get(plr), W.ammo[plr]
	if not p or not a or not table.find(C.arsenal(p), id) then return false end
	a.held, a.reloading = id, nil
	if W.armed(plr) then W.hold(plr, id) end
	return true
end

-- Weapons are always out during a wave. In the day each player draws or puts theirs away.
local function fight(): boolean return State:GetAttribute("Phase") == "Night" and not State:GetAttribute("Building") end
function W.armed(plr): boolean
	return fight() or (W.ammo[plr] ~= nil and W.ammo[plr].drawn == true)
end
function W.draw(plr, on: boolean): boolean
	local a = W.ammo[plr]
	if not a then return false end
	a.drawn = on
	if not fight() then W.hold(plr, on and a.held or nil) end
	return true
end

function W.reload(plr)
	local p, a = Data.get(plr), W.ammo[plr]
	local d = a and C.Weapons[a.held]
	local g = a and a.guns[a.held]
	if not g or g.mag >= d.mag or g.reserve <= 0 or a.reloading then return false end
	local token = {}
	a.reloading = token
	local long = C.reloadTime(d, g) * (p.perks.quickpick and 0.6 or 1)
	-- so that others can see it
	plr:SetAttribute("ReloadFor", long)
	plr:SetAttribute("ReloadAt", workspace:GetServerTimeNow())
	a.fillAt = os.clock() + long - 0.08
	a.fill = function()
		if a.reloading ~= token then return end
		a.reloading = nil
		local n = math.min(d.mag - g.mag, g.reserve)
		g.mag += n
		g.reserve -= n
		if plr.Parent then W.push(plr) end
	end
	task.delay(long - 0.08, a.fill)
	return true
end

-- What the crate scythe and hammer do on each swing. hit: the zombies struck. mult: the weapon's upgrades and the bonus for sleeping.
local function flat(v) return Vector3.new(v.X, 0, v.Z) end
local function nearest(pos, radius, skip, most)
	local list = {}
	for _, z in Z.alive do
		local d = flat(z.pos - pos).Magnitude
		if d < radius and not skip[z] and math.abs(z.pos.Y - pos.Y) < 24 then table.insert(list, { z, d }) end
	end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	local out = {}
	for i = 1, math.min(most, #list) do out[i] = list[i][1] end
	return out
end
local function unleash(plr, d, from, look, hit, dmg, mult)
	local q = d.power
	if q.feed then for _ in hit do Arcana.feed(plr, d) end end
	if q.arc then
		task.delay(0.42, function()
			if not plr.Parent then return end
			Net.Fx:FireAllClients("Arc", from, look, d.range + 4)
			for _, z in nearest(from + look * 7, d.range, {}, 10) do Z.damage(z, dmg * q.arc, plr, {}) end
		end)
	elseif q.storm then
		local at = from + flat(look) * 6
		local points = { at }
		for _, z in nearest(at, 30, {}, 7) do
			table.insert(points, z.pos + Vector3.new(0, z.def.height * 0.6, 0))
			Z.damage(z, q.storm * mult, plr, {})
		end
		Net.Fx:FireAllClients("Storm", points)
	end
end
-- The last blow of a combo is stronger (finish in Config.Weapons). The player's screen says when it is due, and the blows counted here have to agree.
local function finishing(a, d, x, now: number): boolean
	local c = a.chain
	if not c or c.id ~= a.held or now - c.at > 2.2 then
		c = { id = a.held, n = 0 }
		a.chain = c
	end
	c.n, c.at = c.n + 1, now
	if x ~= 1 or c.n < d.finish.after then return false end
	c.n = 0
	return true
end
-- Knocked back, and a moment without striking. Giants and every boss stand firm.
local function knock(z, by: Vector3)
	if z.dead or z.def.treeOnly or z.def.boss or z.def.prop then return end
	Z.shove(z, by)
	z.next = math.max(z.next, os.clock() + 0.35)
end
-- what the town and crate blades do on top of their cut
local function follow(plr, d, at: Vector3, way: Vector3, hit, dmg: number, last: boolean)
	if d.shove then for z in hit do knock(z, way * d.shove) end end
	if not last then return end
	local q = d.finish
	if q.bleed then
		for i = 1, 3 do
			task.delay(i * 0.5, function()
				if plr.Parent then for z in hit do Z.damage(z, dmg * q.bleed / 3, plr, { dot = true }) end end
			end)
		end
	end
	if q.blast then
		at += way * q.reach
		for _, other in Players:GetPlayers() do if other ~= plr then Net.Fx:FireClient(other, "Backfire", at, q.radius) end end
		Z.splash(at, q.radius, dmg * q.blast, plr, {}, function(z)
			local out = flat(z.pos - at)
			knock(z, (out.Magnitude > 0.1 and out.Unit or way) * 3)
		end)
	end
end
function W.start()
	-- how far up or down each player looks, for the arms others see
	Net.Aim.OnServerEvent:Connect(function(plr, n)
		if type(n) == "number" and n == n then plr:SetAttribute("Aim", math.clamp(math.round(n), -80, 80)) end
	end)
	Net.Shot.OnServerEvent:Connect(function(plr, origin, tip, hits, x, alt)
		local p, a = Data.get(plr), W.ammo[plr]
		local char = plr.Character
		if not p or not a or not char or not W.armed(plr) then return end
		if not finite(origin) or not finite(tip) or type(hits) ~= "table" then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 or (char:GetPivot().Position - origin).Magnitude > 18 then return end
		local d = C.Weapons[a.held]
		x = type(x) == "number" and x == x and math.clamp(x, -1, 1) or nil
		local mult = C.WeaponUpgradeScale[p.weapons[a.held] or 0] * (plr:GetAttribute("Rested") or 1)
		if alt == true then -- the right click ability of a crate weapon. Each weapon cools down by itself, also while another is in hand
			local power = d.alt and Arcana.alt[d.act]
			local way = tip - origin
			if not power or way.Magnitude < 1 then return end
			a.alts = a.alts or {}
			if os.clock() < (a.alts[a.held] or 0) then return end
			a.alts[a.held] = os.clock() + d.alt.cool - 0.4
			if way.Magnitude > 110 then tip = origin + way.Unit * 110 end
			return power(plr, d, origin, tip, d.damage * mult)
		end
		if d.act and x and (d.melee or x < 0) then
			-- a second pull of the trigger, or the special attack of a scythe or hammer
			if not d.melee then return Arcana.again(plr, d, d.damage * mult) end
			if (tip - origin).Magnitude < 1 or os.clock() < (a.special or 0) then return end
			a.special = os.clock() + d.cool - 0.3
			return Arcana.act[d.act](plr, d, origin, tip, {}, 1, d.damage * mult)
		end
		-- fire-rate budget: allows small network bunching, never sustained speed-ups
		local now = os.clock()
		a.pace = a.pace or {}
		local pace = a.pace[a.held] or { 1, now } -- every weapon has its own, so switching never makes one faster
		a.pace[a.held] = pace
		pace[1] = math.min(3, pace[1] + (now - pace[2]) / d.rate)
		pace[2] = now
		if pace[1] < 0.8 then return end
		pace[1] -= 1
		local g = a.guns[a.held]
		if not d.melee then
			-- the player's screen can be a little ahead: the first shot after a reload is not refused for that
			if a.reloading and os.clock() > a.fillAt - 0.35 then a.fill() end
			if not g or g.mag <= 0 or a.reloading then return W.push(plr) end
			g.mag -= d.act == "lock" and math.clamp(#hits, 1, math.min(6, g.mag)) or 1
		end
		if d.act and not d.melee then
			local far = tip - origin
			if far.Magnitude < 1 then return end
			if far.Magnitude > d.range then tip = origin + far.Unit * d.range end
			x = math.max(0, x or 0)
			-- a charge can't be fuller than the time since the last shot allows, and a streak grows one step at a time
			if d.charge then x = math.min(x, (now - (a.shotAt or 0)) / d.charge * 1.25) end
			if d.beat then x = math.min(x, (a.streak or 0) + 0.25) a.streak = x end
			a.shotAt = now
			return Arcana.act[d.act](plr, d, origin, tip, hits, x, d.damage * mult, g, W.push)
		end
		for _, other in Players:GetPlayers() do
			if other ~= plr then Net.Fx:FireClient(other, "Shot", plr, a.held, tip) end
		end
		local dmg = d.damage * mult
		local last = d.finish ~= nil and finishing(a, d, x, now)
		if d.splash then
			if (tip - origin).Magnitude <= d.range + 10 then
				Z.splash(tip, d.splash, dmg, plr, { shot = true })
				Net.Fx:FireAllClients("Boom", tip, d.splash, d.color)
			end
			return
		end
		local max = d.melee and (d.cleave or 3) or (d.pellets or 1) * (d.pierce or 1)
		local struck = {}
		local axis = tip - origin
		if axis.Magnitude < 0.01 then return end
		local forward = axis.Unit
		for i = 1, math.min(#hits, max) do
			local h = hits[i]
			if type(h) == "table" then
				local z = Z.alive[tostring(h[1])]
				if z and (z.pos - origin).Magnitude <= d.range + z.def.height + 8 then
					-- A penetrating round may hit distinct bodies, never the same body twice.
					if struck[z] and not d.pellets then continue end
					local delta = z.pos + Vector3.yAxis * (z.def.height * 0.5) - origin
					local along = delta:Dot(forward)
					if d.melee then
						if delta.Magnitude > 4 and along < 0 then continue end
					else
						local spread = d.pellets and math.tan(math.rad(d.spread * 1.5)) or 0
						local tolerance = z.def.height * 0.6 + 2 + math.min(5,z.speed*0.18)
						if along < -2 or (delta - forward * along).Magnitude > tolerance + spread * math.max(0,along) then continue end
					end
					local head = h[2] == true and d.head
					struck[z] = true
					Z.damage(z, dmg * (head or last and d.finish.damage or 1), plr, { head = head, shot = not d.melee })
				end
			end
		end
		if d.shove or last then
			local way = flat(forward)
			follow(plr, d, char:GetPivot().Position, way.Magnitude > 0.05 and way.Unit or char:GetPivot().LookVector, struck, dmg, last)
		end
		if d.power then
			local look = tip - origin
			unleash(plr, d, char:GetPivot().Position - Vector3.new(0, 2, 0), look.Magnitude > 0.1 and look.Unit or char:GetPivot().LookVector, struck, dmg, mult)
		end
	end)
end

return W
