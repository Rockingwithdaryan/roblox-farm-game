-- Draws the mini bosses' attacks: the warnings on the ground and what lands. Server.Titans says what happens (each function here is one of its messages).
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local G = require(script.Parent.Glow)
local rgb, V = Color3.fromRGB, Vector3.new
local WHITE, NEON = Color3.new(1, 1, 1), Enum.Material.Neon
local HOT, SAFE, SPORE, AIR, FIST, DRILL, FIRE = rgb(255, 66, 40), rgb(70, 255, 170), rgb(190, 110, 255), rgb(90, 220, 255), rgb(255, 92, 74), rgb(255, 176, 60), rgb(255, 120, 40)
local T = {}

local function floor(at: Vector3): Vector3
	local r = workspace:Raycast(at + V(0, 9, 0), V(0, -40, 0), Fx.ground())
	return r and r.Position or at
end
-- one glowing tile of a warning. It brightens as the blow comes closer
local function tile(at: Vector3, dir: Vector3, wide: number, long: number, color: Color3, time: number, wait: number, soft: number?)
	local p = Fx.part(V(wide, 0.5, long), CFrame.lookAlong(floor(at) + V(0, 0.15, 0), dir), color, NEON)
	p.Transparency = 0.86
	Kit.tween(p, time * 0.35, { Transparency = soft or 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, wait)
	task.delay(time, function() Kit.tween(p, 0.15, { Transparency = 1 }).Completed:Once(function() p:Destroy() end) end)
end
local function fan(from, dir, long, half, time, color, soft)
	local step = 4
	for r = step * 1.5, long, step do
		local n = math.max(1, math.ceil(half / 16))
		local each = half * 2 / n
		for i = 1, n do
			local way = CFrame.Angles(0, math.rad(-half + each * (i - 0.5)), 0) * dir
			tile(from + way * (r - step / 2), way, 2 * (r - step / 2) * math.tan(math.rad(each / 2)) * 1.02, step * 0.96, color, time, r / long * time * 0.5, soft)
		end
	end
end

function T.Lane(from, dir, long, wide, time)
	for d = 3, long, 6 do tile(from + dir * d, dir, wide, 5.7, HOT, time, d / long * time * 0.6) end
	Kit.sound("click", from, 0.5)
end
function T.Fan(from, dir, long, half, time) fan(from, dir, long, half, time, HOT) end
-- the two quiet wedges are safe, everything else is about to be hit
function T.Quiet(from, way, half, long, time)
	fan(from, way, long, half, time, SAFE, 0.3)
	fan(from, -way, long, half, time, SAFE, 0.3)
	for _, d in { way, -way } do
		local a = Instance.new("Attachment")
		a.WorldPosition, a.Parent = floor(from + d * 20) + V(0, 7, 0), workspace.Terrain
		local b = Kit.make("BillboardGui", { Size = UDim2.fromScale(9, 3), Parent = a })
		Kit.make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "SAFE", TextScaled = true, Font = Kit.head, TextColor3 = SAFE, Outline = 3, Parent = b })
		task.delay(time, function() a:Destroy() end)
	end
	G.card(from + V(0, 14, 0), "bh_ring", AIR, 16, 2, 1, 220)
	Kit.sound("groan", from, 1.6)
end

function T.Crack(from, dir, long)
	task.spawn(function()
		for d = 2, long, 5 do
			local at = floor(from + dir * d)
			local rock = Fx.part(V(3 + math.random() * 3, 4 + math.random() * 3, 3), CFrame.lookAlong(at - V(0, 3, 0), dir) * CFrame.Angles(math.random() - 0.5, math.random() * 6, math.random() - 0.5), rgb(84, 74, 66), Enum.Material.Slate)
			Kit.tween(rock, 0.12, { Position = at + V(0, 0.8, 0) })
			task.delay(0.7, function() Kit.tween(rock, 0.5, { Position = at - V(0, 5, 0) }).Completed:Once(function() rock:Destroy() end) end)
			G.emit(at + V(0, 2, 0), 1, { tex = "drill", color = WHITE, size = { 6, 10 }, life = { 0.4, 0.55 }, speed = { 0, 1 }, still = true })
			G.sparks(at + V(0, 1, 0), DRILL, 5, 34, 0.6)
			G.smoke(at, rgb(120, 104, 88), 2, 6, 10)
			G.shake(0.4, at, 60)
			if d % 15 < 5 then Kit.sound("boom", at, 0.8) end
			task.wait(0.02)
		end
	end)
