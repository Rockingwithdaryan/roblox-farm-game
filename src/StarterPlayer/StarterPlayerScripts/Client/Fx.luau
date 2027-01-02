-- Sky, barrier, weather, projectiles, explosions and turret motion.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local G = require(script.Parent.Glow)
local rgb = Color3.fromRGB

local Fx = {}
local Puppets = require(script.Parent.Puppets)
local Impact = require(script.Parent.Impact)
local Weather = require(script.Parent.Weather)
local bin = Instance.new("Folder")
bin.Name = "Fx"
bin.Parent = workspace
Fx.bin = bin
local groundOnly = RaycastParams.new()
groundOnly.FilterDescendantsInstances = { bin }
-- what a ray that looks for the floor should skip
function Fx.ground(): RaycastParams
	groundOnly.FilterDescendantsInstances = { bin, workspace:FindFirstChild("Puppets"), workspace:FindFirstChild("Glow"), Kit.player.Character, workspace.CurrentCamera }
	return groundOnly
end

function Fx.part(size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat or Enum.Material.Neon
	if shape then p.Shape = shape end
	p.Parent = bin
	return p
end
local BALL = Enum.PartType.Ball

local pieces = 0 -- flying right now
function Fx.burst(pos: Vector3, color: Color3, n: number, speed: number, size: number?)
	n = math.min(math.ceil(n * G.detail * (G.lowParticles and 0.4 or 1)), 110 - pieces)
	for _ = 1, n do
		local s = (size or 0.5) * (0.6 + math.random() * 0.8)
		local p = Fx.part(Vector3.one * s, CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), color, Enum.Material.SmoothPlastic)
		pieces += 1
		local v = Vector3.new(math.random() - 0.5, 0.4 + math.random() * 0.7, math.random() - 0.5).Unit * speed * (0.5 + math.random())
		task.spawn(function()
			local t, at = 0, pos
			while t < 0.7 do
				local dt = task.wait()
				t += dt
				v += Vector3.new(0, -50 * dt, 0)
				at += v * dt
				p.CFrame = CFrame.new(at) * p.CFrame.Rotation * CFrame.Angles(dt * 8, dt * 5, 0)
				p.Transparency = math.max(0, t / 0.7 * 2 - 1)
			end
			pieces -= 1
			p:Destroy()
		end)
	end
end

function Fx.beam(a: Vector3, b: Vector3, color: Color3, width: number, life: number)
	local d = (b - a).Magnitude
	if d < 0.2 then return end
	local p = Fx.part(Vector3.new(width, width, d), CFrame.lookAt((a + b) / 2, b), color)
	Kit.tween(p, life, { Transparency = 1, Size = Vector3.new(width * 0.2, width * 0.2, d) }).Completed:Once(function() p:Destroy() end)
end

function Fx.ring(pos: Vector3, radius: number, color: Color3, life: number)
	local p = Fx.part(Vector3.new(0.5, 2, 2), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, Enum.PartType.Cylinder)
	p.Transparency = 0.35
	Kit.tween(p, life, { Size = Vector3.new(0.2, radius * 2, radius * 2), Transparency = 1 }).Completed:Once(function() p:Destroy() end)
end

function Fx.boom(pos: Vector3, radius: number, color: Color3)
	local p = Fx.part(Vector3.one * 2, CFrame.new(pos), color, Enum.Material.Neon, BALL)
	Kit.tween(p, 0.35, { Size = Vector3.one * radius * 1.5, Transparency = 1 }).Completed:Once(function() p:Destroy() end)
	Fx.burst(pos, color, 7, 32, 1)
	G.blast(pos, radius, color, math.clamp(radius / 14, 0.4, 1.2))
	Puppets.blast(pos, radius, 22)
	Kit.sound("boom", pos, 1.2)
end

-- the real crop, for turrets that throw one. The rest are drawn as colored balls
local THROWN, thrown = { carrot = true, lettuce = true, cabbage = true, pumpkin = true }, 0
local function cropShot(id: string?, size: number)
	if not id or not THROWN[id] or thrown >= 24 or G.lowParticles then return nil end
	local m = RS.Assets["C_" .. id:upper()]:Clone()
	local _, big = m:GetBoundingBox()
	m:ScaleTo(m:GetScale() * size / math.max(big.X, big.Y, big.Z))
	m.WorldPivot = m:GetBoundingBox()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false end end
	m.Parent = bin
	thrown += 1
	return m
end
local function fly(from: Vector3, to: Vector3, time: number, arc: number, size: number, color: Color3, done, crop: string?)
	local p = Fx.part(Vector3.one * size, CFrame.new(from), color, Enum.Material.SmoothPlastic, BALL)
	local m = cropShot(crop, math.max(1.7, size * 1.5))
	if m then p.Transparency = 1 end
	task.spawn(function()
		local t = 0
		while t < time do
			t += task.wait()
			local u = math.min(1, t / time)
			p.Position = from:Lerp(to, u) + Vector3.new(0, math.sin(u * math.pi) * arc, 0)
			-- a straight shot flies point first, a thrown one tumbles
			if m then m:PivotTo(arc == 0 and CFrame.lookAt(p.Position, to + Vector3.new(0, 0.01, 0)) * CFrame.Angles(math.rad(90), 0, 0) or CFrame.new(p.Position) * CFrame.Angles(t * 7, t * 4, 0)) end
		end
		if m then m:Destroy() thrown -= 1 end
		p:Destroy()
		if done then done() end
	end)
	return p
end

