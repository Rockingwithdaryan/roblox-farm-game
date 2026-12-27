-- Editor helper: the places worth exploring outside the farm and the town. Ruins.build() calls this at the end.
-- To rebuild only these, and leave everything else alone:
-- require(game.ServerStorage.Tools.Sites:Clone()).build()
-- It replaces Map.Sites and the chests whose names start with "Site". Names and radii are in Shared.Places.Points.
local RS = game:GetService("ReplicatedStorage")
local R = require(game.ServerStorage.Tools.Ruins:Clone())
local V, CF, rgb, M, A = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local rad, part, model = math.rad, R.part, R.model
local S = {}
local rng
local IRON, RUST, DARK, CONCRETE, WOOD = rgb(92, 94, 98), rgb(132, 78, 50), rgb(40, 40, 44), rgb(142, 138, 130), rgb(104, 82, 62)
local OLIVE, WHITE = rgb(84, 90, 62), rgb(196, 192, 180)
local side = A(0, 0, rad(90))
local along = A(0, rad(90), 0) -- turns a cylinder's length onto Z
local PASS = { CanCollide = false }

-- A beam from a to b.
local function beam(p, a: Vector3, b: Vector3, t: number, color, mat)
	return part(p, V(t, t, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and V(1, 0, 0) or V(0, 1, 0)), color, mat or M.CorrodedMetal)
