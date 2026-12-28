-- Editor helper: the owner's imported houses (ServerStorage.Imports), made so that players can walk in.
-- Each import is one solid mesh made of about 170 boxes. bake() reads those boxes and rebuilds them as parts, so the
-- walls can have a real doorway and real windows. place() puts one up at any size, with rooms inside.
-- bake() only has to run again when an import changes: require(game.ServerStorage.Tools.Shells:Clone()).bake()
local SS = game:GetService("ServerStorage")
local V, CF, rgb, M, A, rad = Vector3.new, CFrame.new, Color3.fromRGB, Enum.Material, CFrame.Angles, math.rad
local S = {}
-- the colors of the imports' palette picture, in order
local PALETTE = {}
for hex in ("121116 392634 64382a af4925 e0853f f6bc50 ffe2a2 fff0cd e4be95 f4a873 b96b46 87482e 432732 8c302d cc4935 e87754 203141 375272 527891 8cb7be 205054 398782 6dc7ac 9fc75a 354032 697a40 ccc6b0 f5eacd 75635a 494452 ff172a 95b67c"):gmatch("%x+") do table.insert(PALETTE, Color3.fromHex(hex)) end
S.palette = PALETTE
S.keys = { "RedHouse", "BlueHouse", "Clinic", "FuelStop", "Highrise" }

local function part(p, size, cf, color, mat, shape, props)
	local b = Instance.new("Part")
	if shape then b.Shape = Enum.PartType[shape] end
	b.Size, b.CFrame, b.Color, b.Material, b.Anchored = size, cf, color, mat or M.SmoothPlastic, true
	b.TopSurface, b.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do b[k] = v end
	b.Parent = p
	return b
end
S.part = part
local PASS = { CanCollide = false, CastShadow = false }

-- READING THE IMPORTS --------------------------------------------------------------
local function boxes(mesh)
	local em = game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(mesh.MeshId))
	local at, up, faces = {}, {}, {}
	local function top(a) while up[a] ~= a do up[a] = up[up[a]] a = up[a] end return a end
	for _, f in em:GetFaces() do
		local ks = {}
		for i, v in em:GetFaceVertices(f) do
			local q = em:GetPosition(v)
			local k = string.format("%.2f,%.2f,%.2f", q.X, q.Y, q.Z)
			ks[i], at[k], up[k] = k, q, up[k] or k
		end
		up[top(ks[1])] = top(ks[2])
		up[top(ks[2])] = top(ks[3])
		table.insert(faces, { ks, em:GetUV(em:GetFaceUVs(f)[1]).X })
	end
	local groups = {}
	for k, q in at do
		local r = top(k)
		groups[r] = groups[r] or { points = {}, faces = {} }
		table.insert(groups[r].points, q)
	end
	for _, f in faces do
		local g = groups[top(f[1][1])]
		table.insert(g.faces, f[1])
		g.u = f[2]
	end
	em:Destroy()
	local list = {}
	for _, g in groups do
		-- the three directions of a box are the normals of its faces
		local axes = {}
		if #g.faces == 12 then
			for _, f in g.faces do
				local n = (at[f[2]] - at[f[1]]):Cross(at[f[3]] - at[f[1]])
				if n.Magnitude > 1e-6 then
					n = n.Unit
					local new = true
					for _, a in axes do if math.abs(a:Dot(n)) > 0.7 then new = false end end
					if new then table.insert(axes, n) end
				end
			end
		end
		if #axes ~= 3 then axes = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } end
		table.sort(axes, function(a, b) return math.abs(a.X) > math.abs(b.X) end)
		if math.abs(axes[2].Y) < math.abs(axes[3].Y) then axes[2], axes[3] = axes[3], axes[2] end
		local x = axes[1].X < 0 and -axes[1] or axes[1]
		local y = axes[2].Y < 0 and -axes[2] or axes[2]
		y = (y - x * y:Dot(x)).Unit
		local rot = CFrame.fromMatrix(Vector3.zero, x, y)
		local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, q in g.points do local w = rot:PointToObjectSpace(q) lo, hi = lo:Min(w), hi:Max(w) end
		table.insert(list, { size = hi - lo, cf = rot * CF((lo + hi) / 2), hue = math.floor(g.u * 32) + 1 })
	end
	return list
