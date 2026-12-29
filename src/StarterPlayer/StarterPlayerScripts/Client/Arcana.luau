-- Aiming and timing for crate weapons that attack in their own way (act in Config.Weapons). The damage is in Server.Arcana.
-- Also draws what they need on screen: the hint, the charge bar, the beat ring, target marks and the arrow circle.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Puppets = require(script.Parent.Puppets)
local Glow = require(script.Parent.Glow)
require(script.Parent.ArcanaFx)
local make, col = Kit.make, Kit.color
local V = Vector3.new

local A = { pull = 0, drawn = 0, gone = 0 } -- pull: how far a shot is drawn back. gone: until when the scythe is out of the hands
local hold, streak, again, cool, wasAim = 0, 0, 0, 0, false
local marks, lockAt = {}, 0
local current -- the weapon's id

-- ON SCREEN -------------------------------------------------------------------
local meterFill, meter = Kit.bar({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 46), Size = UDim2.fromOffset(150, 16), Visible = false, Parent = Kit.gui }, col.gold)
local hint = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 96), Size = UDim2.fromOffset(640, 24), Font = Kit.head, TextSize = 18, Outline = 2, TextTransparency = 1, Parent = Kit.gui })
local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, Round = 200, Visible = false, Parent = Kit.gui })
local ringLine = make("UIStroke", { Thickness = 3, Parent = ring })
local goal = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Round = 200, Visible = false, Parent = Kit.gui })
make("UIStroke", { Thickness = 2, Color = col.text, Transparency = 0.4, Parent = goal })
local pips = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 40), Size = UDim2.fromOffset(200, 26), Font = Kit.head, TextSize = 22, Outline = 2, Visible = false, Parent = Kit.gui })
local circle

local function show(n: number, color: Color3?)
	meter.Visible = n > 0
	meterFill.Size = UDim2.new(math.clamp(n, 0, 1), -2, 1, -2)
	meterFill.ImageColor3 = color or col.gold
end
local function clearMarks()
	for _, m in marks do if m.gui then m.gui:Destroy() end end
	marks = {}
end
local function hideCircle() if circle then circle:Destroy() circle = nil end end

function A.reset(id: string?)
	id = id or nil
	if not id and not current then return end
	local d = id and C.Weapons[id]
	hold, streak, again, wasAim, A.pull, A.gone, A.drawn = 0, 0, 0, false, 0, 0, 0
	clearMarks()
	hideCircle()
	show(0)
	local beat = d and d.act == "beat" or false
	ring.Visible, goal.Visible, pips.Visible = beat, beat, false
	if id ~= current and d and d.how then
		hint.Text, hint.TextColor3, hint.TextTransparency, hint.UIStroke.Transparency = d.how, d.color:Lerp(Color3.new(1, 1, 1), 0.45), 0, 0.25
		task.delay(6, function()
			if current ~= id then return end
			Kit.tween(hint, 0.6, { TextTransparency = 1 })
			Kit.tween(hint.UIStroke, 0.6, { Transparency = 1 })
		end)
	elseif not (d and d.how) then hint.TextTransparency, hint.UIStroke.Transparency = 1, 1 end
	current = id
end

-- the ground under the point aimed at
local function ground(act, range: number): Vector3
	local tip = act.trace(range, 1)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { Kit.player.Character, workspace.CurrentCamera, workspace:FindFirstChild("Fx"), Puppets.folder }
	local r = workspace:Raycast(tip + V(0, 1.5, 0), V(0, -120, 0), params)
	return r and r.Position or tip
end

-- Light streams into the barrel while a shot is drawn, and bursts once when it is full.
local gathered, full = 0, false
function A.gather(act, d, n: number)
	local at = act.muzzle()
	if n < 1 then full = false end
	-- a light tremble. It is set every frame, so it must not add up the way a blow's shake does
	Glow.hum(0.1 + n * 0.12)
	if os.clock() > gathered then
		gathered = os.clock() + 0.05
		for _ = 1, 2 do
			local from = at + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit * (1.4 + n)
			Glow.emit(from, 2, { color = Color3.new(1, 1, 1), to = d.color, size = { 0.16 + n * 0.14, 0 }, life = { 0.18, 0.22 }, speed = { 7, 8 }, drag = 0, spread = 4, dir = at - from })
		end
		Glow.flash(at, d.color, 0.4 + n * 1.5, 0.1, 1.5)
	end
	if n >= 1 and not full then
		full = true
		Glow.rays(at, d.color, 4, 0.35)
		Glow.wave(at, 0.2, 1.6, d.color, 0.3, workspace.CurrentCamera.CFrame.LookVector, 0.25)
		Kit.sound("bell", nil, 3)
	end
