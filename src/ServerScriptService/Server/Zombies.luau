-- Night waves, zombie brains, gate planks, the Heart Tree's health and power-ups.
-- The server moves invisible root parts; each client draws and animates the bodies.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local State = RS.State
local Net = RS.Net

local Z = { alive = {}, count = 0, gates = {}, insta = 0, double = 0, turrets = nil, tide = {} }
local folder = workspace:WaitForChild("Zombies")
local nextId = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { workspace.Terrain }

local function flat(v: Vector3) return Vector3.new(v.X, 0, v.Z) end

-- TREE -------------------------------------------------------------------
function Z.treeMax() return C.Tree.baseHP + (State:GetAttribute("TreeLevel") - 1) * C.Tree.hpPerLevel end
function Z.healTree(n) State:SetAttribute("TreeHP", math.clamp(State:GetAttribute("TreeHP") + n, 0, Z.treeMax())) end
function Z.addSun(n) State:SetAttribute("Sun", math.clamp(State:GetAttribute("Sun") + n, 0, C.Tree.pulseNeed)) end

function Z.pulse(plr)
	if State:GetAttribute("Phase") ~= "Night" then return false, "The Sunburst only works at night" end
	if State:GetAttribute("Sun") < C.Tree.pulseNeed then return false, "The tree needs more sunlight. Offer it crops in the day" end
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
		prompt.ActionText, prompt.ObjectText = "Nail a plank", g.name .. " Gate"
		prompt.HoldDuration, prompt.MaxActivationDistance = 0.5, 13
		prompt.RequiresLineOfSight = false
		prompt.Enabled = false
		prompt.Parent = model.Blocker
		gate.prompt = prompt
		prompt.Triggered:Connect(function(plr)
			if State:GetAttribute("Phase") ~= "Night" or gate.planks >= C.PlanksPerGate then return end
			gate.planks += 1
			gate.hp = C.PlankHP
			Z.drawGate(gate)
			gate.repairs[plr] = (gate.repairs[plr] or 0) + 1
			if gate.repairs[plr] <= 10 then Z.pay(plr, C.RepairCoins) end
		end)
	end
end

function Z.drawGate(gate)
	local night = State:GetAttribute("Phase") == "Night"
	gate.model.Blocker.CanCollide = night
	gate.prompt.Enabled = night and gate.planks < C.PlanksPerGate
	gate.model:SetAttribute("Planks", gate.planks)
	for i = 1, C.PlanksPerGate do
		gate.model["Plank" .. i].Transparency = i <= gate.planks and 0 or 1
	end
end

function Z.setGates(planks: number)
	for _, g in Z.gates do
		g.planks, g.hp, g.repairs = planks, C.PlankHP, {}
		Z.drawGate(g)
	end
end

local function hitGate(gate, dmg)
	gate.hp -= dmg
	if gate.hp <= 0 and gate.planks > 0 then
		gate.planks -= 1
		gate.hp = C.PlankHP
		Z.drawGate(gate)
		Net.Fx:FireAllClients("Plank", gate.model.Blocker.Position)
		if gate.planks == 0 then Data.toast(nil, C.Gates[gate.index].name .. " gate is down!", "bad") end
	end
end

-- PAY AND POWER-UPS -----------------------------------------------------------
function Z.pay(plr, coins)
	if os.clock() < Z.double then coins *= 2 end
	Data.coins(plr, coins)
	Net.Push:FireClient(plr, "Coins", coins)
end

