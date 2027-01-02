--!nocheck
-- New melee effects: a painted slash that follows the real path of the blade, and a hit with its own look for each weapon.
-- Needs only Client.Hands (for the path). Textures: the Beams, Impact, Ground, Specs and Fire pages of Zonito's library.
-- A slash is 4 beams and a hit about 20 particles, all kept and used again.
--   A.swing(id, blow, lands, side, view)   view() gives the eye's CFrame. lands: seconds until the blow lands
--   A.hit(id, at, way, eye, last, floor)   way: where the blade travels. last: the blow that ends a combo. floor: a point on the ground, for cracks
local RunService = game:GetService("RunService")
local Hands = require(script.Parent.Hands)
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local A = { calm = false, low = false, clock = os.clock }

A.tex = {
	torn = "rbxassetid://4480871448", crisp = "rbxassetid://11744201766", soft = "rbxassetid://77697894692017", streaks = "rbxassetid://81955922678015", hair = "rbxassetid://5699911427", fray = "rbxassetid://93019719651495",
	star = "rbxassetid://16880058174", chunks = "rbxassetid://16879957895", spike = "rbxassetid://14052683457", burst = "rbxassetid://18350947061", arrow = "rbxassetid://104431684789902", shatter = "rbxassetid://16880024457",
	crack = "rbxassetid://13791531657", rocks = "rbxassetid://15441282898", bits = "rbxassetid://18569840034", leaf = "rbxassetid://13802408466", flame = "rbxassetid://13990048171", boom = "rbxassetid://16924803990",
	spark = "rbxassetid://108560630798882", smoke = "rbxassetid://133943338601288", ring = "rbxassetid://74809064373880", glow = "rbxassetid://73708638472099",
}
-- near, tip: the ends of the cutting edge from the grip. time: how long before and after the hit the slash is drawn. hang: how long it stays after that.
-- long: how much of the swing it covers. wide: studs. layers: texture, color, width, clear, glow (how much it adds light), bright
local L = {
	pitchfork = { near = V(0, -1.47, -1.58), tip = V(0, -1.47, -2.78), out = 0.7, time = 0.12, hang = 0.14, long = 1.7, wide = 1.5, color = rgb(255, 196, 128),
		layers = { { "soft", rgb(74, 44, 24), 1.25, 0.35, 0, 1 }, { "streaks", rgb(255, 190, 120), 1, 0.1, 0.4, 1.3 }, { "crisp", rgb(255, 246, 226), 0.55, 0, 0.8, 2 } } },
	broadsword = { near = V(0, 0, -1.65), tip = V(0, 0, -6.2), out = 0.78, time = 0.15, hang = 0.16, long = 1.8, wide = 1.9, color = rgb(176, 206, 255),
		layers = { { "soft", rgb(38, 52, 92), 1.2, 0.3, 0, 1 }, { "torn", rgb(150, 186, 250), 1, 0.22, 0.3, 1.2 }, { "crisp", rgb(240, 247, 255), 0.7, 0, 0.8, 2.2 } } },
	battleaxe = { near = V(0, -1.2, -1), tip = V(0, -1.1, -3.1), out = 0.6, time = 0.18, hang = 0.2, long = 1.7, wide = 2.6, color = rgb(255, 176, 48),
		layers = { { "soft", rgb(96, 34, 6), 1.25, 0.15, 0, 1 }, { "torn", rgb(255, 140, 26), 1, 0.05, 0.25, 1.3 }, { "streaks", rgb(255, 214, 96), 0.8, 0, 0.5, 1.6 }, { "crisp", rgb(255, 250, 220), 0.45, 0, 0.9, 2.4 } } },
	hedgefang = { near = V(0, -0.35, -0.85), tip = V(0, -0.3, -2.5), out = 0.8, time = 0.1, hang = 0.1, long = 1.7, wide = 0.95, color = rgb(146, 240, 70),
		layers = { { "soft", rgb(20, 66, 18), 1.3, 0.25, 0, 1 }, { "hair", rgb(130, 236, 60), 1, 0, 0.35, 1.4 }, { "crisp", rgb(244, 255, 214), 0.6, 0, 0.8, 2 } } },
	katana = { near = V(0, 0.03, -1.75), tip = V(0, 0.65, -5.9), out = 0.92, time = 0.11, hang = 0.2, long = 2, wide = 1.25, color = rgb(70, 240, 216),
		layers = { { "soft", rgb(6, 54, 70), 1.3, 0.3, 0, 1 }, { "fray", rgb(60, 226, 210), 1, 0.05, 0.5, 1.5 }, { "crisp", rgb(232, 255, 252), 0.5, 0, 1, 3 } } },
	backfire = { near = V(0, 0.1, -0.5), tip = V(0, 0.1, -1.3), out = 0.5, time = 0.12, hang = 0.12, long = 1.6, wide = 1.7, color = rgb(255, 120, 36), punch = true,
		layers = { { "soft", rgb(110, 22, 4), 1.25, 0.2, 0.1, 1 }, { "hair", rgb(255, 110, 24), 1, 0, 0.6, 1.8 }, { "fray", rgb(255, 224, 120), 0.55, 0, 0.9, 2.4 } } },
}
A.looks = L

