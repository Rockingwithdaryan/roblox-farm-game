-- Plant turrets: placing, upgrading, targeting and firing.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Farm = require(script.Parent.Farm)
local Z = require(script.Parent.Zombies)
local Look = require(RS.Shared.TurretLook)
local State = RS.State
local Net = RS.Net

local T = { list = {} }
local Ledger = require(script.Parent.Ledger)
local folder = Instance.new("Folder")
folder.Name = "Turrets"
folder.Parent = workspace

function T.cap() return C.Tree.turretCap + (State:GetAttribute("TreeLevel") - 1) * C.Tree.capPerLevel end

local LOCKED = "Turrets are locked while a wave is on"
local function show(t)
	t.model:SetAttribute("Level", t.level)
	local open = C.canBuild() -- locked while a wave is on
	t.up.ObjectText = t.def.name .. C.TurretRank[t.level]
	t.fix.ObjectText = t.up.ObjectText
	if t.level < C.TurretMaxLevel then
		local need, coins = C.turretUpgrade(t.def, t.level)
		t.up.ActionText = "Upgrade: " .. need .. " " .. C.Crops[t.def.crop].name .. " + " .. coins .. "c"
	end
	t.up.Enabled = open and t.level < C.TurretMaxLevel
	t.fix.ActionText, t.fix.Enabled = "Remove (half back)", open
