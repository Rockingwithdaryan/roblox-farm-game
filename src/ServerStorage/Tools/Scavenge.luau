-- Puts everything that can be searched into the world, and builds the three small puzzles.
-- Run alone: require(game.ServerStorage.Tools.Scavenge:Clone()).build(). It replaces Map.Scav and nothing else.
-- Run it again after Sites, Outskirts or BuildMap. What is inside each thing is in Shared.Scav.
--
-- To use a real model in place of a stand-in, put it in ReplicatedStorage.Assets as SC_ and the kind in capitals, such as SC_TOOLBOX,
-- facing -Z with its pivot at the middle of its base, and run build() again. A child model named door swings open (its pivot is the hinge,
-- its attribute Swing how far, in degrees). Parts named loot vanish when it is emptied.
local RS = game:GetService("ReplicatedStorage")
local Tags = game:GetService("CollectionService")
local S = require(RS.Shared.Scav:Clone())
local P = require(RS.Shared.Places)
local T = {}
local V, CF, rgb, M, A, rad = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles, math.rad
local IRON, RUST, DARK, WOOD, WHITE = rgb(96, 100, 104), rgb(138, 84, 54), rgb(42, 42, 46), rgb(112, 88, 64), rgb(206, 202, 190)
local root, rng, lists, counts

local function part(p, size, cf, color, mat, name, shape)
	local q = Instance.new("Part")
	q.Size, q.CFrame, q.Color, q.Material, q.Name = size, cf, color, mat or M.SmoothPlastic, name or "Part"
	q.Anchored, q.TopSurface, q.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then q.Shape = Enum.PartType[shape] end
	q.Parent = p
	return q
end
local function text(b, words, color)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 0.4, 160
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.Position, t.Size = 1, UDim2.fromScale(0.05, 0.06), UDim2.fromScale(0.9, 0.88)
	t.Font, t.TextScaled, t.Text, t.TextColor3, t.Parent = Enum.Font.SpecialElite, true, words, color or rgb(238, 226, 200), g
	g.Parent = b
end
local function door(m, hinge: CFrame, swing: Vector3)
	local d = Instance.new("Model")
	d.Name, d.WorldPivot = "door", hinge
	d:SetAttribute("Swing", swing)
	d.Parent = m
	return d
end
local function asset(m, name, scale, cf)
	local a = RS.Assets[name]:Clone()
	a:ScaleTo(a:GetScale() * scale)
	local box, size = a:GetBoundingBox()
	a:PivotTo(cf * CF(0, size.Y / 2, 0) * box:ToObjectSpace(a:GetPivot()))
	for _, d in a:GetDescendants() do if d:IsA("BasePart") then d.Anchored = true end end
	a.Parent = m
	return a, size
end

-- STAND-INS: each stands on cf and faces -Z. They give back how big they are.
local L = {}
function L.junk(m, cf)
	part(m, V(7.6, 1.6, 6.4), cf * CF(0, 0.2, 0), rgb(82, 70, 58), M.Slate, nil, "Ball")
	asset(m, "F_SCRAP", 1.5, cf * CF(-1, 0.6, 0.4))
	part(m, V(1.1, 2.9, 2.9), cf * CF(1.9, 1.1, 0.9) * A(0, 0.4, rad(66)), DARK, M.Rubber, nil, "Cylinder")
	part(m, V(2.4, 2, 1.7), cf * CF(1.6, 1.1, -1.4) * A(0.2, 0.5, 0.15), RUST, M.CorrodedMetal)
	part(m, V(0.3, 4.4, 0.3), cf * CF(-1.9, 1.9, 1) * A(0.5, 0, 0.5), IRON, M.CorrodedMetal)
	part(m, V(1.2, 1, 1), cf * CF(-0.4, 1.9, -1) * A(0.3, 0.8, 0), rgb(96, 128, 132), M.Metal, "loot")
	part(m, V(0.7, 1, 0.7), cf * CF(0.5, 1.9, -1.4) * A(0.9, 0, 0.6), rgb(186, 150, 74), M.Metal, "loot")
	return V(6, 3, 5)
