-- Editor helper: builds walk-in buildings and furniture out of parts.
-- Everything is in local space: -Z is the front, the floor is 1 stud above the ground.
local RS = game:GetService("ReplicatedStorage")
local A = RS.Assets
local V, rgb, M, CF, rad = Vector3.new, Color3.fromRGB, Enum.Material, CFrame.new, math.rad
local B = {}

B.roofs = { red = rgb(168, 62, 50), green = rgb(76, 122, 78), slate = rgb(78, 84, 100), purple = rgb(112, 74, 136), brown = rgb(134, 86, 52), blue = rgb(66, 104, 146) }
local WOOD, DARK, STONE = rgb(150, 102, 62), rgb(92, 60, 40), rgb(146, 142, 140)
local walls = {
	plaster = { rgb(236, 222, 194), M.Plaster }, stone = { rgb(158, 152, 148), M.Cobblestone }, dark = { rgb(96, 96, 106), M.Slate }, red = { rgb(162, 66, 52), M.WoodPlanks },
	-- the ruined town: o.modern walls, with steel windows, no timber and no shutters
	brick = { rgb(138, 84, 64), M.Brick }, concrete = { rgb(150, 146, 136), M.Concrete }, metal = { rgb(122, 116, 104), M.CorrodedMetal }, render = { rgb(188, 184, 166), M.Plaster }, siding = { rgb(186, 180, 162), M.WoodPlanks },
}
local chance = Random.new(31)

function B.part(p, name, size, cf, color, mat, shape, props)
	local b = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	b.Name, b.Size, b.CFrame, b.Color, b.Material, b.Anchored = name, size, cf, color or STONE, mat or M.SmoothPlastic, true
	b.TopSurface, b.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape and shape ~= "Wedge" then b.Shape = Enum.PartType[shape] end
	for k, v in props or {} do b[k] = v end
	b.Parent = p
	return b
end
local part = B.part