local bin = Instance.new("Folder")
bin.Name = "SlashArt"
bin.Parent = workspace
local hub = Instance.new("Part")
hub.Name, hub.Anchored, hub.CanCollide, hub.CanQuery, hub.CanTouch, hub.Transparency, hub.Size, hub.CFrame, hub.Parent = "Hub", true, false, false, false, 1, Vector3.one, CF(), bin

-- SLASHES ---------------------------------------------------------------------------
local ribbons, running = {}, nil
local function newRibbon()
	local r = { a = Instance.new("Attachment"), b = Instance.new("Attachment"), beams = {} }
	r.a.Parent, r.b.Parent = hub, hub
	for i = 1, 4 do
		local m = Instance.new("Beam")
		m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.LightInfluence = r.a, r.b, false, 20, 0
		m.TextureMode, m.TextureLength, m.TextureSpeed, m.Enabled, m.ZOffset = Enum.TextureMode.Stretch, 1, 0, false, i * 0.02
		m.Parent = hub
		r.beams[i] = m
	end
	table.insert(ribbons, r)
	return r
end
local function rest(r) r.q = nil for _, m in r.beams do m.Enabled = false end end
local function ease(u) return 1 - (1 - u) * (1 - u) end
-- Places the beams for the moment t of a blow. Returns false when it is over
local function place(r, q, t: number): boolean
	local k = q.k
	local from, last = q.hit - k.time, q.hit + k.time
	if t < from then return true end
	local gone = math.max(0, t - last) / k.hang
	if gone >= 1 then return false end
	local eye = gone == 0 and q.view() or q.eye
	q.eye = eye
	local head = math.min(t, last)
	local tail = math.max(from, head - k.time * k.long)
	tail += (head - tail) * 0.55 * ease(gone) -- the tail catches up at the end
	if head - tail < 0.006 then return true end
	local out = k.near:Lerp(k.tip, k.out)
	local function path(u) return Hands.path(q.id, q.blow, u, -out.Z, -out.Y, q.side) end
	local function ends(u)
		local p = path(u)
		local d = path(u + 0.005) - path(u - 0.005)
		d = d.Magnitude > 1e-3 and d.Unit or Vector3.xAxis
		-- the ribbon lies in the way of the blade, turned toward the eye enough to be seen
		local blade = Hands.path(q.id, q.blow, u, -k.tip.Z, -k.tip.Y, q.side) - Hands.path(q.id, q.blow, u, -k.near.Z, -k.near.Y, q.side)
		local flat = d:Cross(-p).Unit
		if flat:Dot(blade) < 0 then flat = -flat end
		local w = k.punch and flat or (blade.Unit * 0.45 + flat).Unit
		return p, d, w
	end
	local p0, d0, w0 = ends(head)
	local p1, d1, w1 = ends(tail)
	if w0:Dot(w1) < 0 then w1 = -w1 end
	w0 = (w0 - d0 * w0:Dot(d0)).Unit
	w1 = (w1 - d1 * w1:Dot(d1)).Unit
	local mid = path((head + tail) / 2) - (p0 + p1) / 2
	local side = d1 - d0 -- at the head the curve leaves backward, at the tail it arrives backward
	local far = (p0 - p1).Magnitude
	local bend = side.Magnitude > 0.05 and math.clamp(mid:Dot(side) / side:Dot(side) * 8 / 3, far * 0.2, far * 1.4) or far / 3
	r.a.WorldCFrame = eye * CFrame.fromMatrix(p0, -d0, w0)
	r.b.WorldCFrame = eye * CFrame.fromMatrix(p1, -d1, w1)
	local grow = math.min(1, (head - from) / (k.time * 0.6))
	for i, m in r.beams do
		local q2 = k.layers[i]
		if not q2 then m.Enabled = false continue end
		local w = k.wide * q2[3] * (0.35 + 0.65 * grow) * (1 - 0.65 * gone * gone)
		-- each layer keeps its outer edge on the same line
		m.Width0, m.Width1, m.CurveSize0, m.CurveSize1 = w, w * 0.55, bend, bend
		local c = q2[4] + (1 - q2[4]) * gone ^ (i == 1 and 1 or 1.6)
		if A.calm then c = 1 - (1 - c) * 0.5 end
		m.Transparency = NumberSequence.new(c, math.min(1, c + 0.35))
		m.Enabled = not (A.low and i == 1)
	end
	return true
