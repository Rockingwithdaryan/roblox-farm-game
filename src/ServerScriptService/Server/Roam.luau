-- Zombies that haunt the ruined places by day. Clear a place and it leaves a crate. They come back the next morning.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local P = require(RS.Shared.Places)
local Data = require(script.Parent.Data)
local Z = require(script.Parent.Zombies)
local W = require(script.Parent.Combat)
local State, Net = RS.State, RS.Net
local V = Vector3.new

local Roam = { packs = {}, done = {} } -- done: the places cleared today
local solid = RaycastParams.new()
solid.FilterType, solid.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map, workspace.Terrain }
local land = RaycastParams.new()
land.FilterType, land.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
local around = OverlapParams.new()
around.FilterType, around.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map }
local function flat(v: Vector3) return V(v.X, 0, v.Z) end

-- Somewhere open on the ground inside a place.
local function spot(p, wide: number?): Vector3?
	wide = wide or 5 -- how much room it needs
	for _ = 1, 30 do
		local a, d = math.random() * math.pi * 2, math.sqrt(math.random()) * math.min(p.r, 210) * 0.85
		local x, z = p.x + math.cos(a) * d, p.z + math.sin(a) * d
		local r = workspace:Raycast(V(x, 400, z), V(0, -500, 0), land)
		if r and r.Material ~= Enum.Material.Water and #workspace:GetPartBoundsInBox(CFrame.new(r.Position + V(0, 5.5, 0)), V(wide, 7, wide), around) == 0 then
			local floor = workspace:Raycast(r.Position + V(0, 3, 0), V(0, -6, 0), solid)
			return floor and floor.Position or r.Position
		end
	end
	return nil
end