Fx.fly = fly
-- One of the moving pictures, worn by a part for as long as it lives
function Fx.film(part: BasePart, tex: string, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.FlipbookLayout, e.FlipbookMode, e.FlipbookFramerate = G.tex[tex], Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.Loop, NumberRange.new(16)
	e.Lifetime, e.Speed, e.Rate, e.LockedToPart, e.Size = NumberRange.new(2), NumberRange.new(0), 0.5, true, NumberSequence.new(size)
	e.LightEmission, e.LightInfluence, e.Brightness = 0.65, 0, 1.2
	e.Parent = part
	e:Emit(1)
	return e
end

-- TURRETS: heads turn, recoil and settle ------------------------------------------
local heads = {}
local bloomTracks = require(RS.Shared.WildTracks)
local function headOf(model)
	local h = heads[model]
	if h then return h end
	local head = model:FindFirstChild("head")
	if not head then return nil end
	local parts, offsets = {}, {}
	for _, d in head:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			table.insert(offsets, model:GetPivot():ToObjectSpace(d.CFrame))
		end
	end
	local look = model:GetPivot().LookVector
	h = { base = model:GetPivot(), parts = parts, offsets = offsets, yaw = math.atan2(-look.X, -look.Z), kick = 0 }
	h.goal = h.yaw
	-- armor and guns bolted on by an upgrade turn with the rest
	head.DescendantAdded:Connect(function(d)
		if not d:IsA("BasePart") then return end
		table.insert(h.parts, d)
		table.insert(h.offsets, h.base:ToObjectSpace(d.CFrame))
		h.rest = nil
	end)
	h.wild = C.Wild[model.Name]
	h.spin = 0
	if h.wild then
		local prefix="B_"..h.wild.wild
		h.idle,h.attack=bloomTracks[prefix.."_Idle"],bloomTracks[prefix.."_Attack"]
		h.basePiece,h.pivots={},{}
		for _,d in model.base:GetDescendants() do
			if d:IsA("MeshPart") and d.Parent.Name~="Rootstock" then
				table.insert(parts,d)
				table.insert(offsets,h.base:ToObjectSpace(d.CFrame))
				h.basePiece[#parts]=true
			end
		end
		local height=RS.Assets[prefix]:GetExtentsSize().Y/2
		for i,p in parts do
			local key=p.Parent.Name
			local center=offsets[i].Position
			if key=="Upper" or key=="Lower" then center=Vector3.new(0,3.03-height,0.263)
			elseif key=="Jaw" then center=Vector3.new(0,2.616-height,0)
			elseif key=="Wisps" then center=Vector3.zero end
			h.pivots[i]=CFrame.new(center)
		end
	end
	heads[model] = h
	return h
end

local shots = {}
local WHITE = Color3.new(1, 1, 1)
-- the end of a turret's barrel. Unlike G.shot it doesn't shake the player's own view
local function blaze(pos: Vector3, dir: Vector3, color: Color3, power: number)
	G.flash(pos, color, 1.4 + power * 2, 0.08 + power * 0.05, 2)
	G.emit(pos, 1, { tex = "muzzle", color = color:Lerp(WHITE, 0.5), size = { 1.6 + power * 2, 2.2 + power * 2.6 }, life = { 0.05, 0.07 }, speed = { 0, 0.1 } })
	G.light(pos, color, 12 + power * 8, 2 + power * 2.5, 0.12)
	G.streaks(pos, color, 3 + power * 6, 30 + 25 * power, 0.2 + power * 0.2, dir, 16)
end
function shots.dart(from, to, color) fly(from, to, (to - from).Magnitude / 160, 0, 0.7, color, function() Fx.burst(to, color, 3, 14, 0.35) G.hit(to, color, 0.12) end) Kit.sound("pop", from) end
-- the crop itself flies: point first, straight through everyone in the line
function shots.pierce(from, to, color, def)
	local dir = ((to - from) * Vector3.new(1, 0.25, 1)).Unit
	local far = from + dir * (def.range - 2)
	local p = fly(from, far, (far - from).Magnitude / 170, 0, 1, color, nil, "carrot")
	G.wear(p, rgb(255, 170, 80), 40, 0.7)
	blaze(from, dir, rgb(255, 170, 80), 0.35)
	Fx.beam(from, far, rgb(255, 190, 120), 0.16, 0.3)
	Kit.sound("rifle", from, 1.5)
end
-- a cone of wind and leaves
function shots.gust(from, to, color, def)
	local dir = ((to - from) * Vector3.new(1, 0, 1)).Unit
	G.emit(from, 12, { tex = "smoke", color = rgb(196, 226, 176), dir = dir, spread = 28, size = { 2, 7 }, speed = { 40, 62 }, life = { 0.35, 0.65 }, drag = 1.5 })
	G.emit(from, 14, { tex = "petal", color = rgb(120, 210, 90), to = rgb(70, 150, 60), dir = dir, spread = 30, size = { 1.1, 0.5 }, speed = { 36, 70 }, life = { 0.4, 0.8 }, drag = 1, solid = true })
	for i = 1, 3 do task.delay(i * 0.05, G.shock, from + dir * (4 + i * 6), 2, 5 + i * 2.6, rgb(200, 240, 190), 0.3, dir) end
	Kit.sound("swing", from, 0.6)
end
-- one huge cabbage, lobbed like from a catapult
function shots.cannon(from, to, color)
	local time, high = C.lob(((to - from) * Vector3.new(1, 0, 1)).Magnitude)
	local dir = ((to - from).Unit + Vector3.yAxis * 0.9).Unit
	blaze(from, dir, rgb(255, 200, 110), 1)
	G.emit(from, 7, { tex = "smoke", color = rgb(96, 92, 88), solid = true, dir = dir, spread = 40, size = { 1.5, 5 }, speed = { 8, 20 }, life = { 0.4, 0.8 } })
	Kit.sound("boom", from, 1.5)
	fly(from, to, time, high, 2.4, color, function()
		Fx.burst(to, rgb(150, 220, 110), 10, 34, 0.9)
		Fx.burst(to, rgb(225, 245, 200), 5, 26, 0.6)
		G.hit(to, WHITE, 0.9)
		G.shock(to, 1, 9, rgb(190, 240, 140), 0.35)
		G.shake(0.12, to, 60)
		Kit.sound("thud", to, 0.6)
	end, "cabbage")
end
function shots.acid(from, to, color)
	local p = fly(from, to, 0.65, 13, 1.9, rgb(226, 64, 40), function() Fx.burst(to, rgb(190, 230, 60), 9, 24, 0.7) Kit.sound("water", to, 0.8) end)
	G.wear(p, rgb(190, 235, 60), 24, 0.8)
	Kit.sound("swing", from, 1.2)
end
function shots.stream(from, to, color)
	fly(from, to, (to - from).Magnitude / 200, 0, 0.6, rgb(255, 214, 70), function() Fx.burst(to, rgb(255, 240, 180), 1, 14, 0.35) G.hit(to, rgb(255, 214, 90), 0.12) end)
	G.flash(from, rgb(255, 224, 120), 1.5, 0.06)
	Kit.sound("pistol", from, 1.5)
end
function shots.flame(from, to, _, def)
	local dir = ((to - from) * Vector3.new(1, 0.3, 1)).Unit
	G.emit(from, 12, { tex = "flame", color = rgb(255, 190, 70), to = rgb(255, 50, 14), dir = dir, spread = 13, size = { 1.6, 7 }, speed = { def.range * 1.7, def.range * 2.6 }, life = { 0.36, 0.5 }, drag = 0.4 })
	G.emit(from, 9, { tex = "fire", color = rgb(255, 236, 190), to = rgb(255, 96, 30), dir = dir, spread = 11, size = { 1.4, 6 }, speed = { def.range * 1.5, def.range * 2.6 }, life = { 0.34, 0.5 }, drag = 0.4, solid = true })
	G.emit(from, 5, { tex = "spark", color = rgb(255, 210, 90), to = rgb(255, 80, 20), dir = dir, spread = 20, size = { 0.7, 0 }, speed = { def.range, def.range * 3 }, life = { 0.4, 0.8 } })
	G.flash(from + dir, rgb(255, 150, 50), 3, 0.2)
	G.emit(from, 2, { tex = "smoke", color = rgb(60, 52, 48), solid = true, dir = dir, spread = 18, size = { 2, 6 }, speed = { 30, 46 }, life = { 0.5, 0.8 } })
	if math.random() < 0.4 then Kit.sound("swing", from, 0.45) end
end
function shots.ray(from, to, color, def)
	local dir = ((to - from) * Vector3.new(1, 0.15, 1)).Unit
	local far = from + dir * (def.range + 4)
	G.ray(from, far, rgb(255, 150, 30), 3.6, 0.5, nil, "laser")
	G.ray(from, far, rgb(255, 176, 60), 1.5, 0.4, nil, "plasma")
	blaze(from, dir, rgb(255, 214, 100), 1.2)
	for i = 1, 5 do task.delay(i * 0.02, G.emit, from:Lerp(far, i / 5.5), 5, { tex = "flare", color = WHITE, to = rgb(255, 190, 60), size = { 1.6, 0 }, speed = { 6, 18 }, life = { 0.3, 0.6 } }) end
	G.shake(0.14, from, 60)
	Kit.sound("boom", from, 1.9)
end
function shots.mine(from, to) fly(from, to, 0.85, 20, 2.4, rgb(255, 140, 40), function() Fx.burst(to, rgb(150, 128, 104), 5, 14, 0.4) Kit.sound("thud", to, 1.3) end, "pumpkin") Kit.sound("thud", from, 1.5) end

local on = {}
local function snare(pos)
	local src=RS.Assets.WildRoots
	local tween=game:GetService("TweenService")
	for _,root in src:GetChildren() do
		if not root:IsA("MeshPart") then continue end
		local p=root:Clone()
		p:ClearAllChildren()
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery=true,false,false,false
		local foot=pos+(root.Position-src.RootPart.Position)*Vector3.new(1.45,0,1.45)
		local up=CFrame.new(foot+Vector3.yAxis*1.7)*root.CFrame.Rotation
		p.CFrame=CFrame.new(foot)*up.Rotation
		p.Parent=bin
		tween:Create(p,TweenInfo.new(0.23),{Size=Vector3.new(1.35,3.5,1.35),CFrame=up}):Play()
		tween:Create(p,TweenInfo.new(0.24,Enum.EasingStyle.Quad,Enum.EasingDirection.In,0,false,1.16),{Transparency=1,Position=foot}):Play()
		game:GetService("Debris"):AddItem(p,1.45)
	end
end
function on.Wild(model,id,at,points,roots,right)
	if not model or not model.Parent then return end
	local d=C.Wild[id]
	local h=headOf(model)
	if not h or not d then return end
	local from=h.base.Position+Vector3.yAxis*0.8
	local delta=at-from
	if os.clock()-(h.attackAt or -20)>0.4 then h.started=os.clock() end
	h.attackAt=os.clock()
	h.goal,h.kick,h.right=math.atan2(-delta.X,-delta.Z),1,right
	local color,name=d.glow,d.wild
	if name=="Brassbloom" then shots.dart(from,points[1],color)
	elseif name=="Tempest" then
		for _,p in points do
			local mid=(from+p)/2+Vector3.new(0.45,1,0)
			Fx.beam(from,mid,color,0.22,0.18)
			Fx.beam(mid,p,Color3.new(0.8,0.95,1),0.14,0.19)
			G.hit(p,color,0.32)
			from=p
		end
	elseif name=="Pyrodrake" then
		G.emit(from,14,{tex="flame",color=color,to=rgb(255,205,52),speed={28,42},dir=delta.Unit,spread=16,size={1.2,4},life={0.38,0.65},drag=0})
	elseif name=="Haymaker" or name=="Snapjaw" then
		if name=="Snapjaw" and (model:GetAttribute("DigestUntil") or 0)>workspace:GetServerTimeNow() then
			task.delay(0.44,function()
				if model.Parent then
					G.emit(from,8,{tex="spark",color=color,size={0.45,0},life={0.3,0.5},speed={3,6}})
					Kit.sound("pop",from,0.7)
				end
			end)
		else G.hit(points[1],color,0.64) end
		Kit.sound("thud",at,name=="Snapjaw" and 0.7 or 1.25)
	else
		local center=at+Vector3.yAxis*0.45
		if name=="Eclipse" then
			G.emit(center+Vector3.yAxis*2,1,{tex="collapse",color=color,size={11,1},speed={0,0},life={0.62,0.65}})
			G.shock(center,12,0.5,color,0.55)
		else
			G.shock(center,1,12,color,0.5)
			G.emit(center,18,{tex="shard",color=color,size={1,0},speed={12,22},life={0.34,0.56}})
		end
		for i,p in roots do if i<=(G.lowParticles and 2 or 6) then snare(p) end end
	end
end

local function sample(track,channel,t) -- 24 fps
	local frame=math.clamp(t*24,0,23.9999)
	local i=math.floor(frame)+1
	local a=track[i][channel] or CFrame.identity
	return a:Lerp(track[i+1][channel] or a,frame%1)
end
local function bloomFrame(h,i,o,now)
	local key=h.parts[i].Parent.Name
	local base=h.basePiece[i]
	local name=h.wild.wild
	local idle,attack=h.idle,h.attack
	local age=now-(h.attackAt or -20)
	local phase=(now*0.7+h.base.X*0.03)%1
	local time=age
	if name=="Haymaker" then time=age*0.7+(h.right and 0 or 0.43)
	elseif name=="Pyrodrake" or name=="Brassbloom" then
		time=now-(h.started or now)
		if age<0.35 then time=time%1 end
	end
	local blend=math.clamp(math.min(age*15,(1-time)*7),0,1)
	local function delta(channel)
		local rest=idle[1][channel] or CFrame.identity
		local a=sample(idle,channel,phase)
		if blend>0 then a=a:Lerp(sample(attack,channel,time),blend) end
		return a*rest:Inverse()
	end
	local pose=delta(key)
	if key=="Rotor" or key=="Coils" or key=="Orbit" then
		pose=key=="Rotor" and CFrame.Angles(0,0,h.spin) or CFrame.Angles(0,h.spin,0)
	elseif key=="Wisps" then
		pose=CFrame.new(0,pose.Y,0)*CFrame.Angles(0,now*1.2,0)
	end
	local pivot=h.pivots[i]
	local part=pivot*pose*pivot:Inverse()*o
	if base then return part end
	return delta("head")*part
end

-- where the shot leaves the gun, once it has turned to its target
local function aim(model, at: Vector3, kick: number): Vector3
	local h = headOf(model)
	local here = model:GetPivot().Position
	local to = (at - here) * Vector3.new(1, 0, 1)
	to = to.Magnitude > 0.1 and to.Unit or Vector3.zAxis
	if h then h.goal, h.kick = math.atan2(-to.X, -to.Z), kick end
	local muzzle = model:GetAttribute("Muzzle")
	if muzzle then return here + Vector3.yAxis * muzzle.Y - to * muzzle.Z end
	local _, size = model:GetBoundingBox()
	return here + Vector3.new(0, size.Y * 0.18, 0) + to * size.Z * 0.45
end
function on.Turret(model, id, at)
	if not model or not model.Parent then return end
	local def = C.turret(id)
	-- guns that never stop only tremble
	local from = aim(model, at, (def.mode == "stream" or def.mode == "flame") and 0.25 or def.mode == "cannon" and 1.8 or 1)
	shots[def.mode](from, at, def.glow or C.Crops[def.crop].color, def)
end
-- the sunflower's gun gathers light before it lets go
function on.Charge(model, _, at, time)
	if not model or not model.Parent then return end
	local from = aim(model, at, 0)
	G.card(from, "fx_glow", rgb(255, 214, 90), 0.6, 5, time)
	G.rays(from, rgb(255, 224, 130), 6, time, 60, true)
	for i = 0, 4 do task.delay(i * time / 5, G.shock, from, 5 - i * 0.5, 0.4, rgb(255, 226, 130), time / 5) end
	Kit.sound("bell", from, 2.4)
end
-- a pool of acid: a wet disc that bubbles and dries up
function on.Acid(at, r, time)
	local floor = Vector3.new(at.X, at.Y + 0.12, at.Z)
	local green, foam = rgb(170, 214, 40), rgb(222, 255, 110)
	for i, q in { { r, rgb(104, 132, 24), 0.45 }, { r * 0.7, rgb(150, 178, 36), 0.6 } } do
		local p = Fx.part(Vector3.new(0.1 + i * 0.05, 2, 2), CFrame.new(floor) * CFrame.Angles(0, 0, math.rad(90)), q[2], Enum.Material.Glass, Enum.PartType.Cylinder)
		p.Transparency = q[3]
		Kit.tween(p, 0.2, { Size = Vector3.new(0.1 + i * 0.05, q[1] * 2, q[1] * 2) })
		task.delay(time - 0.6, function() Kit.tween(p, 0.6, { Transparency = 1 }).Completed:Once(function() p:Destroy() end) end)
	end
	G.shock(floor, 1, r, foam, 0.35, Vector3.yAxis)
	task.spawn(function()
		for _ = 1, math.floor(time / 0.35) do
			local a, d = math.random() * 6.3, math.sqrt(math.random()) * r * 0.8
			G.emit(floor + Vector3.new(math.cos(a) * d, 0.3, math.sin(a) * d), 1, { tex = "goo", color = WHITE, size = { 1.4, 2.6 }, speed = { 0.5, 2 }, life = { 0.5, 0.7 } })
			G.emit(floor, 3, { tex = "soft", color = foam, to = green, size = { 0.7, 0 }, speed = { 2, r * 1.6 }, life = { 0.4, 0.8 }, fall = 8 })
			task.wait(0.35)
		end
	end)
end
-- WHAT AN ESSENCE DOES, each in its own color
local extras = {}
function on.Essence(kind, ...) extras[kind](C.RareSeeds[kind].color, ...) end
function extras.carrot(color, a, b)
	Fx.beam(a, b, WHITE, 0.25, 0.16)
	Fx.beam(a, b, color, 0.7, 0.24)
	G.hit(b, color, 0.4)
end
function extras.lettuce(color, at, r)
	at += Vector3.yAxis * 0.5
	G.shock(at, 1, r, color, 0.5, Vector3.yAxis)
	G.emit(at, 18, { tex = "shard", color = WHITE, to = color, size = { 1.3, 0 }, speed = { 10, 26 }, life = { 0.4, 0.8 }, fall = 20 })
	for i = 1, 7 do
		local a = i / 7 * 6.28 + math.random()
		local p = Fx.part(Vector3.new(0.7, 0.4, 0.7), CFrame.new(at + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.35 + math.random() * 0.5)) * CFrame.Angles(math.rad(math.random(-22, 22)), a, math.rad(math.random(-22, 22))), color, Enum.Material.Ice)
		Kit.tween(p, 0.15, { Size = Vector3.new(0.9, 3 + math.random() * 2, 0.9) })
		task.delay(1.1, function() Kit.tween(p, 0.25, { Transparency = 1, Size = Vector3.new(0.2, 0.3, 0.2) }).Completed:Once(function() p:Destroy() end) end)
	end
	Kit.sound("bell", at, 3)
end
function extras.cabbage(color, at, r)
	at += Vector3.yAxis * 2.5
	G.blast(at, r, color, 0.55)
	Fx.burst(at, color, 5, 30, 0.6)
	Kit.sound("boom", at, 1.6)
end
function extras.corn(color, at, time)
	for i = 0, 2 do task.delay(i * 0.12, Fx.ring, at + Vector3.new(0, 0.6 + i * 2.4, 0), 6, color, 0.4) end
	task.spawn(function() for _ = 1, time / 0.25 do G.emit(at + Vector3.yAxis * 3, 3, { tex = "streak", color = WHITE, to = color, long = 1, size = { 1, 0 }, speed = { 8, 16 }, spread = 40, life = { 0.25, 0.45 } }) task.wait(0.25) end end)
	Kit.sound("coin", at, 1.8)
end
function extras.chili(color, at, r)
	at += Vector3.yAxis * 2
	G.emit(at, 16, { tex = "flame", color = rgb(255, 210, 100), to = color, size = { 2, 6 }, speed = { r, r * 2.6 }, life = { 0.35, 0.6 }, drag = 3 })
	G.shock(at, 1, r, color, 0.4, Vector3.yAxis)
	Kit.sound("boom", at, 1.3)
end
function extras.sunflower(color, at)
	G.card(at + Vector3.yAxis * 0.4, "fx_glow", color, 9, 3, 0.35)
	task.delay(0.35, function()
		Fx.beam(at + Vector3.yAxis * 130, at, WHITE, 2, 0.4)
		G.pillar(at, color, 6, 110, 0.7)
		G.blast(at + Vector3.yAxis * 2, 8, color, 0.7)
		G.shake(0.2, at, 70)
		Kit.sound("boom", at, 0.9)
	end)
end
function extras.pumpkin(color, at, time)
	G.shock(at + Vector3.yAxis * 0.4, 6, 1, color, 0.4, Vector3.yAxis)
	for i = 0, 5 do
		local a = i / 6 * 6.28
		local foot = at + Vector3.new(math.cos(a), 0, math.sin(a)) * 3.4
		local tip = at + Vector3.new(math.cos(a) * 1.1, 5.5, math.sin(a) * 1.1)
		local d = (tip - foot).Magnitude
		local p = Fx.part(Vector3.new(0.5, 0.5, 0.3), CFrame.lookAt(foot, tip), rgb(62, 120, 48), Enum.Material.Wood)
		Kit.tween(p, 0.18, { Size = Vector3.new(0.55, 0.55, d), CFrame = CFrame.lookAt((foot + tip) / 2, tip) })
		task.delay(time, function() Kit.tween(p, 0.25, { Size = Vector3.new(0.3, 0.3, 0.3), CFrame = CFrame.lookAt(foot, tip), Transparency = 1 }).Completed:Once(function() p:Destroy() end) end)
	end
	Kit.sound("creak", at, 1.6)
end
-- a new turret lands with a thump and a ring of dust
function on.Planted(pos, id)
	local def = C.turret(id)
	if not def then return end
	local color = def.glow or C.Crops[def.crop].color
	Fx.ring(pos + Vector3.new(0, 0.5, 0), 8, color, 0.5)
	Fx.burst(pos + Vector3.new(0, 1, 0), color, 8, 20, 0.45)
	G.emit(pos + Vector3.new(0, 0.6, 0), 12, { tex = "smoke", color = rgb(150, 128, 104), solid = true, size = { 1.2, 4 }, speed = { 6, 12 }, spread = 80, life = { 0.35, 0.7 } })
	Kit.sound("thud", pos, 0.6)
end
function on.Boom(pos, r, color) Fx.boom(pos, r, color) end
function on.Plank(pos) Fx.burst(pos, rgb(160, 110, 70), 10, 26, 1) Kit.sound("thud", pos) end
function on.Spit(from, to)
	local p = fly(from, to, 0.45, 6, 0.7, rgb(150, 230, 80), function()
		Fx.burst(to, rgb(150, 230, 80), 5, 14, 0.4)
		G.emit(to, 1, { tex = "goo", color = Color3.new(1, 1, 1), size = { 2, 4 }, life = { 0.35, 0.4 }, speed = { 0, 0.1 } })
	end)
	Fx.film(p, "goo", 2.6)
end
-- bark and petals fly off where a zombie hits the Heart Tree
local PETAL, BARK = rgb(255, 170, 214), rgb(120, 62, 50)
function on.TreeHit(at, kind)
	local near = (at - workspace.CurrentCamera.CFrame.Position).Magnitude < 190
	local big = kind == "giant" or kind == "king"
	if near then
		if kind == "spitter" then Fx.burst(at, rgb(150, 230, 80), 6, 18, 0.7)
		else Fx.burst(at, (kind == "runner" or kind == "shadow") and BARK or rgb(150, 144, 150), big and 9 or 4, big and 30 or 18, big and 1.1 or 0.55) end
		Fx.burst(at + Vector3.new(0, 4, 0), PETAL, big and 6 or 2, 14, 0.5)
		if big then Fx.ring(at * Vector3.new(1, 0, 1) + Vector3.new(0, C.Ground + 0.6, 0), kind == "king" and 16 or 9, rgb(255, 120, 100), 0.5) end
	end
	Kit.sound("thud", at, big and 0.55 or kind == "runner" and 1.7 or 1)
end
-- the cauldron bubbles and flares in the colours of the mix
function on.Mix(pos, color, second)
	task.spawn(function()
		for i = 1, 5 do
			Fx.burst(pos, i % 2 == 0 and color or second, 3, 14 + i * 3, 0.5)
			task.wait(0.14)
		end
		Fx.ring(pos, 18, color, 0.8)
		Fx.burst(pos, second, 16, 34, 0.7)
		Kit.sound("boom", pos, 1.5)
	end)
end
-- FINISHERS: what happens when a player wearing one drops a zombie
local kills = {}
function kills.kill_petals(at) Fx.burst(at, rgb(255, 170, 214), 16, 26, 0.7) Fx.burst(at, rgb(255, 236, 246), 8, 18, 0.5) end
function kills.kill_gold(at) Fx.burst(at, rgb(255, 206, 60), 20, 38, 0.6) Fx.ring(at - Vector3.new(0, 2, 0), 7, rgb(255, 206, 60), 0.4) Kit.sound("coin", at, 1.2) end
function kills.kill_bolt(at)
	local from = at + Vector3.new(math.random(-6, 6), 70, math.random(-6, 6))
	for i = 1, 6 do
		local to = i == 6 and at or from:Lerp(at, i / 6 * 0.5 + 0.2) + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5))
		Fx.beam(from, to, rgb(150, 220, 255), 0.9, 0.35)
		from = to
	end
	Fx.ring(at - Vector3.new(0, 2, 0), 9, rgb(130, 210, 255), 0.4)
	Kit.sound("shot", at, 0.5)
