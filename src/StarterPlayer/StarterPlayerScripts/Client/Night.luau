-- First-person fighting, at night or with a weapon drawn in the day: weapon in hand, aiming, firing, reloading and swapping.
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Fx = require(script.Parent.Fx)
local Puppets = require(script.Parent.Puppets)

local Night = { held = "popper" }
local rad = math.rad
local view, nextShot, reloadStart, reloadEnd = nil, 0, 0, 0
local kick, swing, draw, bob, sway = 0, -9, 0, 0, Vector2.zero
local actions = Kit.Inputs:WaitForChild("Night")
local queued = false

local function alive()
	local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0
end

local function clearView() if view then view.model:Destroy() view = nil end end
local function buildView(id)
	clearView()
	local model = Kit.Assets["W_" .. id:upper()]:Clone()
	local center, size = model:GetBoundingBox()
	local grip = model:GetAttribute("KeepPivot") and center:PointToObjectSpace(model:GetPivot().Position)
	local parts, offsets = {}, {}
	local function add(p, offset)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		table.insert(parts, p)
		table.insert(offsets, offset)
	end
	for _, d in model:GetDescendants() do if d:IsA("BasePart") then add(d, center:Inverse() * d.CFrame) end end
	-- gloved arms
	local function arm(x, z, yaw, y)
		local cf = CFrame.new(x, y or -0.42, z) * CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(38), 0, 0)
		local function limb(shape, s, at, color)
			local p = Instance.new("Part")
			p.Shape, p.Size, p.Color, p.Material, p.Parent = shape, s, color, Enum.Material.SmoothPlastic, model
			add(p, cf * at)
		end
		-- rounded glove, cuff and sleeve
		local along = CFrame.Angles(0, rad(90), 0)
		limb(Enum.PartType.Ball, Vector3.one * 0.46, CFrame.new(0, 0, 0), Color3.fromRGB(150, 98, 58))
		limb(Enum.PartType.Cylinder, Vector3.new(0.18, 0.46, 0.46), CFrame.new(0, 0, 0.26) * along, Color3.fromRGB(196, 146, 92))
		limb(Enum.PartType.Cylinder, Vector3.new(2.8, 0.4, 0.4), CFrame.new(0, 0, 1.7) * along, Color3.fromRGB(116, 134, 96))
	end
	local melee = C.Weapons[id].melee
	if grip and not melee then
		arm(grip.X, grip.Z + 0.16, 8, grip.Y - 0.42)
		if size.Z > 2.6 then arm(grip.X - 0.12, grip.Z - math.min(1.15, size.Z * 0.28), -26, grip.Y - 0.3) end
	else
		arm(0.05, size.Z * (melee and 0.3 or 0.2), 8, melee and -0.06)
		if size.Z > 2.6 then arm(-0.15, -size.Z * (melee and 0 or 0.16), -26, melee and -0.06) end
	end
	model.Name = "View"
	model.Parent = workspace.CurrentCamera
	view = { model = model, out = grip and (melee and 0.3 or 0.75) or 0, low = grip and not melee and 0.14 or 0, parts = parts, offsets = offsets, size = size, id = id }
	draw = 1
end

function Night.equip(id: string)
	if not Kit.profile or not Kit.profile.weapons[id] then return end
	Night.held = id
	reloadEnd = 0
	if Kit.armed() then buildView(id) end
	Hud.gun(id, false)
	Kit.sound("click")
	task.spawn(Kit.call, "equip", id)
end

function Night.owned()
	local list = {}
	for _, id in C.WeaponOrder do if Kit.profile and Kit.profile.weapons[id] then table.insert(list, id) end end
	return list
end
function Night.slot(i: number) local id = Night.owned()[i] if id and id ~= Night.held then Night.equip(id) end end

function Night.reload()
	local d, a = C.Weapons[Night.held], Kit.ammo[Night.held]
	if d.melee or not a or a.mag >= d.mag or a.reserve <= 0 or os.clock() < reloadEnd then return end
	reloadStart = os.clock()
	reloadEnd = reloadStart + d.reload * (Kit.profile.perks.quickpick and 0.6 or 1)
	Hud.gun(Night.held, true)
	Kit.sound("swing", nil, 0.7)
	task.spawn(Kit.call, "reload")