end

-- Turns every import into a model of plain parts: base at the ground, front toward -Z, at its own size.
-- Openings are kept as attributes of the "Body" part, for place() to cut.
function S.bake()
	local old = SS:FindFirstChild("Shells")
	if old then old:Destroy() end
	local out = Instance.new("Folder")
	out.Name = "Shells"
	local told = {}
	for _, key in S.keys do
		local mesh = SS.Imports[key]:FindFirstChildWhichIsA("MeshPart", true)
		local list = boxes(mesh)
		local turn = A(0, math.pi, 0) * CF(0, mesh.Size.Y / 2, 0)
		local m = Instance.new("Model")
		m.Name = key
		local n, tower = 0, key == "Highrise"
		for _, b in list do
			local s, c = b.size, turn * b.cf
			local name = "Bit"
			if not tower then
				if s.Y > 9.5 and s.X > 20 and s.Z > 10 then name = "Body"
				elseif b.hue == 1 and s.Y > 6 and s.X > 3 then name = "DoorHole"
				elseif s.Y > 7 and s.Y < 7.5 and s.X > 4 and s.X < 5 then name = "DoorFrame"
				elseif b.hue == 17 and s.Y > 4 and (s.X > 4 or s.Z > 2.9) then name = "Pane"
				elseif s.Y > 4.7 and s.Y < 5 and (s.X > 4.9 and s.X < 6.2 or s.Z > 3.4 and s.Z < 3.6) and math.min(s.X, s.Z) < 0.5 then name = "Frame"
				elseif math.abs(c.X) < 0.4 and s.X > 5 and s.Y < 1.2 and c.Y < 7 and c.Y > 2 and s.Z < 0.4 then name = "DoorBoard" end
			elseif b.hue == 17 and s.Y > 7 then name = "Glass"
			elseif s.Y < 1.3 and s.Z > 19 and s.Z < 21 then name = "Slab"
			elseif b.hue == 4 and s.X > 12 and s.Y < 1 then name = "Ledge" end
			local small = math.max(s.X, s.Y, s.Z) < 2.6
			local q = part(m, s, c, PALETTE[b.hue], nil, nil, { Name = name, CastShadow = not small, CanCollide = not small })
			q:SetAttribute("Hue", b.hue)
			n += 1
		end
		m.WorldPivot = CF()
		m.Parent = out
		local c = {}
		for _, q in m:GetChildren() do c[q.Name] = (c[q.Name] or 0) + 1 end
		local text = key .. " " .. n
		for k, v in c do text ..= " " .. k .. "=" .. v end
		table.insert(told, text)
	end
	out.Parent = SS
	return table.concat(told, "\n")
end

-- THINGS TO STAND IN ROOMS -------------------------------------------------------------
-- Plain flat colors, like the imports. at is the spot on the floor, front toward -Z.
local P = PALETTE
local T = {}
S.things = T
function T.bulb(p, at, range, color)
	part(p, V(0.12, 2, 0.12), at * CF(0, -1, 0), P[1], nil, nil, PASS)
	local b = part(p, V(0.7, 0.9, 0.7), at * CF(0, -2.3, 0), color or P[7], M.Neon, nil, PASS)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color or rgb(255, 214, 150), range or 30, 1.3, b
end
function T.bed(p, at, c)
	for i = -1, 1 do part(p, V(5.6, 0.5, 1.4), at * CF(0, 0.3, i * 3.4), P[11], M.WoodPlanks) end
	part(p, V(5.4, 1, 9), at * CF(0, 1, 0), P[27], M.Fabric)
	part(p, V(5.5, 0.5, 5.6), at * CF(0.1, 1.5, -1.6) * A(0, 0.04, 0), c or P[26], M.Fabric)
	part(p, V(3.4, 0.6, 1.8), at * CF(0, 1.7, 3.3) * A(0, 0.1, 0), P[8], M.Fabric)
