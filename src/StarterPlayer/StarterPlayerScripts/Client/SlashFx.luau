-- The light that follows a blade: a trail on the blade itself, a crescent along the path of its edge, and the bite when it lands.
-- Client.Night calls this for the player's own swings, Client.Allies for everyone else's (only the trail, which costs next to nothing).
-- Bloodmoon and Stormbell have their own show in ArcanaFx.
local RunService = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Kit = require(script.Parent.Kit)
local G = require(script.Parent.Glow)
local Impact = require(script.Parent.Impact)
local Hands = require(script.Parent.Hands)
local Puppets = require(script.Parent.Puppets)
local Fx = require(script.Parent.Fx)
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local S = {}

-- near, tip: the two ends of the cutting edge, measured from the grip in the model's axes (front is -Z, the edge faces down). Without them they come from the model's size.
-- out: where the crescent runs, 0 at near to 1 at tip. time: how long before and after the hit the blade is drawn. wide: the crescent's width in studs.
-- bite: how hard a hit feels (sparks, the blade sticking, the camera). pitch: of the swing's sound
local LOOKS = {
	pitchfork = { color = rgb(255, 226, 190), out = 0.5, time = 0.12, wide = 0.9, bite = 0.45, pitch = 0.8 },
	broadsword = { color = rgb(206, 224, 255), near = V(0, 0, -1.65), tip = V(0, 0, -6.2), out = 0.85, time = 0.15, wide = 1.1, bite = 0.6, pitch = 0.72 },
	battleaxe = { color = rgb(255, 186, 70), near = V(0, -1.2, -1), tip = V(0, -1.1, -3.1), out = 0.5, time = 0.18, wide = 1.7, bite = 1, pitch = 0.5 },
	hedgefang = { color = rgb(150, 255, 90), near = V(0, -0.35, -0.85), tip = V(0, -0.3, -2.5), out = 0.8, time = 0.1, wide = 0.6, bite = 0.3, pitch = 1.3 },
	katana = { color = rgb(90, 244, 220), near = V(0, 0.03, -1.75), tip = V(0, 0.65, -5.9), out = 0.9, time = 0.1, wide = 1, bite = 0.5, pitch = 1.05 },
	-- fists leave fire behind them instead. vents: the ends of the two exhaust pipes of the right one
	backfire = { color = rgb(255, 122, 40), punch = true, vents = { V(0.86, 0.6, 1.1), V(0.87, 1.3, 0.7) }, time = 0.12, bite = 0.7, pitch = 0.9 },
}
function S.pitch(id: string): number return LOOKS[id] and LOOKS[id].pitch or 0.8 end

-- the largest piece of a model
local function main(m: Instance): BasePart?
	local best
	for _, p in m:GetDescendants() do if p:IsA("BasePart") and (not best or p.Size.Magnitude > best.Size.Magnitude) then best = p end end
	return best
end
-- The pieces of a weapon that carry an effect, and where its grip is in each. Read once from the stored model, because the one in hand is bent apart by the time it is needed
local shapes = {}
local function shape(id: string)
	if shapes[id] then return shapes[id] end
	local k, asset = LOOKS[id], Kit.Assets:FindFirstChild("W_" .. id:upper())
	if not k or not asset then return nil end
	local pivot, off = asset:GetPivot(), asset:GetAttribute("Off")
	local s = { near = k.near, tip = k.tip, hands = {} }
	for _, side in off and { 1, -1 } or { 1 } do
		local p = off and asset:FindFirstChild(side > 0 and "right" or "left") or main(asset)
		if p then s.hands[side] = { name = p.Name, grip = p.CFrame:ToObjectSpace(pivot * CF(side < 0 and off or Vector3.zero)) } end
	end
	if not k.near and not k.punch and s.hands[1] then
		-- an axe's edge is the front of its lower side
		local p = main(asset)
		local at = pivot:ToObjectSpace(p.CFrame)
		local x, y, z = at.XVector * p.Size.X / 2, at.YVector * p.Size.Y / 2, at.ZVector * p.Size.Z / 2
		local low = at.Y - math.abs(x.Y) - math.abs(y.Y) - math.abs(z.Y) + 0.05
		local front = at.Z - math.abs(x.Z) - math.abs(y.Z) - math.abs(z.Z) + 0.05
		s.near, s.tip = V(0, low, front + 1.2), V(0, low, front)
	end
	shapes[id] = s
	return s
