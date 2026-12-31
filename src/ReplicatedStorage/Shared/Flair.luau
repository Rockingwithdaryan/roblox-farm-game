-- Puts looks on things: weapon wraps, auras and the crates themselves. Used by the server and by menus.
local RS = game:GetService("ReplicatedStorage")
local L = require(RS.Shared.Loot)
local F = {}
local CF, V = CFrame.new, Vector3.new
local moving = { mag = true, slide = true, pump = true, drum = true }

-- Paints a weapon model. Pieces that move get the trim color.
-- motes: also lets the skin's specks drift off the gun (not for pictures in menus).
function F.paint(model, id: string?, motes: boolean?)
	local k = id and L.look[id]
	-- crate weapons keep their own colors
	if not k or k.kind ~= "wrap" or model:GetAttribute("Ashfall") then return end
	local function plain(d) return d.Name:find("glow") or d.Name == "lens" or d.Name == "sight" end -- lights and glass stay as they are
	if k.variant then
		local big
		for _, d in model:GetDescendants() do
			if (d:IsA("MeshPart") or d:IsA("PartOperation")) and not plain(d) then
				d.TextureID = ""
				if d:IsA("PartOperation") then d.UsePartColor = true end
				d.Color, d.Material, d.MaterialVariant = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, k.variant
				if not big or d.Size.Magnitude > big.Size.Magnitude then big = d end
			end
		end
		if motes and big then
			local e = Instance.new("ParticleEmitter")
			e.Name, e.Texture, e.Rate, e.LockedToPart = "Motes", "rbxassetid://" .. k.mote, k.rate, true
			e.Color, e.LightEmission, e.LightInfluence = ColorSequence.new(k.trim, k.body), k.pulse and 0.8 or 0.1, k.pulse and 0 or 1
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.04), NumberSequenceKeypoint.new(0.4, 0.09), NumberSequenceKeypoint.new(1, 0) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.4, 0.8), NumberRange.new(0.1, 0.35), Vector2.new(180, 180)
			e.RotSpeed, e.Rotation = NumberRange.new(-90, 90), NumberRange.new(0, 360)
			e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
			e.Parent = big
		end
		return
	end
	for _, d in model:GetDescendants() do
		if (d:IsA("MeshPart") or d:IsA("PartOperation")) and not plain(d) then
			local trim = moving[d.Name]
			if d:IsA("MeshPart") or d:IsA("PartOperation") then pcall(function() d.TextureID = "" end) end
			if d:IsA("PartOperation") then d.UsePartColor = true end
			d.Color = trim and k.trim or k.body
			d.Material = trim and k.glow and Enum.Material.Neon or not trim and k.mat or Enum.Material.SmoothPlastic
			d.Reflectance = k.shine or 0
			if k.rainbow then
				d:SetAttribute("Hue", trim and 0.35 or 0)
				d:AddTag("Rainbow") -- Client.Rewards turns the color of everything with this tag
			end
		end
	end
end

