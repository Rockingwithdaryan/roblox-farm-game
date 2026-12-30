-- Editor helper: the six shop stands on Mossbrook's square, one for each shopkeeper, with a big sign and icon that say what it does.
-- To rebuild only these: require(game.ServerStorage.Tools.Stands:Clone()).build()   Run it again after BuildMap or Settlement.
-- A model named ST_MARLA, ST_BRAM, ST_WREN, ST_OSRIC, ST_PELL or ST_SORREL in Assets (front to -Z, pivot on the floor in the middle,
-- keeper at 0, 1.1, 1.6) is used instead of the stand built here.
local RS = game:GetService("ReplicatedStorage")
local V, CF, rgb, M, A = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles
local rad = math.rad
local S = {}
local R = require(script.Parent and script.Parent:FindFirstChild("Ruins") and script.Parent.Ruins:Clone() or game.ServerStorage.Tools.Ruins:Clone())
local P = require(RS.Shared.Places:Clone())
local part = R.part
local WOOD, RUST, IRON, CREAM, DARK, WARM = rgb(108, 84, 60), rgb(122, 74, 54), rgb(92, 94, 98), rgb(222, 208, 176), rgb(38, 38, 42), rgb(255, 206, 130)
local side = A(0, 0, rad(90))
local PASS = { CanCollide = false, CanQuery = false }

-- a model from Assets as a display piece, as big as asked
local function show(p, key: string, cf: CFrame, size: number)
	local c = RS.Assets[key]:Clone()
	local _, s = c:GetBoundingBox()
	c:ScaleTo(c:GetScale() * size / math.max(s.X, s.Y, s.Z))
	c.WorldPivot = CF(c:GetBoundingBox().Position)
	c:PivotTo(cf)
	for _, q in c:GetDescendants() do if q:IsA("BasePart") then q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false end end
	c.Parent = p
	return c
end
local function bottle(p, cf: CFrame, k: number, color: Color3)
	part(p, V(2.6, 2.4, 2.4) * k, cf * CF(0, -0.6 * k, 0) * side, color, M.Neon, "Cylinder", PASS)
	part(p, V(1.6, 1, 1) * k, cf * CF(0, 1.3 * k, 0) * side, color:Lerp(CREAM, 0.4), M.Glass, "Cylinder", PASS)
	part(p, V(0.6, 1.2, 1.2) * k, cf * CF(0, 2.2 * k, 0) * side, rgb(150, 108, 70), M.Wood, "Cylinder", PASS)
	part(p, V(1.4, 0.45, 0.2) * k, cf * CF(0, -0.6 * k, -1.2 * k), CREAM, M.SmoothPlastic, nil, PASS)
	part(p, V(0.45, 1.4, 0.2) * k, cf * CF(0, -0.6 * k, -1.2 * k), CREAM, M.SmoothPlastic, nil, PASS)
end
local function coin(p, cf: CFrame, k: number)
	part(p, V(0.6, 4, 4) * k, cf * A(0, rad(90), 0), rgb(240, 180, 60), M.Metal, "Cylinder", PASS)
	part(p, V(0.7, 3.2, 3.2) * k, cf * A(0, rad(90), 0), rgb(255, 214, 104), M.Neon, "Cylinder", PASS)
	part(p, V(0.6, 2, 0.8) * k, cf, rgb(214, 146, 40), M.Metal, nil, PASS)
end

-- what each one looks like. icon: what floats over the roof. goods: what lies on the counter
S.LOOK = {
	marla = { sign = "SEEDS", color = rgb(96, 142, 74), icon = function(p, c) show(p, "C_CARROT", c * A(0, 0, rad(-20)), 5) end, goods = { "C_CARROT", "C_LETTUCE", "C_TOMATO", "C_CORN" } },
	bram = { sign = "WEAPON UPGRADES", color = rgb(168, 72, 52), icon = function(p, c) show(p, "W_RATTLE", c * A(0, rad(90), 0) * A(rad(18), 0, 0), 6.5) end, goods = { "W_POPPER", "F_SUNSTONE", "W_LATCH", "F_SCRAP" } },
	wren = { sign = "FURNITURE", color = rgb(186, 132, 62), icon = function(p, c) show(p, "D_ARMCHAIR", c, 4.6) end, goods = { "D_GNOME", "D_LANTERN", "D_CLOCK", "D_FLOWERPOT" } },
	osric = { sign = "TONICS", color = rgb(72, 138, 138), icon = function(p, c) bottle(p, c, 1.05, rgb(90, 220, 170)) end, goods = { rgb(90, 220, 170), rgb(240, 110, 120), rgb(120, 160, 250), rgb(250, 200, 90) } },
	pell = { sign = "WE BUY CROPS", color = rgb(204, 146, 48), icon = function(p, c) coin(p, c, 1.15) end, goods = { "C_PUMPKIN", "C_CORN", "C_CABBAGE", "C_TOMATO" } },
	sorrel = { sign = "HEART TREE", color = rgb(196, 92, 138), icon = function(p, c) show(p, "HEARTTREE", c, 5.4) end, goods = { "F_MOONPETAL", "N_CRYSTAL", "F_BERRY", "F_GLOWCAP" } },
}