end
function T.sofa(p, at, c)
	c = c or P[14]
	part(p, V(8.4, 1.5, 3.6), at * CF(0, 1.1, 0), c, M.Fabric)
	part(p, V(8.4, 2.6, 1), at * CF(0, 2.7, 1.5), c, M.Fabric)
	for _, x in { -4.2, 4.2 } do part(p, V(0.9, 2.4, 3.6), at * CF(x, 1.7, 0), c:Lerp(P[1], 0.25), M.Fabric) end
	part(p, V(1.6, 1.6, 0.6), at * CF(-2.6, 2.6, 0.6) * A(-0.3, 0, 0.2), P[6], M.Fabric, nil, PASS)
end
function T.table(p, at, w)
	w = w or 6
	part(p, V(w, 0.4, 3.6), at * CF(0, 2.9, 0), P[11], M.WoodPlanks)
	for _, x in { -1, 1 } do part(p, V(0.4, 2.7, 3), at * CF(x * (w / 2 - 0.5), 1.35, 0), P[30], M.Metal) end
end
function T.crate(p, at, s)
	s = s or 3
	part(p, V(s, s, s), at * CF(0, s / 2, 0), P[11], M.WoodPlanks)
	for _, y in { 0.12, 0.88 } do part(p, V(s + 0.2, s * 0.16, s + 0.2), at * CF(0, s * y, 0), P[12], M.Wood) end
end
function T.shelf(p, at, w, full)
	local dice = Random.new(math.floor(at.X * 7 + at.Z * 13))
	for _, x in { -w / 2, w / 2 } do part(p, V(0.35, 7, 2), at * CF(x, 3.5, 0), P[30], M.Metal) end
	for i = 0, 3 do
		part(p, V(w, 0.25, 2), at * CF(0, 0.5 + i * 2, 0), P[29], M.Metal)
		local x = -w / 2 + 0.8
		while x < w / 2 - 0.6 do
			if dice:NextNumber() < (full or 0.45) then
				local h, c = dice:NextNumber(0.7, 1.4), P[({ 15, 6, 22, 19, 5, 28, 24 })[dice:NextInteger(1, 7)]]
				part(p, V(0.8, h, 0.8), at * CF(x, 0.62 + i * 2 + h / 2, dice:NextNumber(-0.4, 0.4)), c, nil, nil, PASS)
			end
			x += 1.1
		end
	end
end
function T.kitchen(p, at, w)
	part(p, V(w, 3, 2.6), at * CF(0, 1.5, 0), P[27])
	part(p, V(w + 0.2, 0.3, 2.8), at * CF(0, 3.1, 0), P[29])
	for i = 1, math.floor(w / 2.4) do part(p, V(2, 2.2, 0.15), at * CF(-w / 2 + (i - 0.5) * 2.4 + 0.2, 1.4, -1.35), P[i % 3 == 0 and 11 or 20], nil, nil, PASS) end
	part(p, V(2.4, 0.3, 1.8), at * CF(w / 2 - 2.4, 3.2, 0), P[1], M.Metal, nil, PASS)
	part(p, V(1.4, 1, 1.4), at * CF(-w / 2 + 1.6, 3.7, 0.1), P[15], nil, nil, PASS)
	-- the fridge died years ago
	part(p, V(3, 6.4, 2.8), at * CF(w / 2 + 1.9, 3.2, 0), P[20])
	part(p, V(0.2, 2, 0.3), at * CF(w / 2 + 0.9, 4.4, -1.5), P[30], M.Metal, nil, PASS)
end
-- a stove made from an oil drum, with a pipe through the roof
function T.stove(p, at, h)
	part(p, V(4, 2.8, 2.8), at * CF(0, 2, 0) * A(0, 0, rad(90)), P[13], M.CorrodedMetal, "Cylinder")
	part(p, V(1.4, 1.2, 0.2), at * CF(0, 1.4, -1.4), P[5], M.Neon, nil, PASS)
	part(p, V(h - 3.8, 0.9, 0.9), at * CF(0, 4 + (h - 3.8) / 2, 0.4) * A(0, 0, rad(90)), P[30], M.Metal, "Cylinder")
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = rgb(255, 150, 70), 16, 1.2
	l.Parent = part(p, V(0.2, 0.2, 0.2), at * CF(0, 1.6, -2), P[5], nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false })
