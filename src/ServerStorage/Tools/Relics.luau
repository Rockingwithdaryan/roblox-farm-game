-- Editor helper: the ruined buildings, vehicle wrecks and army models made in Blender (CT_, VW_, MV_, MO_ in Assets), 2026-12-31.
-- Run it again after Sites, Outskirts, Ruins or BuildMap: require(game.ServerStorage.Tools.Relics:Clone()).build()
-- It replaces only Map.Relics, takes away the older towers and wrecks these stand in for, and clears trees under them.
-- The world has no electricity: nothing here may glow. Never runs in the game.
local RS = game:GetService("ReplicatedStorage")
local W = require(game.ServerStorage.Tools.Woods:Clone())
local V, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local L = {}

-- What blocks players, zombies and bullets: plain unseen boxes { x0, x1, y0, y1, z0, z1, turn }, because the models themselves are only the look.
L.Boxes = {
	CT_BLOCK_1 = { { -24, 24.5, -2, 55, -18.5, 18 } },
	CT_BLOCK_2 = { { -21.5, 22, -2, 52, -18.5, 17.5 } },
	CT_TOWER_1 = { { -23.4, 23.4, -2, 88, -21.3, 21.3 }, { -16, 17, 88, 147, -15.5, 15.5 } },
	CT_TOWER_2 = { { -19, 18.6, -2, 169, -16.6, 16.5 } },
	CT_TOWER_3 = { { -37.5, 35, -2, 57, -17.2, 17 }, { -28, 20, 57, 113, -15, 15 } },
	CT_TOWER_4 = { { -40.7, -7, -2, 143, -15.7, 15.7 }, { 12, 38.7, -2, 120, -15.7, 15.7 } },
	CT_TOWER_5 = { { -25.6, 22, -2, 156, -16.6, 16.6 } },
	VW_CARPILE = { { -4.4, 4.2, -1, 11, -7.1, 7.4 } },
	VW_FIRETRUCK = { { -4.4, 4.2, -1, 11, -13.4, 13.2 } },
	VW_HELICOPTER = { { -3.6, 3, -1, 7, -9, 14 } },
	VW_PICKUP = { { -3.9, 3.9, -1, 7, -12, 9 } },
	VW_SCHOOLBUS = { { -4.6, 4.6, -1, 12, -16.6, 17 } },
	VW_SEMI = { { 3.6, 11.6, -1, 10, -17.4, -2 }, { -12.6, 13.2, -1, 12.6, 1.8, 10, 23 } },
	VW_TANK = { { -5.2, 5.2, -1, 7.4, -9.5, 8.6 } },
	VW_TRACTOR = { { -4, 4, -1, 6.4, -6.2, 6.2 } },
	MO_BARRIER = { { -4.5, 4.5, -1, 4, -1.4, 1.4 } },
	MO_BUNKER = { { -8.2, 7, -1, 10.4, -7.6, 8.6 } },
	MO_CHECKPOINT = { { -10, -1.2, -1, 10, -3.2, 3.2 } },
	MO_CRATES = { { -3.4, 4, -1, 4.2, -3.4, 3.2 } },
	MO_GUNNEST = { { -5.3, 5.2, -1, 3.4, -5.4, 5.6 } },
	MO_HOWITZER = { { -3.6, 3.6, -1, 6, -4, 4 } },
	MO_RADAR = { { -4, 3.6, -1, 9, -5, 5.5 } },
	MO_SANDBAGS = { { -5.9, 5.4, -1, 4.2, -1.7, 1.6 } },
	MO_TANKTRAP = { { -2.4, 2.6, -1, 4.4, -2.5, 2.3 } },
	MO_TENT = { { -8.6, -6.8, -1, 6, -12, 11 }, { 6.6, 8.4, -1, 6, -12, 11 }, { -7, 7, -1, 8, 10.4, 11.6 } },
	MO_WATCHTOWER = { { -5.8, 5.8, -1, 24, -5.8, 5.8 } },
	MO_WIRE = { { -6.8, 6.8, -1, 4.2, -0.8, 0.8 } },
	MV_APC = { { -4.3, 4.6, -1, 8.6, -12.6, 11 } },
	MV_CHINOOK = { { -4.6, 4.4, -1, 12, -17.5, 16 } },
	MV_HUMVEE = { { -4, 4, -1, 8.2, -9, 8.4 } },
	MV_JET = { { -3.4, 8.4, -1, 8, -9, 16 }, { -13, 16, -1, 3.4, -4, 8 } },
	MV_MISSILE = { { -4.4, 4, -1, 11, -14.6, 14 } },
	MV_TANKWRECK = { { -1.5, 11, -1, 6.4, -9.5, 10.4 }, { -9, -2, -1, 4, -4, 8 } },
	MV_TROOPTRUCK = { { -4, 4.2, -1, 11.4, -13, 15 } },
}