end
function L.scrappile(m, cf)
	asset(m, "F_SCRAP", 1.9, cf)
	part(m, V(3.4, 0.25, 1.4), cf * CF(0.6, 1.6, -0.8) * A(0.3, 0.6, 0.2), rgb(150, 152, 150), M.DiamondPlate, "loot")
	part(m, V(0.4, 2.6, 0.4), cf * CF(-1, 1.8, 0.2) * A(1.1, 0, 0.4), RUST, M.CorrodedMetal, "loot")
	return V(4.6, 2.8, 4.2)
end
function L.box(m, cf)
	part(m, V(3.2, 2.4, 2.6), cf * CF(0, 1.2, 0), WOOD, M.WoodPlanks)
	for _, x in { -1.45, 1.45 } do part(m, V(0.4, 2.5, 2.7), cf * CF(x, 1.25, 0), rgb(84, 62, 44), M.Wood) end
	local d = door(m, cf * CF(0, 2.4, 1.3), V(-105, 0, 0))
	part(d, V(3.3, 0.3, 2.7), cf * CF(0, 2.55, 0), rgb(128, 100, 72), M.WoodPlanks)
	part(m, V(2.4, 0.2, 1.9), cf * CF(0, 2.36, 0), rgb(40, 32, 26), M.Fabric)
	return V(3.4, 2.8, 2.8)
end
function L.bush(m, cf)
	local b = asset(m, "N_BUSH", 0.85, cf)
	for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.CanCollide = false end end
	for i = 0, 8 do
		local a = i * 2.4
		part(m, V(0.62, 0.62, 0.62), cf * CF(math.cos(a) * 2.7, 1.5 + i % 3 * 0.9, math.sin(a) * 1.9), i % 2 == 0 and rgb(126, 62, 188) or rgb(158, 74, 176), M.SmoothPlastic, "loot", "Ball").CanCollide = false
	end
	return V(6, 4, 4.4)
end
function L.toolbox(m, cf)
	part(m, V(2.6, 1.1, 1.2), cf * CF(0, 0.55, 0), rgb(172, 52, 42), M.Metal)
	local d = door(m, cf * CF(0, 1.1, 0.6), V(-100, 0, 0))
	part(d, V(2.6, 0.4, 1.2), cf * CF(0, 1.3, 0), rgb(150, 42, 34), M.Metal)
	part(d, V(1.4, 0.25, 0.25), cf * CF(0, 1.72, 0), DARK, M.Metal)
	part(m, V(2.2, 0.1, 0.9), cf * CF(0, 1.1, 0), DARK, M.Metal)
	return V(2.7, 1.8, 1.3)
end
function L.backpack(m, cf)
	part(m, V(1.8, 2.2, 1.1), cf * CF(0, 1.1, 0) * A(rad(8), 0, 0), rgb(92, 104, 70), M.Fabric)
	part(m, V(1.3, 0.9, 0.5), cf * CF(0, 0.7, -0.7), rgb(76, 86, 58), M.Fabric)
	local d = door(m, cf * CF(0, 2.2, 0.5), V(-80, 0, 0))
	part(d, V(1.9, 0.35, 1.3), cf * CF(0, 2.3, -0.1), rgb(70, 80, 54), M.Fabric)
	part(m, V(2, 0.5, 0.5), cf * CF(0, 2.75, 0.3), rgb(150, 120, 82), M.Fabric)
	return V(2, 3, 1.6)
end
function L.cabinet(m, cf)
	part(m, V(2.4, 5, 2.4), cf * CF(0, 2.5, 0.1), rgb(108, 118, 112), M.Metal)
	for i = 0, 2 do
		local o = i == 2 and door(m, cf * CF(0, 0.9 + i * 1.6, -1.1), V(12, 0, 0)) or m
		part(o, V(2.1, 1.4, 0.2), cf * CF(0, 0.9 + i * 1.6, -1.15), rgb(128, 138, 132), M.Metal)
		part(o, V(0.8, 0.15, 0.2), cf * CF(0, 1 + i * 1.6, -1.3), DARK, M.Metal)
	end
	return V(2.4, 5, 2.6)
end
function L.desk(m, cf)
	part(m, V(6, 0.4, 3), cf * CF(0, 3, 0), WOOD, M.WoodPlanks)
	part(m, V(1.8, 2.8, 2.6), cf * CF(-2, 1.4, 0), rgb(94, 74, 54), M.Wood)
	part(m, V(0.4, 2.8, 2.6), cf * CF(2.7, 1.4, 0), rgb(94, 74, 54), M.Wood)
	part(m, V(1.9, 1.5, 0.3), cf * CF(1, 4, 0.7), DARK)
	part(m, V(1.3, 0.12, 1), cf * CF(-1, 3.25, -0.4) * A(0, 0.3, 0), WHITE, nil, "loot")
	return V(6, 4.6, 3)