end
function kills.kill_nova(at)
	local p = Fx.part(Vector3.one, CFrame.new(at), rgb(200, 90, 255), Enum.Material.Neon, BALL)
	Kit.tween(p, 0.4, { Size = Vector3.one * 11, Transparency = 1 }).Completed:Once(function() p:Destroy() end)
	for i, c in { rgb(255, 90, 200), rgb(120, 90, 255), rgb(90, 220, 255) } do Fx.ring(at + Vector3.new(0, i - 2, 0), 6 + i * 3, c, 0.35 + i * 0.12) end
	Fx.burst(at, rgb(255, 220, 255), 14, 40, 0.5)
	Kit.sound("boom", at, 1.8)
end
function kills.kill_pow(at)
	local holder = Instance.new("Attachment")
	holder.WorldPosition, holder.Parent = at + Vector3.new(0, 2, 0), workspace.Terrain
	local b = Kit.make("BillboardGui", { Size = UDim2.fromScale(9, 5), AlwaysOnTop = false, Parent = holder })
	local words = { "POW!", "BAM!", "SPLAT!", "WHACK!", "BONK!" }
	for i = 0, 3 do Kit.make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.62), Rotation = i * 45 + 10, BackgroundColor3 = i % 2 == 0 and rgb(255, 225, 40) or rgb(255, 120, 40), Parent = b }) end
	Kit.make("TextLabel", { Size = UDim2.fromScale(1, 0.5), Position = UDim2.fromScale(0, 0.25), Rotation = math.random(-12, 12), TextScaled = true, Font = Kit.head, TextColor3 = rgb(225, 36, 48), Outline = 3, ZIndex = 3, Text = words[math.random(#words)], Parent = b })
	Kit.tween(b, 0.6, { StudsOffset = Vector3.new(0, 3, 0) })
	Fx.burst(at, rgb(255, 225, 40), 8, 26, 0.6)
	task.delay(0.6, function() holder:Destroy() end)
end
function on.Kill(pos, id, height)
	if kills[id] and (pos - workspace.CurrentCamera.CFrame.Position).Magnitude < 260 then kills[id](pos + Vector3.new(0, (height or 6) * 0.5, 0)) end
end
-- someone opened a crate: the color of what they got
local RARITY = require(RS.Shared.Loot).Rarity
function on.Opened(pos, rarity)
	task.delay(1.2 + rarity * 0.45, function()
		local c = RARITY[rarity].color
		Fx.ring(pos - Vector3.new(0, 2, 0), 6 + rarity * 4, c, 0.8)
		Fx.burst(pos + Vector3.new(0, 3, 0), c, 8 + rarity * 5, 22 + rarity * 5, 0.6)
		G.emit(pos + Vector3.new(0, 4, 0), 3 + rarity * 2, { tex = "flare", color = c:Lerp(Color3.new(1, 1, 1), 0.3), to = c, size = { 1.6, 0 }, life = { 0.6, 1.2 }, speed = { 5, 14 }, fall = 5 })
		if rarity >= 4 then
			G.emit(pos + Vector3.new(0, 5, 0), 1, { tex = "box", color = Color3.new(1, 1, 1), size = { 10, 15 }, life = { 0.66, 0.66 }, speed = { 0, 0.1 }, still = true })
			Fx.beam(pos, pos + Vector3.new(0, 120, 0), c, 3, 1.4)
		end
	end)
end
function on.Drop(pos, id)
	local c = require(RS.Shared.Loot).Crates[id].band
	Fx.beam(pos, pos + Vector3.new(0, 90, 0), c, 2.2, 3)
	Fx.ring(pos + Vector3.new(0, 0.5, 0), 9, c, 0.7)
	Fx.burst(pos + Vector3.new(0, 2, 0), c, 14, 28, 0.6)
	G.emit(pos + Vector3.new(0, 3, 0), 8, { tex = "flare", color = Color3.new(1, 1, 1), to = c, size = { 1.8, 0 }, life = { 0.7, 1.6 }, speed = { 3, 10 }, fall = -2 })
	Kit.sound("coin", pos, 0.6)
end
function on.Scream(pos)
	for i = 1, 3 do task.delay(i * 0.14, function() Fx.ring(pos + Vector3.new(0, 4, 0), 10 + i * 8, rgb(190, 120, 255), 0.5) end) end
	Kit.sound("groan", pos, 3)
end
-- a bloater is about to burst: the ring on the ground is as far as it hurts
function on.Fuse(pos, r, life)
	Fx.ring(pos + Vector3.new(0, 0.6, 0), r, rgb(255, 90, 50), life)
	task.delay(life * 0.5, function() Fx.ring(pos + Vector3.new(0, 0.6, 0), r, rgb(255, 200, 60), life * 0.5) end)
	Kit.sound("groan", pos, 2.2)
end
function on.Slam(pos, r) Fx.ring(pos + Vector3.new(0, 1, 0), r, rgb(255, 120, 40), 0.7) Kit.sound("boom", pos, 0.6) end
function on.LevelUp(pos)
	Fx.ring(pos + Vector3.new(0, 0.6, 0), 9, Kit.color.gold, 0.8)
	Fx.burst(pos + Vector3.new(0, 3, 0), Kit.color.gold, 12, 24, 0.5)
	Kit.sound("coin", pos)
end
-- Crate weapons are drawn by Client.ArcanaFx, which adds to this table.
function Fx.fired(_plr) end -- both set by Allies
function Fx.gunpoint(_plr): Vector3? return nil end
function Fx.muzzle(): Vector3 return workspace.CurrentCamera.CFrame.Position end -- set by Night
function Fx.relic(_id: string, _from: Vector3, _dir: Vector3) end -- set by ArcanaFx
function on.Shot(plr, id, tip)
	local held = plr.Character and plr.Character:FindFirstChild("HeldWeapon")
	Fx.fired(plr)
	if not held or C.Weapons[id].melee then return end
	local from = Fx.gunpoint(plr) or held:GetPivot().Position
	local d, far = C.Weapons[id], (tip - from).Magnitude
	local dir = far > 0.5 and (tip - from).Unit or held:GetPivot().LookVector
	Kit.shot(d, from)
	Impact.fire(from, dir, d)
	-- only one point is known of a shotgun's blast, so the other pellets are guessed around it
	for i = 1, d.pellets and 4 or 1 do
		local off = i > 1 and Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * far * math.rad(d.spread) or Vector3.zero
		Impact.tracer(from, tip + off, d, i)
	end
	local me = workspace.CurrentCamera.CFrame.Position
	if (from - me).Magnitude < 40 and d.rate < 0.2 then G.case({ cf = held:GetPivot() }, "rifle", d, true) end
	-- what the bullet hit, if it was not a zombie
	if not d.splash and not G.lowParticles and (tip - me).Magnitude < 110 then
		local r = workspace:Raycast(tip - dir, dir * 2, Fx.ground())
		if r then Impact.surface(r, d.color, math.clamp(d.recoil * 0.26, 0.2, 1)) end
	end
end
function on.Crate(pos, got)
	local order = { "harrow", "husker", "longstalk", "gourd", "sunlance" }
	task.spawn(function()
		for i = 1, 13 do
			local m = Kit.Assets["W_" .. (i == 13 and got or order[i % 5 + 1]):upper()]:Clone()
			m:PivotTo(CFrame.new(pos + Vector3.new(0, 1.5 + i * 0.28, 0)) * CFrame.Angles(0, i * 0.5, 0))
			m.Parent = bin
			Kit.sound("click", pos, 0.8 + i * 0.05)
			task.wait(i == 13 and 1.6 or 0.08 + i * 0.013)
			m:Destroy()
		end
		Fx.burst(pos + Vector3.new(0, 5, 0), Kit.color.gold, 14, 26, 0.5)
	end)
end
Fx.on = on

function Fx.sunburst()
	local wave = Fx.part(Vector3.one * 20, CFrame.new(0, 20, 0), rgb(255, 225, 130), Enum.Material.ForceField, BALL)
	Kit.tween(wave, 1.1, { Size = Vector3.one * (C.WallRadius * 2 + 80) }, Enum.EasingStyle.Quad).Completed:Once(function() wave:Destroy() end)
	Fx.ring(Vector3.new(0, 3, 0), C.WallRadius, rgb(255, 214, 100), 1.1)
	-- flowers of green light open around the tree
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		G.emit(Vector3.new(math.cos(a) * 34, 15, math.sin(a) * 34), 1, { tex = "bloom", color = Color3.new(1, 1, 1), size = { 8, 15 }, life = { 1.4, 1.4 }, speed = { 3, 4 }, spread = 0, still = true })
	end
	Kit.sound("boom", nil, 0.5)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness, cc.TintColor, cc.Parent = 0.6, rgb(255, 230, 170), Lighting
	Kit.tween(cc, 1.4, { Brightness = 0, TintColor = Color3.new(1, 1, 1) }).Completed:Once(function() cc:Destroy() end)
end

-- SKY AND BARRIER ----------------------------------------------------------------------
function Fx.start()
	local atmos = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
	local dome = workspace:WaitForChild("Farm"):WaitForChild("Dome"):WaitForChild("Barrier") -- Dome never streams out
	local glow = workspace.Farm.Dome:WaitForChild("TreeGlow"):WaitForChild("PointLight")
	local blossom = {}
	for _, d in workspace.Farm:WaitForChild("HeartTree"):GetDescendants() do if d:IsA("PointLight") then table.insert(blossom, d) end end
	-- the glowing veins sicken as the tree loses health
	local veins, lastStep = {}, nil
	for _, d in workspace.Farm.HeartTree:WaitForChild("Sparks"):GetChildren() do if d.Name == "Vein" then table.insert(veins, d) end end
	local function sicken()
		local share = (Kit.State:GetAttribute("TreeHP") or 1) / math.max(1, Kit.State:GetAttribute("TreeMax") or 1)
		local step = math.ceil(share * 10)
		if step == lastStep then return end
		lastStep = step
		local color = rgb(90, 16, 18):Lerp(rgb(104, 36, 66), step / 10)
		for _, v in veins do v.Color = color end
	end
	Kit.State:GetAttributeChangedSignal("TreeHP"):Connect(sicken)
	sicken()
	Kit.Net.Fx.OnClientEvent:Connect(function(name, ...) if on[name] then on[name](...) end end)

	local grade, clouds = Lighting:FindFirstChild("Grade"), workspace.Terrain:FindFirstChildOfClass("Clouds")
	-- outdoor lamps burn low by day. They stream in as the player moves, so new ones are caught too
	local lamps, bulbs = {}, {}
	local function dimLamp(l, t)
		local lit = Fx.lamps or 1
		Kit.tween(l, t, { Brightness = lamps[l] * lit })
		for p, color in bulbs[l] do Kit.tween(p, t, { Color = lit > 0.5 and color or rgb(70, 58, 40) }) end
	end
	local function lamp(l)
		if not l:IsA("PointLight") or lamps[l] then return end
		local n, m = l.Parent.Name, l.Parent.Parent
		if n == "H_LANTERN_glow" or n == "Flame" or n == "Glow" and m and m.Name == "D_LANTERN" then
			lamps[l] = l.Brightness
			bulbs[l] = {}
			for _, p in n == "Glow" and m:GetChildren() or n ~= "Flame" and { l.Parent } or {} do
				if p:IsA("BasePart") and p.Material == Enum.Material.Neon then bulbs[l][p] = n == "Glow" and rgb(214, 130, 62) or p.Color end
			end
			dimLamp(l, 0.1)
		end
	end
	workspace.DescendantAdded:Connect(lamp)
	workspace.DescendantRemoving:Connect(function(l)
		for p, color in bulbs[l] or {} do p.Color = color end
		if lamps[l] then l.Brightness = lamps[l] lamps[l], bulbs[l] = nil, nil end
	end)
	for _, l in workspace:GetDescendants() do lamp(l) end
	local function phase()
		local night = Kit.night()
		local look = Weather.look(night)
		Fx.lamps = look.lamps or (night and 1 or 0.15)
		local function with(base, more) for k, v in more or {} do base[k] = v end return base end
		-- days are dusty and washed out, nights are cold and dim
		if grade then Kit.tween(grade, 2.5, with({ Saturation = night and -0.15 or -0.28, Contrast = night and 0.08 or 0.12, TintColor = night and rgb(236, 242, 255) or rgb(250, 236, 214) }, look.grade)) end
		if clouds then Kit.tween(clouds, 2.5, with({ Cover = night and 0.5 or 0.74, Color = night and rgb(84, 88, 120) or rgb(186, 166, 140) }, look.sky)) end
		if night then
			-- the barrier rises over the farm for the night. Up close Client.Barrier draws it
			Kit.tween(dome, 3, { Size = Vector3.one * (C.WallRadius * 2 + 12), Transparency = 0.82 }, Enum.EasingStyle.Quart)
			Kit.tween(Lighting, 2.5, with({ Ambient = rgb(74, 82, 100), OutdoorAmbient = rgb(88, 98, 122), Brightness = 1.9, ExposureCompensation = 0.4 }, look.light))
			Kit.tween(atmos, 2.5, with({ Density = 0.36, Haze = 1.4, Color = rgb(78, 88, 108), Decay = rgb(28, 32, 44) }, look.air))
			Kit.tween(glow, 2, { Brightness = 0.2, Color = rgb(150, 170, 200) })
		else
			Kit.tween(dome, 2.2, { Size = Vector3.new(12, 0.1, 12), Transparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
			Kit.tween(Lighting, 2.5, with({ Ambient = rgb(80, 75, 68), OutdoorAmbient = rgb(116, 107, 94), Brightness = 1.9, ExposureCompensation = 0 }, look.light))
			Kit.tween(atmos, 2.5, with({ Density = 0.36, Haze = 2.2, Color = rgb(206, 182, 148), Decay = rgb(130, 104, 78) }, look.air))
			Kit.tween(glow, 2, { Brightness = 0.25, Color = rgb(236, 190, 170) })
		end
		for l in lamps do dimLamp(l, 2.5) end
		-- 66 of these overlap, so each one stays faint or the whole farm turns pink
		for _, l in blossom do Kit.tween(l, 2.5, { Brightness = night and 0.12 or 0.1 }) end
	end
	Weather.changed = function() if not Kit.hub() then phase() end end
	Weather.start()
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(phase)
	Kit.State:GetAttributeChangedSignal("Role"):Connect(function() if not Kit.hub() then phase() end end)
	if not Kit.hub() then phase() end


	local blades = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Landmarks")
	local hour = Kit.State:GetAttribute("Hour") or 6
	RunService.PreRender:Connect(function(dt)
		local night = Kit.night()
		local target = night and 24 or (Kit.State:GetAttribute("Hour") or 6)
		if math.abs(target - hour) > 12 then hour = target end
		hour += (target - hour) * math.min(1, dt * 2)
		local hub = Kit.hub() -- the depot has its own light and a roof
		Lighting.ClockTime = hub and 17.6 or hour % 24
		local garden=workspace:FindFirstChild("Turrets")
		if garden and (not Fx.nextBloom or os.clock()>Fx.nextBloom) then
			Fx.nextBloom=os.clock()+1
			for _,m in garden:GetChildren() do if C.Wild[m.Name] and not heads[m] then headOf(m) end end
		end
		for model, h in heads do
			if not model.Parent then
				heads[model] = nil
			else
				local diff = (h.goal - h.yaw + math.pi) % (math.pi * 2) - math.pi
				h.yaw += diff * math.min(1, dt * 12)
				h.kick = math.max(0, h.kick - dt * 5)
				-- the ring of an Essence and the crown turn slowly
				if model:GetAttribute("Kit") and not G.lowParticles then
					local base = model.base
					for _, n in { "ring_glow", "crown", "crown_glow" } do
						local p = base:FindFirstChild(n)
						if p and (p.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 130 then p.CFrame = CFrame.new(h.base.Position) * CFrame.Angles(0, dt * (n == "ring_glow" and 1.2 or 0.5), 0) * CFrame.new(-h.base.Position) * p.CFrame end
					end
				end
				local active=h.wild and (workspace.CurrentCamera.CFrame.Position-h.base.Position).Magnitude<150
				if active then h.spin += dt*(1+h.kick*22) end
				local animate=active and os.clock()>=(h.nextIdle or 0)
				if animate or math.abs(diff) > 0.002 or h.kick > 0 or not h.rest then
					h.nextIdle=os.clock()+(G.lowParticles and 1/15 or 1/30)
					h.rest = h.kick <= 0 and math.abs(diff) <= 0.002
					local cf = CFrame.new(h.base.Position) * CFrame.Angles(0, h.yaw, 0) * CFrame.new(0, 0, h.kick * 0.5) * CFrame.Angles(math.rad(h.kick * 9), 0, 0)
					h.frames=h.frames or table.create(#h.parts)
					local frames=h.frames
					local now=os.clock()
					for i, o in h.offsets do frames[i] = (h.basePiece and h.basePiece[i] and h.base or cf) * (active and bloomFrame(h,i,o,now) or o) end
					workspace:BulkMoveTo(h.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
				end
			end
		end
		local mill = blades and blades:FindFirstChild("Windmill")
		local b = mill and mill:FindFirstChild("blades")
		if b then
			local cf = b:GetBoundingBox()
			local axis = mill:GetPivot().LookVector
			local spin = CFrame.new(cf.Position) * CFrame.fromAxisAngle(axis, dt * 0.5) * CFrame.new(-cf.Position)
			for _, d in b:GetDescendants() do if d:IsA("BasePart") then d.CFrame = spin * d.CFrame end end
		end
	end)
end

return Fx