end
local function draw()
	local now, left = A.clock(), false
	for _, r in ribbons do if r.q then if place(r, r.q, now - r.q.at) then left = true else rest(r) end end end
	if not left and running then running:Disconnect() running = nil end
end
A.draw = draw
function A.swing(id: string, blow: number, lands: number, side: number, view)
	local k = L[id]
	if not k then return end
	local r
	for _, x in ribbons do if not x.q then r = x break end end
	if not r then if #ribbons >= 6 then return end r = newRibbon() end
	r.q = { id = id, blow = blow, hit = lands, side = side, k = k, at = A.clock(), view = view }
	for i, m in r.beams do
		local q = k.layers[i]
		if q then m.Texture, m.Color, m.LightEmission, m.Brightness = A.tex[q[1]], ColorSequence.new(q[2]:Lerp(WHITE, 0.15), q[2]), q[5], q[6] end
	end
	running = running or RunService.PreRender:Connect(draw)
end

-- HITS ------------------------------------------------------------------------------
-- Each kind of particle is set up once, with a few emitters that are used in turn
local kinds = {}
local function seq(...) local q, k = { ... }, {} for i = 1, #q, 2 do table.insert(k, NumberSequenceKeypoint.new(q[i], q[i + 1])) end return NumberSequence.new(k) end
local HOLD = seq(0, 0, 0.6, 0.05, 1, 1)
local function kind(name, n, q)
	local list = {}
	for i = 1, n do
		local a, p = Instance.new("Attachment"), Instance.new("ParticleEmitter")
		p.Enabled, p.Texture, p.LightInfluence, p.LightEmission, p.Brightness = false, A.tex[q.tex], q.solid and 1 or 0, q.glow or 0.5, q.bright or 1.6
		p.FlipbookLayout = q.film and Enum.ParticleFlipbookLayout["Grid" .. q.film .. "x" .. q.film] or Enum.ParticleFlipbookLayout.None
		p.FlipbookMode = q.pick and Enum.ParticleFlipbookMode.Loop or Enum.ParticleFlipbookMode.OneShot
		if q.pick then p.FlipbookStartRandom, p.FlipbookFramerate = true, NumberRange.new(q.spin or 0) end
		p.Lifetime, p.Speed, p.SpreadAngle = NumberRange.new(q.life[1], q.life[2]), NumberRange.new(q.speed and q.speed[1] or 0.01, q.speed and q.speed[2] or 0.01), Vector2.new(q.spread or 0, q.spread or 0)
		p.Drag, p.Acceleration, p.Transparency = q.drag or 0, V(0, -(q.fall or 0), 0), q.clear or HOLD
		p.EmissionDirection = Enum.NormalId.Front
		p.Orientation = q.long and Enum.ParticleOrientation.VelocityParallel or q.flat and Enum.ParticleOrientation.VelocityPerpendicular or Enum.ParticleOrientation.FacingCamera
		p.Squash, p.ZOffset = NumberSequence.new(q.long or 0), q.front or 0
		if q.turn then p.Rotation, p.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-q.turn, q.turn) end
		p.Parent, a.Parent = a, hub
		list[i] = { a = a, p = p }
	end
	kinds[name] = { q = q, list = list, i = 0 }
