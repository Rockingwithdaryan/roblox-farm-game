-- How the day's event looks and sounds: the supply plane and its parachute, colored smoke, lightning, glints on things still to be taken.
-- The server puts the things there (workspace.Event) and says what they do with attributes: Smoke, Key, Static, Hum.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local G = require(script.Parent.Glow)
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local M = {}
local function eye(): Vector3 return workspace.CurrentCamera.CFrame.Position end
local function smoke(p: BasePart, color: Color3)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color, e.LightInfluence = ColorSequence.new(color, color:Lerp(rgb(150, 140, 130), 0.5)), 0.5
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(0.4, 9), NumberSequenceKeypoint.new(1, 20) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Rate, e.SpreadAngle = NumberRange.new(7, 10), NumberRange.new(13, 18), G.lowParticles and 5 or 13, Vector2.new(7, 7)
	e.Acceleration, e.Rotation, e.RotSpeed = V(1.2, 0, 0.5), NumberRange.new(0, 360), NumberRange.new(-25, 25)
	e.Parent = p
end
local function glint(p: BasePart): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rgb(255, 214, 110))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 1.1), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime, e.Rate, e.Speed, e.SpreadAngle = NumberRange.new(1.1, 1.8), 12, NumberRange.new(1, 3), Vector2.new(60, 60)
	e.LightEmission, e.LightInfluence = 1, 0
	e.Parent = p
	return e
end

local keyed, noisy = {}, {}
local function learn(d: Instance)
	if d:IsA("BasePart") then
		local color = d:GetAttribute("Smoke")
		if color and not d:FindFirstChildOfClass("ParticleEmitter") then smoke(d, color) end
		if d:GetAttribute("Key") then keyed[d] = glint(d) end
		if d:GetAttribute("Static") then noisy[d] = 0 end
	elseif d:IsA("Model") and d:GetAttribute("Hum") then
		task.wait(0.3)
		local p = d:FindFirstChildWhichIsA("BasePart", true)
		if p then
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = rgb(170, 130, 255), 22, 1.6, p
			G.wear(p, rgb(150, 235, 230), 5, 0.7)
		end
	end
end

-- THE SUPPLY PLANE. Seen by everyone, wherever they are
local function named(name: string): Model?
	local m = RS.Assets:FindFirstChild(name)
	if not m then return nil end
	m = m:Clone()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end end
	return m
end
local function build(list): Model
	local m = Instance.new("Model")
	for _, q in list do
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = q[5] or "body", q[1], q[2], q[3], q[4] or Enum.Material.Metal
		if q[6] then p.Shape = q[6] end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = m
	end
	m.WorldPivot = CF()
	return m
end
local OLIVE, DARK = rgb(98, 104, 78), rgb(58, 60, 52)
local function plane(): Model
	return named("EV_PLANE") or build({
		{ V(46, 8, 8), CF(0, 5, 0) * CFrame.Angles(0, math.pi / 2, 0), OLIVE, nil, nil, Enum.PartType.Cylinder },
		{ V(8, 8, 8), CF(0, 5, -23), OLIVE, nil, nil, Enum.PartType.Ball }, { V(5, 2, 3), CF(0, 7.6, -23.5), rgb(120, 160, 170), Enum.Material.Glass },
		{ V(64, 1, 9), CF(0, 8.6, -4), OLIVE }, { V(24, 0.8, 5), CF(0, 8, 21), OLIVE }, { V(0.8, 11, 6), CF(0, 13, 21), OLIVE },
		{ V(9, 3, 3), CF(-13, 8, -7) * CFrame.Angles(0, math.pi / 2, 0), DARK, nil, nil, Enum.PartType.Cylinder }, { V(9, 3, 3), CF(13, 8, -7) * CFrame.Angles(0, math.pi / 2, 0), DARK, nil, nil, Enum.PartType.Cylinder },
		{ V(9.6, 0.7, 0.3), CF(-13, 8, -11.8), DARK, nil, "prop" }, { V(9.6, 0.7, 0.3), CF(13, 8, -11.8), DARK, nil, "prop" },
		{ V(1, 1, 1), CF(-32, 8.6, -4), rgb(255, 75, 58), Enum.Material.Neon }, { V(1, 1, 1), CF(32, 8.6, -4), rgb(123, 255, 176), Enum.Material.Neon },
	})
end
local function chute(): Model
	local m = named("EV_PARACHUTE")
	if m then return m end
	local list = {}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local turn = CFrame.Angles(0, a, 0)
		table.insert(list, { V(8.4, 0.5, 10), CF(0, 19, 0) * turn * CF(0, 0, -5.4) * CFrame.Angles(-0.52, 0, 0), i % 2 == 0 and rgb(232, 120, 52) or rgb(230, 222, 204), Enum.Material.Fabric })
		table.insert(list, { V(0.12, 18, 0.12), CF(0, 0, 0) * turn * CF(0, 8.4, -5) * CFrame.Angles(-0.5, 0, 0), rgb(210, 200, 180), Enum.Material.Fabric })
	end
	return build(list)