end
function L.locker(m, cf)
	part(m, V(2.4, 6.4, 0.2), cf * CF(0, 3.2, 1), rgb(74, 98, 112), M.Metal)
	for _, x in { -1.15, 1.15 } do part(m, V(0.15, 6.4, 2.1), cf * CF(x, 3.2, 0), rgb(74, 98, 112), M.Metal) end
	for _, y in { 0.1, 4.6, 6.4 } do part(m, V(2.3, 0.2, 2.1), cf * CF(0, y, 0), rgb(66, 88, 100), M.Metal) end
	local d = door(m, cf * CF(-1.15, 3.2, -1.05), V(0, -100, 0))
	part(d, V(2.3, 6.3, 0.18), cf * CF(0, 3.2, -1.05), rgb(86, 114, 130), M.Metal)
	part(d, V(0.2, 0.7, 0.25), cf * CF(0.8, 3.2, -1.2), DARK, M.Metal)
	return V(2.4, 6.6, 2.4)
end
function L.fridge(m, cf)
	part(m, V(3, 6.8, 0.3), cf * CF(0, 3.4, 1.2), WHITE, M.Metal)
	for _, x in { -1.4, 1.4 } do part(m, V(0.25, 6.8, 2.4), cf * CF(x, 3.4, 0), WHITE, M.Metal) end
	for _, y in { 0.15, 2.4, 4.4, 6.7 } do part(m, V(2.7, 0.2, 2.3), cf * CF(0, y, 0.1), rgb(176, 182, 184), M.Metal) end
	local d = door(m, cf * CF(-1.4, 3.4, -1.2), V(0, -105, 0))
	part(d, V(3, 6.8, 0.3), cf * CF(0, 3.4, -1.3), rgb(216, 212, 200), M.Metal)
	part(d, V(0.2, 2, 0.3), cf * CF(1.1, 3.8, -1.55), IRON, M.Metal)
	return V(3, 6.8, 2.8)
end
function L.register(m, cf)
	part(m, V(6, 3, 2.4), cf * CF(0, 1.5, 0), rgb(120, 86, 62), M.WoodPlanks)
	part(m, V(6.3, 0.25, 2.7), cf * CF(0, 3.1, 0), rgb(66, 62, 60), M.SmoothPlastic)
	part(m, V(1.8, 0.7, 1.5), cf * CF(0.8, 3.55, 0), DARK)
	part(m, V(1.6, 0.9, 0.6), cf * CF(0.8, 4.2, 0.4) * A(rad(-20), 0, 0), rgb(196, 188, 168))
	local d = door(m, cf * CF(0.8, 3.5, -0.75), V(25, 0, 0))
	part(d, V(1.6, 0.45, 0.2), cf * CF(0.8, 3.5, -0.8), IRON, M.Metal)
	return V(6.3, 4.6, 2.7)