end

local function zombieOf(part)
	local m = part
	while m and m.Parent ~= Puppets.folder do m = m.Parent end
	return m and m:GetAttribute("Id")
end

local function muzzle()
	local cam = workspace.CurrentCamera.CFrame
	return view and (cam * CFrame.new(0.7, -0.55, -1.6 - view.out - view.size.Z * 0.5)).Position or cam.Position
end

local function shoot()
	local now = os.clock()
	local d, a = C.Weapons[Night.held], Kit.ammo[Night.held]
	if now < nextShot or now < reloadEnd or not alive() then return end
	if not d.melee then
		if not a then return end
		if a.mag <= 0 then return Night.reload() end
		a.mag -= 1
	end
	nextShot = now + d.rate
	local cam = workspace.CurrentCamera.CFrame
	local origin = cam.Position
	local hits, tip = {}, origin + cam.LookVector * d.range
	local headshot = false
	if d.melee then
		swing = now
		Kit.sound("swing")
		for _, z in Puppets.live do
			if z.zombie and not z.died then
				local to = z.cf.Position + Vector3.new(0, z.rig.size.Y * 0.5, 0) - origin
				if to.Magnitude < d.range + z.rig.size.X * 0.4 and to.Unit:Dot(cam.LookVector) > 0.45 and #hits < 3 then
					table.insert(hits, { tonumber(z.root.Name), false })
					Fx.burst(z.cf.Position + Vector3.new(0, 3, 0), Color3.fromRGB(126, 160, 96), 4, 18, 0.4)
				end
			end
		end
	else
		kick = math.min(kick + d.recoil * 0.4, 3)
		Hud.spread = math.min(26, Hud.spread + 5 + d.recoil * 3)
		Kit.sound("shot", nil, d.recoil > 3 and 0.55 or d.recoil > 1 and 0.75 or 1.1)
		local from = muzzle()
		local flash = Fx.part(Vector3.one * (0.4 + d.recoil * 0.12), CFrame.new(from), d.color, Enum.Material.Neon, Enum.PartType.Ball)
		task.delay(0.04, function() flash:Destroy() end)
		for _ = 1, d.pellets or 1 do
			local s = d.spread
			local dir = (cam * CFrame.Angles(rad((math.random() - 0.5) * s), rad((math.random() - 0.5) * s), 0)).LookVector
			local params = RaycastParams.new()
			local skip = { Kit.player.Character, workspace.CurrentCamera, workspace:FindFirstChild("Fx") }
			params.FilterDescendantsInstances = skip
			local at, left = origin, d.pierce or 1
			local stop = origin + dir * d.range
			while left > 0 do
				local r = workspace:Raycast(at, stop - at, params)
				if not r then break end
				local id = zombieOf(r.Instance)
				if not id then
					stop = r.Position
					if not d.splash then Fx.burst(stop, r.Instance:IsA("Terrain") and Color3.fromRGB(110, 90, 60) or r.Instance.Color, 2, 10, 0.25) end
					break
				end
				local head = r.Instance:GetAttribute("Limb") == "head"
				headshot = headshot or head
				table.insert(hits, { id, head })
				Fx.burst(r.Position, Color3.fromRGB(126, 160, 96), 3, 14, 0.35)
				left -= 1
				if left == 0 or d.splash then stop = r.Position break end
				local model = r.Instance
				while model.Parent ~= Puppets.folder do model = model.Parent end
				table.insert(skip, model)
				params.FilterDescendantsInstances = skip
				at = r.Position
			end
			tip = stop
			Fx.beam(from, stop, d.color, d.splash and 0.4 or 0.1 + d.recoil * 0.03, 0.12)
		end
	end
	if #hits > 0 then Hud.hit(headshot) end
	Kit.Net.Shot:FireServer(origin, tip, hits)
	Hud.gun(Night.held, false)
	if a and a.mag <= 0 and a.reserve > 0 then task.delay(d.rate + 0.1, Night.reload) end
end