end
function T.radio(p, at)
	part(p, V(2.2, 1.4, 1), at * CF(0, 0.7, 0), P[25], nil, nil, PASS)
	part(p, V(0.8, 0.8, 0.1), at * CF(-0.5, 0.7, -0.52), P[1], nil, nil, PASS)
	part(p, V(0.5, 0.2, 0.1), at * CF(0.6, 1, -0.52), P[31], M.Neon, nil, PASS)
	part(p, V(0.1, 2.4, 0.1), at * CF(0.9, 2.4, 0.2) * A(0, 0, -0.2), P[30], M.Metal, nil, PASS)
end
-- a wall of pinned papers and string, facing -Z
function T.map(p, at)
	part(p, V(6, 4, 0.15), at, P[11], nil, nil, PASS)
	for i, q in { { -1.7, 0.7 }, { 0.6, 1 }, { 1.8, -0.8 }, { -0.6, -0.8 } } do part(p, V(1.6, 1.3, 0.1), at * CF(q[1], q[2], -0.1) * A(0, 0, (i - 2.5) * 0.08), P[i % 2 == 0 and 8 or 27], nil, nil, PASS) end
	part(p, V(3.6, 0.08, 0.08), at * CF(0, 0.1, -0.2) * A(0, 0, -0.45), P[31], nil, nil, PASS)
end
function T.cot(p, at)
	part(p, V(3.2, 0.4, 7), at * CF(0, 1.8, 0), P[27], M.Fabric)
	for _, z in { -3, 3 } do for _, x in { -1.4, 1.4 } do part(p, V(0.25, 1.8, 0.25), at * CF(x, 0.9, z), P[30], M.Metal, nil, PASS) end end
	part(p, V(2.6, 0.5, 1.5), at * CF(0, 2.2, 2.5), P[8], M.Fabric, nil, PASS)
end

-- ROOMS --------------------------------------------------------------------------------
-- cf: the middle of the floor. w, d, h: the room.
local rooms = {}
S.rooms = rooms
function rooms.home(p, cf, w, d, h, n)
	local flip = n % 2 == 0 and 1 or -1
	local function at(x, z, yaw) return cf * CF(x * flip, 0, z) * A(0, rad((yaw or 0) * flip), 0) end
	local cloth = P[({ 14, 19, 26, 22 })[n % 4 + 1]]
	-- a half wall splits the bedroom from the rest
	part(p, V(0.6, h, d * 0.42), at(-w * 0.14, d * 0.29) * CF(0, h / 2, 0), P[27])
	T.bed(p, at(-w / 2 + 4, d / 2 - 5.5), cloth)
	T.shelf(p, at(-w / 2 + 1.4, -d * 0.12, -90), 7, 0.4)
	T.kitchen(p, at(w / 2 - 8, d / 2 - 1.8), 8)
	T.stove(p, at(-w * 0.14 + 3, d / 2 - 2.4), h)
	T.sofa(p, at(w / 2 - 2.8, -d * 0.12, 90), cloth)
	part(p, V(8, 0.1, 6), at(w * 0.24, -d * 0.12) * CF(0, 0.05, 0), P[({ 13, 21, 12, 17 })[n % 4 + 1]], M.Fabric, nil, PASS)
	T.table(p, at(w * 0.24, -d * 0.12, 90), 4.6)
	T.radio(p, at(w * 0.24, -d * 0.12, 90) * CF(0, 3.1, 0))
	T.crate(p, at(-w / 2 + 2.4, -d / 2 + 2.6, 8), 2.8) T.crate(p, at(-w / 2 + 5.4, -d / 2 + 2.2, -12), 2)
	T.map(p, cf * CF(w * 0.02 * flip, 6, d / 2 - 0.3))
	T.bulb(p, cf * CF(w * 0.2 * flip, h, -d * 0.1), 34)