end

-- ATTACKS -----------------------------------------------------------------------
-- on(d, act, dt, held, pressed, aim): called every frame while the weapon is out. free is false while running, reloading or in a menu.
local on = {}
function on.charge(d, act, dt, held)
	if held and act.ready() then
		if act.ammo() < 1 then act.spend(1) return end
		hold = math.min(1, hold + dt / d.charge)
		A.gather(act, d, hold)
	elseif hold > 0 then
		local x = hold
		hold = 0
		if held then return end
		local tip, hits = act.trace(d.range, 1 + math.floor(x * 7))
		if act.spend(1) then act.send(tip, hits, x) end
	end
	A.pull = hold
	show(hold, hold >= 1 and col.text or d.color)
end
function on.rain(d, act, dt, held)
	if held and act.ready() then
		if act.ammo() < 1 then act.spend(1) return end
		hold = math.min(1, hold + dt / d.charge)
		local at, r = ground(act, d.range), 7 + 13 * hold
		circle = circle or Fx.part(Vector3.one, CFrame.new(), d.color, Enum.Material.Neon, Enum.PartType.Cylinder)
		circle.Transparency = 0.84 + math.sin(os.clock() * 9) * 0.06
		A.gather(act, d, hold)
		circle.Size, circle.CFrame = V(0.3, r * 2, r * 2), CFrame.new(at + V(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90))
	elseif hold > 0 then
		local x = hold
		hold = 0
		hideCircle()
		local at = ground(act, d.range)
		if not held and act.spend(1, true) then
			Kit.sound("swing", nil, 1.6)
			act.send(at, {}, x)
		end
	end
	A.drawn = hold -- how far the string is back (Client.Night)
	show(hold, d.color)
end
function on.glob(_, act, _, _, pressed)
	if pressed and act.spend(1) then act.send((act.trace(C.Weapons[current].range, 1)), {}) end
end
on.hive = on.glob
function on.blade(d, act, _, _, pressed)
	if not pressed or not act.spend(1) then return end
	local tip, hits = act.trace(d.range, 1)
	act.send(tip, hits)
end
function on.hook(d, act, _, _, pressed)
	local left = again - os.clock()
	show(left / 3, d.color)
	if not pressed then return end
	if left > 0 then
		again = 0
		act.send(workspace.CurrentCamera.CFrame.Position + workspace.CurrentCamera.CFrame.LookVector * 5, {}, -1)
		return
	end
	if not act.ready() then return end
	local tip, hits = act.trace(d.range, 5)
	if act.spend(1) then
		act.send(tip, hits)
		if #hits > 0 then again = os.clock() + 2.8 end
	end
end
function on.orb(d, act, _, _, pressed)
	if not pressed then return end
	if again > os.clock() then
		again = 0
		act.send(workspace.CurrentCamera.CFrame.Position + workspace.CurrentCamera.CFrame.LookVector * 5, {}, -1)
	elseif act.spend(1) then
		act.send((act.trace(d.range, 99)), {}) -- it flies through the crowd
		again = os.clock() + 5.8
	end
