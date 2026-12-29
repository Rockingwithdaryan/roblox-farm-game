-- Life in Mossbrook: where the townsfolk are through the day, and the people who walk its streets.
-- Pell cooks at the red stall at noon, Bram works outside his forge, and from 5 PM everyone comes to the fires on the square.
-- Shops go with their owner: whoever stands next to them can trade.
local Path = game:GetService("PathfindingService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local N = require(RS.Shared.Npcs)
local P = require(RS.Shared.Places)
local Data = require(script.Parent.Data)
local State = RS.State
local V = Vector3.new
local F = {}
local EVENING, HOME = 17, 20.4
local FIRES = { V(1278, 8, -38), V(1220, 8, 36), V(1284, 8, 28) } -- the oil drums on the square
local solid = OverlapParams.new()
solid.FilterType, solid.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map }
local ray = RaycastParams.new()
ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map, workspace.Terrain }
local function flat(v: Vector3): Vector3 return V(v.X, 0, v.Z) end
local function floor(at: Vector3): Vector3
	local r = workspace:Raycast(V(at.X, at.Y + 6, at.Z), V(0, -20, 0), ray)
	return r and r.Position or at
end
-- standing room near a point
local function room(at: Vector3, near: number, far: number, turn: number): Vector3
	for r = near, far, 1.5 do
		for i = 0, 11 do
			local a = turn + i * 0.5236
			local q = floor(at + V(math.cos(a) * r, 0, math.sin(a) * r))
			if math.abs(q.Y - at.Y) < 2 and #workspace:GetPartBoundsInBox(CFrame.new(q + V(0, 3.6, 0)), V(3, 5, 3), solid) == 0 then return q end
		end
	end
	return floor(at)
end

local people = {} -- { root, home, face, id?, way?, step, goal }
local spots = {}
local function go(p, name: string, at: Vector3, look: Vector3)
	if p.goal == name or p.busy then return end
	p.goal, p.busy = name, true
	task.spawn(function()
		local path = Path:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false })
		local ok = pcall(function() path:ComputeAsync(p.root.Position + V(0, 1, 0), at + V(0, 1, 0)) end)
		if ok and path.Status == Enum.PathStatus.Success then
			p.way, p.step, p.look = {}, 1, look
			for _, w in path:GetWaypoints() do table.insert(p.way, w.Position) end
		else
			p.nextTry = os.clock() + 20
			p.goal = nil
			p.root:SetAttribute("Working", nil)
		end
		p.busy = false
	end)
end
-- Everyone back where the morning finds them
function F.reset()
	for _, p in people do
		p.way, p.goal = nil, nil
		if p.id then p.root.CFrame = CFrame.lookAlong(p.home, p.face) end
	end
end

