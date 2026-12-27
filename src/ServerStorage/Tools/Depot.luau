-- Editor helper: builds the depot, the lobby everyone joins, into ServerStorage.Depot. The server puts it in the
-- world only on a lobby server. To rebuild: require(game.ServerStorage.Tools.Depot:Clone()).build()
-- Any LB_ model in Assets replaces its plain stand-in here. Fronts face -Z, pivots on the floor.
local RS = game:GetService("ReplicatedStorage")
local V, CF, rgb, M, A = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local rad = math.rad
local D = {}
local R = require(script.Parent and script.Parent:FindFirstChild("Ruins") and script.Parent.Ruins:Clone() or game.ServerStorage.Tools.Ruins:Clone())
local F = require(RS.Shared.Flair)
local Art = require(RS.Shared.UIArt)
local part, model = R.part, R.model
local O = CF(0, 40, -9000) -- far from the farm, so neither is ever seen from the other
local W, Z, H = 86, 62, 46 -- half width, half depth, height
local BAYS = { -57, -19, 19, 57 }
local WOOD, IRON, DARK, BRICK, PLASTER, PINK, GOLD, CREAM = rgb(104, 82, 62), rgb(92, 94, 98), rgb(36, 36, 41), rgb(88, 62, 54), rgb(146, 134, 116), rgb(255, 132, 190), rgb(255, 190, 80), rgb(255, 238, 208)
local side = A(0, 0, rad(90))
local GHOST = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