end
function on.lock(d, act, _, held)
	if held and act.ready() then
		if act.ammo() < 1 then act.spend(1) return end
		hold = 1
		if os.clock() > lockAt and #marks < math.min(6, act.ammo()) then
			local cam, best, aimed = workspace.CurrentCamera.CFrame, nil, 0.955
			for _, z in Puppets.live do
				if z.zombie and not z.died then
					local to = z.cf.Position + V(0, z.rig.size.Y * 0.5, 0) - cam.Position
					local dot = to.Unit:Dot(cam.LookVector)
					-- one zombie can be marked again once nobody new is in sight
					for _, m in marks do if m.z == z then dot -= 0.02 end end
					if to.Magnitude < d.range and dot > aimed then best, aimed = z, dot end
				end
			end
			if best then
				lockAt = os.clock() + 0.16
				local n = 0
				for _, m in marks do if m.z == best then n += 1 end end
				local g = make("BillboardGui", { Size = UDim2.fromOffset(46 + n * 16, 46 + n * 16), AlwaysOnTop = true, Adornee = best.rig.parts[1], Parent = Kit.gui.Parent })
				make("UIStroke", { Thickness = 3, Color = d.color, Parent = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), Rotation = 45, BackgroundTransparency = 1, Parent = g }) })
				table.insert(marks, { z = best, gui = g })
				Kit.sound("click", nil, 0.7 + #marks * 0.18)
			end
		end
	elseif hold > 0 then
		hold = 0
		local hits = {}
		for _, m in marks do if not m.z.died then table.insert(hits, { tonumber(m.z.root.Name), false }) end end
		clearMarks()
		if held then return end
		local tip = act.trace(d.range, 1)
		if act.spend(math.max(1, #hits)) then act.send(tip, hits) end
	end
	A.pull = #marks / 6
	show(#marks / 6, d.color)
end
function on.breath(d, act, _, held)
	if held and act.spend(1, true) then act.send((act.trace(d.range, 1)), {}) end
end
function on.beat(d, act, _, _, pressed)
	-- the ring closes on the circle once every beat
	local at = os.clock() / d.beat % 1
	local size = 44 + (1 - at) * 90
	ring.Size = UDim2.fromOffset(size, size)
	ringLine.Color, ringLine.Transparency = streak >= 4 and Color3.fromRGB(255, 80, 180) or d.color, 0.75 - at * 0.7
	if not pressed or not act.ready() then return end
	local off = math.min(at, 1 - at) * d.beat
	streak = off < 0.13 and math.min(4, streak + 1) or 0
	local tip = act.trace(d.range, 1)
	if act.spend(1) then act.send(tip, {}, streak / 4) end
	pips.Visible, pips.Text, pips.TextColor3 = true, streak == 0 and "Off beat" or streak == 4 and "ENCORE!" or "On beat x" .. streak, streak == 0 and col.dim or streak == 4 and Color3.fromRGB(255, 110, 200) or d.color
end
local function special(d, act, aim, go)
	local left = cool - os.clock()
	show(left > 0 and 1 - left / d.cool or 0, d.color)
	if aim and not wasAim and left <= 0 and act.ready() then
		cool = os.clock() + d.cool
		go()
	end
	wasAim = aim
end
function on.scythe(d, act, _, _, _, aim)
	special(d, act, aim, function()
		A.gone = os.clock() + 0.95
		Kit.sound("swing", nil, 0.5)
		local cam = workspace.CurrentCamera.CFrame
		act.send(cam.Position + cam.LookVector * 40, {}, 1)
	end)
end
function on.hammer(d, act, _, _, _, aim)
	special(d, act, aim, function()
		local char = Kit.player.Character
		local root, hum = char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
		if not root or not hum then return end
		local look = workspace.CurrentCamera.CFrame.LookVector * V(1, 0, 1)
		root.AssemblyLinearVelocity = (look.Magnitude > 0.05 and look.Unit or Vector3.zero) * 48 + V(0, 74, 0)
		hum.Jump = true
		Kit.sound("swing", nil, 0.5)
		local id = current
		task.spawn(function()
			task.wait(0.3)
			local began = os.clock()
			while hum.FloorMaterial == Enum.Material.Air and os.clock() - began < 2.5 do task.wait() end
			if current == id then act.send(workspace.CurrentCamera.CFrame.Position + V(0, -4, 0), {}, 1) end
		end)
	end)
end

function A.step(d, act, dt: number, held: boolean, pressed: boolean, aim: boolean, free: boolean)
	if not free and hold > 0 then hold = 0 clearMarks() hideCircle() show(0) A.pull, A.drawn = 0, 0 return end
	on[d.act](d, act, dt, held, pressed, aim)
end

return A
