-- Draws and animates zombies and townsfolk. Every motion here is procedural.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local N = require(RS.Shared.Npcs)
local Kit = require(script.Parent.Kit)

local Tracks = require(RS.Shared.BossTracks)
local Glow = require(script.Parent.Glow)
local Impact = require(script.Parent.Impact)
local Moves = require(script.Parent.BossMoves)
local UIS = game:GetService("UserInputService")
local P = { live = {} }
local folder = Instance.new("Folder")
folder.Name = "Puppets"
folder.Parent = workspace
P.folder = folder
local rad = math.rad

local function build(key: string)
	local model = Kit.Assets[key]:Clone()
	local center, size = model:GetBoundingBox()
	-- the mini bosses are animated from the ground they stand on, everyone else from the middle
	local grounded = Tracks[key:sub(3, 3) .. key:sub(4):lower() .. "_Idle"] ~= nil or key == "Z_DEADAIR"
	local inv = (grounded and model:GetPivot() or center):Inverse()
	local rig = { model = model, size = size, limbs = {}, parts = {}, offsets = {}, limbOf = {} }
	for _, limb in model:GetChildren() do
		limb.WorldPivot = CFrame.new()
		local cf, s = limb:GetBoundingBox()
		local c = (inv * cf).Position
		local kind = limb.Name
		local joint
		if kind:find("arm") or kind:find("leg") then
			-- meshes disagree about which side is left, so go by position
			kind = (kind:find("arm") and "arm" or "leg") .. (c.X < 0 and "L" or "R")
			joint = c + Vector3.new(0, s.Y * 0.4, 0)
			-- a crawler lies flat: arms join at their back end, legs at their front end
			if key == "Z_CRAWLER" then joint = c + Vector3.new(0, 0, s.Z * (kind:find("arm") and 0.4 or -0.4)) end
		elseif kind == "head" then
			joint = c - Vector3.new(0, s.Y * 0.4, 0)
		else
			kind, joint = "torso", c - Vector3.new(0, s.Y * 0.5, 0)
		end
		if grounded then -- their meshes say which side they are
			local piece = limb:FindFirstChildWhichIsA("BasePart", true).Name:match("_(%a+)$")
			kind = piece or kind
		end
		rig.limbs[kind] = { joint = CFrame.new(joint), back = CFrame.new(-joint) }
		for _, d in limb:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, true
				d:SetAttribute("Limb", kind)
				table.insert(rig.parts, d)
				if kind == "torso" then rig.belly, rig.bellySize = d, d.Size end
				table.insert(rig.offsets, inv * d.CFrame)
				table.insert(rig.limbOf, kind)
			end
		end
	end
	return rig
end

local function pose(rig, base: CFrame, angles, parts, frames)
	local at = {}
	for kind, limb in rig.limbs do
		local a = angles[kind]
		at[kind] = a and base * limb.joint * a * limb.back or base
	end
	for i, p in rig.parts do
		table.insert(parts, p)
		table.insert(frames, at[rig.limbOf[i]] * rig.offsets[i])
	end
end