function L.put(parent, key: string, cf: CFrame, s: number?, wreck: string?)
	local m = RS.Assets[key]:Clone()
	s = s or 1
	m:ScaleTo(s)
	m:PivotTo(cf)
	local tower = key:sub(1, 3) == "CT_"
	for i, b in L.Boxes[key] do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency, p.CastShadow, p.CanTouch = "Block", true, 1, false, false
		p.Material, p.Color = tower and Enum.Material.Concrete or Enum.Material.Metal, Color3.fromRGB(70, 66, 60)
		p.Size = V(b[2] - b[1], b[4] - b[3], b[6] - b[5]) * s
		p.CFrame = cf * CF(V(b[1] + b[2], b[3] + b[4], b[5] + b[6]) / 2 * s) * A(0, rad(b[7] or 0), 0)
		p.Parent = m
		if i == 1 then m.PrimaryPart = p p.PivotOffset = p.CFrame:ToObjectSpace(cf) end
	end
	for _, d in m:GetDescendants() do
		if d.Name:find("plants") or d.Name:find("lamps") or d.Name == "glass" then d.CastShadow = false end
	end
	if tower then m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end
	if wreck then m:SetAttribute("Wreck", wreck) end
	m.Parent = parent
	return m
end
local function seat(x, z, yaw, lift: number?)
	local y, _, n = W.ground(x, z)
	local up = V(0, 1, 0):Lerp(n, 0.85).Unit
	return CFrame.fromMatrix(V(x, y + (lift or 0), z), up:Cross(V(0, 0, 1)).Unit, up) * A(0, rad(yaw), 0)
end
local function nature(d) -- the tree, rock or bush a part belongs to
	local m = d:FindFirstAncestorOfClass("Model")
	return m and (m.Name:sub(1, 3) == "NA_" or m.Name:sub(1, 2) == "N_") and m or nil
end
local function half(key) -- how far it reaches from its middle, trees keep that much away
	local _, s = RS.Assets[key]:GetBoundingBox()
	return V(s.X / 2, s.Y, s.Z / 2)
end
-- Trees, bushes and rocks make way
local function clear(key, cf)
	local h = half(key)
	for _, p in workspace:GetPartBoundsInBox(cf * CF(0, 6, 0), V(h.X * 2, 26, h.Z * 2)) do local m = nature(p) if m then m:Destroy() end end
end
-- The nearest good place to the one asked for: dry, nearly flat, off the roads and touching nothing that was built
function L.find(key, x, z, yaw, keep: number?)
	local h = half(key)
	for ring = 0, 14 do
		for i = 0, ring == 0 and 0 or 11 do
			local px, pz = x + math.cos(i * 0.5236) * ring * 5, z + math.sin(i * 0.5236) * ring * 5
			local cf = seat(px, pz, yaw)
			local ok = math.max(math.abs(px), math.abs(pz)) > 418 and cf.UpVector.Y > 0.965 and math.min(math.abs(px), math.abs(pz)) >= (keep or 0)
			if ok then
				for _, o in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 }, { 0, 0 } } do
					local q = cf * V(h.X * o[1], 0, h.Z * o[2])
					local y, mat = W.ground(q.X, q.Z)
					if y < 2.2 or math.abs(y - q.Y) > 2.6 or mat == Enum.Material.Water or mat == Enum.Material.Ground then ok = false break end
				end
			end
			if ok then
				for _, p in workspace:GetPartBoundsInBox(cf * CF(0, 8, 0), V(h.X * 2 + 5, 22, h.Z * 2 + 5)) do
					if p ~= workspace.Terrain and not nature(p) then ok = false break end
				end
			end
			if ok then return cf end
		end
	end
	return nil
end
local missed
function L.place(parent, key, x, z, yaw, keep: number?)
	local cf = L.find(key, x, z, yaw, keep)
	if not cf then table.insert(missed, key .. " " .. x .. "," .. z) return end
	clear(key, cf)
	return L.put(parent, key, cf)
end

