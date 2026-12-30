-- Editor helper: the dead trees, pines, logs and rocks (NA_ models, made in Blender on 2026-12-30).
-- They took the place of the round-leaf trees, the willows and the pale mossy boulders.
-- Never runs in the game. Woods.scatter plants a new map (BuildMap runs it), Woods.more adds trees to a finished one.
local RS = game:GetService("ReplicatedStorage")
local W = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material

-- name = how often it comes up
W.Dead = { NA_DEAD_1 = 5, NA_DEAD_2 = 4, NA_DEAD_3 = 2, NA_DEAD_4 = 4, NA_DEAD_5 = 2 }
W.Pine = { NA_PINE_1 = 4, NA_PINE_2 = 4, NA_PINE_3 = 2, NA_PINE_4 = 4, NA_PINE_5 = 3 }
W.Rock = { NA_ROCK_1 = 4, NA_ROCK_2 = 2, NA_ROCK_3 = 4, NA_ROCK_4 = 4, NA_ROCK_5 = 1, NA_ROCK_6 = 4 }
W.Floor = { NA_LOG = 3, NA_STUMP = 4, NA_RUBBLE_1 = 1, NA_ROCK_7 = 2 }

function W.pick(from: { [string]: number }, rng: Random): string
	local names, sum = {}, 0
	for k, n in from do table.insert(names, k) sum += n end
	table.sort(names)
	local r = rng:NextNumber() * sum
	for _, k in names do
		r -= from[k]
		if r <= 0 then return k end
	end
	return names[#names]
end

local ray = RaycastParams.new()
ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
function W.ground(x: number, z: number)
	local r = workspace:Raycast(V(x, 470, z), V(0, -600, 0), ray)
	if r then return r.Position.Y, r.Material, r.Normal end
	return 0, M.Water, V(0, 1, 0)
end

-- Puts one down with its foot at (x, y, z). On a slope it goes in a little deeper, so nothing hangs in the air.
function W.put(parent, key: string, x: number, z: number, yaw: number, scale: number, y: number?, collide: boolean?)
	local c = RS.Assets[key]:Clone()
	c:ScaleTo(scale)
	local n = V(0, 1, 0)
	if not y then
		local _
		y, _, n = W.ground(x, z)
	end
	local size = c.Look.Size
	local flat = key:find("ROCK") or key:find("RUBBLE") or key:find("LOG")
	local wide = flat and math.min(size.X, size.Z) / 2 or 2 * scale
	local slope = math.sqrt(math.max(0, 1 - n.Y * n.Y)) / math.max(n.Y, 0.3)
	local cf = CF(x, y - math.min(slope * wide * (flat and 0.35 or 0.6), size.Y * 0.3), z)
	if flat and n.Y < 0.999 then -- rocks and logs lean with the hill
		local axis = V(0, 1, 0):Cross(n)
		if axis.Magnitude > 0.01 then cf *= CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(n.Y, -1, 1)) * 0.7) end
	end
	c:PivotTo(cf * A(0, yaw, 0))
	if collide == false then for _, d in c:GetDescendants() do if d:IsA("BasePart") then d.CanCollide = false end end end
	if key == "NA_ROCK_7" then c.Look.CastShadow = false end
	c.Parent = parent
	return c
end

-- A tree for a spot: big in the open, never one that needs flat ground on a slope
function W.tree(parent, from, x, z, rng: Random, small: number?)
	local key = W.pick(from, rng)
	local _, _, n = W.ground(x, z)
	if key == "NA_DEAD_3" and n.Y < 0.95 then key = "NA_DEAD_2" end
	return W.put(parent, key, x, z, rng:NextNumber() * 6.28, rng:NextNumber(1.05, 1.75) * (small or 1))
end
-- A rock about as wide as asked
function W.rock(parent, x, z, width: number, rng: Random, y: number?, collide: boolean?)
	local key = width < 4 and "NA_ROCK_7" or W.pick(W.Rock, rng)
	local s = RS.Assets[key].Look.Size
	return W.put(parent, key, x, z, rng:NextNumber() * 6.28, math.clamp(width / math.max(s.X, s.Z), 0.25, 2.1), y, collide)
end

-- Nothing is planted in water, on roads, on fields, in the ruined places, or near anything that was built
function W.free(x: number, z: number, room: number): boolean
	local P = require(RS.Shared.Places)
	if x > 290 and x < 600 and z > -360 and z < -20 then return false end -- the farm
	for _, c in { { 0, 0, 350 }, { P.Town.X, 0, 372 }, { 0, -1270, 190 }, { -1270, 0, 100 }, { 430, -760, 60 }, { 385, 965, 125 }, { -850, 850, 85 } } do
		if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < c[3] ^ 2 then return false end
	end
	for _, s in P.Points do
		if s.clear and math.abs(x - s.x) < s.clear[1] + 12 and math.abs(z - s.z) < s.clear[2] + 12 then return false end
	end
	if math.abs(x) < 34 or math.abs(z) < 34 then return false end -- the main roads
	local y, mat, n = W.ground(x, z)
	if y < 2.2 or y > 190 or n.Y < 0.76 or mat == M.Water or mat == M.Sand then return false end
	for _, o in { { 15, 0 }, { -15, 0 }, { 0, 15 }, { 0, -15 } } do
		local _, m2 = W.ground(x + o[1], z + o[2])
		if m2 == M.Ground or m2 == M.Water then return false end
	end
	return #workspace:GetPartBoundsInBox(CF(x, y + 14, z), V(room * 2, 34, room * 2)) == 0
end
local function more(parent, count: number, rng: Random, range, room: number, make)
	local done, tries = 0, 0
	while done < count and tries < count * 25 do
		tries += 1
		local x, z = rng:NextNumber(range[1], range[2]), rng:NextNumber(range[3], range[4])
		if W.free(x, z, room) then
			make(x, z)
			done += 1
			if done % 40 == 0 then task.wait() end
		end
	end
	return done
end
-- More trees for the whole map, a little closer together near where players walk
function W.more(parent, seed: number?)
	local rng = Random.new(seed or 77)
	local near, all = { -900, 900, -900, 900 }, { -1700, 1700, -1700, 1700 }
	local function dead(x, z) W.tree(parent, W.Dead, x, z, rng) end
	local function pine(x, z) W.tree(parent, W.Pine, x, z, rng) end
	local function floor(x, z) W.put(parent, W.pick(W.Floor, rng), x, z, rng:NextNumber() * 6.28, rng:NextNumber(0.85, 1.25)) end
	return more(parent, 70, rng, near, 10, dead) + more(parent, 80, rng, near, 9, pine) + more(parent, 60, rng, all, 10, dead) + more(parent, 90, rng, all, 9, pine), more(parent, 70, rng, near, 8, floor)
end
-- For BuildMap: the trees and rocks the round trees and pale boulders used to be, and the extra ones
function W.scatter(parent)
	local rng = Random.new(76)
	local all = { -1700, 1700, -1700, 1700 }
	more(parent, 140, rng, all, 10, function(x, z) W.tree(parent, W.Dead, x, z, rng) end)
	more(parent, 115, rng, all, 9, function(x, z) W.tree(parent, W.Pine, x, z, rng) end)
	more(parent, 247, rng, all, 8, function(x, z) W.rock(parent, x, z, 5 + rng:NextNumber() ^ 1.6 * 18, rng) end)
	W.more(parent)
end
return W