-- MINI BOSSES play their own clips: standing, walking, one attack each and a stagger
local CLIPS = { jackknuckle = "Jackknuckle", belladonna = "Belladonna", wreckmaster = "Wreckmaster", deadair = "DeadAir", kiln = "Kiln" }
local function titanPose(p, base: CFrame, now: number, dt: number, parts, frames)
	local name = CLIPS[p.kind]
	local idle, walk = Tracks[name .. "_Idle"], Tracks[name .. "_Walk"]
	p.stride = (p.stride or 0) + dt * math.clamp(p.speed / p.def.speed, 0.4, 1.7)
	local going = p.speed > 1.2 and 1 or 0
	p.going = (p.going or 0) + (going - (p.going or 0)) * math.min(1, dt * 7)
	local act = p.root:GetAttribute("Act")
	local clip, t, w = nil, 0, 0
	local move, body
	if act then
		local what, from = act:match("^(%a+)|(.+)$")
		clip, t = Tracks[name .. "_" .. what], workspace:GetServerTimeNow() - tonumber(from)
		if clip then w = math.clamp(math.min(t * 9, (clip.long + 0.25 - t) * 4), 0, 1)
		else
			local m = Moves[what]
			local k = m and Moves.weight(m, t) or 0
			if k > 0 then
				move, body = m.at(t)
				for limb, a in move do move[limb] = CFrame.identity:Lerp(a, k) end
				base *= CFrame.identity:Lerp(body, k)
				p.going *= 1 - k
			end
		end
	end
	-- an ordinary blow: both arms go up, then come down
	local s = (now - p.swing) / 0.6
	local lift = s < 0.45 and s / 0.45 * 95 or s < 1 and 95 - (s - 0.45) / 0.55 * 95 or 0
	local at = {}
	for limb in p.rig.limbs do
		local c = Tracks.at(idle, limb, (now + p.born) % idle.long)
		if p.going > 0.01 then c = c:Lerp(Tracks.at(walk, limb, p.stride % walk.long), p.going) end
		if w > 0 then c = c:Lerp(Tracks.at(clip, limb, t), w) end
		at[limb] = c
	end
	for i, part in p.rig.parts do
		local limb = p.rig.limbOf[i]
		local root = base
		if lift > 0 and w < 0.5 and (limb == "armL" or limb == "armR") then
			local l = p.rig.limbs[limb]
			root = base * l.joint * CFrame.Angles(rad(lift), 0, 0) * l.back
		end
		if move and move[limb] then
			local l = p.rig.limbs[limb]
			root = base * l.joint * move[limb] * l.back
		end
		table.insert(parts, part)
		table.insert(frames, root * p.rig.offsets[i] * at[limb])
	end
end

local function tag(rig, text, color, root)
	local k = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 640, 0.62, 1) -- smaller on a phone
	local b = Kit.make("BillboardGui", { Size = UDim2.fromOffset(200 * k, 44 * k), StudsOffsetWorldSpace = Vector3.new(0, rig.size.Y + 1.25, 0), MaxDistance = 70, Parent = rig.model, Adornee = root })
	local plate = Kit.make("Frame", { AnchorPoint = Vector2.new(0.5,0), Position = UDim2.fromScale(0.5,0), Size = UDim2.fromOffset(178,43), BackgroundColor3 = Color3.fromRGB(35,26,22), BackgroundTransparency = 0.2, Round = 9, Parent = b })
	Kit.make("UIScale", { Scale = k, Parent = plate })
	local name = Kit.make("TextLabel", { Size = UDim2.new(1, 0, 0, 22), Font = Kit.head, TextSize = 18, Text = text, TextColor3 = color, Outline = 2, Parent = plate })
	local sub = Kit.make("TextLabel", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 21), TextSize = 14, Outline = 1.5, Parent = plate })
	return b, name, sub
end

