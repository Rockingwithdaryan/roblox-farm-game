-- Editor helper: the farm beside the arena's east gate. Its fence, soil, roads, lamps and camp, and the wrecks that stand in the arena.
-- The buildings, fields and tools themselves come from BuildMap, at the places in Config and Places.
-- BuildMap runs it. To redo only this: require(game.ServerStorage.Tools.Homestead:Clone()).build()
local RS = game:GetService("ReplicatedStorage")
local V, CF, rgb, M, A = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local rad = math.rad
local H = {}
local R = require(game.ServerStorage.Tools.Ruins:Clone())
local part = R.part
local WOOD, IRON, RUST = rgb(104, 82, 62), rgb(92, 94, 98), rgb(122, 74, 48)
local side = A(0, 0, rad(90))

-- nothing wild grows or lies about inside the yard
function H.clear()
	local C = require(RS.Shared.Config:Clone())
	local n = 0
	for _, name in { "Nature", "Wasteland", "ForageSpots" } do
		local f = workspace.Map:FindFirstChild(name)
		for _, d in f and f:GetChildren() or {} do
			local at = d:IsA("Model") and d:GetPivot().Position or d:IsA("BasePart") and d.Position
			if at and C.inYard(at, 16) and at.Z < -30 then d:Destroy() n += 1 end
		end
	end
	return n
end