-- Dresses a character in an aura, replacing the old one.
function F.aura(char, id: string?)
	local old = char:FindFirstChild("Aura")
	if old then old:Destroy() end
	local k = id and L.look[id]
	local root = char:FindFirstChild("HumanoidRootPart")
	if not k or not root then return end
	local m = Instance.new("Model")
	m.Name = "Aura"
	local hum = char:FindFirstChildOfClass("Humanoid")
	local foot = -(root.Size.Y / 2 + (char:FindFirstChild("Torso") and 2 or hum and hum.HipHeight or 2)) + 0.15
	local function add(size, at, color, clear, shape)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Transparency = size, color, Enum.Material.Neon, clear
		if shape then p.Shape = shape end
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		p.CFrame = root.CFrame * at
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = root, p, p
		p.Parent = m
		return p
	end
	local base = add(V(4, 0.2, 4), CF(0, foot, 0), k.color, 1)
	local e = Instance.new("ParticleEmitter")
	e.Texture = k.fire and "rbxasset://textures/particles/fire_main.dds" or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color, e.LightEmission = ColorSequence.new(k.color, k.color2), 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, k.size), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Rate, e.Lifetime, e.Speed = k.rate, NumberRange.new(1, 1.9), NumberRange.new(2, 4.5)
	e.EmissionDirection, e.SpreadAngle, e.RotSpeed = Enum.NormalId.Top, Vector2.new(14, 14), NumberRange.new(-120, 120)
	e.Parent = base
	if k.ring then
		for i, r in { 2.7, 2.1 } do add(V(0.08, r * 2, r * 2), CF(0, foot + i * 0.03, 0) * CFrame.Angles(0, 0, math.rad(90)), i == 1 and k.ring or k.color, i == 1 and 0.55 or 0.75, Enum.PartType.Cylinder) end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = k.ring, 11, 0.9, base
	end
	if k.halo then
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			add(V(0.5, 0.12, 0.12), CF(math.cos(a) * 0.95, 2.9, math.sin(a) * 0.95) * CFrame.Angles(0, -a + math.pi / 2, 0), k.halo, 0)
		end
	end
	m.Parent = char
end

-- One of the five crate models (Assets.CR_COMMON to CR_LEGENDARY). nil until those are imported.
function F.box(rarity: number): Model?
	local made = RS.Assets:FindFirstChild("CR_" .. ({ "COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "LEGENDARY" })[rarity])
	return made and made:Clone() or nil
end
F.boxes = { rusty = 1, army = 2, king = 5 }

-- A crate. Uses Assets.CR_<ID> (with a child named lid) when there is one, and builds a stand-in until then.
function F.crate(id: string): Model
	local made = F.box(F.boxes[id])
	if made then return made end
	local c = L.Crates[id]
	local m, lid = Instance.new("Model"), Instance.new("Model")
	m.Name, lid.Name = "Crate_" .. id, "lid"
	local function add(p, size, at, color, mat)
		local q = Instance.new("Part")
		q.Size, q.CFrame, q.Color, q.Material = size, at, color, mat
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
		q.Parent = p
		return q
	end
	local wood = id == "rusty" and Enum.Material.WoodPlanks or Enum.Material.Metal
	add(m, V(4, 2.4, 3), CF(0, 1.2, 0), c.body, wood)
	add(lid, V(4.2, 0.8, 3.2), CF(0, 2.8, 0), c.body:Lerp(Color3.new(1, 1, 1), 0.08), wood)
	for _, x in { -1.75, 1.75 } do
		add(m, V(0.45, 2.5, 3.14), CF(x, 1.22, 0), c.band, Enum.Material.Metal)
		add(lid, V(0.45, 0.9, 3.34), CF(x, 2.8, 0), c.band, Enum.Material.Metal)
	end
	add(m, V(4.1, 0.3, 3.1), CF(0, 0.15, 0), c.band, Enum.Material.Metal)
	add(lid, V(0.9, 1, 0.3), CF(0, 2.6, -1.65), c.band, Enum.Material.Metal)
	add(lid, V(0.4, 0.4, 0.34), CF(0, 2.5, -1.67), id == "king" and Color3.fromRGB(255, 70, 160) or Color3.fromRGB(255, 220, 110), Enum.Material.Neon).Name = "Gem"
	add(m, V(3.9, 0.14, 2.9), CF(0, 2.42, 0), Color3.fromRGB(255, 236, 170), Enum.Material.Neon).Name = "Shine"
	if id == "king" then for i = -2, 2 do add(lid, V(0.4, 0.8 + (2 - math.abs(i)) * 0.25, 0.4), CF(i * 0.8, 3.5, 0), c.band, Enum.Material.Metal) end end
	lid.Parent = m
	lid.WorldPivot = CF(0, 2.45, 1.5) -- the hinge
	m.WorldPivot = CF(0, 0, 0)
	return m
end
return F
