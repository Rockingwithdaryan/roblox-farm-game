-- Editor helper: everything that makes the world look abandoned. BuildMap calls Ruins.age() and Ruins.build() at the end.
-- To rebuild only the wrecks, roads and ruins, and leave the rest of the map alone:
-- require(game.ServerStorage.Tools.Ruins:Clone()).build()
local RS = game:GetService("ReplicatedStorage")
local V, CF, rgb, M, A = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local rad = math.rad
local R = {}
local rng = Random.new(77)
local IRON, RUST, DARK, CONCRETE, WOOD, SAND = rgb(92, 94, 98), rgb(132, 78, 50), rgb(40, 40, 44), rgb(142, 138, 130), rgb(104, 82, 62), rgb(168, 148, 108)
local side, along = A(0, 0, rad(90)), A(0, rad(90), 0)

local function part(p, size, cf, color, mat, shape, props)
	local b = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	if shape and shape ~= "Wedge" then b.Shape = Enum.PartType[shape] end
	b.Size, b.CFrame, b.Color, b.Material, b.Anchored = size, cf, color, mat or M.SmoothPlastic, true
	b.TopSurface, b.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do b[k] = v end
	b.Parent = p
	return b
end
local function model(p, name)
	local m = Instance.new("Model")
	m.Name, m.Parent = name, p
	return m
end
local function text(b, face, words, color)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 24, 0.7, 300
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Text, t.Font, t.TextScaled, t.TextColor3 = UDim2.fromScale(1, 1), 1, words, Enum.Font.SpecialElite, true, color
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom, pad.Parent = UDim.new(0.07, 0), UDim.new(0.07, 0), UDim.new(0.1, 0), UDim.new(0.1, 0), t
	t.Parent = g
	g.Parent = b
end
R.part, R.model, R.text = part, model, text
local paints = { rgb(98, 44, 34), rgb(50, 72, 82), rgb(112, 100, 70), rgb(62, 74, 48), rgb(88, 86, 84), rgb(112, 74, 28) }

-- THINGS -------------------------------------------------------------------------
-- Places one of the Ashfall models (AC_, LS_, MT_, PR_, RD_, WR_ in Assets). cf is where its base goes, front toward -Z.
-- s: a number or a Vector3 to stretch it.
function R.asset(p, key: string, cf, s)
	s = typeof(s) == "Vector3" and s or V(1, 1, 1) * (s or 1)
	local m = RS.Assets[key]:Clone()
	for _, d in m:GetChildren() do
		local at = d.CFrame
		d.Size *= s
		d.CFrame, d.Anchored = cf * CF(at.Position * s) * at.Rotation, true
	end
	m.WorldPivot = cf
	m.Parent = p
	return m
end
local wrecks = { { "axi", "WR_Taxi" }, { "Van", "WR_Van" }, { "Police", "WR_Patrol" }, { "Wagon", "WR_Wagon" }, { "Pickup", "WR_Pickup" }, { "Truck", "WR_Pickup" }, { "Jeep", "WR_Pickup" } }
-- A dead car with its front toward -Z. The name picks the model, and a named car can be stripped for scrap.
-- The model is only the look: two plain unseen blocks are what players bump into, and the first one holds the prompt.
function R.car(p, cf, name: string?)
	local m = model(p, "Car")
	local unseen = { Transparency = 1, CastShadow = false }
	m.PrimaryPart = part(m, V(7.6, 3.6, 17), cf * CF(0, 2.2, 0), DARK, M.Metal, nil, unseen)
	part(m, V(6.8, 3, 8), cf * CF(0, 5.4, 1), DARK, M.Metal, nil, unseen)
	local key = "WR_Sedan"
	for _, w in wrecks do if name and name:find(w[1], 1, true) then key = w[2] end end
	R.asset(m, key, cf)
	if name then m:SetAttribute("Wreck", name) end
	return m
end
function R.bus(p, cf, name: string?)
	local m = model(p, "Bus")
	local paint = rgb(164, 108, 24)
	local body = part(m, V(9.6, 4, 34), cf * CF(0, 4, 0), paint, M.CorrodedMetal)
	m.PrimaryPart = body
	part(m, V(9.2, 1.4, 33), cf * CF(0, 1.6, 0), DARK, M.Metal)
	part(m, V(9.6, 0.8, 34), cf * CF(0, 11, 0), paint, M.CorrodedMetal)
	part(m, V(8.8, 4.4, 33), cf * CF(0, 8.2, 0), rgb(28, 32, 34), M.Glass, nil, { Transparency = 0.2 })
	for i = 0, 7 do for _, x in { -4.6, 4.6 } do part(m, V(0.5, 4.8, 0.7), cf * CF(x, 8.4, -16.5 + i * 4.7), paint, M.CorrodedMetal) end end
	for _, x in { -4.82, 4.82 } do
		part(m, V(0.1, 0.5, 33), cf * CF(x, 4.6, 0), DARK, M.Metal)
		for i = 0, 2 do part(m, V(0.3, 4, 5), cf * CF(x, 8.2, -9 + i * 9.4) * A(rad(rng:NextNumber(-6, 6)), 0, 0), WOOD, M.WoodPlanks) end
	end
	part(m, V(8.6, 3, 4), cf * CF(0, 3.6, -18.6), paint, M.CorrodedMetal)
	for _, z in { -12, 11 } do for _, x in { -4.4, 4.4 } do part(m, V(1.4, 3.8, 3.8), cf * CF(x, 1.8, z), rgb(28, 28, 30), M.Rubber, "Cylinder") end end
	if name then m:SetAttribute("Wreck", name) end
	return m