end
function L.vending(m, cf)
	part(m, V(3.8, 7.4, 2.6), cf * CF(0, 3.7, 0.1), rgb(176, 58, 46), M.Metal)
	part(m, V(2.5, 4.6, 0.2), cf * CF(-0.4, 4.6, -1.25), rgb(56, 74, 84), M.Glass)
	for i = 0, 5 do part(m, V(0.5, 0.8, 0.3), cf * CF(-1.2 + i % 3 * 0.8, 3.6 + i // 3 * 1.7, -1.3), ({ rgb(232, 176, 62), rgb(96, 168, 196), rgb(196, 214, 120) })[i % 3 + 1], nil, "loot") end
	part(m, V(2.6, 0.8, 0.2), cf * CF(-0.4, 1.3, -1.25), DARK)
	return V(3.8, 7.4, 2.8)
end
function L.shelf(m, cf)
	for _, x in { -2.4, 2.4 } do part(m, V(0.25, 5.6, 1.6), cf * CF(x, 2.8, 0), IRON, M.Metal) end
	for i = 0, 2 do
		part(m, V(4.8, 0.2, 1.6), cf * CF(0, 0.8 + i * 2, 0), IRON, M.Metal)
		for k = 0, 1 do part(m, V(0.9, 0.9, 0.9), cf * CF(-1.4 + k * 2.2 + i * 0.4, 1.35 + i * 2, -0.1) * A(0, i + k, 0), k == 0 and rgb(176, 132, 84) or rgb(92, 122, 128), nil, i == 1 and "loot" or nil) end
	end
	return V(5, 5.6, 1.7)
end
function L.supplies(m, cf)
	part(m, V(4, 2.4, 2.8), cf * CF(0, 1.2, 0), rgb(92, 98, 66), M.WoodPlanks)
	local d = door(m, cf * CF(0, 2.4, 1.4), V(-100, 0, 0))
	part(d, V(4.1, 0.35, 2.9), cf * CF(0, 2.55, 0), rgb(76, 82, 54), M.WoodPlanks)
	part(m, V(1.2, 1.2, 0.1), cf * CF(0, 1.2, -1.42), rgb(222, 210, 176), M.SmoothPlastic)
	return V(4.1, 2.8, 2.9)
end
function L.medical(m, cf)
	part(m, V(3, 4.8, 1.4), cf * CF(0, 2.4, 0.1), WHITE, M.Metal)
	local d = door(m, cf * CF(-1.5, 2.4, -0.6), V(0, -105, 0))
	part(d, V(2.9, 4.6, 0.2), cf * CF(0, 2.4, -0.7), rgb(224, 222, 212), M.Metal)
	part(d, V(1.4, 0.45, 0.1), cf * CF(0, 3, -0.84), rgb(200, 58, 48))
	part(d, V(0.45, 1.4, 0.1), cf * CF(0, 3, -0.84), rgb(200, 58, 48))
	return V(3, 4.8, 1.8)
end
function L.trunk(m, cf)
	part(m, V(4.4, 2, 2.6), cf * CF(0, 1, 0), rgb(74, 100, 116), M.Metal)
	local d = door(m, cf * CF(0, 2, 1.3), V(-95, 0, 0))
	part(d, V(4.4, 0.4, 2.6), cf * CF(0, 2.2, 0), rgb(88, 118, 136), M.Metal)
	part(m, V(3.8, 0.1, 2), cf * CF(0, 2.02, 0), DARK, M.Fabric)
	for _, x in { -1.6, 1.6 } do part(m, V(0.8, 0.5, 0.2), cf * CF(x, 1.2, -1.35), rgb(206, 62, 46)) end
	return V(4.4, 2.6, 2.8)
end
function L.ammo(m, cf)
	part(m, V(2.6, 1.4, 1.6), cf * CF(0, 0.7, 0), rgb(76, 84, 54), M.Metal)
	local d = door(m, cf * CF(0, 1.4, 0.8), V(-100, 0, 0))
	part(d, V(2.7, 0.3, 1.7), cf * CF(0, 1.5, 0), rgb(64, 72, 46), M.Metal)
	part(m, V(1.5, 0.4, 0.1), cf * CF(0, 0.8, -0.82), rgb(222, 184, 74))
	return V(2.7, 1.8, 1.8)
end
function L.machine(m, cf)
	part(m, V(4.4, 3.4, 3), cf * CF(0, 1.7, 0), rgb(150, 116, 52), M.CorrodedMetal)
	part(m, V(1.2, 2.4, 2.4), cf * CF(-0.9, 2.6, -1.3) * A(0, rad(90), 0), DARK, M.Metal, nil, "Cylinder")
	part(m, V(0.6, 3, 0.6), cf * CF(1.5, 4.6, 0.8), RUST, M.CorrodedMetal)
	part(m, V(1.4, 1, 0.3), cf * CF(1.1, 2.4, -1.6), IRON, M.DiamondPlate, "loot")
	return V(4.4, 5, 3.4)
end
function L.farmbox(m, cf)
	part(m, V(3.4, 2.2, 2.2), cf * CF(0, 1.1, 0), rgb(118, 92, 58), M.WoodPlanks)
	for i = -1, 1 do part(m, V(0.9, 1.1, 0.7), cf * CF(i, 2.4, 0) * A(0, i * 0.3, 0.1), ({ rgb(214, 128, 58), rgb(128, 176, 84), rgb(196, 172, 92) })[i + 2], M.Fabric, "loot") end
	return V(3.4, 2.9, 2.2)
end
function L.lab(m, cf)
	part(m, V(2.8, 2.8, 1.8), cf * CF(0, 1.4, 0), rgb(186, 192, 194), M.Metal)
	local d = door(m, cf * CF(0, 2.8, 0.9), V(-95, 0, 0))
	part(d, V(2.9, 0.6, 1.9), cf * CF(0, 3.1, 0), rgb(206, 210, 210), M.Metal)
	part(m, V(2.2, 0.3, 1.2), cf * CF(0, 2.8, 0), rgb(120, 230, 170), M.Neon, "loot")
	return V(2.9, 3.5, 2)
end
L.garagechest, L.pharmacy = L.locker, L.medical
function L.safe(m, cf)
	part(m, V(3.4, 4, 3), cf * CF(0, 2, 0.1), rgb(62, 66, 72), M.Metal)
	local d = door(m, cf * CF(-1.6, 2, -1.4), V(0, -100, 0))
	part(d, V(3.1, 3.6, 0.35), cf * CF(0, 2, -1.55), rgb(84, 90, 96), M.Metal)
	part(d, V(0.3, 1.2, 1.2), cf * CF(0.2, 2, -1.8) * A(0, rad(90), 0), rgb(206, 172, 86), M.Metal, nil, "Cylinder")
	return V(3.4, 4, 3.4)
end

-- PLACING --------------------------------------------------------------------------------
local ray = RaycastParams.new()
ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map, workspace.Terrain }
local over = OverlapParams.new()
over.FilterType, over.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map }
local function floorAt(x, z, y)
	return workspace:Raycast(V(x, y and y + 5 or 400, z), V(0, y and -14 or -500, 0), ray)
