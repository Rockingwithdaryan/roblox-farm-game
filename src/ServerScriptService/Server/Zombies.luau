-- Night waves, zombie brains, gate planks, the Heart Tree's health and power-ups.
-- The server moves invisible root parts; each client draws and animates the bodies.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Ledger = require(script.Parent.Ledger)
local State = RS.State
local Net = RS.Net

local Z = { alive = {}, count = 0, gates = {}, insta = 0, double = 0, turrets = nil, tide = {}, tally = {}, payRate = 1, paid = {} }
local folder = workspace:WaitForChild("Zombies")
local nextId = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

local function flat(v: Vector3) return Vector3.new(v.X, 0, v.Z) end

-- TREE -------------------------------------------------------------------
function Z.treeMax() return C.Tree.baseHP + (State:GetAttribute("TreeLevel") - 1) * C.Tree.hpPerLevel end
function Z.healTree(n)
	if (State:GetAttribute("TreeHP") or 0) <= 0 then return end -- a dead tree stays dead
	State:SetAttribute("TreeHP", math.clamp(State:GetAttribute("TreeHP") + n, 0, Z.treeMax())) end
function Z.addSun(n) State:SetAttribute("Sun", math.clamp(State:GetAttribute("Sun") + n, 0, C.Tree.pulseNeed)) end

function Z.pulse(plr)
	if State:GetAttribute("Phase") ~= "Night" or State:GetAttribute("Building") then return false, "The Sunburst only works during a wave" end
	if State:GetAttribute("Sun") < C.Tree.pulseNeed then return false, "The tree is still gathering light. It fills up by day" end
	State:SetAttribute("Sun", 0)
	Net.Push:FireAllClients("Sunburst")
	local dmg = C.Tree.pulseDamage + (State:GetAttribute("TreeLevel") - 1) * C.Tree.pulsePerLevel
	for _, z in table.clone(Z.alive) do
		if flat(z.pos).Magnitude < C.WallRadius + 25 then
			z.slowUntil, z.slow = os.clock() + 5, 0.35
			Z.damage(z, dmg * (z.def.boss and 1.5 or 1), plr, {})
		end
	end
	return true
end

-- GATES --------------------------------------------------------------------
function Z.setupGates()
	for i, g in C.Gates do
		local model = workspace.Farm.Gates[g.name]
		local gate = { index = i, model = model, planks = 0, hp = 0, repairs = {} }
		Z.gates[i] = gate
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = "Hold to repair", g.name .. " Gate"
		prompt.MaxActivationDistance = 19
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		-- at chest height on the player's side of the gate, so nobody has to look up
		local at = Instance.new("Attachment")
		at.Name = "Repair"
		at.Parent = model.Blocker
		at.WorldPosition = Vector3.new(model.Blocker.Position.X, C.Ground + 4, model.Blocker.Position.Z) - g.dir * 3
		prompt.Parent = at
		gate.prompt, gate.menders = prompt, {}
		local function plank(plr)
			gate.planks += 1
			Data.note(plr, "plank")
			gate.hp = C.PlankHP * (1 + C.shed("gates"))
			Z.drawGate(gate)
			Net.Fx:FireAllClients("Plank", at.WorldPosition)
			gate.repairs[plr] = (gate.repairs[plr] or 0) + 1
			if gate.repairs[plr] <= 10 then Z.pay(plr, C.RepairCoins, "gate repairs") end
		end
		-- planks go back on one after another for as long as the button is held
		prompt.PromptButtonHoldBegan:Connect(function(plr)
			local token = {}
			gate.menders[plr] = token
			while true do
				task.wait(C.PlankTime)
				local char = plr.Character
				if gate.menders[plr] ~= token or not char or State:GetAttribute("Phase") ~= "Night" or gate.planks >= C.PlanksPerGate then break end
				if (char:GetPivot().Position - at.WorldPosition).Magnitude > 24 then break end
				plank(plr)
			end
			if gate.menders[plr] == token then gate.menders[plr] = nil Z.drawGate(gate) end
		end)
		prompt.PromptButtonHoldEnded:Connect(function(plr) gate.menders[plr] = nil Z.drawGate(gate) end)
	end
end

function Z.drawGate(gate)
	local night = State:GetAttribute("Phase") == "Night"
	gate.model.Blocker.CanCollide = night
	gate.prompt.Enabled = night and gate.planks < C.PlanksPerGate
	-- the circle fills up as the last plank goes on
	if not next(gate.menders) then gate.prompt.HoldDuration = math.max(1, C.PlanksPerGate - gate.planks) * C.PlankTime + 0.15 end
	gate.model:SetAttribute("Planks", gate.planks)
	for i = 1, C.PlanksPerGate do
		gate.model["Plank" .. i].Transparency = i <= gate.planks and 0 or 1
	end
end

