-- StarterPlayerScripts.Client.PowersFx
-- What the right click abilities look like (Server.Powers says what happened), and the extra weight under the crate weapons' own attacks.
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local G = require(script.Parent.Glow)
local Impact = require(script.Parent.Impact)
local Puppets = require(script.Parent.Puppets)
require(script.Parent.ArcanaFx)
local rgb, V = Color3.fromRGB, Vector3.new
local WHITE, UP = Color3.new(1, 1, 1), Vector3.yAxis
local BALL, ROUND, NEON = Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.Material.Neon
local on = Fx.on
local P = {}

local function mine(plr) return plr == Kit.player end
local function eye() return workspace.CurrentCamera.CFrame.Position end
local function rootOf(plr) return plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") end
local function fromOf(plr, origin)
	if mine(plr) then return Fx.muzzle() end
	return Fx.gunpoint(plr) or origin
end
local function prop(name: string, scale: number?)
	local own = Kit.Assets:FindFirstChild(name)
	if not own then return nil end
	local m = own:Clone()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end end
	if scale then m:ScaleTo(scale) end
	m.Parent = Fx.bin
	return m
end
local function gone(p, time, props) props.Transparency = 1 Kit.tween(p, time, props).Completed:Once(function() p:Destroy() end) end
local function lamp(part, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, bright, part
	return l
end
-- the kick of using an ability, for the player who did it
local function cast(plr, color, zoom, shake)
	if not mine(plr) then return end
	G.zoom(zoom) G.shake(shake) G.mood(0.5, color:Lerp(WHITE, 0.5))
end

-- BASILISK, Stone Gaze -------------------------------------------------------------------
local VENOM, STONE = rgb(110, 255, 130), rgb(128, 128, 122)
function on.Stone(plr, origin, look, list, time)
	local from = fromOf(plr, origin)
	cast(plr, VENOM, 8, 0.45)
	-- two eyes open in the air, then the gaze sweeps out
	local side = V(-look.Z, 0, look.X)
	for i = -1, 1, 2 do
		local at = from + look * 3 + side * i * 1.6 + UP * 1.2
		G.card(at, "lens_flare", VENOM, 0.6, 6, 0.35, nil, 2)
		G.ray(at, at + look * 44 + side * i * 9, VENOM, 2.2, 0.35, nil, "helix")
	end
	for i = 1, 4 do task.delay(i * 0.05, function() G.wave(from + look * i * 9, 2 + i * 2, 5 + i * 4.5, VENOM, 0.3, look, 1.2) end) end
	Kit.sound("groan", from, 1.4) Kit.sound("boom", from, 1.8)
	for _, q in list do
		local pos, h, boss = q[1], q[2], q[3]
		task.delay(math.min(0.3, (pos - origin).Magnitude / 150), function()
			G.hit(pos + V(0, h * 0.55, 0), VENOM, 0.7)
			if boss then return end
			-- a rough crust of rock, and it breaks off when the time is up
			local crust = {}
			for i = 1, 4 do
				local s = h * (0.34 + math.random() * 0.16)
				local p = Fx.part(V(s * 1.25, h * 0.3, s * 1.25), CFrame.new(pos + V((math.random() - 0.5) * 0.6, h * (i - 0.5) / 4, (math.random() - 0.5) * 0.6)) * CFrame.Angles((math.random() - 0.5) * 0.4, math.random() * 6, (math.random() - 0.5) * 0.4), STONE:Lerp(rgb(86, 88, 82), math.random()), Enum.Material.Slate)
				p.Transparency = 0.12
				crust[i] = p
			end
			G.emit(pos + V(0, h * 0.4, 0), 6, { tex = "smoke", color = STONE, solid = true, size = { 1, h * 0.6 }, speed = { 3, 9 }, life = { 0.4, 0.8 } })
			Kit.sound("thud", pos, 0.6)
			task.wait(time)
			for _, p in crust do p:Destroy() end
			Fx.burst(pos + V(0, h * 0.5, 0), STONE, 6, 26, 0.9)
			G.emit(pos + V(0, h * 0.5, 0), 8, { tex = "smoke", color = STONE, solid = true, size = { 1, 3.6 }, speed = { 5, 14 }, life = { 0.3, 0.7 } })
		end)
	end
end

-- RIPSAW, Saw Ring ------------------------------------------------------------------------
local RUST = rgb(255, 150, 60)
function on.SawRing(plr, life)
	cast(plr, RUST, 7, 0.35)
	Kit.sound("swing", nil, 1.5)
	local blades = {}
	for i = 1, 3 do
		local m = prop("FX_SAWBLADE")
		if not m then m = Instance.new("Model") Fx.part(V(0.2, 2.6, 2.6), CFrame.new(), rgb(206, 210, 216), Enum.Material.Metal, ROUND).Parent = m m.Parent = Fx.bin end
		local hub = Fx.part(Vector3.one * 0.2, CFrame.new(0, -400, 0), RUST, NEON)
		hub.Transparency = 1
		local a, b, t = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
		a.Position, b.Position, a.Parent, b.Parent = V(0, 0, 1.3), V(0, 0, -1.3), hub, hub
		t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission, t.LightInfluence, t.Brightness = a, b, 0.22, 1, 0, 2.5
		t.Color, t.Transparency, t.Parent = ColorSequence.new(RUST:Lerp(WHITE, 0.5), RUST), NumberSequence.new(0.15, 1), hub
		if i == 1 then lamp(hub, RUST, 26, 2.5) end
		blades[i] = { m, hub }
	end
	task.spawn(function()
		local born, spark, whir = os.clock(), 0, 0
		while os.clock() - born < life do
			local root = rootOf(plr)
			local hum = root and root.Parent:FindFirstChildOfClass("Humanoid")
			if not root or not hum or hum.Health <= 0 then break end
			local age = os.clock() - born
			local r = 8 * math.min(1, age / 0.3) * (life - age < 0.3 and math.max(0.1, (life - age) / 0.3) or 1)
			for i, q in blades do
				local a = age * 7.5 + i * 2.094
				local out = V(math.cos(a), 0, math.sin(a))
				local at = root.Position + out * r + V(0, math.sin(age * 5 + i) * 0.5 - 0.6, 0)
				q[1]:PivotTo(CFrame.new(at) * CFrame.Angles(0, age * 34, 0))
				q[2].CFrame = CFrame.lookAlong(at, out)
			end
			if os.clock() > spark then
				spark = os.clock() + 0.09
				local q = blades[math.random(3)]
				G.streaks(q[2].Position, RUST, 2, 26, 0.3)
			end
			if os.clock() > whir then whir = os.clock() + 0.28 Kit.sound("swing", root.Position, 2.1) end
			task.wait()
		end
		for _, q in blades do G.hit(q[2].Position, RUST, 0.5) q[1]:Destroy() q[2]:Destroy() end
	end)
end
function on.Cuts(points)
	for i, at in points do
		G.hit(at, RUST, 0.45)
		if i <= 2 then G.sparks(at, RUST, 7, 34, 0.35) end
	end
	G.shake(0.1, points[1], 40)
	Kit.sound("click", points[1], 1.7)
end

-- LEVIATHAN, Tidal Wave ---------------------------------------------------------------------
local SEA, FOAM = rgb(40, 205, 200), rgb(214, 250, 246)
function on.Tide(plr, base, look, reach, time)
	cast(plr, SEA, 10, 0.5)
	local face = CFrame.lookAlong(base, look)
	local wall = {}
	for i = -4, 4 do
		-- a wall of water made of leaning slabs, highest in the middle
		local h = 9 - math.abs(i) * 0.9
		local p = Fx.part(V(3.6, 0.5, 2.6), face, SEA:Lerp(rgb(14, 92, 120), math.random() * 0.5), Enum.Material.Glass)
		p.Transparency = 0.25
		local cap = Fx.part(V(3.6, 0.6, 1.6), face, FOAM, NEON)
		cap.Transparency = 0.2
		table.insert(wall, { p, cap, i, h })
	end
	local glow = lamp(wall[5][1], SEA, 40, 3)
	Kit.sound("water", base, 0.45) Kit.sound("boom", base, 0.7)
	task.spawn(function()
		local t, foam = 0, 0
		while t < time do
			t += task.wait()
			local u = math.min(1, t / time)
			local up = math.min(1, u * 5) * (1 - math.max(0, u - 0.75) * 4 * 0.85)
			for _, q in wall do
				local h = math.max(0.4, q[4] * up * (1 + math.sin(t * 13 + q[3]) * 0.07))
				local at = face * CFrame.new(q[3] * 3.3, 0, -u * reach + math.abs(q[3]) * 0.8)
				q[1].Size = V(3.7, h, 2.6)
				q[1].CFrame = at * CFrame.new(0, h / 2, 0) * CFrame.Angles(math.rad(-16), 0, 0)
				q[2].CFrame = at * CFrame.new(0, h, -h * 0.2 - 0.7) * CFrame.Angles(math.rad(-34), 0, 0)
			end
			if t > foam then
				foam = t + 0.05
				local q = wall[math.random(#wall)]
				G.emit(q[2].Position, 3, { tex = "smoke", color = FOAM, solid = true, size = { 1.2, 4 }, speed = { 5, 14 }, dir = look, spread = 50, life = { 0.35, 0.8 }, fall = 18 })
				G.emit(q[2].Position, 5, { tex = "soft", color = FOAM, to = SEA, size = { 0.5, 0.1 }, speed = { 10, 26 }, spread = 70, life = { 0.4, 0.8 }, fall = 50 })
			end
			G.shake(0.12, face * V(0, 2, -u * reach), 60)
		end
		glow:Destroy()
		for _, q in wall do
			gone(q[1], 0.3, { Size = V(4, 0.2, 5) })
			q[2]:Destroy()
		end
		local last = face * V(0, 1.5, -reach)
		G.shock(last, 3, 18, SEA, 0.5)
		G.emit(last, 16, { tex = "smoke", color = FOAM, solid = true, size = { 2, 6 }, speed = { 8, 22 }, life = { 0.5, 1 }, fall = 14 })
		Kit.sound("water", last, 0.7)
	end)
end

-- REQUIEM, Grand Chord. The notes themselves are the ones it always plays
local GHOST = rgb(214, 120, 255)
function on.Chord(plr, origin)
	local from = fromOf(plr, origin)
	cast(plr, GHOST, 11, 0.55)
	-- the pipes of an organ made of light stand up around the player and sound together
	local root = rootOf(plr)
	local at = root and root.Position or origin
	for i = 1, 6 do
		local a = i / 6 * 6.283
		G.pillar(at + V(math.cos(a) * 7, 0, math.sin(a) * 7), Color3.fromHSV(0.72 + i * 0.035, 0.65, 1), 1.8, 14 + i * 5, 0.7)
	end
	G.shock(at - V(0, 2.4, 0), 1, 16, GHOST, 0.55, UP, 2.4)
	G.rays(from, GHOST, 12, 0.5)
	for i = 1, 4 do Kit.sound("bell", nil, 0.5 + i * 0.25) end
	Kit.sound("boom", at, 0.8)
end

-- CINDERMAW, Fireball --------------------------------------------------------------------------
local HOT, EMBER = rgb(255, 120, 30), rgb(255, 214, 130)
function on.Fireball(plr, origin, tip, time)
	local from = fromOf(plr, origin)
	cast(plr, HOT, 9, 0.5)
	G.shot(from, (tip - from).Unit, HOT, 1.5)
	local ball = Fx.part(Vector3.one * 2, CFrame.new(from), rgb(255, 240, 190), NEON, BALL)
	Fx.film(ball, "fire", 6)
	G.wear(ball, HOT, 70, 1.4).LockedToPart = false
	lamp(ball, HOT, 42, 6)
	Kit.sound("groan", from, 2) Kit.sound("boom", from, 1.5)
	task.spawn(function()
		local t = 0
		while t < time do
			t += task.wait()
			local at = from:Lerp(tip, math.min(1, t / time))
			ball.Position, ball.Size = at, Vector3.one * (2 + math.min(1, t * 4) * 1.6)
			G.emit(at, 3, { tex = "flame", color = EMBER, to = HOT, size = { 3.6, 0.6 }, life = { 0.25, 0.5 }, speed = { 1, 7 } })
			G.emit(at, 1, { tex = "smoke", color = rgb(52, 42, 38), solid = true, size = { 1.4, 4 }, life = { 0.4, 0.9 }, speed = { 1, 4 }, fall = -5 })
		end
		ball:Destroy()
		G.blast(tip + V(0, 1.5, 0), 15, HOT, 1.6)
		Impact.slam(tip + V(0, 0.6, 0), 15, HOT, 1.5)
		-- fire stands up in a ring
		for i = 1, 7 do
			local a = i / 7 * 6.283
			G.emit(tip + V(math.cos(a) * 7, 2.4, math.sin(a) * 7), 1, { tex = "cinder", color = WHITE, size = { 5, 7 }, life = { 0.5, 0.75 }, speed = { 0, 0.1 }, still = true })
		end
		Puppets.blast(tip, 15, 40)
		Kit.sound("boom", tip, 0.6) Kit.sound("boom", tip, 1.1)
	end)
end

-- EVENTIDE, Dark Step ---------------------------------------------------------------------------
local VOID, HALO = rgb(150, 70, 255), rgb(196, 130, 255)
function on.Rift(plr, at, r, time)
	local core = Fx.part(Vector3.one * 0.4, CFrame.new(at), Color3.new(), NEON, BALL)
	lamp(core, VOID, 34, 5)
	Kit.tween(core, 0.2, { Size = Vector3.one * 3.4 }, Enum.EasingStyle.Back)
	G.card(at, "bh_ring", WHITE, 3, 11, time, 260)
	G.card(at, "bh_disk", WHITE, 4, 13, time, 420)
	Kit.sound("swing", at, 0.4) Kit.sound("groan", at, 0.8)
	task.spawn(function()
		local began, ring = os.clock(), 0
		while os.clock() - began < time do
			if os.clock() > ring then
				ring = os.clock() + 0.2
				G.wave(at, 14, 1.5, HALO, 0.35, V(0.3, 1, 0.2).Unit, 1)
				G.card(at, "bh_streaks", WHITE, 20, 2, 0.35, 90)
			end
			for _, z in Puppets.live do
				if z.zombie and not z.died and not z.def.boss and ((z.cf.Position - at) * V(1, 0, 1)).Magnitude < r then z.floatTo = 2.2 end
			end
			task.wait()
		end
		core:Destroy()
		G.blast(at, r, VOID, 1)
		G.card(at, "bh_burst", WHITE, 4, r * 2, 0.45, 40, 1.2)
		Impact.slam(at, r * 0.8, VOID, 0.9)
		Puppets.blast(at, r, 34)
		Kit.sound("boom", at, 0.8)
	end)
end
-- For the player who steps: the view is dragged thin, and snaps open on the other side. Called by Client.Arcana
function P.step(from: Vector3, to: Vector3)
	G.ray(from, to, VOID, 3, 0.45, nil, "plasma")
	G.zoom(24) G.shake(0.4) G.mood(1, rgb(170, 130, 255))
	G.streaks(to, HALO, 26, 70, 0.8)
	G.shock(to - V(0, 2.4, 0), 1, 10, HALO, 0.4)
	Kit.sound("swing", nil, 0.5) Kit.sound("bell", nil, 0.6)
end

-- SUNFALL, Phoenix ---------------------------------------------------------------------------------
local SUN = rgb(255, 150, 40)
function on.Phoenix(plr, origin, look, reach, time)
	cast(plr, SUN, 10, 0.5)
	local from = V(origin.X, origin.Y + 1, origin.Z)
	local m = prop("FX_PHOENIX", 0.3)
	local body = Fx.part(Vector3.one * 1.6, CFrame.new(from), EMBER, NEON, BALL)
	body.Transparency = m and 1 or 0
	lamp(body, SUN, 48, 6)
	local way = CFrame.lookAlong(Vector3.zero, look)
	local side = V(-look.Z, 0, look.X)
	G.rays(from + look * 4, SUN, 22, 0.45)
	Kit.sound("groan", from, 2.6) Kit.sound("boom", from, 1.3)
	task.spawn(function()
		local t, burnt = 0, 0
		while t < time do
			t += task.wait()
			local u = math.min(1, t / time)
			local at = from + look * (4 + u * (reach - 4))
			body.Position = at
			if m then
				m:ScaleTo(0.3 + math.min(1, u * 5) * 1.1)
				m:PivotTo(CFrame.new(at) * way * CFrame.Angles(0, 0, math.sin(t * 15) * 0.18))
			end
			for i = -1, 1 do
				G.emit(at + side * i * 4.5, 2, { tex = "flame", color = EMBER, to = rgb(255, 80, 20), size = { 4.4, 1 }, life = { 0.35, 0.7 }, speed = { 1, 7 }, fall = -4 })
			end
			G.emit(at, 1, { tex = "feather", color = rgb(255, 196, 100), size = { 1.6, 0.6 }, life = { 0.8, 1.5 }, speed = { 4, 13 }, fall = 6 })
			if u > burnt then
				burnt = u + 0.12
				Impact.scorch(at, 5, SUN, 5)
				Puppets.blast(at - V(0, 2, 0), 8, 18)
				G.shake(0.16, at, 50)
			end
		end
		local last = body.Position
		G.blast(last, 12, SUN, 1.2)
		G.emit(last, 14, { tex = "feather", color = rgb(255, 200, 110), size = { 1.8, 0.6 }, life = { 0.9, 1.8 }, speed = { 8, 24 }, fall = 8 })
		Kit.sound("boom", last, 0.9)
		if m then m:Destroy() end
		body:Destroy()
	end)
end

-- ENCORE, Bass Drop ----------------------------------------------------------------------------------
local CYAN, PINK = rgb(70, 235, 255), rgb(255, 70, 180)
function on.Bass(plr, at, r)
	cast(plr, PINK, 16, 0.8)
	for i = 0, 4 do
		task.delay(i * 0.07, function()
			local c = i % 2 == 0 and PINK or CYAN
			G.shock(at + V(0, 0.5 + i * 0.3, 0), 1, r * (1 - i * 0.1), c, 0.5, UP, 2.6)
		end)
	end
	-- the bars of an equalizer jump out of the ground
	for i = 1, G.lowParticles and 10 or 20 do
		local a = i / (G.lowParticles and 10 or 20) * 6.283
		local h = 3 + math.random() * 8
		local p = Fx.part(V(1.3, 0.2, 0.6), CFrame.new(at + V(math.cos(a) * 9, 0.1, math.sin(a) * 9)) * CFrame.Angles(0, -a, 0), i % 2 == 0 and CYAN or PINK, NEON)
		Kit.tween(p, 0.14, { Size = V(1.3, h, 0.6), CFrame = CFrame.new(at + V(math.cos(a) * 13, h / 2, math.sin(a) * 13)) * CFrame.Angles(0, -a, 0) }).Completed:Once(function()
			gone(p, 0.35, { Size = V(1, 0.2, 0.4), CFrame = CFrame.new(at + V(math.cos(a) * r * 0.8, 0.1, math.sin(a) * r * 0.8)) * CFrame.Angles(0, -a, 0) })
		end)
	end
	Impact.slam(at + V(0, 0.5, 0), 14, PINK, 1.3)
	G.emit(at + V(0, 1, 0), 18, { tex = "smoke", color = rgb(140, 126, 110), solid = true, size = { 2, 6 }, speed = { 16, 34 }, spread = 85, life = { 0.4, 0.8 }, drag = 4 })
	Puppets.blast(at, r, 34)
	Kit.sound("boom", at, 0.4) Kit.sound("boom", at, 0.9) Kit.sound("thud", at, 0.4)
end

-- HIVEQUEEN, Swarm ---------------------------------------------------------------------------------------
local HONEY = rgb(255, 196, 50)
function on.Swarm(plr, spots, home)
	cast(plr, HONEY, 8, 0.4)
	for _, at in spots do
		if home then at = fromOf(plr, at) else
			G.blast(at, 12, HONEY, 1)
			Impact.slam(at, 9, HONEY, 0.8)
			G.emit(at, 8, { tex = "honey", color = WHITE, size = { 1.4, 2.6 }, life = { 0.5, 0.9 }, speed = { 10, 26 }, fall = 40 })
			Puppets.blast(at, 12, 28)
		end
		G.emit(at, 26, { color = HONEY:Lerp(WHITE, 0.3), to = HONEY, size = { 0.5, 0.2 }, life = { 0.6, 1.3 }, speed = { 14, 36 }, drag = 3 })
		G.rays(at, HONEY, 12, 0.4)
		Kit.sound("static", at, 2.4)
	end
end

-- MORE WEIGHT FOR THE CRATE WEAPONS' OWN ATTACKS ------------------------------------------------------------
-- after(name, fn): the drawing stays as it was, and fn adds to it
local function after(name, fn)
	local first = on[name]
	if not first then return end
	on[name] = function(...) first(...) fn(...) end
end
local ICE, BOLT, BLOOD = rgb(120, 205, 255), rgb(110, 190, 255), rgb(255, 40, 56)
after("Lance", function(plr, _, tip, x)
	if x > 0.4 then Impact.slam(tip, 5 + x * 5, ICE, 0.3 + x * 0.8) end
	if mine(plr) then G.zoom(4 + x * 8) end
end)
after("Shatter", function(at, r) Impact.slam(at, r, ICE, 0.9) end)
after("Glob", function(_, _, tip, time, color) task.delay(time, Impact.slam, tip, 8, color or rgb(90, 240, 90), 0.6) end)
after("Sparks", function(at) G.emit(at, 5, { tex = "shard", color = rgb(255, 190, 110), size = { 0.5, 0.1 }, speed = { 16, 40 }, life = { 0.2, 0.45 }, fall = 40 }) end)
after("Hook", function(plr, _, tip, ids)
	task.delay(0.12, Impact.slam, tip, 5, rgb(50, 240, 205), 0.6)
	if mine(plr) then G.zoom(#ids > 0 and 9 or 5) end
end)
after("Arrow", function(at) Impact.slam(at, 5.5, SUN, 0.4) end)
after("Pulse", function(plr, _, _, _, x) if mine(plr) then G.zoom(4 + x * 5) end end)
after("Nova", function(at, r) Impact.slam(at, r, VOID, 1.5, false) end)
after("Storm", function(points) Impact.slam(points[1], 14, BOLT, 1.3) end)
after("Hive", function(_, at) Impact.slam(at, 4, HONEY, 0.35, false) end)
local swing = Fx.relic
function Fx.relic(id: string, from: Vector3, dir: Vector3)
	swing(id, from, dir)
	if id == "stormbell" then Impact.slam(from + dir * V(6, 0, 6) - V(0, 3, 0), 9, BOLT, 0.9) G.zoom(6)
	elseif id == "bloodmoon" then G.emit(from + dir * 7, 8, { tex = "petal", color = BLOOD, size = { 0.7, 0.2 }, life = { 0.4, 0.9 }, speed = { 8, 26 }, dir = dir, spread = 60, fall = 10 }) G.zoom(4) end
end
-- turrets' and crate weapons' explosions scorch the ground too
after("Boom", function(at, r, color) if r > 6 and (at - eye()).Magnitude < 120 then Impact.scorch(at, r * 0.5, color, 5) end end)

return P