local function phase()
	local night = Kit.armed()
	actions.Enabled = night
	Kit.Inputs.Day.Enabled = not night
	Kit.player.CameraMode = night and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
	if night then
		if not Kit.profile or not Kit.profile.weapons[Night.held] then Night.held = "popper" end
		buildView(Night.held)
		Hud.gun(Night.held, false)
		Kit.player.CameraMinZoomDistance = 0.5
	else
		clearView()
		-- step the camera back out to third person
		Kit.player.CameraMinZoomDistance = 18
		task.delay(0.3, function() if not Kit.armed() then Kit.player.CameraMinZoomDistance = 6 end end)
	end
end

function Night.start()
	actions.Fire.Pressed:Connect(function() queued = true end)
	actions.Reload.Pressed:Connect(function() if Kit.armed() then Night.reload() end end)
	actions.Swap.Pressed:Connect(function()
		local list = Night.owned()
		local i = table.find(list, Night.held) or 1
		Night.equip(list[i % #list + 1])
	end)
	UIS.InputChanged:Connect(function(input, used)
		if used or not Kit.armed() or input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
		local list = Night.owned()
		local i = table.find(list, Night.held) or 1
		Night.equip(list[(i - 1 - math.sign(input.Position.Z)) % #list + 1])
	end)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(phase)
	Kit.armedChanged.Event:Connect(phase)
	phase()
	local lastLook = workspace.CurrentCamera.CFrame.LookVector
	RunService:BindToRenderStep("NightView", Enum.RenderPriority.Camera.Value + 2, function(dt)
		Hud.spread = math.max(0, Hud.spread - dt * 50)
		if not view then queued = false return end
		if not alive() then
			for _, p in view.parts do p.LocalTransparencyModifier = 1 end
			queued = false
			return
		end
		for _, p in view.parts do p.LocalTransparencyModifier = 0 end
		local d = C.Weapons[Night.held]
		local held = actions.Fire:GetState()
		if not Night.blocked and (queued or (held and (d.auto or d.melee))) then shoot() end
		queued = false

		local now = os.clock()
		local cam = workspace.CurrentCamera
		kick = math.max(0, kick - dt * (4 + kick * 6))
		draw = math.max(0, draw - dt * 4)
		local look = cam.CFrame:VectorToObjectSpace(lastLook)
		lastLook = cam.CFrame.LookVector
		sway = sway:Lerp(Vector2.new(math.clamp(look.X, -0.1, 0.1), math.clamp(look.Y, -0.1, 0.1)), math.min(1, dt * 12))
		local root = Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local speed = root and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude or 0
		bob += dt * speed * 0.55
		local walk = math.min(1, speed / 16)
		local cf = cam.CFrame * CFrame.new(0.75 + math.sin(bob) * 0.05 * walk + sway.X * 2, -0.78 - view.low - math.abs(math.cos(bob)) * 0.06 * walk + sway.Y * 2 - draw * 1.4 + math.sin(now * 1.6) * 0.012, -1.5 - view.out - view.size.Z * 0.12 + kick * 0.16)
		cf *= CFrame.Angles(rad(kick * 5 - draw * 50), rad(2) + sway.X, 0)
		if now < reloadEnd then
			-- dip, roll the weapon over, slap it back up
			local t = (now - reloadStart) / (reloadEnd - reloadStart)
			local dip = math.sin(math.min(1, t * 1.15) * math.pi)
			cf *= CFrame.new(-0.15 * dip, -0.35 * dip, 0) * CFrame.Angles(rad(28 * dip), 0, rad(-38 * dip + math.sin(t * 24) * 5 * dip))
		end
		if d.melee then
			local t = (now - swing) / 0.42
			cf *= CFrame.Angles(rad(12), rad(10), 0)
			if t < 1 then
				local back, thrust = math.max(0, 1 - t * 5), math.sin(math.clamp((t - 0.12) / 0.88, 0, 1) * math.pi)
				cf *= CFrame.new(-0.35 * thrust, 0.2 * thrust, back * 0.7 - thrust * 2.6) * CFrame.Angles(0, rad(8 * thrust), 0)
			end
		end
		local frames = table.create(#view.parts)
		for i, o in view.offsets do frames[i] = cf * o end
		workspace:BulkMoveTo(view.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Night