end
kind("star", 3, { tex = "star", film = 4, life = { 0.24, 0.24 }, glow = 0.7, bright = 2.4, front = 1.5, turn = 0 })
kind("chunks", 3, { tex = "chunks", film = 4, life = { 0.3, 0.3 }, glow = 0.3, bright = 1.6, front = 1.2, turn = 0 })
kind("shatter", 3, { tex = "shatter", film = 4, life = { 0.28, 0.28 }, glow = 0.5, bright = 2, front = 1.3, turn = 0 })
kind("burst", 3, { tex = "burst", film = 2, life = { 0.2, 0.2 }, glow = 0.4, bright = 1.8, front = 1.2, turn = 0 })
kind("spike", 3, { tex = "spike", film = 2, life = { 0.16, 0.16 }, glow = 0.6, bright = 2.2, front = 1.4 })
kind("boom", 2, { tex = "boom", film = 4, life = { 0.5, 0.5 }, glow = 0.35, bright = 1.5, front = 1, turn = 0 })
kind("flame", 4, { tex = "flame", film = 4, life = { 0.18, 0.3 }, speed = { 3, 9 }, spread = 24, glow = 0.4, bright = 1.6, turn = 40 })
kind("sparks", 4, { tex = "spark", life = { 0.14, 0.36 }, speed = { 16, 46 }, spread = 32, drag = 4, fall = 26, long = 1.2, glow = 1, bright = 3, clear = seq(0, 0, 0.7, 0.2, 1, 1) })
kind("bits", 3, { tex = "bits", film = 4, pick = true, spin = 22, life = { 0.45, 0.8 }, speed = { 9, 24 }, spread = 46, drag = 1, fall = 62, glow = 0, bright = 1.1, solid = true, turn = 260, clear = seq(0, 0, 0.85, 0, 1, 1) })
kind("rocks", 2, { tex = "rocks", film = 2, pick = true, life = { 0.5, 0.95 }, speed = { 12, 28 }, spread = 44, drag = 0.6, fall = 72, glow = 0, bright = 1.1, solid = true, turn = 320, clear = seq(0, 0, 0.85, 0, 1, 1) })
kind("leaf", 3, { tex = "leaf", film = 4, pick = true, spin = 24, life = { 0.5, 0.95 }, speed = { 6, 18 }, spread = 60, drag = 3, fall = 14, glow = 0.15, bright = 1.3, turn = 200, clear = seq(0, 0, 0.75, 0, 1, 1) })
kind("dust", 3, { tex = "smoke", film = 4, life = { 0.45, 0.85 }, speed = { 5, 13 }, spread = 70, drag = 4, fall = -2, glow = 0, bright = 1, solid = true, turn = 60, clear = seq(0, 0.35, 0.5, 0.6, 1, 1) })
kind("crack", 2, { tex = "crack", film = 4, life = { 0.9, 0.9 }, flat = true, glow = 0.1, bright = 1.2, turn = 0 })
kind("ring", 3, { tex = "ring", life = { 0.26, 0.26 }, flat = true, glow = 0.8, bright = 2, clear = seq(0, 0.1, 1, 1) })
kind("glow", 3, { tex = "glow", life = { 0.12, 0.12 }, glow = 1, bright = 1.5, front = 0.5, clear = seq(0, 0.35, 1, 1) })
-- color2: what it turns into. grow: how much bigger it gets. rot: how it is turned, in degrees
local function puff(name, at, dir, n, size, color, color2, grow, rot)
	local k = kinds[name]
	n = n == 1 and 1 or math.ceil(n * (A.low and 0.4 or 1))
	k.i = k.i % #k.list + 1
	local e = k.list[k.i]
	e.a.WorldCFrame = CFrame.lookAlong(at, dir, math.abs(dir.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis)
	local w = n > 1 and 0.35 or 0
	e.p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size, size * w), NumberSequenceKeypoint.new(1, size * (grow or 1), size * (grow or 1) * w) })
	e.p.Color = ColorSequence.new(color, color2 or color)
	if rot then e.p.Rotation = NumberRange.new(rot) end
	e.p:Emit(n)