local function addZombie(root)
	local kind = root:GetAttribute("Kind")
	local def = C.Zombies[kind]
	local look = def.look or kind
	local rig = build("Z_" .. (def.model or look:upper()))
	if look == "shadow" then Glow.shadow(rig.model) end
	-- in the ruins every zombie has a red line round it that shows through walls (P.outline below decides which)
	local ruin
	if root:GetAttribute("Ruin") then
		ruin = Instance.new("Highlight")
		ruin.FillColor, ruin.FillTransparency = def.tint or Color3.new(1, 0, 0), def.tint and not def.plain and 0.78 or 1
		ruin.OutlineColor, ruin.OutlineTransparency, ruin.DepthMode, ruin.Enabled = Color3.fromRGB(255, 34, 34), 0, Enum.HighlightDepthMode.AlwaysOnTop, false
		ruin.Parent = rig.model
	end
	if def.tint and not def.plain and not ruin then
		local glow = Instance.new("Highlight")
		glow.Enabled = false
		ruin = glow
		glow.FillColor, glow.OutlineColor, glow.FillTransparency, glow.OutlineTransparency = def.tint, def.tint, def.rare and 0.35 or 0.62, def.rare and 0 or 0.7
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = rig.model
	end
	if def.armor then
		-- a soldier's helmet and vest, which move with the body
		local function wear(limb, size, cf, shape)
			local p = Instance.new("Part")
			p.Size, p.Color, p.Material = size, Color3.fromRGB(74, 84, 58), Enum.Material.Metal
			if shape then p.Shape = shape end
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, true
			p:SetAttribute("Limb", limb)
			p.Parent = rig.model
			table.insert(rig.parts, p)
			table.insert(rig.offsets, cf)
			table.insert(rig.limbOf, limb)
		end
		local hw, ht = Vector3.one, Vector3.one
		for i, limb in rig.limbOf do
			if limb == "head" then hw = rig.parts[i].Size wear("head", Vector3.one * math.max(hw.X, hw.Z) * 1.12, rig.offsets[i] * CFrame.new(0, hw.Y * 0.24, 0), Enum.PartType.Ball) break end
		end
		for i, limb in rig.limbOf do
			if limb == "torso" then ht = rig.parts[i].Size wear("torso", ht * Vector3.new(1.06, 0.62, 1.1), rig.offsets[i] * CFrame.new(0, ht.Y * 0.08, 0)) break end
		end
	end
	-- hardened: red sparks, and a red glow while there are not too many (the engine draws only so many outlines)
	if root:GetAttribute("Hard") then
		local red = Color3.fromRGB(255, 58, 40)
		Glow.wear(rig.belly or rig.parts[1], red, 9, 0.7)
		if not ruin then
			local glow = Instance.new("Highlight")
			glow.Enabled = false
			ruin = glow
			glow.FillColor, glow.OutlineColor, glow.FillTransparency, glow.OutlineTransparency, glow.DepthMode = red, red, 0.72, 0.15, Enum.HighlightDepthMode.Occluded
			glow.Parent = rig.model
		end
	end
	if root:GetAttribute("Elite") then
		local gold = Color3.fromRGB(255, 196, 70)
		Glow.wear(rig.belly or rig.parts[1], gold, 16, 1.2)
		local name = Kit.make("BillboardGui", { Size = UDim2.fromScale(20, 2.2), StudsOffsetWorldSpace = Vector3.new(0, rig.size.Y + 2.6, 0), MaxDistance = 260, Parent = rig.model, Adornee = root })
		Kit.make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "Wandering Elite", TextScaled = true, Font = Kit.head, TextColor3 = gold, Outline = 2.5, Parent = name })
	end
	if def.boss then Glow.wear(rig.belly or rig.parts[1], def.tint or Color3.fromRGB(255, 150, 60), 7, 1) end
	root:GetAttributeChangedSignal("Rage"):Connect(function()
		local hot = Color3.fromRGB(255, 70, 40)
		Glow.wear(rig.belly or rig.parts[1], hot, 26, 1.3)
		if ruin then ruin.FillColor, ruin.FillTransparency = hot, 0.8 return end
		local glow = Instance.new("Highlight")
		ruin = glow
		if P.live[root] then P.live[root].ruin = glow end
		glow.FillColor, glow.OutlineColor, glow.FillTransparency, glow.OutlineTransparency, glow.DepthMode = hot, hot, 0.82, 0.2, Enum.HighlightDepthMode.Occluded
		glow.Parent = rig.model
	end)
	local z = { root = root, rig = rig, ruin = ruin, kind = look, def = def, cf = root.CFrame, phase = math.random() * 6, born = os.clock(), swing = -9, flinch = 0, speed = 0, zombie = true }
	rig.model:SetAttribute("Id", tonumber(root.Name))
	rig.model.Name = root.Name
	local bar = Kit.make("BillboardGui", { Size = UDim2.fromScale(z.def.boss and 9 or 3.4, z.def.boss and 0.7 or 0.36), StudsOffsetWorldSpace = Vector3.new(0, rig.size.Y + 0.9, 0), MaxDistance = 240, Enabled = false, Parent = rig.model, Adornee = root })
	local back = Kit.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.color.bg, Parent = bar })
	local fill = Kit.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.color.bad, Parent = back })
	if def.mini then
		bar.Enabled = true
		local name = Kit.make("BillboardGui", { Size = UDim2.fromScale(20, 2.4), StudsOffsetWorldSpace = Vector3.new(0, rig.size.Y + 2.8, 0), MaxDistance = 240, Parent = rig.model, Adornee = root })
		Kit.make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = def.name, TextScaled = true, Font = Kit.head, TextColor3 = def.tint, Outline = 2.5, Parent = name })
	end
	root:GetAttributeChangedSignal("HP"):Connect(function()
		local hp = root:GetAttribute("HP")
		bar.Enabled = hp > 0
		fill.Size = UDim2.fromScale(hp, 1)
		z.flinch = 1
		-- anything that hurts it draws blood: turrets, blasts, crate weapons and other players' shots. Your own shots already did
		local now = os.clock()
		if hp > 0 and not z.died and not def.prop and now - (z.bled or 0) > 0.3 then
			z.bled = now
			local out = Vector3.new(math.random() - 0.5, 0.3, math.random() - 0.5)
			Glow.blood(z.cf.Position + Vector3.new(0, rig.size.Y * 0.55, 0), out.Unit, 1)
		end
	end)
	-- frost, poison or roots, so players can see what their turrets do to it
	local worn
	local function mood()
		local m = root:GetAttribute("Mood")
		if worn then worn.Enabled = false game:GetService("Debris"):AddItem(worn, 1) worn = nil end
		if m and not z.died then worn = Glow.wear(rig.parts[1], m == "s" and Color3.fromRGB(120, 205, 255) or m == "b" and Color3.fromRGB(170, 235, 70) or Color3.fromRGB(190, 130, 70), 9, 0.9) end
	end
	root:GetAttributeChangedSignal("Mood"):Connect(mood)
	mood()
	root:GetAttributeChangedSignal("Swing"):Connect(function()
		z.swing = os.clock()
		if look == "giant" then
			task.delay(0.3, function()
				if z.died or not root.Parent then return end
				local pos = root.Position + z.cf.LookVector * 5
				Glow.shake(0.36, pos, 58)
				Glow.shock(pos + Vector3.yAxis * 0.3, 1, 9, Color3.fromRGB(235,179,110), 0.42, Vector3.yAxis)
				Glow.emit(pos, 12, { tex="smoke", color=Color3.fromRGB(162,137,112), solid=true, size={1,4}, speed={4,10}, life={0.28,0.58} })
				Kit.sound("thud", pos, 0.55)
			end)
		end
		if math.random() < 0.3 then Kit.sound("zombie", root.Position, z.def.boss and 0.6 or look == "giant" and 0.75 or look == "runner" and 1.25 or 1) end
	end)
	root:GetAttributeChangedSignal("Fuse"):Connect(function()
		z.fuse, z.fuseTime = os.clock(), root:GetAttribute("Fuse")
		local hot = Instance.new("Highlight")
		hot.FillColor, hot.OutlineColor, hot.FillTransparency = Color3.fromRGB(255, 80, 40), Color3.fromRGB(255, 220, 90), 1
		hot.DepthMode = Enum.HighlightDepthMode.Occluded
		hot.Parent = rig.model
		z.hot = hot
	end)
	root:GetAttributeChangedSignal("Dead"):Connect(function()
		z.died = os.clock()
		if worn then worn.Enabled = false end
		if ruin then ruin:Destroy() z.ruin = nil end
		z.swallowed = root:GetAttribute("SwallowedAt")
		bar.Enabled = false
		for _, p in rig.parts do p.CanQuery = false end
		if not z.swallowed then
			if not z.def.prop then Impact.killed(z) end
			Glow.blood(z.cf.Position + Vector3.new(0, rig.size.Y * 0.6, 0), Vector3.new(math.random() - 0.5, 0.8, math.random() - 0.5).Unit, z.def.boss and 6 or 3)
			task.delay(0.35, function() Glow.pool(z.cf.Position, math.clamp(rig.size.X * 1.3, 3.5, 9)) end)
		end
		Kit.sound("thud", root.Position, z.def.boss and 0.5 or 1.2)
	end)
	rig.model.Parent = folder
	P.live[root] = z
