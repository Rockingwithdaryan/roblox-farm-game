-- What the crate weapons look like. Server.Arcana says what happened (each function here is one of its messages), this draws it.
local TweenService = game:GetService("TweenService")
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local G = require(script.Parent.Glow)
local Puppets = require(script.Parent.Puppets)
local rgb, V = Color3.fromRGB, Vector3.new
local WHITE, UP = Color3.new(1, 1, 1), Vector3.yAxis
local BALL, ROUND, NEON = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.Material.Neon
local on = Fx.on
local A = {}

local function fromOf(plr, origin)
	if plr == Kit.player then return Fx.muzzle() end
	local held = plr and plr.Character and plr.Character:FindFirstChild("HeldWeapon")
	return held and (Fx.gunpoint(plr) or held:GetPivot().Position) or origin
end
-- other players' muzzle light. Your own is drawn by Night the moment you fire
local function shot(plr, from, dir, color, power) if plr ~= Kit.player then Fx.fired(plr) G.shot(from, dir, color, power) end end
local function rootOf(id) return workspace.Zombies:FindFirstChild(tostring(id)) end
local function fade(p, time, props) props.Transparency = 1 Kit.tween(p, time, props).Completed:Once(function() p:Destroy() end) end
local function somewhere(r) local a, far = math.random() * 6.283, math.sqrt(math.random()) * r return V(math.cos(a) * far, 0, math.sin(a) * far) end
local function mix(a, b, n) return a:Lerp(b, n) end
-- a copy of one of the FX_ models, or nil when it is missing
local function prop(name: string, scale: number?)
	local own = Kit.Assets:FindFirstChild(name)
	if not own then return nil end
	local m = own:Clone()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end end
	if scale then m:ScaleTo(scale) end
	m.Parent = Fx.bin
	return m
end

-- WHITEOUT: a white-hot line of cold, frost hanging along it, and ice that bursts
local ICE = rgb(120, 205, 255)
function on.Lance(plr, origin, tip, x)
	local from = fromOf(plr, origin)
	local way = tip - from
	shot(plr, from, way.Unit, ICE, 0.6 + x)
	G.ray(from, tip, ICE, 0.7 + x * 2.6, 0.35 + x * 0.35, nil, x > 0.5 and "helix" or nil)
	Fx.beam(from, tip, WHITE, 0.1 + x * 0.22, 0.25 + x * 0.2)
	if x > 0.5 then
		for i = 1, 3 do G.wave(from + way.Unit * (4 + i * 7), 0.4, 1.5 + i * 1.3 * x, ICE, 0.3 + i * 0.08, way.Unit, 0.7) end
	end
	local n = math.min(12, math.floor(way.Magnitude / 9 * x * G.detail))
	for i = 1, n do
		local at = from + way * i / (n + 1)
		local p = Fx.part(V(0.3, 0.3, 1 + math.random() * 1.6), CFrame.new(at) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), ICE, Enum.Material.Ice)
		fade(p, 0.5 + math.random() * 0.5, { Position = at - V(0, 2, 0) })
		G.emit(at, 2, { tex = "smoke", color = rgb(214, 240, 255), size = { 0.6, 2.4 }, life = { 0.5, 1 }, speed = { 1, 3 } })
	end
	G.blast(tip, 3 + x * 6, ICE, 0.3 + x * 0.6)
	Kit.sound("boom", from, 2.6 - x * 1.4)
	if x > 0.6 then Kit.sound("bell", tip, 3) end
end
function on.Freeze(pos, height, time)
	local mid = pos + V(0, height * 0.5, 0)
	local p = Fx.part(V(height * 0.62, height * 1.04, height * 0.62), CFrame.new(mid) * CFrame.Angles(0, math.random() * 6, 0), rgb(170, 225, 255), Enum.Material.Ice)
	p.Transparency = 0.45
	for i = 1, 4 do
		local a = i / 4 * 6.283 + math.random()
		local spike = Fx.part(V(0.7, height * (0.3 + math.random() * 0.3), 0.7), CFrame.new(pos + V(math.cos(a), 0.2, math.sin(a)) * height * 0.36) * CFrame.Angles(math.sin(a) * 0.6, a, -math.cos(a) * 0.6), rgb(196, 236, 255), Enum.Material.Ice)
		spike.Transparency = 0.2
		task.delay(time, function() fade(spike, 0.3, {}) end)
	end
	G.emit(mid, 8, { tex = "smoke", color = rgb(220, 242, 255), size = { 1, 3.4 }, life = { 0.6, 1.2 }, speed = { 2, 6 } })
	G.sparks(mid, ICE, 8, 16, 0.5)
	task.delay(time, function() fade(p, 0.3, {}) end)
end
function on.Shatter(pos, r)
	G.blast(pos, r, ICE, 0.8)
	G.wave(pos, 1, r, WHITE, 0.35, V(1, 0.3, 0).Unit, 0.8)
	for _ = 1, 2 do Fx.burst(pos, rgb(200, 240, 255), 7, 44, 1) end
	G.emit(pos, 16, { tex = "shard", color = WHITE, to = ICE, size = { 1.5, 0.3 }, life = { 0.4, 0.8 }, speed = { 14, 40 }, fall = 46 })
	Puppets.blast(pos, r, 26)
	Kit.sound("click", pos, 0.5) Kit.sound("boom", pos, 2.2)
end