end
A.puff = puff
-- the cut itself: a white slit across the body that opens and closes
local cuts = {}
local function cut(at: Vector3, way: Vector3, long: number, wide: number, color: Color3, life: number)
	local c
	for _, x in cuts do if not x.on then c = x break end end
	if not c then
		if #cuts >= 6 then return end
		c = { a = {}, m = {} }
		for i = 1, 3 do c.a[i] = Instance.new("Attachment") c.a[i].Parent = hub end
		for i = 1, 4 do
			local m = Instance.new("Beam")
			m.FaceCamera, m.Segments, m.LightInfluence, m.LightEmission, m.Brightness, m.ZOffset = true, 1, 0, 1, i > 2 and 3 or 1.6, i > 2 and 1.6 or 1.5
			m.Attachment0, m.Attachment1, m.Parent = c.a[2], c.a[i % 2 == 1 and 1 or 3], hub
			c.m[i] = m
		end
		table.insert(cuts, c)
	end
	c.on = true
	local born = A.clock()
	local con
	local function step()
		local u = (A.clock() - born) / life
		if u >= 1 then
			for _, m in c.m do m.Enabled = false end
			c.on = false
			con:Disconnect()
			return
		end
		local reach = long / 2 * (0.5 + 0.5 * ease(math.min(1, u * 3)))
		local w = wide * (1 - u) ^ 1.5
		c.a[1].WorldPosition, c.a[2].WorldPosition, c.a[3].WorldPosition = at - way * reach, at, at + way * reach
		for i, m in c.m do
			m.Width0, m.Width1, m.Enabled = w * (i > 2 and 0.4 or 1.5), 0, true
			m.Color = ColorSequence.new(i > 2 and WHITE or color)
			m.Transparency = NumberSequence.new(i > 2 and 0 or 0.45)
		end
	end
	con = RunService.PreRender:Connect(step)
	step()
end
-- the angle of a direction as the eye sees it, for pictures that point somewhere
local function angle(eye: CFrame, way: Vector3): number
	local v = eye:VectorToObjectSpace(way)
	return -math.deg(math.atan2(v.Y, v.X))
end
local STEEL, DUST = rgb(255, 214, 150), rgb(150, 132, 108)
local HIT = {}
function HIT.pitchfork(at, way, eye, last, floor)
	cut(at, way, 3.4, 0.26, rgb(255, 190, 120), 0.2)
	puff("shatter", at, way, 1, 2.3, rgb(255, 236, 205), rgb(255, 170, 90), 1.25)
	puff("sparks", at, way, 7, 0.34, WHITE, rgb(255, 150, 60))
	puff("bits", at, way + V(0, 0.5, 0), 4, 0.34, rgb(196, 150, 104))
end
function HIT.broadsword(at, way, eye, last, floor)
	cut(at, way, 5, 0.34, rgb(120, 170, 255), 0.24)
	puff("star", at, way, 1, 3.1, rgb(236, 244, 255), rgb(130, 176, 255), 1.2)
	puff("spike", at + way * 0.9, way, 1, 2, rgb(214, 230, 255), nil, 1.3, angle(eye, way))
	puff("sparks", at, way, 12, 0.42, WHITE, rgb(130, 180, 255))
end
function HIT.battleaxe(at, way, eye, last, floor)
	cut(at, way, 4.4, 0.7, rgb(255, 140, 20), 0.22)
	puff("glow", at, way, 1, 5, rgb(255, 150, 40))
	puff("burst", at, way, 1, 3.6, rgb(255, 232, 150), rgb(255, 120, 10), 1.5)
	puff("shatter", at, way, 1, 3.6, rgb(255, 246, 210), rgb(255, 150, 30), 1.3)
	puff("sparks", at, way, 14, 0.55, WHITE, rgb(255, 130, 20))
	puff("rocks", at, way + V(0, 0.6, 0), 7, 0.5, rgb(190, 176, 158))
	if floor then
		puff("crack", floor + V(0, 0.08, 0), Vector3.yAxis, 1, 4.6, rgb(255, 170, 60), rgb(70, 40, 20))
		puff("dust", floor + V(0, 0.4, 0), Vector3.yAxis, 6, 1.4, DUST, nil, 2.2)
	end