end

function T.Pods(from, height, spots)
	Kit.sound("swing", from, 0.6)
	for _, s in spots do
		local mark = Fx.part(V(0.5, 20, 20), CFrame.new(s + V(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), SPORE, NEON, Enum.PartType.Cylinder)
		mark.Transparency = 0.9
		Kit.tween(mark, 1.6, { Transparency = 0.7 })
		task.delay(4.7, function() mark:Destroy() end)
	end
	task.delay(1.04, function()
		local top = from + V(0, height * 0.9, 0)
		G.emit(top, 1, { tex = "spore", color = WHITE, size = { 8, 14 }, life = { 0.5, 0.6 }, speed = { 0, 0.5 }, still = true })
		for _, s in spots do Fx.fly(top, s + V(0, 2, 0), 0.8, 16, 3.4, SPORE, function() G.smoke(s, SPORE, 3, 6, 8) Kit.sound("thud", s, 1.2) end) end
	end)
end
function T.Pop(at)
	Fx.burst(at + V(0, 3, 0), rgb(190, 255, 120), 9, 26, 0.7)
	G.hit(at + V(0, 3, 0), SPORE, 1)
	Kit.sound("pop", at, 0.8)
end
function T.Spores(at, r, time)
	G.emit(at + V(0, 4, 0), 1, { tex = "spore", color = WHITE, size = { r, r * 2 }, life = { 0.7, 0.8 }, speed = { 0, 0.5 }, still = true })
	G.shock(at + V(0, 0.8, 0), 1, r * 1.2, SPORE, 0.5)
	G.shake(0.3, at, 50)
	Kit.sound("boom", at, 1.4)
	for i = 0, math.floor(time / 0.4) do task.delay(i * 0.4, G.smoke, at + V(0, 1.5, 0), SPORE:Lerp(rgb(110, 150, 70), i % 2 * 0.6), 4, r * 0.9, r) end
end

function T.Ring(from, long, time)
	G.shock(from, 1, long, AIR, time * 1.15, nil, 2.5)
	G.shock(from + V(0, 3, 0), 1, long, AIR, time * 1.15, nil, 2)
	G.emit(from + V(0, 9, 0), 1, { tex = "air", color = WHITE, size = { 14, 24 }, life = { 0.7, 0.8 }, speed = { 0, 0.5 }, still = true })
	G.streaks(from + V(0, 6, 0), AIR, 18, 60, 1)
	G.shake(0.45, from, 90)
	Kit.sound("boom", from, 1.7)
end
function T.Jam(at, time)
	for i = 0, time * 3 do task.delay(i / 3, G.emit, at + V(0, 3, 0), 2, { tex = "arc", color = AIR, size = { 2, 4 }, life = { 0.15, 0.3 }, speed = { 0, 3 } }) end
end

function T.Punch(at, dir)
	G.emit(at, 1, { tex = "fist", color = WHITE, size = { 8, 15 }, life = { 0.4, 0.5 }, speed = { 0, 1 }, still = true })
	G.shock(at, 1, 9, FIST, 0.35, dir)
	G.streaks(at, FIST, 14, 60, 0.9, dir, 30)
	G.smoke(floor(at), rgb(130, 112, 96), 4, 6, 14)
	G.shake(0.5, at, 55)
	Kit.sound("thud", at, 0.6) Kit.sound("boom", at, 1.5)
end

function T.Flames(from, dir)
	for i = 0, 5 do
		task.delay(i * 0.1, function()
			G.emit(from + dir * 5, 16, { tex = "flame", color = FIRE, to = rgb(255, 210, 60), dir = (dir - V(0, 0.22, 0)).Unit, speed = { 44, 62 }, spread = 24, size = { 3, 9 }, life = { 0.4, 0.6 }, drag = 0 })
			G.emit(floor(from + dir * (8 + i * 4)) + V(0, 4, 0), 1, { tex = "kiln", color = WHITE, size = { 9, 15 }, life = { 0.4, 0.55 }, speed = { 0, 2 }, still = true })
		end)
	end
	G.light(from + dir * 12, FIRE, 50, 6, 0.9)
	G.shake(0.4, from, 70)
	Kit.sound("boom", from, 0.7)
end
function T.Burn(at, r, time)
	local mark = Fx.part(V(0.5, r * 2, r * 2), CFrame.new(at + V(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), FIRE, NEON, Enum.PartType.Cylinder)
	mark.Transparency = 0.6
	for i = 0, time * 5 do
		task.delay(i / 5, function()
			local a, d = math.random() * 6.28, math.sqrt(math.random()) * r * 0.85
			G.emit(at + V(math.cos(a) * d, 0.8, math.sin(a) * d), 3, { tex = "flame", color = FIRE, to = rgb(255, 210, 60), speed = { 3, 8 }, spread = 20, size = { 2.4, 0.6 }, life = { 0.4, 0.8 } })
		end)
	end
	task.delay(time, function() Kit.tween(mark, 0.3, { Transparency = 1 }).Completed:Once(function() mark:Destroy() end) end)
end

-- knocked off balance: stars, and a word that says so
function T.Stagger(at, height)
	local top = at + V(0, height * 0.8, 0)
	G.emit(top, 14, { tex = "spark", color = rgb(255, 226, 90), size = { 1.6, 0 }, life = { 0.5, 1 }, speed = { 10, 26 }, fall = 20 })
	G.shock(at + V(0, 0.8, 0), 2, 16, rgb(255, 226, 90), 0.5)
	local a = Instance.new("Attachment")
	a.WorldPosition, a.Parent = top, workspace.Terrain
	local b = Kit.make("BillboardGui", { Size = UDim2.fromScale(15, 4), StudsOffset = V(0, 2, 3), Parent = a })
	Kit.make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "STAGGERED!", TextScaled = true, Font = Kit.head, TextColor3 = rgb(255, 226, 90), Outline = 3, Parent = b })
	Kit.tween(b, 1.2, { StudsOffset = V(0, 7, 3) })
	task.delay(1.3, function() a:Destroy() end)
	Kit.sound("thud", at, 0.5) Kit.sound("groan", at, 0.7)
