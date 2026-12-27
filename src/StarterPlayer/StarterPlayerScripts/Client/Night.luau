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
local run, aim, climb, lastShot, combo = 0, 0, 0, -9, 0
local reload -- the reload being played: its tracks, sounds and prop
local actions = Kit.Inputs:WaitForChild("Night")
local queued = false

local function alive()
	local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0
end

-- ANIMATION TRACKS ------------------------------------------------------------
-- Everything is in gun space: the middle of the gun is 0, the barrel points to -Z.
-- A track is a list of { time from 0 to 1, Vector3 or CFrame }.
local V, CF = Vector3.new, CFrame.new
local function turn(x, y, z) return CFrame.Angles(rad(x), rad(y), rad(z)) end
local function track(keys, t: number)
	for i = 2, #keys do
		if t < keys[i][1] then
			local a, b = keys[i - 1], keys[i]
			local u = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
			return a[2]:Lerp(b[2], u * u * (3 - 2 * u))
		end
	end
	return keys[#keys][2]
end

-- how each gun is loaded
local style = { popper = "pistol", husker = "rifle", sunlance = "rifle", harrow = "shells", longstalk = "bolt", gourd = "drum" }
local STILL = CF()

-- Builds the hand and gun movement for one reload. empty: the magazine ran dry, so the gun is racked at the end.
local function makeReload(id: string, empty: boolean, shells: number)
	local v, g = view, view.grip
	local rest, right = v.left.Position, v.right.Position
	local away = V(g.X - 0.35, g.Y - 2.4, g.Z + 0.5) -- down at the belt, out of sight
	local kind = style[id]
	local o = { gun = {}, left = {}, sounds = {}, show = {} }
	if kind == "rifle" or kind == "pistol" then
		local small = kind == "pistol"
		local well = small and g + V(-0.05, -0.8, 0.02) or g + V(-0.05, -0.82, -0.78)
		local up = CF(-0.4, 0.5, 0.05) * turn(20, 16, -34) -- up by the face, magazine well toward the free hand
		local low = CF(-0.3, small and -0.35 or -0.6, 0.15) * turn(34, 8, -20) -- dropped to the belt while the fresh magazine comes out
		local slide = small and g + V(-0.02, 0.32, 0.1) or g + V(-0.2, 0.12, -0.55)
		local k = empty and 1 or 1.3 -- without the rack, the rest fills the time
		o.prop = small and V(0.17, 0.75, 0.3) or V(0.2, 0.95, 0.42)
		o.gun = { { 0, STILL }, { 0.13 * k, up }, { 0.25 * k, up }, { 0.29 * k, up * CF(0, -0.1, 0) * turn(-7, 0, 5) }, { 0.38 * k, low }, { 0.47 * k, low }, { 0.57 * k, up * turn(3, 0, -3) }, { 0.62 * k, up * CF(0, 0.13, 0) * turn(6, 0, 0) }, { 0.68 * k, up } }
		o.left = { { 0, rest }, { 0.15 * k, well }, { 0.25 * k, well }, { 0.37 * k, away }, { 0.45 * k, away }, { 0.56 * k, well - V(0.05, 0.42, -0.08) }, { 0.62 * k, well }, { 0.67 * k, well } }
		o.show = { 0.22 * k, 0.66 * k }
		o.sounds = { { 0.13 * k, "swing", 1.2 }, { 0.26 * k, "click", 0.7 }, { 0.61 * k, "thud", 2.2 }, { 0.62 * k, "click", 1.1 } }
		if empty then
			local tilt = CF(-0.12, 0.1, 0.18) * turn(8, 10, 22)
			for _, q in { { 0.76, tilt }, { 0.82, tilt * CF(0, 0, 0.14) * turn(4, 0, 0) }, { 0.86, tilt * CF(0, 0, -0.07) }, { 0.9, tilt } } do table.insert(o.gun, q) end
			for _, q in { { 0.76, slide }, { 0.82, slide + V(0, 0, 0.42) }, { 0.85, slide + V(-0.1, 0.05, 0.4) } } do table.insert(o.left, q) end
			table.insert(o.sounds, { 0.8, "click", 0.6 })
			table.insert(o.sounds, { 0.85, "click", 1.5 })
		end
	elseif kind == "shells" then
		-- roll the gun over and thumb shells in one at a time, then pump
		local over = CF(-0.35, 0.5, 0.1) * turn(14, 18, -58)
		local port = g + V(-0.04, -0.34, -0.72)
		o.prop, o.round, o.color = V(0.42, 0.2, 0.2), true, Color3.fromRGB(190, 44, 38)
		o.gun, o.left = { { 0, STILL }, { 0.1, over } }, { { 0, rest } }
		local span = 0.72 / shells
		for i = 0, shells - 1 do
			local a = 0.1 + i * span
			for _, q in { { a + span * 0.3, port + V(-0.12, -1.3, 0.35) }, { a + span * 0.7, port - V(0, 0.12, -0.12) }, { a + span * 0.86, port + V(0, 0.06, -0.18) } } do table.insert(o.left, q) end
			table.insert(o.gun, { a + span * 0.68, over })
			table.insert(o.gun, { a + span * 0.86, over * CF(0, 0.04, -0.03) * turn(3, 0, 2) })
			table.insert(o.sounds, { a + span * 0.8, "click", 0.9 + i * 0.05 })
		end
		o.show = { 0.14, 0.8 }
		for _, q in { { 0.88, rest }, { 0.92, rest + V(0, 0, 0.5) }, { 0.96, rest } } do table.insert(o.left, q) end
		for _, q in { { 0.88, CF(0, 0.05, 0.05) * turn(8, 4, -6) }, { 0.92, CF(0, 0, 0.14) * turn(5, 2, -8) } } do table.insert(o.gun, q) end
		table.insert(o.sounds, { 0.9, "click", 0.55 })
		table.insert(o.sounds, { 0.95, "click", 0.8 })
	elseif kind == "bolt" then
		-- the trigger hand works the bolt while the other hand swaps the magazine
		local up = CF(-0.35, 0.4, 0.15) * turn(14, 14, -30)
		local well, handle = g + V(-0.05, -0.62, -0.8), g + V(0.2, 0.08, -0.35)
		o.prop = V(0.2, 0.5, 0.6)
		o.gun = { { 0, STILL }, { 0.1, CF(0, 0.08, 0.1) * turn(6, 4, 12) }, { 0.2, CF(0, 0.05, 0.2) * turn(9, 4, 14) }, { 0.32, up }, { 0.4, up * turn(-5, 0, 0) }, { 0.5, CF(-0.25, -0.35, 0.15) * turn(26, 8, -16) }, { 0.54, CF(-0.25, -0.35, 0.15) * turn(26, 8, -16) }, { 0.63, up }, { 0.68, up * CF(0, 0.1, 0) * turn(5, 0, 0) }, { 0.78, CF(0, 0.06, 0.18) * turn(8, 4, 14) }, { 0.86, CF(0, 0.05, 0) * turn(4, 3, 10) } }
		o.right = { { 0, right }, { 0.08, handle }, { 0.12, handle + V(0, 0.16, 0) }, { 0.2, handle + V(0, 0.16, 0.6) }, { 0.3, right }, { 0.7, right }, { 0.77, handle + V(0, 0.16, 0.6) }, { 0.84, handle + V(0, 0.16, 0) }, { 0.88, handle }, { 0.96, right } }
		o.left = { { 0, rest }, { 0.26, rest }, { 0.35, well }, { 0.4, well }, { 0.5, away }, { 0.54, away }, { 0.64, well - V(0.04, 0.35, 0) }, { 0.68, well }, { 0.72, well }, { 0.84, rest } }
		o.show = { 0.38, 0.71 }
		o.sounds = { { 0.11, "click", 0.8 }, { 0.19, "click", 0.6 }, { 0.4, "click", 0.7 }, { 0.68, "thud", 2.1 }, { 0.83, "click", 0.7 }, { 0.87, "click", 1.2 } }
	else
		-- tip the barrel up, feed the drum, flick it shut
		local open = CF(-0.45, 0.35, 0.2) * turn(34, 22, -34)
		local drum = g + V(-0.32, -0.3, -0.55)
		o.prop, o.round, o.color = V(0.55, 0.36, 0.36), true, Color3.fromRGB(196, 160, 60)
		o.gun, o.left = { { 0, STILL }, { 0.14, open }, { 0.2, open * turn(0, 0, -10) } }, { { 0, rest }, { 0.14, drum }, { 0.2, drum + V(-0.2, 0, 0) } }
		local span = 0.56 / shells
		for i = 0, shells - 1 do
			local a = 0.22 + i * span
			for _, q in { { a + span * 0.35, away }, { a + span * 0.78, drum - V(0.05, 0.1, -0.2) }, { a + span * 0.92, drum } } do table.insert(o.left, q) end
			table.insert(o.gun, { a + span * 0.75, open * turn(0, 0, -10) })
			table.insert(o.gun, { a + span * 0.92, open * turn(4, 0, 14) })
			table.insert(o.sounds, { a + span * 0.88, "thud", 1.9 })
		end
		o.show = { 0.3, 0.78 }
		table.insert(o.gun, { 0.86, CF(-0.1, 0.05, 0.15) * turn(10, 8, 18) })
		table.insert(o.sounds, { 0.12, "click", 0.6 })
		table.insert(o.sounds, { 0.85, "click", 1.1 })
	end
	table.insert(o.gun, { 1, STILL })
	table.insert(o.left, { 1, rest })
	if o.right then table.insert(o.right, { 1, right }) end
	return o
end

-- Three axe blows that follow one another: down from the right, back from the left, and straight overhead.
local chops = {
	{ { 0, STILL }, { 0.24, CF(0.45, 0.62, 0.42) * turn(52, -28, -34) }, { 0.3, CF(0.45, 0.66, 0.46) * turn(56, -30, -36) }, { 0.44, CF(-0.7, -0.42, -0.95) * turn(-52, 42, 30) }, { 0.56, CF(-0.95, -0.72, -0.6) * turn(-66, 58, 40) }, { 1, STILL } },
	{ { 0, STILL }, { 0.24, CF(-1.05, 0.3, 0.1) * turn(24, 74, 62) }, { 0.3, CF(-1.1, 0.32, 0.12) * turn(26, 80, 66) }, { 0.44, CF(0.25, -0.12, -1) * turn(-18, -34, 58) }, { 0.56, CF(0.6, -0.3, -0.6) * turn(-24, -62, 46) }, { 1, STILL } },
	{ { 0, STILL }, { 0.26, CF(-0.5, 0.95, 0.5) * turn(84, 4, 4) }, { 0.33, CF(-0.5, 1, 0.55) * turn(90, 4, 4) }, { 0.45, CF(-0.55, -0.25, -1.25) * turn(-48, 4, 0) }, { 0.58, CF(-0.55, -0.5, -1) * turn(-60, 4, 0) }, { 1, STILL } },
}
local CHOP = 0.58 -- seconds
local BITE = 0.4 -- share of the swing when the blade lands

local function clearView()
	if view then view.model:Destroy() view = nil end
	reload = nil
	workspace.CurrentCamera.FieldOfView = 70
end
local function buildView(id)
	clearView()
	local model = Kit.Assets["W_" .. id:upper()]:Clone()
	local center, size = model:GetBoundingBox()
	local kept = model:GetAttribute("KeepPivot") and center:PointToObjectSpace(model:GetPivot().Position)
	local parts, offsets, groups = {}, {}, {}
	local function add(p, offset, group)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		table.insert(parts, p)
		table.insert(offsets, offset)
		table.insert(groups, group)
	end
	for _, d in model:GetDescendants() do if d:IsA("BasePart") then add(d, center:Inverse() * d.CFrame, "gun") end end
	-- gloved arms. Each hand moves on its own
	local function arm(group, x, z, yaw, y)
		local function limb(shape, s, at, color, mat)
			local p = Instance.new("Part")
			p.Shape, p.Size, p.Color, p.Material, p.Parent = shape, s, color, mat or Enum.Material.SmoothPlastic, model
			add(p, at, group)
		end
		-- fingerless glove, strap, bandaged wrist and a rolled, dusty sleeve
		local along = CFrame.Angles(0, rad(90), 0)
		limb(Enum.PartType.Ball, Vector3.one * 0.46, CF(0, 0, 0), Color3.fromRGB(66, 62, 54), Enum.Material.Fabric)
		limb(Enum.PartType.Ball, V(0.3, 0.3, 0.3), CF(-0.02, 0.1, -0.17), Color3.fromRGB(214, 164, 128))
		limb(Enum.PartType.Cylinder, V(0.16, 0.47, 0.47), CF(0, 0, 0.24) * along, Color3.fromRGB(38, 36, 34))
		limb(Enum.PartType.Cylinder, V(0.4, 0.38, 0.38), CF(0, 0, 0.5) * along, Color3.fromRGB(196, 184, 160), Enum.Material.Fabric)
		limb(Enum.PartType.Cylinder, V(2.6, 0.44, 0.44), CF(0, 0, 1.95) * along, Color3.fromRGB(92, 92, 66), Enum.Material.Fabric)
		return CF(x, y or -0.42, z) * CFrame.Angles(0, rad(yaw), 0) * CFrame.Angles(rad(38), 0, 0)
	end
	local melee = C.Weapons[id].melee
	local left, right
	local g = kept or V(0, 0, size.Z * 0.2)
	if kept and not melee then
		right = arm("right", g.X, g.Z + 0.16, 8, g.Y - 0.42)
		if size.Z > 2.6 then left = arm("left", g.X - 0.12, g.Z - math.min(1.15, size.Z * 0.28), -26, g.Y - 0.3)
		else left = arm("left", g.X - 0.2, g.Z + 0.1, -30, g.Y - 0.62) end -- a second hand steadies the pistol
	else
		right = arm("right", 0.05, size.Z * (melee and 0.3 or 0.2), 8, melee and -0.06)
		left = arm("left", -0.15, -size.Z * (melee and 0 or 0.16), -26, melee and -0.06)
	end
	-- the magazine or shell carried during a reload
	local prop = Instance.new("Part")
	prop.Material, prop.Size, prop.Parent = Enum.Material.Metal, V(0.2, 0.2, 0.2), model
	add(prop, CF(), "prop")
	model.Name = "View"
	model.Parent = workspace.CurrentCamera
	view = { model = model, out = kept and (melee and 0.3 or 0.75) or 0, low = kept and not melee and 0.14 or 0, parts = parts, offsets = offsets, groups = groups, size = size, id = id, left = left, right = right, grip = g, prop = prop }
	draw = 1
end

function Night.equip(id: string)
	if not Kit.profile or not Kit.profile.weapons[id] then return end
	Night.held = id
	reloadEnd, reload = 0, nil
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
	-- topping up a gun that still has a round in it is quicker, because it needs no racking
	reloadEnd = reloadStart + d.reload * (Kit.profile.perks.quickpick and 0.6 or 1) * (a.mag > 0 and C.QuickReload or 1)
	if view then
		reload = makeReload(Night.held, a.mag <= 0, math.clamp(math.min(d.mag - a.mag, a.reserve), 1, 6))
		reload.last = 0
		view.prop.Shape = reload.round and Enum.PartType.Cylinder or Enum.PartType.Block
		view.prop.Size, view.prop.Color = reload.prop, reload.color or Color3.fromRGB(46, 46, 48)
	end
	Hud.gun(Night.held, true)
	task.spawn(Kit.call, "reload")
end

local function zombieOf(part)
	local m = part
	while m and m.Parent ~= Puppets.folder do m = m.Parent end
	return m and m:GetAttribute("Id")
end

local function muzzle()
	local cam = workspace.CurrentCamera.CFrame
	return view and (cam * CFrame.new(0.7 * (1 - aim), -0.55 + aim * 0.3, -1.6 - view.out - view.size.Z * 0.5)).Position or cam.Position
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
		swing, combo = now, now - swing < 1.3 and combo % #chops + 1 or 1
		Kit.sound("swing", nil, 0.8)
		task.delay(CHOP * BITE, function()
			if not Kit.armed() or not alive() or Night.held ~= "pitchfork" then return end
			local from = workspace.CurrentCamera.CFrame
			local struck = {}
			for _, z in Puppets.live do
				if z.zombie and not z.died then
					local to = z.cf.Position + Vector3.new(0, z.rig.size.Y * 0.5, 0) - from.Position
					if to.Magnitude < d.range + z.rig.size.X * 0.4 and to.Unit:Dot(from.LookVector) > 0.45 and #struck < 3 then
						table.insert(struck, { tonumber(z.root.Name), false })
						Fx.burst(z.cf.Position + Vector3.new(0, 3, 0), Color3.fromRGB(126, 160, 96), 7, 22, 0.45)
					end
				end
			end
			if #struck > 0 then
				Hud.hit(false)
				Kit.sound("thud", nil, 1.5)
				climb -= 1.2
			end
			Kit.Net.Shot:FireServer(from.Position, from.Position + from.LookVector * d.range, struck)
		end)
		return
	else
		kick = math.min(kick + d.recoil * 0.4 * (1 - aim * 0.4), 3)
		climb += math.min(2.4, d.recoil * 0.4)
		lastShot = now
		Hud.spread = math.min(26, Hud.spread + 5 + d.recoil * 3)
		Kit.sound("shot", nil, d.recoil > 3 and 0.55 or d.recoil > 1 and 0.75 or 1.1)
		local from = muzzle()
		local flash = Fx.part(Vector3.one * (0.4 + d.recoil * 0.12), CFrame.new(from), d.color, Enum.Material.Neon, Enum.PartType.Ball)
		task.delay(0.04, function() flash:Destroy() end)
		for _ = 1, d.pellets or 1 do
			local s = d.spread * (1 - aim * (d.pellets and 0.3 or 0.65))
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
	local sprintKey = Kit.Inputs:WaitForChild("Common"):WaitForChild("Sprint")
	local aimed = 0 -- how much climb has been applied to the camera
	RunService:BindToRenderStep("NightView", Enum.RenderPriority.Camera.Value + 2, function(dt)
		Hud.spread = math.max(0, Hud.spread - dt * 50)
		if not view then
			queued, Night.aiming = false, false
			climb, aimed, run, aim = 0, 0, 0, 0
			return
		end
		if not alive() then
			for _, p in view.parts do p.LocalTransparencyModifier = 1 end
			queued = false
			return
		end
		local now = os.clock()
		local cam = workspace.CurrentCamera
		local d = C.Weapons[Night.held]
		local root = Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local speed = root and (root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude or 0
		local reloading = now < reloadEnd and reload
		local aiming = actions.Aim:GetState() and not d.melee and not reloading and not Night.blocked
		-- running lowers the gun, and it can't fire until it is back up
		local running = sprintKey:GetState() and speed > 20 and not aiming
		run += ((running and 1 or 0) - run) * math.min(1, dt * (running and 9 or 13))
		aim += ((aiming and 1 or 0) - aim) * math.min(1, dt * 14)
		Night.running, Night.aiming = running, aiming
		Hud.focus(d.melee and 1 or 1 - math.max(run, reloading and 0.75 or 0))
		cam.FieldOfView = 70 + run * 7 - aim * (Night.held == "longstalk" and 38 or 18)

		local held = actions.Fire:GetState()
		local ready = d.melee or (not running and run < 0.3)
		if ready and not Night.blocked and (queued or (held and (d.auto or d.melee))) then shoot() end
		queued = false
		if not view then return end

		-- recoil pushes the view up, then lets most of it settle
		climb = climb > 0 and math.max(0, climb - dt * (2 + climb * 5)) or math.min(0, climb + dt * 9)
		local push = climb - aimed
		aimed = climb
		if math.abs(push) > 0.001 then cam.CFrame *= CFrame.Angles(rad(push), 0, 0) end

		kick = math.max(0, kick - dt * (4 + kick * 6))
		draw = math.max(0, draw - dt * 3.4)
		local look = cam.CFrame:VectorToObjectSpace(lastLook)
		lastLook = cam.CFrame.LookVector
		sway = sway:Lerp(Vector2.new(math.clamp(look.X, -0.1, 0.1), math.clamp(look.Y, -0.1, 0.1)), math.min(1, dt * 12))
		bob += dt * speed * (0.55 - run * 0.14)
		local walk = math.min(1, speed / 16) * (1 - aim * 0.85) * (1 - run)
		local calm = 1 - aim * 0.8
		local hip = V(0.75, -0.78 - view.low, -1.5 - view.out - view.size.Z * 0.12)
		local sight = V(0, -view.size.Y * 0.5 - 0.06, -1.25 - view.size.Z * 0.42)
		local at = hip:Lerp(sight, aim)
		local cf = cam.CFrame * CF(at + V(math.sin(bob) * 0.05 * walk + sway.X * 2 * calm, -math.abs(math.cos(bob)) * 0.06 * walk + sway.Y * 2 * calm - draw * draw * 1.4 + math.sin(now * 1.6) * 0.012 * calm, kick * 0.16))
		cf *= CFrame.Angles(rad(kick * 5 * (1 - aim * 0.6) - draw * draw * 50), rad(2) * (1 - aim) + sway.X * calm, rad(sway.X * 60 * calm + draw * 20))
		if run > 0.01 then
			-- tucked across the chest, swinging with each stride
			local stride, step = math.sin(bob), math.abs(math.cos(bob))
			local tuck
			if d.melee then tuck = CF(0.12 + stride * 0.1, -0.25 - step * 0.12, 0.45) * turn(38 + stride * 9, -12, -18)
			elseif view.size.Z < 2.6 then tuck = CF(-0.18 + stride * 0.07, 0.1 - step * 0.1, 0.5) * turn(52 + stride * 5, 16, -8 + stride * 5)
			else tuck = CF(-0.32 + stride * 0.13, -0.2 - step * 0.13, 0.42 + stride * 0.05) * turn(-10 + step * 7, 50 + stride * 6, 14 + stride * 7) end
			cf *= STILL:Lerp(tuck, reloading and run * 0.25 or run)
		end

		local left, right = view.left, view.right
		local prop
		if reloading then
			local t = (now - reloadStart) / (reloadEnd - reloadStart)
			cf *= track(reload.gun, t)
			local hand = track(reload.left, t)
			left = CF(hand) * left.Rotation
			if reload.right then right = CF(track(reload.right, t)) * right.Rotation end
			if t > reload.show[1] and t < reload.show[2] then prop = CF(hand + V(0.05, reload.round and 0.26 or 0.42, -0.08)) * turn(reload.round and 0 or -8, reload.round and 90 or 0, 0) end
			for _, q in reload.sounds do if t >= q[1] and reload.last < q[1] then Kit.sound(q[2], nil, q[3]) end end
			reload.last = t
		elseif style[Night.held] == "shells" or style[Night.held] == "bolt" then
			-- pump the shotgun or work the bolt after each shot
			local t = (now - lastShot - 0.14) / math.min(0.5, d.rate - 0.2)
			if t > 0 and t < 1 then
				local back = math.sin(t * math.pi)
				if style[Night.held] == "shells" then left = CF(left.Position + V(0, 0, 0.5 * back)) * left.Rotation
				else right = CF(right.Position:Lerp(view.grip + V(0.2, 0.24, -0.35 + 0.6 * back), math.min(1, back * 2.2))) * right.Rotation end
				cf *= CF(0, -0.03 * back, 0.08 * back) * turn(4 * back, 0, -9 * back)
				if not view.cycled then view.cycled = true Kit.sound("click", nil, 0.6) end
			elseif t >= 1 then view.cycled = false end
		end
		if d.melee then
			cf *= turn(12, 10, 0)
			local t = (now - swing) / CHOP
			if t < 1 and chops[combo] then cf *= track(chops[combo], t) end
		end
		local where = { gun = cf, left = cf * left, right = cf * right, prop = prop and cf * prop or cf }
		local frames = table.create(#view.parts)
		for i, o in view.offsets do
			local g = view.groups[i]
			frames[i] = where[g] * o
			view.parts[i].LocalTransparencyModifier = g == "prop" and not prop and 1 or 0
		end
		workspace:BulkMoveTo(view.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

return Night