end
function T.refresh() State:SetAttribute("Turrets", #T.list) State:SetAttribute("TurretCap", T.cap()) for _, t in T.list do show(t) end end

local function remove(t)
	local i = table.find(T.list, t)
	if i then table.remove(T.list, i) end
	t.gone = true
	t.model:Destroy()
	State:SetAttribute("Turrets", #T.list)
end

function T.add(id: string, pos: Vector3, yaw: number, level: number, owner: number?)
	local def = C.turret(id)
	if not def then return warn("Unknown turret", id) end
	local crop = def.crop
	local m, size = Look.make(id)
	Farm.anchor(m, true)
	for _, n in { "TierRing", "PowerRing" } do if m:FindFirstChild(n) then m[n].CanCollide = false end end
	m:PivotTo(CFrame.new(pos.X, C.Ground + size.Y / 2, pos.Z) * CFrame.Angles(0, yaw, 0))
	m.Name = id
	m:SetAttribute("Id", id)
	Look.gear(m, id, level)
	local t = { id = id, def = def, pos = Vector3.new(pos.X, C.Ground, pos.Z), yaw = yaw, level = level, model = m, next = 0, cool = {}, height = size.Y, owner = owner }
	local base = m:FindFirstChild("base") and m.base:FindFirstChildWhichIsA("BasePart", true) or m:FindFirstChildWhichIsA("BasePart", true)
	local acts = {}
	t.acts = acts
	local function prompt(key, pad, hold, offset)
		local p = Instance.new("ProximityPrompt")
		p.ObjectText, p.KeyboardKeyCode, p.GamepadKeyCode = def.name, key, pad
		p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = hold, 8, false
		p.Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally
		p.UIOffset = Vector2.new(0, offset)
		p.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
		p.Parent = base
		return p
	end
	t.up = prompt(Enum.KeyCode.E, Enum.KeyCode.ButtonX, 0.3, 0)
	t.fix = prompt(Enum.KeyCode.F, Enum.KeyCode.ButtonY, 0.5, -75)
	function acts.up(plr)
		if t.gone or t.level >= C.TurretMaxLevel or not Data.get(plr) then return end
		if not C.canBuild() then return Data.toast(plr, LOCKED, "bad") end
		local need, coins = C.turretUpgrade(def, t.level)
		local p = Data.get(plr)
		if not p then return end
		if Data.count(plr, crop) < need or p.coins < coins then
			return Data.toast(plr, "Needs " .. need .. " " .. C.Crops[crop].name .. " and " .. coins .. " coins", "bad")
		end
		Data.take(plr, crop, need)
		Data.spend(plr, coins, "turret upgrades")
		t.level += 1
		Look.gear(t.model, id, t.level)
		show(t)
		Data.toast(plr, def.name .. " is now" .. C.TurretRank[t.level], "good")
		Data.note(plr, "turretup", id)
		Net.Fx:FireAllClients("LevelUp", t.pos)
		return true
	end
	function acts.pack(plr, sure)
		if t.gone or not Data.get(plr) then return end
		if C.canBuild() then
			-- it can't be undone, so ask first
			if not sure then
				Net.Push:FireClient(plr, "AskPack", t.model, def.name .. C.TurretRank[t.level], C.refundText(id, t.level))
				return false
			end
			remove(t)
			local by = plr
			plr = Farm.keeper(t.owner, plr) -- what it cost goes back to whoever planted it
			if by ~= plr then Data.toast(by, plr.DisplayName .. " planted it, so they got half its cost back") end
			local crops, coins = C.turretRefund(id, t.level)
			for c, n in crops do if n > 0 then Data.give(plr, c, n) end end
			Data.coins(plr, coins, "turrets removed")
			Data.toast(plr, "Removed. You got back " .. C.refundText(id, t.level), "good")
		end
		return true
	end
	t.up.Triggered:Connect(function(plr) acts.up(plr) end)
	t.fix.Triggered:Connect(function(plr) acts.pack(plr) end)
	m.Parent = folder
	t.by = { turret = t } -- goes with its damage, so the morning report knows which turret did it
	t.work = { dealt = 0, kills = 0, held = 0, healed = 0 } -- tonight
	table.insert(T.list, t)
	show(t)
	State:SetAttribute("Turrets", #T.list)
	return t
end

function T.place(plr, id, pos: Vector3, yaw: number)
	local def = C.turret(id)
	local p = Data.get(plr)
	if not def or not p then return false end
	if not C.canBuild() then return false, LOCKED end
	if #T.list >= T.cap() then return false, "Turret limit reached. Elder Sorrel in Mossbrook can raise it" end
	local ok, why = C.canPlace(pos)
	if not ok then return false, why end
	for _, t in T.list do
		if (Vector3.new(pos.X, C.Ground, pos.Z) - t.pos).Magnitude < C.TurretSpacing then return false, "Too close to another turret" end
	end
	if def.mix then
		if not Data.take(plr, id, 1) then return false, "You don't have one" end
		T.add(id, pos, yaw, 1, plr.UserId)
		Net.Fx:FireAllClients("Planted", Vector3.new(pos.X, C.Ground, pos.Z), id)
		Ledger.did(plr, "turret", id)
		Data.note(plr, "turret", id)
		return true, def.name .. " planted"
	end
	if Data.count(plr, id) < def.need then return false, "Needs " .. def.need .. " " .. C.Crops[id].name end
	if not Data.spend(plr, def.coins, "turrets") then return false, "Needs " .. def.coins .. " coins" end
	Data.take(plr, id, def.need)
	Ledger.did(plr, "turret", id)
	T.add(id, pos, yaw, 1, plr.UserId)
	Net.Fx:FireAllClients("Planted", Vector3.new(pos.X, C.Ground, pos.Z), id)
	Data.note(plr, "turret", id)
	return true, def.name .. " planted"
end

-- Build mode: what can be done to a turret that stands already. what: up or pack
function T.manage(plr, model, what: string, sure: boolean?)
	local t = nil
	for _, o in T.list do if o.model == model then t = o end end
	if not t then return false end
	if not C.canBuild() then return false, LOCKED end
	if what == "up" then return t.acts.up(plr) == true end
	if what == "pack" then return t.acts.pack(plr, sure == true) == true end
	return false
end

-- WHAT EACH TURRET DID TONIGHT, for the morning report: damage, kills, seconds it held zombies back, healing
function T.fresh() for _, t in T.list do t.work = { dealt = 0, kills = 0, held = 0, healed = 0 } end end
function T.report()
	local best, sum = nil, { dealt = 0, kills = 0, held = 0, healed = 0 }
	for _, t in T.list do
		for k, n in t.work do sum[k] += n end
		if t.work.dealt > 0 and (not best or t.work.dealt > best.work.dealt) then best = t end
	end
	return sum, best
end
local function slowed(t, z) z.slowBy, z.slowMark = t, z.slowUntil end

-- WHAT TURRETS DO ----------------------------------------------------------
-- The gun decides the attack (def.mode, in guns below). The body gives a bonus (C.Pass), at half strength on a plain turret.
-- An Essence adds one effect (C.Powers). Every gun damages through strike, so bodies and Essences work with all of them.
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function pass(t, body: string): number? return t.def.base == body and t.def.pass or nil end
local function has(t, essence: string): boolean return t.def.powers ~= nil and t.def.powers[essence] ~= nil end
local function big(z): boolean return z.def.boss or z.def.treeOnly or z.hard or false end
-- true once every so many seconds, for one turret and one effect
local function ready(t, key: string): boolean
	local now = os.clock()
	if now < (t.cool[key] or 0) then return false end
	t.cool[key] = now + C.Powers[key].every
	return true
end
-- slows never add up: the strongest one counts, and a weaker one can't end it early
local function slow(t, z, share: number, time: number)
	local now = os.clock()
	if z.slowUntil > now and z.slow < share then return end
	z.slow, z.slowUntil = share, math.max(z.slowUntil, now + time)
	slowed(t, z)
end
local function power(t): number return C.TurretLevelScale[t.level] * (1 + C.shed("plating")) end
-- what an Essence works with: about what the gun deals in a second, so slow and fast guns get the same out of it
local function worth(t): number return math.max(t.def.damage / t.def.rate, 16 * t.def.stat) * power(t) end
local function around(at: Vector3, reach: number, but)
	local list = {}
	for _, z in Z.alive do
		local d = flat(z.pos - at).Magnitude
		if z ~= but and not z.dead and d < reach then table.insert(list, { z, d }) end
	end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	return list
end
-- the toughest zombie in range, for the cannon and two of the Essences
local function strongest(t)
	local best, found = -1, nil
	for _, z in Z.alive do
		local n = z.max + z.hp * 0.01
		if n > best and flat(z.pos - t.pos).Magnitude < t.def.range then best, found = n, z end
	end
	return found
end
local function glimpse(...) Net.Fx:FireAllClients("Essence", ...) end

-- Damages one zombie and adds what the body and the Essence do. side: a second hit of the same attack, which sets nothing off
local function strike(t, z, dmg: number, side: boolean?)
	if z.dead then return end
	local n = pass(t, "cabbage")
	if big(z) then dmg *= (t.def.big or 1) * (1 + C.Pass.big * (n or 0)) end
	n = pass(t, "lettuce")
	if n then slow(t, z, 1 - C.Pass.slow * n, C.Pass.slowTime) end
	Z.damage(z, dmg, nil, t.by)
	if z.dead then
		if has(t, "chili") and ready(t, "chili") then
			local P = C.Powers.chili
			glimpse("chili", z.pos, P.reach)
			for _, q in around(z.pos, P.reach, z) do
				local o = q[1]
				Z.damage(o, z.max * P.share, nil, t.by)
				if not o.dead and (o.burnUntil < os.clock() or o.burn < worth(t) * 0.2) then o.burn, o.burnUntil, o.burnBy = worth(t) * 0.2, os.clock() + P.time, t end
			end
		end
	elseif has(t, "tomato") and (z.venomNext or 0) < os.clock() then
		-- a slow gun gives a bigger dose
		local P = C.Powers.tomato
		z.venomNext = os.clock() + P.every
		z.venomN = math.min(P.most, ((z.venomUntil or 0) > os.clock() and z.venomN or 0) + math.clamp(t.def.rate * 1.6, 1, 6))
		z.venom, z.venomUntil, z.venomBy = worth(t) * P.share * z.venomN, os.clock() + P.time, t
	end
	if side then return end
	if has(t, "carrot") and ready(t, "carrot") then
		local P = C.Powers.carrot
		local q = around(z.pos, P.reach, z)[1]
		if q then
			glimpse("carrot", z.pos + Vector3.yAxis * z.def.height * 0.5, q[1].pos + Vector3.yAxis * q[1].def.height * 0.5)
			strike(t, q[1], worth(t) * math.max(1, t.def.rate) * P.share, true)
		end
	end
	if has(t, "cabbage") and ready(t, "cabbage") then
		local P = C.Powers.cabbage
		glimpse("cabbage", z.pos, P.reach)
		for _, q in around(z.pos, P.reach) do strike(t, q[1], worth(t) * math.max(P.every, t.def.rate) * P.share, true) end
	end
	if has(t, "lettuce") and ready(t, "lettuce") then
		local P = C.Powers.lettuce
		glimpse("lettuce", z.pos, P.reach)
		for _, q in around(z.pos, P.reach) do
			local o = q[1]
			if not big(o) then o.rootUntil, o.iceUntil = os.clock() + P.time, os.clock() + P.time else slow(t, o, 0.7, P.time) end
		end
	end
end
local function burst(t, at: Vector3, radius: number, dmg: number)
	for i, q in around(at, radius) do strike(t, q[1], dmg * (1 - 0.4 * q[2] / radius), i > 1) end
end
-- every zombie in a line from the turret, nearest first
local function line(t, dir: Vector3, reach: number, width: number)
	local list = {}
	for _, z in Z.alive do
		local to = flat(z.pos - t.pos)
		local along = to:Dot(dir)
		if along > 0 and along < reach and (to - dir * along).Magnitude < width then table.insert(list, { z, along }) end
	end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	return list
end
local function toward(t, at: Vector3): Vector3
	local v = flat(at - t.pos)
	return v.Magnitude > 0.1 and v.Unit or Vector3.zAxis
end

local mines = Instance.new("Folder")
mines.Name = "Mines"
mines.Parent = workspace
local laid = {}
local function mine(t, target, dmg: number)
	-- a little ahead of where the zombie walks
	local at = flat(target.pos) + flat(target.face) * target.speed * 1.3
	if flat(at - t.pos).Magnitude > t.def.range then at = flat(target.pos) end
	local a = math.random() * math.pi * 2
	at += Vector3.new(math.cos(a), 0, math.sin(a)) * math.random() * 4
	if at.Magnitude < C.PlanterRadius + 3 then at = at.Unit * (C.PlanterRadius + 3) end
	at = Vector3.new(at.X, C.Ground, at.Z)
	local m = { by = t, at = at, dmg = dmg, from = os.clock() + 1.1, till = os.clock() + 40 }
	table.insert(laid, m)
	Net.Fx:FireAllClients("Turret", t.model, t.id, at)
	task.delay(0.85, function()
		if m.gone then return end
		m.model = Look.mine()
		m.model:PivotTo(CFrame.new(at + Vector3.yAxis * 1.1) * CFrame.Angles(0, a, 0))
		m.model.Parent = mines
	end)
end
local function watchMines(now: number)
	for i = #laid, 1, -1 do
		local m = laid[i]
		local hit = false
		if now > m.from then for _, z in Z.alive do if flat(z.pos - m.at).Magnitude < (z.def.boss and 7 or z.def.treeOnly and 6 or 4.5) then hit = true break end end end
		if hit or now > m.till or m.by.gone then
			table.remove(laid, i)
			m.gone = true
			if m.model then m.model:Destroy() end
			if hit then
				Net.Fx:FireAllClients("Boom", m.at + Vector3.yAxis * 2, m.by.def.splash, C.Crops.pumpkin.color)
				burst(m.by, m.at, m.by.def.splash, m.dmg)
			end
		end
	end
end

-- THE EIGHT GUNS. dmg has the level, the workshop and the body in it already
local guns = {}
function guns.pierce(t, target, dmg, dist)
	local dir = toward(t, target.pos)
	for i, q in line(t, dir, t.def.range + 4, t.def.width) do
		if i > t.def.pierce then break end
		task.delay(q[2] / 170, strike, t, q[1], dmg, i > 1)
	end
end
function guns.gust(t, target, dmg)
	local dir = toward(t, target.pos)
	local now = os.clock()
	local first = true
	for _, z in table.clone(Z.alive) do
		local to = flat(z.pos - t.pos)
		if to.Magnitude < t.def.range + 2 and to:Dot(dir) > to.Magnitude * 0.8 then
			strike(t, z, dmg, not first)
			first = false
			-- one push every few seconds for each zombie, whoever blows, or a few of these would hold a crowd forever
			if not z.dead and now > (z.gustAt or 0) then
				z.gustAt = now + 2.6
				t.work.held += 0.8
				local by = (to.Magnitude > 0.1 and to.Unit or dir) * t.def.push * (z.def.boss and 0.8 or 1) / 5
				if z.def.treeOnly then slow(t, z, 0.8, 0.6) end -- giants only stumble
				for i = 0, 4 do task.delay(i * 0.06, function() Z.shove(z, by) end) end
			end
		end
	end
end
function guns.cannon(t, target, dmg, dist) task.delay(C.lob(dist), strike, t, target, dmg) end
function guns.acid(t, target, dmg)
	local at = Vector3.new(target.pos.X, target.pos.Y, target.pos.Z)
	task.delay(0.65, function()
		if t.gone then return end
		local def = t.def
		Net.Fx:FireAllClients("Acid", at, def.splash, def.linger)
		for i = 0, def.linger * 2 - 1 do
			for j, q in around(at, def.splash) do
				local z = q[1]
				-- pools on the same spot don't add up
				if (z.acidNext or 0) < os.clock() then
					z.acidNext, z.acidUntil = os.clock() + 0.45, os.clock() + 0.7
					slow(t, z, z.def.boss and 0.85 or def.slow, 0.7)
					strike(t, z, dmg, j > 1)
				end
			end
			task.wait(0.5)
		end
	end)
end
function guns.stream(t, target, dmg, dist) task.delay(dist / 200, strike, t, target, dmg) end
function guns.flame(t, target, dmg)
	local dir = toward(t, target.pos)
	local hot = t.def.dot * power(t)
	local first = true
	for _, z in table.clone(Z.alive) do
		local to = flat(z.pos - t.pos)
		if to.Magnitude < t.def.range + 2 and to:Dot(dir) > to.Magnitude * 0.86 then
			strike(t, z, dmg, not first)
			first = false
			if not z.dead and (z.burnUntil < os.clock() or z.burn <= hot) then z.burn, z.burnUntil, z.burnBy = hot, os.clock() + 3, t end
		end
	end
end
function guns.ray(t, target, dmg)
	Net.Fx:FireAllClients("Charge", t.model, t.id, target.pos + Vector3.yAxis * target.def.height * 0.5, t.def.charge)
	task.delay(t.def.charge, function()
		if t.gone then return end
		-- it follows its target until it lets go
		local at = target.pos
		Net.Fx:FireAllClients("Turret", t.model, t.id, at + Vector3.new(0, target.def.height * 0.5, 0))
		for i, q in line(t, toward(t, at), t.def.range + 6, t.def.width) do strike(t, q[1], dmg, i > 1) end
	end)
end
function guns.mine(t, target, dmg) mine(t, target, dmg) end

local function wildAttack(t,target,dmg)
	local name,now=t.def.wild,os.clock()
	local points,roots={},{}
	local aim=target.pos
	local function hit(z,n)
		table.insert(points,z.pos+Vector3.yAxis*z.def.height*0.5)
		Z.damage(z,n,nil, t.by)
	end
	local function ordinary(z) return not z.def.treeOnly and not z.def.boss end
	local function control(z)
		if not ordinary(z) or now < (z.controlReady or 0) then return false end
		z.controlReady=now+4
		return true
	end
	if name=="Brassbloom" then
		table.insert(points,aim+Vector3.yAxis*target.def.height*0.5)
		task.delay((aim-t.pos).Magnitude/160,function() if not target.dead then Z.damage(target,dmg,nil, t.by) end end)
	elseif name=="Haymaker" then
		t.right=not t.right
		local v=aim-t.pos
		if not t.right and v.Magnitude>0.1 and control(target) then Z.shove(target,v.Unit*5) end
		hit(target,dmg)
	elseif name=="Snapjaw" then
		local swallow=target.kind=="shambler" and target.hp<=target.max*0.45
		if swallow then
			t.next=now+4
			target.root:SetAttribute("SwallowedAt",t.pos+Vector3.yAxis*3)
			t.model:SetAttribute("DigestUntil",workspace:GetServerTimeNow()+4)
		end
		hit(target,swallow and target.hp or dmg)
	elseif name=="Tempest" then
		local seen={}
		local z=target
		for i=1,3+t.level do
			if not z then break end
			seen[z]=true
			local last=z.pos
			hit(z,dmg*0.83^(i-1))
			z=nil
			local best=17
			for _,o in Z.alive do
				local distance=(o.pos-last).Magnitude
				if distance<best and not seen[o] then best,z=distance,o end
			end
		end
	else
		local v=aim-t.pos
		local dir=v.Magnitude>0.01 and v.Unit or Vector3.zAxis
		for _,z in table.clone(Z.alive) do
			local dist=(z.pos-aim).Magnitude
			local delta=z.pos-t.pos
			if name=="Pyrodrake" then
				if delta.Magnitude<=t.def.range+1 and delta:Dot(dir)>=delta.Magnitude*0.88 then
					if z.burnUntil<now or z.burn<=dmg then z.burn,z.burnUntil,z.burnBy=dmg,now+2,t end
					Z.damage(z,dmg,nil, t.by)
				end
			elseif dist<=10+t.level then
				if name=="Briarlock" and control(z) then
					z.rootUntil=now+1.4
					table.insert(roots,z.pos)
				elseif name=="Rimebell" then
					if dist<6 and control(z) then z.rootUntil=now+0.7 end
					z.slow,z.slowUntil=0.48,now+2.1 slowed(t,z)
				elseif name=="Eclipse" and dist>0.2 and control(z) then
					local pull=(aim-z.pos).Unit*math.min(7,dist*0.78)/5
					for j=1,5 do task.delay(j*0.08,function() Z.shove(z,pull) end) end
				end
				hit(z,dmg)
			end
		end
	end
	Net.Fx:FireAllClients("Wild",t.model,t.id,aim,points,roots,t.right)
end

local function fire(t, target, dist)
	local def, P, now = t.def, C.Pass, os.clock()
	local dmg = def.damage * power(t)
	if def.wild then return wildAttack(t, target, dmg) end
	local n = pass(t, "tomato")
	if n and math.random() < P.double * n then dmg *= 2 end
	n = pass(t, "chili")
	if n then
		-- hotter with every second of firing, and cold again after a rest
		local gap = now - (t.fired or 0)
		if gap < def.rate + 0.8 then t.heat = math.min(P.heat, (t.heat or 0) + P.heatEach * gap) else t.heat = math.max(0, (t.heat or 0) - gap * 0.08) end
		dmg *= 1 + t.heat * n
	end
	n = pass(t, "pumpkin")
	if n then dmg *= 1 + math.min(P.crowd, #around(t.pos, def.range) * P.crowdEach) * n end
	t.fired = now
	if def.mode ~= "ray" and def.mode ~= "mine" then
		local at = target.pos + Vector3.new(0, target.def.height * 0.55, 0)
		-- a thrown cabbage comes down where the zombie will be
		if def.mode == "cannon" and target.stage == "walk" and not target.def.boss then at += flat(target.face) * target.speed * target.slow * C.lob(dist) end
		Net.Fx:FireAllClients("Turret", t.model, t.id, at)
	end
	guns[def.mode](t, target, dmg, dist)
end
-- how much faster a turret fires: a sunflower body close by (the best one counts) and Quicksilk's bursts
local function haste(t, now: number): number
	local best = 0
	for _, o in T.list do
		local n = o ~= t and pass(o, "sunflower")
		if n and n > best and (o.pos - t.pos).Magnitude < C.Pass.auraReach then best = n end
	end
	return (1 + C.Pass.aura * best) * (now < (t.frenzy or 0) and C.Powers.corn.faster or 1)
end

function T.start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			if #laid > 0 then local ok, err = pcall(watchMines, os.clock()) if not ok then table.clear(laid) mines:ClearAllChildren() warn("mine error", err) end end
			if Z.count > 0 or os.clock() < (Z.drill or 0) then -- drill: the Studio panel's test zombies, by day
				local now = os.clock()
				for _, t in table.clone(T.list) do
					local ok, err = pcall(function()
						if has(t, "sunflower") and now >= (t.cool.sunflower or 0) or has(t, "pumpkin") and now >= (t.cool.pumpkin or 0) then
							local z = strongest(t)
							if z and has(t, "sunflower") and ready(t, "sunflower") then
								local P = C.Powers.sunflower
								glimpse("sunflower", z.pos)
								task.delay(0.35, strike, t, z, worth(t) * P.every * P.share, true)
							end
							if z and has(t, "pumpkin") and ready(t, "pumpkin") then
								local P = C.Powers.pumpkin
								local time = z.def.boss and P.boss or P.time
								z.vineUntil = now + time
								t.work.held += time
								glimpse("pumpkin", z.pos, time)
							end
						end
						if now < t.next then return end
						local best, found = t.def.range, nil
						if t.def.mode == "cannon" then
							found = strongest(t)
							best = found and flat(found.pos - t.pos).Magnitude
						else
							for _, z in Z.alive do
								local d = flat(z.pos - t.pos).Magnitude
								if d < best then best, found = d, z end
							end
						end
						if not found then return end
						if t.def.mode == "mine" then
							local out = 0
							for _, m in laid do if m.by == t then out += 1 end end
							if out >= t.def.most then t.next = now + 0.4 return end
						end
						if has(t, "corn") and ready(t, "corn") then
							t.frenzy = now + C.Powers.corn.time
							glimpse("corn", t.pos, C.Powers.corn.time)
						end
						local rate = t.def.rate / haste(t, now)
						t.next = now - t.next < 0.2 and t.next + rate or now + rate -- counted from when it was due, so none is lost to the clock
						fire(t, found, best)
					end)
					if not ok then t.next = now + 2 warn("turret error", err) end
				end
			end
		end
	end)
end

function T.export(w)
	w.turrets = {}
	for _, t in T.list do table.insert(w.turrets, { t.id, math.floor(t.pos.X * 10) / 10, math.floor(t.pos.Z * 10) / 10, t.yaw, t.level, t.owner }) end
end
function T.import(w)
	for _, s in w.turrets or {} do T.add(s[1], Vector3.new(s[2], C.Ground, s[3]), tonumber(s[4]) and math.abs(s[4]) < 1e4 and s[4] or 0, s[5], s[6]) end
end

return T