end
function R.barrier(p, cf) return R.asset(p, "PR_Barrier", cf) end
function R.sandbags(p, cf, long: number, high: number)
	for y = 0, high - 1 do
		for i = 0, long - 1 - y % 2 do
			part(p, V(2.7, 1.1, 1.7), cf * CF((i - (long - 1) / 2 + (y % 2) / 2) * 2.5, 0.55 + y, 0) * A(0, rad(rng:NextNumber(-7, 7)), rad(rng:NextNumber(-3, 3))), SAND:Lerp(rgb(120, 104, 76), rng:NextNumber() * 0.7), M.Fabric)
		end
	end
end
function R.drum(p, cf, fire: boolean?)
	local c = fire and rgb(74, 64, 58) or paints[rng:NextInteger(1, #paints)]
	part(p, V(4.2, 2.9, 2.9), cf * CF(0, 2.1, 0) * side, c, M.CorrodedMetal, "Cylinder")
	for _, y in { 0.9, 2.9, 4.1 } do part(p, V(0.25, 3.1, 3.1), cf * CF(0, y, 0) * side, c:Lerp(DARK, 0.4), M.Metal, "Cylinder") end
	if fire then
		local top = part(p, V(0.3, 2.5, 2.5), cf * CF(0, 4.15, 0) * side, rgb(255, 128, 40), M.Neon, "Cylinder")
		local at = Instance.new("Attachment")
		at.CFrame, at.Parent = A(0, 0, rad(-90)), top
		local f = Instance.new("Fire")
		f.Size, f.Heat, f.Color, f.SecondaryColor, f.Parent = 4, 7, rgb(255, 150, 60), rgb(160, 60, 30), at
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = rgb(255, 150, 70), 26, 1.6, at
	end
end
function R.tires(p, cf, n: number)
	for i = 0, n - 1 do
		local c = cf * CF(rng:NextNumber(-0.3, 0.3), 0.6 + i * 1.1, rng:NextNumber(-0.3, 0.3)) * side
		part(p, V(1.1, 3.4, 3.4), c, rgb(30, 30, 32), M.Rubber, "Cylinder")
		if i == n - 1 then part(p, V(1.14, 1.7, 1.7), c, rgb(12, 12, 12), M.SmoothPlastic, "Cylinder") end
	end
end
function R.rubble(p, cf, r: number)
	for _ = 1, 9 do
		local a, d = rng:NextNumber() * 6.28, rng:NextNumber() * r
		local s = rng:NextNumber(0.8, 2.6)
		part(p, V(s * 1.5, s, s * 1.2), cf * CF(math.cos(a) * d, s * 0.3, math.sin(a) * d) * A(rng:NextNumber() * 6, rng:NextNumber() * 6, 0), CONCRETE:Lerp(rgb(120, 82, 62), rng:NextNumber() * 0.7), rng:NextNumber() < 0.5 and M.Concrete or M.Brick, nil, { CanCollide = s > 1.6 })
	end
end
function R.sign(p, cf, words, color, w)
	for _, x in { -w / 2 + 1, w / 2 - 1 } do part(p, V(0.6, 9, 0.6), cf * CF(x, 4.5, 0.4), IRON, M.CorrodedMetal) end
	local b = part(p, V(w, 5, 0.4), cf * CF(0, 8, 0) * A(0, 0, rad(rng:NextNumber(-4, 4))), color, M.Metal)
	text(b, Enum.NormalId.Front, words, rgb(238, 226, 200))
	for _ = 1, 2 do part(p, V(rng:NextNumber(1, 3), rng:NextNumber(0.6, 1.6), 0.44), b.CFrame * CF(rng:NextNumber(-w / 2 + 2, w / 2 - 2), rng:NextNumber() < 0.5 and -2.2 or 2.2, 0), RUST, M.CorrodedMetal) end
end
-- Power poles joined by sagging wires. points are on the ground.
function R.poles(p, points)
	local last
	for i, at in points do
		local lean = A(rad(rng:NextNumber(-7, 7)), 0, rad(rng:NextNumber(-7, 7)))
		local cf = CF(at) * lean
		part(p, V(34, 1.3, 1.3), cf * CF(0, 16, 0) * side, WOOD, M.Wood, "Cylinder")
		local look = points[i + 1] or points[i - 1]
		local arm = cf * CF(0, 30, 0) * CFrame.lookAlong(Vector3.zero, (look - at) * V(1, 0, 1))
		part(p, V(10, 0.8, 0.8), arm, WOOD, M.Wood)
		local tips = {}
		for _, x in { -4.4, 4.4 } do
			table.insert(tips, (arm * CF(x, 0.8, 0)).Position)
			part(p, V(0.6, 1, 0.6), arm * CF(x, 0.8, 0), rgb(90, 110, 104), M.Glass)
		end
		if last and i % 4 ~= 0 then
			-- arms can face opposite ways, so join the nearest ends
			if (tips[1] - last[1]).Magnitude > (tips[1] - last[2]).Magnitude then last = { last[2], last[1] } end
			for k = 1, 2 do
				local a, b, prev = last[k], tips[k], last[k]
				for s = 1, 5 do
					local u = s / 5
					local q = a:Lerp(b, u) - V(0, math.sin(u * math.pi) * 7, 0)
					part(p, V(0.18, 0.18, (q - prev).Magnitude), CFrame.lookAt((q + prev) / 2, q), DARK, M.Metal, nil, { CanCollide = false, CanQuery = false, CastShadow = false })
					prev = q
				end
			end
		end
		last = tips
	end
end
-- What is left of a house: broken walls, a fallen roof and rubble.
function R.house(p, cf, w, d)
	local m = model(p, "RuinedHouse")
	local wall = ({ rgb(150, 140, 122), rgb(134, 120, 104), rgb(122, 128, 124) })[rng:NextInteger(1, 3)]
	part(m, V(w + 2, 1.6, d + 2), cf * CF(0, 0, 0), CONCRETE, M.Concrete)
	for i, q in { { 0, -d / 2, w, 0 }, { 0, d / 2, w, 0 }, { -w / 2, 0, d, 90 }, { w / 2, 0, d, 90 } } do
		local n = math.floor(q[3] / 4)
		local face = cf * CF(q[1], 0, q[2]) * A(0, rad(q[4]), 0)
		local h = rng:NextNumber(8, 14)
		for k = 0, n - 1 do
			h = math.clamp(h + rng:NextNumber(-4.5, 4.5), 2, 17)
			local gap = (k == math.floor(n / 2) and i == 1)
			if not gap then
				local x = (k + 0.5 - n / 2) * 4
				if k % 3 == 1 and h > 10 then
					part(m, V(4, 4, 1.2), face * CF(x, 2.6, 0), wall, M.Brick)
					part(m, V(4, h - 9, 1.2), face * CF(x, 9 + (h - 9) / 2 + 0.4, 0), wall, M.Brick)
					part(m, V(4.4, 0.9, 0.4), face * CF(x, 7, -0.7) * A(0, 0, rad(rng:NextNumber(-16, 16))), WOOD, M.WoodPlanks)
				else part(m, V(4, h, 1.2), face * CF(x, h / 2 + 0.6, 0), wall:Lerp(rgb(110, 90, 74), rng:NextNumber() * 0.4), M.Brick) end
			end
		end
	end
	part(m, V(w * 0.62, 0.8, d * 0.8), cf * CF(w * 0.16, 5, 0) * A(0, 0, rad(27)), rgb(92, 80, 72), M.RoofShingles)
	for _ = 1, 4 do part(m, V(0.9, 0.9, d * 0.8), cf * CF(rng:NextNumber(-w / 3, w / 3), rng:NextNumber(2, 6), rng:NextNumber(-3, 3)) * A(rad(rng:NextNumber(-20, 20)), rad(rng:NextNumber(-40, 40)), 0), rgb(66, 54, 46), M.Wood) end
	R.rubble(m, cf * CF(-w / 4, 0.8, d / 4), 8)
	R.rubble(m, cf * CF(w / 2 + 3, 0, 0), 7)
end
-- A dead skyscraper. They are shells: nobody can go inside. key: AC_Annex (102 tall), AC_Exchange (144) or AC_Meridian (223)
function R.skyscraper(p, cf, key: string, s: number?)
	local m = R.asset(p, key, cf, s)
	m.Name, m.ModelStreamingMode = "Tower", Enum.ModelStreamingMode.Persistent
	return m
end
-- The same, picked by how many floors it should have
function R.tower(p, cf, floors)
	local key, tall = "AC_Annex", 102
	if floors >= 16 then key, tall = "AC_Meridian", 223 elseif floors >= 11 then key, tall = "AC_Exchange", 144 end
	R.skyscraper(p, cf, key, math.clamp(floors * 14 / tall, 0.86, 1.12))
	R.rubble(p, cf * CF(34, 1, 0), 12)
end
function R.waterTower(p, cf)
	for i = 0, 3 do part(p, V(2, 48, 2), cf * A(0, rad(45 + i * 90), 0) * CF(0, 23, -11) * A(rad(6), 0, 0), RUST, M.CorrodedMetal) end
	for _, y in { 14, 30 } do for i = 0, 3 do part(p, V(17, 0.9, 0.9), cf * A(0, rad(i * 90), 0) * CF(0, y, -8.6), RUST, M.CorrodedMetal) end end
	part(p, V(20, 24, 24), cf * CF(0, 56, 0) * side, rgb(150, 132, 112), M.CorrodedMetal, "Cylinder")
	part(p, V(1, 27, 27), cf * CF(0, 46, 0) * side, IRON, M.DiamondPlate, "Cylinder")
	for i = 0, 4 do part(p, V(1.6, 24 - i * 5, 24 - i * 5), cf * CF(0, 66.6 + i * 1.5, 0) * side, RUST, M.CorrodedMetal, "Cylinder") end
end
-- One stretch of broken road. cf is the middle of its surface, w its width and long its length along Z.
function R.tile(p, cf, w, long, key: string?)
	if not key then
		local n = rng:NextNumber()
		key = n < 0.5 and "RD_Median" or n < 0.82 and "RD_Fracture" or "RD_Washout"
	end
	local wide = (key == "RD_Market" and 12 or key == "RD_Sidewalk" and 6 or 24)
	if rng:NextNumber() < 0.5 then cf *= A(0, math.pi, 0) end
	return R.asset(p, key, cf * CF(0, -0.06, 0), V(w / wide, 1, long / 12))
end
-- A cracked road from a to b. cross: "start" or "finish" puts a crossing at that end.
-- Players and zombies walk on a smooth unseen bed; the broken surface is only the look.
function R.road(p, a, b, w, cross: string?)
	local d = b - a
	local n = math.max(1, math.floor(d.Magnitude / 12 + 0.5))
	local cf0, step = CFrame.lookAt(a, b), d.Magnitude / n
	part(p, V(w, 0.5, d.Magnitude), cf0 * CF(0, 0, -d.Magnitude / 2), DARK, M.Asphalt, nil, { Name = "RoadBed", Transparency = 1, CastShadow = false })
	for i = 0, n - 1 do
		local key = (cross == "start" and i == 0 or cross == "finish" and i == n - 1) and "RD_Crosswalk" or nil
		R.tile(p, cf0 * CF(0, 0.25, -(i + 0.5) * step), w, step, key)
	end
end
-- New paving and a broken main street for Mossbrook, laid over the plain shapes BuildMap makes.
function R.town(p)
	local P = require(RS.Shared.Places:Clone())
	local town = workspace.Map.Town
	local f = Instance.new("Folder")
	f.Name = "Settlement"
	for x = -90, 90, 12 do for z = -90, 90, 12 do
		if x * x + z * z < 93 * 93 then R.tile(f, CF(P.Town.X + x, 8.31, z), 12, 12, "RD_Market") end
	end end
	for _, d in town:GetChildren() do
		if d.Name == "Path" then
			local street, long = d.Size.X > 20, d.Size.Z
			local n = math.max(1, math.floor(long / 12 + 0.5))
			for i = 0, n - 1 do
				local cf = d.CFrame * CF(0, 0.33, -long / 2 + (i + 0.5) * long / n)
				R.tile(f, cf, d.Size.X, long / n, not street and "RD_Market" or i == n - 1 and "RD_Crosswalk" or nil)
				if street then for _, s in { -1, 1 } do R.tile(f, cf * CF(s * 14, 0.02, 0), 6, long / n, "RD_Sidewalk") end end
			end
		end
	end
	f.Parent = p
end

-- COLORS ------------------------------------------------------------------------------
-- Fades one color toward dust. Pinks and glows of the Heart Tree are never passed in.
local function dust(c: Color3, n: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s * (1 - n * 0.6), v * (1 - n * 0.12)):Lerp(rgb(140, 122, 96), n * 0.45)
end
local tints = { N_OAK = rgb(236, 158, 92), N_PINE = rgb(214, 158, 104), N_DEADTREE = rgb(200, 186, 168), N_ROCK = rgb(214, 200, 180) }
function R.ageAssets()
	local assets = RS.Assets
	for _, a in assets:GetChildren() do
		if not a:GetAttribute("Aged") and (tints[a.Name] or a.Name == "N_BUSH" or a.Name:sub(1, 2) == "H_") then
			a:SetAttribute("Aged", true)
			for _, d in a:GetDescendants() do R.ageOne(d, a.Name) end
		end
	end
end
function R.ageOne(d, key: string)
	if d:IsA("SurfaceAppearance") then d.Color = tints[key] or rgb(206, 190, 164)
	elseif d:IsA("BasePart") then
		if key == "N_BUSH" then d.Color = d.Material == M.Grass and rgb(128, 116, 66) or rgb(150, 132, 96)
		elseif key == "N_ROCK" then d.Color = d.Color:Lerp(rgb(130, 116, 98), 0.4) end
	end
end
-- Everything inside the shed. cf is the shed's floor, with its door toward -Z.
function R.workshop(p, cf, w, d, h)
	rng = Random.new(9)
	local back = d / 2 - 1.2
	-- the long bench, with a vise, tools and a pegboard above it
	part(p, V(30, 0.6, 5), cf * CF(0, 4.2, back - 3), IRON, M.DiamondPlate)
	for _, x in { -14, -5, 5, 14 } do part(p, V(0.8, 3.2, 4.4), cf * CF(x, 2.4, back - 3), RUST, M.CorrodedMetal) end
	part(p, V(28, 0.4, 4), cf * CF(0, 1.9, back - 3), WOOD, M.WoodPlanks)
	for _, x in { -11, -8.4, 7.6, 11.4 } do part(p, V(2, 1.5, 2.4), cf * CF(x, 2.8, back - 3), paints[rng:NextInteger(1, #paints)], M.Metal) end
	part(p, V(30, 9, 0.4), cf * CF(0, 10, back), rgb(98, 76, 56), M.WoodPlanks)
	for i = -6, 6 do
		local at = cf * CF(i * 2.2, 10.4 + (i % 2) * 1.6, back - 0.4)
		part(p, V(0.35, 2.8, 0.25), at, i % 3 == 0 and RUST or IRON, M.Metal)
		part(p, i % 2 == 0 and V(1.5, 0.7, 0.35) or V(0.9, 0.9, 0.3), at * CF(0, 1.4, 0), i % 2 == 0 and DARK or IRON, M.Metal)
	end
	part(p, V(1.6, 1.2, 2.2), cf * CF(-9, 5.1, back - 4.4), rgb(70, 92, 104), M.Metal)
	part(p, V(1.8, 0.8, 0.5), cf * CF(-9, 5.9, back - 5.4), IRON, M.Metal)
	part(p, V(4, 1.6, 0.8), cf * CF(2, 5.1, back - 3.4) * A(0, 0.4, 0), rgb(96, 100, 68), M.Metal)
	part(p, V(3.4, 0.4, 0.4), cf * CF(4.8, 5.1, back - 4) * A(0, 0.7, 0), IRON, M.Metal)
	part(p, V(3, 0.12, 2.2), cf * CF(9, 4.6, back - 3.4) * A(0, 0.3, 0), rgb(88, 128, 168), M.SmoothPlastic)
	local s = part(p, V(20, 3.2, 0.4), cf * CF(0, 17, back), rgb(70, 74, 70), M.Metal)
	text(s, Enum.NormalId.Front, "SALVAGE WORKSHOP", rgb(236, 190, 88))
	for _, x in { -9, 9 } do
		local tube = part(p, V(9, 0.35, 0.5), cf * CF(x, 14.8, back - 2), rgb(236, 244, 255), M.Neon)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = rgb(226, 236, 255), 30, 1.5, tube
	end
	-- a car on blocks under an engine hoist
	R.car(p, cf * CF(-w / 2 + 10, 0.9, 6) * A(0, rad(8), 0))
	for _, x in { -5.4, 5.4 } do part(p, V(0.8, 15, 0.8), cf * CF(-w / 2 + 10.6 + x, 7.5, -1), rgb(176, 122, 44), M.Metal) end
	part(p, V(12, 0.9, 0.9), cf * CF(-w / 2 + 10.6, 15, -1), rgb(176, 122, 44), M.Metal)
	part(p, V(0.2, 6, 0.2), cf * CF(-w / 2 + 10.6, 12, -1), DARK, M.Metal)
	part(p, V(3, 2.4, 3.6), cf * CF(-w / 2 + 10.6, 8.2, -1) * A(0, 0.5, 0.1), IRON, M.DiamondPlate)
	-- shelves, tires and drums along the other wall
	for i = 0, 1 do
		local at = cf * CF(w / 2 - 3, 0, 4 + i * 13)
		for _, z in { -5.4, 5.4 } do for _, x in { -1.8, 1.8 } do part(p, V(0.4, 12, 0.4), at * CF(x, 6, z), IRON, M.CorrodedMetal) end end
		for _, y in { 1.6, 5, 8.4, 11.6 } do
			part(p, V(4, 0.3, 11.2), at * CF(0, y, 0), WOOD, M.WoodPlanks)
			if y < 11 then for k = -1, 1 do if rng:NextNumber() < 0.85 then
				local size = V(rng:NextNumber(1.8, 3), rng:NextNumber(1.4, 2.6), rng:NextNumber(2, 3))
				part(p, size, at * CF(0, y + 0.15 + size.Y / 2, k * 3.5), paints[rng:NextInteger(1, #paints)], rng:NextNumber() < 0.5 and M.Metal or M.WoodPlanks)
			end end end
		end
	end
	R.tires(p, cf * CF(w / 2 - 5, 1, -8), 4)
	R.tires(p, cf * CF(w / 2 - 9.4, 1, -9), 2)
	R.drum(p, cf * CF(w / 2 - 4, 1, -14))
	R.drum(p, cf * CF(w / 2 - 7.6, 1, -15))
	-- a corner to sleep in
	local cot = cf * CF(-w / 2 + 6, 1, -d / 2 + 13)
	part(p, V(5, 0.5, 9.4), cot * CF(0, 1.7, 0), rgb(92, 98, 70), M.Fabric)
	for _, x in { -2.3, 2.3 } do
		part(p, V(0.3, 0.3, 9.8), cot * CF(x, 1.7, 0), IRON, M.Metal)
		for _, z in { -4.4, 4.4 } do part(p, V(0.3, 1.8, 0.3), cot * CF(x, 0.9, z), IRON, M.Metal) end
	end
	part(p, V(5.1, 0.35, 5.6), cot * CF(0, 2.05, -1.7), rgb(122, 66, 50), M.Fabric)
	part(p, V(3.6, 0.9, 1.8), cot * CF(0, 2.3, 3.6), rgb(206, 196, 172), M.Fabric)
	part(p, V(3, 2.2, 3), cot * CF(5, 1.1, 3), WOOD, M.WoodPlanks)
	local lamp = part(p, V(0.8, 1.2, 0.8), cot * CF(5, 2.8, 3), rgb(255, 190, 100), M.Neon)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = rgb(255, 180, 96), 22, 1.3, lamp
	part(p, V(12, 0.12, 14), cot * CF(1.6, 0.02, 0), rgb(104, 72, 58), M.Fabric, nil, { CanCollide = false })
end
-- Ages a finished map once. New copies of trees and house pieces are already aged through Assets.
function R.age()
	R.ageAssets()
	local map = workspace.Map
	if map:GetAttribute("Aged") then return end
	map:SetAttribute("Aged", true)
	-- close to half of the oaks have died, and the rest are browning
	local dice = Random.new(5)
	local trees = {}
	for _, d in map:GetDescendants() do if tints[d.Name] or d.Name == "N_BUSH" then table.insert(trees, d) end end
	for i, d in trees do
		if d.Name == "N_OAK" and dice:NextNumber() < 0.45 and d:GetExtentsSize().Y < 100 then
			local dead = RS.Assets.N_DEADTREE:Clone()
			local box, size = d:GetBoundingBox()
			local _, s = dead:GetBoundingBox()
			dead:ScaleTo(dead:GetScale() * size.Y / s.Y * 0.95)
			_, s = dead:GetBoundingBox()
			dead:PivotTo(CF(box.Position - V(0, (size.Y - s.Y) / 2, 0)) * A(0, dice:NextNumber() * 6.28, 0))
			for _, q in dead:GetDescendants() do if q:IsA("BasePart") then q.Anchored, q.CanCollide = true, false end end
			local trunk = d:FindFirstChild("Trunk")
			if trunk then trunk.Parent = dead end
			dead.Parent = d.Parent
			d:Destroy()
		else for _, q in d:GetDescendants() do R.ageOne(q, d.Name) end end
		if i % 200 == 0 then task.wait() end
	end
	-- the hedge has gone brown
	for _, d in workspace.Farm:GetDescendants() do
		if d:IsA("BasePart") and (d.Material == M.LeafyGrass or d.Material == M.Grass) and d.Color.G > d.Color.R and not d:FindFirstAncestor("HeartTree") then d.Color = rgb(112, 100, 58):Lerp(d.Color, 0.15) end
	end
	local n = 0
	for _, root in { map, workspace.Farm.House, game:GetService("ServerStorage").HouseLevels } do
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") and not d:GetAttribute("Ashfall") and d.Transparency < 1 and not (d.Parent and (tints[d.Parent.Name] or d.Parent.Name == "N_BUSH")) and d.Material ~= M.Neon and d.Material ~= M.Glass and d.Material ~= M.ForceField then
				if d:IsA("MeshPart") then
					local sa = d:FindFirstChildOfClass("SurfaceAppearance")
					if sa and sa.Color == Color3.new(1, 1, 1) then sa.Color = rgb(212, 196, 170) elseif not sa then d.Color = dust(d.Color, 0.6) end
				else d.Color = dust(d.Color, d.Material == M.RoofShingles and 1 or 0.7) end
				n += 1
				if n % 3000 == 0 then task.wait() end
			end
		end
	end
	return n
end
function R.terrain()
	local T = workspace.Terrain
	T:SetMaterialColor(M.Grass, rgb(122, 112, 70))
	T:SetMaterialColor(M.LeafyGrass, rgb(122, 112, 70))
	T:SetMaterialColor(M.Ground, rgb(98, 82, 64))
	T:SetMaterialColor(M.Mud, rgb(78, 64, 50))
	T:SetMaterialColor(M.Rock, rgb(112, 102, 92))
	T:SetMaterialColor(M.Sand, rgb(158, 140, 108))
	T.WaterColor, T.WaterTransparency = rgb(74, 88, 70), 0.35
end

-- PLACING -------------------------------------------------------------------------------
function R.build()
	local C = require(RS.Shared.Config:Clone())
	local P = require(RS.Shared.Places:Clone())
	local map, farm = workspace.Map, workspace.Farm
	rng = Random.new(77)
	if map:FindFirstChild("Wasteland") then map.Wasteland:Destroy() end
	if farm:FindFirstChild("Roads") then farm.Roads:Destroy() end
	for _, d in farm:GetChildren() do if d.Name == "PathStone" or d.Name == "Path" then d:Destroy() end end
	local out = Instance.new("Folder")
	out.Name = "Wasteland"
	local rp = RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
	local function ground(x, z)
		local r = workspace:Raycast(V(x, 470, z), V(0, -600, 0), rp)
		if r then return r.Position.Y, r.Material, r.Normal end
		return 0, M.Water, V(0, 1, 0)
	end
	-- sits a thing on the land, tilted with the slope
	local function seat(x, z, yaw)
		local y, _, n = ground(x, z)
		local up = V(0, 1, 0):Lerp(n, 0.85).Unit
		return CFrame.fromMatrix(V(x, y, z), up:Cross(V(0, 0, 1)).Unit, up) * A(0, yaw, 0)
	end
	local op = OverlapParams.new()
	op.FilterType, op.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { workspace.Terrain }
	local function clear(x, z, r)
		local y, mat = ground(x, z)
		if mat == M.Water or y < 1.5 then return false end
		for _, s in P.Points do if s.clear and math.abs(x - s.x) < s.clear[1] + r and math.abs(z - s.z) < s.clear[2] + r then return false end end
		return #workspace:GetPartBoundsInBox(CF(x, y + 8, z), V(r * 2, 14, r * 2), op) == 0
	end

	-- the main hub: cracked roads from the four gates to a ring around the tree, and to every door
	local roads = Instance.new("Folder")
	roads.Name, roads.Parent = "Roads", farm
	for _, g in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
		R.road(roads, g * (g.Z == 1 and 114 or 84) + V(0, 1.98, 0), g * 298 + V(0, 1.98, 0), 16)
	end
	R.road(roads, V(132, 1.95, -98), V(132, 1.95, -9), 11)
	R.road(roads, V(-140, 1.95, -104), V(-140, 1.95, -9), 13)
	R.road(roads, V(82, 1.93, 210), V(9, 1.93, 210), 10)
	task.wait()
	-- defenses inside the gates, clear of the zombies' way in
	for _, g in C.Gates do
		local dir = g.dir
		local face = CFrame.lookAlong(Vector3.zero, dir)
		for _, s in { -1, 1 } do
			R.sandbags(out, face * CF(s * 27, 2, -(C.WallRadius - 26)) , 5, 3)
			R.drum(out, face * CF(s * 35.5, 2, -(C.WallRadius - 24)), s == 1)
			-- outside: a checkpoint nobody mans any more
			local at = dir * (C.WallRadius + 42) + face.RightVector * s * 25
			R.barrier(out, CF(at.X, (ground(at.X, at.Z)), at.Z) * face.Rotation * A(0, rad(s * 14), 0))
		end
		local at = dir * (C.WallRadius + 58) - face.RightVector * 27
		R.sign(out, CF(at.X, (ground(at.X, at.Z)), at.Z) * face.Rotation, "SAFE ZONE\nALL SURVIVORS WELCOME", rgb(76, 92, 70), 15)
	end
	-- scrap panels shore up the hedge
	for i = 0, 71 do
		local a = i / 72 * math.pi * 2 + 0.02
		local near = math.min(math.abs(math.cos(a)), math.abs(math.sin(a)))
		if near > 0.16 and rng:NextNumber() < 0.62 then
			local h = rng:NextNumber(8, 13)
			local cf = CFrame.lookAlong(V(math.cos(a) * (C.WallRadius - 5.5), 2 + h / 2 - 0.5, math.sin(a) * (C.WallRadius - 5.5)), V(math.cos(a), 0, math.sin(a))) * A(rad(-7), 0, rad(rng:NextNumber(-4, 4)))
			part(out, V(rng:NextNumber(8, 15), h, 0.4), cf, ({ RUST, IRON, rgb(112, 104, 84), rgb(88, 100, 92) })[rng:NextInteger(1, 4)], rng:NextNumber() < 0.6 and M.CorrodedMetal or M.DiamondPlate)
			part(out, V(0.7, h + 2, 0.7), cf * CF(rng:NextNumber(-3, 3), 0, 0.5), WOOD, M.Wood)
		end
	end
	task.wait()

	-- the four roads out. Their middle is found by looking for bare ground
	local names = { "Rusted Sedan", "Burnt-out Wagon", "Wrecked Taxi", "Stripped Coupe" }
	local count, patches, stops = 0, {}, 0
	for i, g in { { 1, 0, 860 }, { -1, 0, 1130 }, { 0, -1, 1060 }, { 0, 1, 1060 } } do
		local dir, right = V(g[1], 0, g[2]), V(-g[2], 0, g[1])
		local function middle(d)
			local sum, n = 0, 0
			for s = -64, 64, 4 do
				local q = dir * d + right * s
				local _, mat = ground(q.X, q.Z)
				if mat == M.Ground then sum += s n += 1 end
			end
			return n > 0 and n < 14 and sum / n or nil
		end
		local poles, lastMid = {}, 0
		lastMid = middle(390) or 0
		-- what is left of the asphalt: a few lengths of it, then bare ground. It is laid last, so nothing avoids it
		local left = 4
		for d = 366, g[3], 12 do
			left -= 1
			if left < -3 then left = rng:NextInteger(2, 7) end
			local a, b = middle(d - 6), middle(d + 6)
			if left > 0 and a and b then
				local p0, p1 = dir * (d - 6) + right * a, dir * (d + 6) + right * b
				if math.abs(a - b) < 7 then table.insert(patches, { V(p0.X, (ground(p0.X, p0.Z)), p0.Z), V(p1.X, (ground(p1.X, p1.Z)), p1.Z) }) end
			end
		end
		local step = 0
		for d = 372, g[3], 34 do
			step += 1
			local mid = middle(d) or lastMid
			lastMid = mid
			local bend = ((middle(d + 12) or mid) - mid) / 12
			local face = CFrame.lookAlong(Vector3.zero, (dir + right * bend).Unit)
			if step % 2 == 0 then
				local q = dir * d + right * (mid - 27)
				local y, mat = ground(q.X, q.Z)
				if mat ~= M.Water and y > 1.5 then table.insert(poles, V(q.X, y - 1, q.Z)) end
			end
			local s = rng:NextNumber() < 0.5 and 1 or -1
			local kind = (step + i) % 5
			local off = kind == 1 and rng:NextNumber(4, 13) or rng:NextNumber(16, 22)
			local q = dir * d + right * (mid + s * off)
			if clear(q.X, q.Z, 9) then
				local yaw = select(2, face:ToOrientation()) + rng:NextNumber(-0.7, 0.7)
				if kind == 1 or kind == 3 then
					R.car(out, seat(q.X, q.Z, yaw + (rng:NextNumber() < 0.5 and math.pi or 0)), names[rng:NextInteger(1, #names)])
					count += 1
				elseif kind == 2 then
					R.barrier(out, seat(q.X, q.Z, yaw + 1.2))
					R.tires(out, seat(q.X + 7, q.Z + 3, 0), rng:NextInteger(2, 4))
				elseif kind == 4 then
					R.drum(out, seat(q.X, q.Z, 0)) R.asset(out, "PR_Salvage", seat(q.X + 7, q.Z + 1, yaw))
				else R.rubble(out, seat(q.X, q.Z, 0), 7) R.sandbags(out, seat(q.X + 4, q.Z, yaw), 4, 2) end
			end
			if step % 6 == 3 then
				local h = dir * d + right * (mid - s * rng:NextNumber(58, 80))
				if clear(h.X, h.Z, 22) then
					local _, _, nrm = ground(h.X, h.Z)
					if nrm.Y > 0.93 then 						local at = CF(h.X, (ground(h.X, h.Z)) - 0.3, h.Z) * CFrame.lookAlong(Vector3.zero, right * s) * A(0, rng:NextNumber(-0.4, 0.4), 0)
						local deep = rng:NextInteger(5, 7) * 4
						R.house(out, at, rng:NextInteger(6, 8) * 4, deep)
						R.asset(out, "PR_Cottage", at * CF(0, 0.8, -deep / 2 - 0.8))
					end
				end
			end
			if step % 8 == 5 then
				local h = dir * d + right * (mid + 21)
				if clear(h.X, h.Z, 6) then R.sign(out, CF(h.X, (ground(h.X, h.Z)), h.Z) * face * A(0, math.pi, 0), ({ "EVACUATION ROUTE", "QUARANTINE ZONE\nTURN BACK", "NO FUEL AHEAD", "DEAD INSIDE\nDO NOT ENTER" })[rng:NextInteger(1, 4)], ({ rgb(140, 62, 44), rgb(74, 88, 96), rgb(150, 116, 48) })[rng:NextInteger(1, 3)], 17) end
			end
			if step % 7 == 4 then
				local h = dir * d - right * (18 - mid)
				if clear(h.X, h.Z, 6) then R.asset(out, "PR_BusStop", CF(h.X, (ground(h.X, h.Z)), h.Z) * CFrame.lookAlong(Vector3.zero, right)) stops += 1 end
			end
			task.wait()
		end
		R.poles(out, poles)
		task.wait()
	end
	-- a school bus blocks half the road into town, and drums burn in the square
	local bx = P.Town.X - 385
	R.bus(out, seat(bx, 20, rad(62)), "Broken School Bus")
	for _, q in { { -120, 34 }, { 118, -30 }, { -30, 122 }, { 34, -126 } } do
		local x, z = P.Town.X + q[1], q[2]
		if clear(x, z, 3) then R.drum(out, CF(x, (ground(x, z)), z), true) end
	end
	for _, q in { { -230, 60 }, { -150, -70 }, { 160, 50 }, { 60, 190 }, { -60, -200 }, { 190, -60 } } do
		local x, z = P.Town.X + q[1], q[2]
		if clear(x, z, 10) then R.car(out, seat(x, z, rng:NextNumber() * 6), names[rng:NextInteger(1, #names)]) count += 1 end
	end
	-- landmarks on the horizon: a dead city block and a water tower
	for _, q in { { 560, -420, 11 }, { 640, -500, 16 }, { 540, -540, 8 }, { 720, -430, 9 }, { -520, 430, 12 }, { -610, 500, 17 }, { -470, 540, 9 }, { 520, 470, 10 }, { 600, 560, 14 } } do
		local lo = math.huge
		for _, o in { { 0, 0 }, { 24, 24 }, { -24, 24 }, { 24, -24 }, { -24, -24 } } do lo = math.min(lo, (ground(q[1] + o[1], q[2] + o[2]))) end
		if lo > 1 then R.tower(out, CF(q[1], lo - 1, q[2]) * A(rad(rng:NextNumber(-3, 3)), rng:NextNumber() * 1.5, rad(rng:NextNumber(-3, 3))), q[3]) end
		task.wait()
	end
	R.waterTower(out, CF(P.Town.X - 150, (ground(P.Town.X - 150, 330)) - 1, 330))
	-- dead oaks, scrap heaps and water tanks all over the wasteland, away from the farm, the town and the roads
	for _, kind in { { "PR_BareOak", 90 }, { "PR_Salvage", 22 }, { "PR_Tank", 7 } } do
		local key, n = kind[1], kind[2]
		local done, tries = 0, 0
		while done < n and tries < n * 25 do
			tries += 1
			local x, z = rng:NextNumber(-1500, 1500), rng:NextNumber(-1500, 1500)
			local _, mat, nrm = ground(x, z)
			if V(x, 0, z).Magnitude > 390 and (V(x, 0, z) - P.Town).Magnitude > 390 and mat ~= M.Ground and nrm.Y > (key == "PR_Tank" and 0.97 or 0.86) and clear(x, z, key == "PR_BareOak" and 7 or 9) then
				local s = key == "PR_BareOak" and rng:NextNumber(1, 1.9) or 1
				local cf = key == "PR_Salvage" and seat(x, z, rng:NextNumber() * 6) or CF(x, (ground(x, z)) - 0.4, z) * A(0, rng:NextNumber() * 6, 0)
				local m = R.asset(out, key, cf, s)
				if key == "PR_BareOak" then part(m, V(12, 2.2 * s, 2.2 * s), cf * CF(0, 6, 0) * side, WOOD, M.Wood, "Cylinder", { Transparency = 1, CastShadow = false }) end
				done += 1
				if done % 15 == 0 then task.wait() end
			end
		end
	end
	for _, q in patches do
		R.tile(out, CFrame.lookAt((q[1] + q[2]) / 2, q[2]) * CF(0, 0.2, 0), 21, (q[2] - q[1]).Magnitude + 0.3)
	end
	R.town(out)
	out.Parent = map
	require(game.ServerStorage.Tools.Sites:Clone()).build()
	return "wrecks " .. count .. ", parts " .. #out:GetDescendants() .. ", road parts " .. #roads:GetChildren()
end

return R
