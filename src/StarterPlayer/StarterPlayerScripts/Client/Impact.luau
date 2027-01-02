-- Weight for every weapon: tracers, what a bullet does to a wall, bodies thrown by the shot that killed them, scorched ground.
-- Everything is made of Glow's pieces, so it gets lighter on slow machines and with the "fewer particles" setting.
local Kit = require(script.Parent.Kit)
local G = require(script.Parent.Glow)
local V, rgb = Vector3.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local I = {}

local bin = Instance.new("Folder")
bin.Name = "Impact"
bin.Parent = workspace.CurrentCamera -- bullets already pass through what hangs on the camera
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() bin.Parent = workspace.CurrentCamera end)
local function eye() return workspace.CurrentCamera.CFrame.Position end
local function few() return G.lowParticles or G.detail < 0.5 end

-- PICTURES LYING ON THINGS -----------------------------------------------------------
-- a flat picture on a wall or the ground. The oldest goes when there are too many
local marks = {}
local function mark(at: Vector3, normal: Vector3, size: number, piece: string, color: Color3, clear: number, life: number, bright: number?, most: number)
	if #marks >= most then
		local old = table.remove(marks, 1)
		if old.Parent then old:Destroy() end
	end
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.Size = V(size, size, 0.05)
	p.CFrame = CFrame.lookAlong(at + normal * (0.05 + math.random() * 0.05), normal, math.abs(normal.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis) * CFrame.Angles(0, 0, math.random() * 6.28)
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.MaxDistance = Enum.NormalId.Front, bright and 0 or 1, bright or 1, Vector2.new(128, 128), 160
	local art = G.art(piece, { Size = UDim2.fromScale(1, 1), ImageColor3 = color, ImageTransparency = clear, Parent = g })
	g.Parent, p.Parent = p, bin
	table.insert(marks, p)
	local fade = math.min(life * 0.5, 1.5)
	task.delay(life - fade, function()
		if not p.Parent then return end
		Kit.tween(art, fade, { ImageTransparency = 1 }).Completed:Once(function()
			local i = table.find(marks, p)
			if i then table.remove(marks, i) end
			p:Destroy()
		end)
	end)
	return p
end
-- burned ground with a glowing rim that cools down first
function I.scorch(at: Vector3, r: number, color: Color3, life: number?)
	if (at - eye()).Magnitude > 170 then return end
	local params = RaycastParams.new()
	local skip = { workspace.CurrentCamera }
	for _, name in { "Fx", "Puppets", "Glow", "Zombies" } do local q = workspace:FindFirstChild(name) if q then table.insert(skip, q) end end
	for _, plr in game:GetService("Players"):GetPlayers() do if plr.Character then table.insert(skip, plr.Character) end end
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(at + V(0, 2, 0), V(0, -16, 0), params)
	if not hit then return end
	local most = few() and 14 or 34
	mark(hit.Position, hit.Normal, r * 2.4, "soft_glow", rgb(10, 8, 8), 0.12, life or 7, nil, most)
	if not few() then mark(hit.Position + hit.Normal * 0.05, hit.Normal, r * 2, "bh_streaks", color, 0.15, 1.6, 2.2, most) end
end

-- BULLET HOLES: 24 small pictures that are used in turn, so a long burst makes nothing new
local holes, lastHole = {}, 0
local function hole(at: Vector3, normal: Vector3, size: number)
	if few() then return end
	lastHole = lastHole % 24 + 1
	local h = holes[lastHole]
	if not h then
		h = { p = Instance.new("Part"), d = Instance.new("Decal") }
		h.p.Anchored, h.p.CanCollide, h.p.CanQuery, h.p.CanTouch, h.p.CastShadow, h.p.Transparency = true, false, false, false, false, 1
		h.d.Face, h.d.Texture, h.d.Color3, h.d.Parent = Enum.NormalId.Front, G.tex.soft, rgb(12, 10, 10), h.p
		h.p.Parent = bin
		holes[lastHole] = h
	end
	h.p.Size = V(size, size, 0.05)
	h.p.CFrame = CFrame.lookAlong(at + normal * (0.01 + math.random() * 0.04), normal, math.abs(normal.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis) * CFrame.Angles(0, 0, math.random() * 6.28)
	h.d.Transparency, h.til = 0.05, os.clock() + 6
end

-- SHOTS -----------------------------------------------------------------------------
-- How each kind of gun fires. flash: size in studs. star: the long rays over it. cone and fan: streaks out of the barrel. hot: sparks.
-- smoke: at each shot, cloud: a thick one. heat: how soon the barrel smokes after a burst (from 0.35 on). light: how far it reaches. ring: pushed air.
-- width, tail: the tracer. every: only each second or third bullet of a fast gun has one. trail: smoke left along the way of the bullet
I.Guns = {
	pistol = { flash = 1.3, star = 0, cone = 2, hot = 3, smoke = 1, heat = 0.13, light = 11, bright = 2.4, width = 0.15, tail = 6, every = 1 },
	smg = { flash = 1.15, star = 0, cone = 2, hot = 2, smoke = 0.6, heat = 0.06, light = 10, bright = 2, width = 0.13, tail = 7, every = 3 },
	rifle = { flash = 1.55, star = 1.9, cone = 3, hot = 3, smoke = 0.8, heat = 0.075, light = 13, bright = 2.6, width = 0.17, tail = 10, every = 2 },
	shotgun = { flash = 2.5, star = 3, cone = 2, fan = 9, hot = 9, smoke = 2, cloud = 3, heat = 0.6, light = 18, bright = 4.5, width = 0.11, tail = 5, every = 1 },
	sniper = { flash = 2.2, star = 3.4, cone = 5, hot = 5, smoke = 2, cloud = 2, heat = 0.85, light = 18, bright = 4.5, width = 0.28, tail = 26, every = 1, ring = 2.6, trail = 0.3 },
	lmg = { flash = 1.9, star = 2.4, cone = 4, hot = 4, smoke = 1, heat = 0.04, light = 15, bright = 3, width = 0.22, tail = 12, every = 2 },
	launcher = { flash = 2.1, star = 0, cone = 0, hot = 5, smoke = 2, cloud = 5, heat = 0.7, light = 15, bright = 3, width = 0.42, tail = 9, every = 1, ring = 2, trail = 0.5 },
}
local function gunOf(d) return d.splash and I.Guns.launcher or d.class == "heavy" and I.Guns.lmg or I.Guns[d.class] or I.Guns.rifle end
local FIRE, EMBER = rgb(255, 190, 105), rgb(255, 120, 30)
local function clear(...: number) -- time, value, time, value ...
	local q, k = { ... }, {}
	for i = 1, #q, 2 do table.insert(k, NumberSequenceKeypoint.new(q[i], q[i + 1])) end
	return NumberSequence.new(k)
end
local THIN = clear(0, 1, 0.12, 0.66, 1, 1)
-- the flash pictures are one stud big here and sized by the gun
G.keep("flash", 4, { tex = "muzzle", color = FIRE, size = { 1, 1.3 }, wild = 0.18, life = { 0.045, 0.065 }, speed = { 0, 0.1 }, one = true })
G.keep("bloom", 4, { tex = "soft", color = FIRE, size = { 1, 1.5 }, life = { 0.05, 0.07 }, speed = { 0, 0.1 }, clear = clear(0, 0.35, 1, 1), one = true })
G.keep("star", 3, { tex = "flare", color = FIRE, size = { 0.7, 1.15 }, wild = 0.12, life = { 0.05, 0.07 }, speed = { 0, 0.1 }, one = true })
G.keep("cone", 4, { tex = "streak", color = WHITE, to = FIRE, dir = true, long = 1, size = { 0.7, 0.2 }, wild = 0.3, life = { 0.04, 0.09 }, speed = { 20, 52 }, spread = 9, drag = 6 })
G.keep("fan", 3, { tex = "streak", color = WHITE, to = EMBER, dir = true, long = 1, size = { 1, 0.25 }, wild = 0.4, life = { 0.06, 0.15 }, speed = { 34, 95 }, spread = 22, drag = 7 })
G.keep("hot", 5, { color = WHITE, to = EMBER, dir = true, size = { 0.2, 0 }, wild = 0.4, life = { 0.12, 0.36 }, speed = { 14, 54 }, spread = 19, drag = 4, fall = 26 })
G.keep("puff", 5, { tex = "smoke", color = rgb(158, 152, 146), solid = true, dir = true, size = { 0.25, 1.3 }, wild = 0.25, life = { 0.35, 0.8 }, speed = { 3, 10 }, spread = 20, drag = 3, fall = -2, clear = THIN })
G.keep("cloud", 3, { tex = "smoke", color = rgb(146, 140, 134), solid = true, dir = true, size = { 0.5, 2.7 }, wild = 0.25, life = { 0.6, 1.3 }, speed = { 4, 17 }, spread = 17, drag = 3.5, fall = -1.5, clear = THIN })
G.keep("wisp", 2, { tex = "smoke", color = rgb(176, 172, 168), solid = true, dir = true, size = { 0.1, 0.85 }, wild = 0.3, life = { 0.7, 1.4 }, speed = { 0.8, 1.8 }, spread = 12, drag = 0.6, fall = -1.2, clear = THIN })

-- The barrel smokes for a while after a long burst. nose says where its end is now, or nothing when the gun is gone
local heat, lastFired, nextWisp, hotNose = 0, 0, 0, nil
-- A gun goes off. aim (0 to 1) and nose are only given for the player's own gun, which also kicks the view
function I.fire(from: Vector3, dir: Vector3, d, aim: number?, nose: (() -> Vector3?)?)
	local far = (from - eye()).Magnitude
	if far > 260 then return end
	local g, recoil = gunOf(d), d.recoil or 1
	-- smaller when aiming, so the target stays in view, and bigger on others, who stand far away
	local s = (1 + math.clamp(recoil - 1, 0, 4) * 0.05) * (aim and 1 - aim * 0.35 or 1.35)
	local tint = d.color:Lerp(FIRE, 0.6)
	-- through a scope the gun itself is out of sight, and a flash would cover the whole picture
	local scoped = d.class == "sniper" and (aim or 0) > 0.82
	if not G.calm and not scoped then
		G.puff("flash", from, dir, 1, g.flash * s, tint:Lerp(WHITE, 0.35))
		G.puff("bloom", from, dir, 1, g.flash * s * 1.2, tint)
		if g.star > 0 and (aim or 0) < 0.5 and not few() then G.puff("star", from, dir, 1, g.star * s, tint:Lerp(WHITE, 0.4)) end
		if aim or far < 110 and not few() then G.glint(from + dir * 0.4, tint, g.light, g.bright, 0.07 + recoil * 0.01) end
	end
	if not scoped then
		G.puff("cone", from, dir, g.cone)
		if g.fan then G.puff("fan", from, dir, g.fan) end
		G.puff("hot", from, dir, g.hot)
		local thick = 1 - (aim or 0) * 0.6
		G.puff("puff", from, dir, g.smoke * thick)
		if g.cloud then G.puff("cloud", from, dir, g.cloud * thick) end
		if g.ring and far < 120 then G.wave(from + dir * 0.7, 0.2, g.ring, tint:Lerp(WHITE, 0.5), 0.2, dir, 0.3) end
	end
	if not aim then return end
	heat, lastFired, hotNose = math.min(1.5, heat + g.heat), os.clock(), nose
	G.shake(0.05 + math.min(1.1, 0.25 + recoil * 0.19) * 0.11)
	-- the strongest guns also widen the view for a moment, with a low thump
	if recoil >= 1.8 then
		local n = math.min(1, (recoil - 1.2) / 3.5)
		G.zoom(2 + n * 3)
		Kit.sound("thud", nil, 0.75 - n * 0.2)
	end
end

-- TRACERS: a bright head that really flies from the gun to where it lands, with a tail that fades. Also the smoke a heavy bullet leaves.
-- Each is two attachments and two beams, kept and used again
local spareLines, lines, made, rounds = {}, {}, 0, 0
local STREAK, HALO, HAZE = clear(0, 1, 0.6, 0.5, 0.92, 0, 1, 0), clear(0, 1, 0.6, 0.9, 1, 0.55), clear(0, 1, 0.08, 1, 0.2, 0.6, 1, 0.75)
local function line(from: Vector3, to: Vector3, color: Color3, width: number, haze: boolean)
	local q = table.remove(spareLines)
	if not q then
		if made >= 34 then return nil end
		made += 1
		q = { a = Instance.new("Attachment"), b = Instance.new("Attachment"), core = Instance.new("Beam"), halo = Instance.new("Beam") }
		for _, beam in { q.core, q.halo } do
			beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments, beam.Enabled, beam.LightInfluence = q.a, q.b, true, 1, false, 0
			beam.Parent = q.a
		end
		q.halo.LightEmission, q.halo.Brightness, q.halo.Transparency = 1, 1.5, HALO
		q.a.Parent, q.b.Parent = workspace.Terrain, workspace.Terrain
	end
	if q.haze ~= haze then
		q.haze, q.core.Transparency, q.core.LightEmission, q.core.Brightness = haze, haze and HAZE or STREAK, haze and 0.25 or 1, haze and 0.7 or 3.5
	end
	if q.color ~= color then
		q.color, q.core.Color, q.halo.Color = color, ColorSequence.new(color, haze and color or color:Lerp(WHITE, 0.8)), ColorSequence.new(color)
	end
	q.core.Width0, q.core.Width1 = haze and width or width * 0.2, width
	q.halo.Width0, q.halo.Width1 = width, width * 4.5
	q.width, q.born, q.from, q.way, q.far = width, os.clock(), from, (to - from).Unit, (to - from).Magnitude
	q.a.Position, q.b.Position = from, haze and to or from
	q.core.Enabled, q.halo.Enabled = true, not haze and width >= 0.16 and not few()
	table.insert(lines, q)
	return q
end
local SMOKE = rgb(196, 198, 200)
-- pellet: which one of a shotgun's blast this is
function I.tracer(from: Vector3, to: Vector3, d, pellet: number?)
	local far = (to - from).Magnitude
	if far < 8 or #lines >= (few() and 10 or 34) then return end
	local g = gunOf(d)
	if d.rate < 0.12 then
		rounds += 1
		if rounds % g.every ~= 0 then return end
	end
	if pellet and pellet > (few() and 3 or 6) then return end
	local q = line(from, to, d.color, g.width, false)
	if q then
		q.tail = math.min(far * 0.6, g.tail)
		q.speed = far / math.clamp(far / 1000, 0.045, 0.17)
	end
	if g.trail and not few() then line(from, to, SMOKE, g.trail, true) end
end

game:GetService("RunService").PreRender:Connect(function(dt)
	local now = os.clock()
	for i = #lines, 1, -1 do
		local q = lines[i]
		local age, over = now - q.born, false
		if q.haze then
			local left = 1 - age / 0.55
			over = left <= 0
			if not over then q.core.Width0, q.core.Width1 = q.width * left, q.width * left end
		else
			local s = q.tail * 0.5 + age * q.speed
			over = s - q.tail >= q.far
			if not over then q.a.Position, q.b.Position = q.from + q.way * math.max(0, s - q.tail), q.from + q.way * math.min(q.far, s) end
		end
		if over then
			q.core.Enabled, q.halo.Enabled = false, false
			table.remove(lines, i)
			table.insert(spareLines, q)
		end
	end
	for _, h in holes do
		if h.til then
			local left = h.til - now
			if left <= 0 then h.til, h.d.Transparency = nil, 1 elseif left < 1.2 then h.d.Transparency = 1 - 0.95 * left / 1.2 end
		end
	end
	if heat > 0 and now - lastFired > 0.15 then
		if heat > 0.35 and now > nextWisp then
			nextWisp = now + 0.07
			local at = hotNose and hotNose()
			if not at then heat = 0 elseif (at - eye()).Magnitude > 0.9 then G.puff("wisp", at, Vector3.yAxis, math.min(1, heat)) end
		end
		heat = math.max(0, heat - dt * 0.55)
	end
end)

-- WHAT A BULLET HITS ----------------------------------------------------------------
local M = Enum.Material
local METAL = { [M.Metal] = true, [M.DiamondPlate] = true, [M.CorrodedMetal] = true, [M.Foil] = true }
local WOOD = { [M.Wood] = true, [M.WoodPlanks] = true }
local GLASS = { [M.Glass] = true, [M.Ice] = true, [M.Glacier] = true }
local EARTH = { [M.Grass] = true, [M.Ground] = true, [M.Mud] = true, [M.Sand] = true, [M.Snow] = true }
local ROCKY = { [M.Rock] = true, [M.Slate] = true, [M.Basalt] = true, [M.Concrete] = true, [M.Asphalt] = true, [M.Pavement] = true, [M.Cobblestone] = true, [M.Brick] = true, [M.Limestone] = true, [M.Sandstone] = true, [M.CrackedLava] = true }
local BARK, GREY, SOIL = rgb(122, 92, 62), rgb(138, 132, 122), rgb(116, 98, 72)
-- what it is made of, its color, and whether a hole can show on it
local function matter(r: RaycastResult): (string, Color3, boolean)
	local m, part = r.Material, r.Instance
	if m == M.Water then return "water", WHITE, false end
	if part:IsA("Terrain") then
		if ROCKY[m] then return "stone", GREY, false end
		return "earth", SOIL, false
	end
	-- trees and rocks are stopped by an unseen shape, so a hole would hang in the air and its color means nothing
	local model = part:FindFirstAncestorOfClass("Model")
	local name = model and model.Name or ""
	if name:find("^NA?_") then
		if name:find("ROCK") or name:find("RUBBLE") then return "stone", GREY, false end
		if name:find("BUSH") then return "leaf", BARK, false end
		return "wood", BARK, false
	end
	local seen = part.Transparency < 0.9
	if METAL[m] then return "metal", part.Color, seen end
	if WOOD[m] then return "wood", part.Color, seen end
	if m == M.LeafyGrass then return "leaf", part.Color, false end
	if GLASS[m] then return "glass", WHITE, false end
	if EARTH[m] then return "earth", SOIL, false end
	return "stone", part.Color, true
end
G.keep("dust", 6, { tex = "smoke", color = GREY, solid = true, dir = true, size = { 0.35, 2.2 }, wild = 0.35, life = { 0.3, 0.8 }, speed = { 3, 15 }, spread = 24, drag = 4 })
G.keep("chips", 6, { tex = "shard", color = GREY, solid = true, dir = true, size = { 0.28, 0.12 }, wild = 0.4, life = { 0.3, 0.65 }, speed = { 8, 28 }, spread = 42, fall = 55, drag = 1 })
G.keep("splinter", 5, { tex = "shard", color = BARK, solid = true, dir = true, long = 0.7, size = { 0.34, 0.16 }, wild = 0.4, life = { 0.3, 0.6 }, speed = { 10, 30 }, spread = 34, fall = 45, drag = 1.5 })
G.keep("ricochet", 6, { tex = "streak", color = WHITE, to = rgb(255, 150, 50), dir = true, long = 0.8, size = { 0.34, 0.05 }, wild = 0.4, life = { 0.1, 0.32 }, speed = { 16, 52 }, spread = 52, fall = 50, drag = 2 })
G.keep("leaves", 4, { tex = "petal", color = rgb(104, 128, 62), to = rgb(70, 82, 44), solid = true, dir = true, size = { 0.4, 0.22 }, wild = 0.35, life = { 0.4, 0.9 }, speed = { 5, 16 }, spread = 50, fall = 18, drag = 3 })
G.keep("splash", 3, { tex = "spray", color = rgb(206, 224, 228), solid = true, dir = true, long = 0.5, size = { 0.8, 0.25 }, wild = 0.3, life = { 0.25, 0.5 }, speed = { 8, 22 }, spread = 18, fall = 50 })
local wallRoom = G.bucket(28, 5)
-- A bullet that meets a wall or the ground. power: 0.2 is a pistol, 1 a sniper rifle
function I.surface(r: RaycastResult, _color: Color3, power: number)
	local at, n = r.Position, r.Normal
	if (at - eye()).Magnitude > 200 then return end
	local kind, tone, flat = matter(r)
	if flat then hole(at, n, 0.3 + power * 0.35) end
	if not wallRoom() then return end -- the rest of a shotgun's blast only leaves holes
	local pale = tone:Lerp(WHITE, 0.15)
	if kind == "metal" then
		G.puff("ricochet", at, n, 5 + power * 8)
		if not G.calm then G.puff("bloom", at, n, 1, 0.8 + power * 0.8, FIRE) end
		Kit.sound("click", at, 2.2)
	elseif kind == "wood" then
		G.puff("splinter", at, n, 4 + power * 6, nil, pale)
		G.puff("dust", at, n, 1 + power * 2, nil, pale)
	elseif kind == "leaf" then
		G.puff("leaves", at, n, 3 + power * 4)
	elseif kind == "glass" then
		G.puff("chips", at, n, 4 + power * 5, nil, WHITE)
		Kit.sound("click", at, 2.6)
	elseif kind == "water" then
		G.puff("splash", at, n, 5 + power * 6)
	elseif kind == "earth" then
		G.puff("dust", at, n, 3 + power * 4, nil, tone)
		G.puff("chips", at, n, 3 + power * 5, nil, tone:Lerp(Color3.new(), 0.35))
	else
		G.puff("dust", at, n, 2 + power * 4, nil, pale)
		G.puff("chips", at, n, 3 + power * 6, nil, tone)
	end
end

-- ZOMBIES ---------------------------------------------------------------------------
G.keep("nick", 5, { tex = "spray", color = WHITE, dir = true, size = { 0.7, 1.5 }, wild = 0.2, life = { 0.07, 0.13 }, speed = { 0, 2 }, spread = 40, one = true })
G.keep("crown", 4, { tex = "pulse", color = rgb(255, 232, 170), to = rgb(255, 150, 60), size = { 0.9, 3.8 }, life = { 0.12, 0.16 }, speed = { 0, 0.1 }, one = true })
G.keep("gold", 4, { color = WHITE, to = rgb(255, 196, 70), dir = true, size = { 0.34, 0 }, wild = 0.3, life = { 0.18, 0.42 }, speed = { 12, 36 }, spread = 75, fall = 34, drag = 3 })
G.keep("death", 6, { tex = "pulse", color = rgb(255, 214, 190), to = rgb(190, 30, 34), size = { 1.5, 6 }, life = { 0.14, 0.18 }, speed = { 0, 0.1 }, one = true })
G.keep("fall", 6, { tex = "smoke", color = rgb(132, 118, 98), solid = true, size = { 1, 3.4 }, wild = 0.3, speed = { 4, 10 }, spread = 85, life = { 0.35, 0.7 } })
G.keep("gore", 5, { tex = "spray", color = rgb(158, 14, 20), to = rgb(96, 8, 14), solid = true, dir = true, long = 0.6, size = { 2, 0.5 }, wild = 0.4, life = { 0.25, 0.55 }, speed = { 16, 48 }, spread = 20, fall = 44, drag = 2 })
local fleshRoom = G.bucket(26, 4)
-- The player's own bullet meets a zombie: blood out of the back, a short glint, and a golden pop for a headshot
function I.flesh(at: Vector3, dir: Vector3, head: boolean, d, power: number)
	if not fleshRoom() then return end
	G.blood(at, dir, head and 2 or 1, true)
	G.puff("nick", at, -dir, 1, 0.8 + power * 0.6, d.color:Lerp(WHITE, 0.4))
	if not head then return end
	if not G.calm then G.puff("crown", at, nil, 1) end
	G.puff("gold", at, Vector3.yAxis, 8)
end
-- One outline that jumps to the zombie you just hit and goes out at once. A single one, because highlights are costly
local rim
function I.blink(model: Model, color: Color3, strength: number)
	if not rim or not rim.Parent then
		rim = Instance.new("Highlight")
		rim.DepthMode, rim.OutlineTransparency, rim.FillTransparency = Enum.HighlightDepthMode.Occluded, 1, 1
		rim.Parent = bin
	end
	rim.Adornee, rim.FillColor = model, color:Lerp(WHITE, 0.6)
	rim.FillTransparency = 0.85 - 0.45 * math.min(1, strength)
	Kit.tween(rim, 0.13, { FillTransparency = 1 })
end
-- Remember which way a shot pushed, so a zombie that dies of it is thrown that way (Puppets reads push when it dies)
function I.push(puppet, dir: Vector3, power: number, head: boolean?)
	if puppet.def.boss then return end
	local now = os.clock()
	local old = puppet.push
	-- the pellets of one blast add up
	if old and now - old.at < 0.05 then old.head = old.head or head old.power = math.min(46, old.power + power * 0.35) return end
	puppet.push = { at = now, dir = dir, power = math.min(46, power), head = head }
end
function I.killed(z)
	local q = z.push
	local now = os.clock()
	local at = z.cf.Position + V(0, z.rig.size.Y * 0.55, 0)
	if q and now - q.at < 0.7 and not (z.fling and now - z.fling.at < 0.5) then
		z.fling = { at = now, v = (q.dir * V(1, 0, 1)) * q.power + V(0, 5 + q.power * 0.35, 0), spin = (math.random() - 0.5) * q.power * 0.2 }
	end
	if (at - eye()).Magnitude > 150 then return end
	local big = z.def.boss and 2.4 or z.kind == "giant" and 1.6 or 1
	if not G.calm then G.puff("death", at, nil, 1, big) end
	G.puff("fall", z.cf.Position + V(0, 0.6, 0), nil, 5 * big, big)
	-- killed by the player's own shot: it bursts out of the far side, and out of the top after a headshot
	if q and now - q.at < 0.7 then
		local top = q.head and z.cf.Position + V(0, z.rig.size.Y * 0.9, 0) or at
		if not G.bloodOff then G.puff("gore", top, q.head and (q.dir + V(0, 1.2, 0)).Unit or q.dir, q.head and 16 or 11) end
		if q.head then
			if not G.calm then G.puff("crown", top, nil, 1, 1.5) end
			G.puff("gold", top, Vector3.yAxis, 12)
		end
	end
	G.shake(0.07 * big, at, 60)
	if z.def.boss then
		G.blast(at, 16, z.def.tint or rgb(255, 150, 60), 1.4)
		G.zoom(9)
		I.scorch(z.cf.Position, 12, z.def.tint or rgb(255, 150, 60), 12)
	end
end

-- CRATE WEAPONS -----------------------------------------------------------------------
-- The extra weight under a crate weapon's hit: a white core, ground that jumps, embers that hang on. power 0.3 to 1.6
function I.slam(at: Vector3, r: number, color: Color3, power: number, scar: boolean?)
	-- at the player's own feet the white and the dust stay thin, so the screen never goes blank
	local far = math.clamp(((at - workspace.CurrentCamera.CFrame.Position).Magnitude - 4) / math.max(r * 1.3, 8), 0, 1)
	if far > 0.35 then G.flash(at, WHITE, r * 0.8 * far, 0.07 + power * 0.03, 1 + 1.2 * far) end
	G.emit(at, math.floor((4 + power * 6) * far), { tex = "spray", color = color:Lerp(WHITE, 0.5), to = color, size = { r * 0.3, r * 0.7 }, life = { 0.12, 0.24 }, speed = { 8, 26 }, dir = Vector3.yAxis, spread = 70 })
	G.emit(at, 5 + power * 9, { tex = "shard", color = rgb(92, 80, 70), solid = true, size = { 0.35 + power * 0.35, 0.15 }, speed = { 18, 34 + power * 22 }, dir = Vector3.yAxis, spread = 55, life = { 0.5, 1 }, fall = 70 })
	G.emit(at, 5 + power * 8, { color = color:Lerp(WHITE, 0.3), to = color, size = { 0.35, 0 }, life = { 0.9, 1.9 }, speed = { 3, 12 }, drag = 2, fall = -5 })
	if scar ~= false then I.scorch(at, r * 0.55, color, 4 + power * 3) end
	G.shake(0.12 + power * 0.2, at, r * 4 + 30)
end

return I
