-- Light, particles and impact: glows, rays, shockwaves, sparks, camera shake and screen tint. Fx and ArcanaFx draw with these.
-- G.detail falls by itself when the game runs slowly, and fewer particles are made.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local Kit = require(script.Parent.Kit)
local Art = require(game:GetService("ReplicatedStorage").Shared.EffectArt)
local V, rgb = Vector3.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)

local G = { detail = 1 }
-- The particle pictures. To use others, change them in Shared.EffectArt.
G.tex = {
	spark = Art.spark_glint, streak = Art.spark_streak, spray = Art.spark_spray, arc = Art.spark_arc, soft = Art.soft_glow,
	flame = "rbxasset://textures/particles/fire_main.dds", -- for jets and burning ground. "fire" is a round explosion
	smoke = Art.smoke_flip, fire = Art.fire_burst_flip, collapse = Art.bh_collapse_flip, muzzle = Art.muzzle_2x2,
	feather = Art.hit_feather, honey = Art.hit_honey, pulse = Art.hit_pulse, petal = Art.hit_petal,
	-- box: gold star burst. cinder: a standing flame. swirl: a purple ring. storm: arcs. goo: green bubbles. bloom: a green flower
	box = Art.fx_box_flip, cinder = Art.fx_cinder_flip, swirl = Art.fx_eventide_flip, storm = Art.fx_storm_flip, goo = Art.fx_spitter_flip, bloom = Art.fx_tree_flip,
	flare = Art.fx_flare, shard = Art.fx_shard,
	spore = Art.titan_spore_flip, air = Art.titan_air_flip, fist = Art.titan_fist_flip, kiln = Art.titan_kiln_flip, drill = Art.titan_drill_flip,
}
-- these play like a film over the particle's life
local FILM = { spore = true, air = true, fist = true, kiln = true, drill = true, smoke = true, fire = true, collapse = true, box = true, cinder = true, swirl = true, storm = true, goo = true, bloom = true }
-- painted in full color, so they are drawn as they are
local PAINTED = { spore = true, air = true, fist = true, kiln = true, drill = true, box = true, cinder = true, swirl = true, storm = true, goo = true, bloom = true }
local bin = Instance.new("Folder")
bin.Name = "Glow"
bin.Parent = workspace
local hub = Instance.new("Part") -- everything hangs on this unseen part
hub.Name, hub.Anchored, hub.CanCollide, hub.CanQuery, hub.CanTouch, hub.Transparency, hub.Size = "Hub", true, false, false, false, 1, Vector3.one
hub.CFrame, hub.Parent = CFrame.new(), bin

local function seq(list) -- { time, value, time, value, ... }
	local k = {}
	for i = 1, #list, 2 do table.insert(k, NumberSequenceKeypoint.new(list[i], list[i + 1])) end
	return NumberSequence.new(k)
end
local FADE = seq({ 0, 0.1, 0.6, 0.35, 1, 1 })
local SOLIDISH = seq({ 0, 0, 0.75, 0.05, 1, 1 })
local PUFF = seq({ 0, 1, 0.15, 0.45, 1, 1 })
local function eye(): Vector3 return workspace.CurrentCamera.CFrame.Position end
local function seen(pos: Vector3): boolean return (pos - eye()).Magnitude < 420 end

-- PARTICLES ---------------------------------------------------------------------
-- Emitters are kept and used again, because a brand new one may skip its first burst.
local pool = {}
local function emitter(life: number)
	local now = os.clock()
	for _, e in pool do if e.free < now then e.free = now + life return e end end
	if #pool > 90 then return nil end
	local a = Instance.new("Attachment")
	local p = Instance.new("ParticleEmitter")
	p.Enabled, p.Parent = false, a
	a.Parent = hub
	local e = { a = a, p = p, free = now + life }
	table.insert(pool, e)
	return e