local powers = {
	harvest = { "Full Basket: ammo refilled", Color3.fromRGB(110, 220, 110) },
	reaper = { "Reaper's Hour: one-hit kills", Color3.fromRGB(255, 80, 70) },
	double = { "Double Coins", Color3.fromRGB(255, 210, 60) },
	nova = { "Nova Seed", Color3.fromRGB(120, 200, 255) },
	mend = { "Carpenter's Blessing: gates repaired", Color3.fromRGB(230, 170, 100) },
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
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = orb.Color, 18, 3
	light.Parent = orb
	orb.Parent = workspace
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
function Z.refill() end -- set by Combat

-- SPAWN, DAMAGE, DEATH ---------------------------------------------------------
function Z.spawn(kind: string, day: number, gateIndex: number)
	local def = C.Zombies[kind]
	local dir = C.Gates[gateIndex].dir
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local pos = dir * (C.WallRadius + math.random(70, 95)) + side * math.random(-26, 26)
	nextId += 1
	local root = Instance.new("Part")
	root.Name = tostring(nextId)
	root.Size = Vector3.new(2, 2, 2)
	root.Transparency, root.Anchored = 1, true
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root:SetAttribute("Kind", kind)
	root:SetAttribute("HP", 1)
	root.CFrame = CFrame.lookAlong(pos + Vector3.new(0, C.Ground, 0), -dir)
	local hp = def.hp * C.hpScale(day) * (def.boss and (1 + (#Players:GetPlayers() - 1) * 0.6) or 1)
	local z = {
		id = nextId, kind = kind, def = def, hp = hp, max = hp, pos = pos + Vector3.new(0, C.Ground, 0), root = root, face = -dir,
		gate = gateIndex, lane = math.random(-10, 10), stage = "walk", next = 0, slow = 1, slowUntil = 0, burnUntil = 0, burn = 0,
		speed = def.speed * (0.9 + math.random() * 0.25) * (1 + math.min(day, 15) * 0.015), summon = os.clock() + 12,
	}
	Z.alive[tostring(nextId)] = z
	Z.count += 1
	root.Parent = folder
	return z
end

function Z.damage(z, amount: number, plr, opt)
	if z.dead then return end
	if os.clock() < Z.insta and not z.def.boss and not opt.dot then amount = 1e6 end
	z.hp -= amount
	z.root:SetAttribute("HP", math.max(0, z.hp / z.max))
	if z.hp > 0 then return end
	z.dead = true
	Z.alive[tostring(z.id)] = nil
	Z.count -= 1
	State:SetAttribute("Left", (State:GetAttribute("Left") or 1) - 1)
	z.root:SetAttribute("Dead", true)
	game:GetService("Debris"):AddItem(z.root, 2.5)
	if plr and plr.Parent then
		local p = Data.get(plr)
		if p then p.kills += 1 end
		Z.pay(plr, z.def.coins * (opt.head and 1.5 or 1))
	else
		for _, other in Players:GetPlayers() do Data.coins(other, math.ceil(z.def.coins * 0.5)) end
	end
	if z.def.boss then
		for _, other in Players:GetPlayers() do Data.give(other, "sunstone", 5) end
		Data.toast(nil, "The Harvest King falls! Everyone found 5 Sunstones", "good")
	elseif math.random() < 0.035 and flat(z.pos).Magnitude < C.WallRadius - 5 then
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

-- BRAINS --------------------------------------------------------------------------
local function hurtTree(n)
	State:SetAttribute("TreeHP", math.max(0, State:GetAttribute("TreeHP") - n))
end

local function think(z, dt, now, people)
	local def = z.def
	if z.burnUntil > now then Z.damage(z, z.burn * dt, nil, { dot = true }) if z.dead then return end end
	local speed = z.speed * (z.slowUntil > now and z.slow or 1)
	local goal, reach, strike
	local dir = C.Gates[z.gate].dir
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local here = flat(z.pos)
	if z.stage == "walk" then
		local gate = Z.gates[z.gate]
		goal = dir * (C.WallRadius + 1) + side * z.lane
		if gate.planks > 0 then
			reach, strike = 4, function() hitGate(gate, def.damage * (z.kind == "brute" and 2 or 1)) end
		elseif here:Dot(dir) < C.WallRadius + 3 then
			z.stage = "in"
		end
	end
	if z.stage == "in" then
		local best = 40
		if z.pos.Magnitude < C.TreeRadius + 6 then best = 18 end
		for _, p in people do
			local d = flat(p.pos - z.pos).Magnitude
			if d < best and math.abs(p.pos.Y - z.pos.Y) < 11 then
				best, goal = d, flat(p.pos)
				reach, strike = def.reach, function()
					if def.ranged then Net.Fx:FireAllClients("Spit", z.pos + Vector3.new(0, 4, 0), p.pos) end
					p.hum:TakeDamage(def.damage)
					p.plr:SetAttribute("HitAt", now)
					Net.Fx:FireClient(p.plr, "Hurt", z.pos)
				end
			end
		end
		if not goal and Z.turrets then
			local t = Z.turrets.nearest(z.pos, def.ranged and 34 or 13)
			if t then
				goal, reach = flat(t.pos), def.reach + 2
				strike = function()
					if def.ranged then Net.Fx:FireAllClients("Spit", z.pos + Vector3.new(0, 4, 0), t.pos) end
					Z.turrets.hurt(t, def.damage)
				end
			end
		end
		if not goal then
			goal, reach = Vector3.zero, C.TreeRadius + (def.ranged and 20 or def.reach - 4)
			strike = function()
				if def.ranged then Net.Fx:FireAllClients("Spit", z.pos + Vector3.new(0, 4, 0), Vector3.new(0, 24, 0)) end
				hurtTree(def.damage)
			end
		end
	end
	if def.boss and now > z.summon and z.stage == "in" then
		z.summon = now + 14
		Net.Fx:FireAllClients("Slam", z.pos, 18)
		for _ = 1, 3 do
			local m = Z.spawn("shambler", State:GetAttribute("Day"), z.gate)
			m.pos = z.pos + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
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
		if dist > 0.1 then z.face = to.Unit end
		if now >= z.next then
			z.next = now + def.rate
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
		if z.stage == "in" then
			for _, o in C.Obstacles do
				local gap = here - Vector3.new(o[1], 0, o[2])
				local d = gap.Magnitude
				if d < o[3] + 3 and d > 0.05 then
					local out = gap.Unit
					local tangent = Vector3.new(-out.Z, 0, out.X)
					if tangent:Dot(to) < 0 then tangent = -tangent end
					move = tangent + out * math.clamp((o[3] + 3 - d) * 0.5, 0, 2)
				end
			end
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
	if z.root:GetAttribute("Attacking") ~= attacking then z.root:SetAttribute("Attacking", attacking) end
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

local function pick(day, wave)
	local pool = {}
	for kind, d in C.Zombies do
		if not d.boss and day >= (d.from or 1) then
			local w = ({ shambler = 10, runner = 3 + day * 0.3, spitter = 2 + day * 0.15, brute = 0.6 + day * 0.12 })[kind]
			for _ = 1, math.ceil(w) do table.insert(pool, kind) end
		end
	end
	return pool[math.random(#pool)]
end

-- Runs a whole night. Returns true if the tree survived.
function Z.runNight(day: number): boolean
	local waves = C.waves(day)
	State:SetAttribute("Waves", waves)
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
	for wave = 1, waves do
		State:SetAttribute("Wave", wave)
		local total = C.waveSize(day, wave, math.max(1, #Players:GetPlayers()))
		local boss = day % C.BossEvery == 0 and wave == waves
		State:SetAttribute("Left", total + (boss and 1 or 0))
		-- early nights open one or two lanes, later nights open all four
		local lanes = { 1, 2, 3, 4 }
		for i = 4, 2, -1 do local j = math.random(i) lanes[i], lanes[j] = lanes[j], lanes[i] end
		local open = math.clamp(1 + math.floor(day / 2) + (wave > 2 and 1 or 0), 1, 4)
		local names = {}
		for i = 1, open do table.insert(names, C.Gates[lanes[i]].name) end
		State:SetAttribute("Lanes", table.concat(names, ", "))
		for _, g in Z.gates do g.repairs = {} end
		Net.Push:FireAllClients("Wave", wave, waves, names, boss)
		task.wait(4)
		if boss then Z.spawn("king", day, lanes[1]) end
		local left = total
		while left > 0 and not lost do
			if Z.count < C.MaxAlive then
				Z.spawn(pick(day, wave), day, lanes[math.random(open)])
				left -= 1
			end
			task.wait(math.max(0.35, 1.5 - day * 0.07))
			lost = State:GetAttribute("TreeHP") <= 0
		end
		while Z.count > 0 and not lost do
			task.wait(0.3)
			lost = State:GetAttribute("TreeHP") <= 0
		end
		if lost then break end
		if wave < waves then
			Net.Push:FireAllClients("WaveClear", wave)
			task.wait(7)
		end
	end
	running = false
	for _, z in table.clone(Z.alive) do
		z.dead = true
		z.root:SetAttribute("Dead", true)
		game:GetService("Debris"):AddItem(z.root, 2.5)
	end
	Z.alive, Z.count = {}, 0
	return not lost
end

return Z