end
local function name(place): string
	counts[place] = (counts[place] or 0) + 1
	return place .. "_" .. counts[place]
end
-- kind at x, z, turned by yaw. y: about how high its floor is, for things indoors. Steps aside if something is in the way.
-- exact: stay on the spot. Needed inside models that are one mesh, such as the fuel stop's shop
local inside: string? = nil -- the locked room the next things stand in
local function put(place, kind, x, z, yaw, y, exact)
	local m = Instance.new("Model")
	local size
	if RS.Assets:FindFirstChild("SC_" .. kind:upper()) then
		local _, s = asset(m, "SC_" .. kind:upper(), 1, CF())
		size = s
	else size = L[kind](m, CF()) end
	local core = part(m, V(1, 1, 1), CF(0, math.min(size.Y * 0.6, 2.6), -size.Z / 2 + 0.3), WHITE, nil, "core")
	core.Transparency, core.CanCollide, core.CanQuery, core.CanTouch, core.CastShadow = 1, false, false, false, false
	core.PivotOffset = core.CFrame:Inverse()
	m.PrimaryPart = core
	local spot
	for i = 0, 40 do
		local a, d = i * 2.4, i * 0.14
		local px, pz = x + math.cos(a) * d, z + math.sin(a) * d
		local hit = floorAt(px, pz, y)
		if hit and hit.Material ~= M.Water and (y and math.abs(hit.Position.Y - y) < 0.9 or not y and hit.Normal.Y > 0.86) then -- never on top of the furniture
			local cf = CF(hit.Position) * A(0, rad(yaw), 0)
			if exact or #workspace:GetPartBoundsInBox(cf * CF(0, size.Y / 2 + 0.7, 0), V(size.X, size.Y - 0.6, size.Z), over) == 0 then spot = cf break end
		end
	end
	if not spot then
		m:Destroy()
		table.insert(T.missed, place .. " " .. kind .. " at " .. math.floor(x) .. ", " .. math.floor(z))
		return nil
	end
	m:PivotTo(spot)
	m.Name = name(place)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- its lid, loot and prompt arrive together
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Behind", inside)
	if place ~= "wild" then
		m:SetAttribute("Place", place)
		lists[place] = lists[place] or {}
		table.insert(lists[place], m.Name .. ":" .. kind)
	end
	m.Parent = root
	Tags:AddTag(m, "Scav")
	return m
end