end
function rooms.clinic(p, cf, w, d, h)
	local function at(x, z, yaw) return cf * CF(x, 0, z) * A(0, rad(yaw or 0), 0) end
	for i = 0, 2 do T.cot(p, at(-w / 2 + 3 + i * 5.4, d / 2 - 4.6)) end
	for i = 1, 2 do part(p, V(0.1, h - 4, 7), at(-w / 2 + 0.3 + i * 5.4, d / 2 - 4.4) * CF(0, h / 2, 0), P[20], M.Fabric, nil, { CanCollide = false, Transparency = 0.15 }) end
	T.shelf(p, at(w / 2 - 6, d / 2 - 1.4), 9, 0.6) T.shelf(p, at(w / 2 - 1.4, 1, 90), 8, 0.5)
	T.table(p, at(w * 0.16, -d * 0.1), 8) T.radio(p, at(w * 0.16 + 2, -d * 0.1) * CF(0, 3.1, 0))
	part(p, V(2.6, 1.6, 1.4), at(w * 0.16 - 2, -d * 0.1) * CF(0, 3.9, 0), P[8], nil, nil, PASS)
	part(p, V(1.2, 0.35, 0.1), at(w * 0.16 - 2, -d * 0.1) * CF(0, 3.9, -0.72), P[15], nil, nil, PASS)
	part(p, V(0.35, 1.2, 0.1), at(w * 0.16 - 2, -d * 0.1) * CF(0, 3.9, -0.72), P[15], nil, nil, PASS)
	T.crate(p, at(-w / 2 + 2.4, -d / 2 + 2.4, 10), 2.6)
	for _, x in { -w / 4, w / 4 } do T.bulb(p, cf * CF(x, h, 0), 30, rgb(214, 240, 226)) end
end
function rooms.fuel(p, cf, w, d, h)
	local function at(x, z, yaw) return cf * CF(x, 0, z) * A(0, rad(yaw or 0), 0) end
	for _, x in { -w * 0.3, -w * 0.08 } do T.shelf(p, at(x, 1, 90), d * 0.5, 0.3) end
	T.kitchen(p, at(w * 0.24, d * 0.06), w * 0.26)
	for i = 0, 3 do -- coolers along the back wall, one still lit
		local c = at(-w / 2 + 3.4 + i * 4.8, d / 2 - 1.6)
		part(p, V(4.4, 8, 2.6), c * CF(0, 4, 0), P[27])
		part(p, V(3.6, 6.4, 0.2), c * CF(0, 4.2, -1.35), i == 2 and P[20] or P[17], i == 2 and M.Neon or M.Glass, nil, { CanCollide = false, Transparency = 0.3 })
	end
	T.crate(p, at(w / 2 - 2.6, -d / 2 + 2.6), 3)
	for _, x in { -w / 4, w / 4 } do T.bulb(p, cf * CF(x, h, -1), 28) end
end

-- PUTTING ONE UP --------------------------------------------------------------------------
-- A wall along local X from -w/2 to w/2, outside toward -Z, with holes: { middle, width, bottom, height }
local function wall(p, cf, w, h, holes, skin, lining, props)
	table.sort(holes, function(a, b) return a[1] < b[1] end)
	local function piece(l, r, lo, hi)
		if r - l < 0.05 or hi - lo < 0.05 then return end
		part(p, V(r - l, hi - lo, 0.6), cf * CF((l + r) / 2, (lo + hi) / 2, 0.3), skin, nil, nil, props)
		part(p, V(r - l, hi - lo, 0.2), cf * CF((l + r) / 2, (lo + hi) / 2, 0.7), lining, nil, nil, { CastShadow = false })
	end
	local x = -w / 2
	for _, o in holes do
		local l, r = o[1] - o[2] / 2, o[1] + o[2] / 2
		piece(x, l, 0, h) piece(l, r, 0, o[3]) piece(l, r, o[3] + o[4], h)
		x = r
	end
	piece(x, w / 2, 0, h)
end