function H.build()
	local C = require(RS.Shared.Config:Clone())
	local P = require(RS.Shared.Places:Clone())
	local T, map = workspace.Terrain, workspace.Map
	local y = C.Yard
	H.clear()
	if map:FindFirstChild("Homestead") then map.Homestead:Destroy() end
	local p = Instance.new("Folder")
	p.Name = "Homestead"
	local rng = Random.new(12)
	-- bare soil under the fields and floors, so no grass pokes through
	for _, f in C.Fields do
		local w, d = f.cols * C.TileSize, f.rows * C.TileSize
		T:FillBlock(CF(f.x + w / 2, -4, f.z + d / 2), V(w + 2, 8, d + 2), M.Ground)
	end
	T:FillBlock(C.House.cf * CF(0, -6, 0), V(142, 8, 56), M.Ground)
	for _, b in P.Buildings do if b.id == "barn" or b.id == "keeper" then T:FillBlock(P.cf(b) * CF(0, -6, 0), V(b.w + 4, 8, b.d + 4), M.Ground) end end

	-- roads: in from the main road, around the plaza and to every door
	local roads = Instance.new("Folder")
	roads.Name, roads.Parent = "Roads", p
	R.road(roads, V(425, 1.98, -10), V(425, 1.98, -166), 14)
	R.road(roads, V(404, 1.95, -190), V(350, 1.95, -190), 11)
	R.road(roads, V(350, 1.93, -184), V(350, 1.93, -250), 13)
	R.road(roads, V(446, 1.95, -188), V(499, 1.95, -186), 10)
	R.road(roads, V(470, 1.93, -194), V(470, 1.93, -254), 11)

	-- a fence of posts, rails and whatever scrap was lying around. Rails don't block, so nobody gets stuck
	local fence = Instance.new("Folder")
	fence.Name, fence.Parent = "Fence", p
	local function run(a, b)
		local d = b - a
		local n = math.floor(d.Magnitude / 10 + 0.5)
		for i = 0, n do
			local at = a + d * (i / n)
			part(fence, V(1.2, 6.4, 1.2), CF(at + V(0, 2.6, 0)) * A(rng:NextNumber(-0.05, 0.05), 0, rng:NextNumber(-0.05, 0.05)), WOOD, M.Wood)
			if i < n then
				local cf = CFrame.lookAt(at + d * (0.5 / n), b)
				if rng:NextNumber() < 0.3 then
					part(fence, V(0.35, rng:NextNumber(4.4, 6), d.Magnitude / n - 0.6), cf * CF(0, 2.8, 0) * A(0, 0, rng:NextNumber(-0.06, 0.06)), ({ RUST, IRON, rgb(112, 104, 84), rgb(88, 100, 92) })[rng:NextInteger(1, 4)], rng:NextNumber() < 0.6 and M.CorrodedMetal or M.DiamondPlate)
				else
					for _, h in { 1.9, 3.9 } do part(fence, V(0.4, 0.6, d.Magnitude / n), cf * CF(0, h, 0) * A(rng:NextNumber(-0.02, 0.02), 0, 0), rgb(138, 108, 78), M.Wood, nil, { CanCollide = false }) end
				end
			end
		end
	end
	run(V(y.x0, 2, y.z1), V(405, 2, y.z1)) run(V(445, 2, y.z1), V(y.x1, 2, y.z1))
	run(V(y.x0, 2, y.z0), V(y.x1, 2, y.z0))
	run(V(y.x0, 2, y.z0), V(y.x0, 2, y.z1)) run(V(y.x1, 2, y.z0), V(y.x1, 2, y.z1))

	for _, q in { { 413, -58 }, { 437, -58 }, { 415, -139 }, { 436, -139 }, { 374, -181 }, { 488, -177 }, { 460, -247 }, { 481, -247 }, { 336, -247 }, { 365, -247 }, { 322, -56 }, { 540, -140 } } do
		local l = RS.Assets.D_LANTERN:Clone()
		l:ScaleTo(l:GetScale() * 1.5)
		local _, s = l:GetBoundingBox()
		l:PivotTo(CF(q[1], 2 + s.Y / 2, q[2]))
		for _, d in l:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide = true, true end end
		local g = part(l, V(0.5, 0.5, 0.5), CF(l:GetPivot().Position + V(0, s.Y * 0.36, 0)), WOOD, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = rgb(255, 200, 120), 44, 1.3, g
		l.Parent = p
	end

	-- the camp beside the east field
	for _, q in { { 553, -78, 80, rgb(84, 104, 78) }, { 554, -126, 100, rgb(150, 92, 52) } } do
		local t = CF(q[1], 2, q[2]) * A(0, rad(q[3]), 0)
		for _, s in { -1, 1 } do part(p, V(0.4, 11, 14), t * CF(s * 3.9, 4.2, 0) * A(0, 0, rad(s * 46)), q[4], M.Fabric) end
		part(p, V(13, 0.2, 14), t * CF(0, 0.1, 0), rgb(92, 82, 66), M.Fabric)
	end
	R.drum(p, CF(551, 2, -101), true)
	for i, q in { { 546, -97 }, { 556, -98 }, { 550, -108 } } do part(p, V(5, 1.7, 1.7), CF(q[1], 2.85, q[2]) * A(0, rad(i * 62), 0), WOOD, M.Wood, "Cylinder") end
	for _, q in { { 541, -84, 12 }, { 561, -140, 60 }, { 323, -238, 30 }, { 389, -254, 8 } } do
		part(p, V(4, 3.4, 4), CF(q[1], 3.7, q[2]) * A(0, rad(q[3]), 0), rgb(118, 92, 62), M.WoodPlanks)
		part(p, V(2.6, 2.2, 2.6), CF(q[1] + 0.4, 6.5, q[2]) * A(0, rad(q[3] + 25), 0), rgb(96, 104, 72), M.WoodPlanks)
	end
	R.asset(p, "PR_Tank", CF(552, 2, -238))
	R.asset(p, "PR_Salvage", CF(326, 2, -222) * A(0, 0.6, 0))
	R.tires(p, CF(322, 2, -206), 4)

	-- signs on the road between the two areas
	R.sign(p, CFrame.lookAlong(V(330, 2, -21), V(1, 0, 0)), "HEART TREE ARENA", rgb(140, 62, 92), 15)
	R.sign(p, CFrame.lookAlong(V(268, 2, -22), V(-1, 0, 0)), "FARM\nTHROUGH THE GATE", rgb(76, 92, 70), 15)

	-- the arena: one wreck between each pair of roads. Config.Obstacles steers the zombies around them
	for i, q in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
		local at = CF(q[1] * 172, 2, q[2] * 172) * A(0, rad(i * 70 + 20), 0)
		R.car(p, at, ({ "Rusted Sedan", "Burnt-out Wagon", "Wrecked Taxi", "Stripped Coupe" })[i])
		R.tires(p, at * CF(7.5, 0, 3), 3)
	end
	p.Parent = map
	return #p:GetDescendants()
end
return H