-- a small locked room. cf is the middle of its floor, the door is at -Z. Returns the folder for the puzzle's own parts.
local function room(id, cf, w, d, words)
	local f = Instance.new("Model")
	f.Name = "Room_" .. id
	f.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	f:SetAttribute("Puzzle", id)
	inside = id
	local wall, h = rgb(112, 114, 112), 8.6
	part(f, V(w + 1, 4, d + 1), cf * CF(0, -1.9, 0), rgb(98, 96, 92), M.Concrete)
	part(f, V(w + 1, 0.6, d + 1), cf * CF(0, h + 0.3, 0), rgb(92, 84, 76), M.CorrodedMetal)
	part(f, V(w, h, 0.6), cf * CF(0, h / 2, d / 2 - 0.3), wall, M.CorrodedMetal)
	for _, s in { -1, 1 } do
		part(f, V(0.6, h, d), cf * CF(s * (w / 2 - 0.3), h / 2, 0), wall, M.CorrodedMetal)
		part(f, V((w - 5) / 2, h, 0.6), cf * CF(s * (w / 2 - (w - 5) / 4), h / 2, -d / 2 + 0.3), wall, M.CorrodedMetal)
	end
	part(f, V(5, h - 7, 0.6), cf * CF(0, 7 + (h - 7) / 2, -d / 2 + 0.3), wall, M.CorrodedMetal)
	for i = -2, 2 do
		local bar = part(f, V(0.35, 7, 0.35), cf * CF(i * 1.05, 3.5, -d / 2 + 0.3), rgb(196, 156, 58), M.Metal, "Bar")
		bar:SetAttribute("Puzzle", id) Tags:AddTag(bar, "ScavGate")
	end
	local gate = part(f, V(5, 7, 0.2), cf * CF(0, 3.5, -d / 2 + 0.3), rgb(150, 150, 146), M.DiamondPlate, "Gate")
	gate.Transparency = 0.25
	gate:SetAttribute("Puzzle", id) Tags:AddTag(gate, "ScavGate")
	local lamp = part(f, V(1.6, 0.5, 0.5), cf * CF(0, 7.6, -d / 2 - 0.2), rgb(150, 54, 44), M.SmoothPlastic, "Lamp")
	lamp:SetAttribute("Puzzle", id) Tags:AddTag(lamp, "ScavLamp")
	text(part(f, V(w - 1, 1.9, 0.2), cf * CF(0, h + 1.5, -d / 2 + 0.3), rgb(56, 70, 64), M.Metal), words)
	f.Parent = root
	Tags:AddTag(f, "ScavPuzzle")
	return f
end

-- LAST STOP FUEL: a quiet first stop. Repair the generator and the mechanic's workshop opens
local function fuel()
	local y = 4.6
	put("fuel", "register", 669, 325, 90, y, true) put("fuel", "fridge", 684, 341, 90, y, true) put("fuel", "shelf", 677, 319.6, 180, y, true)
	put("fuel", "backpack", 670, 346, 40, y, true) put("fuel", "vending", 660, 352, 90, y) put("fuel", "trunk", 676, 301, 10, y)
	put("fuel", "toolbox", 654, 343, 110, y, true) put("fuel", "toolbox", 632, 345, 90, y)
	local g = floorAt(648, 388)
	local cf = CF(648, g.Position.Y + 0.4, 389)
	local f = room("fuel", cf, 14, 12, "WORKSHOP")
	put("fuel", "garagechest", 645, 392.4, 0, cf.Y) put("fuel", "machine", 651, 391.6, 0, cf.Y)
	-- the generator, on the station's side of the workshop
	local gen = CF(661, floorAt(661, 381).Position.Y, 381)
	local body = part(f, V(5, 3, 2.8), gen * CF(0, 1.9, 0), rgb(196, 150, 52), M.CorrodedMetal, "Generator")
	part(f, V(5.6, 0.5, 3.2), gen * CF(0, 0.25, 0), DARK, M.Metal)
	part(f, V(0.5, 2.4, 0.5), gen * CF(-1.8, 4.4, 0.6), RUST, M.CorrodedMetal)
	part(f, V(1.8, 1.2, 0.2), gen * CF(0.8, 2.3, -1.5), DARK)
	local lamp = part(f, V(0.5, 0.5, 0.2), gen * CF(1.4, 2.5, -1.65), rgb(150, 54, 44), nil, "Lamp")
	lamp:SetAttribute("Puzzle", "fuel") Tags:AddTag(lamp, "ScavLamp")
	part(f, V(7, 0.25, 0.25), CF((body.Position + cf * V(7, 1.4, 0)) / 2 - V(0, 1.2, 0)) * A(0, rad(20), 0), DARK, M.Rubber)
	-- what the mechanic left
	text(part(f, V(3.2, 2.2, 0.15), cf * CF(-4.9, 4.6, -6.2), rgb(214, 200, 164), M.Cardboard), "Door is electric.\nFix the generator\nif you need tools.\n- Ed", rgb(60, 44, 34))