end

-- TRAILS ------------------------------------------------------------------------------
local trails = setmetatable({}, { __mode = "k" }) -- model in hand -> side -> its trail
local function trail(model: Model, id: string, side: number, seconds: number)
	local k, s = LOOKS[id], shape(id)
	local h = s and s.hands[side]
	if not h or k.punch then return end
	trails[model] = trails[model] or {}
	local t = trails[model][side]
	if not t then
		local p = model:FindFirstChild(h.name, true)
		if not p then return end
		local a, b, line = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
		a.Position, b.Position = h.grip * s.near, h.grip * s.tip
		line.Attachment0, line.Attachment1, line.Lifetime, line.MinLength, line.Enabled = a, b, 0.11, 0.02, false
		line.Color, line.LightEmission, line.LightInfluence, line.Brightness = ColorSequence.new(k.color:Lerp(WHITE, 0.55), k.color), 0.85, 0, 1.4
		a.Parent, b.Parent, line.Parent = p, p, p
		t = { line = line, on = 0 }
		trails[model][side] = t
	end
	t.line.Transparency = NumberSequence.new(G.calm and 0.78 or 0.55, 1)
	t.line:Clear()
	t.line.Enabled = true
	t.on += 1
	local mine = t.on
	task.delay(seconds, function() if t.on == mine then t.line.Enabled = false end end)
end

-- CRESCENTS ---------------------------------------------------------------------------
-- A ribbon of curved beams along the path of the edge. It hangs in front of the eye while the blade passes, then stays in the world and goes out.
-- A few are kept and used again
local N = 8
local WIDTH = { 0, 0.2, 0.42, 0.64, 0.84, 0.97, 1, 0.72, 0.1 } -- thin at the tail, full just behind the blade
local ribbons, running = {}, nil
local function newRibbon()
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = "Slash", true, false, false, false, false, 1, Vector3.one * 0.1
	local r = { part = p, points = {}, beams = {} }
	for i = 1, N + 1 do
		r.points[i] = Instance.new("Attachment")
		r.points[i].Parent = p
	end
	for i = 1, N do
		for layer = 1, 3 do -- two soft lights, one wide and one narrow, with a bright thin edge in them
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments, b.LightEmission, b.LightInfluence = r.points[i], r.points[i + 1], true, 6, 1, 0
			b.Enabled, b.Parent = false, p
			table.insert(r.beams, { b, i, layer })
		end
	end
	table.insert(ribbons, r)
	return r
end
local function rest(r)
	r.q = nil
	for _, b in r.beams do b[1].Enabled = false end
	r.part.Parent = nil
end
local FADE = 0.13
local function draw()
	local now, left = os.clock(), false
	for _, r in ribbons do
		local q = r.q
		if not q then continue end
		left = true
		local t = now - q.at -- seconds into the blow
		local last = q.hit + q.time
		if t < q.hit - q.time then continue end
		if t > last + FADE then rest(r) continue end
		if t <= last then r.part.CFrame = workspace.CurrentCamera.CFrame end
		-- the tail catches up with the head at the end
		local head = math.min(t, last)
		local tail = math.max(q.hit - q.time, head - q.time * 1.5)
		if t > last then tail += (head - tail) * 0.5 * (t - last) / FADE end
		local d = math.max(0.004, (head - tail) / N)
		for i, a in r.points do
			local u = tail + d * (i - 1)
			local p = Hands.path(q.id, q.blow, u, q.far, q.low, q.side)
			local v = (Hands.path(q.id, q.blow, u + 0.004, q.far, q.low, q.side) - Hands.path(q.id, q.blow, u - 0.004, q.far, q.low, q.side)) / 0.008
			r.bend[i] = v.Magnitude * d / 3
			if v.Magnitude > 0.1 then
				v = v.Unit
				-- a beam leaves along X
				a.CFrame = CFrame.lookAlong(p, v, math.abs(v.Y) < 0.95 and Vector3.yAxis or Vector3.xAxis) * CFrame.Angles(0, math.pi / 2, 0)
			else a.Position = p end
		end
		local clear = t > last and (t - last) / FADE or 0
		if G.calm then clear = 1 - (1 - clear) * 0.45 end
		for _, b in r.beams do
			local i, l = b[2], b[3]
			local w = q.wide * (l == 1 and 0.8 or l == 2 and 0.4 or 0.11) * (1 - 0.5 * clear)
			b[1].Width0, b[1].Width1, b[1].CurveSize0, b[1].CurveSize1 = WIDTH[i] * w, WIDTH[i + 1] * w, r.bend[i], r.bend[i + 1]
			local base = l == 1 and 0.84 or l == 2 and 0.62 or 0.08
			b[1].Transparency = NumberSequence.new(base + (1 - base) * clear)
			b[1].Enabled = true
		end
	end
	if not left and running then running:Disconnect() running = nil end