-- cf: the middle of the ground, front toward -Z. s: size (1 is the import's own; 1.5 suits players).
-- o: room (home, clinic or fuel), n (which variant), wall (a color instead of the import's), lining, name
function S.place(p, key, cf, s, o)
	local m = Instance.new("Model")
	m.Name = o.name or key
	local body, holes, door
	local src = SS.Shells[key]
	body = src.Body
	local bs, bc = body.Size, body.Position
	local low = bc.Y - bs.Y / 2
	local skin = o.wall or body.Color
	local panes = {}
	for _, q in src:GetChildren() do
		if q.Name == "Pane" and q.Position.Y < bc.Y + bs.Y / 2 then table.insert(panes, q) elseif q.Name == "DoorHole" then door = q end
	end
	for _, q in src:GetChildren() do
		local c = cf * CF(q.Position * s) * q.CFrame.Rotation
		if q.Name == "Body" or q.Name == "DoorHole" or q.Name == "DoorBoard" then continue end
		if q.Name == "Pane" then
			local g = part(m, q.Size * s, c, rgb(150, 184, 190), M.Glass, nil, { Name = "Glass", Transparency = 0.6, CastShadow = false })
			g.CanQuery = false
			continue
		end
		if q.Name == "Frame" or q.Name == "DoorFrame" then
			-- solid behind the glass, so only its rim is kept
			local z = q.Size
			local wide = math.max(z.X, z.Z)
			local f = c * (z.X < z.Z and A(0, rad(90), 0) or CF())
			local t = 0.26
			local deep = 0.9
			for _, e in { -1, 1 } do part(m, V(t, z.Y, deep) * s, f * CF(e * (wide - t) / 2 * s, 0, 0), q.Color, nil, nil, { CanCollide = false }) end
			part(m, V(wide, t, deep) * s, f * CF(0, (z.Y - t) / 2 * s, 0), q.Color, nil, nil, { CanCollide = false })
			if q.Name == "Frame" then part(m, V(wide, t, deep) * s, f * CF(0, -(z.Y - t) / 2 * s, 0), q.Color, nil, nil, { CanCollide = false }) end
			continue
		end
		local size, roof = q.Size, bc.Y + bs.Y / 2
		local lo, hi = q.Position.Y - size.Y / 2, q.Position.Y + size.Y / 2
		if math.abs(q.Position.X - bc.X) < bs.X / 2 - 0.6 and math.abs(q.Position.Z - bc.Z) < bs.Z / 2 - 0.6 and lo < roof and hi > low + 1.5 then
			if hi <= roof + 0.3 then continue end
			if q.CFrame.UpVector.Y > 0.99 then size, c = V(size.X, hi - roof, size.Z), c * CF(0, (roof - lo) / 2 * s, 0) end
		end
		local d = q:Clone()
		d.Size, d.CFrame = size * s, c
		if o.wall and q.Color == body.Color then d.Color = o.wall end
		-- loose bricks and weeds only get in the way
		if q.Position.Y < low + 1.2 and q.Size.Y < 2.5 and math.max(q.Size.X, q.Size.Z) < 3 then d.CanCollide = false end
		d.Parent = m
	end
	-- the four walls
	local w, d, h = bs.X * s, bs.Z * s, bs.Y * s
	local floor = cf * CF(bc.X * s, low * s, bc.Z * s)
	local lining = o.lining or P[28]:Lerp(P[29], 0.25)
	local function cut(front, sideways)
		local list = {}
		for _, q in panes do
			local r = q.Position - V(bc.X, low, bc.Z)
			local big = q.Size.X > q.Size.Z
			if front and big and r.Z < 0 then table.insert(list, { r.X * s, q.Size.X * s, (r.Y - q.Size.Y / 2) * s, q.Size.Y * s })
			elseif sideways and not big and math.sign(r.X) == sideways then table.insert(list, { r.Z * sideways * s, q.Size.Z * s, (r.Y - q.Size.Y / 2) * s, q.Size.Y * s }) end
		end
		if front and door then table.insert(list, { (door.Position.X - bc.X) * s, door.Size.X * s, 0, (door.Position.Y + door.Size.Y / 2 - low) * s }) end
		return list
	end
	wall(m, floor * CF(0, 0, -d / 2), w, h, cut(true), skin, lining)
	wall(m, floor * CF(0, 0, d / 2) * A(0, math.pi, 0), w, h, {}, skin, lining)
	for _, e in { -1, 1 } do wall(m, floor * CF(e * w / 2, 0, 0) * A(0, -e * math.pi / 2, 0), d, h, cut(false, e), skin, lining) end
	part(m, V(w, 0.5, d), floor * CF(0, 0, 0), o.floor or P[12], M.WoodPlanks)
	part(m, V(w - 0.4, 0.4, d - 0.4), floor * CF(0, h - 0.2, 0), P[27]:Lerp(P[29], 0.2))
	if rooms[o.room or "home"] then rooms[o.room or "home"](m, floor * CF(0, 0.25, 0), w - 1.6, d - 1.6, h - 0.65, o.n or 1) end
	-- the door hangs open, off its boards
	if door then
		local dw, dh = door.Size.X * s, door.Size.Y * s
		local hinge = floor * CF((door.Position.X - bc.X) * s - dw / 2 + 0.2, dh / 2 + 0.2, -d / 2 + 0.8) * A(0, rad(-98), 0)
		part(m, V(dw - 0.5, dh - 0.5, 0.35), hinge * CF((dw - 0.5) / 2, 0, 0), o.door or P[14], nil, nil, { CanCollide = false })
		part(m, V(0.4, 0.4, 0.8), hinge * CF(dw - 1.2, -0.2, 0), P[6], M.Metal, nil, PASS)
	end
	m.WorldPivot = cf
	m.Parent = p
	return m, floor * CF(0, 0.25, 0), w - 1.6, d - 1.6
end

-- The apartment block, with every floor open and stairs up to the roof. Returns the model and the top terrace.
function S.tower(p, cf, s, o)
	local m = Instance.new("Model")
	m.Name, m.ModelStreamingMode = "Highrise", Enum.ModelStreamingMode.Persistent
	cf *= CF(0, -0.9 * s, 0) -- the model's own base hangs a little above its origin
	local src = SS.Shells.Highrise
	local dice = Random.new(41)
	local slabs, glass = {}, {}
	for _, q in src:GetChildren() do
		if q.Name == "Slab" then table.insert(slabs, q) elseif q.Name == "Glass" then table.insert(glass, q) end
	end
	table.sort(slabs, function(a, b) return a.Position.Y < b.Position.Y end)
	table.sort(glass, function(a, b) return a.Position.Y < b.Position.Y end)
	local function put(size, pos, color, mat, props) return part(m, size * s, cf * CF(pos * s), color, mat, nil, props) end
	-- the side that stays whole is +X here (the model was turned round), so the stairs climb there
	local edge = slabs[1].Position.X + slabs[1].Size.X / 2
	local x0, x1, z0, z1 = edge - 5.6, edge - 1.4, -5.4, 6.6 -- the stair well
	for _, q in src:GetChildren() do
		if q.Name == "Slab" or q.Name == "Glass" then continue end
		if q.Name == "Ledge" and q.Position.Y < 5 then -- opened for the way in
			for _, e in { -1, 1 } do put(V(q.Size.X / 2 - 3, q.Size.Y, q.Size.Z), q.Position + V(e * (q.Size.X / 4 + 1.5), 0, 0), q.Color) end
			continue
		end
		if q.Size.Z == 2.2 or (q.Position.Z < -11 and q.Position.Z > -13 and q.Position.Y < 3) then -- the rubble bank, cleared where the doorway is
			if math.abs(q.Position.X) - q.Size.X / 2 < 2.6 then continue end
		end
		local d = q:Clone()
		d.Size, d.CFrame = q.Size * s, cf * CF(q.Position * s) * q.CFrame.Rotation
		if q.Position.Y < 2 and q.Size.Y < 2.5 and math.max(q.Size.X, q.Size.Z) < 3 then d.CanCollide = false end
		d.Parent = m
	end
	local top
	for i, q in slabs do
		local c, z = q.Position, q.Size
		local l, r = c.X - z.X / 2, c.X + z.X / 2
		if i == 1 then put(z, c, q.Color, M.Concrete)
		else
			put(V(x0 - l, z.Y, z.Z), V((l + x0) / 2, c.Y, c.Z), q.Color, M.Concrete)
			put(V(r - x1, z.Y, z.Z), V((r + x1) / 2, c.Y, c.Z), q.Color, M.Concrete)
			put(V(x1 - x0, z.Y, z1 * -1 + 10), V((x0 + x1) / 2, c.Y, (z1 + 10) / 2), q.Color, M.Concrete)
			put(V(x1 - x0, z.Y, z0 + 10), V((x0 + x1) / 2, c.Y, (z0 - 10) / 2), q.Color, M.Concrete)
			-- rails round the hole
			local y = c.Y + z.Y / 2
			put(V(0.2, 2, z1 - z0), V(x0 - 0.1, y + 1, (z0 + z1) / 2), P[15])
			if not slabs[i + 1] then put(V(x1 - x0, 2, 0.2), V((x0 + x1) / 2, y + 1, z1 + 0.1), P[15]) end -- open where the next flight starts
		end
		local up = slabs[i + 1]
		if up then
			-- steps from the back (+Z) to the front, one storey each
			local y0, y1 = c.Y + z.Y / 2, up.Position.Y + up.Size.Y / 2
			local n = 14
			for k = 1, n do
				local at = z1 - (k - 0.5) * (z1 - z0) / n
				put(V(x1 - x0 - 0.2, (y1 - y0) / n, (z1 - z0) / n + 0.1), V((x0 + x1) / 2, y0 + (k - 0.5) * (y1 - y0) / n, at), P[k % 2 == 0 and 29 or 30], M.Concrete)
			end
			-- a smooth slope under the feet, unseen
			local a, b = cf * (V((x0 + x1) / 2, y0, z1 + 0.4) * s), cf * (V((x0 + x1) / 2, y1, z0) * s)
			part(m, V((x1 - x0 - 0.2) * s, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), P[1], nil, nil, { Transparency = 1, CastShadow = false, Name = "Slope" })
			-- glass walls, with panes missing here and there
			local g
			for _, e in glass do if e.Position.Y > c.Y and e.Position.Y < up.Position.Y then g = e end end
			if g then
				local gz, gc = g.Size, g.Position
				local function pane(size, pos)
					if dice:NextNumber() < 0.2 then return end
					local boards = dice:NextNumber() < 0.16
					put(size, pos, boards and P[11] or P[17], boards and M.WoodPlanks or M.Glass, { Transparency = boards and 0 or 0.35, CastShadow = false })
				end
				local cols = math.floor(gz.X / 4)
				for k = 0, cols - 1 do
					local x = gc.X - gz.X / 2 + (k + 0.5) * gz.X / cols
					local wide = V(gz.X / cols, gz.Y, 0.2)
					if not (i == 1 and math.abs(x) < 3.2) then pane(wide, V(x, gc.Y, gc.Z - gz.Z / 2)) end
					put(wide, V(x, gc.Y, gc.Z + gz.Z / 2), P[28]:Lerp(P[29], 0.35))
				end
				for _, e in { -1, 1 } do for k = 0, 3 do pane(V(0.2, gz.Y, gz.Z / 4), V(gc.X + e * gz.X / 2, gc.Y, gc.Z - gz.Z / 2 + (k + 0.5) * gz.Z / 4)) end end
				-- what people left behind
				local fl = cf * CF(V(gc.X, y0, gc.Z) * s)
				local L = (gc.X - gz.X / 2) * s -- the open side
				local function at(x, zz, yaw) return cf * CF(L + x, y0 * s, gc.Z * s + zz) * A(0, rad(yaw or 0), 0) end
				if i == 1 then
					T.kitchen(m, at(12, 5), 12) T.sofa(m, at(5, -4, 90), P[14]) T.shelf(m, at(3, 8), 6, 0.3) T.crate(m, at(8, -8, 20), 3)
				elseif i % 2 == 0 then
					T.bed(m, at(5, 6), P[19]) T.sofa(m, at(4, -5, 90), P[26]) T.table(m, at(11, -4, 90), 5)
					if gz.X > 15 then T.shelf(m, at(16, 10), 8, 0.4) end
				else
					T.table(m, at(6, -4, 10), 7) T.radio(m, at(6, -4, 10) * CF(0, 3.1, 0)) T.crate(m, at(5, 8, 12), 3) T.crate(m, at(8.5, 9, -8), 2.4) T.cot(m, at(12, 5, 80))
				end
				T.bulb(m, cf * CF(V(gc.X - 2, up.Position.Y - up.Size.Y / 2, gc.Z) * s), 34)
			end
		else top = cf * CF(V(l + 4, c.Y + z.Y / 2, 0) * s) end
	end
	m.WorldPivot = cf
	m.Parent = p
	return m, top
end

return S
