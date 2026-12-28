-- Editor helper: the second set of places to explore. Every building here can be walked into.
-- ServerStorage.Tools.Sites builds these together with the first ten; names and sizes are in Shared.Places.Points.
local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
local R = require(SS.Tools.Ruins:Clone())
local B = require(SS.Tools.Builder:Clone())
local H = require(SS.Tools.Shells:Clone())
local V, CF, rgb, M, A, rad = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles, math.rad
local part, model, things = R.part, R.model, H.things
local O = {}
O.order = { "suburb", "motel", "store", "heights", "ship", "convoy", "school", "station" }
local side = A(0, 0, rad(90))
local PASS = { CanCollide = false, CastShadow = false }
local IRON, RUST, DARK, CONCRETE, WOOD = rgb(92, 94, 98), rgb(132, 78, 50), rgb(40, 40, 44), rgb(142, 138, 130), rgb(104, 82, 62)
local OLIVE, CREAM, PINK = rgb(84, 90, 62), rgb(206, 200, 182), rgb(244, 150, 190)
local rng = Random.new(88)
local function glow(p, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, bright or 1.2, p
end
local function beam(p, a, b, t, color, mat, props)
	return part(p, V(t, t, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and V(1, 0, 0) or V(0, 1, 0)), color, mat or M.CorrodedMetal, nil, props)
end

-- A flat-roofed hall. front, back, left, right: openings { middle, width, bottom, height, "window"|"door"|"gap" } along each wall.
-- hole: leaves out a corner of the roof
local function hall(p, cf, w, d, h, o)
	local m = model(p, o.name or "Hall")
	o.modern = true
	o.paper = o.paper or CREAM
	part(m, V(w + 3, 2.4, d + 3), cf * CF(0, -0.6, 0), rgb(120, 116, 108), M.Concrete)
	part(m, V(w, 0.5, d), cf * CF(0, 0.75, 0), o.floor or rgb(142, 138, 126), o.floorMat or M.Concrete)
	B.wall(m, cf, -w / 2, -d / 2, w / 2, -d / 2, 1, h, V(0, 0, -1), o.front or {}, o)
	B.wall(m, cf, -w / 2, d / 2, w / 2, d / 2, 1, h, V(0, 0, 1), o.back or {}, o)
	B.wall(m, cf, -w / 2, -d / 2, -w / 2, d / 2, 1, h, V(-1, 0, 0), o.left or {}, o)
	B.wall(m, cf, w / 2, -d / 2, w / 2, d / 2, 1, h, V(1, 0, 0), o.right or {}, o)
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do part(m, V(2, h + 2, 2), cf * CF(x * (w / 2 + 0.4), h / 2 + 1, z * (d / 2 + 0.4)), (o.skin or CONCRETE):Lerp(DARK, 0.3), M.Concrete) end end
	local y = h + 1.5
	if o.hole then
		local hw, hd = o.hole[1], o.hole[2]
		part(m, V(w - hw, 1, d), cf * CF(-hw / 2, y, 0), rgb(96, 92, 86), M.Asphalt)
		part(m, V(hw, 1, d - hd), cf * CF((w - hw) / 2, y, -hd / 2), rgb(96, 92, 86), M.Asphalt)
		part(m, V(hw - 2, 0.8, hd * 0.9), cf * CF((w - hw) / 2 - 2, h * 0.42, (d - hd) / 2) * A(rad(-14), 0, rad(-33)), rgb(110, 104, 96), M.Concrete)
		for i = 0, 4 do beam(m, cf * V(w / 2 - hw, y, d / 2 - hd + i * hd / 5), cf * V(w / 2 - hw + rng:NextNumber(3, 8), y - rng:NextNumber(0, 4), d / 2 - hd + i * hd / 5), 0.35, RUST, nil, PASS) end
		R.rubble(m, cf * CF((w - hw) / 2, 1, (d - hd) / 2), 8)
	else part(m, V(w + 2, 1, d + 2), cf * CF(0, y, 0), rgb(96, 92, 86), M.Asphalt) end
	for _, q in { { 0, -d / 2 - 0.4, w + 2, 0 }, { 0, d / 2 + 0.4, w + 2, 0 }, { -w / 2 - 0.4, 0, d, 90 }, { w / 2 + 0.4, 0, d, 90 } } do
		part(m, V(q[3], 2.4, 1.2), cf * CF(q[1], y + 1.6, q[2]) * A(0, rad(q[4]), 0), o.skin or CONCRETE, M.Concrete)
		part(m, V(q[3] + 0.6, 0.5, 1.8), cf * CF(q[1], y + 3, q[2]) * A(0, rad(q[4]), 0), o.trim or DARK, M.Metal)
	end
	return m
end
local function lot(p, cf, w, d) -- parking lines on old asphalt
	part(p, V(w, 0.8, d), cf * CF(0, -0.1, 0), rgb(80, 77, 74), M.Asphalt)
	local n = math.floor(w / 11)
	for i = 0, n do part(p, V(0.4, 0.06, 15), cf * CF((i - n / 2) * 11, 0.33, d / 2 - 9), rgb(190, 180, 150), M.Concrete, nil, PASS) end
end
local function lampPost(p, cf, h)
	part(p, V(0.8, h, 0.8), cf * CF(0, h / 2, 0), IRON, M.CorrodedMetal)
	for _, s in { -1, 1 } do part(p, V(5, 0.5, 1.4), cf * CF(s * 2.6, h, 0) * A(0, 0, rad(-s * 6)), rgb(70, 72, 74), M.Metal, nil, PASS) end
end
local function tube(p, cf, w, lit)
	local t = part(p, V(w, 0.35, 0.8), cf, lit and rgb(236, 244, 228) or rgb(110, 112, 108), lit and M.Neon or M.Glass, nil, PASS)
	if lit then glow(t, rgb(222, 236, 214), 32, 1.1) end
end

-- MAPLE COURT: a street of family homes --------------------------------------------------
function O.suburb(p, c)
	local x0, z0 = -860, 840
	local y = c.ground(x0, z0)
	c.road(p, V(x0 - 105, 0, z0), V(x0 + 85, 0, z0), 20)
	local function at(dx, dz, yaw) return CF(x0 + dx, c.ground(x0 + dx, z0 + dz), z0 + dz) * A(0, rad(yaw or 0), 0) end
	local homes = { { "RedHouse", -66, 44, 0 }, { "BlueHouse", -8, 44, 0 }, { "RedHouse", 50, 44, 0, rgb(204, 198, 176) }, { "BlueHouse", -66, -44, 180, rgb(105, 122, 64) }, { "RedHouse", 50, -44, 180, rgb(246, 188, 80) } }
	local stash
	for i, q in homes do
		local _, floor, w, d = H.place(p, q[1], at(q[2], q[3], q[4]) * CF(0, 0.1, 0), 1.5, { room = "home", n = i, wall = q[5] and q[5]:Lerp(rgb(120, 104, 84), 0.3) })
		if i == 2 then stash = floor * CF(-w / 2 + 11, 0, d / 2 - 3) end
		-- a path and a mailbox
		local g = at(q[2], q[3], q[4])
		for k = 0, 1 do part(p, V(5, 0.4, 5), g * CF(0, 0.2, -21.6 - k * 5.4), rgb(140, 134, 122), M.Concrete) end
		part(p, V(0.4, 3.4, 0.4), g * CF(5, 1.7, -28), WOOD, M.Wood) part(p, V(1.3, 1.3, 2.2), g * CF(5, 3.8, -28) * A(0, 0, rad(i % 2 == 0 and 14 or -4)), i % 2 == 0 and rgb(150, 60, 48) or rgb(70, 96, 120), M.Metal)
		for k = -4, 4 do if rng:NextNumber() < 0.75 then part(p, V(0.9, 3.6, 0.3), g * CF(-24, 1.6, k * 4) * A(0, rad(90), rad(rng:NextNumber(-12, 12))), rgb(214, 208, 192), M.WoodPlanks, nil, PASS) end end
	end
	R.house(p, at(-8, -46, 180) * CF(0, 0.3, 0), 34, 26) -- the one that burned
	R.drum(p, at(-22, -24), true)
	c.chest("Suburb", stash.Position, 17, stash)
	-- what was left in the street
	R.car(p, c.seat(x0 - 34, z0 + 4, 1.4), "Family Wagon") R.car(p, c.seat(x0 + 28, z0 - 5, 1.9), "Rusted Sedan") R.car(p, c.seat(x0 + 70, z0 + 16, 0.3), "Old Pickup")
	things.sofa(p, at(6, 1, 35) * CF(0, 0.4, 0), rgb(150, 74, 60)) things.crate(p, at(-4, 5, 10) * CF(0, 0.4, 0), 2.6) R.barrier(p, at(-96, 6, 90)) R.barrier(p, at(-96, -6, 80))
	-- a swing set and a paddling pool
	local s = at(24, 78)
	for _, e in { -7, 7 } do beam(p, s * V(e, 0, -3), s * V(e, 10, 0), 0.5, rgb(170, 66, 50), M.Metal) beam(p, s * V(e, 0, 3), s * V(e, 10, 0), 0.5, rgb(170, 66, 50), M.Metal) end
	beam(p, s * V(-7, 10, 0), s * V(7, 10, 0), 0.5, rgb(170, 66, 50), M.Metal)
	for _, e in { -3, 3 } do for _, k in { -0.9, 0.9 } do part(p, V(0.12, e < 0 and 7 or 8.6, 0.12), s * CF(e + k, e < 0 and 6.4 or 5.6, 0), DARK, M.Metal, nil, PASS) end part(p, V(2.4, 0.3, 1.2), s * CF(e, e < 0 and 2.8 or 1.2, 0) * A(0, 0, rad(e < 0 and 0 or 24)), WOOD, M.WoodPlanks) end
	part(p, V(1.6, 9, 9), at(-40, 76) * CF(0, 0.8, 0) * side, rgb(82, 142, 168), M.SmoothPlastic, "Cylinder") part(p, V(1.62, 8, 8), at(-40, 76) * CF(0, 0.82, 0) * side, rgb(86, 92, 62), M.Glass, "Cylinder")
	R.poles(p, { at(-90, 16).Position - V(0, 1, 0), at(-38, 16).Position - V(0, 1, 0), at(20, 16).Position - V(0, 1, 0), at(80, 16).Position - V(0, 1, 0) })
	R.sign(p, at(-92, -18, -90), "MAPLE COURT\nDRIVE SLOWLY", rgb(62, 92, 74), 14)
end

-- THE SUNDOWN MOTEL: six rooms, one still occupied ------------------------------------------
function O.motel(p, c)
	local x, z = -1425, 305
	local cf = CF(x, c.ground(x, z), z) * A(0, rad(-90), 0)
	lot(p, cf * CF(0, 0, -20), 104, 34)
	local front, w, d, n = {}, 102, 26, 6
	for i = 0, n - 1 do
		local a = (i + 0.5) * w / n
		table.insert(front, { a - 3.8, 6, 0, 10, i % 5 == 3 and "gap" or "door" })
		table.insert(front, { a + 3.8, 5.6, 4, 5.4, "window" })
	end
	local m = hall(p, cf * CF(0, 0, 14), w, d, 13, { name = "Motel", wall = "render", skin = rgb(204, 170, 128), trim = rgb(46, 116, 116), door = rgb(46, 116, 116), front = front, paper = rgb(190, 170, 140), floor = rgb(120, 78, 66), floorMat = M.Fabric })
	local f = cf * CF(0, 1, 14)
	for i = 0, n - 1 do
		local r = f * CF(-w / 2 + (i + 0.5) * w / n, 0, 0)
		if i > 0 then part(m, V(0.6, 13, d), r * CF(-w / n / 2, 6.5, 0), rgb(190, 170, 140), M.Plaster) end
		if i == 4 then -- two rooms knocked together, with someone's fort in it
			R.sandbags(m, r * CF(0, 0, -6), 5, 3) things.radio(m, r * CF(4, 0, 6)) things.cot(m, r * CF(-5, 0, 7)) things.map(m, r * CF(2, 6, d / 2 - 0.6)) things.bulb(m, r * CF(0, 13, 0), 28)
		else
			things.bed(m, r * CF(-2, 0, d / 2 - 5.6), H.palette[({ 14, 19, 26, 22, 14, 6 })[i + 1]])
			part(m, V(3, 2.2, 2), r * CF(4, 1.1, d / 2 - 2), WOOD, M.WoodPlanks) part(m, V(0.4, 1.6, 0.4), r * CF(4, 3, d / 2 - 2), IRON, M.Metal, nil, PASS) part(m, V(1.6, 1.4, 1.6), r * CF(4, 4.2, d / 2 - 2), rgb(230, 200, 150), i % 2 == 0 and M.Neon or M.Fabric, nil, PASS)
			part(m, V(4.4, 2.6, 1.8), r * CF(4, 1.3, -4), WOOD, M.WoodPlanks) part(m, V(3.4, 2.4, 1.6), r * CF(4, 3.8, -4) * A(0, rad(180), rad(i == 2 and 12 or 0)), DARK, M.SmoothPlastic)
			if i % 2 == 0 then things.bulb(m, r * CF(0, 13, 0), 24) else R.rubble(m, r * CF(0, 0, 2), 4) end
		end
		-- room numbers
		local s = part(m, V(1.4, 1.4, 0.2), cf * CF(-w / 2 + (i + 0.5) * w / n - 7.2, 8, 14 - d / 2 - 1.2), rgb(46, 116, 116), M.Metal, nil, PASS)
		R.text(s, Enum.NormalId.Front, tostring(i + 1), rgb(246, 236, 206))
	end
	-- the walkway and its roof
	part(m, V(w, 0.7, 7), cf * CF(0, 0.6, -2.8), rgb(140, 134, 122), M.Concrete)
	part(m, V(w + 2, 0.6, 8), cf * CF(0, 12.6, -3) * A(rad(4), 0, 0), rgb(46, 116, 116), M.CorrodedMetal)
	for i = 0, n do part(m, V(0.6, 12, 0.6), cf * CF(-w / 2 + i * w / n, 6.4, -6), rgb(214, 206, 186), M.Metal) end
	-- the empty pool
	local q = cf * CF(-30, 0.2, -58)
	for _, e in { { 0, -10, 34, 2 }, { 0, 10, 34, 2 }, { -16, 0, 2, 20 }, { 16, 0, 2, 20 } } do part(p, V(e[3], 1.8, e[4]), q * CF(e[1], 0.8, e[2]), rgb(196, 190, 174), M.Concrete) end
	part(p, V(31, 0.4, 19), q * CF(0, 0.2, 0), rgb(98, 156, 164), M.SmoothPlastic) part(p, V(14, 0.42, 9), q * CF(5, 0.24, 2), rgb(72, 84, 56), M.Glass, nil, PASS)
	for i = 0, 2 do part(p, V(3, 0.4, 7), q * CF(-10 + i * 7, 1.6, 16) * A(0, rng:NextNumber(-0.4, 0.4), 0), rgb(214, 206, 186), M.WoodPlanks) end
	things.sofa(p, q * CF(6, 0.4, 0) * A(0, 2, 0), rgb(84, 110, 70))
	-- the sign by the road
	local g = cf * CF(44, 0, -46)
	for _, e in { -5, 5 } do part(p, V(1.2, 30, 1.2), g * CF(e, 15, 0), IRON, M.CorrodedMetal) end
	for _, e in { 1, -1 } do
		local b = part(p, V(20, 7, 0.5), g * CF(0, 26, -e * 0.4) * A(0, e == 1 and 0 or math.pi, 0), rgb(168, 74, 50), M.Metal) R.text(b, Enum.NormalId.Front, "SUNDOWN MOTEL", rgb(255, 226, 170))
		local v = part(p, V(13, 3, 0.5), g * CF(0, 20, -e * 0.4) * A(0, e == 1 and 0 or math.pi, 0), rgb(36, 42, 50), M.Metal) R.text(v, Enum.NormalId.Front, "NO VACANCY", rgb(255, 104, 88))
	end
	glow(part(p, V(0.6, 0.6, 0.6), g * CF(0, 23, -2), rgb(255, 120, 90), M.Neon, nil, PASS), rgb(255, 130, 90), 30, 1.2)
	for i, e in { { -36, "Rusted Sedan" }, { -14, "Camper Van" }, { 19, "Old Pickup" }, { 41, "Family Wagon" } } do R.car(p, cf * CF(e[1], 0.3, -14) * A(0, rad(i * 5 - 10), 0), e[2]) end
	R.drum(p, cf * CF(4, 0.3, -20), true)
	c.chest("Motel", (f * CF(-w / 2 + 4.5 * w / n + 3, 0, d / 2 - 3)).Position, 18, f)
end

-- SAVEMORE: the store everyone ran to first --------------------------------------------------
function O.store(p, c)
	local x, z = 650, -935
	local cf = CF(x, c.ground(x, z), z) * A(0, rad(180), 0)
	local w, d, h = 120, 64, 20
	local front = { { 60, 14, 0, 12, "gap" } }
	for _, a in { 14, 28, 42, 78, 92, 106 } do table.insert(front, { a, 11, 2, 10, "window" }) end
	local at = cf * CF(0, 0, 16)
	local m = hall(p, at, w, d, h, { name = "SaveMore", wall = "render", skin = rgb(190, 184, 164), trim = rgb(176, 66, 46), front = front, back = { { 20, 10, 0, 11, "door" } }, hole = { 34, 28 }, paper = rgb(188, 188, 172), floor = rgb(172, 170, 156) })
	local sign = part(m, V(64, 8, 1), at * CF(0, 24, -d / 2 - 1.6) * A(0, 0, rad(-1.6)), rgb(176, 66, 46), M.Metal)
	R.text(sign, Enum.NormalId.Front, "SAVEMORE", rgb(255, 238, 206))
	local f = at * CF(0, 1, 0)
	for i = 0, 5 do -- aisles, one of them pushed over
		local a = f * CF(-46 + i * 14, 0, 4)
		if i == 3 then things.shelf(m, a * CF(0, 1.6, 0) * A(0, rad(90), 0) * A(rad(62), 0, 0), 26, 0.1) R.rubble(m, a * CF(4, 0, 4), 4)
		else for _, e in { -1, 1 } do things.shelf(m, a * CF(e * 1.1, 0, 0) * A(0, rad(90 * e), 0), 30, i == 1 and 0.55 or 0.25) end end
		local s = part(m, V(6, 2, 0.2), f * CF(-46 + i * 14, 13, -13) * A(0, 0, rad(i == 2 and 18 or 0)), rgb(176, 66, 46), M.Metal, nil, PASS)
		R.text(s, Enum.NormalId.Front, ({ "BREAD", "TINS", "DRINKS", "PETS", "TOYS", "SEEDS" })[i + 1], rgb(255, 238, 206))
		tube(m, f * CF(-46 + i * 14, h - 2, 2) * A(0, rad(90), 0), 12, i % 2 == 0)
	end
	for i = 0, 3 do -- checkouts
		local a = f * CF(-34 + i * 11, 0, -22)
		part(m, V(3, 3.2, 9), a * CF(0, 1.6, 0), rgb(120, 116, 106), M.Metal) part(m, V(2.4, 0.2, 7), a * CF(0, 3.3, 0.6), DARK, M.Rubber) part(m, V(1.8, 1.6, 1.4), a * CF(0, 4, -3.4) * A(0, i, 0), rgb(196, 188, 164), M.SmoothPlastic)
		local l = part(m, V(1.6, 1.6, 0.4), a * CF(0, 9, -3), i == 1 and rgb(255, 214, 130) or rgb(90, 88, 82), i == 1 and M.Neon or M.SmoothPlastic, nil, PASS) R.text(l, Enum.NormalId.Front, tostring(i + 1), DARK)
	end
	for i = 0, 7 do -- dead freezers
		local a = f * CF(-55 + i * 7, 0, d / 2 - 2.6)
		part(m, V(6.6, 9, 3), a * CF(0, 4.5, 0), rgb(206, 204, 192), M.Metal) part(m, V(5.6, 7.4, 0.2), a * CF(0, 4.6, -1.6), rgb(120, 160, 166), M.Glass, nil, { CanCollide = false, Transparency = 0.35 })
	end
	lot(p, cf * CF(0, 0.1, -44), 130, 56)
	for _, e in { -40, 40 } do lampPost(p, cf * CF(e, 0.4, -46) * A(0, 0, rad(e / 9)), 24) end
	for i, e in { { -52, -26, 6, "Family Wagon" }, { -30, -25, -8, "Rusted Sedan" }, { 3, -40, 60, "Police Cruiser" }, { 36, -26, 12, "Delivery Van" }, { 52, -56, 130, "City Taxi" } } do R.car(p, cf * CF(e[1], 0.4, e[2]) * A(0, rad(e[3]), 0), e[4]) end
	for i = 0, 8 do -- shopping carts
		local a = cf * CF(rng:NextNumber(-50, 50), 0.4, rng:NextNumber(-60, -20)) * A(0, rng:NextNumber() * 6, 0) * (i % 3 == 0 and A(0, 0, rad(86)) * CF(1.4, 0, 0) or CF())
		for _, e in { -1.1, 1.1 } do part(p, V(0.12, 1.8, 3.4), a * CF(e, 2.4, 0), rgb(168, 170, 170), M.DiamondPlate, nil, { CanCollide = false, Transparency = 0.25 }) end
		part(p, V(2.3, 0.12, 3.4), a * CF(0, 1.6, 0), rgb(168, 170, 170), M.DiamondPlate, nil, PASS) part(p, V(2.4, 0.3, 0.3), a * CF(0, 3.6, 1.9), rgb(176, 66, 46), M.SmoothPlastic, nil, PASS)
	end
	R.sandbags(p, cf * CF(-12, 0.4, -22), 5, 3) R.drum(p, cf * CF(14, 0.4, -24), true) R.barrier(p, cf * CF(20, 0.4, -60) * A(0, 0.4, 0))
	R.asset(p, "PR_BusStop", cf * CF(-20, 0, -78)) c.chest("Store", (f * CF(-50, 0, 23)).Position, 19, f)
end

-- CRANE HEIGHTS: flats that were never finished ---------------------------------------------
function O.heights(p, c)
	local x, z = 1065, -1095
	local cf = CF(x, c.ground(x, z), z)
	local _, top = H.tower(p, cf * CF(0, 0.2, 0), 1.7, {})
	c.chest("Heights", top.Position, 20, top)
	local YEL = rgb(196, 146, 52)
	-- the tower crane
	local k = cf * CF(-52, 0, 12)
	part(p, V(14, 2, 14), k * CF(0, 0.6, 0), CONCRETE, M.Concrete)
	local crane = model(p, "Crane")
	crane.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	for _, a in { -2.4, 2.4 } do for _, b in { -2.4, 2.4 } do part(crane, V(0.7, 150, 0.7), k * CF(a, 75, b), YEL, M.CorrodedMetal) end end
	for i = 0, 18 do for q = 0, 3 do beam(crane, k * (A(0, rad(q * 90), 0) * V(-2.4, i * 8, -2.4)), k * (A(0, rad(q * 90), 0) * V(2.4, i * 8 + 8, -2.4)), 0.35, YEL, M.Metal, PASS) end end
	local j = k * CF(0, 150, 0) * A(0, rad(-24), 0)
	part(crane, V(6, 5, 6), j * CF(0, 1, 0), YEL, M.Metal) part(crane, V(4.4, 5, 4.4), j * CF(4.6, -1, -2), rgb(150, 178, 184), M.Glass, nil, { Transparency = 0.3 })
	for _, e in { -1.6, 1.6 } do part(crane, V(120, 0.6, 0.6), j * CF(40, 4, e), YEL, M.CorrodedMetal) end part(crane, V(120, 0.6, 0.6), j * CF(40, 7.4, 0), YEL, M.CorrodedMetal)
	for i = 0, 23 do for _, e in { -1.6, 1.6 } do beam(crane, j * V(-18 + i * 5, 4, e), j * V(-15.5 + i * 5, 7.4, 0), 0.25, YEL, M.Metal, PASS) end end
	part(crane, V(7, 6, 5), j * CF(-17, 1.4, 0), CONCRETE, M.Concrete)
	part(crane, V(0.25, 60, 0.25), j * CF(74, -26, 0), DARK, M.Metal, nil, PASS)
	for _, e in { -1, 1 } do part(crane, V(26, 1, 1), j * CF(74, -57, e * 1.4) * A(0, 0.5, rad(7)), RUST, M.CorrodedMetal) end
	glow(part(crane, V(1.6, 1.6, 1.6), j * CF(0, 9, 0), rgb(255, 60, 46), M.Neon, "Ball", PASS), rgb(255, 60, 46), 40, 2)
	-- the yard
	local S = require(SS.Tools.Sites:Clone())
	S.container(p, cf * CF(48, 0, 14) * A(0, rad(12), 0), rgb(58, 84, 98)) S.container(p, cf * CF(50, 0, -16) * A(0, rad(94), 0), rgb(150, 110, 52))
	for i = 0, 2 do for r = 0, 2 - i do part(p, V(18, 2.6, 2.6), cf * CF(-46, 1.5 + i * 2.3, -24 + r * 2.8 + i * 1.4), rgb(150, 144, 134), M.Concrete, "Cylinder") end end
	for i = 0, 3 do part(p, V(8, 0.6, 5), cf * CF(34, 0.6 + i * 0.7, -36) * A(0, i * 0.1, 0), rgb(130, 124, 114), M.Concrete) end
	for i = -5, 5 do if math.abs(i) > 1 then local a = CF(x + i * 11, c.ground(x + i * 11, z - 52), z - 52) part(p, V(10.6, 7, 0.3), a * CF(0, 3.4, 0) * A(rad(rng:NextNumber(-10, 10)), 0, 0), i % 2 == 0 and rgb(96, 116, 110) or rgb(140, 110, 78), i % 2 == 0 and M.CorrodedMetal or M.WoodPlanks) end end
	R.sign(p, c.seat(x + 20, z - 60, 0), "CRANE HEIGHTS\nMOVE IN THIS SPRING", rgb(170, 96, 44), 20)
	R.car(p, c.seat(x - 24, z - 62, 1.3), "Site Pickup") R.drum(p, CF(x - 10, c.ground(x - 10, z - 34), z - 34), true) R.sandbags(p, CF(x + 12, c.ground(x + 12, z - 36), z - 36), 4, 2)
end

-- THE MARIGOLD: a cargo ship, a long way from any sea ------------------------------------------
function O.ship(p, c)
	local x, z = 1385, 1405
	local ground = CF(x, c.ground(x, z), z) * A(0, rad(24), 0)
	local s = model(p, "Marigold")
	s.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local cf = ground * CF(0, -1.5, 0) * A(0, 0, rad(3)) -- she leans a little
	local RED, BLACK, DECK = rgb(134, 56, 44), rgb(52, 56, 62), rgb(112, 84, 66)
	local L, W, D = 150, 32, 24 -- length (z), beam and height of the deck
	-- sides in plates. A hole on the +X side is the way into the hold
	for _, e in { -1, 1 } do
		for i = 0, 11 do
			local zz = -L / 2 + 26 + (i + 0.5) * (L - 26) / 12
			local long = (L - 26) / 12
			if not (e == 1 and (i == 5 or i == 6)) then part(s, V(1, 13, long), cf * CF(e * W / 2, 6, zz), RED:Lerp(RUST, rng:NextNumber() * 0.7), M.CorrodedMetal)
			else part(s, V(1, 4, long), cf * CF(e * W / 2, 11, zz) * A(0, 0, rad(rng:NextNumber(4, 12))), RUST, M.CorrodedMetal) end
			part(s, V(1, 14, long), cf * CF(e * W / 2, 19.4, zz), BLACK:Lerp(rgb(84, 72, 64), rng:NextNumber() * 0.6), M.Metal)
			part(s, V(1.3, 0.9, long), cf * CF(e * W / 2, 12.8, zz), rgb(206, 196, 172), M.Metal)
		end
		-- the bow
		local a, b = cf * V(e * W / 2, 13, -L / 2 + 26), cf * V(0, 13, -L / 2 - 12)
		for _, q in { { 13, -7, RED, M.CorrodedMetal }, { 16, 7.4, BLACK, M.Metal } } do part(s, V(1, q[1], (a - b).Magnitude + 1), CFrame.lookAt((a + b) / 2, b, cf.UpVector) * CF(0, q[2], 0), q[3], q[4]) end
		local name = part(s, V(24, 5, 0.3), CFrame.lookAt((a + b) / 2, b, cf.UpVector) * CF(e * 0.8, 8.6, 2) * A(0, -e * math.pi / 2, 0), BLACK, M.Metal, nil, PASS)
		R.text(name, Enum.NormalId.Front, "MARIGOLD", rgb(240, 200, 110))
	end
	part(s, V(W, 27, 1), cf * CF(0, 13, L / 2), RED, M.CorrodedMetal)
	-- hold floor, and the deck with one hatch open above the ramp
	part(s, V(W - 1, 1, L - 26), cf * CF(0, 1.6, 13), rgb(86, 78, 72), M.DiamondPlate)
	part(s, V(W, 1, 60), cf * CF(0, D, 45), DECK, M.WoodPlanks)
	part(s, V(W, 1, 24), cf * CF(0, D, -37), DECK, M.WoodPlanks)
	part(s, V(W - 9, 1, 40), cf * CF(4.5, D, -5), DECK, M.WoodPlanks)
	for i = 0, 7 do local u = i / 8 part(s, V(W * (1 - u) + 1, 1, 5), cf * CF(0, D, -L / 2 + 23.6 - i * 4.75), DECK, M.WoodPlanks) end
	-- the ramp up out of the hold
	local a, b = cf * V(-W / 2 + 5, 1.8, 15), cf * V(-W / 2 + 5, D + 0.2, -25)
	part(s, V(8, 0.8, (b - a).Magnitude + 1), CFrame.lookAt((a + b) / 2, b, cf.UpVector), IRON, M.DiamondPlate)
	part(s, V(0.4, 2.6, 40), cf * CF(-W / 2 + 9.4, D + 1.8, -5), RUST, M.CorrodedMetal)
	-- cargo in the hold, and light coming from somewhere
	local S = require(SS.Tools.Sites:Clone())
	local function box(at, col) S.container(s, at, col) end
	box(cf * CF(8, 2.1, 52), rgb(150, 110, 52)) box(cf * CF(-6, 2.1, 56) * A(0, 0.2, 0), rgb(58, 84, 98)) box(cf * CF(9, 2.1, -30), rgb(104, 98, 62))
	for i, q in { { 6, 22 }, { 10, 24 }, { 8, -14 }, { -2, 36 } } do things.crate(s, cf * CF(q[1], 2.1, q[2]) * A(0, i, 0), 3 + i % 2) end
	things.cot(s, cf * CF(10, 2.1, 4)) things.radio(s, cf * CF(4, 2.1, 30)) R.drum(s, cf * CF(4, 2.1, 6), true)
	for _, zz in { -20, 20, 58 } do things.bulb(s, cf * CF(2, D - 0.5, zz), 34) end
	-- cargo on deck, some of it sliding
	box(cf * CF(6, D + 0.5, 0), rgb(140, 66, 46)) box(cf * CF(6, D + 9.9, 1) * A(0, 0.1, 0), rgb(70, 96, 104)) box(cf * CF(-10, D + 0.5, -40) * A(0, rad(84), 0), rgb(120, 112, 74))
	box(ground * CF(30, -0.6, -34) * A(0, 0.6, rad(8)), rgb(160, 122, 60)) box(ground * CF(38, 0, 26) * A(0, 1.4, 0), rgb(134, 60, 44)) box(ground * CF(-32, -0.4, 10) * A(0, 0.2, rad(-6)), rgb(58, 84, 98))
	-- the bridge, two storeys, open doors
	local br = cf * CF(0, D + 0.5, 56)
	local WHITE = rgb(204, 198, 180)
	for f = 0, 1 do
		local y = f * 11
		for _, e in { -1, 1 } do part(s, V(0.8, 10.4, 26), br * CF(e * 13, y + 5.2, 0), WHITE, M.Metal) end
		part(s, V(26, 10.4, 0.8), br * CF(0, y + 5.2, 13), WHITE, M.Metal)
		if f == 0 then for _, e in { -1, 1 } do part(s, V(9.6, 10.4, 0.8), br * CF(e * 8.2, 5.2, -13), WHITE, M.Metal) end part(s, V(7, 2, 0.8), br * CF(0, 9.4, -13), WHITE, M.Metal)
		else part(s, V(26, 3.6, 0.8), br * CF(0, y + 1.8, -13), WHITE, M.Metal) part(s, V(26, 2, 0.8), br * CF(0, y + 9.4, -13), WHITE, M.Metal) for i = -3, 3 do part(s, V(3.2, 4.8, 0.2), br * CF(i * 3.7, y + 6, -13), rgb(120, 160, 166), M.Glass, nil, { Transparency = 0.45 }) end end
		if f == 0 then -- floor above, with a stair well at the back left
			part(s, V(18, 0.8, 26), br * CF(4, 10.7, 0), WHITE, M.Metal) part(s, V(8, 0.8, 7), br * CF(-9, 10.7, -9.5), WHITE, M.Metal)
			local p0, p1 = br * V(-9, 0, 12), br * V(-9, 11.1, -6)
			part(s, V(5, 0.6, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1, cf.UpVector), IRON, M.DiamondPlate)
		else part(s, V(30, 0.8, 30), br * CF(0, 21.6, 0), rgb(140, 70, 52), M.CorrodedMetal) end
	end
	things.cot(s, br * CF(8, 0, 6)) things.shelf(s, br * CF(4, 0, 11), 8, 0.3) things.bulb(s, br * CF(3, 10.3, 0), 26)
	part(s, V(12, 3.4, 2.4), br * CF(2, 12.8, -10.6), IRON, M.Metal) for i = 0, 5 do part(s, V(0.8, 0.3, 0.4), br * CF(-2.6 + i * 1.8, 14.7, -10.8), i % 3 == 0 and rgb(255, 90, 70) or rgb(110, 230, 150), M.Neon, nil, PASS) end
	part(s, V(0.5, 4, 4), br * CF(-6, 14.6, -9.4) * A(0, rad(90), 0), WOOD, M.Wood, "Cylinder", PASS) things.map(s, br * CF(4, 17, 12.4)) things.bulb(s, br * CF(2, 21.2, 0), 26)
	part(s, V(16, 7, 7), br * CF(0, 30, 6) * side, rgb(200, 144, 58), M.CorrodedMetal, "Cylinder") part(s, V(3, 7.2, 7.2), br * CF(0, 36, 6) * side, DARK, M.Metal, "Cylinder")
	part(s, V(0.7, 34, 0.7), cf * CF(0, D + 17, -48), IRON, M.CorrodedMetal) beam(s, cf * V(0, D + 32, -48), cf * V(0, D + 20, -24), 0.5, IRON)
	-- rails
	for _, e in { -1, 1 } do for i = 0, 12 do part(s, V(0.3, 3, 0.3), cf * CF(e * (W / 2 - 0.2), D + 3.6, -46 + i * 10), WHITE, M.Metal, nil, PASS) end part(s, V(0.3, 0.3, 122), cf * CF(e * (W / 2 - 0.2), D + 5, 13), WHITE, M.Metal, nil, PASS) end
	c.chest("Ship", (br * CF(7, 11.1, 4)).Position, 21, br)
	-- the anchor, and the sand she ploughed up
	for i = 0, 10 do local u = i / 10 part(p, V(1.6, 0.8, 1), ground * CF(-6 - u * 10, 14 * (1 - u) ^ 2, -78 - u * 14) * A(0, i * 0.9, 0.5), DARK, M.Metal, nil, PASS) end
	part(p, V(1.6, 10, 1.6), ground * CF(-18, 1.4, -96) * A(0, 0, rad(70)), DARK, M.CorrodedMetal) part(p, V(9, 1.6, 1.6), ground * CF(-22, 1.2, -97) * A(0, 0.4, 0.2), DARK, M.CorrodedMetal)
	R.rubble(p, ground * CF(20, 0, 12), 8) R.rubble(p, ground * CF(-22, 0, -50), 9)
	local boat = ground * CF(34, 1.2, -4) * A(0, 1, rad(16))
	part(p, V(6, 1, 15), boat, rgb(206, 122, 48), M.SmoothPlastic) for _, e in { -1, 1 } do part(p, V(0.6, 3.4, 15), boat * CF(e * 3.2, 1.4, 0) * A(0, 0, rad(-e * 14)), rgb(206, 122, 48), M.SmoothPlastic) end
	R.sign(p, c.seat(x + 44, z + 6, rad(-80)), "NO WATER\n400 MILES", rgb(120, 74, 50), 14)
end

-- CHECKPOINT NINE: where the army stopped the road ----------------------------------------------
local function truck(p, cf)
	local m = R.car(p, cf, nil)
	m:Destroy()
	m = model(p, "ArmyTruck")
	m.PrimaryPart = part(m, V(9, 1.4, 28), cf * CF(0, 3, 0), DARK, M.Metal)
	part(m, V(9, 6, 7), cf * CF(0, 6.4, -9), OLIVE, M.Metal) part(m, V(8.4, 2.8, 0.3), cf * CF(0, 7.8, -12.6), rgb(30, 36, 38), M.Glass) part(m, V(8, 3.4, 4), cf * CF(0, 5, -14), OLIVE, M.Metal)
	part(m, V(9.4, 0.8, 17), cf * CF(0, 4, 5), WOOD, M.WoodPlanks)
	for i = 0, 3 do for _, e in { -1, 1 } do part(m, V(0.4, 7, 0.4), cf * CF(e * 4.6, 7.8, -2.6 + i * 5), IRON, M.Metal, nil, PASS) end end
	part(m, V(9.6, 0.3, 12), cf * CF(0, 11.4, 2.6) * A(rad(3), 0, 0), rgb(98, 104, 74), M.Fabric) part(m, V(0.3, 5, 11), cf * CF(4.8, 9, 2), rgb(98, 104, 74), M.Fabric, nil, PASS)
	for _, zz in { -11, 5, 10 } do for _, e in { -1, 1 } do part(m, V(1.6, 4.4, 4.4), cf * CF(e * 4.4, 2.2, zz), rgb(28, 28, 30), M.Rubber, "Cylinder") end end
	m:SetAttribute("Wreck", "Army Truck")
end
local function tankWreck(p, cf)
	local m = model(p, "Tank")
	local G = rgb(92, 96, 70)
	part(m, V(15, 4, 26), cf * CF(0, 4.6, 0), G, M.Metal) part(m, V(13, 3, 5), cf * CF(0, 4.8, -14.4) * A(rad(-28), 0, 0), G, M.Metal)
	for _, e in { -1, 1 } do part(m, V(3.4, 5, 27), cf * CF(e * 7.4, 2.8, 0), DARK, M.Metal) for i = 0, 5 do part(m, V(3.8, 3.6, 3.6), cf * CF(e * 7.6, 2.4, -10.6 + i * 4.2), rgb(74, 72, 62), M.CorrodedMetal, "Cylinder") end part(m, V(4.2, 0.6, 28), cf * CF(e * 7.4, 5.8, 0), G, M.Metal) end
	local t = cf * CF(0, 8.6, 2) * A(0, rad(28), 0)
	part(m, V(11, 4, 12), t, G, M.Metal) part(m, V(8, 1, 8), t * CF(0, 2.4, 0), G:Lerp(DARK, 0.2), M.Metal)
	part(m, V(20, 1.5, 1.5), t * CF(0, 0.4, -15) * A(0, rad(90), rad(-6)), G:Lerp(DARK, 0.3), M.Metal, "Cylinder") part(m, V(2.4, 2.2, 2.2), t * CF(0, -0.6, -24.6) * A(0, rad(90), 0), DARK, M.Metal, "Cylinder")
	part(m, V(0.4, 3, 3), t * CF(2, 3.6, 1.6) * A(rad(70), 0, 0), G, M.Metal, "Cylinder", PASS)
	part(m, V(4, 0.2, 4), t * CF(-5.6, 0, 0) * A(0, 0, rad(90)), PINK, M.SmoothPlastic, nil, PASS)
	m:SetAttribute("Wreck", "Silent Tank")
	m.PrimaryPart = m:GetChildren()[1]
end
function O.convoy(p, c)
	local x, z = 900, 550
	local cf = CF(x, c.ground(x, z), z)
	local function at(dx, dz, yaw) return CF(x + dx, c.ground(x + dx, z + dz), z + dz) * A(0, rad(yaw or 0), 0) end
	c.road(p, V(x, 0, z - 62), V(x, 0, z + 62), 24)
	tankWreck(p, at(4, -14, 12)) truck(p, at(-6, 24, 4)) truck(p, at(5, 54, -9)) truck(p, at(-34, 34, 70))
	-- the barrier line
	for i, q in { { -26, 0 }, { -16, 6 }, { 20, -4 }, { 30, 4 } } do R.barrier(p, at(q[1], -44, q[2])) end
	R.sandbags(p, at(-13, -50), 5, 4) R.sandbags(p, at(16, -50, 8), 5, 4)
	for _, e in { -10, 10 } do for k = 0, 2 do beam(p, at(e + k * 1.6, -58) * V(-2.4, 0, -2), at(e + k * 1.6, -58) * V(2.4, 4.6, 2), 0.7, RUST, nil, PASS) beam(p, at(e + k * 1.6, -58) * V(2.4, 0, -2), at(e + k * 1.6, -58) * V(-2.4, 4.6, 2), 0.7, RUST, nil, PASS) end end
	-- a watchtower to climb
	local t = at(34, -20, 180)
	for _, a in { -5, 5 } do for _, b in { -5, 5 } do part(p, V(1, 24, 1), t * CF(a, 11, b), WOOD, M.Wood) end end
	part(p, V(13, 0.8, 13), t * CF(0, 20, 0), WOOD, M.WoodPlanks) part(p, V(14, 0.5, 14), t * CF(0, 29, 0) * A(rad(6), 0, 0), RUST, M.CorrodedMetal)
	for i = 0, 3 do if i ~= 2 then part(p, V(13, 3.2, 0.5), t * CF(0, 20, 0) * A(0, rad(i * 90), 0) * CF(0, 2, -6.4), WOOD, M.WoodPlanks) end end
	local r0, r1 = t * V(0, 0, 40), t * V(0, 20.4, 6.4)
	part(p, V(5, 0.7, (r1 - r0).Magnitude), CFrame.lookAt((r0 + r1) / 2, r1), rgb(120, 96, 70), M.WoodPlanks)
	for _, a in { -5, 5 } do for _, b in { -5, 5 } do part(p, V(0.6, 9, 0.6), t * CF(a, 24.6, b), WOOD, M.Wood, nil, PASS) end end
	local lamp = part(p, V(2.6, 2.6, 2.6), t * CF(-4, 23.6, -6.6), rgb(240, 246, 230), M.Neon, "Ball", PASS) glow(lamp, rgb(240, 246, 230), 44, 1.6)
	-- the helicopter that came for them
	local h = at(-40, -14, 40) * CF(0, 4.6, 0) * A(rad(9), 0, rad(-17))
	local G = rgb(76, 84, 66)
	part(p, V(9, 0.8, 18), h * CF(0, -3.6, 0), G, M.Metal) part(p, V(9, 0.8, 18), h * CF(0, 4.2, 0), G, M.Metal) part(p, V(0.6, 7, 6), h * CF(-4.4, 0.4, 6), G, M.Metal) part(p, V(0.6, 7, 6), h * CF(4.4, 0.4, 6), G, M.Metal) part(p, V(9, 7.6, 0.6), h * CF(0, 0.3, 9), G, M.Metal)
	part(p, V(8.6, 5, 5), h * CF(0, 0.4, -10) * A(rad(20), 0, 0), rgb(110, 146, 150), M.Glass, nil, { Transparency = 0.35 }) part(p, V(8.8, 3, 6), h * CF(0, -2.6, -10.6), G, M.Metal)
	part(p, V(3, 3.4, 26), h * CF(0, 2.2, 21) * A(rad(5), 0, 0), G, M.Metal) part(p, V(0.6, 9, 4), h * CF(0, 6, 33) * A(rad(-20), 0, 0), G, M.Metal)
	part(p, V(3, 3, 3), h * CF(0, 6, 0), DARK, M.Metal) part(p, V(2, 0.4, 30), h * CF(0, 7.6, -12) * A(rad(-14), rad(20), 0), DARK, M.Metal, nil, PASS) part(p, V(30, 0.4, 2), at(-58, -34) * CF(0, 1, 0) * A(0, 0.7, 0.05), DARK, M.Metal, nil, PASS)
	for _, e in { -1, 1 } do part(p, V(0.7, 0.7, 18), h * CF(e * 4.6, -5.6, 0), DARK, M.Metal, nil, PASS) end
	R.drum(p, at(-26, -26), true) things.crate(p, at(-30, -2, 20), 3.4) things.crate(p, at(-33.6, -1, 5), 2.6)
	-- the command post, a hall of canvas
	local k = at(40, 26, 90)
	part(p, V(30, 0.5, 20), k * CF(0, 0.2, 0), WOOD, M.WoodPlanks)
	for _, e in { -1, 1 } do part(p, V(30, 0.4, 13), k * CF(0, 11, e * 5.4) * A(e * rad(24), 0, 0), rgb(98, 104, 74), M.Fabric) for i = -2, 2 do part(p, V(0.5, 8.6, 0.5), k * CF(i * 7.2, 4.3, e * 10), IRON, M.Metal) end end
	part(p, V(30, 8, 0.3), k * CF(0, 4.4, 10), rgb(90, 96, 68), M.Fabric)
	things.table(p, k * CF(0, 0.4, 0), 9) things.radio(p, k * CF(2, 3.5, 0)) things.map(p, k * CF(-2, 6, 9.6)) things.cot(p, k * CF(-11, 0.4, 4)) things.shelf(p, k * CF(9, 0.4, 8.4), 8, 0.5) things.bulb(p, k * CF(0, 13, 0), 34)
	c.chest("Convoy", (k * CF(-5, 0.5, 6.6)).Position, 22, k)
	R.sign(p, at(-22, -64, 0), "CHECKPOINT NINE\nTURN BACK", rgb(140, 62, 44), 18)
end

-- VALE ELEMENTARY ----------------------------------------------------------------------------------
function O.school(p, c)
	local x, z = -300, -1085
	local cf = CF(x, c.ground(x, z), z) * A(0, rad(180), 0)
	local w, d, h = 108, 56, 15
	local win = function(list, from, to) for a = from, to, 13 do table.insert(list, { a, 8, 4.4, 6.4, "window" }) end return list end
	local front = win(win({ { w / 2, 12, 0, 11, "gap" } }, 9, 38), 71, 100)
	local m = hall(p, cf, w, d, h, { name = "School", wall = "brick", skin = rgb(168, 122, 74), trim = rgb(62, 92, 104), front = front, back = win({ { w / 2, 9, 0, 11, "door" } }, 9, 35), left = win({}, 10, 46), right = win({}, 10, 36), hole = { 30, 20 }, paper = rgb(196, 196, 170), floor = rgb(150, 142, 120) })
	local f = cf * CF(0, 1, 0)
	local PAPER = rgb(150, 178, 168)
	-- a corridor from the front door to the back, and two rooms either side
	for _, e in { -1, 1 } do
		for _, q in { { -d / 2 + 5, 10 }, { 0, 20 }, { d / 2 - 5, 10 } } do part(m, V(0.8, h, q[2]), f * CF(e * 8, h / 2, q[1]), PAPER, M.Plaster) end
		for _, zz in { -d / 2 + 13.5, d / 2 - 13.5 } do part(m, V(0.8, h - 10, 7.4), f * CF(e * 8, 10 + (h - 10) / 2, zz), PAPER, M.Plaster) end
		part(m, V(w / 2 - 8, h, 0.8), f * CF(e * (w / 4 + 4), h / 2, 0), PAPER, M.Plaster)
		for i = 0, 5 do part(m, V(1.6, 7, 2.6), f * CF(e * 6.8, 3.5, -7.4 + i * 2.8) * A(0, 0, rad(i == 4 and e * 7 or 0)), i % 3 == 0 and rgb(150, 74, 56) or rgb(70, 104, 118), M.Metal) end
	end
	local n = 0
	for _, e in { -1, 1 } do for _, g in { -1, 1 } do
		n += 1
		local r = f * CF(e * (w / 4 + 4), 0, g * d / 4)
		if not (e == 1 and g == 1) then
			-- a chalkboard on the outer end wall's side, and rows of desks
			local b = r * CF(0, 7, -g * (d / 4 - 0.6)) * A(0, g == 1 and math.pi or 0, 0)
			part(m, V(18, 6, 0.3), b, rgb(48, 76, 64), M.Slate) part(m, V(18.8, 0.4, 0.8), b * CF(0, -3.1, -0.2), WOOD, M.Wood, nil, PASS)
			local note = part(m, V(14, 4, 0.1), b * CF(0, 0.3, -0.2), rgb(48, 76, 64), M.Slate, nil, PASS)
			R.text(note, Enum.NormalId.Front, ({ "STAY AWAY FROM THE WINDOWS", "BUSES LEAVE AT 9", "MY HERO IS: MOM", "" })[n], rgb(226, 230, 214))
			for i = -2, 2 do for j = 0, 1 do
				local at = r * CF(i * 7.4 + rng:NextNumber(-1, 1), 0, g * (j * 7 - 1)) * A(0, rng:NextNumber(-0.5, 0.5), 0)
				if rng:NextNumber() < 0.2 then at *= CF(0, 1.4, 0) * A(0, 0, rad(88)) end
				part(m, V(3.4, 0.3, 2.4), at * CF(0, 2.8, 0), rgb(186, 146, 96), M.Wood) for _, u in { -1.4, 1.4 } do part(m, V(0.25, 2.7, 2), at * CF(u, 1.4, 0), IRON, M.Metal, nil, PASS) end
				part(m, V(1.8, 0.3, 1.8), at * CF(0, 1.8, 2.6), H.palette[({ 15, 19, 6, 22 })[(i + j) % 4 + 1]], M.SmoothPlastic, nil, PASS) part(m, V(1.8, 1.8, 0.25), at * CF(0, 3, 3.5), H.palette[({ 15, 19, 6, 22 })[(i + j) % 4 + 1]], M.SmoothPlastic, nil, PASS)
			end end
			for k = 0, 5 do part(m, V(1.8, 1.4, 0.08), r * CF(e * (w / 4 - 4.8), 9.6, -10 + k * 3.6) * A(0, rad(90), rad(rng:NextNumber(-9, 9))), H.palette[({ 7, 20, 10, 24, 6, 16 })[k + 1]], nil, nil, PASS) end
		end
		tube(m, r * CF(0, h - 1, 0), 10, n % 2 == 1)
	end end
	tube(m, f * CF(0, h - 1, -10), 6, true)
	-- beds and a stockpile where families hid, under the fallen roof
	things.cot(m, f * CF(20, 0, 6)) things.cot(m, f * CF(26, 0, 6)) things.crate(m, f * CF(14, 0, 22), 3) R.drum(m, f * CF(16, 0, 12), true)
	c.chest("School", (f * CF(22, 0, 22)).Position, 23, f)
	-- out front: the sign, the flag, the bus and the playground
	local b = part(m, V(40, 4.4, 0.8), cf * CF(0, h + 5.4, -d / 2 - 1), rgb(62, 92, 104), M.Metal) R.text(b, Enum.NormalId.Front, "VALE ELEMENTARY", rgb(246, 236, 206))
	part(p, V(16, 0.6, 26), cf * CF(0, 0.2, -d / 2 - 14), rgb(140, 134, 122), M.Concrete)
	R.bus(p, cf * CF(34, 0.2, -d / 2 - 18) * A(0, rad(82), 0), "School Bus")
	part(p, V(0.6, 28, 0.6), cf * CF(-14, 14, -d / 2 - 12), IRON, M.Metal)
	local g = CF(x + 40, c.ground(x + 40, z + 58), z + 58)
	part(p, V(46, 0.4, 34), g * CF(0, 0, 0), rgb(164, 142, 104), M.Sand)
	part(p, V(5, 0.5, 16), g * CF(-12, 4.4, 0) * A(rad(-32), 0, 0), rgb(196, 150, 60), M.SmoothPlastic) for _, e in { -2.3, 2.3 } do part(p, V(0.4, 9, 0.4), g * CF(-12 + e, 4.4, 7), rgb(160, 62, 48), M.Metal) end
	for i = 0, 3 do part(p, V(0.5, 9, 0.5), g * A(0, rad(45 + i * 90), 0) * CF(0, 4.5, -7), rgb(82, 122, 145), M.Metal) for k = 1, 2 do part(p, V(10, 0.4, 0.4), g * A(0, rad(i * 90), 0) * CF(0, k * 4.3, -5), rgb(82, 122, 145), M.Metal) end end
	part(p, V(0.6, 9, 9), g * CF(14, 1.2, 2) * A(0, 0, rad(82)), rgb(160, 62, 48), M.CorrodedMetal, "Cylinder")
	part(p, V(1.6, 1.6, 1.6), g * CF(6, 0.9, 12), rgb(204, 73, 53), M.SmoothPlastic, "Ball")
end

-- ORCHARD STATION: where they tried to grow a tree of their own -------------------------------------
function O.station(p, c)
	local x, z = 1262, -1465
	local cf = CF(x, c.ground(x, z), z) * A(0, rad(180), 0)
	local WHITE = rgb(208, 208, 196)
	local function pod(m, at, live) -- a sapling in a tank
		part(m, V(1.2, 6, 6), at * CF(0, 0.6, 0) * side, IRON, M.Metal, "Cylinder") part(m, V(1, 6, 6), at * CF(0, 10.6, 0) * side, IRON, M.Metal, "Cylinder")
		part(m, V(9, 5.2, 5.2), at * CF(0, 5.6, 0) * side, live and rgb(255, 190, 216) or rgb(130, 160, 150), M.Glass, "Cylinder", { Transparency = 0.7, CastShadow = false })
		for k = 0, 2 do part(m, V(0.4, 4.4 - k, 0.4), at * CF(0, 3.2 + k, 0) * A(rad(k * 18 - 14), k * 2, rad(k * 16 - 14)), live and rgb(150, 92, 84) or rgb(70, 60, 54), M.Wood, nil, PASS) end
		if live then for k = 0, 4 do part(m, V(1.3, 1.1, 1.3), at * CF(math.cos(k * 1.26) * 1.1, 6 + k % 2, math.sin(k * 1.26) * 1.1), PINK, M.Neon, "Ball", PASS) end glow(m:GetChildren()[#m:GetChildren()], PINK, 26, 1.5) end
	end
	-- the lab
	local w, d, h = 70, 40, 16
	local at = cf * CF(-34, 0, 20)
	local front = { { w / 2, 10, 0, 11, "gap" }, { 10, 9, 4, 6, "window" }, { 22, 9, 4, 6, "window" }, { 48, 9, 4, 6, "window" }, { 60, 9, 4, 6, "window" } }
	local m = hall(p, at, w, d, h, { name = "Lab", wall = "concrete", skin = rgb(184, 186, 176), trim = rgb(170, 84, 116), front = front, right = { { 20, 11, 0, 11, "gap" } }, paper = rgb(204, 208, 200), floor = rgb(176, 180, 174) })
	local f = at * CF(0, 1, 0)
	for i = 0, 4 do pod(m, f * CF(-28 + i * 11, 0, 13), i == 3) end
	for i, q in { { -20, -4 }, { -4, -4 }, { 16, -4 } } do
		local t = f * CF(q[1], 0, q[2])
		part(m, V(11, 0.5, 4), t * CF(0, 3.6, 0), WHITE, M.Metal) for _, e in { -5, 5 } do part(m, V(0.4, 3.4, 3.6), t * CF(e, 1.7, 0), IRON, M.Metal) end
		part(m, V(3, 2, 0.3), t * CF(-2, 5, 0.6), DARK, M.SmoothPlastic, nil, PASS) part(m, V(2.6, 1.6, 0.1), t * CF(-2, 5, 0.42), i == 2 and rgb(120, 230, 170) or rgb(38, 50, 48), i == 2 and M.Neon or M.Glass, nil, PASS)
		for k = 0, 3 do part(m, V(1.2, 0.5, 0.5), t * CF(1.4 + k * 0.9, 4.4, 0) * side, k == 1 and PINK or rgb(140, 200, 210), k == 1 and M.Neon or M.Glass, "Cylinder", PASS) end
	end
	things.shelf(m, f * CF(-w / 2 + 2, 0, -8) * A(0, rad(-90), 0), 12, 0.6) things.map(m, f * CF(26, 7, d / 2 - 0.7)) things.radio(m, f * CF(16, 3.9, -4) * CF(4, 0, 0))
	for i = -1, 1 do tube(m, f * CF(i * 20, h - 1, 0), 9, i ~= 0) end
	local sign = part(m, V(34, 4.6, 0.6), at * CF(0, h + 5.4, -d / 2 - 1), rgb(184, 186, 176), M.Metal) R.text(sign, Enum.NormalId.Front, "ORCHARD STATION", rgb(150, 60, 96))
	-- the dome: ribs and glass, a third of it gone, and what still grows under it
	local dome = model(p, "Dome")
	dome.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local k = cf * CF(42, 0, 14)
	local r, seg, rings = 34, 16, 5
	part(dome, V(1.4, r * 2 + 3, r * 2 + 3), k * CF(0, 0.3, 0) * side, CONCRETE, M.Concrete, "Cylinder")
	part(dome, V(1.5, r * 2 - 4, r * 2 - 4), k * CF(0, 0.4, 0) * side, rgb(82, 62, 48), M.Ground, "Cylinder")
	local function on(i, j) local a, b = i / seg * 6.283, j / rings * math.pi / 2 return k * V(math.cos(a) * math.cos(b) * r, 1 + math.sin(b) * r, math.sin(a) * math.cos(b) * r) end
	for i = 0, seg - 1 do
		for j = 0, rings - 1 do
			local a, b, e, g = on(i, j), on(i + 1, j), on(i, j + 1), on(i + 1, j + 1)
			local door = j == 0 and (i == 8 or i == 12) -- toward the lab, and out front
			beam(dome, a, e, 0.8, WHITE, M.Metal)
			if not door then beam(dome, a, b, 0.7, WHITE, M.Metal) end
			if not door and rng:NextNumber() < 0.66 and j < rings - 1 then
				local mid, up = (a + b + e + g) / 4, ((e + g) - (a + b)).Unit
				local x1 = (b - a).Unit
				part(dome, V(((b - a).Magnitude + (g - e).Magnitude) / 2 * 0.94, ((e + g) / 2 - (a + b) / 2).Magnitude, 0.2), CFrame.fromMatrix(mid, x1, up), rgb(178, 206, 202), M.Glass, nil, { Transparency = 0.6, CastShadow = false })
			end
		end
	end
	-- the graft: a dead trunk with one living branch
	for i = 0, 6 do beam(dome, k * V(math.sin(i) * 1.2, 1 + i * 3, math.cos(i * 1.4) * 0.8), k * V(math.sin(i + 1) * 1.2, 4.4 + i * 3, math.cos((i + 1) * 1.4) * 0.8), 5 - i * 0.55, rgb(66, 54, 50), M.Wood) end
	for i = 0, 6 do local a = i * 0.9 beam(dome, k * V(0, 12 + i * 1.4, 0), k * V(math.cos(a) * 13, 17 + i * 1.5, math.sin(a) * 13), 1.5 - i * 0.1, i == 2 and rgb(150, 92, 84) or rgb(66, 54, 50), M.Wood, PASS) end
	for i = 0, 11 do part(dome, V(1, 1, 1) * rng:NextNumber(1.4, 3.2), k * CF(math.cos(1.8) * 12 + rng:NextNumber(-4, 4), 20 + rng:NextNumber(-2, 3), math.sin(1.8) * 12 + rng:NextNumber(-4, 4)), PINK:Lerp(rgb(255, 206, 224), rng:NextNumber()), i % 3 == 0 and M.Neon or M.SmoothPlastic, "Ball", PASS) end
	glow(part(dome, V(1, 1, 1), k * CF(math.cos(1.8) * 12, 16, math.sin(1.8) * 12), PINK, M.Neon, "Ball", PASS), PINK, 46, 1.6)
	for i = 0, 7 do local a = i / 8 * 6.283 if i ~= 0 and i ~= 2 then local bed = k * A(0, a, 0) * CF(0, 1, -24) part(dome, V(11, 2, 5), bed * CF(0, 1, 0), IRON, M.Metal) part(dome, V(10.4, 2.1, 4.4), bed * CF(0, 1, 0), rgb(70, 52, 42), M.Ground) if i % 2 == 1 then B.item(dome, bed, ({ "C_CABBAGE", "C_CORN", "C_TOMATO", "C_CHILI" })[(i + 1) / 2], 2, 0, 0, 2.1, 0.9) end end end
	c.chest("Station", (k * CF(7, 1.1, 6)).Position, 24, k)
	-- fence, floodlights, and the ones who guarded it
	for i = -9, 9 do if math.abs(i) > 1 then local xx = x + i * 9 local g = CF(xx, c.ground(xx, z + 44), z + 44) part(p, V(8.8, 8, 0.2), g * CF(0, 4, 0) * A(rad(i % 4 == 0 and 22 or 0), 0, 0), rgb(150, 154, 154), M.DiamondPlate, nil, { Transparency = 0.45, CastShadow = false }) part(p, V(0.5, 9.4, 0.5), g * CF(-4.4, 4.6, 0), IRON, M.Metal) end end
	for _, e in { -14, 14 } do R.sandbags(p, CF(x + e, c.ground(x + e, z + 52), z + 52), 4, 3) lampPost(p, CF(x + e * 2, c.ground(x + e * 2, z + 38), z + 38), 20) end
	truck(p, c.seat(x + 6, z + 66, 0.3)) R.barrier(p, c.seat(x - 14, z + 62, 0.2)) R.drum(p, CF(x + 20, c.ground(x + 20, z + 36), z + 36), true)
	R.sign(p, c.seat(x + 26, z + 60, math.pi), "NO CIVILIANS\nBEYOND THIS POINT", rgb(140, 62, 44), 18)
end

return O