end

-- MERCY FIELD HOSPITAL: flip three breakers in the order written on the chart, and the cold store opens
local function hospital()
	local y = 4.6
	put("hospital", "medical", 1489, -424, 0, y) put("hospital", "medical", 1501, -424, 0, y) put("hospital", "backpack", 1495, -446, 60, y)
	put("hospital", "medical", 1538, -416, 0, y) put("hospital", "desk", 1529, -452, 20, y) put("hospital", "supplies", 1521, -416, 0, y)
	put("hospital", "locker", 1560, -430, 12, y) put("hospital", "medical", 1569, -431, 12, y)
	put("hospital", "ammo", 1510, -494, 0) put("hospital", "trunk", 1527, -489, 160) put("hospital", "supplies", 1486, -486, 30)
	local g = floorAt(1512, -397)
	local cf = CF(1512, g.Position.Y + 0.5, -396)
	local f = room("hospital", cf, 14, 12, "COLD STORE")
	put("hospital", "pharmacy", 1508.6, -392, 0, cf.Y) put("hospital", "lab", 1515.4, -392, 0, cf.Y)
	-- the breaker board, beside the door
	local b = cf * CF(11, 0, -4)
	for _, x in { -2.4, 2.4 } do part(f, V(0.4, 7, 0.4), b * CF(x, 2.7, 0.3), IRON, M.Metal) end
	part(f, V(5.6, 3.6, 0.4), b * CF(0, 4, 0), rgb(84, 90, 92), M.Metal)
	for i, c in { "Blue", "Red", "Green" } do part(f, V(1, 1.5, 0.5), b * CF((i - 2) * 1.7, 3.8, -0.35), S.Colors[c], nil, "Switch" .. c) end
	text(part(f, V(5, 0.8, 0.1), b * CF(0, 5.3, -0.24), rgb(56, 60, 62)), "BREAKERS. ORDER ON THE CHART")
	-- the chart, on a stand in the first tent
	local e = CF(1495, floorAt(1495, -455, y).Position.Y, -455) * A(0, rad(10), 0)
	for _, x in { -1.6, 1.6 } do part(f, V(0.25, 5.4, 0.25), e * CF(x, 2.7, 0.2), IRON, M.Metal) end
	text(part(f, V(3.8, 3.2, 0.15), e * CF(0, 4.2, 0), rgb(222, 216, 198), M.SmoothPlastic, "Clue"), "RESTART THE COLD STORE", rgb(52, 44, 40))
end