end

-- THE SECOND SET OF ATTACKS --------------------------------------------------------------
local EARTH = rgb(116, 100, 84)
local function plate(at: Vector3, r: number, color: Color3, clear: number)
	local p = Fx.part(V(0.4, r * 2, r * 2), CFrame.new(floor(at) + V(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, NEON, Enum.PartType.Cylinder)
	p.Transparency = clear
	return p
end
-- a round warning: the bright part grows, and the blow lands when it reaches the edge
function T.Disc(at, r, time, color)
	color = color and HOT:Lerp(color, 0.25) or HOT
	local edge, fill = plate(at, r, color, 0.78), plate(at + V(0, 0.08, 0), r, color, 0.45)
	fill.Size = V(0.4, 0.5, 0.5)
	Kit.tween(fill, time, { Size = V(0.4, r * 2, r * 2), Transparency = 0.3 }, Enum.EasingStyle.Linear)
	task.delay(time + 0.06, function() edge:Destroy() fill:Destroy() end)
end
-- rocks thrown up out of the ground in a ring
local function rubble(at, r, n, tall)
	for i = 1, G.lowParticles and math.ceil(n / 2) or n do
		local a = i / n * 6.28 + math.random() * 0.4
		local s = floor(at + V(math.cos(a) * r, 0, math.sin(a) * r))
		local rock = Fx.part(V(1.4 + math.random() * 2, tall * (0.7 + math.random() * 0.6), 1.4 + math.random() * 2), CFrame.new(s - V(0, tall, 0)) * CFrame.Angles(math.random() - 0.5, a, math.random() - 0.5), EARTH:Lerp(rgb(70, 62, 56), math.random()), Enum.Material.Slate)
		Kit.tween(rock, 0.1, { Position = s + V(0, tall * 0.15, 0) })
		task.delay(0.55 + math.random() * 0.3, function() Kit.tween(rock, 0.45, { Position = s - V(0, tall, 0) }).Completed:Once(function() rock:Destroy() end) end)
	end
end
function T.Hop(at)
	G.smoke(at + V(0, 1, 0), EARTH, 8, 7, 18)
	G.shock(at + V(0, 0.6, 0), 2, 13, EARTH, 0.4)
	G.shake(0.3, at, 60)
	Kit.sound("swing", at, 0.5)
end
function T.Land(at, r, color)
	at = floor(at)
	G.flash(at + V(0, 3, 0), color, r * 1.3, 0.25)
	G.shock(at + V(0, 0.8, 0), 2, r * 1.5, color, 0.5, nil, 2)
	G.shock(at + V(0, 1.6, 0), 1, r, WHITE, 0.3)
	G.sparks(at + V(0, 1, 0), color, 18, 55, 0.9)
	G.smoke(at + V(0, 1, 0), EARTH, 9, 9, 24)
	G.light(at + V(0, 5, 0), color, r * 3, 5, 0.5)
	rubble(at, r * 0.75, 9, 3.4)
	G.shake(0.65, at, 85)
	Kit.sound("boom", at, 0.75) Kit.sound("thud", at, 0.5)
end
-- thorned roots, bent inwards
function T.Roots(at, r, color)
	at = floor(at)
	local bark, tip = rgb(58, 40, 52), color
	for i = 1, G.lowParticles and 4 or 7 do
		local a, d = i / 7 * 6.28 + math.random(), i == 1 and 0 or r * (0.35 + math.random() * 0.4)
		local tall = 7 + math.random() * 6
		local s = CFrame.new(at + V(math.cos(a) * d, 0, math.sin(a) * d)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, 0.25 + math.random() * 0.3)
		local root = Fx.part(V(1.5, tall, 1.5), s * CFrame.new(0, -tall, 0), bark, Enum.Material.Wood)
		local thorn = Fx.part(V(0.8, 2.6, 0.8), s * CFrame.new(0, -tall, 0), tip, NEON)
		Kit.tween(root, 0.12, { CFrame = s * CFrame.new(0, tall * 0.42, 0) }, Enum.EasingStyle.Back)
		Kit.tween(thorn, 0.12, { CFrame = s * CFrame.new(0, tall * 0.92, 0) }, Enum.EasingStyle.Back)
		task.delay(0.8 + math.random() * 0.3, function()
			Kit.tween(thorn, 0.4, { CFrame = s * CFrame.new(0, -3, 0) })
			Kit.tween(root, 0.4, { CFrame = s * CFrame.new(0, -tall, 0) }).Completed:Once(function() root:Destroy() thorn:Destroy() end)
		end)
	end
	G.emit(at + V(0, 3, 0), 9, { tex = "petal", color = color, size = { 1.6, 0.4 }, life = { 0.5, 1.1 }, speed = { 10, 26 }, fall = 22 })
	G.smoke(at, EARTH, 4, 6, 14)
	G.shock(at + V(0, 0.6, 0), 1, r * 1.3, color, 0.35)
	G.shake(0.32, at, 55)
	Kit.sound("dig", at, 0.7) Kit.sound("boom", at, 1.6)
end
function T.Star(from, first, n, long, wide, time, color)
	for i = 0, n - 1 do
		local way = CFrame.Angles(0, math.rad(i * 360 / n), 0) * first
		for d = 5, long, 8 do tile(from + way * d, way, wide, 7.6, HOT, time, d / long * time * 0.5) end
	end
	G.card(from + V(0, 9, 0), "bh_ring", color, 4, 18, time, 240)
	Kit.sound("groan", from, 1.3)
end
-- spikes of light run down each lane
function T.Spikes(from, first, n, long, color)
	for i = 0, n - 1 do
		local way = CFrame.Angles(0, math.rad(i * 360 / n), 0) * first
		task.spawn(function()
			for d = 5, long, G.lowParticles and 8 or 5 do
				local s = floor(from + way * d)
				local spike = Fx.part(V(1.5, 9, 1.5), CFrame.lookAlong(s - V(0, 6, 0), way) * CFrame.Angles(math.rad(-22), 0, 0), color, NEON)
				spike.Transparency = 0.15
				Kit.tween(spike, 0.1, { Position = s + V(0, 2.4, 0) }, Enum.EasingStyle.Back)
				task.delay(0.3, function() Kit.tween(spike, 0.3, { Transparency = 1, Size = V(0.2, 11, 0.2) }).Completed:Once(function() spike:Destroy() end) end)
				if d % 10 == 5 then G.sparks(s + V(0, 1, 0), color, 4, 30, 0.7) end
				task.wait(0.02)
			end
		end)
	end
	G.flash(from + V(0, 6, 0), color, 22, 0.3)
	G.shock(from + V(0, 1, 0), 2, long, color, 0.45, nil, 1.6)
	G.light(from + V(0, 6, 0), color, 60, 6, 0.6)
	G.shake(0.55, from, 80)
	Kit.sound("boom", from, 1.1)
end
function T.Dust(at, dir)
	local s = floor(at)
	G.smoke(s + V(0, 1, 0), EARTH, 4, 8, 14)
	G.sparks(s + V(0, 1, 0) - dir * 3, DRILL, 5, 32, 0.6, -dir + V(0, 0.5, 0), 40)
	G.shake(0.22, s, 60)
	Kit.sound("thud", s, 0.8)
end
-- a ring on the ground between r0 and r1. soft: the one after the next
function T.Donut(from, r0, r1, time, soft)
	local mid = (r0 + r1) / 2
	local n = math.max(6, math.ceil(mid * 6.28 / 9))
	for i = 1, n do
		local way = CFrame.Angles(0, i / n * 6.28, 0) * Vector3.zAxis
		tile(from + way * mid, way, mid * 6.28 / n * 0.96, (r1 - r0) * 0.94, soft and DRILL or HOT, soft and 0.75 or time, 0, soft and 0.8 or 0.3)
	end
end
function T.Heave(from, r0, r1, color)
	for r = r0 + 4, r1, 6 do rubble(from, r, math.ceil(r * 0.9) + 3, 4 + (r1 - r) * 0.2) end
	G.shock(floor(from) + V(0, 1, 0), math.max(1, r0), r1 * 1.1, color, 0.4, nil, 1.8)
	G.smoke(from + V(0, 1, 0), EARTH, 6, 9, r1)
	G.shake(0.6, from, 85)
	Kit.sound("boom", from, 0.6) Kit.sound("thud", from, 0.45)
end
-- a crooked line of lightning from the sky
local function bolt(at, color, loud)
	local s = floor(at)
	local p, tall = s + V(math.random(-9, 9), 62, math.random(-9, 9)), 62
	for i = 1, 6 do
		local f = i / 6
		local to = i == 6 and s or s + V(math.random(-5, 5) * (1 - f) * 2, tall * (1 - f), math.random(-5, 5) * (1 - f) * 2)
		G.ray(p, to, color:Lerp(WHITE, 0.45), 1.5, 0.24)
		if i == 3 then G.ray(to, to + V(math.random(-12, 12), -13, math.random(-12, 12)), color, 0.6, 0.18) end
		p = to
	end
	G.flash(s + V(0, 2, 0), color, 9, 0.2)
	G.emit(s + V(0, 1.5, 0), 5, { tex = "arc", color = color, size = { 2, 5 }, life = { 0.15, 0.35 }, speed = { 2, 12 } })
	G.shock(s + V(0, 0.6, 0), 1, 8, color, 0.3)
	G.sparks(s + V(0, 1, 0), color, 7, 40, 0.7)
	if loud then G.light(s + V(0, 5, 0), color, 34, 6, 0.25) G.shake(0.3, s, 55) Kit.sound("boom", s, 1.8) end
end
function T.Bolt(at, r, color) bolt(at, color, true) end
function T.Rain(spots, r, time, color)
	for _, s in spots do T.Disc(s, r, time, color) end
	task.delay(time, function()
		for i, s in spots do bolt(s, color, i % 4 == 1) if i % 5 == 0 then task.wait() end end
	end)
end
-- a burning rock on a high arc. It lands on time whatever the distance
function T.Meteor(from, to, time, color)
	local rock = Fx.part(V(4, 4, 4), CFrame.new(from), rgb(52, 40, 36), Enum.Material.Basalt, Enum.PartType.Ball)
	local core = Fx.part(V(4.6, 4.6, 4.6), CFrame.new(from), color, NEON, Enum.PartType.Ball)
	core.Transparency = 0.45
	Kit.sound("swing", from, 0.7)
	local start, nextPuff = os.clock(), 0
	local run
	run = game:GetService("RunService").PreRender:Connect(function()
		local f = (os.clock() - start) / time
		if f >= 1 then run:Disconnect() rock:Destroy() core:Destroy() return end
		local p = from:Lerp(to, f) + V(0, 4 * f * (1 - f) * 34, 0)
		rock.CFrame = CFrame.new(p) * CFrame.Angles(f * 9, f * 6, 0)
		core.CFrame = CFrame.new(p)
		if os.clock() > nextPuff then
			nextPuff = os.clock() + 0.04
			G.emit(p, 2, { tex = "flame", color = color, to = rgb(255, 210, 60), size = { 4, 0.6 }, life = { 0.25, 0.5 }, speed = { 1, 5 } })
		end
	end)
end
-- light streams into the body before it blows
function T.Gather(at, time, color)
	for i = 0, math.floor(time / 0.13) do
		task.delay(i * 0.13, function()
			local a, h = math.random() * 6.28, math.random() * 1.4 - 0.4
			local from = at + V(math.cos(a), h, math.sin(a)) * (18 + math.random() * 8)
			G.ray(from, at, color, 0.9, 0.22)
			G.card(at, "fx_glow", color, 14 + i, 3, 0.2, 0, 1.6)
		end)
	end
	G.rays(at, color, 34, time, 120, true)
	Kit.sound("groan", at, 0.5)
end
function T.Erupt(at, r, color)
	at = floor(at)
	G.blast(at + V(0, 5, 0), r * 0.75, color, 1)
	G.pillar(at, color, 12, 60, 0.7)
	for i = 0, 11 do
		local way = CFrame.Angles(0, i / 12 * 6.28, 0) * Vector3.zAxis
		G.emit(at + way * 4 + V(0, 3, 0), 6, { tex = "flame", color = FIRE, to = rgb(255, 210, 60), dir = (way + V(0, 0.25, 0)).Unit, speed = { 36, 58 }, spread = 14, size = { 3, 8 }, life = { 0.35, 0.55 }, drag = 1 })
	end
	rubble(at, r * 0.55, 12, 5)
	G.shake(0.85, at, 100)
	Kit.sound("boom", at, 0.5) Kit.sound("boom", at, 0.9)
end
-- balls of light, flying as Server.Titans works them out: n of them, gap degrees apart
local flying = {}
local function fly()
	local now = os.clock()
	for i = #flying, 1, -1 do
		local q = flying[i]
		local d = (now - q.at) * q.speed
		if d >= q.long then
			if q.wall then G.sparks(q.from + q.dir * q.long, q.color, 5, 26, 0.5) end
			q.core:Destroy() q.glow:Destroy()
			table.remove(flying, i)
			continue
		end
		local p = q.from + q.dir * d
		local s = 1 + math.sin(now * 22 + i) * 0.12
		q.core.CFrame, q.glow.CFrame = CFrame.new(p), CFrame.new(p)
		q.glow.Size = Vector3.one * 4.4 * s
		if now > q.puff then
			q.puff = now + (G.lowParticles and 0.16 or 0.07)
			G.emit(p, 1, { tex = "spark", color = q.color, size = { 1.6, 0 }, life = { 0.25, 0.4 }, speed = { 0, 3 } })
		end
	end
end
game:GetService("RunService").PreRender:Connect(fly)
function T.Orbs(from, first, n, gap, speed, long, color)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map }
	local at = from + V(0, 3.5, 0)
	for i = 0, n - 1 do
		local dir = CFrame.Angles(0, math.rad(gap * i), 0) * first
		local wall = workspace:Raycast(at, dir * long, params)
		local core = Fx.part(Vector3.one * 2.4, CFrame.new(at), color:Lerp(WHITE, 0.75), NEON, Enum.PartType.Ball)
		local glow = Fx.part(Vector3.one * 4.4, CFrame.new(at), color, NEON, Enum.PartType.Ball)
		glow.Transparency = 0.55
		table.insert(flying, { from = at, dir = dir, speed = speed, long = wall and wall.Distance or long, wall = wall ~= nil, color = color, core = core, glow = glow, at = os.clock(), puff = 0 })
	end
	G.flash(at + V(0, 2, 0), color, 8, 0.15)
	Kit.sound("shot", from, 0.5)
end
function T.OrbHit(at, color)
	G.hit(at, color, 1)
	G.shock(at, 1, 8, color, 0.3)
	Kit.sound("pop", at, 0.7)
end
-- half beaten and furious
function T.Rage(at, height, name, color)
	local mid = at + V(0, height * 0.55, 0)
	task.delay(0.5, function()
		G.flash(mid, HOT, 24, 0.35)
		G.rays(mid, color, 44, 0.9, 90)
		for i = 0, 2 do task.delay(i * 0.16, G.shock, at + V(0, 1 + i * 3, 0), 3, 34, i == 1 and color or HOT, 0.6, nil, 2) end
		G.emit(mid, 26, { tex = "spark", color = HOT, size = { 1.8, 0 }, life = { 0.5, 1.1 }, speed = { 20, 46 }, fall = 14 })
		G.shake(0.7, at, 110)
		Kit.sound("groan", at, 0.45) Kit.sound("boom", at, 0.7)
	end)
	local a = Instance.new("Attachment")
	a.WorldPosition, a.Parent = at + V(0, height, 0), workspace.Terrain
	local b = Kit.make("BillboardGui", { Size = UDim2.fromScale(17, 4), StudsOffset = V(0, 3, 3), Parent = a })
	Kit.make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "ENRAGED!", TextScaled = true, Font = Kit.head, TextColor3 = HOT, Outline = 3, Parent = b })
	Kit.tween(b, 1.6, { StudsOffset = V(0, 8, 3) })
	task.delay(1.7, function() a:Destroy() end)
end

function Fx.on.Titan(what, ...) T[what](...) end
return T