end
-- size grows or shrinks by scale, and wild makes some of them bigger or smaller than the rest
local function sized(q, scale: number)
	local s, w = q.size or { 0.6, 0 }, q.wild or 0
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, s[1] * scale, s[1] * scale * w), NumberSequenceKeypoint.new(1, s[2] * scale, s[2] * scale * w) })
end
-- q: tex, color, to (last color), size { first, last }, life { least, most }, speed { least, most }, spread, drag, fall, dir, long, solid, still (no turning), clear (see-through over its life), wild
local function dress(p: ParticleEmitter, q)
	p.EmissionDirection = q.dir and Enum.NormalId.Front or Enum.NormalId.Top
	local tex = q.tex or "spark"
	p.Texture = G.tex[tex]
	p.FlipbookLayout = FILM[tex] and Enum.ParticleFlipbookLayout.Grid4x4 or tex == "muzzle" and Enum.ParticleFlipbookLayout.Grid2x2 or Enum.ParticleFlipbookLayout.None
	p.FlipbookMode = FILM[tex] and Enum.ParticleFlipbookMode.OneShot or Enum.ParticleFlipbookMode.Loop
	p.FlipbookStartRandom, p.FlipbookFramerate = tex == "muzzle", NumberRange.new(0)
	p.Color = ColorSequence.new(q.color, q.to or q.color)
	p.Size = sized(q, 1)
	local life = q.life or { 0.3, 0.6 }
	p.Lifetime = NumberRange.new(life[1], life[2])
	local sp = q.speed or { 8, 24 }
	p.Speed = NumberRange.new(sp[1], sp[2])
	local spread = q.spread or 180
	p.SpreadAngle = Vector2.new(spread, spread)
	p.Drag, p.Acceleration = q.drag or 3, V(0, -(q.fall or 0), 0)
	p.LightEmission, p.LightInfluence, p.Brightness = q.solid and 0 or 1, q.solid and 1 or 0, q.solid and 1 or (tex == "fire" or tex == "collapse" or PAINTED[tex]) and 1.2 or tex == "flame" and 1.5 or 2.5
	if PAINTED[tex] then p.LightEmission = 0.65 end
	p.Transparency = q.clear or q.tex == "smoke" and PUFF or PAINTED[tex] and SOLIDISH or (tex == "collapse" or tex == "muzzle") and NumberSequence.new(0) or FADE
	p.Orientation = q.long and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera
	p.Squash = NumberSequence.new(q.long or 0)
	local fixed = q.long or q.still
	p.Rotation, p.RotSpeed = fixed and NumberRange.new(0) or NumberRange.new(0, 360), fixed and NumberRange.new(0) or NumberRange.new(-120, 120)
end
function G.emit(pos: Vector3, n: number, q)
	if not seen(pos) then return end
	n = math.ceil(n * G.detail * (G.lowParticles and 0.32 or 1))
	local e = emitter((q.life and q.life[2] or 0.6) + 0.1)
	if not e then return end
	e.a.CFrame = q.dir and CFrame.lookAlong(pos, q.dir) or CFrame.new(pos)
	dress(e.p, q)
	e.p:Emit(n)
end

-- KEPT EMITTERS: for what happens with every shot, hit and kill. Each effect owns a few emitters that are set up once and used in turn,
-- so a shot makes nothing new and never waits for a free one. There are several because one emitter can only stand in one place a frame.
local frame = 0 -- counts up, see PreRender below
local kept = {}
-- q is the same as for G.emit. dir only says that the effect has a direction. one: always exactly one particle
function G.keep(name: string, count: number, q)
	local list = table.create(count)
	for i = 1, count do
		local a, p = Instance.new("Attachment"), Instance.new("ParticleEmitter")
		p.Enabled = false
		dress(p, q)
		p.Parent, a.Parent = a, hub
		list[i] = { a = a, p = p, size = 1, color = q.color, frame = -1 }
	end
	kept[name] = { q = q, list = list, next = 0 }
end
function G.puff(name: string, pos: Vector3, dir: Vector3?, n: number, size: number?, color: Color3?)
	local k = kept[name]
	if not seen(pos) then return end
	-- rounded at random, so that a third of a particle shows up in every third shot
	n = k.q.one and 1 or math.floor(n * G.detail * (G.lowParticles and 0.32 or 1) + math.random())
	if n < 1 then return end
	local i = k.next % #k.list + 1
	local e = k.list[i]
	if e.frame == frame then return end -- all of them were used this frame
	k.next, e.frame = i, frame
	e.a.CFrame = dir and CFrame.lookAlong(pos, dir) or CFrame.new(pos)
	size = size or 1
	if size ~= e.size then e.size = size e.p.Size = sized(k.q, size) end
	if color and color ~= e.color then e.color = color e.p.Color = ColorSequence.new(color, k.q.to or color) end
	e.p:Emit(n)
end
-- A limit on how often something may happen: cap at once, then rate a second
function G.bucket(rate: number, cap: number): () -> boolean
	local left, at = cap, os.clock()
	return function()
		local now = os.clock()
		left, at = math.min(cap, left + (now - at) * rate), now
		if left < 1 then return false end
		left -= 1
		return true
	end
end
function G.sparks(pos, color, n, speed, size, dir, spread)
	G.emit(pos, n, { color = WHITE, to = color, size = { size or 0.7, 0 }, life = { 0.2, 0.6 }, speed = { speed * 0.3, speed }, fall = 30, dir = dir, spread = spread })
end
function G.streaks(pos, color, n, speed, size, dir, spread)
	G.emit(pos, n, { color = color:Lerp(WHITE, 0.5), to = color, size = { size or 0.8, 0 }, life = { 0.15, 0.4 }, speed = { speed * 0.5, speed }, tex = "streak", long = 1, drag = 4, dir = dir, spread = spread })
end
function G.smoke(pos, color, n, size, speed)
	G.emit(pos, n, { tex = "smoke", color = color, size = { size * 0.5, size }, life = { 0.6, 1.4 }, speed = { (speed or 8) * 0.3, speed or 8 }, drag = 2, fall = -4, solid = true })