end
local function crescent(id: string, blow: number, hit: number, side: number)
	local k, s = LOOKS[id], shape(id)
	if not s or not s.near then return end
	local free
	for _, r in ribbons do if not r.q then free = r break end end
	if not free then
		if #ribbons >= 5 then return end
		free = newRibbon()
	end
	local at = s.near:Lerp(s.tip, k.out)
	free.q, free.bend = { id = id, blow = blow, at = os.clock(), hit = hit, side = side, time = k.time, wide = k.wide, far = -at.Z, low = -at.Y }, {}
	for _, b in free.beams do
		b[1].Color, b[1].Brightness = ColorSequence.new(b[3] < 3 and k.color or k.color:Lerp(WHITE, 0.8)), b[3] < 3 and 1.8 or 2.4
	end
	free.part.Parent = workspace.CurrentCamera
	running = running or RunService.PreRender:Connect(draw)
end

-- FIRE --------------------------------------------------------------------------------
local FIRE, EMBER = rgb(255, 176, 70), rgb(255, 60, 20)
-- flames out of the pipes of a fist while it flies
local function exhaust(model: Model, id: string, side: number, seconds: number)
	local s = shape(id)
	local h = s and s.hands[side]
	local p = h and model:FindFirstChild(h.name, true)
	if not p then return end
	task.spawn(function()
		local till = os.clock() + seconds
		while os.clock() < till and p:IsDescendantOf(workspace) do
			for _, v in LOOKS[id].vents do
				local from = p.CFrame * h.grip * CF(v.X * side, v.Y, v.Z)
				G.emit(from.Position, 2, { tex = "flame", color = FIRE, to = EMBER, size = { 0.42, 0.08 }, life = { 0.07, 0.16 }, speed = { 5, 13 }, dir = -from.LookVector, spread = 14, drag = 1 })
			end
			task.wait(G.lowParticles and 0.06 or 0.03)
		end
	end)
end
-- the last punch of Backfire
local function burst(at: Vector3, r: number)
	G.blast(at, r * 0.75, LOOKS.backfire.color, G.calm and 0.3 or 0.5)
	G.shock(at - V(0, 1.5, 0), 1, r, EMBER, 0.35)
	Impact.scorch(at, r * 0.4, LOOKS.backfire.color, 4)
	Puppets.blast(at, r, 16)
	Kit.sound("boom", at, 1.5)
end
function Fx.on.Backfire(at, r) burst(at, r) end

-- FOR THE PLAYER'S OWN HANDS ------------------------------------------------------------
local function sides(id: string, blow: number)
	local b = Hands.blow(id, blow)
	return b and (b.who == "both" and { 1, -1 } or { b.who == "left" and -1 or 1 }) or {}
end
-- A swing begins. lands: seconds until it hits
function S.swing(model: Model, id: string, blow: number, lands: number)
	local k = LOOKS[id]
	if not k or not shape(id) then return end
	for _, side in sides(id, blow) do
		if not k.punch and not G.lowParticles then crescent(id, blow, lands, side) end
		task.delay(math.max(0, lands - k.time), function()
			if not model.Parent then return end
			-- in first person the crescent is enough: so near the eye a trail looks like a plate
			if k.punch then exhaust(model, id, side, k.time + 0.06) end
		end)
	end