-- LOBBED THINGS: a glowing ball with a trail, for the venom and the hive
function on.Glob(plr, origin, tip, time, color)
	color = color or rgb(90, 240, 90)
	local from = fromOf(plr, origin)
	shot(plr, from, (tip - from).Unit, color, 0.5)
	local ball = Fx.part(Vector3.one * 1.2, CFrame.new(from), mix(color, WHITE, 0.4), NEON, BALL)
	local glow = G.wear(ball, color, 60, 1)
	glow.LockedToPart = false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = color, 14, 3, ball
	local arc = (tip - from).Magnitude * 0.13
	task.spawn(function()
		local t = 0
		while t < time do
			t += task.wait()
			local u = math.min(1, t / time)
			ball.Position = from:Lerp(tip, u) + V(0, math.sin(u * math.pi) * arc, 0)
			ball.Size = V(1.2, 1.2, 1.2) * (1 + math.sin(t * 40) * 0.12)
		end
		ball:Destroy()
		G.blast(tip + V(0, 1, 0), 8, color, 0.55)
		Fx.burst(tip, color, 8, 28, 0.7)
		Puppets.blast(tip, 8, 14)
		Kit.sound("water", tip, 0.8) Kit.sound("boom", tip, 2.4)
	end)
end
function on.Pool(at, r, life, color)
	local p = Fx.part(V(0.3, 1, 1), CFrame.new(at + V(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, NEON, ROUND)
	p.Transparency = 0.82
	Kit.tween(p, 0.25, { Size = V(0.3, r * 2, r * 2) })
	local fire = color.R > 0.8 -- the dragon's fire, not venom
	task.spawn(function()
		for i = 1, life * 5 do
			task.wait(0.2)
			for k = 1, 2 do
				local b = at + somewhere(r * 0.9) + V(0, 0.4, 0)
				if fire then if k == 1 and i % 2 == 0 then G.emit(b + V(0, 1.5, 0), 1, { tex = "cinder", color = WHITE, size = { 3.2, 4 }, life = { 0.5, 0.6 }, speed = { 0, 0.1 }, still = true }) end
				G.emit(b, 2, { tex = "flame", color = rgb(255, 210, 120), to = color, size = { 2.2, 0.3 }, life = { 0.35, 0.7 }, speed = { 4, 9 }, spread = 14, fall = -10 })
				else G.emit(b, 2, { color = mix(color, WHITE, 0.4), to = color, size = { 1.1, 0 }, life = { 0.5, 0.9 }, speed = { 2, 7 }, spread = 25 }) end
			end
			if i % 5 == 1 then
				G.wave(at + V(0, 0.4, 0), r * 0.3, r, color, 0.9, UP, 0.5)
				G.light(at + V(0, 2, 0), color, r * 2, 2, 1.2)
				if not fire then G.smoke(at + somewhere(r * 0.6), mix(color, rgb(30, 60, 30), 0.4), 2, 4, 3) end
			end
		end
		fade(p, 0.4, {})
	end)
end

-- THINGS THAT SPIN THROUGH THE AIR: the saw blade and the thrown scythe
local function sawModel()
	local own = Kit.Assets:FindFirstChild("FX_SAWBLADE")
	if own then return own:Clone() end
	local m = Instance.new("Model")
	local disc = Fx.part(V(0.18, 2.4, 2.4), CFrame.Angles(0, 0, math.rad(90)), rgb(206, 210, 216), Enum.Material.Metal, ROUND)
	disc.Parent = m
	for i = 1, 8 do Fx.part(V(0.7, 0.2, 0.7), CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(1.15, 0, 0) * CFrame.Angles(0, math.pi / 4, 0), rgb(255, 150, 60)).Parent = m end
	m.PrimaryPart = disc
	return m
end
function on.Hop(kind, a, b, time)
	local saw = kind == "saw"
	local color = saw and rgb(255, 150, 60) or rgb(255, 50, 64)
	local m = saw and sawModel() or Kit.Assets.W_BLOODMOON:Clone()
	local body
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then body = body or d d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end end
	local mid = m:GetBoundingBox()
	m.PrimaryPart = nil
	m.WorldPivot = saw and CFrame.new(mid.Position) or mid * CFrame.Angles(math.rad(90), 0, 0)
	m.Parent = Fx.bin
	local reach = saw and 1.2 or 4
	-- ribbons of light drawn by the edges
	local hub = Fx.part(Vector3.one * 0.2, CFrame.new(a), color, NEON)
	hub.Transparency = 1
	for i = -1, 1, 2 do
		local p, q = Instance.new("Attachment"), Instance.new("Attachment")
		p.Position, q.Position = V(i * reach, 0, 0), V(i * reach * 0.45, 0, 0)
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Color, t.Lifetime = p, q, ColorSequence.new(mix(color, WHITE, 0.5), color), saw and 0.16 or 0.26
		t.LightEmission, t.LightInfluence, t.Brightness, t.Transparency = 1, 0, 2.5, NumberSequence.new(0.1, 1)
		p.Parent, q.Parent, t.Parent = hub, hub, hub
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = color, saw and 14 or 24, 3, hub
	task.spawn(function()
		local t = 0
		while t < time do
			t += task.wait()
			local at = CFrame.new(a:Lerp(b, math.min(1, t / time))) * CFrame.Angles(0, os.clock() * (saw and 34 or 22), 0)
			m:PivotTo(at)
			hub.CFrame = at
			if math.random() < 0.7 then G.streaks(at.Position, color, 2, 22, 0.35) end
		end
		m:Destroy()
		task.wait(0.3)
		hub:Destroy()
	end)
	Kit.sound("swing", a, saw and 1.8 or 0.6)
end
function on.Sparks(at)
	G.hit(at, rgb(255, 180, 90), 1)
	G.sparks(at, rgb(255, 180, 90), 10, 34, 0.4)
	G.shake(0.18, at, 50)
	Kit.sound("click", at, 1.6)
end

-- LEVIATHAN: chains of sea light, one player at a time
local SEA = rgb(50, 240, 205)
local chains = {}
function on.Hook(plr, origin, tip, ids)
	chains[plr] = nil
	local from = fromOf(plr, origin)
	shot(plr, from, (tip - from).Unit, SEA, 1)
	G.ray(from, tip, SEA, 1.2, 0.35)
	local spear, way = prop("FX_HARPOON"), CFrame.lookAt(from, tip).Rotation
	task.spawn(function()
		local t, time = 0, math.clamp((tip - from).Magnitude / 420, 0.05, 0.25)
		while t < time do
			t += task.wait()
			if spear then spear:PivotTo(CFrame.new(from:Lerp(tip, math.min(1, t / time))) * way) end
		end
		G.blast(tip, 4, SEA, 0.5)
		if spear then task.wait(0.5) spear:Destroy() end
	end)
	Kit.sound("swing", from, 0.6) Kit.sound("thud", tip, 0.8)
	if #ids == 0 then return end
	local mine = {}
	chains[plr] = mine
	task.spawn(function()
		local links = {}
		for i in ids do
			links[i] = Fx.part(Vector3.one, CFrame.new(0, -400, 0), mix(SEA, WHITE, 0.3), NEON)
		end
		local began, spark = os.clock(), 0
		while (mine.reel and os.clock() - mine.reel < 0.45 or not mine.reel and os.clock() - began < 3) and (chains[plr] == mine) do
			local a = fromOf(plr, origin)
			local tight = mine.reel and 1 or 0
			for i, id in ids do
				local root = rootOf(id)
				local b = root and not root:GetAttribute("Dead") and root.Position + V(0, 3, 0)
				links[i].Transparency = b and 0.1 or 1
				if b then
					local w = 0.16 + tight * 0.2 + math.sin(os.clock() * 30 + i) * 0.05
					links[i].Size, links[i].CFrame = V(w, w, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b)
					if os.clock() > spark then G.sparks(a:Lerp(b, math.random()), SEA, tight == 1 and 5 or 2, 10, 0.45) end
					a = b
				end
			end
			if os.clock() > spark then spark = os.clock() + 0.06 end
			task.wait()
		end
		for _, p in links do p:Destroy() end
		if chains[plr] == mine then chains[plr] = nil end
	end)
end
function on.Reel(plr)
	if chains[plr] then chains[plr].reel = os.clock() end
	if plr == Kit.player then G.zoom(-9) G.shake(0.5) end
	Kit.sound("groan", nil, 3) Kit.sound("swing", nil, 0.8)
end

-- REQUIEM: ghost notes on ribbons of light
function on.Note(plr, origin, to, time, i)
	local from = fromOf(plr, origin)
	local color = Color3.fromHSV(0.72 + i * 0.035, 0.65, 1)
	local side = CFrame.lookAt(from, to).RightVector * ((i % 2 == 0 and 1 or -1) * (3 + i * 1.6))
	G.shot(from, (to - from).Unit, color, 0.6)
	Kit.sound("bell", from, 1.4 + i * 0.35)
	local p = Fx.part(Vector3.one * 0.6, CFrame.new(from), mix(color, WHITE, 0.5), NEON, BALL)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position, a.Parent, b.Parent = V(0, 0.32, 0), V(0, -0.32, 0), p, p
	local ribbon = Instance.new("Trail")
	ribbon.Attachment0, ribbon.Attachment1, ribbon.Lifetime, ribbon.FaceCamera = a, b, 0.4, true
	ribbon.Color, ribbon.LightEmission, ribbon.LightInfluence, ribbon.Brightness = ColorSequence.new(mix(color, WHITE, 0.2), color), 1, 0, 1.4
	ribbon.Transparency, ribbon.WidthScale, ribbon.Parent = NumberSequence.new(0.1, 1), NumberSequence.new(1, 0), p
	G.wear(p, color, 40, 0.8).LockedToPart = false
	task.spawn(function()
		local t = 0
		while t < time do
			t += task.wait()
			local u = math.min(1, t / time)
			p.Position = from:Lerp(to, u * u * 0.6 + u * 0.4) + (side + V(0, 5, 0)) * math.sin(u * math.pi)
		end
		p.Transparency = 1
		Kit.sound("bell", to, 1 + i * 0.25)
		task.wait(0.4)
		p:Destroy()
	end)
end

-- CINDERMAW: overlapping tongues of flame, embers and heat
local birds = {}
-- every few seconds of flame a bird of fire flies out of it
local function phoenix(from, dir)
	local m = prop("FX_PHOENIX", 0.2)
	if not m then return end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = rgb(255, 130, 40), 40, 5, m:FindFirstChildWhichIsA("BasePart", true)
	Kit.sound("groan", from, 2.6)
	task.spawn(function()
		local t, way = 0, CFrame.lookAlong(Vector3.zero, dir)
		while t < 0.95 do
			t += task.wait()
			local u = t / 0.95
			local at = from + dir * (6 + u * 52) + UP * u * u * 9
			m:ScaleTo(0.2 + math.min(1, u * 2.2) * 0.75)
			m:PivotTo(CFrame.new(at) * way * CFrame.Angles(u * 0.25, 0, math.sin(t * 16) * 0.16))
			G.emit(at, 2, { tex = "flame", color = rgb(255, 214, 140), to = rgb(255, 90, 20), size = { 4, 1.5 }, life = { 0.3, 0.6 }, speed = { 1, 6 } })
			G.emit(at, 1, { tex = "feather", color = rgb(255, 190, 90), size = { 1.4, 0.6 }, life = { 0.7, 1.3 }, speed = { 4, 12 }, fall = 6 })
		end
		G.blast(m:GetPivot().Position, 10, rgb(255, 120, 30), 0.8)
		m:Destroy()
	end)
end
function on.Breath(plr, origin, dir)
	local from = fromOf(plr, origin)
	local hot = rgb(255, 120, 30)
	local bird = birds[plr]
	if not bird or os.clock() - bird.last > 0.6 then bird = { next = os.clock() + 0.7 } birds[plr] = bird end
	bird.last = os.clock()
	if os.clock() > bird.next then bird.next = os.clock() + 2.4 phoenix(from, dir) end
	G.emit(from, 7, { tex = "flame", color = rgb(255, 236, 170), to = hot, size = { 0.7, 6.5 }, life = { 0.32, 0.5 }, speed = { 62, 84 }, drag = 1.2, spread = 9, dir = dir })
	G.emit(from, 3, { tex = "flame", color = hot, to = rgb(180, 30, 10), size = { 0.8, 8 }, life = { 0.4, 0.65 }, speed = { 48, 66 }, drag = 1, spread = 13, dir = dir })
	G.emit(from, 3, { color = rgb(255, 220, 120), to = hot, size = { 0.4, 0 }, life = { 0.5, 1 }, speed = { 40, 80 }, drag = 1, spread = 16, fall = -12, dir = dir })
	G.light(from + dir * 10, hot, 34, 4, 0.2)
	if plr == Kit.player then G.shake(0.16) G.mood(0.12, rgb(255, 190, 120)) end
	if math.random() < 0.4 then Kit.sound("swing", from, 0.4) end
end

-- EVENTIDE ------------------------------------------------------------------------
-- A black star with a burning rim. It drags light, dust and zombies in, then folds up and goes off.
local VOID, HALO, HOT = rgb(150, 70, 255), rgb(196, 130, 255), rgb(255, 150, 210)
local orbs = {}
local function strand(core)
	-- a thread of light from a zombie to the star
	local beam, from = Instance.new("Beam"), Instance.new("Attachment")
	from.Parent = workspace.Terrain
	beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = from, core, true, 14
	beam.Width0, beam.Width1, beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.1, 0.9, 1, 0, 3
	beam.Color, beam.Transparency, beam.Enabled = ColorSequence.new(HALO, VOID), NumberSequence.new(0.75, 0.1), false
	beam.Parent = from
	return { beam = beam, from = from }
end
function on.Orb(key, a, b, time)
	G.emit(a, 1, { tex = "swirl", color = WHITE, size = { 2, 9 }, life = { 0.5, 0.5 }, speed = { 0, 0.1 }, still = true })
	local m = { parts = {}, strands = {}, bits = {} }
	orbs[key] = m
	local core = Fx.part(Vector3.one * 0.4, CFrame.new(a), Color3.new(), NEON, BALL)
	m.core = core
	Kit.tween(core, 0.3, { Size = Vector3.one * 4 }, Enum.EasingStyle.Back)
	local shell = Fx.part(Vector3.one * 6, CFrame.new(a), VOID, Enum.Material.ForceField, BALL)
	table.insert(m.parts, shell)
	local center = Instance.new("Attachment")
	center.Parent = core
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = VOID, 42, 6, core
	-- everything painted around the star sits on one board: glow, rays, disc, streaks of light, rim, and the hole itself
	local gui = Instance.new("BillboardGui")
	gui.Size, gui.LightInfluence, gui.Brightness, gui.MaxDistance, gui.StudsOffset, gui.Adornee = UDim2.fromScale(1, 1), 0, 1.7, 500, V(0, 0, 2.6), core
	local art = {}
	for i, q in { { "soft_glow", VOID, 26, 0 }, { "light_rays", HALO, 30, 24, 0.35 }, { "light_rays", HOT, 20, -38, 0.45 }, { "bh_disk", WHITE, 13.5, 390 }, { "bh_streaks", WHITE, 17, 0 }, { "bh_streaks", WHITE, 17, 0 }, { "bh_streaks", WHITE, 17, 0 }, { "bh_ring", WHITE, 6.2, 60 }, { "bh_core", WHITE, 5, 0 } } do
		art[i] = { q = q, label = G.art(q[1], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(q[3] / 34, q[3] / 34), ImageColor3 = q[2], ImageTransparency = q[5] or 0, ZIndex = i, Rotation = i * 47, Parent = gui }) }
	end
	gui.Parent = core
	-- light and dust falling in from all around
	local cloud = Fx.part(Vector3.one * 30, CFrame.new(a), VOID, nil, BALL)
	cloud.Transparency = 1
	table.insert(m.parts, cloud)
	for _, q in { { G.tex.spark, HALO, 90, 0.9, 3 }, { G.tex.soft, rgb(70, 40, 110), 14, 5, 1 } } do
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color, e.Rate = q[1], ColorSequence.new(q[2], WHITE), q[3] * G.detail
		e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
		e.Speed, e.Lifetime, e.Drag, e.LockedToPart = NumberRange.new(14, 20), NumberRange.new(0.7, 0.8), -1.5, true
		e.Size, e.Transparency = NumberSequence.new(q[4], 0.1), NumberSequence.new(0.9, 0)
		e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, q[5]
		e.Parent = cloud
	end
	for i = 1, 6 do m.strands[i] = strand(center) end
	-- sparks that race around the disc, each with a tail
	for i = 1, 6 do
		local p = Fx.part(Vector3.one * 0.45, CFrame.new(a), i % 2 == 0 and WHITE or HOT, NEON, BALL)
		local x, y = Instance.new("Attachment"), Instance.new("Attachment")
		x.Position, y.Position, x.Parent, y.Parent = V(0, 0.22, 0), V(0, -0.22, 0), p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime, t.FaceCamera, t.LightEmission, t.LightInfluence, t.Brightness = x, y, 0.22, true, 1, 0, 3
		t.Color, t.Transparency, t.Parent = ColorSequence.new(i % 2 == 0 and HALO or HOT, VOID), NumberSequence.new(0, 1), p
		m.bits[i] = p
	end
	local info = TweenInfo.new(math.max(0.05, time), Enum.EasingStyle.Linear)
	TweenService:Create(core, info, { Position = b }):Play()
	G.blast(a, 5, VOID, 0.5)
	Kit.sound("boom", a, 0.7) Kit.sound("groan", a, 0.7)
	task.spawn(function()
		local hum, ring, dust, born = 0, 0, 0, os.clock()
		local tilt = CFrame.Angles(0.42, 0, 0.3)
		while orbs[key] == m do
			task.wait()
			local now, at = os.clock(), core.Position
			local near = math.clamp(1 - (at - workspace.CurrentCamera.CFrame.Position).Magnitude / 70, 0, 1)
			for _, p in m.parts do p.Position = at end
			local beat = 1 + math.sin(now * 11) * 0.08
			local age = now - born
			local grown = 34 * TweenService:GetValue(math.min(1, age / 0.35), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			gui.Size = UDim2.fromScale(grown * beat, grown * beat)
			for i, g in art do
				if g.q[1] == "bh_streaks" then
					-- three at a time, each falling in from far out
					local u = (age * 1.9 + i / 3) % 1
					local size = (19.5 - 17 * u * u) / 34
					g.label.Size, g.label.ImageTransparency, g.label.Rotation = UDim2.fromScale(size, size), 1 - math.sin(u * math.pi), i * 47 + age * 120 + u * 90
				else g.label.Rotation = i * 47 + age * g.q[4] end
			end
			for i, p in m.bits do
				local turn, r = now * (9 - i * 0.6) + i * 1.05, 3.2 + i * 0.55
				p.Position = at + tilt * V(math.cos(turn) * r, math.sin(now * 3 + i) * 0.2, math.sin(turn) * r)
			end
			-- zombies in reach are lifted, spun and tied to it
			local n = 0
			for _, z in Puppets.live do
				if z.zombie and not z.died then
					local gap = ((z.cf.Position - at) * V(1, 0, 1)).Magnitude
					if gap < 19 then
						if not z.def.boss then z.floatTo = (1 - gap / 19) * math.max(1.5, at.Y - z.cf.Position.Y) * 0.8 end
						n += 1
						local s = m.strands[n]
						if s then
							s.from.WorldPosition, s.beam.Enabled = z.cf.Position + V(0, z.rig.size.Y * 0.55 + (z.float or 0), 0), true
							s.beam.CurveSize0, s.beam.CurveSize1 = math.sin(now * 7 + n) * 3, math.cos(now * 6 + n) * 3
						end
					end
				end
			end
			for i = n + 1, #m.strands do m.strands[i].beam.Enabled = false end
			if now > ring then
				ring = now + 0.32
				G.wave(at, 15, 2.4, HALO, 0.5, tilt.UpVector, 1)
			end
			if now > dust then
				dust = now + 0.09 / G.detail
				-- crumbs of the ground come loose
				local low = at + somewhere(13) - V(0, math.min(9, at.Y), 0)
				local p = Fx.part(Vector3.one * (0.25 + math.random() * 0.6), CFrame.new(low) * CFrame.Angles(math.random() * 6, 0, math.random() * 6), rgb(74, 60, 62), Enum.Material.Slate)
				Kit.tween(p, 0.6, { Position = at, Size = Vector3.one * 0.1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() p:Destroy() end)
			end
			if now > hum then hum = now + 0.55 Kit.sound("groan", at, 0.5) end
			G.shake(0.1 + near * 0.12, at, 60)
			G.mood(near * 0.7, rgb(196, 170, 255))
		end
	end)
	task.delay(8, function() if orbs[key] == m then on.OrbEnd(key) end end)
end
function on.OrbEnd(key)
	local m = orbs[key]
	orbs[key] = nil
	if not m then return end
	m.core:Destroy()
	for _, p in m.parts do p:Destroy() end
	for _, p in m.bits do p:Destroy() end
	for _, s in m.strands do s.from:Destroy() end
end
-- The held breath before it bursts: 0.4 seconds in which everything is pulled into a point
function on.Hole(at, r)
	local core = Fx.part(Vector3.one * 4, CFrame.new(at), Color3.new(), NEON, BALL)
	Kit.tween(core, 0.22, { Size = Vector3.one * 8 }, Enum.EasingStyle.Quad).Completed:Once(function()
		Kit.tween(core, 0.18, { Size = Vector3.one * 0.3 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In).Completed:Once(function() core:Destroy() end)
	end)
	G.rays(at, HALO, 44, 0.4, 160, true)
	G.card(at, "bh_disk", WHITE, 24, 1, 0.4, 540)
	G.card(at, "bh_streaks", WHITE, 40, 2, 0.38, 200)
	G.card(at, "bh_ring", WHITE, 13, 0.6, 0.4, 120)
	G.rays(at, HOT, 30, 0.4, -200, true)
	for i = 0, 3 do
		task.delay(i * 0.07, function() G.wave(at, r * 1.7 - i * 3, 0.6, i % 2 == 0 and HALO or HOT, 0.32 - i * 0.03, V(math.sin(i * 2), 1.2, math.cos(i * 2)).Unit, 1.8) end)
	end
	local near = (at - workspace.CurrentCamera.CFrame.Position).Magnitude
	if near < 110 then G.zoom(-14 * (1 - near / 130)) end
	task.spawn(function()
		local began = os.clock()
		while os.clock() - began < 0.4 do
			G.mood(math.clamp(1.3 - near / 100, 0, 1), rgb(140, 110, 210))
			G.shake(0.35, at, 90)
			for _, z in Puppets.live do
				if z.zombie and not z.died and not z.def.boss and ((z.cf.Position - at) * V(1, 0, 1)).Magnitude < r * 1.4 then z.floatTo = math.max(2, at.Y - z.cf.Position.Y) end
			end
			task.wait()
		end
	end)
	Kit.sound("swing", at, 0.35) Kit.sound("groan", at, 0.4)
end
function on.Nova(at, r)
	local near = (at - workspace.CurrentCamera.CFrame.Position).Magnitude
	G.flash(at, WHITE, r * 0.7, 0.12, 2)
	G.card(at, "bh_burst", WHITE, r * 0.6, r * 3.4, 0.75, 30, 1.1)
	G.card(at, "lens_flare", VOID, r, r * 4, 0.25, nil, 1)
	G.emit(at, 1, { tex = "collapse", color = WHITE, size = { r * 1.8, r * 2.6 }, life = { 0.7, 0.72 }, speed = { 0, 0.1 } })
	G.shock(at - V(0, math.min(at.Y - 1, 3), 0), 2, r * 2.6, VOID, 0.8, UP, 3)
	G.shock(at, 1, r * 1.5, rgb(90, 230, 255), 0.5, (workspace.CurrentCamera.CFrame.Position - at).Unit, 2.4)
	G.flash(at, VOID, r * 3, 0.8, 1)
	G.rays(at, VOID, r * 4.4, 0.9, 50)
	G.light(at + V(0, 3, 0), VOID, 60, 4.5, 0.8)
	-- a pillar, and shockwaves on the ground and at angles
	G.pillar(at, VOID, r, 150, 0.8)
	G.pillar(at, HALO, r * 0.3, 190, 0.6)
	G.wave(at - V(0, math.min(at.Y - 1, 3), 0), 1, r * 2.1, HALO, 0.75, UP, 5)
	G.wave(at, 1, r * 1.5, HOT, 0.55, V(1, 0.7, 0.2).Unit, 2.4)
	G.wave(at, 1, r * 1.5, WHITE, 0.5, V(-0.8, 0.6, 0.5).Unit, 1.6)
	local shell = Fx.part(Vector3.one * 3, CFrame.new(at), HALO, Enum.Material.ForceField, BALL)
	fade(shell, 0.6, { Size = Vector3.one * r * 2.6 })
	for i = 1, 9 do
		-- jagged arms of light
		local dir = V(math.random() - 0.5, math.random() * 0.55, math.random() - 0.5).Unit
		G.ray(at, at + dir * r * (0.9 + math.random() * 0.7), i % 3 == 0 and HOT or VOID, 1, 0.3 + math.random() * 0.25, math.random(-5, 5), "plasma")
	end
	G.streaks(at, HALO, 70, 130, 1.6)
	G.sparks(at, HOT, 55, 60, 1.1)
	G.emit(at, 40, { color = HALO, to = VOID, size = { 0.7, 0 }, life = { 1.2, 2.4 }, speed = { 6, 34 }, drag = 2.4, fall = -3 })
	G.smoke(at, rgb(52, 34, 76), 14, 13, 34)
	Fx.burst(at, rgb(60, 48, 60), 12, 52, 1.5)
	-- a scorched ring glows on the ground for a while
	local scar = Fx.part(V(0.2, r * 1.5, r * 1.5), CFrame.new(at.X, math.max(0.3, at.Y - 8), at.Z) * CFrame.Angles(0, 0, math.rad(90)), VOID, NEON, ROUND)
	local floor = workspace:Raycast(at, V(0, -30, 0), Fx.ground())
	scar.Transparency = floor and 0.55 or 1
	if floor then scar.CFrame = CFrame.new(floor.Position + V(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)) end
	fade(scar, 2.4, {})
	G.shake(1, at, 130)
	if near < 120 then G.zoom(20 * (1 - near / 140)) G.white(0.2 * (1 - near / 130)) end
	Puppets.blast(at, r * 1.5, 58)
	Kit.sound("boom", at, 0.55) Kit.sound("boom", at, 1) Kit.sound("thud", at, 0.4)
	task.delay(0.12, function() Kit.sound("boom", at, 0.35) end)
end

-- SUNFALL: the arrows climb as streaks of sun and come down as comets
local SUN = rgb(255, 160, 50)
function on.Rain(plr, origin, at, r, time)
	local from = fromOf(plr, origin)
	G.shot(from, UP, SUN, 1)
	for i = -1, 1 do G.ray(from, from + V(i * 6, 70, i * 3) + (at - from) * 0.3, SUN, 1.1, 0.5) end
	local p = Fx.part(V(0.3, r * 2, r * 2), CFrame.new(at + V(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), SUN, NEON, ROUND)
	p.Transparency = 0.88
	G.pillar(at, SUN, r * 1.6, 100, time)
	task.spawn(function()
		local till = os.clock() + time
		while os.clock() < till do
			G.wave(at + V(0, 0.5, 0), r, r * 0.86, SUN, 0.4, UP, 0.8)
			G.emit(at + somewhere(r), 3, { color = rgb(255, 230, 150), to = SUN, size = { 0.7, 0 }, life = { 0.6, 1.1 }, speed = { 6, 14 }, spread = 12, fall = -8 })
			task.wait(0.16)
		end
		fade(p, 0.4, {})
	end)
end
function on.Arrow(at)
	G.ray(at + V(7, 46, 4), at, SUN, 1.5, 0.28)
	G.blast(at + V(0, 0.8, 0), 5.5, SUN, 0.5)
	G.emit(at, 5, { tex = "flame", color = rgb(255, 224, 150), to = SUN, size = { 3, 0.4 }, life = { 0.4, 0.8 }, speed = { 5, 14 }, spread = 40, fall = -8 })
	Puppets.blast(at, 6, 20)
	Kit.sound("shot", at, 0.6)
end

-- ENCORE: rings of sound that grow with the streak
function on.Pulse(plr, origin, dir, reach, x)
	local from = fromOf(plr, origin)
	local cyan, pink = rgb(70, 235, 255), rgb(255, 70, 180)
	shot(plr, from, dir, cyan, 0.7 + x)
	for i = 0, 2 + math.floor(x * 4) do
		task.delay(i * 0.05, function()
			local color = i % 2 == 0 and cyan or pink
			for k = 1, 3 do
				local at = from + dir * reach * (k / 3) * 0.9
				task.delay(k * 0.06, function() G.wave(at, 1 + k * 2, (4 + 5 * x) * k, color, 0.28, dir, 0.7 + x) end)
			end
		end)
	end
	G.streaks(from, x > 0.7 and pink or cyan, 10 + 24 * x, 90 + 50 * x, 0.6 + x * 0.7, dir, 14 + 12 * x)
	if x >= 1 then
		G.rays(from + dir * 14, pink, 40, 0.5)
		G.ray(from, from + dir * reach, cyan, 5, 0.3)
		G.shake(0.6, from, 60)
		if plr == Kit.player then G.zoom(10) end
	end
	G.emit(from + dir * reach * 0.5, 2 + math.floor(x * 3), { tex = "pulse", color = cyan, to = pink, size = { 2, 5 + 5 * x }, life = { 0.3, 0.5 }, speed = { 6, 20 }, dir = dir, spread = 20 })
	Puppets.blast(from + dir * reach * 0.4, reach * 0.5, 14 + 22 * x)
	Kit.sound("boom", from, 2.4 - x * 1.4)
	if x > 0.4 then Kit.sound("bell", from, 2 + x * 2) end
end

-- HIVEQUEEN: a glowing comb and its swarm
local HONEY = rgb(255, 190, 50)
local hives = {}
function on.Hive(key, at, life)
	local m = Instance.new("Model")
	for i, q in { { 1.6, 0.5 }, { 2.3, 1.3 }, { 2.5, 2.2 }, { 2, 3.1 }, { 1.2, 3.8 } } do
		local p = Fx.part(V(0.95, q[1], q[1]), CFrame.new(at + V(0, q[2], 0)) * CFrame.Angles(0, 0, math.rad(90)), i % 2 == 0 and rgb(214, 140, 30) or rgb(255, 196, 60), Enum.Material.SmoothPlastic, ROUND)
		p.Parent = m
	end
	local heart = Fx.part(V(0.8, 0.8, 2.6), CFrame.new(at + V(0, 1.7, 0)), rgb(255, 214, 90), NEON, BALL)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = HONEY, 20, 2.5, heart
	heart.Parent = m
	m.Parent = Fx.bin
	hives[key] = m
	local glow = G.board(at + V(0, 2, 0), "fx_glow", HONEY, 9, 1.6, 0.35)
	task.spawn(function()
		local bees = {}
		for i = 1, math.ceil(9 * G.detail) do
			local b = prop("FX_BEE") or Instance.new("Model")
			b.Parent = m
			bees[i] = { b, 2 + math.random() * 3, 3 + math.random() * 4, math.random() * 6 }
		end
		local ring = 0
		while hives[key] == m do
			local now = os.clock()
			for _, q in bees do
				local t = now * q[3] + q[4]
				q[1]:PivotTo(CFrame.new(at + V(math.cos(t) * q[2], 2.2 + math.sin(t * 1.7) * 1.6, math.sin(t) * q[2])) * CFrame.Angles(0, math.pi - t, 0))
			end
			if now > ring then ring = now + 1.4 G.wave(at + V(0, 0.5, 0), 2, 14, HONEY, 1, UP, 0.7) G.sparks(at + V(0, 3, 0), HONEY, 6, 12, 0.6) end
			task.wait()
		end
		glow:Destroy()
	end)
	task.delay(life + 1, function() on.HiveEnd(key) end)
end
function on.HiveEnd(key)
	local m = hives[key]
	hives[key] = nil
	if not m then return end
	local at = m:GetBoundingBox().Position
	G.blast(at, 5, HONEY, 0.4)
	Fx.burst(at, HONEY, 8, 20, 0.5)
	m:Destroy()
end
function on.Bee(a, b)
	local bee = prop("FX_BEE", 1.4)
	if bee then
		task.spawn(function()
			local t, way = 0, CFrame.lookAt(a, b + V(0, 0.01, 0)).Rotation
			while t < 0.24 do t += task.wait() bee:PivotTo(CFrame.new(a:Lerp(b, math.min(1, t / 0.24)) + UP * math.sin(math.min(1, t / 0.24) * math.pi) * 2) * way) end
			bee:Destroy()
		end)
	end
	for i = 1, 2 do Fx.fly(a, b, 0.2 + i * 0.06, 2 + i * 1.5, 0.4, HONEY) end
	task.delay(0.24, function()
		G.hit(b, HONEY, 0.3)
		G.emit(b, 1, { tex = "honey", color = WHITE, size = { 1.6, 2.6 }, life = { 0.3, 0.45 }, speed = { 0, 3 }, fall = 8 })
	end)
end

-- BLOODMOON AND STORMBELL
local BLOOD, BOLT = rgb(255, 40, 56), rgb(110, 190, 255)
local swings = {}
function swings.bloodmoon(from, dir) on.Arc(from - V(0, 2, 0), dir, 14) end
function swings.stormbell(from, dir)
	local at = from + dir * V(6, 0, 6) - V(0, 4, 0)
	G.blast(at + V(0, 1.4, 0), 9, BOLT, 0.8)
	Fx.burst(at, rgb(90, 80, 70), 8, 34, 0.9)
	Puppets.blast(at, 11, 24)
	G.emit(at + V(0, 2.4, 0), 2, { tex = "storm", color = WHITE, size = { 7, 11 }, life = { 0.34, 0.42 }, speed = { 0, 0.1 } })
	G.shake(0.55)
	Kit.sound("boom", from, 0.9)
end
function Fx.relic(id: string, from: Vector3, dir: Vector3) if swings[id] then swings[id](from, dir) end end
-- a crescent of light that flies out from a scythe cut
function on.Arc(from, look, reach)
	local level = look * V(1, 0, 1)
	level = level.Magnitude > 0.05 and level.Unit or Vector3.zAxis
	local at = CFrame.lookAlong(from + V(0, 1.5, 0), level)
	local moon = prop("FX_CRESCENT", 0.5)
	if moon then
		task.spawn(function()
			local t, body = 0, moon:FindFirstChildWhichIsA("BasePart", true)
			while t < 0.34 do
				t += task.wait()
				local u = math.min(1, t / 0.34)
				moon:ScaleTo(0.5 + u * 1.1)
				moon:PivotTo(at * CFrame.new(0, 0, -4 - (reach - 2) * u))
				if body then body.Transparency = math.max(0, u - 0.6) * 2.5 end
			end
			moon:Destroy()
		end)
	end
	for i = -6, 6 do
		local a = math.rad(i * 11)
		local p = Fx.part(V(1.3, 0.12, 0.9 - math.abs(i) * 0.1), at * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -4), mix(BLOOD, WHITE, 0.3 - math.abs(i) * 0.05))
		Kit.tween(p, 0.32, { CFrame = at * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -reach), Size = V(3.4, 0.1, 0.3), Transparency = 1 }).Completed:Once(function() p:Destroy() end)
		if i % 2 == 0 then G.streaks((at * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, -5)).Position, BLOOD, 3, 46, 0.5, (at * CFrame.Angles(0, -a, 0)).LookVector, 12) end
	end
	G.flash(at * V(0, 0, -6), BLOOD, 11, 0.22, 2)
	G.light(at * V(0, 0, -6), BLOOD, 24, 4, 0.25)
	G.shake(0.22, from, 40)
	Kit.sound("swing", from, 0.6)
end
function on.Storm(points)
	G.blast(points[1], 10, BOLT, 0.6)
	for i = 2, #points do
		local a, b = points[1], points[i]
		for k = 1, 5 do
			local to = k == 5 and b or a:Lerp(b, 1 / (6 - k)) + V(math.random(-2, 2), math.random(-1, 2), math.random(-2, 2))
			G.ray(a, to, BOLT, 1.1, 0.16 + math.random() * 0.2)
			a = to
		end
		G.ray(points[1], b, BOLT, 2.4, 0.3, math.random(-4, 4), "bolt")
		G.emit(b, 3, { tex = "arc", color = mix(BOLT, WHITE, 0.4), size = { 2, 4.5 }, life = { 0.12, 0.3 }, speed = { 0, 4 } })
		G.emit(b, 1, { tex = "storm", color = WHITE, size = { 4, 6 }, life = { 0.3, 0.4 }, speed = { 0, 0.1 } })
		G.hit(b, BOLT, 1)
		G.sparks(b, BOLT, 8, 26, 0.5)
	end
	Kit.sound("shot", points[1], 0.5) Kit.sound("boom", points[1], 1.6)
end

return A