function B.light(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color or rgb(255, 206, 140), range or 40, brightness or 1.1, parent
	return l
end

-- Adds a detailed piece from Assets (H_ models). cf is its mounting point with the front toward -Z; s stretches it.
function B.piece(p, key, cf, s, skip)
	local src, made = A[key], {}
	local origin = src:GetPivot()
	for _, d in src:GetChildren() do
		if d.Name ~= skip then
			local q = d:Clone()
			local rel = origin:ToObjectSpace(d.CFrame)
			q.Size, q.CFrame, q.Anchored, q.CanCollide = d.Size * s, cf * CF(rel.Position * s) * rel.Rotation, true, false
			q.Name = key .. "_" .. d.Name
			q.Parent = p
			made[d.Name] = q
		end
	end
	return made
end
function B.lantern(p, cf, size, range)
	local l = B.piece(p, "H_LANTERN", cf, V(1, 1, 1) * size)
	l.glow.Material, l.glow.TextureID, l.glow.Color, l.glow.CastShadow = M.Neon, "", rgb(255, 206, 130), false
	B.light(l.glow, nil, range or 26, 1.2)
end

function B.sign(p, text, cf, w, h, color)
	local board = part(p, "Sign", V(w, h, 0.5), cf, color or rgb(120, 80, 48), M.Wood)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0.4, 400
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Text, t.Font, t.TextScaled, t.TextColor3 = UDim2.fromScale(1, 1), 1, text, Enum.Font.FredokaOne, true, rgb(255, 236, 196)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom, pad.Parent = UDim.new(0.06, 0), UDim.new(0.06, 0), UDim.new(0.12, 0), UDim.new(0.12, 0), t
		t.Parent = g
		g.Parent = board
	end
	return board
end

-- A straight wall from (x0,z0) to (x1,z1). ops: { {center, width, bottom, height, "door"|"window"|"arch"} }
function B.wall(p, cf, x0, z0, x1, z1, y, h, out, ops, o)
	local a, b = V(x0, 0, z0), V(x1, 0, z1)
	local len, u = (b - a).Magnitude, (b - a).Unit
	local base = cf * CFrame.fromMatrix(V(x0, y, z0), u, V(0, 1, 0))
	local s = u:Cross(V(0, 1, 0)):Dot(out) > 0 and 1 or -1
	local style = walls[o.wall or "plaster"]
	if o.skin then style = { o.skin, style[2] } end
	local function piece(l, r, lo, hi)
		if r - l < 0.05 or hi - lo < 0.05 then return end
		part(p, "Wall", V(r - l, hi - lo, 1), base * CF((l + r) / 2, (lo + hi) / 2, s * 0.5), style[1], style[2])
		part(p, "Wallpaper", V(r - l, hi - lo, 0.4), base * CF((l + r) / 2, (lo + hi) / 2, -s * 0.2), o.paper or rgb(238, 224, 196), o.paperMat or M.SmoothPlastic)
	end
	table.sort(ops, function(m, n) return m[1] < n[1] end)
	local at = 0
	for _, w in ops do
		local l, r = w[1] - w[2] / 2, w[1] + w[2] / 2
		piece(at, l, 0, h)
		piece(l, r, 0, w[3])
		piece(l, r, w[3] + w[4], h)
		at = r
		local c = base * CF(w[1], w[3] + w[4] / 2, s * 0.2)
		local trim = o.trim or DARK
		if o.modern then
			local metal = o.trimMat or M.Metal
			for _, e in { -1, 1 } do part(p, "Frame", V(0.5, w[4] + 0.5, 1.7), c * CF(e * w[2] / 2, 0, 0), trim, metal) end
			part(p, "Frame", V(w[2] + 1, 0.5, 1.7), c * CF(0, w[4] / 2, 0), trim, metal)
			if w[5] == "window" then
				part(p, "Frame", V(w[2] + 1.4, 0.5, 2.2), c * CF(0, -w[4] / 2, s * 0.3), trim, metal)
				part(p, "Glass", V(w[2], w[4], 0.2), c, rgb(134, 164, 168), M.Glass, nil, { Transparency = 0.45, CastShadow = false })
				part(p, "Bar", V(0.25, w[4], 0.4), c, trim, metal, nil, { CanCollide = false, CastShadow = false })
				part(p, "Bar", V(w[2], 0.25, 0.4), c * CF(0, w[4] * 0.16, 0), trim, metal, nil, { CanCollide = false, CastShadow = false })
				local luck = chance:NextNumber()
				if luck < 0.4 then
					for k = 1, luck < 0.14 and 4 or 2 do part(p, "Plank", V(w[2] + chance:NextNumber(1, 2.4), 1.3, 0.35), c * CF(chance:NextNumber(-0.4, 0.4), (k - (luck < 0.14 and 2.5 or 1.5)) * 1.9, s * 1.05) * CFrame.Angles(0, 0, rad(chance:NextNumber(-11, 11))), rgb(118, 88, 62):Lerp(rgb(84, 66, 52), chance:NextNumber()), M.WoodPlanks, nil, { CanCollide = false }) end
				end
			elseif w[5] == "door" and w[2] <= 12 then
				-- a plain steel door, left open into the room
				local hinge = c * CF(-w[2] / 2 + 0.3, 0, -s * 0.9) * CFrame.Angles(0, s * rad(94), 0)
				part(p, "Door", V(w[2] / 2 - 0.4, w[4] - 0.4, 0.35), hinge * CF(w[2] / 4, 0, 0), o.door or rgb(92, 98, 96), M.Metal, nil, { CanCollide = false })
				part(p, "DoorBar", V(w[2] / 2 - 1.4, 0.4, 0.8), hinge * CF(w[2] / 4, -1, 0), rgb(168, 160, 140), M.Metal, nil, { CanCollide = false })
			end
			if w[5] == "door" and w[2] > 12 then
				for _, e in { -1, 1 } do
					local hinge = c * CF(e * w[2] / 2, 0, s * 1) * CFrame.Angles(0, -e * s * rad(20), 0)
					part(p, "Door", V(w[2] / 2, w[4], 0.5), hinge * CF(e * w[2] / 4, 0, 0), o.door or rgb(120, 60, 46), M.WoodPlanks, nil, { CanCollide = false })
					for _, k in { -1, 1 } do part(p, "DoorBar", V(w[2] / 2 - 0.4, 1, 0.8), hinge * CF(e * w[2] / 4, k * w[4] * 0.36, 0), trim, M.Wood, nil, { CanCollide = false }) end
				end
			end
			continue
		end
		local out3 = c * CF(0, 0, s * 0.8) * CFrame.Angles(0, s > 0 and math.pi or 0, 0) -- on the outside wall, facing out
		for _, e in { -1, 1 } do part(p, "Frame", V(0.8, w[4] + 0.8, 2), c * CF(e * (w[2] / 2), 0, 0), trim, M.Wood) end
		part(p, "Frame", V(w[2] + 1.6, 0.8, 2), c * CF(0, w[4] / 2, 0), trim, M.Wood)
		if w[5] == "window" then
			part(p, "Frame", V(w[2] + 1.6, 0.8, 2), c * CF(0, -w[4] / 2, 0), trim, M.Wood)
			local g = part(p, "Glass", V(w[2], w[4], 0.2), c, rgb(190, 222, 236), M.Glass, nil, { Transparency = 0.24, CastShadow = false })
			g.Name = "Glass"
			B.piece(p, "H_WINDOW", out3, V(w[2] / 3.8, w[4] / 4.1, 1.3), "glass")
		elseif w[5] == "door" and w[2] <= 12 then
			-- an arched frame with its door standing open into the room
			local k = V(w[2] / 4.48, w[4] / 7.75, 1.5)
			local at0 = out3 * CF(0, -w[4] / 2, 0)
			B.piece(p, "H_DOOR", at0, k, "door")
			B.piece(p, "H_DOOR", at0 * CF(-w[2] / 2 + 0.4, 0, 1.4) * CFrame.Angles(0, rad(-96), 0) * CF(w[2] / 2, 0, 0), k * V(0.94, 0.97, 0.7), "frame")
		elseif w[5] == "door" then
			-- both leaves stand open against the outside wall
			for _, e in { -1, 1 } do
				local hinge = c * CF(e * w[2] / 2, 0, s * 1) * CFrame.Angles(0, -e * s * rad(20), 0)
				part(p, "Door", V(w[2] / 2, w[4], 0.5), hinge * CF(e * w[2] / 4, 0, 0), o.door or rgb(132, 82, 48), M.WoodPlanks, nil, { CanCollide = false })
				part(p, "Knob", V(0.6, 0.6, 1.2), hinge * CF(e * (w[2] / 2 - 0.8), -0.6, 0), rgb(222, 178, 84), M.Metal, nil, { CanCollide = false })
			end
		end
	end
	piece(at, len, 0, h)
	if o.modern then
		part(p, "Footing", V(len + 1.2, 1.4, 1.4), base * CF(len / 2, 0.1, s * 0.5), rgb(120, 116, 108), M.Concrete, nil, { CanCollide = #ops == 0 })
		part(p, "Band", V(len + 1.4, 1.2, 1.5), base * CF(len / 2, h - 0.5, s * 0.5), o.trim or DARK, o.trimMat or M.Metal)
		-- patches where the outer coat has come off
		if style[2] ~= M.CorrodedMetal and style[2] ~= M.WoodPlanks then for _ = 1, math.floor(len / 18) do
			local x, yy = chance:NextNumber(4, len - 4), chance:NextNumber(1.6, h * 0.8)
			local open = true
			for _, w in ops do if math.abs(w[1] - x) < w[2] / 2 + 3.4 and yy > w[3] - 3 and yy < w[3] + w[4] + 3 then open = false end end
			if open then for k = 0, 2 do part(p, "Patch", V(chance:NextNumber(2, 4.4), 1, 0.12), base * CF(x + chance:NextNumber(-0.8, 0.8), yy + k, s * 1.04), style[2] == M.Brick and rgb(108, 62, 48) or rgb(134, 82, 62), M.Brick, nil, { CastShadow = false, CanCollide = false }) end end
		end end
		return
	end
	part(p, "Beam", V(len + 1.6, 1.2, 1.8), base * CF(len / 2, h - 0.4, s * 0.4), o.trim or DARK, M.Wood)
	if style == walls.plaster then part(p, "Footing", V(len + 1.4, 1.6, 1.5), base * CF(len / 2, 0.2, s * 0.5), STONE, M.Cobblestone, nil, { CanCollide = #ops == 0 }) end
end

local function windows(len, y, skipAt, skipW)
	local list, n = {}, math.max(1, math.floor((len - 8) / 14))
	for i = 1, n do
		local at = len * (i - 0.5) / n
		if not skipAt or math.abs(at - skipAt) > skipW / 2 + 5 then table.insert(list, { at, 6.5, y, 7.5, "window" }) end
	end
	return list
end
B.windows = windows

-- A gable roof whose ridge runs left to right. ol, oright: overhang past each end.
function B.roof(p, cf, w, d, y, o, ol, oright)
	local rise, over = d * (o.pitch or 0.42), 3.5
	local D = d / 2 + over
	local r2 = rise * D / (d / 2)
	ol, oright = ol or 3, oright or 3
	local L, ang, W = math.sqrt(D * D + r2 * r2) + 0.6, math.atan2(r2, D), w + ol + oright
	local cx = (oright - ol) / 2
	for _, s in { -1, 1 } do
		local c = cf * CF(cx, y + rise - r2 / 2, s * D / 2) * CFrame.Angles(s * ang, 0, 0)
		part(p, "Roof", V(W, 1.2, L), c * CF(0, 0.7, 0), B.roofs[o.roof or "red"], M.RoofShingles)
		for _, e in { -1, 1 } do part(p, "Barge", V(0.8, 1.6, L), c * CF(e * W / 2, 0.5, 0), o.trim or DARK, M.Wood) end
		if not o.noGable then
			local style = walls[o.wall or "plaster"]
			for _, e in { -1, 1 } do
				part(p, "Gable", V(1, rise, d / 2), cf * CF(e * (w / 2 + 0.5), y + rise / 2, s * d / 4) * CFrame.Angles(0, s > 0 and math.pi or 0, 0), style[1], style[2], "Wedge")
			end
		end
	end
	part(p, "Ridge", V(W + 0.6, 1.2, 1.8), cf * CF(cx, y + rise + 1.3, 0), o.trim or DARK, M.Wood)
end

function B.floor(p, cf, w, d, o)
	part(p, "Foundation", V(w + 3, 2.6, d + 3), cf * CF(0, -0.7, 0), STONE, M.Cobblestone)
	part(p, "Floorboards", V(w, 0.5, d), cf * CF(0, 0.75, 0), o.floor or rgb(168, 118, 74), o.floorMat or M.WoodPlanks)
end

function B.posts(p, cf, w, d, y, h, o)
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do part(p, "Post", V(2, h, 2), cf * CF(x * (w / 2 + 0.4), y + h / 2, z * (d / 2 + 0.4)), o.trim or DARK, M.Wood) end end
end

-- A steel work lamp on a cable. The name is from when it was a ring of candles.
function B.chandelier(p, cf, range)
	part(p, "Chain", V(0.2, 3.4, 0.2), cf * CF(0, -1.7, 0), rgb(40, 40, 44), M.Metal, nil, { CanCollide = false })
	part(p, "Shade", V(1, 4.6, 4.6), cf * CF(0, -3.7, 0) * CFrame.Angles(0, 0, rad(90)), rgb(70, 84, 80), M.Metal, "Cylinder", { CanCollide = false })
	part(p, "Shade", V(0.9, 2.2, 2.2), cf * CF(0, -3, 0) * CFrame.Angles(0, 0, rad(90)), rgb(70, 84, 80), M.Metal, "Cylinder", { CanCollide = false })
	part(p, "Bulb", V(1.3, 1.3, 1.3), cf * CF(0, -4.4, 0), rgb(255, 224, 164), M.Neon, "Ball", { CanCollide = false })
	B.light(part(p, "Glow", V(0.5, 0.5, 0.5), cf * CF(0, -5.4, 0), nil, nil, nil, { Transparency = 1, CanCollide = false, CanQuery = false }), nil, (range or 48) * 0.8, 0.6)
end

-- Stairs climb toward +X along the back wall.
function B.stairs(p, cf, x0, z, top, width)
	local n = math.ceil(top / 0.96)
	for i = 1, n do
		local y = top * i / n
		part(p, "Step", V(1.4, 0.8, width), cf * CF(x0 + (i - 0.5) * 1.25, 1 + y - 0.4, z), WOOD, M.WoodPlanks)
		if i % 3 == 1 then part(p, "Baluster", V(0.4, 3.4, 0.4), cf * CF(x0 + (i - 0.5) * 1.25, 1 + y + 1.7, z - width / 2 + 0.2), DARK, M.Wood) end
	end
	local L = n * 1.25
	local rail = CF(x0 + L / 2, 1 + top / 2 + 3.6, z - width / 2 + 0.2) * CFrame.Angles(0, 0, math.atan2(top, L))
	part(p, "Handrail", V(math.sqrt(L * L + top * top), 0.5, 0.6), cf * rail, DARK, M.Wood)
	part(p, "Stringer", V(math.sqrt(L * L + top * top), 1, 0.5), cf * rail * CF(0, -4, 0), DARK, M.Wood)
	return L
end

-- An upper floor slab with a stair hole along the back wall, plus a railing around it.
function B.upperFloor(p, cf, w, d, y, sx0, sx1, sz, o)
	local function slab(x0, x1, z0, z1)
		if x1 - x0 < 0.1 then return end
		part(p, "Joists", V(x1 - x0, 0.7, z1 - z0), cf * CF((x0 + x1) / 2, y - 0.85, (z0 + z1) / 2), DARK, M.Wood)
		part(p, "Floorboards", V(x1 - x0, 0.5, z1 - z0), cf * CF((x0 + x1) / 2, y - 0.25, (z0 + z1) / 2), o.floor or rgb(168, 118, 74), o.floorMat or M.WoodPlanks)
	end
	slab(-w / 2, w / 2, -d / 2, sz)
	slab(-w / 2, sx0, sz, d / 2)
	slab(sx1, w / 2, sz, d / 2)
	for x = sx0, sx1, 3 do part(p, "Baluster", V(0.4, 3.4, 0.4), cf * CF(x, y + 1.7, sz - 0.3), DARK, M.Wood) end
	part(p, "Handrail", V(sx1 - sx0 + 0.6, 0.5, 0.6), cf * CF((sx0 + sx1) / 2, y + 3.6, sz - 0.3), DARK, M.Wood)
	part(p, "Handrail", V(0.6, 0.5, d / 2 - sz), cf * CF(sx0, y + 3.6, (sz + d / 2) / 2), DARK, M.Wood)
	part(p, "Railing", V(0.3, 3.4, d / 2 - sz), cf * CF(sx0, y + 1.7, (sz + d / 2) / 2), DARK, M.Wood)
end

-- FURNITURE ----------------------------------------------------------------------
-- Each entry is a list of { size, position, color, material, shape, rotation }. The front is -Z.
local CLOTH, WHITE, GOLD = M.Fabric, rgb(244, 238, 226), rgb(222, 178, 84)
local rose, teal, leaf = rgb(196, 92, 104), rgb(70, 128, 132), rgb(86, 142, 70)
local function legs(list, x, z, h, color) for _, a in { -1, 1 } do for _, b in { -1, 1 } do table.insert(list, { V(0.6, h, 0.6), V(a * x, h / 2, b * z), color or DARK, M.Wood }) end end return list end
local function books(list, w, y, z)
	local x, i, cols = -w / 2, 0, { rose, teal, GOLD, leaf, rgb(110, 80, 130), rgb(200, 120, 60) }
	while x < w / 2 - 0.5 do
		i += 1
		local t, h = 0.35 + (i * 7 % 4) * 0.08, 1.5 + (i * 5 % 4) * 0.16
		if i % 7 ~= 0 then table.insert(list, { V(t, h, 1.1), V(x + t / 2, y + h / 2, z), cols[(i * 5) % 6 + 1], CLOTH }) end
		x += t + 0.04
	end
end
local F = {}
F.BED = legs({ { V(7, 1, 10), V(0, 1.6, 0), WOOD, M.Wood }, { V(6.6, 1.2, 9.4), V(0, 2.6, 0), WHITE, CLOTH }, { V(7, 1.3, 6.2), V(0, 2.75, -1.7), rose, CLOTH }, { V(7.05, 1.34, 1), V(0, 2.76, 1), WHITE, CLOTH }, { V(2.8, 0.8, 1.7), V(-1.6, 3.5, 3.5), WHITE, CLOTH }, { V(2.8, 0.8, 1.7), V(1.6, 3.5, 3.5), WHITE, CLOTH }, { V(7.4, 5.4, 0.7), V(0, 3, 5), WOOD, M.Wood }, { V(7.4, 0.6, 1), V(0, 5.8, 5), DARK, M.Wood }, { V(7.4, 2.8, 0.6), V(0, 1.8, -5), WOOD, M.Wood } }, 3.2, 4.6, 1.2)
F.SOFA = legs({ { V(8.6, 1.4, 3.8), V(0, 1.6, 0), teal, CLOTH }, { V(8.6, 3, 1.1), V(0, 3.4, 1.6), teal, CLOTH }, { V(1.1, 2.4, 3.8), V(-4.2, 2.6, 0), teal, CLOTH }, { V(1.1, 2.4, 3.8), V(4.2, 2.6, 0), teal, CLOTH }, { V(3.5, 0.7, 2.8), V(-1.8, 2.6, -0.3), rgb(92, 150, 154), CLOTH }, { V(3.5, 0.7, 2.8), V(1.8, 2.6, -0.3), rgb(92, 150, 154), CLOTH }, { V(1.6, 1.6, 0.6), V(-2.9, 3.6, 0.8), GOLD, CLOTH, nil, CFrame.Angles(rad(-15), 0, rad(12)) } }, 4, 1.6, 0.9)
F.ARMCHAIR = legs({ { V(4, 1.3, 3.6), V(0, 1.6, 0), rose, CLOTH }, { V(4, 3.4, 1), V(0, 3.5, 1.5), rose, CLOTH }, { V(0.9, 2.2, 3.6), V(-1.9, 2.6, 0), rose, CLOTH }, { V(0.9, 2.2, 3.6), V(1.9, 2.6, 0), rose, CLOTH }, { V(2.8, 0.6, 2.7), V(0, 2.5, -0.3), rgb(218, 122, 130), CLOTH } }, 1.7, 1.5, 0.9)
F.TABLE = legs({ { V(8, 0.6, 5), V(0, 3.5, 0), WOOD, M.WoodPlanks }, { V(7, 0.7, 4), V(0, 3, 0), DARK, M.Wood }, { V(1.2, 1.4, 1.2), V(0, 4.5, 0), rgb(220, 226, 232), M.Glass, "Ball" }, { V(1.4, 1.4, 1.4), V(0, 5.5, 0), rgb(240, 150, 176), M.SmoothPlastic, "Ball" } }, 3.4, 1.9, 3.2)
F.CHAIR = legs({ { V(2.4, 0.5, 2.4), V(0, 2.1, 0), WOOD, M.Wood }, { V(2.4, 0.6, 0.4), V(0, 5, 1), WOOD, M.Wood }, { V(2.4, 0.6, 0.4), V(0, 3.8, 1), WOOD, M.Wood }, { V(0.4, 3.2, 0.4), V(-1, 3.8, 1), DARK, M.Wood }, { V(0.4, 3.2, 0.4), V(1, 3.8, 1), DARK, M.Wood } }, 0.95, 0.95, 2)
F.RUG = { { V(12, 0.12, 8), V(0, 0.06, 0), rose, CLOTH }, { V(10.8, 0.14, 6.8), V(0, 0.07, 0), rgb(240, 222, 190), CLOTH }, { V(10, 0.16, 6), V(0, 0.08, 0), rose, CLOTH }, { V(4, 0.18, 4), V(0, 0.09, 0), GOLD, CLOTH, nil, CFrame.Angles(0, rad(45), 0) } }
F.BOOKSHELF = { { V(7, 9, 0.3), V(0, 4.5, 0.85), DARK, M.Wood }, { V(0.4, 9, 2), V(-3.4, 4.5, 0), WOOD, M.Wood }, { V(0.4, 9, 2), V(3.4, 4.5, 0), WOOD, M.Wood } }
for i = 0, 4 do table.insert(F.BOOKSHELF, { V(7, 0.4, 2), V(0, 0.2 + i * 2.15, 0), WOOD, M.Wood }) if i < 4 then books(F.BOOKSHELF, 6.2, 0.4 + i * 2.15, 0) end end
F.WARDROBE = { { V(6, 9, 3), V(0, 4.7, 0), WOOD, M.WoodPlanks }, { V(6.6, 0.6, 3.5), V(0, 9.4, 0), DARK, M.Wood }, { V(6.4, 0.6, 3.3), V(0, 0.3, 0), DARK, M.Wood }, { V(2.6, 7.6, 0.2), V(-1.4, 4.7, -1.55), rgb(176, 124, 78), M.Wood }, { V(2.6, 7.6, 0.2), V(1.4, 4.7, -1.55), rgb(176, 124, 78), M.Wood }, { V(0.3, 0.9, 0.3), V(-0.35, 4.6, -1.75), GOLD, M.Metal }, { V(0.3, 0.9, 0.3), V(0.35, 4.6, -1.75), GOLD, M.Metal } }
F.STOVE = { { V(6, 4, 3.6), V(0, 2, 0), rgb(66, 68, 76), M.Metal }, { V(6.4, 0.4, 4), V(0, 4.2, 0), rgb(40, 42, 48), M.Metal }, { V(2.6, 1.6, 0.2), V(-1.4, 1.9, -1.85), rgb(255, 140, 60), M.Neon }, { V(2.2, 2.4, 0.2), V(1.6, 1.8, -1.85), rgb(90, 92, 100), M.Metal }, { V(1.2, 7, 1.2), V(1.8, 7.8, 1), rgb(60, 62, 70), M.Metal }, { V(1.6, 2, 2), V(-1.5, 5.3, 0), rgb(190, 110, 70), M.Metal, "Cylinder", CFrame.Angles(0, 0, rad(90)) }, light = { 3, rgb(255, 150, 70), 16 } }
F.FIREPLACE = { { V(10, 1, 4), V(0, 0.5, 0), STONE, M.Cobblestone }, { V(2, 6, 3.4), V(-3.8, 3.5, 0.2), STONE, M.Cobblestone }, { V(2, 6, 3.4), V(3.8, 3.5, 0.2), STONE, M.Cobblestone }, { V(9.8, 2.2, 3.4), V(0, 7.2, 0.2), STONE, M.Cobblestone }, { V(10.8, 0.7, 4.4), V(0, 8.6, 0), DARK, M.Wood }, { V(6, 8, 2.6), V(0, 12.8, 0.6), STONE, M.Cobblestone }, { V(5.8, 6, 0.4), V(0, 3.6, 1.6), rgb(40, 34, 34), M.Slate }, { V(4.4, 0.9, 0.9), V(0, 1.5, 0), DARK, M.Wood }, { V(4, 0.8, 0.8), V(0, 2.1, 0.3), DARK, M.Wood, nil, CFrame.Angles(0, rad(20), 0) }, { V(1.8, 2.4, 1), V(-0.6, 3, 0), rgb(255, 150, 50), M.Neon, "Ball" }, { V(1.4, 1.8, 0.9), V(0.9, 2.7, -0.1), rgb(255, 196, 80), M.Neon, "Ball" }, light = { 10, rgb(255, 160, 80), 34 } }
F.FLOORLAMP = { { V(0.4, 2, 2), V(0, 0.2, 0), DARK, M.Wood, "Cylinder", CFrame.Angles(0, 0, rad(90)) }, { V(0.35, 6, 0.35), V(0, 3.2, 0), GOLD, M.Metal }, { V(2.2, 2.6, 2.6), V(0, 7, 0), rgb(255, 226, 170), M.Neon, "Cylinder", CFrame.Angles(0, 0, rad(90)) }, light = { 3, nil, 26 } }
F.HOUSEPLANT = { { V(2, 2.2, 2.2), V(0, 1, 0), rgb(196, 112, 78), M.Slate, "Cylinder", CFrame.Angles(0, 0, rad(90)) }, { V(0.4, 3, 0.4), V(0, 3, 0), DARK, M.Wood } }
for i = 1, 9 do table.insert(F.HOUSEPLANT, { V(0.25, 3.4, 1.2), V(math.cos(i * 2.4) * 0.9, 3.6 + i * 0.28, math.sin(i * 2.4) * 0.9), i % 2 == 0 and leaf or rgb(108, 168, 84), M.Grass, nil, CFrame.Angles(0, -i * 2.4, 0) * CFrame.Angles(0, 0, rad(-38)) }) end
F.CLOCK = { { V(2.8, 9, 2), V(0, 4.5, 0), DARK, M.Wood }, { V(3.4, 1, 2.6), V(0, 0.5, 0), DARK, M.Wood }, { V(3.4, 0.8, 2.6), V(0, 9.3, 0), DARK, M.Wood }, { V(0.2, 2, 2), V(0, 7.7, -1.05), WHITE, M.SmoothPlastic, "Cylinder", CFrame.Angles(0, rad(90), 0) }, { V(0.14, 0.9, 0.1), V(0, 8, -1.2), DARK, M.Metal }, { V(0.7, 0.14, 0.1), V(0.3, 7.7, -1.2), DARK, M.Metal }, { V(1.8, 4.4, 0.2), V(0, 3.9, -1.02), rgb(60, 42, 34), M.Wood }, { V(0.2, 1.1, 1.1), V(0, 2.8, -1.2), GOLD, M.Metal, "Cylinder", CFrame.Angles(0, rad(90), 0) } }
F.PAINTING = { { V(6, 4.4, 0.4), V(0, 2.2, 0), GOLD, M.Wood }, { V(5.2, 3.6, 0.1), V(0, 2.2, -0.2), rgb(150, 200, 230), M.SmoothPlastic }, { V(5.2, 1.3, 0.1), V(0, 1.05, -0.24), rgb(110, 160, 84), M.SmoothPlastic }, { V(0.1, 1.9, 1.9), V(1, 2.7, -0.24), rgb(244, 160, 190), M.SmoothPlastic, "Cylinder", CFrame.Angles(0, rad(90), 0) }, { V(0.3, 1.2, 0.1), V(1, 1.5, -0.28), DARK, M.Wood }, { V(0.1, 0.8, 0.8), V(-1.6, 3.2, -0.24), rgb(255, 226, 120), M.SmoothPlastic, "Cylinder", CFrame.Angles(0, rad(90), 0) } }
F.SCONCE = { { V(1.2, 2.4, 0.3), V(0, 1.2, 0), DARK, M.Wood }, { V(0.4, 0.4, 1.2), V(0, 1, -0.6), GOLD, M.Metal }, { V(1, 1.4, 1), V(0, 2, -1.1), rgb(255, 214, 140), M.Neon }, light = { 3, nil, 24 } }

function B.makeFurniture()
	for id, list in F do
		local old = A:FindFirstChild("D_" .. id)
		if old then old:Destroy() end
		local m = Instance.new("Model")
		m.Name = "D_" .. id
		local made = {}
		for i, q in ipairs(list) do
			made[i] = part(m, "Part", q[1], CF(q[2]) * (q[6] or CFrame.identity), q[3], q[4], q[5], { CastShadow = q[1].Magnitude > 2 })
		end
		if list.light then B.light(made[list.light[1]], list.light[2], list.light[3], 1.2) end
		local c = m:GetBoundingBox()
		m.WorldPivot = CF(c.Position)
		m.Parent = A
	end
end

-- Stands a copy of any asset on a surface at height y (local).
function B.item(p, cf, key, x, z, yaw, y, scale)
	local c = A[key]:Clone()
	local box = c:GetBoundingBox()
	c.WorldPivot = CF(box.Position)
	if scale then c:ScaleTo(c:GetScale() * scale) end
	local _, s = c:GetBoundingBox()
	c:PivotTo(cf * CF(x, (y or 1) + s.Y / 2, z) * CFrame.Angles(0, rad(yaw or 0), 0))
	for _, d in c:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide = true, key ~= "D_RUG" and s.Magnitude > 3 end end
	c.Parent = p
	return c, s
end

local function counter(p, cf, x, z, w)
	part(p, "Counter", V(w, 3.4, 3), cf * CF(x, 2.7, z), WOOD, M.WoodPlanks)
	part(p, "CounterTop", V(w + 1, 0.5, 3.8), cf * CF(x, 4.6, z), DARK, M.Wood)
end
local function shelf(p, cf, x, z, yaw, w, goods, scale)
	local c = cf * CF(x, 1, z) * CFrame.Angles(0, rad(yaw), 0)
	part(p, "ShelfBack", V(w, 10, 0.4), c * CF(0, 5, 1.2), DARK, M.Wood)
	for _, e in { -1, 1 } do part(p, "ShelfSide", V(0.5, 10, 2.8), c * CF(e * w / 2, 5, 0), WOOD, M.Wood) end
	for i = 0, 3 do
		part(p, "Shelf", V(w, 0.4, 2.8), c * CF(0, 0.3 + i * 3, 0), WOOD, M.Wood)
		if i < 3 then
			local n = math.floor(w / 3)
			for k = 1, n do
				local g = goods[(k + i * 2) % #goods + 1]
				local at = CF(-w / 2 + (k - 0.5) * w / n, 0.5 + i * 3, -0.1)
				if typeof(g) == "Color3" then
					part(p, "Bottle", V(1.4, 1, 1), c * at * CF(0, 0.7, 0) * CFrame.Angles(0, 0, rad(90)), g, M.Neon, "Cylinder", { CanCollide = false })
					part(p, "Neck", V(0.7, 0.4, 0.4), c * at * CF(0, 1.7, 0) * CFrame.Angles(0, 0, rad(90)), WHITE, M.Glass, "Cylinder", { CanCollide = false })
				else
					local m = A[g]:Clone()
					local _, s = m:GetBoundingBox()
					m:ScaleTo(m:GetScale() * (scale or 2) / math.max(s.X, s.Y, s.Z))
					_, s = m:GetBoundingBox()
					m.WorldPivot = CF(m:GetBoundingBox().Position)
					m:PivotTo(c * at * CF(0, s.Y / 2, 0))
					for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CastShadow = true, false, false end end
					m.Parent = p
				end
			end
		end
	end
end
local function barrel(p, cf, x, z)
	part(p, "Barrel", V(4, 3, 3), cf * CF(x, 3, z) * CFrame.Angles(0, 0, rad(90)), WOOD, M.WoodPlanks, "Cylinder")
	for _, y in { 2, 4 } do part(p, "Hoop", V(0.3, 3.15, 3.15), cf * CF(x, y, z) * CFrame.Angles(0, 0, rad(90)), rgb(70, 70, 78), M.Metal, "Cylinder") end
end
local function dining(p, cf, x, z)
	B.item(p, cf, "D_TABLE", x, z)
	for _, c in { { -2, -3.6, 180 }, { 2, -3.6, 180 }, { -2, 3.6, 0 }, { 2, 3.6, 0 } } do B.item(p, cf, "D_CHAIR", x + c[1], z + c[2], c[3]) end
end

local inside = {}
B.inside = inside
function inside.seeds(p, cf, b, w, d)
	counter(p, cf, 0, d * 0.16, 26)
	local crops = { "C_CARROT", "C_LETTUCE", "C_TOMATO", "C_CORN", "C_CABBAGE", "C_PUMPKIN", "C_CHILI" }
	shelf(p, cf, -16, d / 2 - 2.6, 0, 18, crops) shelf(p, cf, 16, d / 2 - 2.6, 0, 18, crops)
	shelf(p, cf, -w / 2 + 2.6, 2, -90, 22, crops) shelf(p, cf, w / 2 - 2.6, 2, 90, 22, crops)
	for i, k in { "C_PUMPKIN", "C_CABBAGE", "C_SUNFLOWER" } do for _, e in { -1, 1 } do part(p, "Planter", V(5, 2, 5), cf * CF(e * 18, 2, -d / 2 + 5 + i * 6.5), WOOD, M.WoodPlanks) B.item(p, cf, k, e * 18, -d / 2 + 5 + i * 6.5, 0, 2.8) end end
	B.item(p, cf, "D_RUG", 0, -8)
end
function inside.smithy(p, cf, b, w, d)
	counter(p, cf, -10, d * 0.12, 26)
	B.item(p, cf, "D_FIREPLACE", 20, d / 2 - 3, 0, 1, 1.3)
	part(p, "AnvilBlock", V(3, 2.4, 3), cf * CF(20, 2.2, 8), DARK, M.Wood) part(p, "Anvil", V(5, 1.4, 1.8), cf * CF(20, 4.6, 8), rgb(70, 72, 82), M.Metal) part(p, "AnvilNeck", V(2, 1, 1.4), cf * CF(20, 3.7, 8), rgb(70, 72, 82), M.Metal)
	for i, k in { "W_HARROW", "W_HUSKER", "W_LONGSTALK", "W_PITCHFORK", "W_SUNLANCE" } do
		local c = cf * CF(-w / 2 + 1, 10, -d / 2 + 4 + i * 8)
		part(p, "Rack", V(0.6, 4, 6.6), c, DARK, M.Wood)
		local m = A[k]:Clone() local _, s = m:GetBoundingBox() m:ScaleTo(m:GetScale() * 5.4 / math.max(s.Z, s.Y)) m.WorldPivot = m:GetBoundingBox() m:PivotTo(c * CF(1, 0, 0))
		for _, q in m:GetDescendants() do if q:IsA("BasePart") then q.Anchored, q.CanCollide = true, false end end m.Parent = p
	end
	barrel(p, cf, w / 2 - 4, -8) barrel(p, cf, w / 2 - 4, -12) barrel(p, cf, w / 2 - 8, -10)
end
function inside.workshop(p, cf, b, w, d)
	counter(p, cf, 0, d * 0.16, 24)
	B.item(p, cf, "P_WORKBENCH", -24, d / 2 - 5, 0, 1, 1.3) B.item(p, cf, "P_WORKBENCH", 24, d / 2 - 5, 0, 1, 1.3)
	for i = 0, 8 do part(p, "Timber", V(1.6, 1.6, 16), cf * CF(w / 2 - 4 - (i % 3) * 1.7, 1.8 + math.floor(i / 3) * 1.6, -4), rgb(170 + i % 3 * 10, 122, 76), M.Wood) end
	B.item(p, cf, "D_SOFA", -w / 2 + 4, -14, -90) B.item(p, cf, "D_ARMCHAIR", -w / 2 + 14, -20, 180) B.item(p, cf, "D_BOOKSHELF", -w / 2 + 3, 2, -90) B.item(p, cf, "D_CLOCK", -w / 2 + 3, 10, -90) B.item(p, cf, "D_TABLE", 14, -14) B.item(p, cf, "D_RUG", -w / 2 + 14, -11) B.item(p, cf, "D_FLOORLAMP", -w / 2 + 4, -21)
end
function inside.tonics(p, cf, b, w, d)
	local glow = { rgb(120, 230, 160), rgb(240, 120, 200), rgb(120, 180, 255), rgb(255, 200, 90) }
	counter(p, cf, 0, d * 0.16, 22)
	shelf(p, cf, -13, d / 2 - 2.6, 0, 16, glow) shelf(p, cf, 13, d / 2 - 2.6, 0, 16, glow) shelf(p, cf, -w / 2 + 2.6, -4, -90, 18, glow)
	part(p, "Cauldron", V(6, 6, 6), cf * CF(17, 3.4, -8), rgb(52, 54, 62), M.Metal, "Ball") local g = part(p, "Brew", V(0.4, 4.8, 4.8), cf * CF(17, 6, -8) * CFrame.Angles(0, 0, rad(90)), rgb(120, 230, 160), M.Neon, "Cylinder") B.light(g, rgb(120, 230, 160), 22, 1.6)
	B.item(p, cf, "D_BOOKSHELF", w / 2 - 3, 6, 90) B.item(p, cf, "D_HOUSEPLANT", w / 2 - 4, -19) B.item(p, cf, "D_RUG", 0, -9)
end
function inside.inn(p, cf, b, w, d)
	counter(p, cf, -18, 4, 30)
	shelf(p, cf, -18, 14.4, 0, 28, { rgb(200, 120, 60), rgb(150, 70, 60), rgb(220, 190, 90) })
	for _, t in { { 16, -20 }, { 34, -20 }, { 16, 0 }, { 34, 0 }, { -30, -22 } } do dining(p, cf, t[1], t[2]) end
	B.item(p, cf, "D_FIREPLACE", w / 2 - 3, 12, 90) for i = 0, 2 do barrel(p, cf, -w / 2 + 4, 4 + i * 4) end
	local y = b.h + 2
	for i = 0, 3 do local x = -w / 2 + 12 + i * 23 B.item(p, cf, "D_BED", x, -d / 2 + 7, 180, y) B.item(p, cf, "D_WARDROBE", x + 8, -d / 2 + 3, 180, y, 0.9) B.item(p, cf, "D_RUG", x, -d / 2 + 19, 0, y) if i > 0 then part(p, "Divider", V(0.6, 12, 22), cf * CF(x - 8, y + 6, -d / 2 + 11), rgb(226, 206, 170), M.WoodPlanks) end end
end
function inside.hall(p, cf, b, w, d)
	for r = 0, 3 do for _, e in { -1, 1 } do B.item(p, cf, "D_BENCH", e * 14, -16 + r * 8, 0, 1, 1.8) end end
	part(p, "Stage", V(40, 1.4, 14), cf * CF(0, 1.6, d / 2 - 8), WOOD, M.WoodPlanks) part(p, "Lectern", V(3, 4.4, 2), cf * CF(0, 4.4, d / 2 - 11), DARK, M.Wood)
	for _, x in { -30, 30 } do B.item(p, cf, "D_BOOKSHELF", x, d / 2 - 2, 0, 1, 1.4) end
	for _, x in { -14, 0, 14 } do part(p, "Banner", V(6, 14, 0.2), cf * CF(x, 15, d / 2 - 0.8), x == 0 and rgb(240, 150, 180) or rgb(66, 104, 146), CLOTH, nil, { CanCollide = false }) end
	B.item(p, cf, "D_RUG", 0, -8, 90, 1, 1.6)
end
function inside.cottage(p, cf, b, w, d)
	B.item(p, cf, "D_BED", -w / 2 + 6, d / 2 - 6) B.item(p, cf, "D_WARDROBE", -w / 2 + 14.5, d / 2 - 2.4) B.item(p, cf, "D_FIREPLACE", 8, d / 2 - 2.6) B.item(p, cf, "D_RUG", 8, 6)
	B.item(p, cf, "D_ARMCHAIR", 1, 7, -90) dining(p, cf, w / 2 - 8, -8) B.item(p, cf, "D_STOVE", w / 2 - 3, 6, 90) B.item(p, cf, "D_BOOKSHELF", -w / 2 + 2, -5, -90) B.item(p, cf, "D_HOUSEPLANT", -w / 2 + 3, -d / 2 + 4)
end
function inside.keeper(p, cf, b, w, d)
	counter(p, cf, 0, d * 0.14, 14)
	B.item(p, cf, "D_BED", -w / 2 + 5, d / 2 - 6) B.item(p, cf, "D_BOOKSHELF", w / 2 - 2, 6, 90) B.item(p, cf, "D_FIREPLACE", w / 2 - 2.6, -7, 90) B.item(p, cf, "D_RUG", 0, -7) B.item(p, cf, "D_HOUSEPLANT", -w / 2 + 3, -d / 2 + 4)
	local g = B.item(p, cf, "N_CRYSTAL", -w / 2 + 5, -4, 0, 1, 0.45) B.light(g:FindFirstChildWhichIsA("BasePart", true), rgb(255, 160, 210), 22, 1.4)
end
function inside.barn(p, cf, b, w, d)
	require(game:GetService("ServerStorage").Tools.Ruins:Clone()).workshop(p, cf, w, d, b.h)
end
function inside.mill(p, cf, b, w, d)
	part(p, "Millstone", V(2, 12, 12), cf * CF(0, 2, 4) * CFrame.Angles(0, 0, rad(90)), STONE, M.Slate, "Cylinder") part(p, "Runner", V(8, 3, 8), cf * CF(3, 7, 4) * CFrame.Angles(0, rad(90), 0), STONE, M.Slate, "Cylinder") part(p, "Shaft", V(1.4, b.h - 4, 1.4), cf * CF(0, b.h / 2, 4), DARK, M.Wood)
	for i = 0, 5 do part(p, "Sack", V(3, 3.6, 2.6), cf * CF(-w / 2 + 3 + (i % 2) * 3.2, 2.8, -6 + math.floor(i / 2) * 3.4), rgb(214, 196, 160), CLOTH) end barrel(p, cf, w / 2 - 4, 12)
end
function inside.crypt(p, cf, b, w, d)
	for i = 0, 2 do for _, e in { -1, 1 } do local c = cf * CF(e * (w / 2 - 7), 1, -14 + i * 16) part(p, "Tomb", V(6, 4, 11), c * CF(0, 2, 0), STONE, M.Slate) part(p, "Lid", V(7, 1, 12), c * CF(0, 4.4, 0) * CFrame.Angles(0, rad(i == 1 and e * 14 or 0), 0), rgb(120, 118, 124), M.Slate) end
		local l = part(p, "Brazier", V(1.6, 1.6, 1.6), cf * CF(i % 2 == 0 and 8 or -8, 5, -14 + i * 16), rgb(130, 160, 255), M.Neon, "Ball", { CanCollide = false }) B.light(l, rgb(130, 160, 255), 30, 1.6) part(p, "Stand", V(0.8, 4, 0.8), l.CFrame * CF(0, -2.4, 0), rgb(50, 50, 58), M.Metal) end
end

-- Puts up one complete building from the Places list.
-- The Ashfall storefront of a town shop, fitted over the plain front wall. The doorway stays clear, and the old
-- sign, lamps and shuttered windows behind it are taken away. It can be run again on a building that is already up.
local fronts = { seeds = "MT_Seedshop", smithy = "MT_Smithy", inn = "MT_Inn", tonics = "MT_Tonics", workshop = "MT_Workshop", hall = "MT_Hall" }
function B.front(m, b, cf)
	local key = fronts[b.kind]
	if not (key and A:FindFirstChild(key)) then return end
	for _, d in m:GetChildren() do if d.Name == "Storefront" or d.Name == "Boards" or d.Name == "AwningLamp" then d:Destroy() end end
	local size = A[key].Look.Size
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then
			local at = cf:PointToObjectSpace(d.Position)
			if at.Z < -b.d / 2 + 2 and math.abs(at.X) < size.X / 2 + 1 and at.Y < size.Y + 2 and (d.Name == "Sign" or d.Name:find("^H_WINDOW") or d.Name:find("^H_LANTERN")) then d:Destroy() end
		end
	end
	-- windows that the storefront cuts in half are boarded up
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") and d.Name == "Glass" then
			local at = cf:PointToObjectSpace(d.Position)
			local x = math.abs(at.X)
			if at.Z < -b.d / 2 + 2 and at.Y < size.Y and x > size.X / 2 - 6 and x < size.X / 2 + 5 then
				for _, q in m:GetChildren() do
					if q.Name:find("^H_WINDOW") and math.abs(cf:PointToObjectSpace(q.Position).X - at.X) < 6 and cf:PointToObjectSpace(q.Position).Y < size.Y and cf:PointToObjectSpace(q.Position).Z < -b.d / 2 + 2 then q:Destroy() end
				end
				for k = -1, 1 do part(m, "Boards", V(8.6, 2.5, 0.5), cf * CF(at.X, at.Y + k * 2.7, -b.d / 2 - 1.4) * CFrame.Angles(0, 0, rad(k * 3)), rgb(104 + k * 8, 78, 56), M.WoodPlanks) end
			end
		end
	end
	local look = A[key]:Clone()
	look.Name = "Storefront"
	look:PivotTo(cf * CF(0, 0, -b.d / 2 - 1))
	look.Parent = m
	-- a warm lamp under the awning, so the way in is easy to find
	local bulb = part(m, "AwningLamp", V(0.6, 0.6, 0.6), cf * CF(0, 11, -b.d / 2 - 4), rgb(255, 196, 120), M.Neon, nil, { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false })
	B.light(bulb, rgb(255, 190, 120), 26, 1.1)
end
function B.building(parent, b, cf)
	-- the shops of Mossbrook and every cottage have their own, ruined look
	local own = game:GetService("ServerStorage").Tools:FindFirstChild("Settlement")
	local made = own and require(own:Clone()).put(parent, b, cf)
	if made then return made end
	local m = Instance.new("Model")
	m.Name = b.id == "windmill" and "Windmill" or b.id
	local w, d, h = b.w, b.d, b.h
	local grim = b.kind == "crypt"
	local o = { roof = b.roof, wall = b.wall, trim = b.wall == "dark" and rgb(60, 60, 70) or DARK, pitch = grim and 0.3 or b.kind == "mill" and 0.55 or nil,
		paper = b.wall == "red" and rgb(140, 98, 62) or grim and rgb(104, 104, 116) or b.kind == "smithy" and rgb(150, 132, 118) or b.kind == "tonics" and rgb(190, 176, 206) or b.kind == "seeds" and rgb(206, 220, 184) or nil,
		paperMat = (b.wall == "red" or b.wall == "dark") and M.WoodPlanks or nil, floorMat = grim and M.Slate or nil, floor = grim and rgb(80, 82, 92) or b.wall == "stone" and rgb(136, 96, 64) or nil }
	if grim then o.paperMat = M.Slate end
	-- the two buildings on the farm: a plain cottage and a barn, in worn boards
	local plain = b.kind == "keeper" or b.kind == "barn"
	if plain then
		o.modern, o.trim, o.trimMat, o.door = true, rgb(214, 206, 186), M.Wood, b.kind == "barn" and rgb(128, 58, 44) or rgb(82, 96, 104)
		if b.kind == "keeper" then o.wall, o.skin, o.roof, o.paper = "siding", rgb(150, 164, 158), "slate", rgb(188, 180, 160) end
	end
	local dw, dh = b.doorW or 10, b.doorH or 13
	B.floor(m, cf, w, d, o)
	part(m, "Doorstep", V(dw + 6, 0.6, 5), cf * CF(0, 0.2, -d / 2 - 3.5), STONE, M.Cobblestone)
	local function ring(y, high, front, noWindows)
		local wy = high > 40 and 12 or 5
		local function win(len, at, aw) return noWindows and {} or windows(len, wy, at, aw or 0) end
		local fr = win(w, front and w / 2, dw)
		if front then table.insert(fr, { w / 2, dw, 0, dh, "door" }) end
		B.wall(m, cf, -w / 2, -d / 2, w / 2, -d / 2, y, high, V(0, 0, -1), fr, o)
		B.wall(m, cf, -w / 2, d / 2, w / 2, d / 2, y, high, V(0, 0, 1), {}, o)
		for _, e in { -1, 1 } do B.wall(m, cf, e * w / 2, -d / 2, e * w / 2, d / 2, y, high, V(e, 0, 0), win(d), o) end
		B.posts(m, cf, w, d, y, high, o)
	end
	ring(1, h, true, grim)
	local top = h + 1
	if b.upper then
		B.upperFloor(m, cf, w, d, h + 2, -14, 17, d / 2 - 8, o)
		B.stairs(m, cf, -14, d / 2 - 4, h + 1, 6.6)
		ring(h + 2, b.upper, false)
		top = h + 2 + b.upper
		for _, x in { -w / 4, w / 4 } do B.chandelier(m, cf * CF(x, h + 0.6, -6), 50) end
	end
	part(m, "Ceiling", V(w, 0.6, d), cf * CF(0, top + 0.3, 0), grim and rgb(70, 72, 82) or rgb(196, 156, 110), grim and M.Slate or M.WoodPlanks)
	for i = 1, math.floor(w / 14) do part(m, "Rafter", V(1.2, 1.4, d), cf * CF(-w / 2 + i * w / (math.floor(w / 14) + 1), top - 0.7, 0), o.trim, M.Wood, nil, { CanCollide = false }) end
	if not grim then for _, x in (w > 60 and { -w / 4, w / 4 } or { 0 }) do B.chandelier(m, cf * CF(x, math.min(top, h > 40 and 26 or top), -d * 0.1), 52) end end
	B.roof(m, cf, w, d, top, o)
	if b.kind == "keeper" then part(m, "Chimney", V(3.6, 12, 3.6), cf * CF(w * 0.3, top + d * 0.42, d * 0.16), rgb(134, 80, 62), M.Brick) end
	if not plain and not grim and b.kind ~= "mill" then B.piece(m, "H_CHIMNEY", cf * CF(w * 0.3, top + d * 0.42 - 11, d * 0.16), V(1.8, 2.25, 1.8)) end
	if not plain and not grim and b.kind ~= "mill" then
		-- dormers on the front roof slope, ivy up the back wall
		for _, x in (w > 60 and { -w * 0.27, w * 0.27 } or { -w * 0.2 }) do B.piece(m, "H_DORMER", cf * CF(x, top + d * 0.13, -d * 0.36), V(1.5, 1.4, 2)) end
		for i, x in { -w * 0.3, w * 0.24 } do B.piece(m, "H_IVY", cf * CF(x, 0, d / 2 + 1) * CFrame.Angles(0, math.pi, 0), V(1.7, 1.5 + i * 0.25, 1.4)) end
	end
	if b.sign then
		B.sign(m, b.sign, cf * CF(0, plain and dh + 2.4 or dh + 4.4, -d / 2 - 1.8), math.min(w * 0.5, 26), plain and 2.4 or 4.4)
		for _, e in { -1, 1 } do B.lantern(m, cf * CF(e * (dw / 2 + 4), 11, -d / 2 - 1), 1.7) end
	end
	if b.kind == "mill" then
		local src = A.B_WINDMILL.blades:Clone()
		local _, s = src:GetBoundingBox()
		src:ScaleTo(62 / math.max(s.X, s.Y))
		src.WorldPivot = src:GetBoundingBox()
		src:PivotTo(cf * CF(0, h + 2, -d / 2 - 6))
		part(m, "Axle", V(8, 3, 3), cf * CF(0, h + 2, -d / 2 - 3) * CFrame.Angles(0, rad(90), 0), DARK, M.Wood, "Cylinder")
		for _, q in src:GetDescendants() do if q:IsA("BasePart") then q.Anchored, q.CanCollide = true, false end end
		src.Name = "blades"
		src.Parent = m
	end
	if inside[b.kind] then inside[b.kind](m, cf, b, w, d) end
	B.front(m, b, cf)
	m.WorldPivot = cf
	m.Parent = parent
	return m
end

-- THE PLAYER'S HOUSE: the game uses only the core. The two wings and the upper floor are from when it could be expanded.
function B.house(parent, C)
	local cf, stairs = C.HouseAt, { x0 = -16, z0 = 17 }
	local root = Instance.new("Model")
	root.Name = "House"
	root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local function sub(name) local m = Instance.new("Model") m.Name = name m.Parent = root return m end
	local o = { roof = "slate", wall = "siding", modern = true, trim = rgb(226, 218, 198), trimMat = M.Wood, floor = rgb(168, 118, 74), paper = rgb(238, 224, 196), door = rgb(140, 58, 46) }
	local w, d, h = 64, 52, 22
	local core = sub("Level1")
	B.floor(core, cf, w, d, o)
	part(core, "Doorstep", V(16, 0.6, 6), cf * CF(0, 0.2, -d / 2 - 4), STONE, M.Cobblestone)
	local fr = windows(w, 5, w / 2, 10)
	table.insert(fr, { w / 2, 11, 0, 14, "door" })
	B.wall(core, cf, -w / 2, -d / 2, w / 2, -d / 2, 1, h, V(0, 0, -1), fr, o)
	B.wall(core, cf, -w / 2, d / 2, w / 2, d / 2, 1, h, V(0, 0, 1), {}, o)
	for i, e in { -1, 1 } do
		B.wall(core, cf, e * w / 2, -d / 2, e * w / 2, d / 2, 1, h, V(e, 0, 0), { { d / 2, 12, 0, 13, "arch" } }, o)
		local cap = sub("Cap" .. (i + 1))
		part(cap, "Wall", V(1, 13, 12), cf * CF(e * (w / 2 + 0.5), 7.5, 0), walls.siding[1], M.WoodPlanks)
		part(cap, "Wallpaper", V(0.4, 13, 12), cf * CF(e * (w / 2 - 0.2), 7.5, 0), o.paper)
	end
	B.posts(core, cf, w, d, 1, h, o)
	part(core, "Chimney", V(5, 51, 5), cf * CF(24, 26.5, d / 2 + 3.6), rgb(134, 80, 62), M.Brick)
	part(core, "Chimney", V(5.8, 1, 5.8), cf * CF(24, 52.4, d / 2 + 3.6), rgb(96, 92, 88), M.Concrete)
	for _, x in { -16, 16 } do B.chandelier(core, cf * CF(x, 22.4, -4), 52) end
	for _, e in { -1, 1 } do B.lantern(core, cf * CF(e * 9.6, 11, -d / 2 - 1), 1.7, 28) end
	-- porch
	for _, x in { -13, 13 } do part(core, "PorchPost", V(1.4, 14, 1.4), cf * CF(x, 8, -d / 2 - 10), o.trim, M.Wood) end
	part(core, "PorchDeck", V(30, 1.6, 11), cf * CF(0, 0.2, -d / 2 - 6.8), WOOD, M.WoodPlanks)
	part(core, "PorchRoof", V(32, 1, 13.6), cf * CF(0, 17, -d / 2 - 6.4) * CFrame.Angles(rad(-14), 0, 0), B.roofs.slate, M.RoofShingles)
	local desk = part(core, "DeskTop", V(6, 0.5, 3.4), cf * CF(-24, 4.4, -d / 2 + 5), DARK, M.Wood)
	part(core, "DeskBase", V(5.4, 3.2, 2.8), cf * CF(-24, 2.6, -d / 2 + 5), WOOD, M.WoodPlanks)
	part(core, "Plans", V(3.6, 0.1, 2.4), cf * CF(-24, 4.7, -d / 2 + 5), rgb(120, 170, 220), M.SmoothPlastic)
	desk.Name = "Desk"
	local cap4 = sub("Cap4")
	part(cap4, "Ceiling", V(w, 0.6, d), cf * CF(0, h + 1.3, 0), rgb(196, 156, 110), M.WoodPlanks)
	B.roof(cap4, cf, w, d, h + 1, o)
	for i, x in { -50.5, 50.5 } do
		local g, s, wh = sub("Level" .. (i + 1)), x > 0 and 1 or -1, 16
		local c, ww, wd = cf * CF(x, 0, 0), 36, 44
		B.floor(g, c, ww, wd, o)
		part(g, "Floorboards", V(2, 0.5, 11.6), c * CF(-s * (ww / 2 + 0.5), 0.76, 0), o.floor, M.WoodPlanks)
		B.wall(g, c, -ww / 2, -wd / 2, ww / 2, -wd / 2, 1, wh, V(0, 0, -1), windows(ww, 4.5), o)
		B.wall(g, c, -ww / 2, wd / 2, ww / 2, wd / 2, 1, wh, V(0, 0, 1), windows(ww, 4.5), o)
		B.wall(g, c, s * ww / 2, -wd / 2, s * ww / 2, wd / 2, 1, wh, V(s, 0, 0), windows(wd, 4.5), o)
		part(g, "Ceiling", V(ww, 0.6, wd), c * CF(0, wh + 1.3, 0), rgb(196, 156, 110), M.WoodPlanks)
		B.chandelier(g, c * CF(0, wh + 1, 0), 46)
		B.roof(g, c, ww, wd, wh + 1, { roof = "slate", pitch = 0.2, wall = "siding", trim = o.trim }, s < 0 and 3 or 0, s > 0 and 3 or 0)
	end
	local up, y = sub("Level4"), 24
	B.upperFloor(up, cf, w, d, y, stairs.x0, 15, stairs.z0 + 1, o)
	B.stairs(up, cf, stairs.x0, 22, 23, 6.6)
	B.wall(up, cf, -w / 2, -d / 2, w / 2, -d / 2, y, 18, V(0, 0, -1), windows(w, 5), o)
	B.wall(up, cf, -w / 2, d / 2, w / 2, d / 2, y, 18, V(0, 0, 1), {}, o)
	for _, e in { -1, 1 } do B.wall(up, cf, e * w / 2, -d / 2, e * w / 2, d / 2, y, 18, V(e, 0, 0), windows(d, 5), o) end
	B.posts(up, cf, w, d, y, 18, o)
	part(up, "Ceiling", V(w, 0.6, d), cf * CF(0, 42.3, 0), rgb(196, 156, 110), M.WoodPlanks)
	for _, x in { -16, 16 } do B.chandelier(up, cf * CF(x, 42, -4), 50) end
	B.roof(up, cf, w, d, 42, o)
	root.WorldPivot = cf
	root.Parent = parent
	return root
end

return B