end

-- GLOWS AND RAYS -------------------------------------------------------------------
-- A soft light that always faces the player. piece: fx_glow or fx_rays
local ALIAS = { fx_glow = "soft_glow", fx_rays = "light_rays" }
-- an effect picture as an ImageLabel
function G.art(piece: string, props)
	props.Image, props.BackgroundTransparency = Art[ALIAS[piece] or piece], 1
	return Kit.make("ImageLabel", props)
end
local function board(pos, piece, color, size, bright, clear)
	local a = Instance.new("Attachment")
	a.Position, a.Parent = pos, hub
	local b = Instance.new("BillboardGui")
	b.Size, b.LightInfluence, b.Brightness, b.ClipsDescendants, b.MaxDistance, b.StudsOffset = UDim2.fromScale(size, size), 0, bright or 1.5, false, 500, V(0, 0, 1.5)
	b.Adornee = a
	local art = G.art(piece, { Size = UDim2.fromScale(1, 1), ImageColor3 = color, ImageTransparency = clear or 0, Parent = b })
	b.Parent = a
	return a, b, art
end
G.board = board
-- One picture that grows (or shrinks) from one size to another, turning, and fades at the end
function G.card(pos: Vector3, piece: string, color: Color3, first: number, last: number, life: number, turn: number?, bright: number?)
	if not seen(pos) then return end
	local most = math.max(2, (pos - eye()).Magnitude * 1.5)
	first, last = math.min(first, most), math.min(last, most)
	local a, b, art = board(pos, piece, color, first, bright or 1.6)
	local shrink = last < first
	Kit.tween(b, life, { Size = UDim2.fromScale(last, last) }, Enum.EasingStyle.Quart, shrink and Enum.EasingDirection.In or Enum.EasingDirection.Out)
	if turn then Kit.tween(art, life, { Rotation = turn }, Enum.EasingStyle.Quad, shrink and Enum.EasingDirection.In or Enum.EasingDirection.Out) end
	if shrink then task.delay(life, function() a:Destroy() end)
	else Kit.tween(art, life, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() a:Destroy() end) end
