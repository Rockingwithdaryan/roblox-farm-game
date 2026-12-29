-- Editor helper: the place where players arrive, in the middle of the farm.
-- BuildMap runs it last. To rebuild only this: require(game.ServerStorage.Tools.Arrival:Clone()).build()
local RS = game:GetService("ReplicatedStorage")
local V, CF, rgb, M, A = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local rad = math.rad
local S = {}
local R = require(script.Parent and script.Parent:FindFirstChild("Ruins") and script.Parent.Ruins:Clone() or game.ServerStorage.Tools.Ruins:Clone())
local part, model = R.part, R.model
local WOOD, IRON, DARK, PINK, GOLD, CREAM = rgb(104, 82, 62), rgb(92, 94, 98), rgb(38, 38, 42), rgb(255, 132, 190), rgb(255, 190, 80), rgb(255, 238, 208)
local side = A(0, 0, rad(90))
local RUST, LAMP = rgb(122, 74, 54), rgb(214, 164, 104) -- no bright colors here: it is a camp at the end of the world
local MID, GROUND = V(425, 2, -190), 2 -- the middle of the plaza

local function light(p, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, bright, p
end
local function words(b, face, list, pps)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, pps or 30, 0.35, 260
	for _, q in list do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.TextScaled, t.TextWrapped = 1, true, true
		t.Position, t.Size, t.Text, t.Font, t.TextColor3 = q.at, q.size, q.text, q.font or Enum.Font.FredokaOne, q.color or CREAM
		if q.left then t.TextXAlignment = Enum.TextXAlignment.Left end
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color, s.Parent = 3, rgb(30, 20, 18), t
		t.Parent = g
	end
	g.Parent = b
end
local function show(p, key, cf, high, spin)
	local a = RS.Assets[key]:Clone()
	a.WorldPivot = a:GetBoundingBox()
	local _, s = a:GetBoundingBox()
	a:ScaleTo(a:GetScale() * high / math.max(s.X, s.Y, s.Z))
	a:PivotTo(cf)
	for _, d in a:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false end end
	a.Parent = p
	if spin then a:AddTag("Spin") end
	return a
end
-- old bulbs on a sagging wire. Most of them are dead
local function bulbs(p, a: Vector3, b: Vector3, n: number)
	local last = a
	for i = 1, n do
		local u = i / n
		local at = a:Lerp(b, u) - V(0, math.sin(u * math.pi) * 3, 0)
		part(p, V(0.12, 0.12, (at - last).Magnitude), CFrame.lookAt((at + last) / 2, at), DARK, M.SmoothPlastic, nil, { CanCollide = false, CanQuery = false, CastShadow = false })
		if i < n then part(p, V(0.7, 0.7, 0.7), CF(at - V(0, 0.45, 0)), i % 5 == 2 and LAMP or rgb(70, 66, 62), i % 5 == 2 and M.Neon or M.Glass, "Ball", { CanCollide = false, CanQuery = false, CastShadow = false }) end
		last = at
	end
end

function S.build()
	local map = workspace.Map
	if map:FindFirstChild("Arrival") then map.Arrival:Destroy() end
	local p = Instance.new("Folder")
	p.Name = "Arrival"
	local flat = { CanCollide = false, CanQuery = false, CastShadow = false }

	-- the plaza: a round of old concrete with a worn, painted blossom in the middle
	part(p, V(0.5, 44, 44), CF(MID - V(0, 0.1, 0)) * side, rgb(94, 90, 88), M.Concrete, "Cylinder", { CastShadow = false })
	part(p, V(0.5, 38, 38), CF(MID - V(0, 0.05, 0)) * side, rgb(74, 70, 72), M.Cobblestone, "Cylinder", { CastShadow = false })
	part(p, V(0.5, 25, 25), CF(MID) * side, RUST, M.CorrodedMetal, "Cylinder", { CastShadow = false, CanCollide = false, CanQuery = false })
	part(p, V(0.5, 24, 24), CF(MID + V(0, 0.03, 0)) * side, rgb(58, 52, 58), M.Slate, "Cylinder", { CastShadow = false })
	for i = 0, 4 do
		local f = CF(MID + V(0, 0.07, 0)) * A(0, rad(i * 72), 0)
		part(p, V(0.5, 6.6, 6.6), f * CF(0, 0, -5) * side, rgb(112, 74, 82), M.Concrete, "Cylinder", flat)
	end
	part(p, V(0.5, 5, 5), CF(MID + V(0, 0.11, 0)) * side, rgb(128, 104, 66), M.CorrodedMetal, "Cylinder", flat)

	-- the arch over the way in from the main road
	local arch = CF(425, GROUND, -46)
	for _, x in { -14, 14 } do
		part(p, V(4, 3, 4), arch * CF(x, 1.5, 0), rgb(120, 116, 110), M.Concrete)
		part(p, V(1.6, 20, 1.6), arch * CF(x, 12, 0), WOOD, M.Wood)
		part(p, V(2.2, 0.8, 2.2), arch * CF(x, 21.8, 0), IRON, M.CorrodedMetal)
		light(part(p, V(1.6, 1.6, 1.6), arch * CF(x, 23, 0), LAMP, M.Neon, "Ball", { CastShadow = false }), LAMP, 20, 0.7)
	end
	part(p, V(30, 1.2, 1.2), arch * CF(0, 21, 0), WOOD, M.Wood)
	part(p, V(30, 0.8, 0.8), arch * CF(0, 14, 0), WOOD, M.Wood)
	local board = part(p, V(25, 6.2, 0.7), arch * CF(0, 17.5, 0.2), rgb(48, 40, 40), M.WoodPlanks)
	for _, y in { -3.2, 3.2 } do part(p, V(25.6, 0.35, 0.9), board.CFrame * CF(0, y, 0), RUST, M.CorrodedMetal, nil, { CastShadow = false }) end
	words(board, Enum.NormalId.Back, { { text = "FARM TO SURVIVE", at = UDim2.fromScale(0.04, 0.06), size = UDim2.fromScale(0.92, 0.62), color = GOLD }, { text = "Grow by day. Fight by night. Keep the tree alive.", at = UDim2.fromScale(0.06, 0.68), size = UDim2.fromScale(0.88, 0.24) } })
	words(board, Enum.NormalId.Front, { { text = "THE LAST FARM", at = UDim2.fromScale(0.06, 0.1), size = UDim2.fromScale(0.88, 0.8), color = GOLD } })
	-- strings of lights around the plaza
	local poles = {}
	for i, q in { { -25, -14 }, { 25, -14 }, { 25, 14 }, { -25, 14 } } do
		poles[i] = MID + V(q[1], 15, q[2])
		part(p, V(0.8, 15, 0.8), CF(poles[i] - V(0, 7.5, 0)), WOOD, M.Wood)
	end
	for i = 1, 4 do bulbs(p, poles[i], poles[i % 4 + 1], i % 2 == 1 and 15 or 8) end

	-- where to go
	local post = CF(442, GROUND, -213)
	part(p, V(1, 13, 1), post * CF(0, 6.5, 0), WOOD, M.Wood)
	for i, q in { { "HOUSE  \u{2192}", rgb(78, 88, 66), 0.6 }, { "\u{2193}  TOWN", rgb(122, 88, 56), 0.8 }, { "\u{2193}  ARENA", rgb(112, 66, 56), 0 } } do
		local b = part(p, V(9, 2.1, 0.5), post * CF(q[3], 13.4 - i * 2.4, 0.6) * A(0, 0, rad((i % 2 * 2 - 1) * 1.5)), q[2], M.WoodPlanks)
		words(b, Enum.NormalId.Back, { { text = q[1], at = UDim2.fromScale(0.04, 0.12), size = UDim2.fromScale(0.92, 0.76) } }, 40)
	end

	-- how the game works, in four pictures
	local how = CFrame.lookAt(V(466, GROUND, -160), V(425, GROUND, -190))
	for _, x in { -13, 13 } do part(p, V(1.2, 15, 1.2), how * CF(x, 7.5, 0.6), WOOD, M.Wood) end
	local sheet = part(p, V(27, 10.5, 0.6), how * CF(0, 8.6, 0), rgb(52, 44, 42), M.WoodPlanks)
	part(p, V(28.4, 0.7, 2.4), how * CF(0, 14.2, -0.3), WOOD, M.Wood)
	local list = {}
	for i, q in { { "GROW", "Till, plant, water and harvest", rgb(140, 210, 100) }, { "SELL OR BUILD", "Trade crops in town, or turn them into turrets", GOLD }, { "SURVIVE", "Zombies come for the tree every night", rgb(255, 110, 90) }, { "GET RARE", "Mix Essences and open crates", rgb(206, 140, 255) } } do
		local x = (i - 1) * 0.245 + 0.015
		table.insert(list, { text = tostring(i), at = UDim2.fromScale(x + 0.07, 0.05), size = UDim2.fromScale(0.1, 0.17), color = q[3] })
		table.insert(list, { text = q[1], at = UDim2.fromScale(x, 0.54), size = UDim2.fromScale(0.235, 0.14), color = q[3] })
		table.insert(list, { text = q[2], at = UDim2.fromScale(x + 0.012, 0.69), size = UDim2.fromScale(0.21, 0.24) })
	end
	words(sheet, Enum.NormalId.Front, list, 34)
	for i, key in { "C_CARROT", "T_CARROT", "Z_WALKER", "TR_THUNDERORCHID" } do show(p, key, how * CF(10 - (i - 1) * 6.6, 9.4, -1.7), 3.5) end
	for _, x in { -8, 8 } do light(part(p, V(1.6, 0.4, 0.8), how * CF(x, 13.6, -1.6), CREAM, M.Neon, nil, flat), CREAM, 16, 0.8) end

	-- things worth playing for, turning on their stands
	for i, q in { { "W_CINDERMAW", "Cindermaw", "Found in crates", rgb(255, 176, 60), 6 }, { "TR_VOIDROSE", "Void Rose", "Mix two Essences", rgb(190, 110, 255), 6 }, { "CR_LEGENDARY", "Royal Crate", "Beat a boss", rgb(255, 204, 80), 5 } } do
		local at = CFrame.lookAt(MID + V(({ -28, -20, -8 })[i], 0, ({ -14, -25, -31 })[i]), MID)
		part(p, V(1.2, 7.4, 7.4), at * CF(0, 0.6, 0) * side, rgb(96, 92, 90), M.Concrete, "Cylinder")
		part(p, V(1.6, 5.4, 5.4), at * CF(0, 1.8, 0) * side, rgb(66, 62, 64), M.Slate, "Cylinder")
		part(p, V(0.2, 5.7, 5.7), at * CF(0, 2.6, 0) * side, RUST, M.CorrodedMetal, "Cylinder", flat)
		local glow = part(p, V(1, 1, 1), at * CF(0, 6, -2), q[4], nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		light(glow, LAMP, 14, 0.6)
		show(p, q[1], at * CF(0, 6.4, 0) * A(0, rad(70), 0), q[5], true)
		local plate = part(p, V(6, 1.7, 0.3), at * CF(0, 1.5, -3.9) * A(rad(-14), 0, 0), rgb(44, 38, 40), M.Metal)
		words(plate, Enum.NormalId.Front, { { text = q[2], at = UDim2.fromScale(0.04, 0.04), size = UDim2.fromScale(0.92, 0.56), color = LAMP }, { text = q[3], at = UDim2.fromScale(0.04, 0.58), size = UDim2.fromScale(0.92, 0.36) } }, 50)
	end

	-- the bus that brought everyone here, beside the way in. Their camp is in Homestead
	local bus = R.bus(p, CF(476, GROUND, -34) * A(0, rad(84), 0))
	local b = bus.PrimaryPart.CFrame
	for _, x in { -3, 3 } do light(part(p, V(1.4, 1.2, 0.4), b * CF(x, -0.4, -20.7), CREAM, M.Neon, nil, flat), CREAM, 24, 1.4) end
	local dest = part(p, V(7.4, 1.5, 0.3), b * CF(0, 6, -17.2), DARK, M.SmoothPlastic)
	words(dest, Enum.NormalId.Front, { { text = "HEART TREE", at = UDim2.fromScale(0.04, 0.05), size = UDim2.fromScale(0.92, 0.9), color = GOLD } }, 50)
	R.asset(p, "PR_BusStop", CF(396, GROUND, -36) * A(0, rad(180), 0))
	p.Parent = map

	-- the stall in Mossbrook that buys crops
	local spots = workspace.Farm.Spots
	if spots:FindFirstChild("Market") then spots.Market:Destroy() end
	local m = part(spots, V(4, 4, 4), CF(1195.5, 11, -29.6), GOLD, nil, nil, { Name = "Market", Transparency = 1, CanCollide = false, CanQuery = false })
	m:SetAttribute("Reach", 15)
	local sell = part(p, V(9, 2.4, 0.4), CFrame.lookAt(V(1196, 22, -27), V(1215, 22, -5)), rgb(190, 110, 40), M.WoodPlanks)
	words(sell, Enum.NormalId.Front, { { text = "WE BUY CROPS", at = UDim2.fromScale(0.04, 0.12), size = UDim2.fromScale(0.92, 0.76) } }, 40)
	local sp = workspace:FindFirstChild("SpawnLocation") or Instance.new("SpawnLocation")
	sp.Size, sp.CFrame = V(16, 0.4, 16), CFrame.lookAlong(MID + V(0, 0.2, 4), V(0, 0, -1))
	sp.Anchored, sp.Transparency, sp.CanCollide, sp.Neutral, sp.Duration = true, 1, false, true, 0
	for _, d in sp:GetChildren() do d:Destroy() end
	sp.Parent = workspace
	return #p:GetDescendants()
end
return S