end
function HIT.hedgefang(at, way, eye, last, floor)
	local up = eye.LookVector:Cross(way).Unit
	cut(at, way, last and 4.2 or 2.4, last and 0.3 or 0.18, rgb(120, 240, 60), 0.16)
	if last then
		-- both blades: a cross, and red under the green
		cut(at, (way * 0.4 + up).Unit, 4.2, 0.3, rgb(255, 70, 60), 0.26)
		puff("star", at, way, 1, 3.4, rgb(240, 255, 200), rgb(130, 230, 50), 1.25)
		puff("sparks", at, way, 10, 0.4, rgb(255, 120, 100), rgb(200, 20, 30))
	end
	puff("leaf", at, way + V(0, 0.5, 0), last and 9 or 3, 0.4, rgb(150, 226, 70), rgb(66, 130, 40))
	puff("sparks", at, way, 5, 0.26, WHITE, rgb(140, 240, 70))
end
function HIT.katana(at, way, eye, last, floor)
	cut(at, way, 7.5, 0.2, rgb(40, 240, 220), 0.3)
	puff("star", at, way, 1, 1.9, rgb(230, 255, 252), rgb(70, 236, 220), 0.9)
	puff("sparks", at, way, 9, 0.3, WHITE, rgb(50, 226, 210))
	-- a breath later the cut opens
	task.delay(0.09, function()
		cut(at + V(0, 0.15, 0), way, 5, 0.42, rgb(40, 240, 220), 0.18)
		puff("sparks", at, -way, 6, 0.3, WHITE, rgb(50, 226, 210))
	end)
end
function HIT.backfire(at, way, eye, last, floor)
	local look = eye.LookVector
	if last then
		puff("glow", at, look, 1, 9, rgb(255, 130, 30))
		puff("boom", at, look, 1, 7.5, WHITE, nil, 1.35)
		puff("burst", at, look, 1, 6, rgb(255, 236, 160), rgb(255, 90, 10), 1.6)
		puff("sparks", at, V(0, 1, 0) - look, 22, 0.6, WHITE, rgb(255, 110, 20))
		puff("rocks", at, V(0, 1, 0) - look * 0.5, 8, 0.45, rgb(120, 104, 92))
		if floor then
			puff("crack", floor + V(0, 0.08, 0), Vector3.yAxis, 1, 8, rgb(255, 130, 30), rgb(50, 24, 14))
			puff("ring", floor + V(0, 0.3, 0), Vector3.yAxis, 1, 3, rgb(255, 150, 60), rgb(255, 70, 10), 5)
			puff("dust", floor + V(0, 0.5, 0), Vector3.yAxis, 8, 2, rgb(92, 80, 74), nil, 2.4)
		end
		return
	end
	puff("glow", at, look, 1, 4, rgb(255, 130, 30))
	puff("ring", at - look * 0.3, look, 1, 1, rgb(255, 190, 110), rgb(255, 90, 20), 4.2)
	puff("star", at, look, 1, 3, rgb(255, 240, 190), rgb(255, 120, 20), 1.3)
	puff("flame", at, -look, 4, 1.3, WHITE, nil, 1.3)
	puff("sparks", at, look, 9, 0.42, WHITE, rgb(255, 110, 20))
end
function A.hit(id: string, at: Vector3, way: Vector3, eye: CFrame, last: boolean?, floor: Vector3?)
	if HIT[id] then HIT[id](at, way.Unit, eye, last, floor) end
end
-- fire out of the back of a fist while it flies
function A.exhaust(at: Vector3, dir: Vector3) puff("flame", at, dir, 2, 0.7, WHITE, nil, 0.4) end
return A
