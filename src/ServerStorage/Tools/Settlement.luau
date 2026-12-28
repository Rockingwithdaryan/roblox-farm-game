-- Editor helper: Mossbrook as a town people went on living in after the end. Flat-roofed shops of brick, concrete and
-- sheet metal, the owner's imported houses for homes, and a square built out of scrap around a rain tower.
-- BuildMap uses put() for each building. To redo the whole town and nothing else:
-- require(game.ServerStorage.Tools.Settlement:Clone()).build()
local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
local B = require(SS.Tools.Builder:Clone())
local R = require(SS.Tools.Ruins:Clone())
local H = require(SS.Tools.Shells:Clone())
local V, CF, rgb, M, A, rad = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles, math.rad
local T = {}
local side = A(0, 0, rad(90))
local PASS = { CanCollide = false, CastShadow = false }
local IRON, RUST, DARK, CONCRETE, WOOD = rgb(92, 94, 98), rgb(132, 78, 50), rgb(40, 40, 44), rgb(142, 138, 130), rgb(104, 82, 62)
local WARM = rgb(255, 206, 140)
local part = R.part
local rng = Random.new(5)

local function light(p, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color or WARM, range or 24, bright or 1.1, p
	return l
end
-- a sagging wire with bulbs on it. n = 0 for a bare wire
local function wire(p, a, b, sag, n)
	local prev
	local steps = math.max(4, n + 1)
	for i = 0, steps do
		local u = i / steps
		local q = a:Lerp(b, u) - V(0, math.sin(u * math.pi) * sag, 0)
		if prev then part(p, V(0.14, 0.14, (q - prev).Magnitude), CFrame.lookAt((q + prev) / 2, q), DARK, M.Metal, nil, { CanCollide = false, CanQuery = false, CastShadow = false }) end
		if n > 0 and i > 0 and i < steps then part(p, V(0.55, 0.75, 0.55), CF(q - V(0, 0.45, 0)), i % 4 == 0 and rgb(120, 110, 96) or rgb(255, 214, 150), i % 4 == 0 and M.Glass or M.Neon, nil, { CanCollide = false, CanQuery = false, CastShadow = false }) end
		prev = q
	end
end
T.wire = wire

-- ROOFTOPS ------------------------------------------------------------------------------
local function vent(p, cf, s)
	part(p, V(5, 3, 4) * s, cf * CF(0, 1.5 * s, 0), rgb(134, 128, 118), M.Metal)
	for i = 0, 3 do part(p, V(4.2, 0.2, 0.15) * s, cf * CF(0, (0.8 + i * 0.5) * s, -2.05 * s), DARK, M.Metal, nil, PASS) end
	part(p, V(0.4, 3, 3) * s, cf * CF(0, 3.1 * s, 0) * side, rgb(96, 94, 90), M.DiamondPlate, "Cylinder")
end
local function mast(p, cf, h)
	part(p, V(0.35, h, 0.35), cf * CF(0, h / 2, 0), IRON, M.Metal, nil, PASS)
	for i = 0, 3 do part(p, V(5 - i, 0.2, 0.2), cf * CF(0, h - 1 - i * 1.4, 0) * A(0, 0.3, 0), IRON, M.Metal, nil, PASS) end
end
local function solar(p, cf)
	part(p, V(7, 0.3, 4.4), cf * CF(0, 2.2, 0) * A(rad(28), 0, 0), rgb(36, 52, 82), M.Glass)
	for i = -1, 1 do part(p, V(0.12, 0.34, 4.4), cf * CF(i * 2.3, 2.21, 0) * A(rad(28), 0, 0), rgb(176, 180, 184), M.Metal, nil, PASS) end
	for _, x in { -3, 3 } do part(p, V(0.3, 3, 0.3), cf * CF(x, 1.5, 1.4), IRON, M.Metal, nil, PASS) end
end
local function tank(p, cf)
	for _, x in { -3, 3 } do for _, z in { -3, 3 } do part(p, V(0.6, 5, 0.6), cf * CF(x, 2.5, z), RUST, M.CorrodedMetal) end end
	part(p, V(8, 9, 9), cf * CF(0, 9, 0) * side, rgb(124, 92, 70), M.WoodPlanks, "Cylinder")
	for _, y in { 6.4, 9, 11.6 } do part(p, V(0.4, 9.3, 9.3), cf * CF(0, y, 0) * side, IRON, M.CorrodedMetal, "Cylinder") end
	part(p, V(1, 9.8, 9.8), cf * CF(0, 13.3, 0) * side, RUST, M.CorrodedMetal, "Cylinder")
end
local function nest(p, cf) -- a lookout's post
	R.sandbags(p, cf * CF(0, 0, -3), 4, 3)
	for _, x in { -4.6, 4.6 } do for _, z in { -2.6, 3.4 } do part(p, V(0.4, 8, 0.4), cf * CF(x, 4, z), WOOD, M.Wood, nil, PASS) end end
	part(p, V(11, 0.2, 8), cf * CF(0, 8, 0.4) * A(rad(-7), 0, rad(3)), rgb(98, 104, 74), M.Fabric)
	part(p, V(2.4, 1, 2.4), cf * CF(2, 0.5, 1), WOOD, M.WoodPlanks)
end

-- Each shop: its walls, colors, and what stands on its roof.
local looks = {
	seedshop = { wall = "brick", skin = rgb(140, 86, 66), trim = rgb(62, 86, 70), paper = rgb(186, 190, 164), door = rgb(70, 104, 78) },
	smithy = { wall = "metal", skin = rgb(116, 108, 100), trim = rgb(74, 54, 46), paper = rgb(120, 112, 106), door = rgb(120, 60, 42), floor = rgb(104, 100, 96), floorMat = M.Concrete },
	inn = { wall = "brick", skin = rgb(120, 88, 76), trim = rgb(150, 60, 46), paper = rgb(178, 160, 132), door = rgb(140, 58, 46) },
	tonics = { wall = "render", skin = rgb(196, 196, 178), trim = rgb(48, 104, 102), paper = rgb(176, 190, 186), door = rgb(52, 112, 110), floor = rgb(150, 156, 150), floorMat = M.Concrete },
	workshop = { wall = "metal", skin = rgb(146, 118, 74), trim = rgb(66, 62, 58), paper = rgb(150, 126, 98), door = rgb(86, 90, 92) },
	hall = { wall = "concrete", skin = rgb(156, 150, 138), trim = rgb(120, 66, 48), paper = rgb(172, 164, 148), door = rgb(66, 84, 104) },
}
local tops = {}
function tops.seedshop(p, cf, w, d) -- a greenhouse on the roof
	local g = cf * CF(-10, 0, 4)
	part(p, V(30, 1.4, 20), g * CF(0, 0.7, 0), WOOD, M.WoodPlanks)
	for _, x in { -15, -7.5, 0, 7.5, 15 } do
		for _, z in { -10, 10 } do part(p, V(0.5, 7, 0.5), g * CF(x, 4.8, z), rgb(204, 200, 186), M.Metal) end
		for _, e in { -1, 1 } do part(p, V(0.5, 0.5, 11.2), g * CF(x, 10.4, e * 5) * A(e * rad(26), 0, 0), rgb(204, 200, 186), M.Metal) end
	end
	for k, x in { -11.2, -3.7, 3.7, 11.2 } do
		for _, e in { -1, 1 } do
			if not (k == 3 and e == 1) then part(p, V(7, 0.2, 10.8), g * CF(x, 10.4, e * 5) * A(e * rad(26), 0, 0), rgb(168, 204, 196), M.Glass, nil, { Transparency = 0.55, CastShadow = false }) end
			if not (k == 1 and e == -1) then part(p, V(7, 6.4, 0.2), g * CF(x, 4.8, e * 10), rgb(168, 204, 196), M.Glass, nil, { Transparency = 0.55, CastShadow = false }) end
		end
		for i, key in { "C_TOMATO", "C_CORN" } do B.item(p, g, key, x, i == 1 and -5 or 5, rng:NextNumber(0, 360), 1.4, 0.9) end
	end
	light(part(p, V(0.6, 0.6, 0.6), g * CF(0, 11, 0), WARM, M.Neon, nil, PASS), rgb(255, 170, 220), 34, 1.2)
	vent(p, cf * CF(24, 0, 14), 1) solar(p, cf * CF(22, 0, -10)) solar(p, cf * CF(22, 0, -16))
end
function tops.smithy(p, cf, w, d) -- two smoking stacks
	for i, x in { 14, 23 } do
		part(p, V(24 - i * 5, 5, 5), cf * CF(x, 12 - i * 2.5, d / 2 - 9) * side, rgb(126, 76, 58), M.Brick, "Cylinder")
		part(p, V(1.4, 5.8, 5.8), cf * CF(x, 24 - i * 5, d / 2 - 9) * side, DARK, M.Metal, "Cylinder")
	end
	local mouth = Instance.new("Attachment")
	mouth.Parent = part(p, V(0.4, 0.4, 0.4), cf * CF(14, 20, d / 2 - 9), DARK, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
	local s = Instance.new("Smoke")
	s.Color, s.Opacity, s.Size, s.RiseVelocity, s.Parent = rgb(96, 90, 86), 0.16, 5, 7, mouth
	vent(p, cf * CF(-20, 0, 8), 1.2) R.drum(p, cf * CF(-10, 0, -12)) R.tires(p, cf * CF(-24, 0, -14), 3) nest(p, cf * CF(10, 0, -d / 2 + 8))
end
function tops.inn(p, cf, w, d) -- a motel sign, still half lit
	local f = cf * CF(-22, 0, -d / 2 + 4)
	for _, x in { -11, 0, 11 } do part(p, V(0.8, 16, 0.8), f * CF(x, 8, 1), RUST, M.CorrodedMetal) part(p, V(0.6, 14, 0.6), f * CF(x, 6.6, 4.4) * A(rad(26), 0, 0), RUST, M.CorrodedMetal) end
	local b = part(p, V(27, 6.4, 0.7), f * CF(0, 13.4, 0) * A(0, 0, rad(-2)), rgb(120, 44, 38), M.Metal)
	R.text(b, Enum.NormalId.Front, "MOTEL", rgb(255, 224, 170)) R.text(b, Enum.NormalId.Back, "MOTEL", rgb(255, 224, 170))
	local v = part(p, V(16, 3, 0.6), f * CF(-3, 8.2, 0) * A(0, 0, rad(3)), rgb(34, 38, 44), M.Metal)
	R.text(v, Enum.NormalId.Front, "VACANCY", rgb(255, 110, 90))
	light(v, rgb(255, 110, 90), 24, 1)
	tank(p, cf * CF(30, 0, 16)) vent(p, cf * CF(4, 0, 14), 1.2) vent(p, cf * CF(-14, 0, 18), 1) solar(p, cf * CF(16, 0, -14)) solar(p, cf * CF(26, 0, -14))
end
function tops.tonics(p, cf, w, d) -- the green cross
	local c = cf * CF(0, 0, -d / 2 + 1.4)
	part(p, V(0.8, 6, 0.8), c * CF(0, 3, 0.6), IRON, M.Metal)
	part(p, V(8.4, 8.4, 0.6), c * CF(0, 8, 0.3), rgb(226, 222, 204), M.Metal)
	local g = part(p, V(6.4, 2, 0.4), c * CF(0, 8, -0.2), rgb(92, 220, 140), M.Neon)
	part(p, V(2, 6.4, 0.4), c * CF(0, 8, -0.2), rgb(92, 220, 140), M.Neon)
	light(g, rgb(110, 230, 150), 26, 1)
	vent(p, cf * CF(-16, 0, 8), 1.2) vent(p, cf * CF(12, 0, 14), 1) mast(p, cf * CF(20, 0, 16), 16)
	for i = 0, 2 do part(p, V(3, 2.6, 2.6), cf * CF(-6 + i * 4, 1.4, -4) * side, rgb(70, 110, 140), M.SmoothPlastic, "Cylinder") end
end
function tops.workshop(p, cf, w, d) -- a saw-tooth roof with skylights
	for i = -1, 1 do
		local c = cf * CF(i * 24, 0, 2)
		part(p, V(20, 0.8, d - 12), c * CF(1, 4.4, 0) * A(0, 0, rad(24)), rgb(118, 96, 70), M.CorrodedMetal)
		part(p, V(0.4, 8, d - 12), c * CF(10, 4.2, 0), rgb(150, 178, 176), M.Glass, nil, { Transparency = 0.3 })
		for k = -2, 2 do part(p, V(0.8, 8.4, 0.5), c * CF(10, 4.2, k * (d - 13) / 4), rgb(70, 66, 62), M.Metal) end
		for _, e in { -1, 1 } do part(p, V(18.4, 0.8, 0.6), c * CF(1, 4.2, e * (d - 12) / 2) * A(0, 0, rad(24)), rgb(70, 66, 62), M.Metal) end
	end
end
function tops.hall(p, cf, w, d) -- the radio room, and the flag
	local c = cf * CF(16, 0, 8)
	part(p, V(20, 10, 16), c * CF(0, 5, 0), rgb(146, 140, 128), M.Concrete)
	part(p, V(21.4, 1, 17.4), c * CF(0, 10.4, 0), rgb(120, 66, 48), M.Metal)
	for _, x in { -5, 5 } do part(p, V(5, 4, 0.3), c * CF(x, 5.6, -8.1), rgb(255, 214, 150), M.Neon, nil, PASS) part(p, V(0.3, 4, 0.4), c * CF(x, 5.6, -8.2), DARK, M.Metal, nil, PASS) end
	mast(p, c * CF(6, 10.8, 4), 26) mast(p, c * CF(-6, 10.8, 4), 15)
	part(p, V(7, 1, 7), c * CF(-3, 13.6, -2) * A(rad(-40), 0.5, 0) * side, rgb(196, 192, 180), M.Metal, "Cylinder")
	local f = cf * CF(-26, 0, -d / 2 + 5)
	part(p, V(0.6, 26, 0.6), f * CF(0, 13, 0), IRON, M.Metal)
	for i = 0, 4 do part(p, V(2.2, 7 - (i == 4 and 2 or 0), 0.2), f * CF(1.4 + i * 2.1, 21.6 + math.sin(i) * 0.3, math.sin(i * 1.3) * 0.7) * A(0, math.cos(i * 1.3) * 0.4, 0), i == 2 and rgb(240, 150, 186) or rgb(84, 92, 74), M.Fabric, nil, PASS) end
	R.sandbags(p, cf * CF(-10, 0, -d / 2 + 5), 8, 2) solar(p, cf * CF(-22, 0, 12)) solar(p, cf * CF(-22, 0, 19)) vent(p, cf * CF(-6, 0, 20), 1.2)
end

-- A shop: the same rooms, counters and doorway as before, under a flat roof.
local function shop(parent, b, cf)
	local look = looks[b.id]
	local m = Instance.new("Model")
	m.Name = b.id
	local w, d, h = b.w, b.d, b.h
	local o = { modern = true, wall = look.wall, skin = look.skin, trim = look.trim, paper = look.paper, door = look.door, floor = look.floor or rgb(120, 92, 68), floorMat = look.floorMat }
	local dw, dh = b.doorW or 10, b.doorH or 13
	part(m, V(w + 3, 2.6, d + 3), cf * CF(0, -0.7, 0), rgb(120, 116, 108), M.Concrete, nil, { Name = "Foundation" })
	part(m, V(w, 0.5, d), cf * CF(0, 0.75, 0), o.floor, o.floorMat or M.WoodPlanks, nil, { Name = "Floorboards" })
	part(m, V(dw + 6, 0.6, 5), cf * CF(0, 0.2, -d / 2 - 3.5), CONCRETE, M.Concrete, nil, { Name = "Doorstep" })
	local function ring(y, high, front)
		local fr = B.windows(w, 5, front and w / 2, front and dw or 0)
		if front then table.insert(fr, { w / 2, dw, 0, dh, "door" }) end
		B.wall(m, cf, -w / 2, -d / 2, w / 2, -d / 2, y, high, V(0, 0, -1), fr, o)
		B.wall(m, cf, -w / 2, d / 2, w / 2, d / 2, y, high, V(0, 0, 1), {}, o)
		for _, e in { -1, 1 } do B.wall(m, cf, e * w / 2, -d / 2, e * w / 2, d / 2, y, high, V(e, 0, 0), B.windows(d, 5), o) end
		for _, x in { -1, 1 } do for _, z in { -1, 1 } do part(m, V(2.2, high, 2.2), cf * CF(x * (w / 2 + 0.4), y + high / 2, z * (d / 2 + 0.4)), look.skin:Lerp(rgb(60, 54, 50), 0.35), M.Concrete, nil, { Name = "Post" }) end end
	end
	ring(1, h, true)
	local top = h + 1
	if b.upper then
		B.upperFloor(m, cf, w, d, h + 2, -14, 17, d / 2 - 8, o)
		B.stairs(m, cf, -14, d / 2 - 4, h + 1, 6.6)
		ring(h + 2, b.upper, false)
		top = h + 2 + b.upper
		for _, x in { -w / 4, w / 4 } do B.chandelier(m, cf * CF(x, h + 0.6, -6), 50) end
	end
	part(m, V(w, 0.6, d), cf * CF(0, top + 0.3, 0), rgb(150, 142, 128), M.Concrete, nil, { Name = "Ceiling" })
	local n = math.floor(w / 14)
	for i = 1, n do part(m, V(0.8, 1.4, d), cf * CF(-w / 2 + i * w / (n + 1), top - 0.7, 0), RUST, M.CorrodedMetal, nil, { Name = "Rafter", CanCollide = false }) end
	for _, x in { -w / 4, w / 4 } do B.chandelier(m, cf * CF(x, top, -d * 0.1), 52) end
	-- the roof: gravel inside a low wall, with a bite or two out of it
	part(m, V(w + 2, 1, d + 2), cf * CF(0, top + 1, 0), rgb(92, 88, 82), M.Asphalt, nil, { Name = "Roof" })
	for i, q in { { 0, -d / 2 - 0.5, w + 2, 0 }, { 0, d / 2 + 0.5, w + 2, 0 }, { -w / 2 - 0.5, 0, d, 90 }, { w / 2 + 0.5, 0, d, 90 } } do
		local c = cf * CF(q[1], top + 1.4, q[2]) * A(0, rad(q[4]), 0)
		local k = math.floor(q[3] / 8)
		local gap = i > 1 and rng:NextInteger(1, k - 2) or -1
		for j = 0, k - 1 do
			local tall = j == gap and 1.2 or 3
			local at = c * CF(-q[3] / 2 + (j + 0.5) * q[3] / k, 0, 0)
			part(m, V(q[3] / k, tall, 1.2), at * CF(0, tall / 2, 0), look.skin, look.wall == "metal" and M.CorrodedMetal or look.wall == "brick" and M.Brick or M.Concrete, nil, { Name = "Parapet" })
			if j ~= gap then part(m, V(q[3] / k, 0.5, 1.8), at * CF(0, 3.2, 0), look.trim, M.Metal, nil, { Name = "Coping" }) end
		end
	end
	local attic = Instance.new("Model")
	attic.Name = "Rooftop"
	attic.Parent = m
	tops[b.id](attic, cf * CF(0, top + 1.5, 0), w, d)
	-- a drainpipe, a meter box, and what gathers along the walls
	part(m, V(top - 1, 0.8, 0.8), cf * CF(w / 2 + 1.7, top / 2 + 0.6, d / 2 - 3) * side, RUST, M.CorrodedMetal, "Cylinder", PASS)
	part(m, V(1, 4, 3), cf * CF(-w / 2 - 1.5, 6, d / 2 - 5), rgb(104, 112, 104), M.Metal)
	R.asset(m, "PR_Salvage", cf * CF(-w / 2 - 7, 0, d / 4) * A(0, rng:NextNumber() * 6, 0))
	R.drum(m, cf * CF(w / 2 + 4, 0, -d / 4)) R.drum(m, cf * CF(w / 2 + 7.4, 0, -d / 4 + 1))
	R.tires(m, cf * CF(w / 2 + 4.6, 0, d / 6), 3)
	R.rubble(m, cf * CF(-w / 2 - 4, 0, -d / 5), 4)
	B.inside[b.kind](m, cf, b, w, d)
	B.front(m, b, cf)
	m.WorldPivot = cf
	m.Parent = parent
	return m
end

-- A home: one of the imported houses, in its own color, with a yard.
local paint = { -- which house, and its walls (nil keeps its own)
	cottage1 = { "RedHouse" }, cottage2 = { "BlueHouse" }, cottage3 = { "RedHouse", rgb(204, 198, 176) }, cottage4 = { "BlueHouse", rgb(105, 122, 64) }, cottage5 = { "RedHouse", rgb(185, 107, 70) },
	cottage6 = { "BlueHouse", rgb(140, 183, 190) }, cottage7 = { "RedHouse", rgb(246, 188, 80) }, cottage8 = { "BlueHouse", rgb(228, 190, 149) }, reed1 = { "BlueHouse" }, reed2 = { "RedHouse", rgb(57, 135, 130) }, reed3 = { "BlueHouse", rgb(204, 198, 176) },
}
local function home(parent, b, cf)
	local q = paint[b.id]
	local n = tonumber(b.id:match("%d+")) + (b.id:sub(1, 4) == "reed" and 8 or 0)
	local m = H.place(parent, q[1], cf * CF(0, 0.1, 0), 1.55, { room = "home", n = n, wall = q[2] and q[2]:Lerp(rgb(120, 104, 84), 0.25), name = b.id })
	local w, d = 46.5, 38.75
	if n % 3 == 0 then R.tires(m, cf * CF(w / 2 - 4, 0.8, -d / 2 + 5), 2) elseif n % 3 == 1 then R.drum(m, cf * CF(-w / 2 + 4, 0.8, d / 2 - 5)) else H.things.crate(m, cf * CF(w / 2 - 4, 0.8, 4), 3) end
	-- washing on a line, or a patch of vegetables, at the side
	if n % 2 == 0 then
		local a, c = cf * V(-w / 2 + 1, 8, -6), cf * V(-w / 2 + 1, 8, 12)
		for _, at in { a, c } do part(m, V(0.4, 8.4, 0.4), CF(at - V(0, 4, 0)), WOOD, M.Wood, nil, PASS) end
		wire(m, a, c, 0.7, 0)
		for i = 1, 4 do part(m, V(0.15, rng:NextNumber(2.4, 4), 2.4), CFrame.lookAt(a:Lerp(c, i / 5) - V(0, 2.4, 0), c - V(0, 2.4, 0)) * A(0, 0, rad(rng:NextNumber(-7, 7))), H.palette[({ 15, 19, 27, 6, 22 })[rng:NextInteger(1, 5)]], M.Fabric, nil, PASS) end
	else
		local bed = cf * CF(w / 2 - 3.4, 0.7, 10)
		part(m, V(5, 1, 12), bed, WOOD, M.WoodPlanks) part(m, V(4.4, 1.1, 11.4), bed, rgb(74, 54, 40), M.Ground)
		for i = -1, 1 do B.item(m, bed, ({ "C_CABBAGE", "C_CARROT", "C_LETTUCE" })[i + 2], 0, i * 3.6, 0, 0.5, 0.8) end
	end
	return m
end
function T.put(parent, b, cf)
	if looks[b.id] then return shop(parent, b, cf) end
	if paint[b.id] then return home(parent, b, cf) end
end

-- THE STREETS -------------------------------------------------------------------------------
-- Cracked concrete in place of tidy paving. cf: the middle of the surface
local function slab(p, cf, w, long, seed)
	local dice = Random.new(seed)
	local function piece(x, z, sx, sz)
		if dice:NextNumber() < 0.05 then return end
		local c = rgb(134, 128, 118):Lerp(dice:NextNumber() < 0.5 and rgb(108, 102, 94) or rgb(152, 142, 126), dice:NextNumber() * 0.8)
		part(p, V(sx - 0.25, 0.5, sz - 0.25), cf * CF(x, -0.25 + dice:NextNumber(-0.09, 0.05), z), c, M.Concrete, nil, { Name = "Slab", CastShadow = false })
	end
	local n = dice:NextNumber()
	if n < 0.45 then piece(0, 0, w, long)
	elseif n < 0.75 then local u = dice:NextNumber(0.3, 0.7) piece(-w / 2 + w * u / 2, 0, w * u, long) piece(w / 2 - w * (1 - u) / 2, 0, w * (1 - u), long)
	else for _, x in { -1, 1 } do for _, z in { -1, 1 } do piece(x * w / 4, z * long / 4, w / 2, long / 2) end end end
	if dice:NextNumber() < 0.35 then -- weeds in the joints
		for i = 1, 4 do part(p, V(0.2, dice:NextNumber(0.7, 1.7), 0.2), cf * CF(w / 2 - 0.1, 0.4, dice:NextNumber(-long / 2, long / 2)) * A(dice:NextNumber(-0.4, 0.4), 0, dice:NextNumber(-0.4, 0.4)), rgb(138, 126, 66), M.Grass, nil, { CanCollide = false, CanQuery = false, CastShadow = false }) end
	end
end
function T.paving(p, C0)
	local town = workspace.Map.Town
	local f = Instance.new("Folder")
	f.Name = "Settlement"
	local n = 0
	for x = -90, 90, 12 do for z = -90, 90, 12 do
		if x * x + z * z < 93 * 93 then n += 1 slab(f, CF(C0.X + x, 8.6, z), 12, 12, n) end
	end end
	for _, d in town:GetChildren() do
		if d.Name == "Path" then
			local street, long = d.Size.X > 20, d.Size.Z
			local k = math.max(1, math.floor(long / 12 + 0.5))
			for i = 0, k - 1 do
				n += 1
				local cf = d.CFrame * CF(0, 0.33, -long / 2 + (i + 0.5) * long / k)
				if street then
					R.tile(f, cf, d.Size.X, long / k, i == k - 1 and "RD_Crosswalk" or nil)
					for _, s in { -1, 1 } do slab(f, cf * CF(s * 14, 0.32, 0), 6, long / k, n * 7 + s) end
				else slab(f, cf * CF(0, 0.24, 0), d.Size.X, long / k, n * 11) end
			end
			d.Material, d.Color = M.Ground, rgb(92, 80, 66)
		elseif d.Name == "Plaza" then d.Material, d.Color = M.Ground, rgb(92, 80, 66) end
	end
	f.Parent = p
end

-- a street lamp nobody has mended. lit ones run off the town's batteries
local function lamp(p, at, yaw, lit)
	local c = CF(at) * A(0, yaw, 0) * A(rad(rng:NextNumber(-3, 3)), 0, rad(rng:NextNumber(-4, 4)))
	local m = R.model(p, "StreetLamp")
	part(m, V(1.6, 1.4, 1.6), c * CF(0, 0.7, 0), CONCRETE, M.Concrete)
	part(m, V(0.6, 16, 0.6), c * CF(0, 8, 0), rgb(84, 84, 82), M.CorrodedMetal)
	part(m, V(0.4, 0.4, 5), c * CF(0, 15.8, -2.4), rgb(84, 84, 82), M.CorrodedMetal, nil, PASS)
	part(m, V(1.8, 0.7, 3), c * CF(0, 15.7, -5), rgb(70, 72, 72), M.Metal, nil, PASS)
	local g = part(m, V(1.3, 0.3, 2.3), c * CF(0, 15.25, -5), lit and rgb(255, 220, 160) or rgb(70, 70, 66), lit and M.Neon or M.Glass, nil, PASS)
	if lit then light(g, WARM, 30, 1.1) end
	return c * V(0, 15.6, 0)
end
-- a market stall: pipes, a tarp and planks over drums. goods: names of assets, or colors for tins
local function stall(p, cf, cloth, goods, name)
	local m = R.model(p, "Stall")
	for _, x in { -6.4, 6.4 } do for _, z in { -4, 4 } do part(m, V(0.4, z < 0 and 9 or 11, 0.4), cf * CF(x, (z < 0 and 9 or 11) / 2, z), RUST, M.CorrodedMetal) end end
	for i = -1, 1 do part(m, V(4.7, 0.18, 9.4), cf * CF(i * 4.5, 10 - (i == 0 and 0.5 or 0), 0) * A(rad(-13), 0, rad(-i * 6)), i == 0 and cloth:Lerp(rgb(120, 108, 90), 0.4) or cloth, M.Fabric) end
	part(m, V(4.2, 2.4, 0.1), cf * CF(-3.4, 7.8, -4.6) * A(0, 0, rad(3)), cloth, M.Fabric, nil, PASS)
	for _, x in { -4, 4 } do R.drum(m, cf * CF(x, -0.6, -1)) end
	part(m, V(13, 0.5, 4.4), cf * CF(0, 3.9, -1), WOOD, M.WoodPlanks)
	for i = 0, 4 do
		local g = goods[i % #goods + 1]
		local at = cf * CF(-5 + i * 2.5, 4.15, -1)
		if typeof(g) == "string" then
			part(m, V(2.2, 0.8, 3), at * CF(0, 0.4, 0), rgb(128, 98, 68), M.WoodPlanks)
			for k = -1, 1, 2 do
				local c = RS.Assets[g]:Clone()
				local _, s = c:GetBoundingBox()
				c:ScaleTo(c:GetScale() * 1.5 / math.max(s.X, s.Y, s.Z))
				c.WorldPivot = CF(c:GetBoundingBox().Position)
				c:PivotTo(at * CF(0, 1.3, k * 0.7))
				for _, q in c:GetDescendants() do if q:IsA("BasePart") then q.Anchored, q.CanCollide, q.CastShadow = true, false, false end end
				c.Parent = m
			end
		else for k = -1, 1 do part(m, V(1.3, 0.9, 0.9), at * CF(rng:NextNumber(-0.4, 0.4), 0.65, k * 1.1) * side, k == 0 and g:Lerp(DARK, 0.3) or g, M.Metal, "Cylinder", PASS) end end
	end
	H.things.crate(m, cf * CF(4.4, 0, 2.4) * A(0, 0.2, 0), 2.6)
	if name then local s = part(m, V(8, 1.8, 0.3), cf * CF(1.6, 8, -4.7) * A(0, 0, rad(-2)), rgb(108, 84, 60), M.WoodPlanks) R.text(s, Enum.NormalId.Front, name, rgb(244, 230, 200)) end
	light(part(m, V(0.5, 0.7, 0.5), cf * CF(0, 8.6, 0), WARM, M.Neon, nil, PASS), WARM, 18, 1)
end
local function crowds(p, at) -- where people sit in the evening
	R.drum(p, CF(at), true)
	for i = 0, 3 do
		local c = CF(at) * A(0, i * 1.57 + 0.4, 0) * CF(0, 0, 6.5)
		if i == 0 then H.things.sofa(p, c, rgb(110, 70, 58)) elseif i == 1 then H.things.crate(p, c, 2.2) H.things.crate(p, c * CF(3, 0, 0.4), 2) elseif i == 2 then R.tires(p, c, 2) else part(p, V(8, 1.4, 1.4), c * CF(0, 0.9, 0) , WOOD, M.Wood) end
	end
end

function T.square(p, X)
	local y = 8.6
	-- the rain tower: everyone's water, and the heart of the place
	local m = R.model(p, "RainTower")
	local c = CF(X, y, 0)
	part(m, V(1.6, 34, 34), c * CF(0, 0.4, 0) * side, CONCRETE, M.Concrete, "Cylinder")
	for i = 0, 3 do
		local q = c * A(0, rad(45 + i * 90), 0)
		part(m, V(1.6, 31, 1.6), q * CF(0, 16, -10.4) * A(rad(6), 0, 0), RUST, M.CorrodedMetal)
		for _, h in { 9, 20 } do part(m, V(17.6 - h * 0.22, 0.8, 0.8), c * A(0, rad(i * 90), 0) * CF(0, h, -8.6 + h * 0.08), RUST, M.CorrodedMetal) end
	end
	part(m, V(15, 21, 21), c * CF(0, 38, 0) * side, rgb(146, 134, 116), M.CorrodedMetal, "Cylinder")
	for _, h in { 31.4, 38, 44.6 } do part(m, V(0.7, 21.7, 21.7), c * CF(0, h, 0) * side, rgb(94, 70, 56), M.CorrodedMetal, "Cylinder") end
	part(m, V(1, 25, 25), c * CF(0, 30, 0) * side, IRON, M.DiamondPlate, "Cylinder")
	for i = 0, 15 do part(m, V(0.3, 3, 0.3), c * A(0, i / 16 * 6.283, 0) * CF(0, 32, -12), IRON, M.Metal, nil, PASS) part(m, V(4.9, 0.3, 0.3), c * A(0, (i + 0.5) / 16 * 6.283, 0) * CF(0, 33.4, -11.8), IRON, M.Metal, nil, PASS) end
	for i = 0, 7 do part(m, V(9.6, 0.4, 9), c * A(0, i / 8 * 6.283, 0) * CF(0, 47.6, -7.4) * A(rad(26), 0, 0), i % 3 == 0 and rgb(98, 104, 74) or rgb(120, 96, 78), i % 3 == 0 and M.Fabric or M.CorrodedMetal) end
	-- the pink tree, painted on all four sides, and the town's name
	for i = 0, 3 do
		local f = c * A(0, rad(i * 90 + 90), 0) * CF(0, 38, -10.6)
		local b = part(m, V(13, 4, 0.4), f * CF(0, -3.4, 0), rgb(64, 60, 56), M.Metal)
		R.text(b, Enum.NormalId.Front, "MOSSBROOK", rgb(240, 226, 196))
		part(m, V(0.9, 3.6, 0.3), f * CF(0, 0.8, 0), rgb(110, 74, 60), M.SmoothPlastic, nil, PASS)
		for _, q in { { 0, 4.2, 4.4 }, { -2.2, 3, 3.2 }, { 2.2, 3, 3.2 } } do part(m, V(0.3, q[3], q[3]), f * CF(q[1], q[2], -0.05) * A(0, rad(90), 0), rgb(236, 138, 176), M.SmoothPlastic, "Cylinder", PASS) end
	end
	-- the pipe down, and taps over old bathtubs
	part(m, V(30, 2.4, 2.4), c * CF(0, 15.6, 0) * side, rgb(88, 104, 108), M.Metal, "Cylinder")
	for i = 0, 3 do
		local q = c * A(0, rad(i * 90), 0)
		part(m, V(0.7, 0.7, 7), q * CF(0, 6, -3.6), rgb(88, 104, 108), M.Metal, nil, PASS)
		part(m, V(0.7, 1.6, 0.7), q * CF(0, 5.4, -7), rgb(88, 104, 108), M.Metal, nil, PASS)
		part(m, V(7, 2.4, 3.8), q * CF(0, 2.4, -8), rgb(206, 202, 188), M.SmoothPlastic)
		part(m, V(6.2, 0.2, 3), q * CF(0, 3.55, -8), rgb(96, 150, 160), M.Glass, nil, PASS)
		part(m, V(0.2, 1.6, 0.2), q * CF(0, 4.3, -7), rgb(170, 214, 220), M.Glass, nil, { CanCollide = false, Transparency = 0.3, CastShadow = false })
	end
	-- faces of the missing
	for i, a in { 45, 225 } do
		local q = c * A(0, rad(a), 0) * CF(0, 0, -22)
		for _, x in { -5, 5 } do part(m, V(0.6, 9, 0.6), q * CF(x, 4.5, 0), WOOD, M.Wood) end
		part(m, V(11, 6, 0.4), q * CF(0, 6, 0), rgb(118, 92, 66), M.WoodPlanks)
		for k = 0, 13 do for _, e in { -1, 1 } do part(m, V(1.1, 1.4, 0.08), q * CF(-4.4 + (k % 7) * 1.46, k < 7 and 7.2 or 5, e * 0.26) * A(0, 0, rad(rng:NextNumber(-9, 9))), rgb(222, 212, 188):Lerp(rgb(170, 158, 134), rng:NextNumber()), nil, nil, PASS) end end
	end
	-- lamps round the edge, wired to the tower
	for i = 0, 9 do
		local a = i / 10 * 6.283
		local at = lamp(p, V(X + math.cos(a) * 88, y - 0.3, math.sin(a) * 88), math.atan2(math.cos(a), math.sin(a)), i % 3 ~= 1)
		if i % 2 == 0 then wire(p, at, V(X + math.cos(a) * 10.4, y + 29, math.sin(a) * 10.4), 9, 14) end
	end
	-- stalls stand where the old ones did, so the crop buyer is still at the third one round
	local cloths = { rgb(80, 104, 116), rgb(148, 78, 54), rgb(104, 108, 74), rgb(176, 130, 62), rgb(82, 106, 104), rgb(132, 72, 70) }
	local goods = { { rgb(168, 72, 52), rgb(96, 132, 140), rgb(196, 156, 72) }, { "C_CABBAGE", rgb(150, 144, 130) }, { rgb(92, 98, 100), rgb(128, 82, 54) }, { "C_TOMATO", "C_CARROT", "C_CORN", "C_CABBAGE", "C_PUMPKIN" }, { rgb(70, 110, 140), rgb(196, 190, 170) }, { "C_LETTUCE", rgb(176, 98, 60) } }
	local names = { "TINNED FOOD", "SOUP 5c", "PARTS", nil, "CLEAN WATER", "SWAPS" }
	for i = 0, 5 do
		local a = i / 6 * 6.28 + 0.5
		local at = V(X + math.cos(a) * 62, y, math.sin(a) * 62)
		stall(p, CFrame.lookAt(at, V(X, y, 0)), cloths[i + 1], goods[i + 1], names[i + 1])
	end
	for _, q in { { 34, 28 }, { -30, 36 }, { 28, -38 } } do crowds(p, V(X + q[1], y, q[2])) end
	-- beds of food made from pallets, where the flower boxes were
	for i = 0, 7 do
		local a = i / 8 * 6.283 + 0.2
		local at = CFrame.lookAt(V(X + math.cos(a) * 77, y, math.sin(a) * 77), V(X, y, 0))
		part(p, V(9, 1.6, 4), at * CF(0, 0.8, 0), rgb(116, 90, 64), M.WoodPlanks) part(p, V(8.4, 1.7, 3.4), at * CF(0, 0.8, 0), rgb(70, 52, 40), M.Ground)
		for k = -1, 1 do B.item(p, at, ({ "C_CARROT", "C_LETTUCE", "C_CABBAGE", "C_TOMATO" })[(i + k) % 4 + 1], k * 2.8, 0, 0, 1.6, 0.75) end
	end
end

-- The way in: containers stacked either side of the road, a name overhead, and scrap walls running off into the fields.
function T.gate(p, X, ground)
	local S = require(SS.Tools.Sites:Clone())
	local m = R.model(p, "Gate")
	local x = X - 366
	local colors = { rgb(120, 62, 46), rgb(58, 84, 98), rgb(104, 98, 62), rgb(92, 88, 82) }
	for i, z in { -24, 24 } do
		local y = ground(x, z) - 0.3
		S.container(m, CF(x, y, z) * A(0, rad(90 + i), 0), colors[i])
		S.container(m, CF(x + 1, y + 9.4, z) * A(0, rad(88 - i * 2), 0), colors[i + 2])
		nest(m, CF(x, y + 18.9, z) * A(0, rad(90), 0))
		R.sandbags(m, CF(x - 13, ground(x - 13, z * 0.8), z * 0.8) * A(0, rad(90), 0), 4, 3)
		R.drum(m, CF(x - 10, ground(x - 10, z * 0.62), z * 0.62), true)
		-- the wall: car doors, sheet metal and pallets on poles
		for k = 1, 12 do
			local zz = math.sign(z) * (32 + k * 8)
			local xx = x + k * k * 0.32
			local at = CF(xx, ground(xx, zz), zz) * A(0, rad(90 + rng:NextNumber(-6, 6)), 0)
			local h = rng:NextNumber(8, 13)
			local kind = rng:NextInteger(1, 3)
			part(m, V(8.6, h, kind == 3 and 0.8 or 0.5), at * CF(0, h / 2 - 0.8, 0) * A(0, 0, rad(rng:NextNumber(-4, 4))), kind == 1 and RUST:Lerp(rgb(120, 100, 84), rng:NextNumber()) or kind == 2 and colors[rng:NextInteger(1, 4)] or WOOD, kind == 3 and M.WoodPlanks or M.CorrodedMetal)
			part(m, V(0.7, h + 4, 0.7), at * CF(-4.2, h / 2, -0.7), IRON, M.CorrodedMetal)
			if k % 3 == 0 then part(m, V(0.6, 0.6, 12), at * CF(1, 3.6, 4.6) * A(rad(-38), 0, 0), WOOD, M.Wood, nil, PASS) end
		end
	end
	-- a wreck that used to stand in the gateway
	for _, d in workspace.Map.Wasteland:GetChildren() do
		if d:GetAttribute("Wreck") == "Wrecked Taxi" and math.abs(d:GetPivot().X - x + 36) < 14 and math.abs(d:GetPivot().Z) < 16 then d:PivotTo(d:GetPivot() + V(-6, 0, -26)) end
	end
	local y = ground(x, 0)
	for _, h in { 21, 27 } do part(m, V(1, 1, 40), CF(x - 1, y + h, 0), RUST, M.CorrodedMetal) end
	local b = part(m, V(30, 5.4, 0.6), CF(x - 1.6, y + 24, 0) * A(0, rad(90), 0) * A(0, 0, rad(1.5)), rgb(64, 78, 70), M.Metal)
	R.text(b, Enum.NormalId.Front, "MOSSBROOK", rgb(240, 226, 196)) R.text(b, Enum.NormalId.Back, "COME HOME SAFE", rgb(240, 226, 196))
	wire(m, V(x - 2, y + 20.4, -18), V(x - 2, y + 20.4, 18), 2.4, 10)
	light(part(m, V(0.4, 0.4, 0.4), CF(x - 3, y + 18, 0), WARM, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), WARM, 40, 1)
end

-- Everything in Mossbrook and the homes at Reedwater, without touching the rest of the map.
function T.build()
	rng = Random.new(5)
	local P = require(RS.Shared.Places:Clone())
	local map = workspace.Map
	local town = map.Town
	local X = P.Town.X
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
	local function ground(x, z) local r = workspace:Raycast(V(x, 470, z), V(0, -600, 0), rp) return r and r.Position.Y or 8 end
	for _, b in P.Buildings do
		if looks[b.id] or paint[b.id] then
			local old = town:FindFirstChild(b.id)
			if old then old:Destroy() end
			T.put(town, b, P.cf(b))
			task.wait()
		end
	end
	-- the old fountains were filled with real water
	for _, q in { V(X, 18, 0), V(410, 18, 960) } do workspace.Terrain:ReplaceMaterial(Region3.new(q - V(32, 14, 32), q + V(32, 26, 32)):ExpandToGrid(4), 4, M.Water, M.Air) end
	-- the old square's furniture makes way
	local keep = SS:FindFirstChild("ReplacedArt")
	for _, d in town:GetChildren() do
		if d:IsA("Model") then
			local at = d:GetPivot().Position
			if d.Name == "D_FOUNTAIN" or d.Name == "P_STALL" or d.Name == "StreetLamp" then d:Destroy()
			elseif d.Name == "D_LANTERN" then
				if math.abs(at.X - X) < 345 and math.abs((at * V(1, 0, 1) - V(X, 0, 0)).Magnitude - 88) > 3 then lamp(town, V(at.X, ground(at.X, at.Z), at.Z), at.Z > 0 and 0 or math.pi, rng:NextNumber() < 0.6)
				elseif math.abs(at.X - X) > 345 then lamp(town, V(at.X, ground(at.X, at.Z), at.Z), rng:NextNumber() * 6, true) end
				d:Destroy()
			elseif d.Name == "N_OAK" then
				R.asset(town, "PR_BareOak", CF(at.X, ground(at.X, at.Z) - 0.4, at.Z) * A(0, rng:NextNumber() * 6, 0), rng:NextNumber(1.7, 2.3))
				d:Destroy()
			end
		end
	end
	local boxes = map:FindFirstChild("MeadowArt") and map.MeadowArt:FindFirstChild("Market flowers")
	if boxes and keep then boxes.Parent = keep end
	if map:FindFirstChild("Mossbrook") then map.Mossbrook:Destroy() end
	local out = Instance.new("Folder")
	out.Name = "Mossbrook"
	T.square(out, X)
	task.wait()
	T.gate(out, X, ground)
	-- Reedwater's little square: a fire and a boat that will not float again
	local rx, rz, ry = 410, 960, 8.4
	crowds(out, V(rx, ry, rz))
	local boat = CF(rx - 14, ry + 1.4, rz + 15) * A(0, 0.7, rad(12))
	part(out, V(6, 1, 15), boat, rgb(96, 116, 118), M.WoodPlanks)
	for _, s in { -1, 1 } do part(out, V(0.6, 3.4, 15), boat * CF(s * 3.2, 1.4, 0) * A(0, 0, rad(-s * 14)), rgb(150, 74, 54), M.WoodPlanks) end
	part(out, V(6.6, 3.4, 0.6), boat * CF(0, 1.4, 7.4), rgb(150, 74, 54), M.WoodPlanks) for _, z in { -3, 2 } do part(out, V(6.4, 0.4, 1.6), boat * CF(0, 2, z), WOOD, M.WoodPlanks) end
	-- wires, a second row of ruins between the homes, and wrecks pushed off the road
	local function post(dx, dz) return V(X + dx, ground(X + dx, dz) - 1, dz) end
	R.poles(out, { post(-330, -30), post(-270, -30), post(-205, -30), post(-140, -32), post(-104, -60), post(-60, -112) })
	R.poles(out, { post(110, -40), post(118, 60), post(100, 130), post(50, 236) })
	for i, q in { { 34, -232, 30, 24, 0.3 }, { -190, 232, 28, 24, 2.4 }, { 250, 190, 32, 26, -1 }, { 160, -258, 28, 26, 0.5 } } do
		local x, z = X + q[1], q[2]
		R.house(out, CF(x, ground(x, z) + 0.2, z) * A(0, q[5], 0), q[3], q[4])
	end
	for _, q in { { -112, -70, 0.6 }, { -118, 74, 2 }, { 100, 104, 4 }, { 112, -72, 1 } } do R.asset(out, "PR_Salvage", CF(X + q[1], ground(X + q[1], q[2]), q[2]) * A(0, q[3], 0)) end
	for _, q in { { -100, -20, 90 }, { -100, 20, 90 } } do R.barrier(out, CF(X + q[1], 8.4, q[2]) * A(0, rad(q[3]), 0)) end
	out.Parent = map
	local w = map.Wasteland
	if w:FindFirstChild("Settlement") then w.Settlement:Destroy() end
	T.paving(w, P.Town)
	-- the cottage and the barn on the farm, and the player's house
	for _, id in { "keeper", "barn" } do
		local old = town:FindFirstChild(id)
		if old then old:Destroy() end
		B.building(town, P.byId[id], P.cf(P.byId[id]))
	end
	local C = require(RS.Shared.Config:Clone())
	local farm, levels = workspace.Farm, SS.HouseLevels
	farm.House:Destroy()
	levels:ClearAllChildren()
	local house = B.house(farm, C)
	for i = 2, 4 do house["Level" .. i].Parent = levels end
	return "town parts " .. #town:GetDescendants() .. ", square " .. #out:GetDescendants()
end

return T