local LINES = {
	"Heard the radio this morning? I never miss it.", "My cousin went to Ashfall City once. Once.", "Bram says a good turret beats a good gun.", "Pell's soup is the only thing keeping me upright.",
	"The zombies all look the same way when nobody bothers them. Toward your tree.", "When the sky turns green, stay under a roof.", "I traded a watch for a pumpkin. Best trade I ever made.",
	"If you see colored smoke, somebody else sees it too.", "The market pays more when we run short. Listen for it.", "Nights are quieter since you came.", "They say the old station lights up by itself some mornings.",
}
function F.start(roots)
	for id, root in roots do
		local d = N.List[id]
		if d.at then table.insert(people, { id = id, root = root, home = d.home, stroll = d.stroll, face = d.face, step = 1 }) end
	end
	local forge = P.cf(P.byId.smithy)
	local out = P.byId.smithy.d / 2 + 11
	spots.forge = room((forge * CFrame.new(9, 0, -out)).Position, 0, 8, 0)
	spots.stall = room(V(1251, 8, 61), 5, 11, -1.57) -- the red stall
	-- people without a shop, walking from place to place
	local doors = {}
	for _, b in P.Buildings do
		if b.id:match("^cottage") then table.insert(doors, room((P.cf(b) * CFrame.new(0, 0, -(b.d / 2 + 12))).Position, 0, 9, 0)) end
	end
	for _, q in { V(1195, 8, -29), V(1248, 8, -61), V(1302, 8, -32), V(1304, 8, 29), V(1197, 8, 32) } do table.insert(doors, room(q, 6, 12, 0)) end
	spots.doors = doors
	local crowd = {
		{ "Tobin", "NPC_BRAM", Color3.fromRGB(150, 160, 120) }, { "Hazel", "NPC_MARLA", Color3.fromRGB(196, 150, 120) }, { "Corwin", "NPC_PELL", Color3.fromRGB(120, 140, 170) },
		{ "Ida", "NPC_WREN", Color3.fromRGB(180, 130, 150) }, { "Moss", "NPC_OSRIC", Color3.fromRGB(170, 160, 110) },
	}
	for i, q in crowd do
		local r = Instance.new("Part")
		r.Name, r.Size, r.Transparency, r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch = q[1], V(2, 2, 2), 1, true, false, false, false
		for k, v in { Npc = "extra", Asset = q[2], Label = q[1], Role = "Lives in Mossbrook", Tint = q[3] } do r:SetAttribute(k, v) end
		r.CFrame = CFrame.new(doors[(i * 3) % #doors + 1])
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText, pr.ObjectText, pr.MaxActivationDistance, pr.RequiresLineOfSight = "Say hello", q[1], 10, false
		pr.Parent = r
		local said = {}
		pr.Triggered:Connect(function(plr)
			if State:GetAttribute("Phase") ~= "Day" or os.clock() - (said[plr] or -9) < 2 then return end
			said[plr] = os.clock()
			Data.toast(plr, q[1] .. ": " .. LINES[math.random(#LINES)])
		end)
		r.Parent = workspace.Npcs
		table.insert(people, { root = r, home = r.Position, face = V(0, 0, -1), step = 1, wait = os.clock() + i * 4 })
	end
end

function F.tick(dt: number, hour: number)
	local now = os.clock()
	-- when nobody is in town they still keep to their hours, a little less smoothly
	for i, p in people do
		local evening = hour >= EVENING and hour < HOME
		if now > (p.nextTry or 0) then
			if evening then
				if not p.fire then
					local f = FIRES[i % #FIRES + 1]
					p.fire = room(f, 5.5, 13, i * 1.9)
					p.fireLook = f
				end
				go(p, "fire", p.fire, p.fireLook)
			elseif p.id == "pell" and hour >= 11.5 and hour < 14 then go(p, "stall", spots.stall, V(1251, 8, 61))
			elseif p.id == "bram" and hour >= 9 and hour < 16 then go(p, "forge", spots.forge, spots.forge + P.cf(P.byId.smithy).LookVector * 5)
			elseif p.id then if p.goal then go(p, "home", p.home, p.home + p.face * 5) end
			elseif not p.way and now > (p.wait or 0) then
				p.goal = nil
				go(p, "walk", spots.doors[math.random(#spots.doors)], V(1250, 8, 0))
			end
		end
		local at = p.root.Position
		if p.way then
			local to = p.way[p.step] - at
			if flat(to).Magnitude < 0.8 then
				p.step += 1
				if not p.way[p.step] then
					p.way = nil
					p.wait = now + math.random(8, 24)
					if p.goal == "home" then p.goal = nil end
					p.root:SetAttribute("Working", p.goal == "forge" or nil)
				end
			else
				local move = to.Unit * math.min((p.id and 7.5 or 6) * dt, to.Magnitude)
				p.root.CFrame = CFrame.lookAlong(at + move, flat(to).Unit)
				if p.root:GetAttribute("Working") then p.root:SetAttribute("Working", nil) end
			end
		elseif p.id and not p.goal then
			-- pottering about in the shop
			local goal = (now + #p.id * 7) % 46 > 34 and p.stroll or p.home
			local to = (goal - at) * V(1, 0, 1)
			if to.Magnitude > 24 then -- found no way: stand and wait for the next try instead of walking through walls
			elseif to.Magnitude > 0.6 then p.root.CFrame = CFrame.lookAlong(at + to.Unit * math.min(5 * dt, to.Magnitude), to.Unit)
			else p.root.CFrame = CFrame.lookAlong(at, p.face) end
		elseif p.look then
			local face = flat(p.look - at)
			if face.Magnitude > 0.5 then p.root.CFrame = CFrame.lookAlong(at, face.Unit) end
		end
	end
end
return F