local function light(p, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, bright, p
end
local function words(b, face, list, pps)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = "Words", face, Enum.SurfaceGuiSizingMode.PixelsPerStud, pps or 30, 0.1, 400
	for _, q in list do
		local t = Instance.new("TextLabel")
		t.Name, t.BackgroundTransparency, t.TextScaled, t.TextWrapped = q.name or "Text", 1, true, true
		t.Position, t.Size, t.Text, t.Font, t.TextColor3 = q.at, q.size, q.text or "", q.font or Enum.Font.FredokaOne, q.color or CREAM
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color, s.Parent = 3, rgb(30, 20, 18), t
		t.Parent = g
	end
	g.Parent = b
end
-- a painted sign from the interface art
local function picture(b, face, name: string)
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness, g.MaxDistance = "Picture", face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0, 1.2, 400
	local i = Instance.new("ImageLabel")
	i.Name, i.Size = "Art", UDim2.fromScale(1, 1)
	Art.apply(i, name).ScaleType = Enum.ScaleType.Stretch
	i.Parent = g
	g.Parent = b
	return g
end
local function prompt(p, cf, menu: string, action: string, object: string)
	local b = part(p, V(2, 2, 2), cf, GOLD, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local q = Instance.new("ProximityPrompt")
	q.ActionText, q.ObjectText, q.HoldDuration, q.RequiresLineOfSight, q.MaxActivationDistance = action, object, 0, false, 13
	q.KeyboardKeyCode, q.GamepadKeyCode, q.UIOffset = Enum.KeyCode.F, Enum.KeyCode.ButtonY, Vector2.new(0, -60)
	q:SetAttribute("Menu", menu)
	q.Parent = b
end
-- the real model if it has been imported, or the stand-in
local function thing(p, key: string, cf, other, stretch: Vector3?)
	if RS.Assets:FindFirstChild(key) then
		local a = RS.Assets[key]:Clone()
		for _, d in a:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				if stretch then d.Size, d.CFrame = d.Size * stretch, CF(d.Position * stretch) * d.CFrame.Rotation end
			end
		end
		a:PivotTo(cf)
		a.Parent = p
		return a
	end
	local m = model(p, key)
	other(m, cf)
	return m
end
local function show(p, src, cf, high, spin)
	local a = type(src) == "string" and RS.Assets[src]:Clone() or src
	a.WorldPivot = a:GetBoundingBox()
	local _, s = a:GetBoundingBox()
	a:ScaleTo(a:GetScale() * high / math.max(s.X, s.Y, s.Z))
	a:PivotTo(cf)
	for _, d in a:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
	a.Parent = p
	if spin then a:AddTag("Spin") end
	return a
end
local function bulbs(p, a: Vector3, b: Vector3, n: number)
	local last = a
	for i = 1, n do
		local u = i / n
		local at = a:Lerp(b, u) - V(0, math.sin(u * math.pi) * 4, 0)
		part(p, V(0.14, 0.14, (at - last).Magnitude), CFrame.lookAt((at + last) / 2, at), DARK, nil, nil, GHOST)
		if i < n then part(p, V(0.9, 0.9, 0.9), CF(at - V(0, 0.5, 0)), i % 3 == 0 and PINK or GOLD, M.Neon, "Ball", GHOST) end
		last = at
	end
end

local function pedestal(p, cf, color)
	thing(p, "LB_PEDESTAL", cf, function(m, c)
		part(m, V(1, 8, 8), c * CF(0, 0.5, 0) * side, rgb(90, 84, 80), M.Concrete, "Cylinder")
		part(m, V(0.8, 6.4, 6.4), c * CF(0, 1.3, 0) * side, DARK, M.Metal, "Cylinder")
	end)
	part(p, V(0.15, 6.6, 6.6), cf * CF(0, 1.76, 0) * side, color, M.Neon, "Cylinder", GHOST)
end

local function shell(p)
	local s = model(p, "Shell")
	-- floor: big worn tiles with a bright path from the doors to the buses
	part(s, V(W * 2 + 8, 4, Z * 2 + 8), O * CF(0, -2, 0), rgb(92, 84, 78), M.Slate)
	part(s, V(W * 2 + 8, 4, 44), O * CF(0, -2, -Z - 24), rgb(58, 56, 58), M.Asphalt)
	for x = -4, 4 do for z = -3, 3 do
		if (x + z) % 2 == 0 then part(s, V(17.6, 0.1, 17.6), O * CF(x * 18, 0.03, z * 17.6), rgb(112, 100, 90):Lerp(rgb(92, 84, 78), math.random() * 0.6), M.Slate, nil, GHOST) end
	end end
	-- south, east and west walls: brick below, plaster above, tall dusty windows
	for _, w in { { CF(0, 0, Z), W * 2 }, { CF(W, 0, 0) * A(0, rad(90), 0), Z * 2 }, { CF(-W, 0, 0) * A(0, rad(-90), 0), Z * 2 } } do
		local c, long = O * w[1], w[2]
		part(s, V(long, 16, 3), c * CF(0, 8, 1.5), BRICK, M.Brick)
		part(s, V(long, H - 16, 2.6), c * CF(0, 16 + (H - 16) / 2, 1.9), PLASTER, M.Concrete)
		part(s, V(long, 1.4, 1.2), c * CF(0, 16, -0.4), WOOD, M.Wood)
		part(s, V(long, 1.6, 0.8), c * CF(0, 0.8, -0.3), DARK, M.Concrete)
		for i = -2, 2 do
			local f = c * CF(i * long / 5.4, 29, 0.5)
			part(s, V(13, 18, 0.4), f, rgb(224, 140, 84), M.Neon, nil, { CastShadow = false, Transparency = 0.25 })
			for _, q in { { 0, 0, 0.6, 18 }, { -6.5, 0, 0.9, 19 }, { 6.5, 0, 0.9, 19 }, { 0, 9, 14, 0.9 }, { 0, -9, 14, 0.9 }, { 0, 3, 13, 0.5 }, { 0, -3, 13, 0.5 } } do part(s, V(q[3], q[4], 0.8), f * CF(q[1], q[2], -0.3), DARK, M.Metal, nil, { CastShadow = false }) end
			if i % 2 ~= 0 then part(s, V(15, 2.2, 0.5), f * CF(0, 2 * i, -0.8) * A(0, 0, rad(i * 14)), WOOD, M.WoodPlanks) end
		end
	end
	-- the north wall, with an opening for every bus
	local n = O * CF(0, 0, -Z)
	part(s, V(W * 2, H - 18, 3), n * CF(0, 18 + (H - 18) / 2, -1.5), PLASTER, M.Concrete)
	local last = -W
	for i = 1, 5 do
		local to = BAYS[i] and BAYS[i] - 9.5 or W
		part(s, V(to - last, 18, 3), n * CF((last + to) / 2, 9, -1.5), BRICK, M.Brick)
		last = to + 19
	end
	for i, x in BAYS do
		for _, q in { { x - 9.9, 9, 0.8, 18.8 }, { x + 9.9, 9, 0.8, 18.8 }, { x, 18.2, 20.6, 0.8 } } do part(s, V(q[3], q[4], 1.4), n * CF(q[1], q[2], 0.3), IRON, M.CorrodedMetal) end
		-- behind it: a dark lane with an evening glow at the end
		part(s, V(1, 22, 40), n * CF(x - 14, 11, -22), DARK, M.Concrete)
		part(s, V(38, 22, 1), n * CF(x, 11, -41), rgb(206, 104, 62), M.Neon, nil, { Transparency = 0.35, CastShadow = false })
	end
	part(s, V(1, 22, 40), n * CF(71, 11, -22), DARK, M.Concrete)
	part(s, V(W * 2, 1, 42), n * CF(0, 22, -22), DARK, M.Concrete)
	-- roof with skylights and trusses
	part(s, V(W * 2 + 8, 2, Z * 2 + 8), O * CF(0, H + 1, 0), rgb(62, 58, 56), M.Metal)
	for _, x in { -44, 0, 44 } do
		part(s, V(24, 0.4, 96), O * CF(x, H - 0.3, 0), rgb(236, 164, 110), M.Neon, nil, { CastShadow = false, Transparency = 0.3 })
		for z = -4, 4 do part(s, V(25, 0.7, 0.7), O * CF(x, H - 0.7, z * 12), DARK, M.Metal, nil, { CastShadow = false }) end
	end
	for _, z in { -40, -8, 24, 54 } do
		for _, x in { -57, 0, 57 } do
			thing(s, "LB_TRUSS", O * CF(x, H - 9, z), function(m, c)
				for _, y in { 0.5, 7.5 } do part(m, V(57, 0.9, 0.9), c * CF(0, y, 0), rgb(78, 66, 60), M.CorrodedMetal, nil, { CastShadow = false }) end
				for i = -4, 4 do part(m, V(0.5, 8.6, 0.5), c * CF(i * 6.2, 4, 0) * A(0, 0, rad(i % 2 == 0 and 38 or -38)), rgb(78, 66, 60), M.CorrodedMetal, nil, { CastShadow = false }) end
			end)
		end
	end
	for _, x in { -38, 38 } do for _, z in { -24, 40 } do
		thing(s, "LB_PILLAR", O * CF(x, 0, z), function(m, c)
			part(m, V(7, 5, 7), c * CF(0, 2.5, 0), BRICK, M.Brick)
			part(m, V(4.4, H, 4.4), c * CF(0, H / 2, 0), rgb(122, 110, 98), M.Concrete)
			part(m, V(6, 1.2, 6), c * CF(0, 5.4, 0), WOOD, M.Wood)
		end, V(0.72, H / 34, 0.72))
		for _, y in { 0, 180 } do
			local lamp = O * CF(x, 13, z) * A(0, rad(y), 0)
			part(s, V(0.5, 0.5, 3), lamp * CF(0, 1.6, -3), DARK, M.Metal, nil, GHOST)
			light(part(s, V(1.8, 1.8, 1.8), lamp * CF(0, 0.6, -4.4), GOLD, M.Neon, "Ball", GHOST), rgb(255, 196, 120), 34, 1)
		end
	end end
	for _, z in { -20, 8, 48 } do
		bulbs(s, (O * CF(-84, 36, z)).Position, (O * CF(-38, 33, z)).Position, 12)
		bulbs(s, (O * CF(-38, 33, z)).Position, (O * CF(38, 33, z)).Position, 18)
		bulbs(s, (O * CF(38, 33, z)).Position, (O * CF(84, 36, z)).Position, 12)
	end
	for _, q in { { -60, -34 }, { 60, -34 }, { 0, -30 }, { -58, 30 }, { 58, 30 }, { 0, 34 } } do light(part(s, V(1, 1, 1), O * CF(q[1], 26, q[2]), GOLD, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), rgb(255, 204, 156), 58, 1) end
end

local function bays(p)
	local all = Instance.new("Folder")
	all.Name = "Bays"
	for i, x in BAYS do
		local b = model(all, "Bay" .. i)
		local base = O * CF(x, 0, -Z)
		thing(b, "LB_BUS", base * CF(0, 0, -20) * A(0, rad(180), 0), function(m, c)
			local bus = R.bus(m, c * CF(0, 0, 2) )
			for _, sx in { -3, 3 } do part(m, V(1.6, 1.4, 0.4), bus.PrimaryPart.CFrame * CF(sx, -0.4, -20.7), CREAM, M.Neon, nil, GHOST) end
		end)
		light(part(b, V(1, 1, 1), base * CF(0, 6, 0), CREAM, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), rgb(255, 226, 180), 26, 1.4)
		-- the pad
		part(b, V(24, 0.4, 18), base * CF(0, 0.1, 15), DARK, M.DiamondPlate)
		for _, q in { { 0, -8.8, 24, 0.5 }, { 0, 8.8, 24, 0.5 }, { -11.8, 0, 0.5, 18 }, { 11.8, 0, 0.5, 18 } } do part(b, V(q[3], 0.5, q[4]), base * CF(q[1], 0.15, 15 + q[2]), GOLD, M.Neon, nil, { Name = "Glow", CanCollide = false, CanQuery = false, CastShadow = false }) end
		for k = 1, 4 do part(b, V(0.12, 3.4, 3.4), base * CF((k - 2.5) * 5, 0.33, 15) * side, rgb(80, 74, 70), M.Neon, "Cylinder", { Name = "Seat" .. k, CanCollide = false, CanQuery = false, CastShadow = false }) end
		part(b, V(24, 1, 18), base * CF(0, 0.3, 15), GOLD, nil, nil, { Name = "Pad", Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
		-- its sign
		local sign = part(b, V(20.5, 7.8, 0.4), base * CF(0, 23, 1.2), rgb(40, 36, 40), M.Metal, nil, { Name = "Sign", Transparency = 1, CastShadow = false })
		picture(sign, Enum.NormalId.Back, "bay_sign_open")
		words(sign, Enum.NormalId.Back, {
			{ name = "Title", text = "BAY " .. i, at = UDim2.fromScale(0.15, 0.34), size = UDim2.fromScale(0.7, 0.28), color = GOLD },
			{ name = "Info", text = "Step on to start a group", at = UDim2.fromScale(0.15, 0.63), size = UDim2.fromScale(0.7, 0.19) },
		}, 34)
		sign.Words.ZOffset = 1
	end
	all.Parent = p
end

local function stores(p)
	local s = model(p, "Stores")
	-- cf: against a wall, front toward -Z
	local function booth(cf, name: string, color, wide: number, art: string?, bare: boolean?)
		part(s, V(wide, 0.3, 13), cf * CF(0, 0.16, -5), color:Lerp(DARK, 0.6), M.Fabric, nil, GHOST)
		if not bare then for i = 0, 7 do part(s, V(wide / 8, 0.5, 8), cf * CF((i - 3.5) * wide / 8, 15.6, -3.4) * A(rad(-18), 0, 0), i % 2 == 0 and color or CREAM, M.Fabric) end
		for _, x in { -wide / 2 + 0.6, wide / 2 - 0.6 } do part(s, V(0.8, 15, 0.8), cf * CF(x, 7.5, -6.6), WOOD, M.Wood) end end
		if art then
			picture(part(s, V(27, 5.9, 0.4), cf * CF(0, bare and 24 or 20.6, bare and -5 or -1.2), DARK, nil, nil, { Transparency = 1, CastShadow = false }), Enum.NormalId.Front, art)
		else
		local b = part(s, V(wide * 0.86, 5, 0.8), cf * CF(0, 20.4, -0.8), rgb(40, 36, 40), M.WoodPlanks)
		for _, y in { -2.6, 2.6 } do part(s, V(wide * 0.88, 0.35, 1.1), b.CFrame * CF(0, y, 0), color, M.Neon, nil, GHOST) end
		words(b, Enum.NormalId.Front, { { name = "Title", text = name, at = UDim2.fromScale(0.04, 0.08), size = UDim2.fromScale(0.92, 0.84), color = color:Lerp(Color3.new(1, 1, 1), 0.35) } }, 34)
		end
		light(part(s, V(1, 1, 1), cf * CF(0, 12, -7), color, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), color:Lerp(CREAM, 0.6), 26, 1.5)
	end
	local function counter(m, c)
		part(m, V(16, 4.6, 4), c * CF(0, 2.3, -2), WOOD, M.WoodPlanks)
		part(m, V(16.8, 0.5, 4.8), c * CF(0, 4.8, -2), rgb(74, 56, 46), M.Wood)
		part(m, V(16, 11, 1), c * CF(0, 5.5, 3), WOOD, M.WoodPlanks)
		for _, y in { 5, 8.4 } do part(m, V(15, 0.4, 2.2), c * CF(0, y, 1.8), rgb(74, 56, 46), M.Wood) end
	end

	-- the Supply Shop, for Robux packs
	local east = O * CF(W, 0, -14) * A(0, rad(90), 0)
	booth(east, "SUPPLY SHOP", rgb(70, 160, 226), 30, "sign_supply_shop", true)
	thing(s, "LB_COUNTER", east * CF(0, 0, -5.5) * A(0, rad(180), 0), counter, V(1.4, 1.4, 1.3))
	for i, q in { { "TR_VOIDROSE", rgb(190, 110, 255) }, { "TR_SOLARBLOOM", GOLD } } do
		if RS.Assets:FindFirstChild(q[1]) then
			local at = east * CF(i == 1 and -16 or 16, 0, -6)
			pedestal(s, at, q[2])
			show(s, q[1], at * CF(0, 5.4, 0), 6.4, true)
		end
	end
	prompt(s, east * CF(0, 5, -12), "robux", "Browse", "Supply Shop")
	-- the Wardrobe
	local wear = O * CF(W, 0, 28) * A(0, rad(90), 0)
	booth(wear, "WARDROBE", rgb(206, 110, 226), 28, "sign_wardrobe")
	thing(s, "LB_MIRROR", wear * CF(0, 0, -2), function(m, c)
		part(m, V(6.7, 12, 1), c * CF(0, 6, 0), WOOD, M.Wood)
		part(m, V(5.5, 10.6, 0.2), c * CF(0, 6, -0.55), rgb(170, 200, 214), M.Glass, nil, { Reflectance = 0.35 })
	end)
	for i, id in { "W_STORMBELL", "W_EVENTIDE" } do
		local at = wear * CF(i == 1 and -8 or 8, 0, -4)
		pedestal(s, at, rgb(206, 110, 226))
		show(s, id, at * CF(0, 6, 0) * A(0, rad(70), 0), 5.4, true)
	end
	prompt(s, wear * CF(0, 5, -6), "looks", "Change looks", "Wardrobe")

	-- the Crate Vault, with the odds on the wall
	local west = O * CF(-W, 0, -14) * A(0, rad(-90), 0)
	booth(west, "CRATE VAULT", rgb(170, 110, 240), 34, "sign_crate_vault", true)
	thing(s, "LB_VAULT", west * CF(0, 0, -4), function(m, c)
		part(m, V(18, 14, 1.4), c * CF(0, 7, 0), rgb(76, 80, 88), M.DiamondPlate)
		part(m, V(1.4, 12, 12), c * CF(0, 7, -0.8) * A(0, rad(90), 0), rgb(110, 114, 122), M.Metal, "Cylinder")
		part(m, V(0.8, 8, 8), c * CF(0, 7, -1.8) * A(0, rad(90), 0), rgb(70, 72, 80), M.DiamondPlate, "Cylinder")
		for i = 0, 2 do part(m, V(9, 0.8, 0.8), c * CF(0, 7, -2.4) * A(0, 0, rad(i * 60)), GOLD, M.Metal) end
	end)
	for i, id in { "rusty", "army", "king" } do
		local at = west * CF((i - 2) * 11, 0, -15)
		local L = require(RS.Shared.Loot).Crates[id]
		pedestal(s, at, L.band)
		show(s, F.crate(id), at * CF(0, 4.8, 0), 5, true)
		light(part(s, V(1, 1, 1), at * CF(0, 7, -2), L.band, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), L.band, 14, 1.6)
		prompt(s, at * CF(0, 4, -3), "crates", "Open crates", L.name)
	end
	local odds = O * CF(-W, 0, 28) * A(0, rad(-90), 0)
	booth(odds, "CRATE ODDS", rgb(120, 206, 120), 30)
	thing(s, "LB_BOARD", odds * CF(0, RS.Assets:FindFirstChild("LB_BOARD") and 2.6 or 0, -1.6), function(m, c) part(m, V(26, 11.6, 0.8), c * CF(0, 8.2, 0), WOOD, M.WoodPlanks) end, V(1.12, 1.2, 1))
	local face = part(s, V(24, 9.6, 0.3), odds * CF(0, 8.6, -2.5), rgb(30, 32, 36), M.SmoothPlastic, nil, { Name = "OddsBoard" })
	words(face, Enum.NormalId.Front, {}, 40)
	prompt(s, odds * CF(0, 5, -8), "crates", "See every chance", "Crate odds")

	-- gifts and quests, by the doors
	local gift = O * CF(-34, 0, Z)
	booth(gift, "DAILY GIFT", PINK, 28, "sign_daily_gift")
	pedestal(s, gift * CF(0, 0, -5), PINK)
	show(s, F.crate("army"), gift * CF(0, 4.6, -5), 4.4, true)
	prompt(s, gift * CF(0, 5, -9), "quests", "Today's gift and quests", "Daily gift")
	local how = O * CF(34, 0, Z)
	booth(how, "HOW TO PLAY", rgb(140, 206, 100), 34)
	local list = {}
	for i, q in { { "FARM", "Plant and harvest by day", rgb(140, 210, 100), "pic_plant" }, { "EXPLORE", "Search the ruins for loot", GOLD, "pic_explore" }, { "GET READY", "Place turrets in the arena", rgb(110, 190, 255), "pic_home" }, { "SURVIVE", "Guard the Heart Tree", rgb(255, 110, 90), "pic_turret" } } do
		local x = (i - 1) * 0.245 + 0.012
		table.insert(list, { text = q[1], at = UDim2.fromScale(x, 0.6), size = UDim2.fromScale(0.235, 0.14), color = q[3] })
		table.insert(list, { text = q[2], at = UDim2.fromScale(x + 0.012, 0.75), size = UDim2.fromScale(0.21, 0.2) })
	end
	local sheet = part(s, V(31, 11.6, 0.6), how * CF(0, 8.2, -1), rgb(52, 44, 42), M.WoodPlanks)
	words(sheet, Enum.NormalId.Front, list, 34)
	for i, name in { "pic_plant", "pic_explore", "pic_home", "pic_turret" } do
		local q = Instance.new("ImageLabel")
		Art.apply(q, name)
		q.Position, q.Size, q.Parent = UDim2.fromScale((i - 1) * 0.245 + 0.02, 0.06), UDim2.fromScale(0.225, 0.52), sheet.Words
	end
end

local function middle(p)
	local s = model(p, "Middle")
	local c = O * CF(0, 0, -2)
	part(s, V(1, 40, 40), c * CF(0, -0.42, 0) * side, PINK, M.Neon, "Cylinder", GHOST)
	part(s, V(1, 39, 39), c * CF(0, -0.38, 0) * side, rgb(70, 60, 64), M.Cobblestone, "Cylinder", GHOST)
	thing(s, "LB_SAPLING", c, function(m, at)
		part(m, V(2.4, 15, 15), at * CF(0, 1.2, 0) * side, rgb(112, 104, 96), M.Concrete, "Cylinder")
		part(m, V(2.5, 13, 13), at * CF(0, 1.3, 0) * side, rgb(62, 46, 36), M.Ground, "Cylinder")
		part(m, V(9, 1.6, 1.6), at * CF(0, 6.5, 0) * A(0, 0, rad(84)), rgb(72, 44, 44), M.Wood, "Cylinder")
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			part(m, V(5, 0.7, 0.7), at * CF(math.cos(a) * 2, 11, math.sin(a) * 2) * A(0, -a, 0) * A(0, 0, rad(38)), rgb(72, 44, 44), M.Wood, "Cylinder")
			part(m, V(6, 5, 6), at * CF(math.cos(a) * 4.4, 13.4 + i % 2, math.sin(a) * 4.4), PINK:Lerp(rgb(255, 190, 220), i % 3 / 3), M.Grass, "Ball", { CanCollide = false })
		end
		part(m, V(8, 7, 8), at * CF(0, 16, 0), rgb(255, 170, 208), M.Grass, "Ball", { CanCollide = false })
	end)
	light(part(s, V(1, 1, 1), c * CF(0, 9, 0), PINK, nil, nil, { Name = "Heart", Transparency = 1, CanCollide = false, CanQuery = false }), rgb(255, 160, 200), 46, 1.7)
	for i = 0, 3 do
		local at = c * A(0, rad(45 + i * 90), 0) * CF(0, 0, -16)
		thing(s, "LB_BENCH", at * A(0, 0, 0), function(m, k)
			part(m, V(9, 0.6, 3), k * CF(0, 2.2, 0), WOOD, M.WoodPlanks)
			part(m, V(9, 2.8, 0.5), k * CF(0, 4, 1.5) * A(rad(8), 0, 0), WOOD, M.WoodPlanks)
			for _, x in { -3.8, 3.8 } do part(m, V(0.6, 2.2, 2.8), k * CF(x, 1.1, 0), DARK, M.Metal) end
		end)
	end
	for i, q in { { -16, 52, 20 }, { 12, 54, -30 }, { -72, 6, 80 }, { 72, 7, 10 }, { 38, -28, 40 }, { -38, -29, -20 } } do
		thing(s, "LB_LUGGAGE", O * CF(q[1], 0, q[2]) * A(0, rad(q[3]), 0), function(m, k)
			part(m, V(4.4, 2.6, 2.4), k * CF(0, 1.3, 0), rgb(116, 70, 44), M.Leather)
			part(m, V(3.4, 1.8, 2), k * CF(0.3, 3.5, 0) * A(0, rad(14), 0), rgb(64, 84, 88), M.Leather)
			part(m, V(4.5, 0.3, 2.5), k * CF(0, 1.4, 0), GOLD, M.Metal)
		end)
	end
	-- the big sign over the hall
	local sign = part(s, V(58, 9, 1), O * CF(0, 39.5, -Z + 2), rgb(40, 36, 40), M.WoodPlanks)
	for _, y in { -4.7, 4.7 } do part(s, V(59, 0.5, 1.3), sign.CFrame * CF(0, y, 0), PINK, M.Neon, nil, GHOST) end
	words(sign, Enum.NormalId.Back, { { text = "LAST LIGHT DEPOT", at = UDim2.fromScale(0.03, 0.04), size = UDim2.fromScale(0.94, 0.6), color = GOLD }, { text = "Step onto a bay to ride to the farm, alone or with friends", at = UDim2.fromScale(0.05, 0.66), size = UDim2.fromScale(0.9, 0.27) } }, 24)
	picture(part(s, V(27, 6.3, 0.4), O * CF(0, 30.6, -Z + 1.4), DARK, nil, nil, { Transparency = 1, CastShadow = false }), Enum.NormalId.Back, "sign_join_a_group")
	-- arrows on the floor toward the buses
	for _, x in BAYS do for k = 0, 1 do for _, sx in { -1, 1 } do part(s, V(4, 0.12, 1.1), O * CF(x + sx * 1.3, 0.14, -32 + k * 4) * A(0, rad(sx * -40), 0), GOLD, M.Neon, nil, GHOST) end end end
end

function D.build()
	math.randomseed(7)
	local p = Instance.new("Model")
	p.Name = "Depot"
	shell(p)
	bays(p)
	stores(p)
	middle(p)
	local sp = Instance.new("SpawnLocation")
	sp.Name, sp.Size, sp.CFrame, sp.Anchored, sp.Transparency, sp.CanCollide, sp.CanQuery, sp.Neutral, sp.Duration = "Spawn", V(24, 0.4, 12), O * CF(0, 0.2, 38), true, 1, false, false, true, 0
	for _, d in sp:GetChildren() do d:Destroy() end
	sp.Parent = p
	if game.ServerStorage:FindFirstChild("Depot") then game.ServerStorage.Depot:Destroy() end
	p.Parent = game.ServerStorage
	return #p:GetDescendants()
end
return D