-- Scenes: the first zombies of a place stand like this until something wakes them. They remember what they used to do.
local SCENES = {}
do
	local rows, queue = {}, {}
	for row = 0, 1 do for i = 0, 5 do table.insert(rows, V(-1105 + i * 12 + row * 6, 8, -1213 - row * 6)) end end
	SCENES.drivein = { at = rows, look = V(0, 0, 1), most = 6 } -- in rows before the screen
	for i = 0, 7 do table.insert(queue, V(656.5 + i % 2 * 11, 8, -926 - i // 2 * 4.5)) end
	SCENES.store = { at = queue, look = V(0, 0, 1), most = 7 } -- waiting at the checkouts
end
local function wake(p)
	local day, d = State:GetAttribute("Day"), C.Ruins[p.danger]
	local pack = { place = p, left = 0, list = {} }
	Roam.packs[p.id] = pack
	if Roam.done[p.id] then pack.clear = true return end
	local kinds = {}
	for _, k in d.kinds do if day + 2 >= (C.Zombies[k].from or 1) then table.insert(kinds, k) end end
	-- the first morning is for learning, so the places are quieter
	local easy = day <= 1
	for _ = 1, easy and d.first or d.count do
		local scene, at = SCENES[p.id], nil
		if scene and pack.left < scene.most then
			local s = scene.at[pack.left + 1]
			local floor = workspace:Raycast(s, V(0, -12, 0), solid)
			at = floor and floor.Position
		else scene = nil end
		at = at or spot(p)
		if at then
			local z = Z.make(kinds[math.random(#kinds)], day, at, CFrame.Angles(0, math.random() * 6, 0).LookVector, easy and 1 or d.hp)
			z.root:SetAttribute("Ruin", true) -- Client.Puppets outlines it in red
			if not easy then z.damage *= d.hurt z.speed *= 1.1 end
			z.home, z.stage, z.wait = at, "roam", 0
			if scene then z.still, z.face = scene.look, scene.look z.root.CFrame = CFrame.lookAlong(z.pos, scene.look) end
			pack.left += 1
			table.insert(pack.list, z)
			z.roam = function(_, plr)
				pack.left -= 1
				if plr and math.random() < 0.3 then W.scavenge(plr) end
				if pack.left > 0 then return end
				pack.clear = true
				Roam.done[p.id] = true
				for _, q in Z.people() do
					if (flat(q.pos) - V(p.x, 0, p.z)).Magnitude < p.r + 80 then
						Data.note(q.plr, "clear", p.id)
						Net.Push:FireClient(q.plr, "Cleared", p.name)
					end
				end
				for i, id in d.crates do Z.drop(z.pos + V((i - 1) * 6, 0, 0), id) end
			end
		end
	end
end

-- A shot zombie knows who did it: it goes after them from any distance, and so does everything close by.
function Z.hunt(z, plr)
	local untilThen = os.clock() + 25
	z.hunter, z.huntUntil = plr, untilThen
	for _, o in Z.alive do
		if o ~= z and o.roam and not o.def.prop and not o.def.mini and (o.pos - z.pos).Magnitude < 38 and (o.huntUntil or 0) < os.clock() then o.hunter, o.huntUntil = plr, untilThen end
	end
end

-- A way round walls, asked for only when something stands between a zombie and its goal, and never more than a few at a time.
local Paths = game:GetService("PathfindingService")
local asking = 0
local function ask(z, goal: Vector3, now: number)
	if asking >= 4 or now < (z.pathNext or 0) then return end
	z.pathNext = now + 1.4 + math.random() * 0.6
	asking += 1
	task.spawn(function()
		local wide = z.def.mini and 4 or 2
		local path = Paths:CreatePath({ AgentRadius = wide, AgentHeight = z.def.mini and 9 or 5, AgentCanJump = false, WaypointSpacing = 6 })
		local from = z.pos + V(0, 1, 0)
		local ok = pcall(function() path:ComputeAsync(from, V(goal.X, z.goalY or z.pos.Y, goal.Z)) end)
		asking -= 1
		if z.dead or not ok or path.Status ~= Enum.PathStatus.Success then return end
		z.path, z.pathAt, z.pathGoal = path:GetWaypoints(), 2, goal
	end)
end
-- nothing solid between two points, at knee and at chest height
local function clear(from: Vector3, to: Vector3): boolean
	for _, up in { 1.6, 4 } do if workspace:Raycast(from + V(0, up, 0), to - from, solid) then return false end end
	return true
end

local function step(z, dt, now, people)
	local def = z.def
	local mini = def.mini
	if z.burnUntil > now then Z.damage(z, z.burn * dt, nil, { dot = true, turret = z.burnBy }) if z.dead then return end end
	if Z.fuse(z, now, people) then return end
	if mini and Z.titan(z, now, people) then return end
	local best, prey = (z.madUntil or 0) > now and 110 or mini and 70 or 52, nil
	local roof = z.pos.Y
	for _, q in people do
		local d = (q.pos - z.pos).Magnitude
		if d < best and math.abs(q.pos.Y - roof) < 14 and (flat(q.pos) - flat(z.home)).Magnitude < 120 then best, prey = d, q end
	end
	local goal, speed = nil, z.speed
	if not prey and (z.huntUntil or 0) > now then
		for _, q in people do
			local d = (q.pos - z.pos).Magnitude
			if q.plr == z.hunter and d < 320 and (flat(q.pos) - flat(z.home)).Magnitude < 300 then best, prey = d, q end
		end
		if prey then speed *= mini and 1.35 or 1.25 end
	end
	if prey then
		z.still = nil
		goal = flat(prey.pos)
		z.goalY = prey.pos.Y - 2.5
		if z.kind == "screamer" and not z.screamed then
			z.screamed = true
			Net.Fx:FireAllClients("Scream", z.pos)
			for _, o in Z.alive do if o.roam and (o.pos - z.pos).Magnitude < 140 then o.madUntil = now + 12 end end
		end
		if best < def.reach + 1 or def.ranged and best < 34 then
			z.face = (goal - flat(z.pos)).Magnitude > 0.1 and (goal - flat(z.pos)).Unit or z.face
			if now >= z.next then
				z.next = now + def.rate * (z.rage and C.Rage.swing or 1)
				z.root:SetAttribute("Swing", (z.root:GetAttribute("Swing") or 0) + 1)
				task.delay(0.3, function()
					-- stepping back in time dodges the blow
					if z.dead or prey.hum.Health <= 0 or not prey.hum.RootPart then return end
					if def.ranged then Net.Fx:FireAllClients("Spit", z.pos + V(0, 4, 0), prey.pos) elseif flat(prey.hum.RootPart.Position - z.pos).Magnitude > def.reach + 5 then return end
					prey.hum:TakeDamage(z.damage)
					prey.plr:SetAttribute("HitAt", now)
					Net.Fx:FireClient(prey.plr, "Hurt", z.pos)
				end)
			end
			z.root.CFrame = CFrame.lookAlong(z.pos, z.face)
			return
		end
	elseif z.still then return
	else
		-- shuffle about near home. In a hurry they walk there first
		if z.hurry and (flat(z.home) - flat(z.pos)).Magnitude < 14 then z.hurry = nil end
		speed *= z.hurry and 0.85 or 0.35
		if now > z.wait then
			z.wait = now + math.random(4, 9)
			local a = math.random() * math.pi * 2
			z.aim = flat(z.home) + V(math.cos(a), 0, math.sin(a)) * (z.hurry and 0 or math.random(4, 22))
		end
		goal = z.aim
	end
	if not goal then return end
	local to = goal - flat(z.pos)
	if to.Magnitude < 1 then
		-- left alone, they all turn toward the Heart Tree
		local tree = -flat(z.pos)
		if not prey and tree.Magnitude > 1 and z.face:Dot(tree.Unit) < 0.995 then
			local f = z.face:Lerp(tree.Unit, 0.12)
			z.face = f.Magnitude > 0.05 and f.Unit or tree.Unit
			z.root.CFrame = CFrame.lookAlong(z.pos, z.face)
		end
		return
	end
	if not prey then z.path = nil end
	if prey then
		if z.path and ((z.pathGoal - goal).Magnitude > 14 or not z.path[z.pathAt]) then z.path = nil end
		if now > (z.lookNext or 0) then
			z.lookNext = now + 0.4
			local seen = clear(z.pos, z.pos + to.Unit * math.min(to.Magnitude, 40))
			-- hardly moved for two seconds: the straight way doesn't work, whatever it looks like
			if not z.wasAt or (z.wasAt - z.pos).Magnitude > 3 then z.wasAt, z.wasThen = z.pos, now end
			local stuck = now - z.wasThen > 2
			if seen and not stuck then z.path = nil elseif not z.path or stuck then ask(z, goal, now) end
		end
		if z.path then
			local way = z.path[z.pathAt]
			while way and flat(way.Position - z.pos).Magnitude < 2 do z.pathAt += 1 way = z.path[z.pathAt] end
			if way then to = flat(way.Position) - flat(z.pos) end
		end
	end
	local move = to.Unit
	for _, o in Z.alive do
		if o ~= z and o.roam then
			local gap = flat(z.pos) - flat(o.pos)
			if gap.Magnitude < 3.4 and gap.Magnitude > 0.05 then move += gap.Unit * (3.4 - gap.Magnitude) * 0.35 end
		end
	end
	move = move.Magnitude > 0.05 and move.Unit or to.Unit
	-- feel for a way round walls: straight on, then further and further to each side
	local eye, open = z.pos + V(0, 3, 0), nil
	z.hand = z.hand or (z.id % 2 == 0 and 1 or -1)
	for _, turn in { 0, 40, 80, 120, -40, -80, -120 } do
		local dir = CFrame.Angles(0, math.rad(turn * z.hand), 0) * move
		if not workspace:Raycast(eye, dir * (mini and 7 or 3.4), solid) then
			open = dir
			if turn < 0 then z.hand = -z.hand end -- it goes on round the side that was open, instead of back and forth
			break
		end
	end
	if not open then z.wait = 0 return end
	local new = z.pos + open * math.min(speed * dt, to.Magnitude)
	local floor = workspace:Raycast(new + V(0, 4.5, 0), V(0, -14, 0), solid)
	if not floor or floor.Material == Enum.Material.Water or floor.Position.Y - z.pos.Y > 3.2 then z.wait = 0 return end
	z.pos = V(new.X, floor.Position.Y, new.Z)
	z.face = z.face:Lerp(open, 0.4)
	z.root.CFrame = CFrame.lookAlong(z.pos, z.face.Magnitude > 0.05 and z.face.Unit or open)
end

Roam.step, Roam.spot = step, spot
-- the height of the ground near a height that is known
function Roam.floor(at: Vector3, y: number): number
	local r = workspace:Raycast(V(at.X, y + 9, at.Z), V(0, -40, 0), solid)
	return r and r.Position.Y or y
end

function Roam.clear()
	for _, pack in Roam.packs do
		for _, z in pack.list do
			if not z.dead then
				z.dead = true
				Z.alive[tostring(z.id)] = nil
				z.root:Destroy()
			end
		end
	end
	Roam.packs = {}
end

function Roam.start()
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.1)
			local now = os.clock()
			local dt = math.min(now - last, 0.3)
			last = now
			if State:GetAttribute("Phase") == "Day" and State:GetAttribute("Hour") < C.DuskHour - 0.05 then
				local people = Z.people()
				for _, p in P.Points do
					local near = math.huge
					for _, q in people do near = math.min(near, (flat(q.pos) - V(p.x, 0, p.z)).Magnitude) end
					if near < p.r + 110 and not Roam.packs[p.id] then wake(p) end
					local pack = Roam.packs[p.id]
					if pack and not pack.clear and near < p.r + 200 then
						for _, z in pack.list do
							if not z.dead then
								local ok, err = pcall(step, z, dt, now, people)
								if not ok then warn("ruin zombie error", err) end
							end
						end
					end
				end
			end
		end
	end)
end
return Roam
