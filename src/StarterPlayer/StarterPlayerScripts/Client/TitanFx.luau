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

function Fx.on.Titan(what, ...) T[what](...) end
return T