-- ASHFALL CITY AND THE SKYLINE
function L.towers(f)
	local sites = workspace.Map.Sites
	for _, n in { "city", "skyline" } do
		for _, m in sites[n]:GetChildren() do
			if m.Name == "Tower" and m:GetPivot().UpVector.Y > 0.5 then m:Destroy() end -- the one that lies in the street stays
		end
	end
	local y = W.ground(-930, -335)
	for _, q in { { "CT_BLOCK_1", -1146, -400, 180 }, { "CT_TOWER_2", -1092, -400, 180 }, { "CT_TOWER_1", -1015, -400, 180 }, { "CT_BLOCK_2", -964, -400, 180 }, { "CT_TOWER_5", -890, -400, 180 }, { "CT_TOWER_3", -738, -400, 180 }, { "CT_TOWER_2", -677, -400, 180 },
		{ "CT_TOWER_5", -1146, -273, 0 }, { "CT_TOWER_1", -1090, -273, 0 }, { "CT_TOWER_3", -992, -275, 0 }, { "CT_TOWER_2", -828, -275, 0 }, { "CT_TOWER_4", -738, -275, 0 }, { "CT_BLOCK_2", -677, -275, 0 } } do
		L.put(f, q[1], CF(q[2], y + 0.4, q[3]) * A(0, rad(q[4]), 0))
	end
	for _, q in { { "CT_TOWER_1", 900, -1086, 200 }, { "CT_TOWER_4", 972, -1152, 160 }, { "CT_BLOCK_2", 880, -1190, 90 }, { "CT_TOWER_5", 690, 500, 60 }, { "CT_TOWER_3", -748, 1035, 215 }, { "CT_BLOCK_1", -793, 973, 250 }, { "CT_TOWER_1", -562, -352, 240 } } do
		local cf = CF(q[2], 0, q[3]) * A(0, rad(q[4]), 0)
		local h, lo = half(q[1]), math.huge
		for _, o in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 }, { 0, 0 } } do local p = cf * V(h.X * 0.8 * o[1], 0, h.Z * 0.8 * o[2]) lo = math.min(lo, (W.ground(p.X, p.Z))) end
		cf += V(0, lo + 1, 0)
		clear(q[1], cf)
		L.put(f, q[1], cf)
	end
end
-- WRECKS along the main roads, in the city and at the ruined places. They stand beside the road, never on it: zombies and players need the way
function L.wrecks(f)
	for _, q in { { "VW_SCHOOLBUS", -455, 40, 75, 30 }, { "VW_CARPILE", -610, -40, 20, 30 }, { "VW_FIRETRUCK", 42, -470, 160, 30 }, { "VW_TANK", -42, -640, 205, 30 }, { "VW_SEMI", -46, 470, 15, 34 }, { "VW_PICKUP", 40, 610, 200, 30 }, { "VW_TRACTOR", 470, 42, 110, 28 }, { "VW_HELICOPTER", 600, 62, 300, 34 },
		{ "VW_CARPILE", 48, -860, 130, 30 }, { "VW_PICKUP", -790, 38, 280, 28 }, { "VW_SEMI", -900, -110, 170 }, { "VW_FIRETRUCK", -960, -150, 20 }, { "VW_SCHOOLBUS", -250, -1010, 100 }, { "VW_TANK", -40, 860, 40, 30 }, { "VW_TRACTOR", 480, 860, 60 }, { "VW_SCHOOLBUS", -700, 800, 30 }, { "VW_CARPILE", 720, 380, 45 }, { "VW_FIRETRUCK", 1440, -390, 200 }, { "VW_PICKUP", -1300, 260, 140 } } do
		L.place(f, q[1], q[2], q[3], q[4], q[5])
	end
end
-- THE ARMY: Camp Halden, Checkpoint Nine, a roadblock west of the farm and a crashed jet
local function swap(sites, name, wreck) -- takes away an older wreck and says where it stood
	for _, m in sites:GetChildren() do
		if m:IsA("Model") and m.Name == name and (not wreck or m:GetAttribute("Wreck") == wreck) then
			local at = m:GetPivot()
			m:Destroy()
			return at
		end
	end