function Z.setGates(planks: number)
	for _, g in Z.gates do
		g.planks, g.hp, g.repairs = planks, C.PlankHP * (1 + C.shed("gates")), {}
		Z.drawGate(g)
	end
end

local function hitGate(gate, dmg)
	gate.hp -= dmg
	if gate.hp <= 0 and gate.planks > 0 then
		gate.planks -= 1
		gate.hp = C.PlankHP * (1 + C.shed("gates"))
		Z.drawGate(gate)
		Net.Fx:FireAllClients("Plank", gate.model.Blocker.Position)
		if gate.planks == 0 then Data.toast(nil, C.Gates[gate.index].name .. " gate is down!", "bad") end
	end
end

-- PAY AND POWER-UPS -----------------------------------------------------------
function Z.pay(plr, coins, source: string?)
	if os.clock() < Z.double then coins *= 2 end
	coins = math.floor(coins * Z.payRate + math.random()) -- a weak zombie is worth a few coins and a bit: the bit is paid now and then
	Data.coins(plr, coins, source or "own kills")
	local t = Z.tally[plr]
	if t then t.coins += coins end
	Net.Push:FireClient(plr, "Coins", coins)
end

local powers = {
	harvest = { "Max Ammo: refills every gun", Color3.fromRGB(110, 220, 110) },
	reaper = { "Reaper's Hour: one hit kills for 20 seconds", Color3.fromRGB(255, 80, 70) },
	double = { "Double Coins: for 25 seconds", Color3.fromRGB(255, 210, 60) },
	nova = { "Nova Seed: wipes out every zombie. Bosses are badly hurt", Color3.fromRGB(120, 200, 255) },
	mend = { "Carpenter's Blessing: repairs all four gates", Color3.fromRGB(230, 170, 100) },
}
local function dropPower(pos)
	local keys = {}
	for k in powers do table.insert(keys, k) end
	local kind = keys[math.random(#keys)]
	local orb = Instance.new("Part")
	orb.Shape, orb.Size = Enum.PartType.Ball, Vector3.new(2.6, 2.6, 2.6)
	orb.Material, orb.Color = Enum.Material.Neon, powers[kind][2]
	orb.Anchored, orb.CanCollide, orb.CanQuery = true, false, false
	orb.Position = Vector3.new(pos.X, C.Ground + 3, pos.Z)
	orb.Name = "PowerUp"
	orb:SetAttribute("Text", powers[kind][1])
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = orb.Color, 18, 3
	light.Parent = orb
	orb.Parent = workspace
	Net.Push:FireAllClients("PowerDrop", powers[kind][1], powers[kind][2])
	task.spawn(function()
		for _ = 1, 200 do
			task.wait(0.1)
			if State:GetAttribute("Phase") ~= "Night" then break end
			for _, plr in Players:GetPlayers() do
				local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if root and (root.Position - orb.Position).Magnitude < 6 then
					orb:Destroy()
					Net.Push:FireAllClients("Power", powers[kind][1], powers[kind][2])
					if kind == "reaper" then Z.insta = os.clock() + 20
					elseif kind == "double" then Z.double = os.clock() + 25
					elseif kind == "harvest" then Z.refill()
					elseif kind == "mend" then Z.setGates(C.PlanksPerGate)
					else for _, z in table.clone(Z.alive) do Z.damage(z, z.def.boss and 600 or 1e6, plr, {}) end end
					return
				end
			end
		end
		orb:Destroy()
	end)
end
-- AMMO: some of the fallen leave a box of it. The first player with room for it takes it.
local dry = 0 -- how many fell since the last one
local boxes = {}
local function dropAmmo(at: Vector3)
	-- the ones that fall outside the hedge leave it inside, where players can go
	at = flat(at)
	local far, least = at.Magnitude, C.PlanterRadius + 5
	if far > C.WallRadius - 16 then at = at.Unit * (C.WallRadius - 16) elseif far < least then at = (far > 0.1 and at.Unit or Vector3.xAxis) * least end
	local pad = Instance.new("Part")
	pad.Name, pad.Shape, pad.Size = "AmmoDrop", Enum.PartType.Cylinder, Vector3.new(0.15, 4, 4)
	pad.Material, pad.Color, pad.Transparency = Enum.Material.Neon, Color3.fromRGB(255, 190, 80), 0.35
	pad.Anchored, pad.CanCollide, pad.CanQuery, pad.CanTouch = true, false, false, false
	pad.CFrame = CFrame.new(at.X, C.Ground + 0.1, at.Z) * CFrame.Angles(0, 0, math.rad(90))
	local look = RS.Assets:FindFirstChild("P_AMMO")
	if look then
		look = look:Clone()
		look:ScaleTo(look:GetScale() * 0.45)
		local cf, size = look:GetBoundingBox()
		look:PivotTo(CFrame.new(at.X, C.Ground + size.Y / 2 + 0.1, at.Z) * CFrame.Angles(0, math.random() * 6, 0) * cf:ToObjectSpace(look:GetPivot()))
		for _, d in look:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
		look.Parent = pad
	end
	pad.Parent = workspace
	table.insert(boxes, { pad = pad, pos = at, ends = os.clock() + C.Ammo.last })
end
task.spawn(function()
	while true do
		task.wait(0.15)
		if #boxes == 0 then continue end
		local people, night = Z.people(), State:GetAttribute("Phase") == "Night"
		for i = #boxes, 1, -1 do
			local b = boxes[i]
			local gone = not night or os.clock() > b.ends
			if not gone then
				for _, q in people do
					if flat(q.pos - b.pos).Magnitude < 6 and Z.spare(q.plr, b.pos + Vector3.new(0, 6, 0)) then gone = true break end
				end
			end
			if gone then b.pad:Destroy() table.remove(boxes, i) end
		end
	end
end)
function Z.spare(_plr, _pos): boolean return false end -- set by Combat: gives a player spare rounds
function Z.titan(_z, _now, _people): boolean return false end -- set by Titans
function Z.refill() end -- set by Combat
function Z.rest(_seconds: number) end -- building time, set by Main
function Z.drop(_pos: Vector3, _crate: string) end -- set by Rewards: leaves a crate for everyone
-- What this night has paid for already, by kind. A night that is fought again pays only for what is above that.
local again = {}
function Z.repeated(paid)
	Z.paid = type(paid) == "table" and table.clone(paid) or {}
	again = table.clone(Z.paid)
end
local function pays(kind: string): boolean
	if State:GetAttribute("Phase") ~= "Night" then return true end
	if (again[kind] or 0) > 0 then again[kind] -= 1 return false end
	Z.paid[kind] = (Z.paid[kind] or 0) + 1
	return true
end

-- SPAWN, DAMAGE, DEATH ---------------------------------------------------------
-- Makes a zombie anywhere. Z.spawn sends one at a gate, and Roam puts them in the ruins.
function Z.make(kind: string, day: number, pos: Vector3, face: Vector3, tough: number?)
	local def = C.Zombies[kind]
	nextId += 1
	local root = Instance.new("Part")
	root.Name = tostring(nextId)
	root.Size = Vector3.new(2, 2, 2)
	root.Transparency, root.Anchored = 1, true
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root:SetAttribute("Kind", kind)
	root:SetAttribute("HP", 1)
	root.CFrame = CFrame.lookAlong(pos, face)
	-- from night 6 some of the ordinary ones are hardened
	local hard = not def.boss and not def.rare and not def.prop and math.random() < C.hardChance(day)
	if hard then root:SetAttribute("Hard", true) end
	local power = C.hurtScale(day) * (hard and C.Hardened.damage or 1)
	local hp = def.hp * C.hpScale(day) * (hard and C.Hardened.hp or 1) * (tough or 1) * (def.boss and (1 + (#Players:GetPlayers() - 1) * 0.6) * (1 + (#Players:GetPlayers() - 1) * C.PartyMore) or 1)
	local z = {
		id = nextId, kind = kind, def = def, hard = hard, power = power, damage = def.damage * power, pay = C.payScale(day) * (hard and C.Hardened.pay or 1), hp = hp, max = hp, pos = pos, root = root, face = face, look = def.look or kind,
		lane = math.random(-10, 10), stage = "walk", next = 0, slow = 1, slowUntil = 0, burnUntil = 0, burn = 0,
		speed = def.speed * (0.9 + math.random() * 0.25) * (1 + math.min(day, 15) * 0.015), summon = os.clock() + 12,
	}
	Z.alive[tostring(nextId)] = z
	root.Parent = folder
	return z
end
function Z.spawn(kind: string, day: number, gateIndex: number)
	local dir = C.Gates[gateIndex].dir
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local z = Z.make(kind, day, dir * (C.WallRadius + math.random(70, 95)) + side * math.random(-26, 26) + Vector3.new(0, C.Ground, 0), -dir)
	z.gate = gateIndex
	if not z.def.boss then
		local H = C.Horde
		z.hp *= H.hp
		z.max, z.power, z.damage, z.pay = z.hp, z.power * H.hurt, z.damage * H.hurt, z.pay * H.pay
	end
	local event = C.Events[State:GetAttribute("Event") or ""]
	if event and event.speed then z.speed *= event.speed end
	Z.count += 1
	return z
end
-- A bloater goes off like a grenade when it dies.
local function blast(z, plr)
	Net.Fx:FireAllClients("Boom", z.pos + Vector3.new(0, 4, 0), z.def.blast, z.def.tint)
	for _, p in Z.people() do
		if (p.pos - z.pos).Magnitude < z.def.blast * 0.8 then
			p.hum:TakeDamage((z.def.burst or z.def.damage) * z.power)
			p.plr:SetAttribute("HitAt", os.clock())
			Net.Fx:FireClient(p.plr, "Hurt", z.pos)
		end
	end
	Z.splash(z.pos, z.def.blast, 140, plr, {})
end

function Z.damage(z, amount: number, plr, opt)
	if z.dead then return end
	opt = opt or {}
	if os.clock() < Z.insta and not z.def.boss and not opt.dot then amount = 1e6 end
	if z.def.armor and not opt.head then amount *= 0.6 end -- helmets off: headshots do full damage
	if (z.acidUntil or 0) > os.clock() then amount *= C.AcidHurt end -- it stands in a turret's acid
	if z.guard then amount = z.guard(z, amount) end
	if z.gate then Ledger.damage(opt.turret and "turret" or plr and "player" or "other", math.min(amount, z.hp)) end
	local worth, from = math.min(amount, z.hp), type(opt.turret) == "table" and opt.turret or nil
	if from then from.work.dealt += worth elseif plr and Z.tally[plr] and z.gate then Z.tally[plr].dealt += worth end
	z.hp -= amount
	if plr then
		z.madUntil = os.clock() + 5 -- being shot pulls a zombie off the tree
		if z.roam and Z.hunt then Z.hunt(z, plr) end -- and by day it goes straight for whoever shot it
	end
	z.root:SetAttribute("HP", math.max(0, z.hp / z.max))
	if z.hp > 0 then return end
	z.dead = true
	if from then from.work.kills += 1 Ledger.first("turret kill") end
	Z.alive[tostring(z.id)] = nil
	if z.def.prop then
		z.root:Destroy()
		return z.roam(z, plr)
	end
	if not z.roam then
		Z.count -= 1
		State:SetAttribute("Left", (State:GetAttribute("Left") or 1) - 1)
	end
	z.root:SetAttribute("Dead", true)
	game:GetService("Debris"):AddItem(z.root, 2.5)
	if plr and plr.Parent then
		Net.Push:FireClient(plr, "Down", opt.head == true)
		local p = Data.get(plr)
		if p then
			p.kills += 1
			local t = Z.tally[plr]
			if t then t.kills += 1 if opt.head then t.heads += 1 end end
			Data.note(plr, "kill", z.kind)
			if opt.head then Data.note(plr, "head", z.kind) end
			if p.wear.kill then Net.Fx:FireAllClients("Kill", z.pos, p.wear.kill, z.def.height) end
		end
		Z.pay(plr, z.def.coins * z.pay * (opt.head and 1.5 or 1))
		if math.random() < C.Scrap.zombie then
			Data.give(plr, "scrap", 1)
			Net.Push:FireClient(plr, "Gain", "scrap", 1, z.pos + Vector3.new(0, 4, 0))
		end
	else
		for _, other in Players:GetPlayers() do
			-- double coins and a special night's pay count for turrets too
			local coins = math.floor(z.def.coins * z.pay * (opt.turret and C.TurretPay or 0.5) * Z.payRate * (os.clock() < Z.double and 2 or 1) + math.random())
			Data.coins(other, coins, opt.turret and "turret kills" or "other kills")
			if opt.turret then
				local t = Z.tally[other]
				if t then t.turrets += 1 t.coins += coins end
				Data.note(other, "turretkill", z.kind)
			end
		end
	end
	if z.def.blast then task.delay(0.15, blast, z, plr) end
	if z.kind == "gilded" and pays("gilded") then Z.drop(z.pos, "rusty") end
	if z.roam then return z.roam(z, plr) end
	if z.def.boss then
		for i = 1, C.Ammo.boss do dropAmmo(z.pos + CFrame.Angles(0, i * 2.1, 0).LookVector * 7) end
	elseif not z.def.prop then
		dry += 1
		if math.random() < C.Ammo.drop or dry >= C.Ammo.sure then dry = 0 dropAmmo(z.pos) end
	end
	if (z.def.mini or z.def.boss) and not pays(z.kind) then
		Data.toast(nil, z.def.name .. " falls again! You already have the reward for this night", "good")
	elseif z.def.mini then
		for _, other in Players:GetPlayers() do Data.give(other, "sunstone", 2) Data.note(other, "boss", z.kind) end
		Data.toast(nil, z.def.name .. " falls! Everyone found 2 Sunstones", "good")
		Z.drop(z.pos, "army")
	elseif z.def.boss then
		for _, other in Players:GetPlayers() do Data.give(other, "sunstone", 5) Data.note(other, "boss", z.kind) end
		Data.toast(nil, z.def.name .. " falls! Everyone found 5 Sunstones", "good")
		Z.drop(z.pos, "king")
	elseif math.random() < C.PowerDrop and flat(z.pos).Magnitude < C.WallRadius - 5 then
		dropPower(z.pos)
	end
end

function Z.splash(pos: Vector3, radius: number, amount: number, plr, opt, each)
	for _, z in table.clone(Z.alive) do
		local d = flat(z.pos - pos).Magnitude
		if d < radius then
			Z.damage(z, amount * (1 - 0.5 * d / radius), plr, opt)
			if each and not z.dead then each(z) end
		end
	end
end

-- Moves a zombie by force. Bosses hardly budge, and nothing is dragged through a gate that still stands.
function Z.shove(z, by: Vector3)
	if z.dead or z.def.treeOnly then return end
	by = flat(by) * (z.def.boss and 0.12 or 1)
	local to = z.pos + by
	if z.gate and z.stage == "walk" then
		local dir = C.Gates[z.gate].dir
		local short = C.WallRadius + 2 - flat(to):Dot(dir)
		if short > 0 then to += dir * short end
	elseif not z.roam and flat(to).Magnitude < C.TreeRadius - 2 then return end
	z.pos, z.place = to, nil
end

-- BRAINS --------------------------------------------------------------------------
local alarmAt = {}
local function hurtTree(z)
	Ledger.damage("tree", z.damage * C.TreeHarm * (C.FirstNightsTree[State:GetAttribute("Day")] or 1))
	State:SetAttribute("TreeHP", math.max(State:GetAttribute("Practice") and Z.treeMax() * 0.3 or 0, State:GetAttribute("TreeHP") - z.damage * C.TreeHarm * (C.FirstNightsTree[State:GetAttribute("Day")] or 1)))
	local out = flat(z.pos).Unit
	local at = z.def.ranged and out * 22 + Vector3.new(0, 20, 0) or z.pos - out * 3 + Vector3.new(0, z.def.height * 0.6, 0)
	Net.Fx:FireAllClients("TreeHit", at, z.look)
	local best, side = -1, nil
	for _, g in C.Gates do if g.dir:Dot(out) > best then best, side = g.dir:Dot(out), g.name end end
	Ledger.tree(z.kind, side, z.damage * C.TreeHarm * (C.FirstNightsTree[State:GetAttribute("Day")] or 1))
	if os.clock() > (alarmAt[side] or 0) then
		alarmAt[side] = os.clock() + 15
		Net.Push:FireAllClients("TreeAlarm", side)
	end
end

-- Zombies spread around the stone ring instead of piling up: each one claims its own place.
-- Everyone stops at the planter's wall, where they can be hit. Nobody climbs in.
local places = {
	walker = { row = "wall", r = 0, w = 4.2 }, giant = { row = "wall", r = 1.5, w = 9 }, bloater = { row = "wall", r = 0.6, w = 5.4 },
	crawler = { row = "wall", r = 0.6, w = 4.6 }, shadow = { row = "wall", r = 0.3, w = 4.2 }, king = { row = "wall", r = 4, w = 16 },
}
for _, kind in C.MiniOrder do places[kind] = { row = "wall", r = 3, w = 13 } end
local function claim(z)
	local p = places[z.look] or places.walker
	local r = C.TreeRadius + p.r
	local start = math.atan2(z.pos.Z, z.pos.X) + (math.random() - 0.5) * 0.7
	for i = 0, 60 do
		local a = start + (i % 2 == 0 and 1 or -1) * math.ceil(i / 2) * p.w / r
		local free = true
		for _, o in Z.alive do
			local s = o ~= z and o.place
			if s and s.row == p.row then
				local gap = math.abs((a - s.a + math.pi) % (math.pi * 2) - math.pi) * r
				if gap < (p.w + s.w) / 2 - 0.1 then free = false break end
			end
		end
		if free or i == 60 then
			z.place = { a = a, row = p.row, w = p.w, pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), try = os.clock() + 5 }
			return
		end
	end
end

-- A bloater with a player beside it stops, swells for a moment, then goes off. Returns true while it does.
function Z.fuse(z, now: number, people): boolean
	local def = z.def
	if not def.fuse then return false end
	if not z.fuseAt then
		for _, p in people do
			if (p.pos - z.pos).Magnitude < def.fuse then
				z.fuseAt = now + def.fuseTime
				z.root:SetAttribute("Fuse", def.fuseTime)
				Net.Fx:FireAllClients("Fuse", z.pos, def.blast * 0.8, def.fuseTime)
				break
			end
		end
	elseif now >= z.fuseAt then
		Z.damage(z, 1e6, nil, { dot = true })
	end
	return z.fuseAt ~= nil
end

local function think(z, dt, now, people)
	if not z.gate then return end -- not one of the night's own
	local def = z.def
	-- what a turret or weapon is doing to it, so every player can see it: r held, b burning or poisoned, s slowed
	local mood = now < (z.iceUntil or 0) and "s" or (now < (z.rootUntil or 0) or now < (z.vineUntil or 0)) and "r" or (z.burnUntil > now or (z.venomUntil or 0) > now) and "b" or z.slowUntil > now and z.slow < 1 and "s" or nil
	if mood ~= z.mood then z.mood = mood z.root:SetAttribute("Mood", mood) end
	if z.burnUntil > now then Z.damage(z, z.burn * dt, not z.burnBy and z.burnFrom or nil, { dot = true, turret = z.burnBy }) if z.dead then return end end
	if (z.venomUntil or 0) > now then Z.damage(z, z.venom * dt, nil, { dot = true, turret = z.venomBy }) if z.dead then return end end
	-- thrown, pushed or crowded into the tree's planter: back out to where it can be shot
	local out = flat(z.pos)
	local least = C.PlanterRadius + 1.6
	if out.Magnitude < least then
		out = out.Magnitude > 0.1 and out.Unit or C.Gates[z.gate].dir
		z.pos = Vector3.new(out.X * least, C.Ground, out.Z * least)
		z.root.CFrame = CFrame.lookAlong(z.pos, z.root.CFrame.LookVector)
	end
	if now < (z.vineUntil or 0) then return end -- held by a turret's vines, giants and bosses too
	if now < (z.rootUntil or 0) and not def.treeOnly and not def.boss then
		Z.fuse(z, now, people)
		return
	end
	local factor = z.slowUntil > now and z.slow or 1
	if factor < 1 and z.slowBy and z.slowMark == z.slowUntil then z.slowBy.work.held += dt end
	local speed = z.speed * (def.treeOnly and math.max(0.65, factor) or factor)
	local goal, reach, strike, tree
	local dir = C.Gates[z.gate].dir
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local here = flat(z.pos)
	if z.stage == "walk" then
		local gate = Z.gates[z.gate]
		goal = dir * (C.WallRadius + 1) + side * z.lane
		if gate.planks > 0 then
			-- the ones behind the first row reach over it, so nobody is left standing behind the hedge
			reach, strike = here:Dot(dir) < C.WallRadius + 10 and math.abs(here:Dot(side)) < 14.5 and 60 or 4, function() hitGate(gate, z.damage * (z.look == "giant" and 2 or 1)) end
		elseif here:Dot(dir) < C.WallRadius + 3 and math.abs(here:Dot(side)) < 14 then
			z.stage = "in"
		end
	end
	if Z.fuse(z, now, people) then return end
	if def.moves and z.stage == "in" and Z.titan(z, now, people) then return end
	if z.stage == "in" then
		local best = def.treeOnly and 0 or 40
		-- at the tree they ignore players unless one is close or shooting them
		if here.Magnitude < C.TreeRadius + 8 and not def.treeOnly then best = (z.madUntil or 0) > now and 34 or 12 end
		for _, p in people do
			local d = flat(p.pos - z.pos).Magnitude
			if d < best and math.abs(p.pos.Y - z.pos.Y) < 11 then
				best, goal = d, flat(p.pos)
				reach, strike = def.reach, function()
					if def.ranged then Net.Fx:FireAllClients("Spit", z.pos + Vector3.new(0, 4, 0), p.pos) end
					p.hum:TakeDamage(z.damage)
					p.plr:SetAttribute("HitAt", now)
					Net.Fx:FireClient(p.plr, "Hurt", z.pos)
				end
			end
		end
		if not goal then
			if not z.place then claim(z) end
			local gap = (z.place.pos - here).Magnitude
			if gap > 12 then z.place.try = now + 5 elseif gap > 2.5 and now > z.place.try then claim(z) end -- someone is in the way
			tree, goal, reach = true, z.place.pos, 2.5
			strike = function()
				if def.ranged then Net.Fx:FireAllClients("Spit", z.pos + Vector3.new(0, 4, 0), here.Unit * 22 + Vector3.new(0, 20, 0)) end
				if def.boss then Net.Fx:FireAllClients("Slam", z.pos, 14) end
				if def.ranged then task.wait(0.45) end
				hurtTree(z)
			end
		end
	end
	if def.boss and not def.mini and now > z.summon and z.stage == "in" then
		z.summon = now + 14
		Net.Fx:FireAllClients("Slam", z.pos, 18)
		for _ = 1, 3 do
			local m = Z.spawn(def.brings or "shambler", State:GetAttribute("Day"), z.gate)
			m.pos = z.pos + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
			m.stage = "in"
			State:SetAttribute("Left", State:GetAttribute("Left") + 1)
		end
	end
	if z.kind == "screamer" and not z.screamed and z.stage == "in" then
		z.screamed = true
		Net.Fx:FireAllClients("Scream", z.pos)
		for _ = 1, 3 do
			local m = Z.spawn("crawler", State:GetAttribute("Day"), z.gate)
			m.pos = z.pos + Vector3.new(math.random(-9, 9), 0, math.random(-9, 9))
			m.stage = "in"
			State:SetAttribute("Left", State:GetAttribute("Left") + 1)
		end
	end
	if not goal then return end
	local to = goal - here
	local dist = to.Magnitude
	local attacking = false
	if strike and dist <= reach then
		attacking = true
		if tree then z.face = -here.Unit elseif dist > 0.1 then z.face = to.Unit end
		if now >= z.next then
			z.next = now + def.rate * (z.rage and C.Rage.swing or 1)
			z.root:SetAttribute("Swing", (z.root:GetAttribute("Swing") or 0) + 1)
			task.delay(0.3, function() if not z.dead then strike() end end)
		end
	elseif dist > 0.5 then
		local move = to.Unit
		-- keep apart from other zombies and slide around buildings
		for _, o in Z.alive do
			if o ~= z then
				local gap = here - flat(o.pos)
				local d = gap.Magnitude
				if d < 3.4 and d > 0.05 then move += gap.Unit * (3.4 - d) * 0.35 end
			end
		end
		if z.stage == "walk" then
			-- a crowd at a gate is pushed sideways, behind the hedge. Back in front of the opening
			local off = here:Dot(side)
			if math.abs(off) > 12 and here:Dot(dir) < C.WallRadius + 34 then move -= side * math.sign(off) * 0.9 end
		end
		if z.stage == "in" then
			local around = nil
			for _, o in C.Obstacles do
				local gap = here - Vector3.new(o[1], 0, o[2])
				local d = gap.Magnitude
				-- one that already walks away from it needs no help
				if d < o[3] + 3 and d > 0.05 and (d < o[3] or gap:Dot(to) < 0) then
					local out = gap.Unit
					local tangent = Vector3.new(-out.Z, 0, out.X)
					-- it keeps the side it chose, or it would turn back and forth in front of it
					if z.around ~= o then z.turn = tangent:Dot(to) < 0 and -1 or 1 end
					around = o
					tangent *= z.turn
					move = tangent + out * math.clamp((o[3] + 3 - d) * 0.5, 0, 2)
				end
			end
			z.around = around
		end
		move = move.Magnitude > 0.05 and move.Unit or to.Unit
		z.face = z.face:Lerp(move, 0.4)
		z.pos += move * math.min(speed * dt, dist)
	end
	local y = C.Ground
	if here.Magnitude > C.WallRadius + 5 then
		local hit = workspace:Raycast(Vector3.new(z.pos.X, 60, z.pos.Z), Vector3.new(0, -100, 0), rayParams)
		y = hit and hit.Position.Y or y
	end
	z.pos = Vector3.new(z.pos.X, y, z.pos.Z)
	local face = z.face.Magnitude > 0.05 and z.face.Unit or Vector3.zAxis
	z.root.CFrame = CFrame.lookAlong(z.pos, face)
	local atTree = attacking and tree or false
	if z.root:GetAttribute("AtTree") ~= atTree then z.root:SetAttribute("AtTree", atTree) end
end

function Z.people()
	local list = {}
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then table.insert(list, { plr = plr, hum = hum, pos = root.Position }) end
	end
	return list
end

-- How likely each kind is. mix: a special night makes some of them many times as common
local function crowd(day: number, mix)
	local list, sum, health = {}, 0, 0
	for kind, d in C.Zombies do
		if not d.boss and not d.rare and day >= (d.from or 1) then
			local w = ({ shambler = 10, crawler = 3 + day * 0.2, shadow = 1.6 + day * 0.25, brute = 0.6 + day * 0.12, bloater = 1 + day * 0.12, husk = 1 + day * 0.15, screamer = 0.8 + day * 0.05 })[kind]
			if w then
				w = math.ceil(w) * (mix and mix[kind] or 1)
				list[kind] = w
				sum += w
				health += w * d.hp * (d.armor and 1.4 or 1)
			end
		end
	end
	return list, sum, health / math.max(sum, 1)
end
local function pick(day: number, mix): string
	local list, sum = crowd(day, mix)
	local r = math.random() * sum
	for kind, w in list do
		r -= w
		if r <= 0 then return kind end
	end
	return "shambler"
end

-- Who comes in a wave, decided ahead so that players can be told. Returns the kinds in order and { { kind, count } }
local function plan(day: number, wave: number, waves: number, event)
	-- a night full of tougher kinds sends fewer of them, so the whole wave has about as much health as usual, times event.force
	local _, _, usual = crowd(day)
	local _, _, tonight = crowd(day, event.mix)
	local normal = C.waveSize(day, wave, math.max(1, #Players:GetPlayers()))
	local total = math.max(3, math.floor(normal * math.clamp(usual / tonight * (event.force or 1), 0.3, 1.5) + 0.5))
	local list, count, shown = {}, {}, {}
	local function add(kind) if not count[kind] then count[kind] = 0 end count[kind] += 1 end
	-- the very first wave is the same for everyone: a few slow ones, from one gate
	local script = day == 1 and wave == 1
	if script then total = math.floor((4 + #Players:GetPlayers()) * (State:GetAttribute("Practice") and 1 or C.Horde.count) + 0.5) end
	local boss, mini = wave == waves and C.boss(day) or nil, C.mini(day, wave, waves)
	if boss then add(boss) end
	if mini then add(mini) end
	for _ = 1, total do
		local kind = script and "shambler" or math.random() < C.GildedChance * (event.golden or 1) and "gilded" or pick(day, event.mix)
		table.insert(list, kind)
		add(kind)
	end
	for kind, n in count do table.insert(shown, { kind, n }) end
	table.sort(shown, function(a, b)
		local x, y = C.Zombies[a[1]].boss and 1e4 or a[2], C.Zombies[b[1]].boss and 1e4 or b[2]
		return x == y and a[1] < b[1] or x > y
	end)
	-- early nights open one or two lanes, later nights open all four. Decided now, so that players can build where it counts
	local lanes = { 1, 2, 3, 4 }
	for i = 4, 2, -1 do local j = math.random(i) lanes[i], lanes[j] = lanes[j], lanes[i] end
	if day == 1 then lanes = { 1, 2, 3, 4 } end -- the first night: always the east gate, where everyone stands
	local open = event.oneGate and 1 or event.allGates and 4 or C.lanes(day, wave)
	local names = {}
	for i = 1, open do table.insert(names, C.Gates[lanes[i]].name) end
	return { list = list, shown = shown, boss = boss, mini = mini, lanes = lanes, open = open, names = names }
end

-- Runs a whole night. Returns true if the tree survived.
-- zero: the practice night, with only the scripted first wave
function Z.runNight(day: number, zero: boolean?): boolean
	local waves = zero and 1 or C.waves(day)
	State:SetAttribute("Waves", waves)
	local event = C.Events[State:GetAttribute("Event") or ""] or {}
	Z.payRate, Z.tally = event.pay or 1, {}
	for _, plr in Players:GetPlayers() do Z.tally[plr] = { kills = 0, heads = 0, coins = 0, turrets = 0, dealt = 0 } end
	local lost = false
	local running = true
	task.spawn(function()
		local last = os.clock()
		while running do
			task.wait(0.1)
			local now = os.clock()
			local dt = math.min(now - last, 0.3)
			last = now
			local people = Z.people()
			for _, z in table.clone(Z.alive) do
				if not z.dead then
					local ok, err = pcall(think, z, dt, now, people)
					if not ok then warn("zombie error", err) end
				end
			end
		end
	end)
	local nextWave = plan(day, 1, waves, event)
	Net.Push:FireAllClients("NextWave", 1, waves, nextWave.shown, nextWave.names)
	Z.rest(C.buildTime(day), day == 1)
	for wave = 1, waves do
		State:SetAttribute("Wave", wave)
		local now = nextWave
		local total, boss, mini = #now.list, now.boss, now.mini
		State:SetAttribute("Left", total + (boss and 1 or 0) + (mini and 1 or 0))
		local lanes, open, names = now.lanes, now.open, now.names
		State:SetAttribute("Lanes", table.concat(names, ", "))
		for _, g in Z.gates do g.repairs = {} end
		Net.Push:FireAllClients("Wave", wave, waves, names, boss and C.Zombies[boss].name or mini and C.Zombies[mini].name, now.shown)
		task.wait(4)
		if boss then Z.spawn(boss, day, lanes[1]) end
		if mini then Z.spawn(mini, day, lanes[math.random(open)]) end
		local left = total
		while left > 0 and not lost do
			if Z.count < C.MaxAlive then
				Z.spawn(now.list[left], day, lanes[math.random(open)])
				left -= 1
			end
			task.wait(math.max(0.25, 1.4 - day * 0.09) / C.Horde.count)
			lost = State:GetAttribute("TreeHP") <= 0
		end
		while Z.count > 0 and not lost do
			task.wait(0.3)
			lost = State:GetAttribute("TreeHP") <= 0
		end
		if lost then break end
		if wave < waves then
			nextWave = plan(day, wave + 1, waves, event)
			Net.Push:FireAllClients("WaveClear", wave)
			Net.Push:FireAllClients("NextWave", wave + 1, waves, nextWave.shown, nextWave.names)
			-- new players only have a pistol, so the first nights top it up between waves
			if day <= C.TopUp and Z.refill then
				Z.refill()
				for _, plr in Players:GetPlayers() do Data.toast(plr, "Juniper tops up your ammo", "good") end
			end
			task.wait(1.2)
			Z.rest(C.BreakTime)
		end
	end
	running = false
	for _, z in table.clone(Z.alive) do
		z.dead = true
		z.root:SetAttribute("Dead", true)
		game:GetService("Debris"):AddItem(z.root, 2.5)
	end
	Z.alive, Z.count, Z.payRate = {}, 0, 1
	return not lost
end

return Z