end
local function glow(p, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, bright, p
end
local function persist(m) m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent return m end

-- BUILDINGS ---------------------------------------------------------------------
-- An office block: bands of glass, many panes gone, and a slanting break at the top.
function S.office(p, cf, w, floors)
	local m = persist(model(p, "Office"))
	local tint = ({ rgb(58, 78, 88), rgb(70, 82, 76), rgb(84, 76, 66) })[rng:NextInteger(1, 3)]
	local frame = CONCRETE:Lerp(rgb(96, 92, 90), rng:NextNumber())
	local bite = rng:NextNumber(0.25, 0.5) -- how much of the top is torn away
	for f = 0, floors - 1 do
		local left = math.clamp((floors - f) / (floors * bite), 0.25, 1)
		local lw, off = w * left, -(1 - left) * w / 2
		part(m, V(lw, 1.4, w), cf * CF(off, f * 14, 0) * A(0, 0, left < 1 and rad(rng:NextNumber(-3, 0)) or 0), frame, M.Concrete)
		part(m, V(lw * 0.7, 12.6, w * 0.7), cf * CF(off, f * 14 + 7, 0), rgb(44, 47, 50), M.Slate)
		for _, z in { -1, 1 } do
			for _, x in { -0.25, 0.25 } do if rng:NextNumber() < 0.68 then part(m, V(lw / 2 - 0.8, 11, 0.5), cf * CF(off + x * lw, f * 14 + 7, z * (w / 2 - 0.5)), tint, M.Glass, nil, { Transparency = 0.12, Reflectance = 0.05 }) end end
			part(m, V(1.6, 12.6, 1.6), cf * CF(off + z * (lw / 2 - 0.8), f * 14 + 7, w / 2 - 0.8), frame, M.Concrete)
			part(m, V(1.6, 12.6, 1.6), cf * CF(off + z * (lw / 2 - 0.8), f * 14 + 7, -w / 2 + 0.8), frame, M.Concrete)
			for _, q in { -0.25, 0.25 } do if rng:NextNumber() < (z == 1 and left < 1 and 0.1 or 0.68) then part(m, V(0.5, 11, w / 2 - 2), cf * CF(off + z * (lw / 2 - 0.5), f * 14 + 7, q * w), tint, M.Glass, nil, { Transparency = 0.12, Reflectance = 0.05 }) end end
		end
		if left < 1 then beam(m, (cf * CF(off + lw / 2 - 2, f * 14 + 1, rng:NextNumber(-w / 3, w / 3))).Position, (cf * CF(off + lw / 2 + rng:NextNumber(5, 10), f * 14 + rng:NextNumber(-3, 7), rng:NextNumber(-w / 3, w / 3))).Position, 0.8, RUST) end
	end
	R.rubble(m, cf * CF(w / 2 + 5, 0, rng:NextNumber(-8, 8)), 13)
end
-- A gutted block with every floor open and a ramp up through each one. The way in is at -Z. Returns the roof.
function S.climb(p, cf, w, floors)
	local m = persist(model(p, "OpenTower"))
	local h, half = 13, w / 2
	local strip = 9
	for f = 0, floors do
		local y = f * h
		part(m, V(w - strip * 2, 1, w), cf * CF(0, y, 0), CONCRETE, M.Concrete)
		-- the ramp from the floor below comes up through one side, and the sides take turns
		local hole = f > 0 and (f % 2 == 1 and -1 or 1) or 0
		for _, s in { -1, 1 } do
			local x = s * (half - strip / 2)
			if s == hole then
				part(m, V(strip, 1, half - 12), cf * CF(x, y, 12 + (half - 12) / 2), CONCRETE, M.Concrete)
				part(m, V(strip, 1, half - 12), cf * CF(x, y, -12 - (half - 12) / 2), CONCRETE, M.Concrete)
				local a, b = (cf * CF(x, y - h + 0.1, -12)).Position, (cf * CF(x, y + 0.1, 12)).Position
				part(m, V(strip - 1, 0.8, (b - a).Magnitude + 0.6), CFrame.lookAt((a + b) / 2, b), rgb(120, 114, 104), M.DiamondPlate)
				beam(m, (cf * CF(x - s * 4.6, y - h + 3.4, -12)).Position, (cf * CF(x - s * 4.6, y + 3.4, 12)).Position, 0.4, RUST)
			else part(m, V(strip, 1, w), cf * CF(x, y, 0), CONCRETE, M.Concrete) end
		end
		if f < floors then
			for _, x in { -1, 1 } do for _, z in { -1, 0, 1 } do part(m, V(2.4, h, 2.4), cf * CF(x * (half - 1.2), y + h / 2, z * (half - 1.2)), rgb(118, 112, 104), M.Concrete) end end
			part(m, V(2.4, h, 2.4), cf * CF(0, y + h / 2, half - 1.2), rgb(118, 112, 104), M.Concrete)
		end
		-- what is left of the outer walls: low, broken, with gaps to look out of
		for i = 0, 3 do
			local face = cf * A(0, rad(i * 90), 0)
			for k = -2, 2 do
				local door = f == 0 and i == 0 and k == 0
				local tall = f < floors and rng:NextNumber() < 0.3
				if not door and rng:NextNumber() < 0.88 then
					local ht = tall and h - 1 or rng:NextNumber(3, 4.6)
					part(m, V(w / 5 - 0.3, ht, 0.8), face * CF(k * w / 5, y + ht / 2 + 0.5, -half + 0.4), rgb(134, 122, 106):Lerp(rgb(104, 92, 82), rng:NextNumber()), M.Brick)
				end
			end
		end
		-- left behind on each floor
		if f > 0 and f < floors then
			for _ = 1, 3 do
				local at = cf * CF(rng:NextNumber(-half + 13, half - 13), y + 0.5, rng:NextNumber(-half + 5, half - 5)) * A(0, rng:NextNumber() * 6, 0)
				local k = rng:NextInteger(1, 3)
				if k == 1 then -- desk
					part(m, V(6, 0.4, 3), at * CF(0, 2.6, 0), WOOD, M.WoodPlanks)
					for _, x in { -2.6, 2.6 } do part(m, V(0.4, 2.4, 2.6), at * CF(x, 1.2, 0), IRON, M.Metal) end
					part(m, V(1.8, 1.4, 0.3), at * CF(0.6, 3.5, 0) * A(rad(-12), 0.3, 0), DARK, M.SmoothPlastic)
				elseif k == 2 then -- filing cabinets
					part(m, V(2, 4.6, 2.2), at * CF(0, 2.3, 0), rgb(98, 108, 102), M.CorrodedMetal)
					part(m, V(2, 4.6, 2.2), at * CF(3.6, 1.1, 0) * A(0, 0, rad(86)), rgb(110, 104, 88), M.CorrodedMetal)
				else R.rubble(m, at, 4) end
			end
		end
	end
	return cf * CF(0, floors * h + 0.5, 0)
end
-- A raised highway along local -Z, broken off at the far end, with a fallen slab to walk up at the near end.
function S.highway(p, cf, spans, high)
	for i = 0, spans - 1 do
		local at = cf * CF(0, high, -i * 40)
		local dip = i == spans - 1 and A(rad(-7), 0, rad(3)) or A(0, 0, rad(rng:NextNumber(-0.6, 0.6)))
		part(p, V(26, 2, 39.6), at * dip, rgb(78, 75, 72), M.Asphalt)
		for _, x in { -12.6, 12.6 } do if rng:NextNumber() < 0.85 then part(p, V(0.8, 3, 39), at * dip * CF(x, 2.4, 0), CONCRETE, M.Concrete) end end
		part(p, V(0.6, 0.1, 18), at * dip * CF(0, 1.06, 0), rgb(176, 146, 70), M.Concrete, nil, PASS)
		part(p, V(22, 2.6, 4), at * CF(0, -2.2, 14), CONCRETE, M.Concrete)
		for _, x in { -7, 7 } do part(p, V(3.4, high + 2, 3.4), at * CF(x, -high / 2 - 2, 14), CONCRETE, M.Concrete) end
	end
	-- the slab that fell makes the ramp
	local top, foot = (cf * CF(0, high + 0.6, 19)).Position, (cf * CF(0, -0.6, 19 + high * 2.1)).Position
	part(p, V(25, 1.8, (top - foot).Magnitude + 1), CFrame.lookAt((top + foot) / 2 - V(0, 0.5, 0), top), rgb(84, 80, 76), M.Asphalt)
	for _ = 1, 5 do local x = rng:NextNumber(-11, 11) beam(p, (cf * CF(x, high, -spans * 40 + 22)).Position, (cf * CF(x + rng:NextNumber(-1, 1), high - rng:NextNumber(1, 5), -spans * 40 + 14)).Position, 0.5, RUST) end
	R.rubble(p, cf * CF(0, 0, -spans * 40 + 8), 14)
end
function S.container(p, cf, color)
	part(p, V(9, 9.4, 22), cf * CF(0, 4.7, 0), color, M.CorrodedMetal)
	for _, x in { -4.6, 4.6 } do for i = -4, 4 do part(p, V(0.3, 8.6, 0.8), cf * CF(x, 4.7, i * 2.4), color:Lerp(DARK, 0.25), M.CorrodedMetal, nil, { CastShadow = false }) end end
	for _, x in { -2.2, 2.2 } do part(p, V(4.2, 8.6, 0.3), cf * CF(x, 4.7, -11.1), color:Lerp(DARK, 0.15), M.Metal) part(p, V(0.3, 8.4, 0.3), cf * CF(x * 0.4, 4.7, -11.4), IRON, M.Metal) end
end
-- A hollow tube of plates along Z, for aircraft. open: which of the 12 plates are missing
function S.hull(p, cf, long, r, color, open)
	for i = 0, 11 do
		if not (open and open[i]) then
			local low = i >= 7 and i <= 11
			part(p, V(r * 0.54, 0.6, long - rng:NextNumber(0, 3)), cf * A(0, 0, rad(i * 30)) * CF(0, r, 0), low and rgb(108, 110, 114) or color, M.Metal)
		end
	end
	part(p, V(r * 1.72, 0.5, long), cf * CF(0, -r * 0.45, 0), rgb(74, 70, 68), M.DiamondPlate)
end

-- PLACES ------------------------------------------------------------------------
-- c: { ground, seat, chest, road } . All spots are in world studs.
function S.city(p, c)
	local y = c.ground(-930, -335)
	local function at(x, z, yaw) return CF(x, y - 0.4, z) * A(0, yaw or 0, 0) end
	-- streets
	local streets = model(p, "Streets")
	c.road(streets, V(-1175, 0, -335), V(-655, 0, -335), 22)
	for _, x in { -1052, -930, -790 } do c.road(streets, V(x, 0, -445), V(x, 0, -347), 18) c.road(streets, V(x, 0, -323), V(x, 0, -200), 18) end
	c.road(streets, V(-930, 0, -200), V(-930, 0, -14), 18)
	task.wait()
	-- pavements
	for _, a in { { -1175, -1062 }, { -1042, -940 }, { -920, -800 }, { -780, -655 } } do for _, b in { { -455, -347 }, { -323, -226 } } do
		part(p, V(a[2] - a[1], 2, b[2] - b[1]), CF((a[1] + a[2]) / 2, y - 0.35, (b[1] + b[2]) / 2), rgb(112, 106, 98), M.Pavement)
		part(p, V(a[2] - a[1] + 1, 1.8, b[2] - b[1] + 1), CF((a[1] + a[2]) / 2, y - 0.4, (b[1] + b[2]) / 2), rgb(146, 140, 130), M.Concrete)
	end end
	-- blocks. The tall ones stand in the middle so the skyline has a peak
	for _, q in { { -1140, -400, 44, 10 }, { -1092, -272, 42, 13 }, { -1012, -412, 46, 19 }, { -968, -268, 40, 22 }, { -872, -400, 48, 24 }, { -832, -270, 38, 15 }, { -748, -404, 44, 17 }, { -690, -276, 40, 11 } } do
		S.office(p, at(q[1], q[2], rad(90 * rng:NextInteger(0, 3))), q[3], q[4])
		task.wait()
	end
	for _, q in { { -1148, -268, 38, 9 }, { -1076, -428, 34, 15 }, { -960, -432, 34, 12 }, { -735, -262, 34, 13 }, { -684, -418, 40, 20 } } do
		R.tower(p, at(q[1], q[2], 0) * A(rad(rng:NextNumber(-2, 2)), 0, rad(rng:NextNumber(-2, 2))), q[3], q[4])
		task.wait()
	end
	-- one leans on its neighbor, and one lies where it fell
	R.tower(p, CF(-1026, y - 5, -272) * A(0, 0, rad(-13)), 34, 13)
	R.tower(p, CF(-828, y + 13, -372) * A(rad(-90), 0, 0) * A(0, rad(8), 0), 30, 6)
	-- the open tower: climb it for the view
	local roof = S.climb(p, at(-880, -284, 0) * CF(0, 0.7, 0), 50, 8)
	c.chest("City", roof.Position + V(8, 0, 12), 7)
	local mast = part(p, V(1, 26, 1), roof * CF(-12, 13, 14), RUST, M.CorrodedMetal)
	part(p, V(1.6, 1.6, 1.6), mast.CFrame * CF(0, 13.6, 0), rgb(255, 60, 46), M.Neon, "Ball")
	R.sign(p, at(-880, -314, 0) * CF(-17, 0, 0), "SKYLINE TOWER\nROOF ACCESS", rgb(74, 88, 96), 14)
	-- the highway over the south edge, with a bus hanging off the end
	S.highway(p, CF(-745, y, -212) * A(0, rad(90), 0), 10, 25)
	R.bus(p, CF(-1132, y + 25.6, -212) * A(0, rad(90), 0) * A(rad(-9), 0, 0), "Hanging Bus")
	-- traffic that never moved
	for i, q in { { -1120, -330, 1.5 }, { -1086, -340, 1.7 }, { -1000, -331, 1.4 }, { -985, -341, 1.9 }, { -905, -329, 1.2 }, { -850, -341, 1.6 }, { -760, -330, 1.8 }, { -700, -340, 1.3 }, { -1052, -390, 0.2 }, { -927, -390, 3 }, { -787, -300, 0.1 }, { -933, -250, 3.3 }, { -1048, -290, 0 } } do
		R.car(p, c.seat(q[1], q[2], q[3]), ({ "City Taxi", "Crushed Hatchback", "Burnt-out Van", "Police Cruiser" })[i % 4 + 1])
	end
	for _, q in { { -940, -322, 0 }, { -920, -322, 0 }, { -800, -330, 90 }, { -1062, -322, 20 } } do R.barrier(p, at(q[1], q[2], rad(q[3])) * CF(0, 0.4, 0)) end
	for _, q in { { -968, -325 }, { -812, -324 }, { -1070, -346 }, { -720, -346 } } do R.drum(p, at(q[1], q[2]) * CF(0, 0.4, 0), true) end
	-- street lamps, most of them bent
	for i = 0, 11 do
		local l = at(-1160 + i * 44, i % 2 == 0 and -322 or -348) * A(rad(rng:NextNumber(-10, 10)), 0, rad(rng:NextNumber(-10, 10)))
		part(p, V(0.8, 22, 0.8), l * CF(0, 11, 0), IRON, M.CorrodedMetal)
		part(p, V(0.6, 0.6, 7), l * CF(0, 21.8, i % 2 == 0 and -3 or 3), IRON, M.CorrodedMetal)
	end
	R.sign(p, c.seat(-906, -34, 0) * A(0, rad(180), 0), "ASHFALL CITY\nPOPULATION 0", rgb(140, 62, 44), 18)
	R.sign(p, c.seat(-908, -190, 0) * A(0, rad(180), 0), "DOWNTOWN", rgb(62, 92, 74), 13)
	R.poles(p, { V(-950, c.ground(-950, -30) - 1, -30), V(-950, c.ground(-950, -90) - 1, -90), V(-950, c.ground(-950, -150) - 1, -150) })
end

function S.crash(p, c)
	local x, z = 500, -1095
	local y = c.ground(x, z)
	local cf = CF(x, y + 5.4, z) * A(0, rad(62), 0)
	-- the furrow it cut
	for i = 0, 8 do part(p, V(16 - i, 0.3, 14), CF((cf * CF(rng:NextNumber(-2, 2), 0, 62 + i * 11)).Position * V(1, 0, 1) + V(0, y, 0)) * cf.Rotation, rgb(70, 56, 44), M.Mud, nil, PASS) end
	local rear = persist(model(p, "AirlinerRear"))
	S.hull(rear, cf * CF(0, 1, 22), 58, 9, WHITE, { [1] = true })
	for _, s in { -1, 1 } do part(rear, V(0.2, 1.6, 54), cf * CF(s * 8.9, 2.6, 22), rgb(150, 60, 44), M.Metal) for i = 0, 8 do part(rear, V(0.25, 1.6, 1.3), cf * CF(s * 9.1, 4.6, 46 - i * 5.6), rgb(30, 36, 40), M.Glass) end end
	part(rear, V(1.4, 24, 13), cf * CF(0, 19, 46) * A(rad(-14), 0, 0), rgb(150, 60, 44), M.Metal)
	for _, s in { -1, 1 } do part(rear, V(15, 0.9, 8), cf * CF(s * 12, 7, 47) * A(0, rad(s * -18), rad(s * 5)), WHITE, M.Metal) end
	part(rear, V(9, 0.6, 12), cf * CF(0, -5, 55) * A(rad(24), 0, 0), rgb(120, 118, 112), M.DiamondPlate) -- a loose plate to walk in on
	for i = 0, 6 do for _, s in { -1, 1 } do
		local seat = cf * CF(s * 4.4, -2.8, 2 + i * 6) * A(rad(rng:NextNumber(-8, 8)), 0, rad(rng:NextNumber(-10, 10)))
		if rng:NextNumber() < 0.8 then
			part(rear, V(4.6, 0.8, 2.4), seat * CF(0, 1.4, 0), rgb(58, 74, 96), M.Fabric)
			part(rear, V(4.6, 3.4, 0.7), seat * CF(0, 3, 1.4) * A(rad(12), 0, 0), rgb(58, 74, 96), M.Fabric)
		end
	end end
	-- the nose broke off and rolled
	local nose = persist(model(p, "AirlinerNose"))
	local n = cf * CF(15, 2, -42) * A(0, rad(-34), rad(24))
	S.hull(nose, n, 30, 9, WHITE, { [3] = true, [4] = true })
	for i, q in { 8.6, 7.4, 5.6, 3.2 } do part(nose, V(3, q * 2, q * 2), n * CF(0, -0.4 * i, -15 - i * 2.8) * along, i == 4 and DARK or WHITE, M.Metal, "Cylinder") end
	part(nose, V(9, 2.6, 0.6), n * CF(0, 5.6, -21) * A(rad(-38), 0, 0), rgb(28, 34, 38), M.Glass)
	-- wings and engines
	for _, s in { -1, 1 } do
		part(rear, V(56, 1.6, 15), cf * CF(s * 34, -3.4, 2) * A(0, rad(s * -24), rad(s * (s == 1 and 7 or -3))), rgb(168, 166, 160), M.Metal)
		local e = cf * CF(s * 30, -3, s == 1 and -26 or -10) * A(0, rad(s * 30), 0)
		part(rear, V(13, 7, 7), e * along, rgb(112, 114, 118), M.Metal, "Cylinder")
		part(rear, V(13.2, 5.6, 5.6), e * along, DARK, M.SmoothPlastic, "Cylinder")
		rear:SetAttribute("Wreck", "Jet Engine")
		if s == 1 then rear.PrimaryPart = rear:GetChildren()[#rear:GetChildren() - 1] end
	end
	for i = 1, 14 do
		local q = cf * CF(rng:NextNumber(-34, 34), 0, rng:NextNumber(-60, 60))
		local b = CF(q.X, c.ground(q.X, q.Z) + 0.8, q.Z) * A(0, rng:NextNumber() * 6, 0)
		part(p, V(2.6, 1.7, 1.2), b, ({ rgb(110, 50, 44), rgb(54, 66, 88), rgb(104, 94, 60) })[i % 3 + 1], M.Fabric)
	end
	for _, q in { { 24, -20 }, { -20, 30 } } do local f = cf * CF(q[1], 0, q[2]) R.drum(p, CF(f.X, c.ground(f.X, f.Z), f.Z), true) end
	c.chest("Crash", (cf * CF(-4.6, -2.8, 36)).Position, 8, cf * A(0, rad(-90), 0))
	local s = cf * CF(-22, 0, 74)
	R.sign(p, CF(s.X, c.ground(s.X, s.Z), s.Z) * A(0, rad(62), 0) * A(0, rad(180), 0), "FLIGHT 209\nNO SURVIVORS", rgb(140, 62, 44), 15)
end

function S.camp(p, c)
	local x, z = 1470, -1290
	local y = c.ground(x, z)
	local cf = CF(x, y, z)
	-- walls of barriers and sandbags, with the way in on the south side
	for i = 0, 3 do
		local f = cf * A(0, rad(i * 90), 0)
		for k = -4, 4 do
			if not (i == 2 and math.abs(k) < 1) then
				local q = f * CF(k * 13, 0, -58)
				local g = CF(q.X, c.ground(q.X, q.Z), q.Z) * f.Rotation
				if (k + i) % 3 == 0 then R.sandbags(p, g, 5, 4) else R.barrier(p, g) end
			end
		end
	end
	local function on(dx, dz, yaw) return CF(x + dx, c.ground(x + dx, z + dz), z + dz) * A(0, rad(yaw or 0), 0) end
	-- tents
	for i, q in { { -36, -28, 0 }, { -36, 2, 0 }, { -36, 32, 0 }, { 8, -40, 90 } } do
		local t = on(q[1], q[2], q[3])
		for _, s in { -1, 1 } do part(p, V(0.4, 15, 22), t * CF(s * 5.4, 6, 0) * A(0, 0, rad(s * 46)), OLIVE, M.Fabric) end
		part(p, V(18, 0.2, 22), t * CF(0, 0.1, 0), rgb(92, 82, 66), M.Fabric)
		part(p, V(0.5, 11, 0.5), t * CF(0, 5.4, 10), WOOD, M.Wood)
		if i ~= 4 then for _, s in { -1, 1 } do part(p, V(3.4, 0.6, 7.6), t * CF(s * 4, 1.7, 0), rgb(110, 112, 88), M.Fabric) part(p, V(3.2, 1.4, 0.4), t * CF(s * 4, 0.8, 0), IRON, M.Metal) end end
	end
	-- watchtower with a ladder
	local w = on(36, -36)
	local tower = persist(model(p, "Watchtower"))
	for _, a in { -1, 1 } do for _, b in { -1, 1 } do part(tower, V(1.2, 34, 1.2), w * CF(a * 6, 16, b * 6), WOOD, M.Wood) end end
	for i = 0, 3 do local f = w * A(0, rad(i * 90), 0) beam(tower, (f * CF(-6, 2, -6)).Position, (f * CF(6, 22, -6)).Position, 0.7, WOOD, M.Wood) end
	part(tower, V(16, 1, 16), w * CF(0, 24, 0), WOOD, M.WoodPlanks)
	for i = 0, 3 do if i ~= 2 then part(tower, V(16, 3.4, 0.5), w * A(0, rad(i * 90), 0) * CF(0, 26, -7.8), OLIVE, M.WoodPlanks) end end
	part(tower, V(18, 0.8, 18), w * CF(0, 33.4, 0) * A(rad(4), 0, 0), RUST, M.CorrodedMetal)
	local lad = Instance.new("TrussPart")
	lad.Size, lad.CFrame, lad.Anchored, lad.Color, lad.Material, lad.Parent = V(2, 26, 2), w * CF(0, 13, 9.2), true, IRON, M.Metal, tower
	-- the helicopter that never left
	local h = on(16, 14, 24)
	local heli = persist(model(p, "Helicopter"))
	local b = h * CF(0, 4.6, 0) * A(0, 0, rad(14))
	heli.PrimaryPart = part(heli, V(8, 7.4, 17), b, OLIVE, M.Metal)
	part(heli, V(7.4, 5, 5), b * CF(0, -0.8, -10.6), OLIVE, M.Metal)
	part(heli, V(6.8, 4, 4), b * CF(0, 2.6, -9.6) * A(rad(-34), 0, 0), rgb(34, 42, 44), M.Glass, nil, { Transparency = 0.2 })
	for _, s in { -1, 1 } do part(heli, V(0.2, 5.4, 7), b * CF(s * 4.05, 0.4, 0), DARK, M.SmoothPlastic) part(heli, V(0.7, 0.7, 19), b * CF(s * 4.6, -5, -1), IRON, M.Metal) end
	part(heli, V(22, 2.6, 2.6), b * CF(0, 1.6, 19) * along, OLIVE, M.Metal, "Cylinder")
	part(heli, V(0.7, 9, 4), b * CF(0, 5, 29) * A(rad(-18), 0, 0), OLIVE, M.CorrodedMetal)
	part(heli, V(2, 3, 3), b * CF(0, 4.8, 0) * side, IRON, M.Metal, "Cylinder")
	part(heli, V(42, 0.4, 1.8), b * CF(6, 6.2, 0) * A(0, rad(30), rad(-6)), DARK, M.Metal)
	part(heli, V(24, 0.4, 1.8), b * CF(-4, 5, 10) * A(0, rad(112), rad(18)), DARK, M.Metal)
	heli:SetAttribute("Wreck", "Downed Helicopter")
	-- supplies
	for i, q in { { 40, 34 }, { 44, 30 }, { 40, 38 }, { -8, -20 }, { -12, -22 }, { 30, -8 } } do
		part(p, V(4, 3.4, 4), on(q[1], q[2], rng:NextNumber(-20, 20)) * CF(0, 1.7, 0), OLIVE:Lerp(WOOD, 0.3), M.WoodPlanks)
		if i % 2 == 1 then part(p, V(3.6, 2.8, 3.6), on(q[1], q[2], rng:NextNumber(-30, 30)) * CF(0, 4.8, 0), OLIVE, M.WoodPlanks) end
	end
	R.car(p, on(-10, 40, 70), "Army Jeep") R.car(p, on(6, 74, 12), "Army Jeep")
	R.drum(p, on(-14, 6), true) R.drum(p, on(12, 46), true) R.drum(p, on(44, 0)) R.drum(p, on(47, 3))
	R.sign(p, on(-22, 68, 180), "CAMP HALDEN\nMILITARY ZONE", rgb(76, 92, 70), 17)
	c.chest("Camp", (w * CF(-3, 24.5, -3)).Position, 9, w)
end

function S.fair(p, c)
	local x, z = -1150, 1335
	local y = c.ground(x, z)
	local function on(dx, dz, yaw) return CF(x + dx, c.ground(x + dx, z + dz), z + dz) * A(0, rad(yaw or 0), 0) end
	-- the big wheel, missing a bite, with cabins on the ground below
	local wheel = persist(model(p, "BigWheel"))
	local hub = on(10, 30, 0) * CF(0, 52, 0) * A(0, 0, rad(4))
	local r = 44
	for _, zz in { -4, 4 } do
		for i = 0, 15 do
			if i ~= 2 and i ~= 3 then
				local a, b = i / 16 * math.pi * 2, (i + 1) / 16 * math.pi * 2
				beam(wheel, (hub * CF(math.cos(a) * r, math.sin(a) * r, zz)).Position, (hub * CF(math.cos(b) * r, math.sin(b) * r, zz)).Position, 1.2, rgb(150, 66, 52))
				if i % 2 == 0 then beam(wheel, (hub * CF(0, 0, zz)).Position, (hub * CF(math.cos(a) * r, math.sin(a) * r, zz)).Position, 0.7, WHITE) end
			end
		end
		for _, s in { -1, 1 } do beam(wheel, (hub * CF(0, 0, zz * 1.8)).Position, on(10 + s * 26, 30 + zz * 1.8).Position - V(0, 1, 0), 2.4, rgb(86, 106, 112)) end
	end
	part(wheel, V(16, 6, 6), hub * along, IRON, M.Metal, "Cylinder")
	local tints = { rgb(164, 92, 66), rgb(92, 124, 120), rgb(172, 146, 78), rgb(122, 86, 110) }
	local function cabin(cf, color)
		part(wheel, V(6, 3, 5.4), cf * CF(0, -5, 0), color, M.CorrodedMetal)
		part(wheel, V(6.6, 0.8, 6), cf * CF(0, 0.6, 0), color, M.CorrodedMetal)
		for _, a in { -2.6, 2.6 } do for _, b in { -2.3, 2.3 } do part(wheel, V(0.4, 4.4, 0.4), cf * CF(a, -1.8, b), WHITE, M.Metal) end end
	end
	for i = 0, 15, 2 do if i ~= 2 and i ~= 10 then
		local a = i / 16 * math.pi * 2
		cabin(CF((hub * CF(math.cos(a) * r, math.sin(a) * r, 0)).Position) * A(0, 0, rad(rng:NextNumber(-14, 14))), tints[i / 2 % 4 + 1])
	end end
	cabin(on(48, 14, 40) * CF(0, 4, 0) * A(0, 0, rad(70)), tints[1]) cabin(on(-26, 6, 10) * CF(0, 6, 0) * A(rad(12), 0, 0), tints[3])
	-- the carousel, its roof slumped to one side
	local k = on(-46, -30)
	part(p, V(1.4, 38, 38), k * CF(0, 0.7, 0) * side, rgb(136, 96, 74), M.WoodPlanks, "Cylinder")
	part(p, V(18, 5, 5), k * CF(0, 9, 0) * side, rgb(176, 156, 110), M.Metal, "Cylinder")
	for i = 0, 3 do part(p, V(1.4, 40 - i * 10, 40 - i * 10), k * CF(0, 18 + i * 1.4, 0) * A(rad(7), 0, 0) * side, i % 2 == 0 and rgb(158, 70, 58) or WHITE, M.Fabric, "Cylinder") end
	for i = 0, 9 do if i % 4 ~= 3 then
		local h = k * A(0, rad(i * 36), 0) * CF(0, 0, -14)
		part(p, V(0.4, 16, 0.4), h * CF(0, 9, 0), rgb(190, 166, 96), M.Metal)
		local by = 4 + i % 3
		part(p, V(1.8, 2, 4.6), h * along * CF(0, by, 0), tints[i % 4 + 1], M.Wood)
		part(p, V(1.2, 3, 1.4), h * along * CF(0, by + 1.7, -2.4) * A(rad(-26), 0, 0), tints[i % 4 + 1], M.Wood)
		part(p, V(1.1, 1.2, 2.4), h * along * CF(0, by + 3, -3.4), tints[i % 4 + 1], M.Wood)
		for _, a in { -0.6, 0.6 } do for _, b in { -1.7, 1.7 } do part(p, V(0.5, 2.2, 0.5), h * along * CF(a, by - 1.8, b) * A(rad(b * 14), 0, 0), WOOD, M.Wood) end end
	end end
	-- stalls with striped awnings
	for i, q in { { 40, -34, 0, "DUCK SHOOT" }, { 64, -30, -12, "SWEETS" }, { 86, -14, -50, "RING TOSS" } } do
		local s = on(q[1], q[2], q[3] + 180)
		part(p, V(15, 3.6, 2), s * CF(0, 1.8, -4), tints[i], M.WoodPlanks)
		part(p, V(15, 10, 0.6), s * CF(0, 5, 5), WOOD, M.WoodPlanks)
		for _, a in { -7, 7 } do part(p, V(0.6, 10, 0.6), s * CF(a, 5, -4.6), WOOD, M.Wood) end
		for n = -3, 3 do part(p, V(2.2, 0.4, 12), s * CF(n * 2.2, 10.4, -0.6) * A(rad(-13), 0, 0), n % 2 == 0 and tints[i] or WHITE, M.Fabric) end
		R.text(part(p, V(12, 2.6, 0.4), s * CF(0, 12.6, -5.6) * A(0, 0, rad(rng:NextNumber(-7, 7))), DARK, M.WoodPlanks), Enum.NormalId.Front, q[4], rgb(238, 210, 140))
	end
	-- the gate faces the farm, to the north
	local g = on(20, -84, 0)
	for _, s in { -1, 1 } do part(p, V(4, 22, 4), g * CF(s * 17, 11, 0), rgb(150, 66, 52), M.WoodPlanks) part(p, V(5.4, 5.4, 5.4), g * CF(s * 17, 24, 0), rgb(190, 160, 90), M.Metal, "Ball") end
	R.text(part(p, V(46, 8, 1), g * CF(0, 20, -3) * A(0, 0, rad(-4)), rgb(92, 124, 120), M.WoodPlanks), Enum.NormalId.Front, "SUNNY ACRES FUNFAIR", rgb(246, 222, 150))
	R.car(p, on(48, -92, 60), "Ice Cream Van") R.drum(p, on(0, -60), true) R.drum(p, on(56, 40), true)
	R.tires(p, on(-10, -70), 3)
	c.chest("Fair", k.Position + V(0, 1.4, 8), 10)
end

function S.fuel(p, c)
	local x, z = 660, 340
	local cf = CF(x, c.ground(x, z), z) * A(0, rad(90), 0)
	part(p, V(74, 0.8, 58), cf * CF(0, 0, -4), rgb(84, 80, 76), M.Asphalt)
	-- canopy, one leg buckled
	local top = cf * CF(0, 15, -16) * A(rad(3), 0, rad(-6))
	part(p, V(44, 2.4, 24), top, WHITE, M.CorrodedMetal)
	part(p, V(44.4, 1, 24.4), top * CF(0, 0.2, 0), rgb(164, 62, 46), M.Metal)
	for _, a in { -16, 16 } do for _, b in { -7, 7 } do
		local e = top * CF(a, -1, b)
		beam(p, e.Position, V(e.X, cf.Y, e.Z) + cf.RightVector * (a > 0 and b < 0 and 5 or 0), 1.6, IRON)
	end end
	for _, a in { -10, 10 } do
		part(p, V(7, 1, 14), cf * CF(a, 0.8, -16), CONCRETE, M.Concrete)
		for _, b in { -4, 4 } do
			local q = cf * CF(a, 1.3, -16 + b) * (a > 0 and b > 0 and A(0, 0, rad(68)) or CF())
			part(p, V(3, 6, 2), q * CF(0, 3, 0), rgb(164, 62, 46), M.CorrodedMetal)
			part(p, V(2.4, 1.6, 2.1), q * CF(0, 4.6, 0), rgb(36, 42, 44), M.SmoothPlastic)
			part(p, V(0.4, 2.6, 0.5), q * CF(1.7, 3.4, 0), DARK, M.Rubber)
		end
	end
	-- the shop: walk in through the broken front
	local s = cf * CF(0, 0.4, 14)
	part(p, V(44, 0.4, 22), s, rgb(150, 140, 122), M.Slate)
	part(p, V(44, 13, 1), s * CF(0, 6.5, 11), rgb(150, 136, 112), M.Brick)
	for _, a in { -22, 22 } do part(p, V(1, 13, 22), s * CF(a, 6.5, 0), rgb(150, 136, 112), M.Brick) end
	part(p, V(44, 3, 1), s * CF(0, 11.5, -11), rgb(150, 136, 112), M.Brick)
	for _, a in { -17, 17 } do part(p, V(10, 3.6, 1), s * CF(a, 1.8, -11), rgb(150, 136, 112), M.Brick) part(p, V(4, 6.4, 0.2), s * CF(a + 2, 6.8, -11), rgb(120, 140, 140), M.Glass, nil, { Transparency = 0.5 }) end
	part(p, V(46, 1, 24), s * CF(0, 13.4, 0) * A(rad(1.5), 0, 0), RUST, M.CorrodedMetal)
	R.text(part(p, V(26, 3.4, 0.6), s * CF(0, 12, -11.8) * A(0, 0, rad(3)), rgb(164, 62, 46), M.Metal), Enum.NormalId.Front, "LAST STOP FUEL", rgb(246, 232, 200))
	for i = -1, 1 do
		local q = s * CF(i * 10, 0.2, 1) * (i == 1 and CF(0, 1.4, 0) * A(rad(72), 0, 0) or CF())
		part(p, V(7, 6, 0.4), q * CF(0, 3, 0), IRON, M.Metal)
		for _, h in { 0.8, 2.8, 4.8 } do
			part(p, V(7, 0.3, 3), q * CF(0, h, 0), IRON, M.Metal)
			for _ = 1, 2 do part(p, V(1, 1.4, 1), q * CF(rng:NextNumber(-3, 3), h + 0.8, rng:NextNumber() < 0.5 and -1 or 1), ({ rgb(160, 70, 50), rgb(80, 110, 120), rgb(170, 140, 70) })[rng:NextInteger(1, 3)], M.Metal) end
		end
	end
	part(p, V(12, 3.4, 3), s * CF(-13, 1.8, 7), WOOD, M.WoodPlanks)
	local bulb = part(p, V(8, 0.4, 0.6), s * CF(-8, 12.4, 2), rgb(236, 244, 220), M.Neon)
	glow(bulb, rgb(226, 236, 210), 30, 1.2)
	-- price board on a tall pole
	local b = persist(model(p, "FuelSign"))
	for _, a in { -3, 3 } do part(b, V(1, 40, 1), cf * CF(32 + a, 20, -26), IRON, M.CorrodedMetal) end
	for _, f in { 0, 180 } do R.text(part(b, V(15, 14, 0.8), cf * CF(32, 38, -26) * A(0, rad(f), rad(f == 0 and 4 or -4)) * CF(0, 0, -0.5), rgb(164, 62, 46), M.Metal), Enum.NormalId.Front, "LAST STOP\nFUEL 99.99\nNO FOOD", rgb(246, 232, 200)) end
	R.car(p, cf * CF(-3, 0.4, -16) * A(0, 0.1, 0), "Stranded Pickup") R.car(p, cf * CF(26, 0.4, 4) * A(0, 2, 0), "Rusted Sedan", true)
	R.tires(p, cf * CF(-27, 0.4, 6), 4) R.tires(p, cf * CF(-31, 0.4, 3), 2) R.drum(p, cf * CF(-28, 0.4, -20), true)
	c.chest("Fuel", (s * CF(-14, 0.2, 9.2)).Position + V(0, 0, 0), 11, s)
end

function S.freight(p, c)
	local x, z = 1090, 1375
	local y = c.ground(x, z)
	local function on(dx, dz, yaw) return CF(x + dx, c.ground(x + dx, z + dz), z + dz) * A(0, rad(yaw or 0), 0) end
	-- two tracks
	for _, dz in { -10, 10 } do
		part(p, V(240, 0.5, 11), CF(x, y + 0.1, z + dz), rgb(104, 96, 88), M.Pebble)
		for _, r in { -2.6, 2.6 } do part(p, V(240, 0.6, 0.5), CF(x, y + 0.9, z + dz + r), RUST, M.CorrodedMetal) end
		for i = -29, 29 do part(p, V(1.6, 0.5, 8.4), CF(x + i * 4, y + 0.45, z + dz) * A(0, rad(rng:NextNumber(-3, 3)), 0), WOOD, M.Wood, nil, { CastShadow = false }) end
	end
	-- the engine and its cars. The last ones left the rails
	local function wheels(cf, long) for _, a in { -1, 1 } do for _, b in { 0, 4 } do part(p, V(6.4, 3, 3), cf * CF(0, 1.6, a * (long / 2 - 4) - a * b), DARK, M.Metal, "Cylinder") end end end
	local e = CF(x - 70, y + 1, z - 10) * A(0, rad(90), 0)
	local loco = persist(model(p, "Locomotive"))
	loco.PrimaryPart = part(loco, V(9, 2, 40), e * CF(0, 3.4, 0), DARK, M.Metal)
	part(loco, V(6.4, 7, 26), e * CF(0, 7.8, 5), rgb(148, 96, 40), M.CorrodedMetal)
	part(loco, V(8.6, 10, 9), e * CF(0, 9.4, -12.5), rgb(148, 96, 40), M.CorrodedMetal)
	part(loco, V(8.8, 3, 9.2), e * CF(0, 11.6, -12.5), rgb(30, 36, 38), M.Glass)
	part(loco, V(9, 0.8, 10), e * CF(0, 14.6, -12.5), DARK, M.Metal)
	for i = 0, 5 do part(loco, V(6.6, 4, 0.4), e * CF(0, 7.8, -5 + i * 4), DARK, M.Metal) end
	loco:SetAttribute("Wreck", "Dead Locomotive")
	wheels(e, 40)
	for i, q in { { -26, -10, 0, 0, 0 }, { 14, -10, 0, 0, 0 }, { 54, -3, 24, 0, 8 }, { 92, 10, -30, 0, 78 } } do
		local b = CF(x + q[1], y + (q[5] > 50 and 5 or 1), z + q[2]) * A(0, rad(90 + q[3]), 0) * A(0, 0, rad(q[5]))
		local color = ({ rgb(128, 64, 48), rgb(76, 96, 92), rgb(120, 104, 70), rgb(92, 72, 88) })[i]
		if q[5] < 50 then wheels(b, 34) end
		if i == 2 then -- open doors: walk through
			part(p, V(10, 1, 34), b * CF(0, 3.6, 0), WOOD, M.WoodPlanks) part(p, V(10, 0.8, 34), b * CF(0, 14, 0), color, M.CorrodedMetal)
			for _, s in { -1, 1 } do part(p, V(10, 10, 0.6), b * CF(0, 9, s * 16.8), color, M.CorrodedMetal) for _, t in { -1, 1 } do part(p, V(0.6, 10, 12), b * CF(t * 4.8, 9, s * 11), color, M.CorrodedMetal) end end
			for _, t in { -1, 1 } do part(p, V(8, 0.7, 7), b * CF(t * 8, 1.6, 0) * A(0, 0, rad(t * -27)), WOOD, M.WoodPlanks) end
			c.chest("Freight", (b * CF(0, 4.1, 11)).Position, 12, b)
		else
			part(p, V(9.6, 10.6, 34), b * CF(0, 8.6, 0), color, M.CorrodedMetal)
			for k = -4, 4 do for _, s in { -4.9, 4.9 } do part(p, V(0.3, 10, 0.7), b * CF(s, 8.6, k * 3.8), color:Lerp(DARK, 0.3), M.Metal, nil, { CastShadow = false }) end end
		end
	end
	-- stacked containers
	for _, q in { { -60, 36, 4, 0 }, { -48, 38, -3, 0 }, { -54, 37, 40, 9.4 }, { -20, 40, 88, 0 }, { 30, 38, 10, 0 }, { 42, 40, 2, 0 }, { 36, 39, 6, 9.4 }, { 38, 39, -8, 18.8 }, { -84, -38, 80, 0 }, { 10, -40, 95, 0 } } do
		S.container(p, on(q[1], q[2], q[3]) * CF(0, q[4], 0), ({ rgb(140, 66, 48), rgb(68, 92, 110), rgb(96, 104, 70), rgb(160, 128, 66) })[rng:NextInteger(1, 4)])
	end
	-- the yard crane
	local k = persist(model(p, "Crane"))
	for _, s in { -1, 1 } do for _, t in { -1, 1 } do beam(k, V(x + s * 7, y, z + t * 26), V(x + s * 5, y + 48, z + t * 24), 2.2, rgb(170, 126, 48)) end part(k, V(2.4, 3, 78), CF(x + s * 5, y + 49, z + 8), rgb(170, 126, 48), M.CorrodedMetal) end
	part(k, V(14, 7, 8), CF(x, y + 52, z + 30), IRON, M.CorrodedMetal)
	part(k, V(0.4, 24, 0.4), CF(x, y + 37, z + 30), DARK, M.Metal) part(k, V(9, 1.4, 9), CF(x, y + 25, z + 30) * A(0, 0.4, 0.1), IRON, M.Metal)
	R.drum(p, on(-10, 24), true) R.drum(p, on(70, 34), true) R.car(p, on(70, -36, 40), "Yard Truck")
	R.sign(p, on(-30, -52, 0), "NORTHLINE FREIGHT\nYARD 7", rgb(74, 88, 96), 18)
end

function S.radio(p, c)
	local x, z = -450, 690
	local low = math.huge
	for _, a in { -8, 8 } do for _, b in { -8, 8 } do low = math.min(low, (c.ground(x + a, z + b))) end end
	local cf = CF(x, low, z)
	local m = persist(model(p, "RadioMast"))
	local steps, h, last = 12, 13
	for i = 0, steps do
		local r = 8 - i / steps * 6
		local ring = {}
		local bend = i > 9 and (i - 9) * 3.2 or 0 -- the tip hangs over
		for k = 0, 3 do ring[k] = (cf * CF(bend, i * h - (i > 9 and (i - 9) * 1.4 or 0), 0) * A(0, rad(k * 90 + 45), 0) * CF(0, 0, -r)).Position end
		for k = 0, 3 do
			beam(m, ring[k], ring[(k + 1) % 4], 0.6, i % 2 == 0 and rgb(156, 66, 50) or WHITE)
			if last then
				beam(m, last[k], ring[k], 1, i % 2 == 0 and rgb(156, 66, 50) or WHITE)
				beam(m, last[k], ring[(k + 1) % 4], 0.45, IRON)
			end
		end
		last = ring
	end
	local tip = (last[0] + last[2]) / 2
	glow(part(m, V(3, 3, 3), CF(tip + V(0, 2, 0)), rgb(255, 50, 40), M.Neon, "Ball"), rgb(255, 60, 46), 40, 2)
	for i, q in { { 60, -1 }, { 90, 1 } } do part(m, V(2, 9, 9), cf * CF(q[2] * 5, q[1], -4) * A(0, rad(50 * q[2]), 0) * CF(0, 0, 0), WHITE, M.Metal, "Cylinder") end
	-- the operator's hut
	local hx, hz = x + 26, z - 6
	local top = -math.huge
	for _, a in { -8, 8 } do for _, b in { -8, 8 } do top = math.max(top, (c.ground(hx + a, hz + b))) end end
	local s = CF(hx, top, hz) * A(0, rad(90), 0)
	part(p, V(18, 12, 18), s * CF(0, -5.8, 0), CONCRETE, M.Concrete)
	part(p, V(6, 0.6, 9), s * CF(0, -1.4, -12.4) * A(rad(20), 0, 0), WOOD, M.WoodPlanks) -- a plank up to the door
	part(p, V(16, 10, 0.8), s * CF(0, 5, 8), rgb(112, 118, 104), M.CorrodedMetal)
	for _, a in { -8, 8 } do part(p, V(0.8, 10, 16), s * CF(a, 5, 0), rgb(112, 118, 104), M.CorrodedMetal) end
	for _, a in { -5.4, 5.4 } do part(p, V(5.4, 10, 0.8), s * CF(a, 5, -8), rgb(112, 118, 104), M.CorrodedMetal) end
	part(p, V(19, 0.8, 19), s * CF(0, 10.4, 0) * A(rad(3), 0, rad(-2)), RUST, M.CorrodedMetal)
	part(p, V(11, 0.5, 3.4), s * CF(0, 3.2, 5.6), WOOD, M.WoodPlanks)
	for i = -1, 1 do part(p, V(3, 2.4, 1.6), s * CF(i * 3.4, 4.7, 6), DARK, M.Metal) part(p, V(0.5, 0.5, 0.2), s * CF(i * 3.4 + 0.8, 5.2, 5.1), i == 0 and rgb(120, 255, 130) or rgb(255, 120, 60), M.Neon) end
	local lamp = part(p, V(1, 1.2, 1), s * CF(4.6, 4, 5), rgb(255, 190, 100), M.Neon)
	glow(lamp, rgb(255, 180, 96), 24, 1.4)
	c.chest("Radio", (s * CF(-5, 0.2, 3)).Position, 13, s)
end

-- PLACING -------------------------------------------------------------------------
function S.build()
	rng = Random.new(209)
	local map = workspace.Map
	local P = require(RS.Shared.Places:Clone())
	if map:FindFirstChild("Sites") then map.Sites:Destroy() end
	for _, c in map.Chests:GetChildren() do if c.Name:sub(1, 4) == "Site" then c:Destroy() end end
	local out = Instance.new("Folder")
	out.Name = "Sites"
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
	local c = {}
	function c.ground(x, z)
		local r = workspace:Raycast(V(x, 470, z), V(0, -600, 0), rp)
		return r and r.Position.Y or 0, r and r.Normal or V(0, 1, 0)
	end
	function c.seat(x, z, yaw)
		local y, n = c.ground(x, z)
		local up = V(0, 1, 0):Lerp(n, 0.85).Unit
		return CFrame.fromMatrix(V(x, y, z), up:Cross(V(0, 0, 1)).Unit, up) * A(0, yaw, 0)
	end
	-- a road that follows the land
	function c.road(p, a, b, w)
		local n = math.max(1, math.floor((b - a).Magnitude / 26))
		for i = 0, n - 1 do
			local u, v = a:Lerp(b, i / n), a:Lerp(b, (i + 1) / n)
			R.road(p, V(u.X, c.ground(u.X, u.Z) + 0.1, u.Z), V(v.X, c.ground(v.X, v.Z) + 0.1, v.Z), w)
		end
	end
	-- loot: which entry of the list in Server.Farm
	function c.chest(name, at, loot, face)
		local m = RS.Assets.P_CHEST:Clone()
		m:ScaleTo(m:GetScale() * 1.4)
		m:PivotTo(CF(at) * (face and face.Rotation or CF()))
		local box, size = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + V(0, at.Y - (box.Y - size.Y / 2), 0))
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true end end
		m.Name = "Site" .. name
		m:SetAttribute("Loot", loot)
		glow(m:FindFirstChildWhichIsA("BasePart", true), rgb(255, 210, 110), 22, 1.6)
		m.Parent = map.Chests
	end
	-- grass blades poke through floors, so the ground here is mown (LeafyGrass has no blades and the same color)
	for _, s in P.Points do
		if s.clear then
			local lo, hi = V(s.x - s.clear[1], -8, s.z - s.clear[2]), V(s.x + s.clear[1], 120, s.z + s.clear[2])
			workspace.Terrain:ReplaceMaterial(Region3.new(lo, hi):ExpandToGrid(4), 4, M.Grass, M.LeafyGrass)
		end
	end
	-- trees and rocks make way
	local gone = 0
	for _, d in map:GetDescendants() do
		if d:IsA("Model") and d.Name:sub(1, 2) == "N_" then
			local q = d:GetPivot().Position
			for _, s in P.Points do
				if s.clear and math.abs(q.X - s.x) < s.clear[1] and math.abs(q.Z - s.z) < s.clear[2] then d:Destroy() gone += 1 break end
			end
		end
	end
	for _, name in { "city", "crash", "camp", "fair", "fuel", "freight", "radio" } do
		local f = Instance.new("Folder")
		f.Name = name
		S[name](f, c)
		f.Parent = out
		task.wait()
	end
	-- more dead towers on the skyline, away from the town
	local sky = Instance.new("Folder")
	sky.Name = "skyline"
	for i, q in { { 905, -1090, 44, 16 }, { 880, -1190, 40, 11 }, { 975, -1150, 38, 20 }, { -745, 1035, 40, 15 }, { -790, 975, 36, 10 }, { 690, 500, 38, 17 }, { -560, -350, 42, 18 } } do
		local lo = math.huge
		for _, o in { { 0, 0 }, { 20, 20 }, { -20, 20 }, { 20, -20 }, { -20, -20 } } do lo = math.min(lo, (c.ground(q[1] + o[1], q[2] + o[2]))) end
		local cf = CF(q[1], lo - 1, q[2]) * A(0, rng:NextNumber() * 1.5, 0)
		if i % 2 == 0 then R.tower(sky, cf * A(rad(rng:NextNumber(-6, 6)), 0, rad(rng:NextNumber(-6, 6))), q[3], q[4]) else S.office(sky, cf, q[3], q[4]) end
	end
	sky.Parent = out
	-- boards outside the farm's gates say what lies that way
	local C = require(RS.Shared.Config:Clone())
	for _, q in { { V(-1, 0, 0), "ASHFALL CITY\nRADIO MAST" }, { V(0, 0, -1), "FLIGHT 209\nCAMP HALDEN" }, { V(1, 0, 0), "FUEL 1 MILE" }, { V(0, 0, 1), "FUNFAIR\nFREIGHT YARD" } } do
		local face = CFrame.lookAlong(Vector3.zero, q[1])
		local at = q[1] * (C.WallRadius + 92) + face.RightVector * 29
		R.sign(out, CF(at.X, (c.ground(at.X, at.Z)), at.Z) * face.Rotation * A(0, math.pi, 0), q[2], rgb(62, 92, 74), 16)
	end
	out.Parent = map
	return "parts " .. #out:GetDescendants() .. ", trees moved " .. gone
end
return S
