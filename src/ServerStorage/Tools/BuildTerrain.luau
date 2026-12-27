-- Editor helper: sculpts the whole landscape, 4096 studs across. Run it before BuildMap.
-- require(game.ServerStorage.Tools.BuildTerrain:Clone())()
local M = Enum.Material
local HALF = 2048
local n = math.noise
local function sm(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function lerp(a, b, t) return a + (b - a) * t end
local function riverX(z) return 720 + 60 * math.sin(z / 230) end
-- dirX, dirZ, from, to, end height, wiggle
local roads = { { 1, 0, 430, 930, 6, 0 }, { -1, 0, 430, 1120, 8, 45 }, { 0, -1, 430, 1100, 2, 38 }, { 0, 1, 430, 1090, 3, 38 } }
-- the farm beside the arena's east gate: x0, x1, z0, z1, blend. The same rectangle as Config.Yard
local yard = { 315, 570, -335, -50, 45 }
-- x, z, radius, blend, height
local flats = {
	grave = { 0, 1270, 190, 110, 3 }, hollow = { 0, -1270, 180, 110, 2 }, ruin = { -1270, 0, 150, 120, 8 },
	town = { 1250, 0, 345, 120, 6 }, reed = { 385, 965, 110, 70, 6 }, mill = { 430, -760, 45, 70, 14 }, grove = { -850, 850, 120, 90, 10 },
}

local function H(x, z)
	local h = n(x / 430, z / 430, 1.3) * 75 + n(x / 150, z / 150, 7.7) * 22 + n(x / 60, z / 60, 4.2) * 5 + 20
	local e = math.max(math.abs(x), math.abs(z))
	local t = sm((e - 1720) / 230)
	h += t * (190 + n(x / 190, z / 190, 3.1) * 150 + math.abs(n(x / 60, z / 60, 9)) * 50)
	h = math.max(h, 2)
	local near = {}
	for k, f in flats do
		local d = math.sqrt((x - f[1]) ^ 2 + (z - f[2]) ^ 2)
		local w = 1 - sm((d - f[3]) / f[4])
		if w > 0 then h = lerp(h, f[5], w) near[k] = w end
	end
	local road = false
	for _, r in roads do
		local d, s = x * r[1] + z * r[2], x * r[2] + z * r[1]
		if d > 300 and d < r[4] + 14 then
			local u = math.clamp((d - r[3]) / (r[4] - r[3]), 0, 1)
			s += r[6] * math.sin(u * math.pi * 2)
			h = lerp(h, lerp(0, r[5], sm(u)), 1 - sm((math.abs(s) - 14) / 60))
			if math.abs(s) < 11 then road = true end
		end
	end
	-- grass blades poke through floors and hide paths, so mown ground surrounds every place people walk or build
	local mown = false
	for _, w in near do if w > 0.15 then mown = true end end
	for _, r in roads do
		local d, s = x * r[1] + z * r[2], x * r[2] + z * r[1]
		if d > 200 and d < r[4] + 60 then
			s += r[6] * math.sin(math.clamp((d - r[3]) / (r[4] - r[3]), 0, 1) * math.pi * 2)
			if math.abs(s) < 34 + n(x / 40, z / 40, 6) * 14 then mown = true end
		end
	end
	local d0 = math.sqrt(x * x + z * z)
	if d0 < 370 + n(x / 50, z / 50, 8) * 40 then mown = true end
	h = lerp(h, 0, 1 - sm((d0 - 430) / 130))
	local yx, yz = math.max(yard[1] - x, 0, x - yard[2]), math.max(yard[3] - z, 0, z - yard[4])
	local yw = 1 - sm(math.sqrt(yx * yx + yz * yz) / yard[5])
	h = lerp(h, 0, yw)
	if yw > 0.15 then mown = true end
	local water = false
	if z < 960 then
		local dr = math.abs(x - riverX(z))
		if dr < 60 then local c = -16 + 17 * (dr / 42) ^ 2 if c < h then h, water, road = c, true, false end end
	end
	local dl = math.sqrt((x - 760) ^ 2 + (z - 960) ^ 2) / 280
	if dl < 1.25 then local c = -27 + 28 * dl ^ 3 if c < h then h, water = c, true end end
	local mat
	if h < 0.8 and water then mat = M.Sand
	elseif road then mat = M.Ground
	elseif (near.grave or 0) > 0.5 then mat = n(x / 24, z / 24, 2) > 0.05 and M.Mud or M.Ground
	elseif (near.hollow or 0) > 0.6 then mat = n(x / 30, z / 30, 5) > 0 and M.Slate or M.Rock
	elseif t > 0.25 then mat = h > 230 and M.Snow or M.Rock
	elseif x < -480 or mown then mat = M.LeafyGrass
	else mat = M.Grass end
	return h, mat
end

-- With x0, x1, z0, z1 (steps of 128) it redoes only that piece of land.
return function(x0: number?, x1: number?, z0: number?, z1: number?)
	local T = workspace.Terrain
	require(game:GetService("ServerStorage").Tools.Ruins:Clone()).terrain() -- dry, dusty colors. LeafyGrass has no blades, so it matches the meadows
	T.GrassLength = 0.1
	if not x0 then T:Clear() end
	local CH, Y0, Y1 = 128, -32, 480
	local N, ny = CH / 4, (Y1 - Y0) / 4
	local chunks = 0
	for cx = x0 or -HALF, (x1 or HALF) - 1, CH do
		for cz = z0 or -HALF, (z1 or HALF) - 1, CH do
			local hs, ms, mx = {}, {}, 0
			for i = 1, N do
				hs[i], ms[i] = {}, {}
				for k = 1, N do
					local h, m = H(cx + i * 4 - 2, cz + k * 4 - 2)
					hs[i][k], ms[i][k], mx = h, m, math.max(mx, h)
				end
			end
			local top = x0 and ny or math.min(ny, math.ceil((mx - Y0) / 4) + 1)
			local mats, occ = table.create(N), table.create(N)
			for i = 1, N do
				local mi, oi = table.create(top), table.create(top)
				for j = 1, top do
					local mj, oj, yb = table.create(N), table.create(N), Y0 + (j - 1) * 4
					for k = 1, N do
						local h = hs[i][k]
						local o = math.clamp((h - yb) / 4, 0, 1)
						if o > 0.02 then mj[k], oj[k] = (h - yb > 10 and M.Rock) or ms[i][k], o
						elseif yb < -3.9 then mj[k], oj[k] = M.Water, 1
						else mj[k], oj[k] = M.Air, 0 end
					end
					mi[j], oi[j] = mj, oj
				end
				mats[i], occ[i] = mi, oi
			end
			T:WriteVoxels(Region3.new(Vector3.new(cx, Y0, cz), Vector3.new(cx + CH, Y0 + top * 4, cz + CH)), 4, mats, occ)
			chunks += 1
			if chunks % 2 == 0 then task.wait() end
		end
	end
	return chunks
end