end
function L.army(f)
	local sites = workspace.Map.Sites
	-- the plain barriers there become the army's
	for _, n in { "camp", "convoy" } do
		for _, m in sites[n]:GetChildren() do
			if m.Name == "PR_Barrier" then L.put(f, "MO_BARRIER", m:GetPivot(), 1.34) m:Destroy() end
		end
	end
	-- Camp Halden: tents, supplies, a jeep to strip and the big helicopter
	local x, z = 1470, -1290
	local function on(dx, dz, yaw) return CF(x + dx, (W.ground(x + dx, z + dz)), z + dz) * A(0, rad(yaw or 0), 0) end
	for _, p in sites.camp:GetChildren() do
		if p:IsA("BasePart") and (p.Position - V(x, p.Position.Y, z)).Magnitude < 70 then
			local olive = p.Material == Enum.Material.Fabric and p.Size.Z > 20
			local bed = p.Material == Enum.Material.Fabric and math.abs(p.Size.X - 3.4) < 0.01 or p.Material == Enum.Material.Metal and p.Size == V(3.2, 1.4, 0.4)
			local pole = p.Size == V(0.5, 11, 0.5)
			local box = p.Material == Enum.Material.WoodPlanks and p.Size.X <= 4 and p.Size.X == p.Size.Z
			if olive or bed or pole or box then p:Destroy() end
		end
	end
	for _, q in { { -36, -28, 180 }, { -36, 2, 180 }, { -36, 32, 180 }, { 8, -40, 90 } } do local cf = on(q[1], q[2], q[3]) clear("MO_TENT", cf) L.put(f, "MO_TENT", cf) end
	for _, q in { { 42, 34, 10 }, { -12, -22, 60 }, { 30, -8, 200 } } do L.put(f, "MO_CRATES", on(q[1], q[2], q[3])) end
	for _, q in { { "VW_HELICOPTER", "Helicopter", "Downed Helicopter" }, { "MV_HUMVEE", "Car", "Army Jeep" } } do
		if swap(sites.camp, q[2], q[3]) then L.put(f, q[1], q[1] == "MV_HUMVEE" and on(-10, 40, 70) or on(16, 14, 24), 1, q[3]) end
	end
	-- Checkpoint Nine: the dead tank and the trucks
	x, z = 900, 550
	if swap(sites.convoy, "Tank") then L.put(f, "MV_TANKWRECK", on(2, -14, 12), 1, "Silent Tank") end
	for _, q in { { -6, 24, 4 }, { 5, 54, -9 }, { -34, 34, 70 } } do if swap(sites.convoy, "ArmyTruck") then L.put(f, "MV_TROOPTRUCK", on(q[1], q[2], q[3]), 1, "Army Truck") end end
	-- around both, and out in the open
	for _, q in { { "MV_MISSILE", 1380, -1200, 140 }, { "MO_WATCHTOWER", 1395, -1235, 180 }, { "MO_RADAR", 1420, -1195, 220 }, { "MV_CHINOOK", 1330, -1290, 60 }, { "MO_HOWITZER", 1560, -1190, 190 }, { "MO_BUNKER", 1350, -1150, 200 }, { "MO_GUNNEST", 1450, -1195, 180 }, { "MO_GUNNEST", 1505, -1195, 180 },
		{ "MV_APC", 860, 460, 20 }, { "MO_BUNKER", 960, 440, 0 }, { "MO_WIRE", 850, 490, 0 }, { "MO_WIRE", 955, 490, 0 }, { "MO_HOWITZER", 990, 480, 340 }, { "MO_SANDBAGS", 930, 460, 0 }, { "MO_TANKTRAP", 870, 440, 0 }, { "MO_TANKTRAP", 925, 435, 40 },
		{ "MO_CHECKPOINT", -500, -34, 90, 26 }, { "MO_TANKTRAP", -505, 32, 20, 24 }, { "MO_WIRE", -520, 42, 80, 28 }, { "MO_SANDBAGS", -480, -40, 95, 28 }, { "MV_HUMVEE", -545, -44, 70, 30 }, { "MO_CRATES", -530, -44, 30, 28 },
		{ "MV_JET", 60, -540, 200, 44 }, { "MO_GUNNEST", 34, 520, 180, 26 }, { "MV_APC", 40, 700, 170, 30 }, { "MO_WATCHTOWER", -48, 560, 0, 34 }, { "MV_HUMVEE", 600, -44, 290, 28 }, { "MV_TROOPTRUCK", -44, -760, 190, 30 }, { "MV_TANKWRECK", -300, 480, 60 }, { "MO_RADAR", -500, 620, 40 }, { "MV_CHINOOK", -520, -640, 120 }, { "MO_TENT", -560, -600, 200 } } do
		L.place(f, q[1], q[2], q[3], q[4], q[5])
	end
end
function L.build(only)
	missed = {}
	local map = workspace.Map
	local out = map:FindFirstChild("Relics")
	if not only and out then out:Destroy() out = nil end
	if not out then out = Instance.new("Folder") out.Name = "Relics" out.Parent = map end
	for _, n in only and { only } or { "towers", "wrecks", "army" } do
		if out:FindFirstChild(n) then out[n]:Destroy() end
		local f = Instance.new("Folder")
		f.Name, f.Parent = n, out
		L[n](f)
		task.wait()
	end
	return #out:GetDescendants() .. " made, no room for: " .. table.concat(missed, "; ")
end
return L