end
-- Which way the blade goes at the moment it lands, for the blood. eye: the camera
function S.way(id: string, blow: number, eye: CFrame): Vector3?
	local b, k = Hands.blow(id, blow), LOOKS[id]
	if not b or not k then return nil end
	if k.punch or b.who == "both" then return eye.LookVector end
	local side = b.who == "left" and -1 or 1
	local way = Hands.path(id, blow, b.hit + 0.02, 3, 0, side) - Hands.path(id, blow, b.hit - 0.02, 3, 0, side)
	if way.Magnitude < 0.01 then return nil end
	return eye:VectorToWorldSpace(way.Unit) * 0.85 + eye.LookVector * 0.35
end
-- A swing lands. hit: the zombies in its way, perhaps none. last: the strong blow that ends a combo
function S.hit(id: string, blow: number, eye: CFrame, hit, last: boolean?)
	local k, d = LOOKS[id], C.Weapons[id]
	if not k then return end
	local way = S.way(id, blow, eye) or eye.LookVector
	local bang = last and d.finish.blast
	if bang then
		-- where Server.Combat puts the explosion too
		local flat = eye.LookVector * V(1, 0, 1)
		burst((Kit.player.Character and Kit.player.Character:GetPivot().Position or eye.Position) + (flat.Magnitude > 0.05 and flat.Unit or eye.UpVector * V(1, 0, 1)) * d.finish.reach, d.finish.radius)
		G.zoom(5)
	end
	if #hit == 0 then return end
	local n = k.bite * (last and 1.4 or 1)
	for i = 1, math.min(#hit, G.lowParticles and 1 or 3) do
		local z = hit[i]
		local at = z.cf.Position + V(0, z.rig.size.Y * 0.6, 0)
		-- on the near side of the body, where the blade goes in
		at -= (at - eye.Position).Unit * z.rig.size.X * 0.35
		G.emit(at, 1, { tex = "spray", color = k.color:Lerp(WHITE, 0.5), to = k.color, size = { 0.7 + n, 1.6 + n * 1.8 }, life = { 0.08, 0.15 }, speed = { 0, 1 } })
		G.streaks(at, k.color, 4 + n * 7, 24 + n * 22, 0.3 + n * 0.25, way, 30)
		if k.punch then G.wave(at, 0.3, 1.6 + n * 1.6, k.color, 0.2, eye.LookVector, 0.5) G.flash(at, k.color, 2 + n * 1.5, 0.12) end
		if d.shove then G.wave(at, 0.4, 4, k.color, 0.24, eye.LookVector, 0.6) end
		if last and d.finish.bleed then G.blood(at, way, 3) end
	end
	Impact.blink(hit[1].rig.model, k.color, 0.4 + n * 0.5)
	if d.shove then
		G.emit(hit[1].cf.Position + V(0, 0.5, 0), 5, { tex = "smoke", color = rgb(132, 118, 98), solid = true, size = { 0.8, 2.6 }, speed = { 4, 11 }, spread = 85, life = { 0.3, 0.6 } })
		Kit.sound("thud", nil, 0.7)
	end
	if G.calm then return end
	-- the blade sticks for an instant and the view jumps in a little
	Hands.stick(0.02 + n * 0.045)
	if not bang then G.zoom(-1 - n * 2) end
	if n > 0.8 then G.shake(0.2 + n * 0.15) end
end

-- FOR THE OTHER PLAYERS' ---------------------------------------------------------------
-- held: the weapon on their arm. side: the hand that strikes, of a pair
function S.other(held: Model, id: string, side: number)
	local k, s = LOOKS[id], shape(id)
	if not k or not s or not held.Parent or (held:GetPivot().Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 110 then return end
	if not s.hands[-1] then side = 1 end
	if k.punch then exhaust(held, id, side, 0.16) else trail(held, id, side, 0.24) end
	Kit.sound("swing", held:GetPivot().Position, k.pitch)
end
return S