end
local HEIGHT, SPEED, OVER, DOWN = 175, 145, 7.2, 23.7 -- it is overhead after OVER seconds, and the crate is down after DOWN
function M.airdrop(at: Vector3, way: Vector3)
	local p = plane()
	p.Parent = Fx.bin
	local props, base = {}, {}
	for _, d in p:GetDescendants() do if d:IsA("BasePart") and d.Name:find("prop") then props[d] = p:GetPivot():ToObjectSpace(d.CFrame) end end
	local crate = named("EV_SUPPLY") or named("P_CRATE")
	local silk = chute()
	local _, size = crate:GetBoundingBox()
	local engine = Kit.loop("9118747549", 1.7)
	engine:Play()
	local began, opened, done = os.clock(), false, false
	local conn
	conn = RunService.PreRender:Connect(function()
		local t = os.clock() - began
		if p.Parent then
			local pos = V(at.X, at.Y + HEIGHT, at.Z) + way * (t - OVER) * SPEED
			local cf = CFrame.lookAlong(pos, way) * CFrame.Angles(0, 0, math.sin(t * 0.7) * 0.05)
			p:PivotTo(cf)
			for d, o in props do d.CFrame = cf * o * CFrame.Angles(0, 0, t * 32) end
			engine.Volume = math.clamp(1 - (pos - eye()).Magnitude / 900, 0, 1) * 0.9
			if t > OVER * 2.3 then p:Destroy() engine.Volume = 0 end
		end
		if t > OVER and not opened then opened = true crate.Parent, silk.Parent = Fx.bin, Fx.bin Kit.sound("swing", nil, 0.5) end
		if opened then
			local n = math.clamp((t - OVER) / (DOWN - OVER), 0, 1)
			local y = (1 - n) ^ 1.12 * (HEIGHT - 8)
			local swing = CFrame.Angles(math.sin(t * 1.4) * 0.12 * (1 - n), t * 0.12, math.cos(t * 1.1) * 0.12 * (1 - n))
			local cf = CF(at + V(math.sin(t * 0.5) * 9 * (1 - n), y, 0)) * swing
			local box = crate:GetBoundingBox()
			crate:PivotTo(cf * CF(0, size.Y / 2, 0) * box:ToObjectSpace(crate:GetPivot()))
			silk:PivotTo(cf * CF(0, size.Y, 0))
			if n >= 1 and not done then
				done = true
				G.smoke(at + V(0, 1, 0), rgb(168, 150, 124), 22, 5, 14)
				G.shake(0.5, at, 90)
				Kit.sound("boom", at, 0.55)
				Kit.tween(silk.PrimaryPart or silk:FindFirstChildWhichIsA("BasePart", true), 0.1, {})
			end
		end
		if t > DOWN + 0.8 then
			conn:Disconnect()
			engine:Destroy()
			crate:Destroy()
			silk:Destroy()
			p:Destroy()
		end
	end)
	return base
end
-- LIGHTNING: the ground sparks first, so there is time to run
function M.bolt(at: Vector3, wait: number)
	if (at - eye()).Magnitude > 420 then return end
	local blue = rgb(170, 200, 255)
	Fx.ring(at + V(0, 0.4, 0), 10, blue, wait)
	for _ = 1, math.floor(wait / 0.15) do
		G.sparks(at + V((math.random() - 0.5) * 14, 0.6, (math.random() - 0.5) * 14), blue, 3, 14, 0.5)
		task.wait(0.15)
	end
	local top = at + V(math.random(-40, 40), 210, math.random(-40, 40))
	local from = top
	for i = 1, 9 do
		local to = i == 9 and at or top:Lerp(at, i / 9) + V(math.random(-13, 13), 0, math.random(-13, 13))
		G.ray(from, to, blue, 2.2, 0.28)
		from = to
	end
	G.flash(at + V(0, 3, 0), blue, 22, 0.3)
	G.light(at + V(0, 6, 0), blue, 60, 6, 0.4)
	G.smoke(at, rgb(90, 86, 84), 8, 4, 8)
	G.shake(0.6, at, 80)
	Kit.sound("thunder", at, 1.15)
end

function M.start()
	Fx.on.Airdrop = M.airdrop
	Fx.on.Bolt = M.bolt
	for _, name in { "Event", "Radio" } do
		-- the depot has neither, and nothing that starts after this may wait for them
		task.spawn(function()
			local f = workspace:WaitForChild(name, 1e6)
			if not f then return end
			f.DescendantAdded:Connect(function(d) task.defer(learn, d) end)
			for _, d in f:GetDescendants() do task.spawn(learn, d) end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(0.4)
			local evt = Kit.profile and Kit.profile.evt
			local got = evt and evt.id == Kit.State:GetAttribute("EventId") and evt.got or {}
			local cam = eye()
			for p, e in keyed do
				if not p.Parent then keyed[p] = nil continue end
				local left = not got[p:GetAttribute("Key")]
				e.Enabled = left and (p.Position - cam).Magnitude < 170
				local q = p:FindFirstChildOfClass("ProximityPrompt")
				if q and not left then q.Enabled = false end
			end
			for p, t in noisy do
				if not p.Parent then noisy[p] = nil continue end
				if p:GetAttribute("Static") and os.clock() > t and (p.Position - cam).Magnitude < 100 then
					noisy[p] = os.clock() + 3 + math.random() * 4
					Kit.sound("static", p.Position, 0.8 + math.random() * 0.4)
					G.sparks(p.Position + V(0, 5, 0), rgb(255, 214, 140), 8, 16, 0.4)
				end
			end
		end
	end)
end
return M
