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

function Fx.burst(pos: Vector3, color: Color3, n: number, speed: number, size: number?)
	for _ = 1, n do
		local s = (size or 0.5) * (0.6 + math.random() * 0.8)
		local p = Fx.part(Vector3.one * s, CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0), color, Enum.Material.SmoothPlastic)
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

local function fly(from: Vector3, to: Vector3, time: number, arc: number, size: number, color: Color3, done)
	local p = Fx.part(Vector3.one * size, CFrame.new(from), color, Enum.Material.SmoothPlastic, BALL)
	task.spawn(function()
		local t = 0
		while t < time do
			t += task.wait()
			local u = math.min(1, t / time)
			p.Position = from:Lerp(to, u) + Vector3.new(0, math.sin(u * math.pi) * arc, 0)
		end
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
			local turn=p:GetAttribute("Turn") -- newer models say where each piece turns, measured from the foot
			if turn then center=(turn-Vector3.yAxis*height)*(model:GetScale()/RS.Assets[prefix]:GetScale())
			elseif key=="Upper" or key=="Lower" then center=Vector3.new(0,3.03-height,0.263)
			elseif key=="Jaw" then center=Vector3.new(0,2.616-height,0)
			elseif key=="Wisps" then center=Vector3.zero end
			h.pivots[i]=CFrame.new(center)
		end
	end
	heads[model] = h
	return h
end

local shots = {}
function shots.dart(from, to, color) fly(from, to, (to - from).Magnitude / 160, 0, 0.7, color, function() Fx.burst(to, color, 3, 14, 0.35) end) Kit.sound("pop", from) end
function shots.slow(from, to, color) for i = -1, 1 do fly(from, to + Vector3.new(i * 3, 0, i * 2), (to - from).Magnitude / 70, 3, 0.9, color, function() Fx.burst(to, color, 4, 18, 0.5) end) end Kit.sound("swing", from) end
function shots.lob(from, to, color) fly(from, to, 0.9, 26, 2.4, color, function() Fx.boom(to, 12, color) end) Kit.sound("thud", from, 1.4) end
function shots.burn(from, to, color) fly(from, to, 0.6, 12, 1.8, color, function() Fx.ring(to - Vector3.new(0, 2, 0), 8, color, 1.4) Fx.burst(to, color, 8, 22, 0.6) Kit.sound("water", to) end) Kit.sound("swing", from) end
function shots.cone(from, to)
	local dir = (to - from).Unit
	for _ = 1, 4 do
		local p = Fx.part(Vector3.one, CFrame.new(from), rgb(255, 130 + math.random(90), 40), Enum.Material.Neon, BALL)
		local goal = from + (dir + Vector3.new(math.random() - 0.5, math.random() * 0.2, math.random() - 0.5) * 0.6) * (14 + math.random() * 10)
		Kit.tween(p, 0.4, { Position = goal, Size = Vector3.one * 4, Transparency = 1 }).Completed:Once(function() p:Destroy() end)
	end
end
function shots.beam(from, to, color, def) local far = from + (to - from).Unit * (def.range + 2) Fx.beam(from, far, def.glow and color or rgb(255, 236, 150), 1.4, 0.4) Kit.sound("shot", from, 0.6) end
function shots.slam(from) Fx.ring(from - Vector3.new(0, 4, 0), 20, rgb(255, 160, 60), 0.5) Kit.sound("boom", from, 0.8) end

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

function on.Turret(model, id, at)
	if not model or not model.Parent then return end
	local h = headOf(model)
	local _, size = model:GetBoundingBox()
	local from = model:GetPivot().Position + Vector3.new(0, size.Y * 0.18, 0)
	local to = at - from
	if h then h.goal, h.kick = math.atan2(-to.X, -to.Z), 1 end
	local def = C.turret(id)
	if def.mode ~= "slam" then from += (to * Vector3.new(1, 0, 1)).Unit * size.Z * 0.45 end
	shots[def.mode](from, at, def.glow or C.Crops[def.crop].color, def)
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
-- the cauldron bubbles while a wheel spins, then flares in the colour of the prize
function on.Mix(pos, tier)
	local color = C.Tiers[tier].color
	task.spawn(function()
		for i = 1, 14 do
			local crop = C.CropOrder[math.random(#C.CropOrder)]
			Fx.burst(pos, C.RareSeeds[crop].color, 2, 14 + i, 0.5)
			task.wait(0.38)
		end
		Fx.ring(pos, 10 + tier * 5, color, 0.8)
		Fx.burst(pos, color, 8 + tier * 5, 26 + tier * 5, 0.7)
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
function Fx.muzzle(): Vector3 return workspace.CurrentCamera.CFrame.Position end -- set by Night
function Fx.relic(_id: string, _from: Vector3, _dir: Vector3) end -- set by ArcanaFx
function on.Shot(plr, id, tip)
	local held = plr.Character and plr.Character:FindFirstChild("HeldWeapon")
	if not held or C.Weapons[id].melee then return end
	local from = held:GetPivot().Position
	Fx.beam(from, tip, C.Weapons[id].color, 0.14, 0.12)
	G.shot(from, (tip - from).Unit, C.Weapons[id].color, 0.4)
	Kit.sound("shot", from)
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
		local night = Kit.night()
		Kit.tween(l, t, { Brightness = lamps[l] * (night and 1 or 0.15) })
		for p, color in bulbs[l] do Kit.tween(p, t, { Color = night and color or rgb(70, 58, 40) }) end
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
		-- days are dusty and washed out, nights are cold and dim
		if grade then Kit.tween(grade, 2.5, { Saturation = night and -0.15 or -0.28, Contrast = night and 0.08 or 0.12, TintColor = night and rgb(236, 242, 255) or rgb(250, 236, 214) }) end
		if clouds then Kit.tween(clouds, 2.5, { Cover = night and 0.5 or 0.74, Color = night and rgb(84, 88, 120) or rgb(186, 166, 140) }) end
		if night then
			-- the barrier rises over the farm for the night. Up close Client.Barrier draws it
			Kit.tween(dome, 3, { Size = Vector3.one * (C.WallRadius * 2 + 12), Transparency = 0.82 }, Enum.EasingStyle.Quart)
			Kit.tween(Lighting, 2.5, { Ambient = rgb(74, 82, 100), OutdoorAmbient = rgb(88, 98, 122), Brightness = 1.9, ExposureCompensation = 0.4 })
			Kit.tween(atmos, 2.5, { Density = 0.36, Haze = 1.4, Color = rgb(78, 88, 108), Decay = rgb(28, 32, 44) })
			Kit.tween(glow, 2, { Brightness = 0.2, Color = rgb(150, 170, 200) })
			-- special nights look different
			local event = Kit.State:GetAttribute("Event")
			if event == "fog" then Kit.tween(atmos, 4, { Density = 0.66, Haze = 6, Color = rgb(112, 124, 118), Decay = rgb(60, 70, 66) })
			elseif event == "blood" then
				Kit.tween(Lighting, 4, { Ambient = rgb(112, 58, 60), OutdoorAmbient = rgb(136, 66, 68) })
				Kit.tween(atmos, 4, { Color = rgb(150, 52, 50), Decay = rgb(70, 16, 18) })
			elseif event == "gilded" then Kit.tween(Lighting, 4, { OutdoorAmbient = rgb(124, 112, 88) }) end
		else
			Kit.tween(dome, 2.2, { Size = Vector3.new(12, 0.1, 12), Transparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
			local rain = Kit.State:GetAttribute("Weather") == "Rain"
			Kit.tween(Lighting, 2.5, { Ambient = rgb(80, 75, 68), OutdoorAmbient = rgb(116, 107, 94), Brightness = rain and 1.3 or 1.9, ExposureCompensation = 0 })
			Kit.tween(atmos, 2.5, { Density = rain and 0.44 or 0.36, Haze = rain and 2.8 or 2.2, Color = rgb(206, 182, 148), Decay = rgb(130, 104, 78) })
			Kit.tween(glow, 2, { Brightness = 0.25, Color = rgb(236, 190, 170) })
		end
		for l in lamps do dimLamp(l, 2.5) end
		-- 66 of these overlap, so each one stays faint or the whole farm turns pink
		for _, l in blossom do Kit.tween(l, 2.5, { Brightness = night and 0.12 or 0.1 }) end
	end
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(phase)
	Kit.State:GetAttributeChangedSignal("Role"):Connect(function() if not Kit.hub() then phase() end end)
	if not Kit.hub() then phase() end

	local drops = Fx.part(Vector3.new(90, 1, 90), CFrame.new(), Color3.new(), nil)
	drops.Transparency = 1
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Color, rain.Size = ColorSequence.new(rgb(170, 200, 230)), NumberSequence.new(0.22)
	rain.Squash = NumberSequence.new(3)
	rain.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	rain.EmissionDirection, rain.Speed, rain.Lifetime, rain.Rate = Enum.NormalId.Bottom, NumberRange.new(80), NumberRange.new(0.8), 500
	rain.Transparency = NumberSequence.new(0.4)
	rain.Enabled, rain.Parent = false, drops
	-- ash drifts through the air on dry days
	local ash = Instance.new("ParticleEmitter")
	ash.Texture = "rbxasset://textures/particles/smoke_main.dds"
	ash.Color, ash.Size = ColorSequence.new(rgb(120, 112, 104)), NumberSequence.new(0.16, 0.1)
	ash.EmissionDirection, ash.Speed, ash.Lifetime, ash.Rate = Enum.NormalId.Bottom, NumberRange.new(2, 5), NumberRange.new(7, 10), 60
	ash.Acceleration, ash.SpreadAngle, ash.RotSpeed = Vector3.new(1.5, 0, 0.6), Vector2.new(60, 60), NumberRange.new(-90, 90)
	ash.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.25), NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1) })
	ash.Parent = drops

	local blades = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Landmarks")
	local hour = Kit.State:GetAttribute("Hour") or 6
	RunService.PreRender:Connect(function(dt)
		local night = Kit.night()
		local target = night and 24 or (Kit.State:GetAttribute("Hour") or 6)
		if math.abs(target - hour) > 12 then hour = target end
		hour += (target - hour) * math.min(1, dt * 2)
		local hub = Kit.hub() -- the depot has its own light and a roof
		Lighting.ClockTime = hub and 17.6 or hour % 24
		local wet = not hub and not night and Kit.State:GetAttribute("Weather") == "Rain"
		if Fx.lastParticleSetting ~= G.lowParticles then
			Fx.lastParticleSetting = G.lowParticles
			rain.Rate = G.lowParticles and 100 or 500
			ash.Rate = G.lowParticles and 12 or 60
		end
		rain.Enabled = wet
		ash.Enabled = not hub and not night and not wet
		if not night then drops.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, wet and 34 or 22, 0)) end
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