-- ASHFALL CITY: a guard's desk on one of three floors has the key card for the records room on the sixth
local function city()
	local function up(floor) return 4.6 + (floor - 1) * 13 + 0.6 end
	put("city", "vending", -872, -266, 0, up(1)) put("city", "desk", -888, -268, 0, up(1)) put("city", "locker", -866, -268, 0, up(1))
	put("city", "cabinet", -868, -300, 180, up(2)) put("city", "desk", -876, -268, 0, up(2))
	put("city", "cabinet", -890, -268, 0, up(3)) put("city", "backpack", -874, -300, 150, up(3))
	put("city", "desk", -872, -270, 0, up(4)) put("city", "locker", -890, -302, 180, up(4))
	put("city", "cabinet", -884, -300, 180, up(5)) put("city", "medical", -890, -266, 0, up(5))
	put("city", "backpack", -870, -302, 200, up(6)) put("city", "cabinet", -892, -300, 180, up(7)) put("city", "desk", -872, -270, 0, up(7))
	put("city", "lab", -876, -302, 180, up(8)) put("city", "ammo", -890, -290, 90, up(9))
	-- the street
	put("city", "ammo", -992, -323, 180) put("city", "trunk", -772, -338, 90) put("city", "register", -1000, -357, 0) put("city", "vending", -751, -316, 0)
	put("city", "machine", -930, -362, 0)
	local cf = CF(-880, up(6) + 0.1, -267)
	local f = room("city", cf, 13, 10, "RECORDS ROOM")
	f:FindFirstChildWhichIsA("BasePart").Size = V(14, 0.2, 11)
	f:FindFirstChildWhichIsA("BasePart").CFrame = cf * CF(0, -0.05, 0)
	put("city", "safe", -883, -264.2, 0, cf.Y) 
	part(f, V(0.9, 1.3, 0.4), cf * CF(3.6, 3.6, -5.1), DARK, nil, "Reader")
	part(f, V(0.6, 0.2, 0.2), cf * CF(3.6, 3.9, -5.35), rgb(226, 74, 58), M.Neon)
	for i, q in { { -893, -290, 2 }, { -868, -290, 3 }, { -893, -290, 4 } } do
		local hit = floorAt(q[1], q[2], up(q[3]))
		local d = Instance.new("Model")
		d.Name = "GuardDesk"
		L.desk(d, CF(hit.Position) * A(0, rad(i % 2 == 1 and 90 or -90), 0))
		for _, o in d:GetChildren() do if o.Name == "loot" then o.Name = "Guard" .. i elseif o.Size.X == 6 then o.Color = rgb(64, 84, 104) end end
		local sign = part(d, V(2.6, 0.9, 0.15), CF(hit.Position) * A(0, rad(i % 2 == 1 and 90 or -90), 0) * CF(0, 2.2, -1.6), rgb(48, 66, 88))
		text(sign, "GUARD")
		d.Parent = f
	end
end

-- THE OPEN WORLD: junk, scrap, crates and berry bushes between the places
local function wild()
	local function free(x, z)
		if x * x + z * z < 330 ^ 2 or math.abs(x - 442) < 175 and z > -375 and z < -20 or (x - 1250) ^ 2 + z * z < 330 ^ 2 then return false end
		for _, m in root:GetChildren() do if m:IsA("Model") and m.PrimaryPart and (m.PrimaryPart.Position * V(1, 0, 1) - V(x, 0, z)).Magnitude < 34 then return false end end
		return true
	end
	local function strew(kind, n, where)
		local made, tries = 0, 0
		while made < n and tries < n * 25 do
			tries += 1
			local x, z = where()
			if math.abs(x) < 1620 and math.abs(z) < 1620 and free(x, z) then
				local hit = floorAt(x, z)
				if hit and hit.Instance == workspace.Terrain and hit.Position.Y > 2 and hit.Position.Y < 120 and hit.Normal.Y > 0.9 and hit.Material ~= M.Water and put("wild", kind, x, z, rng:NextNumber(0, 360)) then made += 1 end
			end
			if tries % 25 == 0 then task.wait() end
		end
		table.insert(T.told, kind .. " " .. made)
	end
	local function round() -- just outside one of the ruined places
		local p = P.Points[rng:NextInteger(1, #P.Points)]
		local a, r = rng:NextNumber() * 6.28, p.r * rng:NextNumber(0.9, 1.7)
		return p.x + math.cos(a) * r, p.z + math.sin(a) * r
	end
	local function close() local a, r = rng:NextNumber() * 6.28, rng:NextNumber(340, 780) return math.cos(a) * r, math.sin(a) * r end
	local function any() return rng:NextNumber(-1550, 1550), rng:NextNumber(-1550, 1550) end
	strew("junk", 20, close) strew("scrappile", 12, close) strew("box", 15, close) strew("bush", 34, close)
	strew("junk", 26, round) strew("scrappile", 18, round) strew("box", 18, round)
	strew("bush", 38, any) strew("junk", 14, any) strew("farmbox", 8, any)
end

function T.build()
	rng, lists, counts = Random.new(77), {}, {}
	T.missed, T.told = {}, {}
	local old = workspace.Map:FindFirstChild("Scav")
	if old then old:Destroy() end
	root = Instance.new("Folder")
	root.Name = "Scav"
	root.Parent = workspace.Map
	for _, make in { fuel, hospital, city, wild } do inside = nil make() task.wait() end
	for place, l in lists do root:SetAttribute(place, table.concat(l, ",")) table.insert(T.told, place .. " " .. #l) end
	return table.concat(T.told, ", ") .. "\nmissed: " .. table.concat(T.missed, "; ")
end
return T