local function stand(p, id: string, cf: CFrame)
	local m = R.model(p, "Stand_" .. id)
	m:SetAttribute("Npc", id)
	local L = S.LOOK[id]
	local made = RS.Assets:FindFirstChild("ST_" .. id:upper())
	if made then
		local c = made:Clone()
		c:PivotTo(cf)
		for _, q in c:GetDescendants() do if q:IsA("BasePart") then q.Anchored, q.CanCollide = true, false end end
		c.Parent = m
		part(m, V(14, 4, 2.6), cf * CF(0, 2, -1.8), DARK, M.Wood, nil, { Transparency = 1 })
		part(m, V(14, 10, 0.6), cf * CF(0, 5, 4), DARK, M.Wood, nil, { Transparency = 1, CanQuery = false })
		-- light under the roof and on the sign
		for _, q in { { V(0, 8, -1), 18, 1 }, { V(0, 14, -7), 11, 1.4 } } do
			local lamp = part(m, V(0.4, 0.4, 0.4), cf * CF(q[1]), WARM, M.Neon, nil, { CanCollide = false, CanQuery = false, Transparency = 1 })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = WARM, q[2], q[3], lamp
		end
		return
	end
	local deep = L.color:Lerp(DARK, 0.35)
	-- the floor the keeper stands on, the counter with its painted front
	part(m, V(14.4, 1.1, 5), cf * CF(0, 0.55, 1.7), WOOD:Lerp(DARK, 0.2), M.WoodPlanks)
	part(m, V(13.6, 3.7, 2.2), cf * CF(0, 1.85, -1.9), WOOD, M.WoodPlanks)
	for i = -2, 2 do part(m, V(2.5, 2.7, 0.2), cf * CF(i * 2.68, 1.8, -3.08) * A(0, 0, rad(i % 2 == 0 and 1 or -1)), i % 2 == 0 and L.color or CREAM, M.WoodPlanks, nil, PASS) end
	part(m, V(14.8, 0.45, 3.2), cf * CF(0, 3.9, -1.9), WOOD:Lerp(CREAM, 0.2), M.WoodPlanks)
	-- pipes, a back wall of scrap sheets, a striped roof
	for _, x in { -7, 7 } do for _, z in { -3.4, 4 } do part(m, V(0.5, z < 0 and 10.4 or 11.8, 0.5), cf * CF(x, (z < 0 and 10.4 or 11.8) / 2, z), RUST, M.CorrodedMetal) end end
	for i = -2, 2 do part(m, V(2.75, 6.4 + i % 2 * 0.5, 0.25), cf * CF(i * 2.75, 4.4, 4.1), i % 2 == 0 and IRON or deep, M.CorrodedMetal) end
	for i = -3, 3 do
		local color = i % 2 == 0 and L.color or CREAM
		part(m, V(2.28, 0.25, 9.6), cf * CF(i * 2.28, 11, 0.1) * A(rad(-10), 0, 0), color, M.Fabric)
		part(m, V(2.28, 1.1, 0.2), cf * CF(i * 2.28, 9.75, -4.6), color, M.Fabric, nil, PASS)
	end
	-- the sign and the thing it sells, high enough to be seen from across the square
	for _, x in { -4.4, 4.4 } do part(m, V(0.4, 4, 0.4), cf * CF(x, 11.6, -3.9), RUST, M.CorrodedMetal, nil, PASS) end
	part(m, V(13.4, 2.7, 0.3), cf * CF(0, 12.3, -4.2), deep, M.Metal, nil, PASS)
	local board = part(m, V(12.8, 2.1, 0.3), cf * CF(0, 12.3, -4.32), DARK, M.WoodPlanks, nil, PASS)
	R.text(board, Enum.NormalId.Front, L.sign, rgb(255, 236, 196))
	L.icon(m, cf * CF(0, 16.8, -3.6))
	-- the goods, a lamp under the roof, and something beside the counter
	for i, g in L.goods do
		local at = cf * CF(({ -5.9, -3.7, 3.7, 5.9 })[i], 4.12, -2) -- the middle stays free, so the keeper can be seen
		if typeof(g) == "string" then
			part(m, V(1.9, 0.35, 1.9), at * CF(0, 0.17, 0), rgb(128, 98, 68), M.WoodPlanks, nil, PASS)
			show(m, g, at * CF(0, 1.1, 0) * (g:sub(1, 2) == "W_" and A(0, rad(90), 0) or CF()), 1.6)
		else for k = -1, 1, 2 do bottle(m, at * CF(k * 0.5, 0.65, 0), 0.32, g) end end
	end
	local lamp = part(m, V(0.7, 0.8, 0.7), cf * CF(6.2, 8.6, -3), WARM, M.Neon, nil, PASS)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = WARM, 20, 1.2, lamp
	local up = part(m, V(0.4, 0.4, 0.4), cf * CF(0, 14.6, -7), WARM, M.Neon, nil, { CanCollide = false, CanQuery = false, Transparency = 1 })
	local u = l:Clone()
	u.Range, u.Brightness, u.Parent = 11, 1.6, up
	R.drum(m, cf * CF(9.2, 0, 1.6))
end

function S.build()
	local map = workspace.Map
	if map:FindFirstChild("Stands") then map.Stands:Destroy() end
	local moss = map:FindFirstChild("Mossbrook")
	if moss then for _, d in moss:GetChildren() do if d.Name == "Stall" then d:Destroy() end end end
	local f = Instance.new("Folder")
	f.Name = "Stands"
	for id in P.Stands do stand(f, id, P.stand(id)) end
	f.Parent = map
	-- crops are sold at Pell's
	local spot = workspace.Farm.Spots:FindFirstChild("Market")
	if spot then spot.CFrame = P.stand("pell") * CF(4.5, 3, -2.5) end
	return #f:GetDescendants()
end
return S
