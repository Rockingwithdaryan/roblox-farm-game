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

-- SHOTS -----------------------------------------------------------------------------
-- A bright streak that really flies from the gun to where it lands
function I.tracer(from: Vector3, to: Vector3, color: Color3, width: number)
	local way = to - from
	local far = way.Magnitude
	if far < 8 then return end
	local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 1
	beam.Width0, beam.Width1 = width * 0.15, width
	beam.Color, beam.Transparency = ColorSequence.new(color, color:Lerp(WHITE, 0.75)), NumberSequence.new(0.9, 0)
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 3
	a.Position, b.Position = from, from + way.Unit * math.min(far * 0.6, 6)
	a.Parent, b.Parent, beam.Parent = workspace.Terrain, workspace.Terrain, a
	local time = math.clamp(far / 1100, 0.035, 0.16)
	Kit.tween(b, time * 0.8, { Position = to }, Enum.EasingStyle.Linear)
	Kit.tween(a, time, { Position = to }, Enum.EasingStyle.Linear).Completed:Once(function() a:Destroy() b:Destroy() end)
end

local EARTH = { [Enum.Material.Grass] = true, [Enum.Material.Ground] = true, [Enum.Material.Mud] = true, [Enum.Material.Sand] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Rock] = true }
local HARD = { [Enum.Material.Metal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.Foil] = true }
-- A bullet that meets a wall or the ground: chips, dust that is thrown back, and a hole. power: 0.2 is a pistol, 1 a shotgun or rifle
function I.surface(r: RaycastResult, color: Color3, power: number)
	local at, n = r.Position, r.Normal
	if (at - eye()).Magnitude > 200 then return end
	local earth = EARTH[r.Material] or r.Instance:IsA("Terrain")
	local tone = earth and rgb(116, 98, 72) or r.Instance.Color
	if HARD[r.Material] then
		G.sparks(at, rgb(255, 190, 90), 6 + power * 8, 40, 0.28, n, 55)
		G.flash(at, rgb(255, 200, 120), 1 + power, 0.08)
		Kit.sound("click", at, 2.2)
	else
		G.emit(at, 3 + power * 4, { tex = "smoke", color = tone:Lerp(WHITE, 0.15), solid = true, size = { 0.3, 1.4 + power * 2 }, speed = { 3, 9 + power * 9 }, dir = n, spread = 26, life = { 0.3, 0.75 }, drag = 4 })
		G.emit(at, 3 + power * 5, { tex = "shard", color = tone, solid = true, size = { 0.3, 0.12 }, speed = { 8, 20 + power * 12 }, dir = n, spread = 45, life = { 0.3, 0.6 }, fall = 55 })
	end
	if not earth and not few() then mark(at, n, 0.35 + power * 0.4, "soft_glow", rgb(12, 10, 10), 0.05, 6, nil, 34) end
end

-- The strongest guns also push the air: a ring at the barrel, smoke that lingers and a low thump. recoil comes from Config
function I.muzzle(at: Vector3, dir: Vector3, color: Color3, recoil: number)
	if recoil < 1.8 then return end
	local n = math.min(1, (recoil - 1.2) / 3.5)
	G.wave(at + dir * 0.6, 0.2, 1 + n * 1.8, color:Lerp(WHITE, 0.4), 0.16, dir, 0.3)
	G.emit(at, 2 + n * 3, { tex = "smoke", color = rgb(150, 144, 138), solid = true, size = { 0.3, 1.2 + n * 1.6 }, speed = { 2, 11 }, dir = dir, spread = 14, life = { 0.5, 1.1 }, drag = 3, fall = -2 })
	G.zoom(2 + n * 3)
	Kit.sound("thud", nil, 0.75 - n * 0.2)
end

-- ZOMBIES ---------------------------------------------------------------------------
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
function I.push(puppet, dir: Vector3, power: number)
	if puppet.def.boss then return end
	local now = os.clock()
	local old = puppet.push
	-- the pellets of one blast add up
	if old and now - old.at < 0.05 then old.power = math.min(46, old.power + power * 0.35) return end
	puppet.push = { at = now, dir = dir, power = math.min(46, power) }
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
	G.emit(at, 1, { tex = "pulse", color = rgb(255, 214, 190), to = rgb(190, 30, 34), size = { 1.5 * big, 6 * big }, life = { 0.14, 0.18 }, speed = { 0, 0.1 } })
	G.emit(z.cf.Position + V(0, 0.6, 0), 5 * big, { tex = "smoke", color = rgb(132, 118, 98), solid = true, size = { 1, 3.4 * big }, speed = { 4, 10 }, spread = 85, life = { 0.35, 0.7 } })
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
