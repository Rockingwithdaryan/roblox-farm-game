-- Editor helper: places the farm, the giant tree, every building and all of nature.
-- Run BuildTerrain first if the landscape changed. Re-run this after changing Assets, Places or Builder:
-- require(game.ServerStorage.Tools.BuildMap:Clone())()
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local A = RS.Assets
local V, rgb, M, CF, rad = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.new, math.rad

return function()
	local B = require(SS.Tools.Builder:Clone())
	local C = require(RS.Shared.Config:Clone())
	local P = require(RS.Shared.Places:Clone())
	local T = workspace.Terrain
	local rng = Random.new(11)
	local part = B.part
	local ghost = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	local function folder(p, n)
		local f = p:FindFirstChild(n)
		if f then f:Destroy() end
		f = Instance.new("Folder")
		f.Name, f.Parent = n, p
		return f
	end
	B.makeFurniture()
	for _, a in A:GetChildren() do if not a:GetAttribute("KeepPivot") then a.WorldPivot = CFrame.new() a.WorldPivot = (a:GetBoundingBox()) end end
	local farm, map = folder(workspace, "Farm"), folder(workspace, "Map")
	folder(workspace, "Zombies")
	folder(workspace, "Npcs")
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { T }
	local function ground(x, z)
		local r = workspace:Raycast(V(x, 470, z), V(0, -600, 0), rp)
		if r then return r.Position.Y, r.Material, r.Normal end
		return 0, M.Water, V(0, 1, 0)
	end
	local function put(p, key, x, z, yaw, scale, collide, sink, y)
		local c = A[key]:Clone()
		if scale and scale ~= 1 then c:ScaleTo(c:GetScale() * scale) end
		local _, s = c:GetBoundingBox()
		y = y or ground(x, z)
		c:PivotTo(CF(x, y + s.Y / 2 - (sink or 0), z) * CFrame.Angles(0, yaw or 0, 0))
		for _, d in c:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide = true, collide ~= false end end
		c.Parent = p
		return c, s
	end
	local function facing(x, z, tx, tz) return math.atan2(x - tx, z - tz) end
	local function lamp(p, x, z, y)
		local l, s = put(p, "D_LANTERN", x, z, 0, 1.5, true, 0, y)
		B.light(part(l, "Glow", V(0.5, 0.5, 0.5), CF(l:GetPivot().Position + V(0, s.Y * 0.36, 0)), nil, nil, nil, ghost), rgb(255, 200, 120), 44, 1.3)
	end
	local function streak(p, a, b, w, y)
		local d = b - a
		part(p, "Path", V(w, 0.5, d.Magnitude), CFrame.lookAt((a + b) / 2, b) + V(0, y, 0), rgb(172, 160, 146), M.Cobblestone)
	end

	-- THE HEART TREE: one huge trunk with blossom growing wherever a branch is found
	local tree = Instance.new("Model")
	tree.Name, tree.ModelStreamingMode = "HeartTree", Enum.ModelStreamingMode.Persistent
	tree.Parent = farm
	local trunk = put(tree, "HT_TRUNK", 0, 0, 0, 1.32, true, 15, 2)
	trunk.Name = "Trunk"
	local tp = RaycastParams.new()
	tp.FilterType, tp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { trunk }
	task.wait()
	local blooms, vines, sparks = Instance.new("Model"), Instance.new("Model"), Instance.new("Model")
	blooms.Name, vines.Name, sparks.Name = "Blossom", "Vines", "Sparks"
	local glow = { rgb(255, 170, 214), rgb(255, 205, 232), rgb(255, 140, 200) }
	local function soft(m) for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end end
	local tips = {}
	for i = 1, 2200 do
		-- aim inward from a big sphere around the crown
		local u = (i - 0.5) / 2200
		local y, a = 1 - u * 1.6, i * 2.39996
		local r = math.sqrt(math.max(0, 1 - y * y))
		local from = V(0, 150, 0) + V(math.cos(a) * r, y, math.sin(a) * r) * 220
		local hit = workspace:Raycast(from, (V(0, 135, 0) - from).Unit * 200, tp)
		if hit and hit.Position.Y > 50 and V(hit.Position.X, 0, hit.Position.Z).Magnitude > 34 then
			local ok = true
			for _, q in tips do if (q - hit.Position).Magnitude < 14.5 then ok = false break end end
			if ok then table.insert(tips, hit.Position) end
		end
	end
	for i, at in tips do
		local out = (at - V(0, 130, 0)).Unit
		local b = A.HT_BLOOM:Clone()
		b:ScaleTo(b:GetScale() * rng:NextNumber(0.75, 1.35) * (at.Y < 85 and 0.7 or 1))
		b:PivotTo(CF(at + out * 3 + V(0, 3, 0)) * CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber() * 6.28, rng:NextNumber(-0.35, 0.35)))
		soft(b)
		b.Parent = blooms
		if i % 3 == 0 and at.Y < 215 then
			local v = A.HT_VINE:Clone()
			v:ScaleTo(v:GetScale() * rng:NextNumber(1.8, 3.2))
			local _, s = v:GetBoundingBox()
			v:PivotTo(CF(at + out * 6 - V(0, s.Y * 0.45, 0)) * CFrame.Angles(0, rng:NextNumber() * 6.28, 0))
			soft(v)
			v.Parent = vines
		end
		-- glowing petals tucked into the blossom, and strings of light below it
		for _ = 1, 5 do
			local d = V(rng:NextNumber(-1, 1), rng:NextNumber(-0.3, 1), rng:NextNumber(-1, 1)).Unit
			part(sparks, "Petal", V(0.7, 2.4, 2.4), CF(at + out * 3 + V(0, 3, 0) + d * rng:NextNumber(11, 16)) * CFrame.Angles(rng:NextNumber() * 6, rng:NextNumber() * 6, 0), glow[rng:NextInteger(1, 3)], M.Neon, "Ball", { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		end
		if i % 2 == 0 then
			local len = rng:NextNumber(10, 26)
			part(sparks, "Thread", V(0.18, len, 0.18), CF(at - V(0, len / 2, 0)), rgb(255, 196, 226), M.Neon, nil, { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 0.45 })
			part(sparks, "Bead", V(1.5, 1.5, 1.5), CF(at - V(0, len, 0)), rgb(255, 226, 160), M.Neon, "Ball", { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		end
		if i % 5 == 0 then
			local e = part(sparks, "Glow", V(26, 6, 26), CF(at + out * 20), nil, nil, nil, ghost)
			B.light(e, rgb(255, 160, 210), 60, 1.5)
			local pe = Instance.new("ParticleEmitter")
			pe.Name, pe.Texture = "Petals", "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color, pe.LightEmission, pe.Size = ColorSequence.new(rgb(255, 176, 214), rgb(255, 220, 236)), 0.6, NumberSequence.new(1.1)
			pe.Squash = NumberSequence.new(-0.6)
			pe.Rate, pe.Lifetime, pe.Speed, pe.SpreadAngle = 1.6, NumberRange.new(14, 20), NumberRange.new(1, 3), Vector2.new(60, 60)
			pe.EmissionDirection, pe.Acceleration, pe.Drag = Enum.NormalId.Bottom, V(0.5, -0.9, 0.3), 0.1
			pe.Rotation, pe.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
			pe.Parent = e
		end
	end
	blooms.Parent, vines.Parent, sparks.Parent = tree, tree, tree
	-- glowing veins climb the trunk
	for i = 0, 6 do
		local a, last = i / 7 * 6.28, nil
		for y = 8, 108, 6 do
			a += rng:NextNumber(-0.05, 0.2)
			local dir = V(math.cos(a), 0, math.sin(a))
			local hit = workspace:Raycast(V(0, y, 0) + dir * 80, -dir * 80, tp)
			local at = hit and hit.Position
			if at and last and (at - last).Magnitude < 16 then
				part(sparks, "Vein", V(0.7, 0.7, (at - last).Magnitude + 0.6), CFrame.lookAt((at + last) / 2, at), rgb(255, 150, 210), M.Neon, nil, { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
			end
			last = at
		end
	end
	task.wait()

	-- THE PLANTER: a round stone wall that holds the tree's soil, on a paved circle
	do
		local pl = Instance.new("Model")
		pl.Name, pl.ModelStreamingMode = "Planter", Enum.ModelStreamingMode.Persistent
		local r2 = Random.new(5)
		local R0, up = C.PlanterRadius, CFrame.Angles(0, 0, rad(90))
		local noHit = { CanCollide = false, CanQuery = false, CanTouch = false }
		part(pl, "Paving", V(0.5, R0 * 2 + 26, R0 * 2 + 26), CF(0, 1.95, 0) * up, rgb(150, 144, 138), M.Cobblestone, "Cylinder")
		part(pl, "PavingEdge", V(0.5, R0 * 2 + 30, R0 * 2 + 30), CF(0, 1.88, 0) * up, rgb(112, 108, 112), M.Slate, "Cylinder")
		part(pl, "Soil", V(4, R0 * 2 - 5, R0 * 2 - 5), CF(0, 3.4, 0) * up, rgb(92, 64, 46), M.Ground, "Cylinder")
		part(pl, "Moss", V(4, R0 * 2 - 22, R0 * 2 - 22), CF(0, 3.55, 0) * up, rgb(92, 134, 62), M.LeafyGrass, "Cylinder")
		-- two uneven courses of blocks under a smooth cap
		local n, step = 44, 6.28319 / 44
		for i = 0, n - 1 do
			for c = 0, 1 do
				local a = (i + c * 0.5) * step
				local shade = r2:NextNumber(-10, 10)
				local cf = CFrame.lookAt(V(math.cos(a) * (R0 - 2), 0, math.sin(a) * (R0 - 2)), V(0, 0, 0))
				part(pl, "Block", V(step * R0 - r2:NextNumber(0.1, 0.5), 2.3, 3.4 + r2:NextNumber(0, 0.7)), cf * CF(0, 2.9 + c * 2.25, 0) * CFrame.Angles(0, r2:NextNumber(-0.02, 0.02), 0), rgb(138 + shade, 134 + shade, 130 + shade), M.Slate)
			end
			local a = (i + 0.25) * step
			part(pl, "Cap", V(step * R0 + 0.35, 1, 5), CFrame.lookAt(V(math.cos(a) * (R0 - 2.1), 6.7, math.sin(a) * (R0 - 2.1)), V(0, 6.7, 0)), rgb(190, 184, 172), M.Limestone)
		end
		-- pillars with rune lights, clear of the four paths
		for i = 0, 7 do
			local a = (i + 0.5) * math.pi / 4
			local cf = CFrame.lookAt(V(math.cos(a) * (R0 - 1.8), 2, math.sin(a) * (R0 - 1.8)), V(0, 2, 0))
			part(pl, "Pillar", V(6, 8, 6), cf * CF(0, 4, 0), rgb(116, 112, 110), M.Slate)
			part(pl, "PillarCap", V(7.4, 1.2, 7.4), cf * CF(0, 8.5, 0), rgb(190, 184, 172), M.Limestone)
			part(pl, "Rune", V(1.6, 3.6, 0.3), cf * CF(0, 4.4, 3.1), rgb(255, 150, 210), M.Neon, nil, noHit)
			B.light(part(pl, "Orb", V(3.2, 3.2, 3.2), cf * CF(0, 11, 0), rgb(255, 190, 224), M.Neon, "Ball", noHit), rgb(255, 200, 220), 26, 0.6)
		end
		-- planting between the roots
		local tr = RaycastParams.new()
		tr.FilterType, tr.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { trunk }
		for i = 1, 90 do
			local a, r = r2:NextNumber() * 6.28, r2:NextNumber(46, 62)
			local x, z = math.cos(a) * r, math.sin(a) * r
			if not workspace:Raycast(V(x, 40, z), V(0, -36, 0), tr) then
				if i % 5 == 0 then put(pl, i % 10 == 0 and "N_BUSH" or "N_ROCK", x, z, r2:NextNumber() * 6, r2:NextNumber(0.35, 0.6), false, 0.4, 5.4)
				else
					local h = r2:NextNumber(1, 2.4)
					local c = ({ rgb(255, 170, 214), rgb(255, 240, 246), rgb(255, 214, 120), rgb(200, 160, 255) })[r2:NextInteger(1, 4)]
					part(pl, "Stem", V(0.2, h, 0.2), CF(x, 5.4 + h / 2, z), rgb(84, 130, 60), M.SmoothPlastic, nil, noHit)
					part(pl, "Flower", V(1, 0.6, 1), CF(x, 5.5 + h, z) * CFrame.Angles(r2:NextNumber(-0.3, 0.3), 0, r2:NextNumber(-0.3, 0.3)), c, M.SmoothPlastic, "Ball", noHit)
				end
			end
		end
		-- keeps people off the tree. Shots pass through, and zombies are moved by the server so it never stops them
		part(pl, "Keepout", V(120, R0 * 2 + 1.6, R0 * 2 + 1.6), CF(0, 58, 0) * up, nil, nil, "Cylinder", { Transparency = 1, CanQuery = false, CanTouch = false, CastShadow = false })
		pl.Parent = farm
		-- the paths carry on to the paving
		for _, g in { { 1, 0 }, { -1, 0 }, { 0, -1 } } do
			for d = 86, 114, 7 do for _, s in { -5, 0, 5 } do part(farm, "PathStone", V(5 + r2:NextNumber(), 0.4, 5), CF(g[1] * d + g[2] * s, 2.05, g[2] * d + g[1] * s) * CFrame.Angles(0, r2:NextNumber() * 6, 0), rgb(158, 150, 140), M.Cobblestone) end end
		end
	end
	task.wait()

	-- FARM
	local keep = Instance.new("Model")
	keep.Name, keep.ModelStreamingMode = "Dome", Enum.ModelStreamingMode.Persistent
	local R = C.WallRadius
	part(keep, "Barrier", V(1, 1, 1) * (R * 2 + 12), CF(0, 2, 0), rgb(255, 190, 224), M.ForceField, "Ball", { Transparency = 0.3, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	B.light(part(keep, "TreeGlow", V(1, 1, 1), CF(0, 60, 0), nil, nil, nil, ghost), rgb(255, 180, 215), 60, 2)
	keep.Parent = farm
	local wall = folder(farm, "Hedge")
	local open = math.deg(math.asin(21 / R))
	for q = 0, 3 do
		for i = 0, 27 do
			local a = rad(q * 90 + open + (i + 0.5) * (90 - open * 2) / 28)
			local p = V(math.cos(a) * R, 0, math.sin(a) * R)
			local cf = CFrame.lookAt(p, V(0, 0, 0))
			part(wall, "Hedge", V(17, 14, 6), cf * CF(0, 9.4, 0), rgb(66 + (i % 3) * 8, 122 + (i % 2) * 8, 56), M.Grass)
			part(wall, "Base", V(17, 3, 7.4), cf * CF(0, 3, 0), rgb(138, 136, 140), M.Cobblestone)
			if i % 3 == 1 then part(wall, "Rune", V(2, 4, 0.4), cf * CF(0, 8, -3.2), rgb(255, 170, 214), M.Neon) end
		end
	end
	local gates = folder(farm, "Gates")
	for _, g in C.Gates do
		local mo = Instance.new("Model")
		mo.Name = g.name
		local cf = CFrame.lookAlong(g.dir * R, g.dir)
		for _, x in { -18, 18 } do
			part(mo, "Pillar", V(7, 27, 8), cf * CF(x, 14, 0), rgb(150, 148, 152), M.Cobblestone)
			part(mo, "Cap", V(8.6, 1.8, 9.6), cf * CF(x, 28, 0), rgb(118, 116, 122), M.Slate)
			B.light(part(mo, "Flame", V(2.6, 3.6, 2.6), cf * CF(x, 30.6, 0), rgb(255, 180, 80), M.Neon), rgb(255, 180, 90), 56, 1.8)
		end
		part(mo, "Beam", V(38, 2.6, 4), cf * CF(0, 25, 0), rgb(98, 64, 42), M.Wood)
		for i = 1, 6 do part(mo, "Plank" .. i, V(30, 2.1, 0.9), cf * CF(0, 1.6 + i * 2.5, (i % 2 - 0.5) * 1) * CFrame.Angles(0, 0, rad((i * 37 % 7) - 3)), rgb(150 + i * 4, 104, 64), M.WoodPlanks, nil, { Transparency = 1, CanCollide = false, CanQuery = false }) end
		part(mo, "Blocker", V(29, 26, 2), cf * CF(0, 14, 0), nil, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		mo.Parent = gates
	end
	local spots = folder(farm, "Spots")
	local function spot(n, x, z, reach, y) part(spots, n, V(1, 1, 1), CF(x, y or 5, z), nil, nil, nil, ghost):SetAttribute("Reach", reach) end
	put(farm, "P_BIN", 108, -88, facing(108, -88, 40, -40), 1.5, true, 0, 2) spot("Bin", 108, -88, 15)
	put(farm, "P_WORKBENCH", -112, -92, facing(-112, -92, -40, -40), 1.5, true, 0, 2) spot("Bench", -112, -92, 15)
	put(farm, "P_CRATE", -80, -80, facing(-80, -80, -100, -100), 1.3, true, 0, 2) spot("Crate", -80, -80, 12)
	put(farm, "P_AMMO", -80, 80, 0, 1.3, true, 0, 2) spot("Ammo", -80, 80, 12)
	local bell = Instance.new("Model")
	bell.Name = "DuskBell"
	for _, x in { -3.4, 3.4 } do part(bell, "Post", V(1, 14, 1), CF(80 + x, 9, -80), rgb(98, 64, 42), M.Wood) end
	part(bell, "Top", V(9, 1.2, 1.8), CF(80, 16, -80), rgb(98, 64, 42), M.Wood)
	part(bell, "Bell", V(4.2, 4, 4), CF(80, 12.6, -80) * CFrame.Angles(0, 0, rad(90)), rgb(214, 166, 72), M.Metal, "Cylinder")
	part(bell, "Lip", V(0.6, 5.2, 5.2), CF(80, 10.4, -80) * CFrame.Angles(0, 0, rad(90)), rgb(190, 140, 56), M.Metal, "Cylinder")
	bell.Parent = farm
	spot("Bell", 80, -80, 12)
	-- the altar: offerings by day, the Sunburst by night
	part(farm, "AltarBase", V(1.4, 13, 13), CF(0, 2.6, 102) * CFrame.Angles(0, 0, rad(90)), rgb(132, 128, 138), M.Slate, "Cylinder")
	part(farm, "Altar", V(3.4, 6, 6), CF(0, 5, 102) * CFrame.Angles(0, 0, rad(90)), rgb(158, 152, 160), M.Cobblestone, "Cylinder")
	B.light(part(farm, "AltarFire", V(3, 3, 3), CF(0, 8.4, 102), rgb(255, 170, 214), M.Neon, "Ball"), rgb(255, 160, 210), 36, 2)
	spot("Tree", 0, 102, 14, 6)
	-- the mixing cauldron: a pot of light on a stone ring, under an arch hung with the five tier colours
	do
		local mx, mz = -104, 44
		local mo = Instance.new("Model")
		mo.Name = "Mixer"
		local cf = CF(mx, 2, mz) * CFrame.Angles(0, facing(mx, mz, 0, 0), 0)
		local flat, iron = CFrame.Angles(0, 0, rad(90)), rgb(62, 58, 74)
		local noHit = { CanCollide = false, CanQuery = false, CanTouch = false }
		part(mo, "Step", V(0.8, 17, 17), cf * CF(0, 0.3, 0) * flat, rgb(132, 128, 138), M.Slate, "Cylinder")
		part(mo, "Hearth", V(1.4, 10, 10), cf * CF(0, 1.2, 0) * flat, rgb(158, 152, 160), M.Cobblestone, "Cylinder")
		part(mo, "Embers", V(0.5, 7, 7), cf * CF(0, 1.9, 0) * flat, rgb(255, 130, 60), M.Neon, "Cylinder", noHit)
		part(mo, "Pot", V(4.6, 7.4, 7.4), cf * CF(0, 4.4, 0) * flat, iron, M.Metal, "Cylinder")
		part(mo, "Belly", V(2.6, 8.2, 8.2), cf * CF(0, 4.2, 0) * flat, iron, M.Metal, "Cylinder")
		part(mo, "Lip", V(0.7, 8.4, 8.4), cf * CF(0, 6.8, 0) * flat, rgb(214, 166, 72), M.Metal, "Cylinder")
		local brew = part(mo, "Brew", V(0.3, 6.9, 6.9), cf * CF(0, 7.1, 0) * flat, rgb(190, 110, 255), M.Neon, "Cylinder", noHit)
		B.light(brew, rgb(200, 130, 255), 26, 2)
		local pe = Instance.new("ParticleEmitter")
		pe.Texture, pe.LightEmission, pe.Rate = "rbxasset://textures/particles/sparkles_main.dds", 0.8, 14
		pe.Color, pe.Size = ColorSequence.new(rgb(220, 150, 255), rgb(255, 190, 224)), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		pe.Lifetime, pe.Speed, pe.SpreadAngle, pe.EmissionDirection, pe.Parent = NumberRange.new(1, 2), NumberRange.new(3, 6), Vector2.new(20, 20), Enum.NormalId.Right, brew
		for _, x in { -7, 7 } do
			part(mo, "Post", V(1.5, 14, 1.5), cf * CF(x, 7, 2.5), rgb(98, 64, 42), M.Wood)
			part(mo, "Foot", V(2.6, 1.6, 2.6), cf * CF(x, 1.2, 2.5), rgb(158, 152, 160), M.Cobblestone)
		end
		part(mo, "Beam", V(18, 1.5, 1.9), cf * CF(0, 14.4, 2.5), rgb(112, 74, 48), M.Wood)
		for i, t in C.Tiers do
			local x = (i - 3) * 2.7
			part(mo, "Cord", V(0.15, 1.6, 0.15), cf * CF(x, 13, 2.5), rgb(70, 42, 28), M.Fabric, nil, noHit)
			part(mo, "Gem", V(1.5, 1.5, 1.5), cf * CF(x, 11.6, 2.5) * CFrame.Angles(rad(45), 0, rad(35)), t.color, M.Neon, nil, noHit)
		end
		mo.Parent = farm
		spot("Mixer", mx, mz, 15, 9)
	end
	local ex, ez = C.Fields.east.x + 48, C.Fields.east.z + 36
	spot("EastField", ex, C.Fields.east.z - 8, 16)
	for _, f in C.Fields do
		local w, d = f.cols * C.TileSize, f.rows * C.TileSize
		T:FillBlock(CF(f.x + w / 2, -4, f.z + d / 2), V(w + 2, 8, d + 2), M.Ground)
		for _, z in { f.z - 4, f.z + d + 4 } do
			for x = 0, w, 8 do
				if math.abs(x - w / 2) > 7 then
					part(farm, "FencePost", V(1, 5, 1), CF(f.x + x, 4, z), rgb(150, 102, 62), M.Wood)
					if x < w and math.abs(x + 4 - w / 2) > 7 then for _, y in { 3.8, 5.6 } do part(farm, "Rail", V(8, 0.5, 0.4), CF(f.x + x + 4, y, z), rgb(170, 120, 76), M.Wood, nil, { CanCollide = false }) end end
				end
			end
		end
	end
	local weeds = Instance.new("Model")
	weeds.Name, weeds.Parent = "EastWeeds", farm
	for i = 1, 40 do put(weeds, i % 4 == 0 and "N_ROCK" or "N_BUSH", ex + rng:NextNumber(-44, 44), ez + rng:NextNumber(-32, 32), rng:NextNumber() * 6, 0.7 + rng:NextNumber() * 0.7, true, 0.3, 2) end
	for _, g in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		for d = 120, 280, 56 do for _, s in { -17, 17 } do lamp(farm, g[1] * d + g[2] * s, g[2] * d + g[1] * s, 2) end end
		for d = 118, 296, 7 do for _, s in { -5, 0, 5 } do part(farm, "PathStone", V(5 + rng:NextNumber(), 0.4, 5), CF(g[1] * d + g[2] * s + rng:NextNumber(-0.8, 0.8), 2.05, g[2] * d + g[1] * s + rng:NextNumber(-0.8, 0.8)) * CFrame.Angles(0, rng:NextNumber() * 6, 0), rgb(158, 150, 140), M.Cobblestone) end end
	end
	-- the player's house: later levels wait in ServerStorage
	local old = SS:FindFirstChild("HouseLevels")
	if old then old:Destroy() end
	local levels = Instance.new("Folder")
	levels.Name, levels.Parent = "HouseLevels", SS
	local house = B.house(farm, C)
	T:FillBlock(C.House.cf * CF(0, -6, 0), V(142, 8, 56), M.Ground)
	for i = 2, 4 do house["Level" .. i].Parent = levels end
	streak(farm, V(132, 0, -98), V(132, 0, -14), 10, 2.02)
	task.wait()

	-- BUILDINGS
	local town = folder(map, "Town")
	for i, b in P.Buildings do
		local cf = P.cf(b)
		T:FillBlock(cf * CF(0, -6, 0), V(b.w + 4, 8, b.d + 4), M.Ground)
		B.building(map.Town, b, cf)
		if i % 3 == 0 then task.wait() end
	end
	local cx, cz = P.Town.X, 0
	part(town, "Plaza", V(1, 190, 190), CF(cx, 7.75, cz) * CFrame.Angles(0, 0, rad(90)), rgb(176, 164, 148), M.Cobblestone, "Cylinder")
	put(town, "D_FOUNTAIN", cx, cz, 0, 3.6, true, 0, 8.2)
	streak(town, V(cx - 340, 0, 0), V(cx - 90, 0, 0), 22, 7.95)
	for _, b in P.Buildings do
		if b.fx == cx then
			local door = (P.cf(b) * CF(0, 0, -b.d / 2 - 5)).Position
			local to = V(cx - b.x, 0, -b.z)
			if math.abs(b.x - cx + 262) < 1 then streak(town, V(door.X, 0, door.Z), V(b.x + 30, 0, 0), 9, 7.98)
			else streak(town, V(door.X, 0, door.Z), V(b.x, 0, b.z) + to.Unit * (to.Magnitude - 92), 12, 7.98 + (b.w % 7) * 0.01) end
		end
	end
	for i = 0, 5 do local a = i / 6 * 6.28 + 0.5 put(town, "P_STALL", cx + math.cos(a) * 62, math.sin(a) * 62, facing(math.cos(a), math.sin(a), 0, 0), 1.4, true, 0, 8.25) end
	for i = 0, 9 do local a = i / 10 * 6.28 lamp(town, cx + math.cos(a) * 88, math.sin(a) * 88, 8.25) put(town, "D_BENCH", cx + math.cos(a + 0.3) * 40, math.sin(a + 0.3) * 40, facing(math.cos(a + 0.3), math.sin(a + 0.3), 0, 0), 1.3, true, 0, 8.25) end
	for x = -320, -110, 42 do for _, z in { -17, 17 } do lamp(town, cx + x, z) end end
	for _, t in { { -60, -110 }, { 78, -105 }, { -75, 112 }, { 88, 95 }, { -205, -160 }, { -210, 165 }, { 220, -95 }, { 240, 110 }, { 0, -245 }, { 5, 250 }, { -170, -245 }, { 180, 260 }, { 190, -250 } } do
		put(town, "N_OAK", cx + t[1], t[2], rng:NextNumber() * 6, 1.7 + rng:NextNumber() * 0.6, false, 1)
		part(town, "Trunk", V(24, 5, 5), CF(cx + t[1], 18, t[2]) * CFrame.Angles(0, 0, rad(90)), nil, nil, "Cylinder", { Transparency = 1, CastShadow = false })
	end
	local rx, rz = 410, 960
	part(town, "Plaza", V(1, 64, 64), CF(rx, 7.75, rz) * CFrame.Angles(0, 0, rad(90)), rgb(176, 164, 148), M.Cobblestone, "Cylinder")
	put(town, "D_FOUNTAIN", rx, rz, 0, 1.8, true, 0, 8.2)
	for i = 0, 4 do local a = i / 5 * 6.28 lamp(town, rx + math.cos(a) * 30, rz + math.sin(a) * 30, 8.25) end
	task.wait()

	-- ROADS, BRIDGE, DOCK
	for _, s in P.Signs do
		local y = ground(s.x, s.z)
		part(map, "SignPost", V(1.4, 13, 1.4), CF(s.x, y + 6, s.z), rgb(98, 64, 42), M.Wood)
		B.sign(map, s.text, CFrame.lookAt(V(s.x, y + 10.4, s.z), V(0, y + 10.4, 0)), 15, 3.6)
	end
	local br = Instance.new("Model")
	br.Name = "Bridge"
	do
		local x0, x1, n = 646, 796, 50
		local y0, y1 = (ground(x0, 0)), (ground(x1, 0))
		local step = (x1 - x0) / n
		for i = 0, n - 1 do
			local u = (i + 0.5) / n
			local x, y = x0 + (x1 - x0) * u, y0 + (y1 - y0) * u + math.sin(u * math.pi) * 6
			part(br, "Deck", V(step + 0.3, 1, 26), CF(x, y - 0.3, 0) * CFrame.Angles(0, 0, rad((i % 3 - 1) * 0.5)), rgb(150 + (i % 3) * 8, 106, 68), M.WoodPlanks)
			for _, z in { -12.4, 12.4 } do
				if i % 4 == 0 then part(br, "Post", V(1.4, 7, 1.4), CF(x, y + 3, z), rgb(98, 64, 42), M.Wood) end
				part(br, "Rail", V(step + 0.5, 0.7, 0.7), CF(x, y + 5.4, z), rgb(120, 80, 50), M.Wood)
			end
			if i % 12 == 6 then for _, z in { -11, 11 } do part(br, "Leg", V(3, 34, 3), CF(x, y - 17, z), rgb(98, 64, 42), M.Wood) end end
		end
		br.Parent = map
	end
	local marks = folder(map, "Landmarks")
	town.Windmill.Parent = marks
	town.crypt.Parent = marks
	-- the old ruins: a broken ring of columns you can walk through
	do
		local x0, y, g = -1270, ground(-1270, 0), rgb(168, 162, 152)
		part(marks, "Dais", V(2, 150, 150), CF(x0, y - 0.6, 0) * CFrame.Angles(0, 0, rad(90)), rgb(140, 136, 130), M.Cobblestone, "Cylinder")
		part(marks, "Dais", V(2, 60, 60), CF(x0, y + 0.8, 0) * CFrame.Angles(0, 0, rad(90)), rgb(156, 150, 142), M.Cobblestone, "Cylinder")
		local tall = {}
		for i = 0, 13 do
			local a = i / 14 * 6.283
			local h = i % 4 == 2 and rng:NextNumber(12, 20) or 44
			tall[i] = h == 44
			local p = V(x0 + math.cos(a) * 62, y, math.sin(a) * 62)
			part(marks, "Column", V(h, 7, 7), CF(p + V(0, h / 2, 0)) * CFrame.Angles(0, 0, rad(90)), g, M.Limestone, "Cylinder")
			part(marks, "Plinth", V(10, 3, 10), CFrame.lookAt(p + V(0, 1.4, 0), V(x0, y + 1.4, 0)), g, M.Limestone)
			if h == 44 then part(marks, "Capital", V(10, 3, 10), CFrame.lookAt(p + V(0, h, 0), V(x0, y + h, 0)), g, M.Limestone) end
		end
		for i = 0, 13 do if tall[i] and tall[(i + 1) % 14] then
			local a, b = i / 14 * 6.283, (i + 1) / 14 * 6.283
			local p, q = V(x0 + math.cos(a) * 62, y + 47, math.sin(a) * 62), V(x0 + math.cos(b) * 62, y + 47, math.sin(b) * 62)
			part(marks, "Lintel", V(7, 4, (q - p).Magnitude + 5), CFrame.lookAt((p + q) / 2, q), g, M.Limestone)
		end end
		for i = 1, 14 do local a, r = rng:NextNumber() * 6.28, rng:NextNumber(34, 78) part(marks, "Rubble", V(rng:NextNumber(3, 9), rng:NextNumber(2, 6), rng:NextNumber(3, 8)), CF(x0 + math.cos(a) * r, y + 1, math.sin(a) * r) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber() * 6, rng:NextNumber(-0.4, 0.4)), g, M.Limestone) end
		put(marks, "B_RUIN", x0 - 4, 0, facing(x0, 0, 0, 0), 1.2, true, 1, y + 1.8)
	end
	for _ = 1, 110 do
		local a, r = rng:NextNumber() * 6.28, rng:NextNumber(30, 185)
		local x, z = math.cos(a) * r, 1270 + math.sin(a) * r
		if (math.abs(x) > 14 or z > 1370) and not (math.abs(x) < 38 and z > 1272 and z < 1366) then put(marks, "P_GRAVE", x, z, math.pi + rng:NextNumber(-0.2, 0.2), 1.1 + rng:NextNumber() * 0.7, true, 0.4) end
	end
	for i = 1, 80 do
		local a, r = rng:NextNumber() * 6.28, rng:NextNumber(34, 175)
		local x, z = math.cos(a) * r, -1270 + math.sin(a) * r
		if math.abs(x) > 16 or z < -1270 then
			local c = put(marks, "N_CRYSTAL", x, z, rng:NextNumber() * 6, 0.7 + rng:NextNumber() ^ 2 * 4, true, 1)
			if i % 4 == 0 then B.light(c:FindFirstChildWhichIsA("BasePart", true), rgb(130, 150, 255), 50, 1.6) end
		end
	end
	-- the elder grove: one oak far older than the rest
	do
		local y = ground(-850, 850)
		put(marks, "N_OAK", -850, 850, 0, 6, false, 5)
		part(marks, "Trunk", V(70, 16, 16), CF(-850, y + 34, 850) * CFrame.Angles(0, 0, rad(90)), nil, nil, "Cylinder", { Transparency = 1, CastShadow = false })
		for i = 0, 11 do local a = i / 12 * 6.283 local x, z = -850 + math.cos(a) * 62, 850 + math.sin(a) * 62 part(marks, "StandingStone", V(6, rng:NextNumber(10, 19), 4), CFrame.lookAt(V(x, ground(x, z) + 6, z), V(-850, ground(x, z) + 6, 850)) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1)), rgb(120, 126, 122), M.Slate) end
	end
	for i = 0, 17 do
		part(marks, "Dock", V(5.2, 0.8, 14), CF(476 + i * 5, 2.6, 960), rgb(150 + (i % 3) * 8, 106, 68), M.WoodPlanks)
		if i % 4 == 1 then for _, z in { 953.6, 966.4 } do part(marks, "Pile", V(1.6, 22, 1.6), CF(476 + i * 5, -4, z), rgb(98, 64, 42), M.Wood) end end
	end
	task.wait()

	-- NATURE
	local nat = folder(map, "Nature")
	local clear = { { 0, 0, 345 }, { P.Town.X, 0, 372 }, { 0, 1270, 200 }, { 0, -1270, 190 }, { -1270, 0, 100 }, { 430, -760, 50 }, { 385, 965, 125 }, { -850, 850, 85 } }
	local function free(x, z)
		for _, c in clear do if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < c[3] ^ 2 then return false end end
		local y, mat, nrm = ground(x, z)
		if y < 2.2 or y > 190 or nrm.Y < 0.72 or mat == M.Water or mat == M.Sand then return false end
		for _, o in { { 15, 0 }, { -15, 0 }, { 0, 15 }, { 0, -15 } } do local _, m2 = ground(x + o[1], z + o[2]) if m2 == M.Ground then return false end end
		return true
	end
	local placed = 0
	local function scatter(key, count, fn, smin, smax, trunkR)
		local done, tries = 0, 0
		while done < count and tries < count * 12 do
			tries += 1
			local x, z = fn()
			if free(x, z) then
				local s = smin + rng:NextNumber() ^ 1.6 * (smax - smin)
				local c = put(nat, key, x, z, rng:NextNumber() * 6.28, s, key == "N_ROCK", 1)
				if trunkR then part(c, "Trunk", V(24, trunkR * 2 * s, trunkR * 2 * s), CF(x, (ground(x, z)) + 11, z) * CFrame.Angles(0, 0, rad(90)), nil, nil, "Cylinder", { Transparency = 1, CastShadow = false }) end
				done += 1
				placed += 1
				if placed % 50 == 0 then task.wait() end
			end
		end
	end
	local E = 1760
	local function any() return rng:NextNumber(-E, E), rng:NextNumber(-E, E) end
	local function west() return rng:NextNumber(-E, -480), rng:NextNumber(-E, E) end
	scatter("N_PINE", 620, west, 1.5, 3.4, 1.3)
	scatter("N_OAK", 170, west, 1.5, 2.9, 1.6)
	scatter("N_OAK", 330, any, 1.4, 2.8, 1.6)
	scatter("N_PINE", 230, any, 1.5, 3.2, 1.3)
	scatter("N_ROCK", 260, any, 0.8, 4)
	scatter("N_BUSH", 300, any, 1, 2)
	for _ = 1, 60 do
		local a, r = rng:NextNumber() * 6.28, rng:NextNumber(120, 250)
		local x, z = math.cos(a) * r, 1270 + math.sin(a) * r
		if math.abs(x) > 26 then put(nat, "N_DEADTREE", x, z, rng:NextNumber() * 6, 1.3 + rng:NextNumber() * 1.2, false, 1) end
	end

	-- FORAGE AND CHESTS
	local fs = folder(map, "ForageSpots")
	local function fsp(kind, n, fn)
		local k, t = 0, 0
		while k < n and t < n * 20 do
			t += 1
			local x, z = fn()
			local y, mat, nrm = ground(x, z)
			if y > 2 and y < 190 and nrm.Y > 0.7 and mat ~= M.Water and x * x + z * z > 340 ^ 2 and (x - P.Town.X) ^ 2 + z * z > 350 ^ 2 then
				part(fs, kind, V(1, 1, 1), CF(x, y, z), nil, nil, nil, ghost):SetAttribute("Kind", kind)
				k += 1
			end
		end
	end
	local function ring(x0, z0, r0, r1) return function() local a, r = rng:NextNumber() * 6.28, rng:NextNumber(r0, r1) return x0 + math.cos(a) * r, z0 + math.sin(a) * r end end
	fsp("berry", 60, west) fsp("berry", 40, any) fsp("berry", 14, ring(0, 0, 345, 520))
	fsp("glowcap", 40, ring(0, -1270, 30, 210)) fsp("glowcap", 14, ring(-850, 850, 20, 100))
	fsp("moonpetal", 20, ring(0, 1270, 60, 210)) fsp("moonpetal", 22, ring(760, 960, 300, 380))
	fsp("sunstone", 16, ring(-1270, 0, 20, 110)) fsp("sunstone", 18, ring(430, -760, 40, 220))
	local ch = folder(map, "Chests")
	for i, p in { { -1270, 40 }, { 0, -1400 }, { 0, 1345, 6 }, { 438, -748, 17 }, { 553, 960, 3 }, { -1250, -1200 }, { -1400, 1300 }, { 1400, -1000 }, { 1300, 1150 }, { -850, 815 }, { P.Town.X + 335, 60 }, { -600, -520 } } do
		local c = put(ch, "P_CHEST", p[1], p[2], facing(p[1], p[2], 0, 0), 1.4, true, 0.2, p[3])
		c.Name = "Chest" .. i
		B.light(c:FindFirstChildWhichIsA("BasePart", true), rgb(255, 210, 110), 22, 1.6)
	end

	-- a small copy of the tree for menus
	local icon = Instance.new("Model")
	icon.Name = "HEARTTREE"
	local it = A.HT_TRUNK:Clone()
	it:PivotTo(CF(0, 0, 0))
	it.Parent = icon
	for i, at in tips do if i % 5 == 0 then local b = A.HT_BLOOM:Clone() b:ScaleTo(b:GetScale() * 1.7) b:PivotTo(CF((at - V(0, 118, 0)) / 1.32)) b.Parent = icon end end
	icon:ScaleTo(0.3)
	if A:FindFirstChild("HEARTTREE") then A.HEARTTREE:Destroy() end
	icon.WorldPivot = (icon:GetBoundingBox())
	icon.Parent = A

	local sp = workspace:FindFirstChild("SpawnLocation") or Instance.new("SpawnLocation")
	sp.Size, sp.CFrame = V(12, 0.4, 12), CFrame.lookAlong(V(0, 2.1, 140), V(0, 0, -1))
	sp.Anchored, sp.Transparency, sp.CanCollide, sp.Neutral, sp.Duration = true, 1, false, true, 0
	for _, d in sp:GetChildren() do d:Destroy() end
	sp.Parent = workspace
	local n = 0
	for _, d in workspace:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	return "parts " .. n .. ", nature " .. placed .. ", blossom clusters " .. #tips
end