end

-- now and then one of the zombies nearby moans, from where it stands
task.spawn(function()
	while true do
		task.wait(1.2 + math.random() * 1.8)
		local eye, near = workspace.CurrentCamera.CFrame.Position, {}
		for _, z in P.live do if z.zombie and not z.died and not z.def.prop and (z.cf.Position - eye).Magnitude < 130 then table.insert(near, z) end end
		local z = near[math.random(math.max(1, #near))]
		if z then Kit.sound("zombie", z.cf.Position + Vector3.new(0, 4, 0), z.def.boss and 0.6 or z.kind == "giant" and 0.75 or z.kind == "runner" and 1.25 or 1) end
	end
end)

-- The engine draws only so many outlines, fewer on a phone, so the nearest ones get them.
local FAR = 260
task.spawn(function()
	while true do
		task.wait(0.3)
		local eye, near = workspace.CurrentCamera.CFrame.Position, {}
		for _, z in P.live do
			if z.ruin then
				local d = (z.cf.Position - eye).Magnitude
				if d < FAR then table.insert(near, { z.ruin, (z.def.mini or z.def.boss) and d - 1000 or d }) else z.ruin.Enabled = false end
			end
		end
		table.sort(near, function(a, b) return a[2] < b[2] end)
		local most = UIS.PreferredInput == Enum.PreferredInput.Touch and 4 or Glow.detail < 0.5 and 5 or 10
		for i, q in near do q[1].Enabled = i <= most end
	end
end)

local function addNpc(root)
	local id = root:GetAttribute("Npc")
	-- people who are not in N.List (a trader, a survivor, someone walking through town) say who they are themselves
	local d = N.List[id] or { asset = root:GetAttribute("Asset") or "NPC_PELL", name = root:GetAttribute("Label") or "", role = root:GetAttribute("Role") or "", guide = true }
	local rig = build(d.asset)
	local dye = root:GetAttribute("Tint")
	local function paint()
		dye = root:GetAttribute("Tint")
		if dye then for _, o in rig.model:GetDescendants() do if o:IsA("BasePart") and not o.Name:find("head") then o.Color = dye end end end
	end
	paint()
	root:GetAttributeChangedSignal("Tint"):Connect(paint)
	rig.model.Name = id
	local b, _, sub = tag(rig, d.name, Kit.color.gold, root)
	local function hearts()
		local h = d.guide and 0 or C.hearts(Kit.profile and Kit.profile.friends[id] or 0)
		sub.Text = d.role .. (h > 0 and "  \u{2665}" .. h or "")
	end
	hearts()
	root:GetAttributeChangedSignal("Role"):Connect(function() sub.Text = root:GetAttribute("Role") end)
	P.live[root] = { root = root, rig = rig, cf = root.CFrame, phase = math.random() * 6, speed = 0, born = 0, npc = id, tag = b, hearts = hearts, look = 0, wave = -9 }
	rig.model.Parent = folder
end

function P.refreshHearts() for _, p in P.live do if p.hearts then p.hearts() end end end

local function remove(root)
	local p = P.live[root]
	if not p then return end
	P.live[root] = nil
	p.rig.model:Destroy()
end

-- Throws the zombies around a blast: the living hop, and those that die from it fly.
function P.blast(pos: Vector3, r: number, power: number)
	for _, z in P.live do
		if z.zombie and not z.def.boss then
			local gap = z.cf.Position - pos
			local d = (gap * Vector3.new(1, 0, 1)).Magnitude
			if d < r and (not z.died or os.clock() - z.died < 0.2) then
				local n = power * (1 - 0.5 * d / r)
				local out = d > 0.3 and (gap * Vector3.new(1, 0, 1)).Unit or Vector3.xAxis
				z.fling = { at = os.clock(), v = out * n * 0.7 + Vector3.new(0, n * 0.75, 0), spin = (math.random() - 0.5) * n * 0.25 }
				z.float, z.flinch = math.max(z.float or 0, math.min(2.4, n * 0.06)), 1.6
			end
		end
	end
end

-- Flat on its belly: the arms take turns reaching and pulling, the legs drag behind.
local function crawlAngles(z, now)
	local s = math.sin(z.phase * 1.3)
	local walk = math.clamp(z.speed / 7, 0, 1.3)
	local t = (now - z.swing) / 0.6
	local hit = t < 0.45 and t / 0.45 or t < 1 and 1 - (t - 0.45) / 0.55 or 0
	local drop = t >= 0.45 and t < 1
	return {
		torso = CFrame.Angles(0, rad(s * 7 * walk), rad(s * 5 * walk)),
		head = CFrame.Angles(rad(8 + math.sin(z.phase * 0.6) * 6 + z.flinch * 16 + hit * 14), rad(-s * 8 * walk), rad(math.sin(z.phase * 0.7) * 8)),
		armL = CFrame.Angles(rad(math.max(0, s) * 26 * walk + hit * 62), rad(s * 12 * walk), 0) * CFrame.new(0, 0, s * 0.45 * walk),
		armR = CFrame.Angles(rad(math.max(0, -s) * 26 * walk + hit * 62), rad(s * 12 * walk), 0) * CFrame.new(0, 0, -s * 0.45 * walk),
		legL = CFrame.Angles(0, rad(-s * 15 * walk), 0), legR = CFrame.Angles(0, rad(-s * 15 * walk + 4), 0),
	}, hit * (drop and -4 or 14) + z.flinch * 8, 0
end

local function zombieAngles(z, now)
	if z.kind == "crawler" then return crawlAngles(z, now) end
	local def, s = z.def, math.sin(z.phase)
	local walk = math.clamp(z.speed / 7, 0, 1.3)
	local t = (now - z.swing) / 0.6
	local arm = z.kind == "runner" and 35 or z.kind == "shadow" and -38 or z.kind == "bloater" and 40 or z.kind == "giant" and 14 or z.kind == "king" and 15 or 78
	local L, R = arm + s * 14 * walk, arm - s * 14 * walk
	local lean = z.kind == "shadow" and -14 - 14 * walk or z.kind == "runner" and -24 or -8
	if t < 1 then
		-- wind up over the head, then slam down
		local lift = t < 0.45 and t / 0.45 or 1 - (t - 0.45) / 0.55
		local up = t < 0.45 and arm + (150 - arm) * lift or 30 + 120 * lift
		L, R = up, z.kind == "walker" and arm or up
		lean -= (t > 0.45 and 16 or -8) * lift
	end
	local twist, nod = 0, 0
	if z.root:GetAttribute("AtTree") then
		-- hammering on the Heart Tree: every kind has its own way
		local n = (z.root:GetAttribute("Swing") or 0) % 2 == 0 and 1 or -1
		local hit = t < 0.45 and t / 0.45 or t < 1 and 1 - (t - 0.45) / 0.55 or 0 -- up, then down hard
		local drop = t >= 0.45 and t < 1
		if z.kind == "runner" or z.kind == "shadow" then
			L, R = 95 + math.sin(now * 17 + z.born) * 42, 95 - math.sin(now * 17 + z.born) * 42
			lean, twist, nod = -20, math.sin(now * 8.5) * 9, math.sin(now * 11) * 12
		elseif z.kind == "spitter" then
			L, R = 30 - hit * 60, 30 - hit * 60
			lean, nod = hit * (drop and -22 or 20), hit * (drop and -20 or 34)
		elseif z.kind == "walker" then
			local high, low = 72 + hit * 92, 72 - hit * 20
			L, R = n == 1 and high or low, n == 1 and low or high
			lean, twist = -6 - (drop and hit * 16 or 0), n * hit * 16
		else
			L, R = 40 + hit * 130, 40 + hit * 130
			lean = hit * (drop and -26 or 16)
		end
	end
	lean += z.flinch * 16
	return {
		torso = CFrame.Angles(0, rad(twist), rad(s * 4 * walk)),
		head = CFrame.Angles(rad(math.sin(z.phase * 0.5) * 8 + z.flinch * 20 + nod), 0, rad(math.sin(z.phase * 0.7) * 12)),
		armL = CFrame.Angles(rad(L), 0, rad(-4)), armR = CFrame.Angles(rad(R), 0, rad(4)),
		legL = CFrame.Angles(rad(-s * 34 * walk), 0, 0), legR = CFrame.Angles(rad(s * 34 * walk), 0, 0),
	}, lean, math.abs(s) * 0.22 * walk
end

local function npcAngles(n, now, camPos)
	local s = math.sin(n.phase)
	local walk = math.clamp(n.speed / 6, 0, 1)
	local breathe = math.sin(now * 1.8 + n.phase)
	local to = n.cf:PointToObjectSpace(camPos)
	local close = to.Magnitude < 18
	local yaw = close and math.clamp(math.atan2(-to.X, -to.Z), -1.1, 1.1) or 0
	n.look += (yaw - n.look) * 0.12
	if close and not n.greeted then n.greeted, n.wave = true, now elseif to.Magnitude > 40 then n.greeted = false end
	local wt = now - n.wave
	local idle = (1-walk) * (wt > 2 and 1 or 0)
	local gesture = idle * math.max(0, math.sin(now * 0.93 + n.phase))^4
	local nod = ({marla=5,bram=-3,juniper=8,wren=7,osric=12,pell=-6,sorrel=6})[n.npc] or 0
	local tilt = ({marla=6,bram=-4,juniper=-8,wren=-6,osric=3,pell=9,sorrel=-5})[n.npc] or 0
	local wave = wt < 1.8 and CFrame.Angles(0, 0, rad(-150 + math.sin(wt * 14) * 18) * math.min(1, wt * 5, (1.8 - wt) * 5)) or nil
	return {
		head = CFrame.Angles(rad(breathe * 2 + nod * gesture), n.look, rad(tilt * gesture)),
		torso = CFrame.Angles(0, 0, rad(breathe * 0.8)),
		armL = CFrame.Angles(rad(s * 30 * walk + gesture * (n.npc == "bram" and 32 or 8)), 0, rad(-3 - breathe * 2 - gesture * 5)),
		armR = wave and wave:Inverse() or CFrame.Angles(rad(-s * 30 * walk), 0, rad(3 + breathe * 2)),
		legL = CFrame.Angles(rad(-s * 30 * walk), 0, 0), legR = CFrame.Angles(rad(s * 30 * walk), 0, 0),
	}, 0, math.abs(s) * 0.12 * walk
end

function P.start()
	local zf, nf = workspace:WaitForChild("Zombies"), workspace:WaitForChild("Npcs")
	zf.ChildAdded:Connect(addZombie)
	zf.ChildRemoved:Connect(remove)
	nf.ChildAdded:Connect(addNpc)
	nf.ChildRemoved:Connect(remove)
	for _, r in zf:GetChildren() do addZombie(r) end
	for _, r in nf:GetChildren() do addNpc(r) end
	RunService.PreRender:Connect(function(dt)
		local now = os.clock()
		local cam = workspace.CurrentCamera.CFrame.Position
		local parts, frames = {}, {}
		local night = Kit.night()
		for root, p in P.live do
			local target = root.CFrame
			local far = (target.Position - cam).Magnitude
			local old = p.cf.Position
			local jump = (target.Position - old).Magnitude > 25
			p.cf = jump and target or p.cf:Lerp(target, 1 - math.exp(-dt * 10))
			local v = ((p.cf.Position - old) * Vector3.new(1, 0, 1)).Magnitude / math.max(dt, 1e-3)
			if not jump then p.speed += (v - p.speed) * 0.15 end
			p.phase += dt * (1.5 + p.speed * (p.zombie and 7 / p.rig.size.Y or 1) * 0.9)
			if p.zombie then p.flinch = math.max(0, p.flinch - dt * 6) end
			if p.zombie and not p.died and not jump and far < 90 then
				if (p.kind == "giant" or p.def.mini) and p.speed > 3 then
					local step=math.floor(p.phase/math.pi)
					if p.step and step~=p.step and now>(p.nextStep or 0) then
						p.nextStep=now+0.32
						local foot=p.cf:PointToWorldSpace(Vector3.new(step%2==0 and 1.4 or -1.4,0.24,-1))
						Kit.sound("thud",foot,0.62)
						Glow.shake(0.13,foot,42)
						Glow.emit(foot,3,{tex="smoke",color=Color3.fromRGB(143,129,107),solid=true,speed={0.6,2.5},size={0.7,2.4},life={0.23,0.45}})
					end
					p.step=step
				elseif p.kind=="shadow" and p.speed>13 and not Glow.lowParticles and now>(p.nextTrace or 0) then
					p.nextTrace=now+0.14
					Glow.emit(p.cf.Position+Vector3.yAxis*2.8,2,{tex="streak",color=Color3.fromRGB(197,25,56),dir=-p.cf.LookVector,speed={6,10},long=1,spread=12,size={0.42,0},life={0.12,0.22}})
				end
			end
			local hidden = p.npc and night
			if p.npc and p.hidden ~= hidden then
				p.hidden = hidden
				p.rig.model.Parent = if hidden then nil else folder
			end
			if (far < 420 or not p.placed) and not hidden then
				p.placed = true -- pose everyone once, even far away, so nobody is left at the model's origin
				local angles, lean, bob
				if p.zombie and p.def.mini then angles, lean, bob = nil, p.flinch * 1.5, 0
				elseif p.zombie then angles, lean, bob = zombieAngles(p, now) else angles, lean, bob = npcAngles(p, now, cam) end
				local half = p.rig.size.Y / 2
				if p.fuse then
					-- a bloater about to burst swells, shakes and glows faster and faster
					local k = math.min(1, (now - p.fuse) / p.fuseTime)
					p.rig.belly.Size = p.rig.bellySize * (1 + 0.35 * k + 0.05 * math.sin(now * 45) * k)
					p.hot.FillTransparency = 0.75 - 0.55 * k * (0.5 + 0.5 * math.sin((now - p.fuse) * (14 + 26 * k)))
					lean += math.sin(now * 50) * 3 * k
				end
				local rise = p.zombie and math.min(0, (now - p.born) / 0.9 - 1) * p.rig.size.Y or 0
				local base = p.cf * CFrame.new(0, bob + rise, 0) * CFrame.Angles(rad(lean), 0, rad(-(p.hitSide or 0) * (p.flinch or 0)))
				if p.zombie then
					-- lifted by a dark star or a blast. floatTo has to be set again every frame
					local to = p.floatTo or 0
					p.floatTo = nil
					p.float = (p.float or 0) + (to - (p.float or 0)) * math.min(1, dt * (to > 0 and 6 or 9))
					if p.float > 0.05 then
						local k = math.min(1, p.float / 4)
						base = p.cf * CFrame.new(0, p.float + half, 0) * CFrame.Angles(math.sin(now * 4 + p.born) * 0.7 * k, math.sin(now * 2.3 + p.born) * 1.2 * k, math.cos(now * 3.1 + p.born) * 0.7 * k) * CFrame.new(0, -half, 0)
					end
				end
				if p.died and p.swallowed then
					local fraction=math.clamp((now-p.died)/0.44,0,1)
					local from=p.cf.Position+Vector3.yAxis*half
					local center=from:Lerp(p.swallowed,fraction)+Vector3.yAxis*math.sin(fraction*math.pi)
					base=CFrame.new(center)*p.cf.Rotation*CFrame.Angles(rad(-85*fraction),0,0)*CFrame.new(0,-half,0)
					for _,piece in p.rig.parts do piece.LocalTransparencyModifier=math.clamp((fraction-0.48)*2,0,1) end
				elseif p.died and p.fling and p.died - p.fling.at < 0.5 then
					-- blown off its feet
					local t, f = now - p.died, p.fling
					local y = math.max(0, f.v.Y * t - 34 * t * t)
					local air = math.min(t, f.v.Y / 34)
					base = CFrame.new(f.v.X * air, y + 0.5 - math.max(0, t - 1.3) * 3, f.v.Z * air) * p.cf * CFrame.Angles(math.rad(88) * math.min(1, t / 0.4), 0, 0) * CFrame.new(0, 0, 0) * CFrame.Angles(0, f.spin * air * 3, 0)
				elseif p.died then
					local t = now - p.died
					local fall = math.min(1, t / 0.45)
					base = p.cf * CFrame.new(0, 0.5 * fall - math.max(0, t - 1.1) * 3, 0) * CFrame.Angles(rad(88 * fall * fall), 0, rad(8 * fall))
				end
				-- the big bosses play the same attack moves over their walk
				local act = p.zombie and angles and p.def.moves and not p.died and p.root:GetAttribute("Act")
				if act then
					local what, from = act:match("^(%a+)|(.+)$")
					local m, t = Moves[what], workspace:GetServerTimeNow() - tonumber(from)
					local k = m and Moves.weight(m, t) or 0
					if k > 0 then
						local limbs, body = m.at(t)
						for limb, a in limbs do angles[limb] = (angles[limb] or CFrame.identity):Lerp(a, k) end
						base *= CFrame.identity:Lerp(body, k)
					end
				end
				if angles then pose(p.rig, base * CFrame.new(0, half, 0), angles, parts, frames) else titanPose(p, base, now, dt, parts, frames) end
			end
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return P