end
-- A painted shockwave lying in the world, facing way
function G.shock(pos: Vector3, first: number, last: number, color: Color3, life: number, way: Vector3?, bright: number?)
	if not seen(pos) then return end
	way = way or Vector3.yAxis
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = true, false, false, false, false, 1
	p.CFrame = CFrame.lookAlong(pos, way, math.abs(way.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis)
	p.Size = V(first * 2, first * 2, 0.05)
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.LightInfluence, g.Brightness, g.CanvasSize = side, 0, bright or 2, Vector2.new(256, 256)
		local art = G.art("shockwave", { Size = UDim2.fromScale(1, 1), ImageColor3 = color, Parent = g })
		g.Parent = p
		Kit.tween(art, life, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	p.Parent = bin
	Kit.tween(p, life, { Size = V(last * 2, last * 2, 0.05) }, Enum.EasingStyle.Quart).Completed:Once(function() p:Destroy() end)
end
function G.flash(pos: Vector3, color: Color3, size: number, life: number, bright: number?)
	if not seen(pos) then return end
	-- never fills the whole view
	size = math.min(size, math.max(1.5, (pos - eye()).Magnitude * 0.9))
	local a, b, art = board(pos, "fx_glow", color:Lerp(WHITE, 0.2), size * 0.4, bright or 1.7)
	Kit.tween(b, life * 0.3, { Size = UDim2.fromScale(size, size) })
	Kit.tween(art, life, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() a:Destroy() end)
end
function G.rays(pos: Vector3, color: Color3, size: number, life: number, turn: number?, inward: boolean?)
	if not seen(pos) then return end
	size = math.min(size, math.max(2, (pos - eye()).Magnitude * 1.4))
	local a, b, art = board(pos, "fx_rays", color, inward and size or size * 0.25, 1.4, inward and 1 or 0.05)
	art.Rotation = math.random(360)
	Kit.tween(b, life, { Size = inward and UDim2.fromScale(size * 0.1, size * 0.1) or UDim2.fromScale(size, size) }, Enum.EasingStyle.Quart, inward and Enum.EasingDirection.In or Enum.EasingDirection.Out)
	Kit.tween(art, life, { Rotation = art.Rotation + (turn or 60), ImageTransparency = inward and 0 or 1 }).Completed:Once(function() a:Destroy() end)
end
function G.light(pos: Vector3, color: Color3, range: number, bright: number, life: number)
	if not seen(pos) then return end
	local a = Instance.new("Attachment")
	a.Position = pos
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, bright, a
	a.Parent = hub
	Kit.tween(l, life, { Brightness = 0 }).Completed:Once(function() a:Destroy() end)
end
-- The same for a gun's flash, from a few lights that are kept. Not with calm effects
local lamps = {}
function G.glint(pos: Vector3, color: Color3, range: number, bright: number, life: number)
	if G.calm or not seen(pos) then return end
	local q
	for _, l in lamps do if not l.life then q = l break end end
	if not q then
		if #lamps >= 6 then return end
		q = { a = Instance.new("Attachment"), l = Instance.new("PointLight") }
		q.l.Parent, q.a.Parent = q.a, hub
		table.insert(lamps, q)
	end
	q.a.Position, q.l.Color, q.l.Range, q.l.Brightness, q.l.Enabled = pos, color, range, bright, true
	q.born, q.life, q.bright = os.clock(), life, bright
end
-- A glowing ray between two points: wide soft light with a white core. kind: laser, bolt, helix or plasma
local RAYS = { laser = Art.beam_laser, bolt = Art.beam_bolt, helix = Art.beam_helix, plasma = Art.beam_plasma }
function G.ray(from: Vector3, to: Vector3, color: Color3, width: number, life: number, curl: number?, kind: string?)
	if (to - from).Magnitude < 0.3 then return end
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = from, to
	local long = (to - from).Magnitude
	for i, q in { { width, color, 0.78 }, { width * (kind and kind ~= "laser" and 2.2 or 1.7), color:Lerp(WHITE, 0.15), 0 }, { width * 0.2, color:Lerp(WHITE, 0.7), 0 } } do
		local ray = Instance.new("Beam")
		ray.Attachment0, ray.Attachment1, ray.FaceCamera, ray.Segments = a, b, true, curl and 12 or 1
		ray.Width0, ray.Width1, ray.Color, ray.LightEmission, ray.LightInfluence, ray.Brightness = q[1], q[1], ColorSequence.new(q[2]), 1, 0, 1.3
		ray.Transparency = NumberSequence.new(q[3])
		if i == 2 then
			ray.Texture, ray.Brightness = RAYS[kind or "laser"], 2
			ray.TextureMode, ray.TextureLength = Enum.TextureMode.Wrap, kind and kind ~= "laser" and math.min(long, q[1] * 4) or long
			ray.TextureSpeed = kind and kind ~= "laser" and 3 or 0
		end
		ray.CurveSize0, ray.CurveSize1 = curl or 0, -(curl or 0)
		ray.Parent = a
		Kit.tween(ray, life, { Width0 = 0, Width1 = 0 }, Enum.EasingStyle.Quad, i == 1 and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	end
	a.Parent, b.Parent = hub, hub
	task.delay(life, function() a:Destroy() b:Destroy() end)
end
-- A tall pillar of soft light
function G.pillar(pos: Vector3, color: Color3, width: number, height: number, life: number)
	if not seen(pos) then return end
	local a, b, art = board(pos + V(0, height * 0.3, 0), "fx_glow", color, 1, 1.6, 0)
	art.ScaleType = Enum.ScaleType.Stretch
	b.Size = UDim2.fromScale(width, height)
	Kit.tween(b, life, { Size = UDim2.fromScale(width * 0.1, height * 1.2) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	Kit.tween(art, life, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() a:Destroy() end)
end
-- A thin ring that runs outward (or inward when first is larger than last). way: which way it faces
function G.wave(pos: Vector3, first: number, last: number, color: Color3, life: number, way: Vector3?, thick: number?)
	if not seen(pos) then return end
	if math.max(first, last) > 5 then return G.shock(pos, first, last, color, life, way, 1 + (thick or 1.4) * 0.5) end -- big rings are painted, small ones drawn
	local c = Instance.new("CylinderHandleAdornment")
	thick = thick or 1.4
	c.CFrame = CFrame.lookAlong(pos, way or Vector3.yAxis, way and math.abs(way.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis)
	c.Height, c.Radius, c.InnerRadius, c.Color3, c.Transparency, c.Adornee = 0.15, first, math.max(0, first - thick), color, 0.15, hub
	c.Parent = hub
	Kit.tween(c, life, { Radius = last, InnerRadius = math.max(0, last - thick * 0.25) }, Enum.EasingStyle.Quart, last > first and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	Kit.tween(c, life, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() c:Destroy() end)
end
-- Everything an explosion needs. power: 0.3 is a small pop, 1 a grenade, 2 the biggest there is
function G.blast(pos: Vector3, r: number, color: Color3, power: number)
	G.flash(pos, color, r * 1.7, 0.35 + power * 0.1)
	if power >= 0.5 then G.rays(pos, color, r * 2.6, 0.4 + power * 0.15) end
	if power >= 0.45 then
		G.shock(pos - V(0, 0.8, 0), 1, r * 1.5, color, 0.45 + power * 0.2)
		G.card(pos, "lens_flare", color:Lerp(WHITE, 0.2), r * 0.6, r * (1.3 + power), 0.2 + power * 0.08, nil, 1.1)
		if color.R > 0.75 and color.B < 0.45 then G.emit(pos, 1, { tex = "fire", color = WHITE, size = { r * 0.9, r * 1.5 }, life = { 0.45, 0.6 }, speed = { 0, 2 } }) end
	end
	G.emit(pos, 2 + power * 3, { tex = "spray", color = color:Lerp(WHITE, 0.4), size = { r * 0.35, r * 0.8 }, life = { 0.15, 0.28 }, speed = { 1, 6 } })
	G.light(pos, color, math.min(60, r * 2.6), 4 + power * 4, 0.4 + power * 0.2)
	G.wave(pos - V(0, 1, 0), 0.5, r * 1.15, color, 0.4 + power * 0.15)
	G.streaks(pos, color, 12 + 14 * power, 40 + 45 * power, 0.7 + power * 0.4)
	G.sparks(pos, color, 12 + 16 * power, 26 + 24 * power, 0.5 + power * 0.3)
	G.smoke(pos, color:Lerp(rgb(40, 36, 40), 0.75), 3 + 4 * power, r * 0.55, r * 1.3)
	G.shake(0.16 + power * 0.3, pos, r * 3 + 40)
end
-- The end of a barrel at the moment it fires
function G.shot(pos: Vector3, dir: Vector3, color: Color3, power: number)
	G.flash(pos, color, 0.9 + power * 1.1, 0.07 + power * 0.05, 2)
	G.emit(pos, 1, { tex = "muzzle", color = color:Lerp(WHITE, 0.5), size = { 1.1 + power * 1.3, 1.5 + power * 1.7 }, life = { 0.05, 0.07 }, speed = { 0, 0.1 } })
	if power > 0.7 then G.card(pos, "lens_flare", color:Lerp(WHITE, 0.4), 2 + power, 3 + power * 2.4, 0.12) end
	G.light(pos, color, 12 + power * 8, 2 + power * 2.5, 0.12)
	G.streaks(pos, color, 3 + power * 6, 30 + 25 * power, 0.16 + power * 0.12, dir, 16)
	if power > 0.5 then G.emit(pos, 2 + power * 2, { tex = "smoke", color = color:Lerp(rgb(90, 88, 92), 0.7), size = { 0.2, 0.9 + power }, life = { 0.3, 0.7 }, speed = { 3, 9 }, spread = 24, dir = dir, solid = true }) end
	G.shake(0.05 + power * 0.11)
end
function G.hit(pos: Vector3, color: Color3, power: number?)
	power = power or 0.5
	G.flash(pos, color, 1.6 + power * 2.4, 0.14)
	G.emit(pos, 1 + power, { tex = "spray", color = color:Lerp(WHITE, 0.4), size = { 0.8 + power, 1.8 + power * 2 }, life = { 0.1, 0.18 }, speed = { 0, 1 } })
	if power >= 0.9 then G.shock(pos, 0.5, 3 + power * 2, color, 0.3, (eye() - pos).Unit) end
	G.streaks(pos, color, 4 + power * 6, 34, 0.3 + power * 0.3)
end
-- A cloud of sparks that stays on a part. Returns the emitter
function G.wear(part: BasePart, color: Color3, rate: number, size: number)
	local p = Instance.new("ParticleEmitter")
	p.Texture, p.Color, p.Size = G.tex.spark, ColorSequence.new(color:Lerp(WHITE, 0.4), color), NumberSequence.new(size, 0)
	p.Lifetime, p.Speed, p.SpreadAngle, p.Rate = NumberRange.new(0.4, 0.9), NumberRange.new(0.1, 0.5), Vector2.new(180, 180), rate * G.detail * (G.lowParticles and 0.32 or 1)
	p.LightEmission, p.LightInfluence, p.Brightness, p.Transparency, p.LockedToPart = 1, 0, 2, FADE, true
	p.Parent = part
	return p
end

-- CAMERA AND SCREEN --------------------------------------------------------------------
G.calm = false -- the player asked for less shaking and flashing
local trauma, fov, moodTo, mood, moodColor = 0, 0, 0, 0, WHITE
local shaken, widened = nil, 0
local grade = Instance.new("ColorCorrectionEffect")
grade.Name, grade.Parent = "WeaponGrade", Lighting
-- n: 0 to 1. With a place, it fades with distance
function G.shake(n: number, pos: Vector3?, reach: number?)
	if G.calm then return end
	if pos then n *= math.clamp(1 - (pos - eye()).Magnitude / (reach or 90), 0, 1) end
	trauma = math.min(1, math.max(trauma, n) + n * 0.25)
end
-- A steady tremble for as long as it is called each frame. It never builds up past n
function G.hum(n: number) if not G.calm then trauma = math.max(trauma, n) end end
function G.zoom(n: number) if not G.calm then fov = n end end -- a kick of the view: above 0 is wider
-- Darkens and tints the view for this frame. Call it every frame while it should last
function G.mood(n: number, color: Color3) if n > moodTo then moodTo, moodColor = n, color end end
function G.white(n: number) if G.calm then return end grade.Brightness = math.max(grade.Brightness, n) end

function G.start()
	task.spawn(function()
		local list = {}
		for _, id in Art do table.insert(list, id) end
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	local crawl = 0
	local slow, phone = 1 / 60, UIS.TouchEnabled and not UIS.KeyboardEnabled
	-- the shake is taken off again before the camera moves, so it never changes where the player aims
	RunService:BindToRenderStep("GlowUndo", Enum.RenderPriority.Camera.Value - 1, function()
		local cam = workspace.CurrentCamera
		if shaken then cam.CFrame *= shaken:Inverse() shaken = nil end
		if widened ~= 0 then cam.FieldOfView -= widened widened = 0 end
	end)
	RunService:BindToRenderStep("GlowShake", Enum.RenderPriority.Camera.Value + 4, function(dt)
		local cam = workspace.CurrentCamera
		slow += (math.min(dt, 0.1) - slow) * 0.02
		G.detail = math.min(phone and 0.55 or 1, math.clamp((1 / slow - 18) / 30, 0.25, 1))
		-- still slow with the fewest particles: the shadows of the sun go too
		crawl = slow > 1 / 26 and crawl + dt or 0
		if crawl > 8 then crawl = -1e9 game:GetService("Lighting").GlobalShadows = false end
		if trauma > 0.01 then
			local n, t = trauma * trauma, os.clock() * 22
			shaken = CFrame.Angles(math.noise(t, 0) * n * 0.11, math.noise(0, t) * n * 0.11, math.noise(t, t) * n * 0.14)
			cam.CFrame *= shaken
			trauma = math.max(0, trauma - dt * 1.7)
		end
		if math.abs(fov) > 0.05 then
			widened = math.clamp(cam.FieldOfView + fov, 20, 110) - cam.FieldOfView
			cam.FieldOfView += widened
			fov *= math.exp(-dt * 7)
		end
		mood += (moodTo - mood) * math.min(1, dt * 10)
		moodTo = 0
		grade.Saturation, grade.Contrast = -mood * 0.45, mood * 0.25
		grade.TintColor = WHITE:Lerp(moodColor, mood * 0.6)
		grade.Brightness = grade.Brightness > 0.004 and grade.Brightness * math.exp(-dt * 9) or 0
	end)
end

local debris = game:GetService("Debris")
local tween = game:GetService("TweenService")

-- BLOOD ---------------------------------------------------------------------------
-- Drops fly out, fall and leave a splat where they land. A kill also leaves a pool. "Zombie blood" in Quests, Settings turns it all off.
local RED, DEEP = rgb(158, 14, 20), rgb(96, 8, 14)
local drops, spare, stains = {}, {}, {}
local floorParams
local function floorAt(pos: Vector3): RaycastResult?
	if not floorParams then
		floorParams = RaycastParams.new()
		floorParams.FilterType, floorParams.RespectCanCollide = Enum.RaycastFilterType.Include, true
		floorParams.FilterDescendantsInstances = { workspace.Terrain, workspace:WaitForChild("Map"), workspace:WaitForChild("Farm") }
	end
	local r = workspace:Raycast(pos + V(0, 2, 0), V(0, -40, 0), floorParams)
	return r and r.Material ~= Enum.Material.Water and r or nil
end
local function stain(at: Vector3, normal: Vector3, size: number, life: number, grow: number)
	local most = G.lowParticles and 24 or math.floor(30 + 40 * G.detail)
	while #stains >= most do
		local old = table.remove(stains, 1)
		if old.Parent then old:Destroy() end
	end
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Material, p.Color = "Blood", Enum.PartType.Cylinder, Enum.Material.SmoothPlastic, DEEP:Lerp(RED, math.random() * 0.5)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Reflectance = true, false, false, false, false, 0.05
	-- each stain sits a hair higher or lower, so that they never flicker over one another
	local thick = 0.05 + math.random() * 0.06
	local wide = size * (0.75 + math.random() * 0.5)
	p.CFrame = CFrame.lookAlong(at + normal * 0.02, normal) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(math.random() * 6.28, 0, 0)
	p.Size = V(thick, size * 0.25, wide * 0.25)
	p.Parent = bin
	table.insert(stains, p)
	tween:Create(p, TweenInfo.new(grow, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = V(thick, size, wide) }):Play()
	tween:Create(p, TweenInfo.new(1.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, life), { Transparency = 1 }):Play()
	debris:AddItem(p, life + 1.6)
end
local function drop(pos: Vector3, vel: Vector3, size: number, ground: RaycastResult?)
	if #drops > (G.lowParticles and 30 or 110 * G.detail) then return end
	local p = table.remove(spare)
	if not p then
		p = Instance.new("Part")
		p.Name, p.Shape, p.Material = "BloodDrop", Enum.PartType.Ball, Enum.Material.SmoothPlastic
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	end
	p.Size, p.Color, p.Position, p.Parent = Vector3.one * size, RED:Lerp(DEEP, math.random()), pos, bin
	table.insert(drops, { part = p, pos = pos, vel = vel, size = size, ground = ground, born = os.clock() })
end
RunService.PreRender:Connect(function(dt)
	if #drops == 0 then return end
	local parts, frames = {}, {}
	for i = #drops, 1, -1 do
		local d = drops[i]
		d.vel -= V(0, 70 * dt, 0)
		d.pos += d.vel * dt
		local g = d.ground
		local under = g and (d.pos - g.Position):Dot(g.Normal) <= 0
		if under or os.clock() - d.born > 1.6 then
			if under and math.random() < (G.lowParticles and 0.2 or 0.55) then stain(d.pos - g.Normal * (d.pos - g.Position):Dot(g.Normal), g.Normal, d.size * (2.5 + math.random() * 3), 7, 0.12) end
			d.part.Parent = nil
			table.insert(spare, d.part)
			table.remove(drops, i)
		else
			table.insert(parts, d.part)
			table.insert(frames, CFrame.new(d.pos))
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)
G.keep("mist", 6, { tex = "smoke", color = RED, to = DEEP, solid = true, dir = true, speed = { 1, 8 }, spread = 50, size = { 1, 2.6 }, wild = 0.3, life = { 0.25, 0.55 } })
G.keep("gush", 8, { tex = "spray", color = RED, to = DEEP, solid = true, dir = true, speed = { 12, 34 }, spread = 22, size = { 1.1, 0.3 }, wild = 0.35, life = { 0.18, 0.42 }, fall = 40, long = 0.6 })
G.keep("killmist", 5, { tex = "smoke", color = RED, to = DEEP, solid = true, dir = true, speed = { 1, 8 }, spread = 65, size = { 1.9, 5 }, wild = 0.3, life = { 0.3, 0.6 } })
G.keep("killgush", 6, { tex = "spray", color = RED, to = DEEP, solid = true, dir = true, speed = { 10, 30 }, spread = 36, size = { 1.8, 0.4 }, wild = 0.35, life = { 0.22, 0.5 }, fall = 40, long = 0.6 })
local bloodRoom = G.bucket(30, 10) -- many turrets hitting a big wave at once don't need blood for every hit
-- pos: where it was hit. dir: which way the blow went. n: 1 for a hit, 2 for a headshot, 3 for a kill, more for a boss. Kills and the player's own hits always show
function G.blood(pos: Vector3, dir: Vector3, n: number, own: boolean?)
	if G.bloodOff or (pos - eye()).Magnitude > 160 then return end
	if not own and n < 3 and not bloodRoom() then return end
	local few = G.lowParticles
	-- a puff that hangs where the shot landed, a spray out of the back and a little toward the shooter
	if n > 3 then
		G.emit(pos, 2 + n * 2, { tex = "smoke", color = RED, to = DEEP, solid = true, dir = dir, speed = { 1, 7 }, spread = 60, size = { 0.9 + n * 0.35, 2 + n * 1.1 }, life = { 0.3, 0.6 } })
		G.emit(pos, 4 + n * 4, { tex = "spray", color = RED, to = DEEP, solid = true, dir = dir, speed = { 10, 26 }, spread = 32, size = { 0.9 + n * 0.3, 0.3 }, life = { 0.2, 0.45 }, fall = 40, long = 0.6 })
	elseif n == 3 then
		G.puff("killmist", pos, dir, 7)
		G.puff("killgush", pos, dir, 15)
	else
		G.puff("mist", pos, dir, 1 + n * 2)
		G.puff("gush", pos, dir, 3 + n * 5)
		G.puff("gush", pos, -dir, 1 + n)
	end
	local ground = floorAt(pos)
	for _ = 1, math.ceil((few and 2 or 5) * n * G.detail) do
		local out = dir * (6 + math.random() * 14) + V(math.random() - 0.5, math.random() * 0.9, math.random() - 0.5) * (12 + n * 5)
		drop(pos, out, 0.18 + math.random() * (0.2 + n * 0.07), ground)
	end
end
function G.pool(pos: Vector3, size: number)
	if G.bloodOff or (pos - eye()).Magnitude > 200 then return end
	local r = floorAt(pos + V(0, 2, 0))
	if not r then return end
	stain(r.Position, r.Normal, size, 14, 1.6)
	if G.lowParticles then return end
	for _ = 1, 4 do
		local a = math.random() * 6.28
		stain(r.Position + V(math.cos(a), 0, math.sin(a)) * size * (0.4 + math.random() * 0.4), r.Normal, size * (0.2 + math.random() * 0.25), 12, 0.8)
	end
end

-- SPENT CASES ---------------------------------------------------------------------
-- They fly out of the gun, bounce once, lie still and fade. The parts are kept and used again.
local BRASS, CASE_LIFE = rgb(234, 177, 81), 1.7
local EJECT = { pistol = 0, rifle = 0, shells = 1, bolt = 1 } -- 1: only when the pump or the bolt is pulled back
local cases, spareCases, nextCase = {}, {}, 0
local function eject(gun, d)
	local cf = gun.cf
	-- put away meanwhile, or hidden far below behind a scope
	if not cf or gun.model and not gun.model.Parent or (cf.Position - eye()).Magnitude > 60 then return end
	local p = table.remove(spareCases)
	if not p then
		p = Instance.new("Part")
		p.Name, p.Shape = "Brass", Enum.PartType.Cylinder
		p.Anchored, p.CanQuery, p.CanCollide, p.CanTouch, p.CastShadow = true, false, false, false, false
	end
	local shell = d.class == "shotgun"
	p.Size = shell and V(0.19, 0.075, 0.075) or d.recoil > 2 and V(0.17, 0.045, 0.045) or d.class == "pistol" and V(0.085, 0.036, 0.036) or V(0.12, 0.036, 0.036)
	p.Color, p.Material, p.Transparency = shell and rgb(168, 38, 32) or BRASS, shell and Enum.Material.SmoothPlastic or Enum.Material.Metal, 0
	local at = cf * V(0.08, gun.nose and gun.nose.Y or 0.1, 0)
	local vel = cf.RightVector * (4 + math.random() * 3) + cf.UpVector * (5 + math.random() * 3) - cf.LookVector * math.random() * 2.5
	p.CFrame, p.Parent = CFrame.new(at) * cf.Rotation, bin
	local ground = floorAt(at)
	table.insert(cases, { part = p, pos = at, vel = vel, rot = cf.Rotation * CFrame.Angles(0, math.pi / 2, 0), spin = V(math.random() * 8, 12 + math.random() * 14, math.random() * 20 - 10), floor = ground and ground.Position.Y + p.Size.Y / 2, born = os.clock() })
end
-- gun: where it is now (cf) and the end of its barrel measured from there (nose). kind: how it is loaded. other: somebody else's gun
function G.case(gun, kind: string?, d, other: boolean?)
	local pulled = EJECT[kind or ""]
	local now = os.clock()
	if not gun or not pulled or G.lowParticles or #cases >= (other and 8 or 26) * G.detail then return end
	if not other then
		if now < nextCase then return end
		nextCase = now + 0.05
	end
	if pulled == 0 then eject(gun, d) else task.delay(0.14 + 0.4 * math.min(0.5, d.rate - 0.2), eject, gun, d) end
end
RunService.PreRender:Connect(function(dt)
	frame += 1
	local now = os.clock()
	for _, q in lamps do
		if q.life then
			local u = (now - q.born) / q.life
			if u >= 1 then q.l.Enabled, q.life = false, nil else q.l.Brightness = q.bright * (1 - u) * (1 - u) end
		end
	end
	if #cases == 0 then return end
	local parts, frames = {}, {}
	for i = #cases, 1, -1 do
		local c = cases[i]
		local age = now - c.born
		if age > CASE_LIFE then
			c.part.Parent = nil
			table.insert(spareCases, c.part)
			table.remove(cases, i)
			continue
		end
		if age > CASE_LIFE - 0.4 then c.part.Transparency = 1 - (CASE_LIFE - age) / 0.4 end
		if c.still then continue end
		c.vel -= V(0, 42 * dt, 0)
		c.pos += c.vel * dt
		c.rot *= CFrame.Angles(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
		if c.floor and c.pos.Y <= c.floor and c.vel.Y < 0 then
			c.pos = V(c.pos.X, c.floor, c.pos.Z)
			if c.bounced then
				c.still, c.rot = true, CFrame.Angles(0, math.random() * 6.28, 0) -- lying on its side
			else c.bounced, c.vel, c.spin = true, V(c.vel.X * 0.5, -c.vel.Y * 0.32, c.vel.Z * 0.5), c.spin * 0.6 end
		end
		table.insert(parts, c.part)
		table.insert(frames, CFrame.new(c.pos) * c.rot)
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)

function G.shadow(model)
	local rim=Instance.new("Highlight")
	rim.DepthMode=Enum.HighlightDepthMode.Occluded
	rim.FillTransparency, rim.OutlineTransparency, rim.OutlineColor=1,0.48,rgb(217,48,63)
	rim.Parent=model
	local head=model.head:FindFirstChildWhichIsA("BasePart",true)
	if not head then return end
	for _,x in {-0.22,0.22} do
		local a=Instance.new("Attachment")
		a.Position=V(x,-0.02,0.754)
		a.Parent=head
		local gui=Instance.new("BillboardGui")
		gui.Size,gui.MaxDistance,gui.LightInfluence=UDim2.fromScale(0.22,0.18),125,0
		gui.Parent=a
		local eyeDot=Instance.new("Frame")
		eyeDot.BackgroundColor3,eyeDot.BorderSizePixel,eyeDot.Size=rgb(255,45,43),0,UDim2.fromScale(1,1)
		Instance.new("UICorner",eyeDot).CornerRadius=UDim.new(1,0)
		eyeDot.Parent=gui
	end
end

return G
