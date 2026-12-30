-- Big signs that tell players where things are: the town, selling, more farmland and new rooms for the house.
-- Guideposts.build() can be run alone. Run it after BuildMap, Homestead or Settlement: they rebuild what some signs hang on.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local G = {}
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local WOOD, DARK, STEEL = rgb(92, 62, 42), rgb(38, 30, 26), rgb(70, 74, 78)

local function part(parent, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, material or Enum.Material.WoodPlanks
	p.Anchored, p.TopSurface, p.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- lines: { text, share of the height, color }. The board's front (-Z) and, if given, its back are lettered.
local function letter(board, face, lines)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0, 1.15
	g.MaxDistance = 700
	g.Parent = board
	local y = 0.06
	for _, l in lines do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Position, t.Size = 1, UDim2.fromScale(0.04, y), UDim2.fromScale(0.92, l[2])
		t.Font, t.TextScaled, t.Text, t.TextColor3 = Enum.Font.FredokaOne, true, l[1], l[3] or rgb(255, 244, 220)
		t.Parent = g
		y += l[2] + 0.02
	end
end
local function lamp(board, x)
	local l = Instance.new("SurfaceLight")
	l.Face, l.Range, l.Angle, l.Brightness, l.Color = Enum.NormalId.Front, 14, 100, 1, rgb(255, 214, 150)
	l.Parent = board
end

-- a road sign on two steel posts, as wide as the road. at: the middle on the ground
local function gantry(parent, name, at, look, width, high, front, back)
	local cf = CFrame.lookAlong(at, look)
	local m = Instance.new("Model")
	m.Name = name
	for _, x in { -width / 2 - 1, width / 2 + 1 } do part(m, "Post", V(1.4, high + 8, 1.4), cf * CF(x, (high + 8) / 2, 0), STEEL, Enum.Material.CorrodedMetal) end
	part(m, "Beam", V(width + 3.4, 1, 1), cf * CF(0, high + 7.6, 0), STEEL, Enum.Material.CorrodedMetal)
	local board = part(m, "Board", V(width, 7, 0.7), cf * CF(0, high + 3.6, 0), rgb(24, 78, 62), Enum.Material.SmoothPlastic)
	part(m, "Rim", V(width + 0.7, 7.7, 0.4), cf * CF(0, high + 3.6, 0), rgb(214, 214, 204), Enum.Material.Metal)
	letter(board, Enum.NormalId.Front, front)
	if back then letter(board, Enum.NormalId.Back, back) end
	lamp(board)
	m.Parent = parent
end
-- a wooden sign on two posts
local function board(parent, name, at, look, size, foot, lines, color)
	local cf = CFrame.lookAlong(at, look)
	local m = Instance.new("Model")
	m.Name = name
	for _, x in { -size.X / 2 + 0.5, size.X / 2 - 0.5 } do part(m, "Post", V(0.7, foot + size.Y, 0.7), cf * CF(x, (foot + size.Y) / 2, 0.55), WOOD) end
	local b = part(m, "Board", V(size.X, size.Y, 0.5), cf * CF(0, foot + size.Y / 2, 0), color or DARK, Enum.Material.SmoothPlastic)
	part(m, "Trim", V(size.X + 0.6, 0.5, 0.8), cf * CF(0, foot + size.Y + 0.1, 0), WOOD)
	part(m, "Trim", V(size.X + 0.6, 0.5, 0.8), cf * CF(0, foot - 0.1, 0), WOOD)
	letter(b, Enum.NormalId.Front, lines)
	lamp(b)
	m.Parent = parent
	return m
end

-- the fields that can be bought: weeds, a sign with the price and striped planks. All of it goes when the field is cleared
function G.fields()
	local farm, rng, gold = workspace.Farm, Random.new(41), rgb(255, 211, 107)
	for _, n in { "EastWeeds" } do if farm:FindFirstChild(n) then farm[n]:Destroy() end end
	if farm.Spots:FindFirstChild("EastField") then farm.Spots.EastField:Destroy() end
	for i, f in C.Fields do
		local w, d = f.cols * C.TileSize, C.OldRows * C.TileSize
		workspace.Terrain:FillBlock(CF(f.x + w / 2, -4, f.z + d / 2), V(w + 4, 8, d + 2), Enum.Material.Ground)
		for _, q in { farm:FindFirstChild("Weeds" .. i), farm.Spots:FindFirstChild("Field" .. i) } do q:Destroy() end
		if f.cost > 0 then
			local x = f.x + w / 2
			local spot = part(farm.Spots, "Field" .. i, V(1, 1, 1), CF(x, 5, f.z - 8), WOOD)
			spot.Transparency, spot.CanCollide, spot.CanQuery = 1, false, false
			local weeds = Instance.new("Model")
			weeds.Name = "Weeds" .. i
			for k = 1, 20 do
				local m = RS.Assets[({ "N_BUSH", "NA_STUMP", "N_BUSH", "NA_LOG", "NA_ROCK_4" })[(k - 1) % 5 + 1]]:Clone()
				m:ScaleTo(m:GetScale() * rng:NextNumber(0.6, 1.1))
				local _, s = m:GetBoundingBox()
				m:PivotTo(CF(f.x + 5 + rng:NextNumber() * (w - 10), C.Ground + (m:GetAttribute("KeepPivot") and 0 or s.Y * 0.4), f.z + 5 + rng:NextNumber() * (d - 10)) * CFrame.Angles(0, rng:NextNumber() * 6, 0))
				for _, q in m:GetDescendants() do if q:IsA("BasePart") then q.Anchored, q.CanCollide = true, false end end
				m.Parent = weeds
			end
			board(weeds, "ForSale", V(x, C.Ground, f.z - 4.6), V(0, 0, -1), V(17, 6.4, 0), 5.4, { { "MORE FARMLAND", 0.42, gold }, { "Clear this field for " .. f.cost .. " coins", 0.24 }, { f.cols * f.rows .. " more plots", 0.16, rgb(220, 232, 222) } }, rgb(44, 78, 40))
			local tape = Instance.new("Model")
			tape.Name = "Barrier"
			for k = 0, w / 4 - 1 do
				if math.abs(f.x + 2 + k * 4 - x) > 7 then part(tape, "Stripe", V(4, 0.9, 0.35), CF(f.x + 2 + k * 4, C.Ground + 3.5, f.z - 6.4), k % 2 == 0 and rgb(236, 176, 48) or rgb(40, 36, 34), Enum.Material.SmoothPlastic) end
			end
			tape.Parent = weeds
			weeds.Parent = farm
		end
	end
end

function G.build()
	local old = workspace.Map:FindFirstChild("Guideposts")
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = "Guideposts"
	local ground = RaycastParams.new()
	ground.FilterType, ground.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
	local function down(x, z) local r = workspace:Raycast(V(x, 90, z), V(0, -200, 0), ground) return V(x, r and r.Position.Y or C.Ground, z) end
	local gold, dim = rgb(255, 211, 107), rgb(220, 232, 222)

	-- the road between the farm and the town
	gantry(f, "ToTown", down(545, 0), V(-1, 0, 0), 30, 13,
		{ { "MOSSBROOK TOWN", 0.5 }, { "Shops, market and people. Straight ahead", 0.28, gold } },
		{ { "THE LAST FARM", 0.5 }, { "Your farm and the Heart Tree. Straight ahead", 0.28, gold } })
	gantry(f, "Welcome", down(905, 0), V(-1, 0, 0), 30, 13,
		{ { "WELCOME TO MOSSBROOK", 0.5 }, { "Seeds   Weapons   Furniture   Tonics", 0.28, gold } },
		{ { "LEAVING MOSSBROOK", 0.5 }, { "Be home before " .. C.clock(C.DuskHour), 0.28, gold } })
	-- across the road from the farm's gate: which way is which. Seen from the gate, the town is on the left
	board(f, "Junction", down(425, 27), V(0, 0, -1), V(20, 6.4, 0), 5, { { "\u{2190} TOWN", 0.4, gold }, { "ARENA \u{2192}", 0.4, rgb(255, 170, 205) } })

	-- where to sell
	local bin = workspace.Farm.Spots.Bin.Position
	board(f, "Sell", V(bin.X, C.Ground, bin.Z + 3.2), V(0, 0, -1), V(12, 4.6, 0), 7.2, { { "SELL CROPS HERE", 0.5, gold }, { "Shipping bin", 0.28, dim } }, rgb(120, 52, 30))

	G.fields()

	-- the rooms the house can still get
	local house = workspace.Farm.House
	for i, side in { [2] = -1, [3] = 1 } do
		local cap = house:FindFirstChild("Cap" .. i)
		if cap then
			for _, n in { "Plaque", "Frame" } do while cap:FindFirstChild(n) do cap[n]:Destroy() end end
			local paper = cap.Wallpaper
			local face = paper.Position + V(side * 0.3, 0, 0)
			local cf = CFrame.lookAlong(face, V(side, 0, 0))
			local h, w = paper.Size.Y, paper.Size.Z
			-- a bright frame round the blocked doorway
			for _, q in { { V(0.4, h, 0.2), CF(-w / 2 + 0.3, 0, 0) }, { V(0.4, h, 0.2), CF(w / 2 - 0.3, 0, 0) }, { V(w, 0.4, 0.2), CF(0, h / 2 - 0.3, 0) } } do
				part(cap, "Frame", q[1], cf * q[2], rgb(236, 176, 48), Enum.Material.SmoothPlastic).CanCollide = false
			end
			local b = part(cap, "Plaque", V(w - 2, 5.4, 0.3), cf * CF(0, 0.6, 0), DARK, Enum.Material.SmoothPlastic)
			b.CanCollide = false
			letter(b, Enum.NormalId.Front, { { "NEW ROOM", 0.3, gold }, { C.House.names[i], 0.3 }, { C.House.costs[i - 1] .. " coins", 0.24, gold } })
		end
	end
	f.Parent = workspace.Map
end

return G
