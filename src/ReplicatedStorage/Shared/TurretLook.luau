-- Picks the model for a turret and dresses mixed ones in their tier's glow.
-- A mixed turret uses Assets.TR_<CROP> when it exists, and the normal T_<CROP> model until then.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Look = {}

function Look.key(id: string): string
	local d = C.turret(id)
	if d.wild then return "B_" .. d.wild end
	local special = d.mix and C.bloom(id)
	if special and RS.Assets:FindFirstChild(special[1]) then return special[1] end
	local rare = "TR_" .. d.crop:upper()
	if d.shot and not d.essence then return "T_" .. d.body:upper() end
	return d.mix and RS.Assets:FindFirstChild(rare) and rare or "T_" .. d.crop:upper()
end

-- Returns a fresh model and its size. The size leaves out the glow.
function Look.make(id: string): (Model, Vector3)
	local d = C.turret(id)
	local m = RS.Assets[Look.key(id)]:Clone()
	-- the Wildbloom models are small, so they grow a little more
	m:ScaleTo(m:GetScale() * C.TurretSize * (d.wild and 1.15 or d.mix and d.tier.size or 1))
	if d.mix then
		for _, petal in m:GetDescendants() do
			if petal.Name == "CrownLeaf" then
				petal.Color = d.tier.color:Lerp(d.glow, 0.32)
				petal.Size *= Vector3.new(0.74 + d.tierIndex * 0.11, 1, 1)
			elseif petal.Name == "Dew" then
				petal.Color = d.tier.color
				petal.Transparency = d.tierIndex < 2 and 1 or 0
				petal.Size *= 0.65 + d.tierIndex * 0.14
			end
		end
	end
	local box, size = m:GetBoundingBox()
	if not m:GetAttribute("KeepPivot") then m.WorldPivot = box end
	if not d.mix then return m, size end
	-- a mix carries what it shoots: one on each side of its head
	local top = d.shot and m:FindFirstChild("head")
	local crop = top and RS.Assets:FindFirstChild("C_" .. d.shot:upper())
	if crop then
		local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, p in top:GetDescendants() do
			if p:IsA("BasePart") then
				local cf = m:GetPivot():ToObjectSpace(p.CFrame)
				local e = (cf.RightVector * p.Size.X / 2):Abs() + (cf.UpVector * p.Size.Y / 2):Abs() + (cf.LookVector * p.Size.Z / 2):Abs()
				lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
			end
		end
		local mid = (lo + hi) / 2
		for _, s in { -1, 1 } do
			local c = crop:Clone()
			local _, big = c:GetBoundingBox()
			c:ScaleTo(c:GetScale() * 2.3 / math.max(big.X, big.Y, big.Z))
			local at, now = c:GetBoundingBox()
			c.WorldPivot = at
			c:PivotTo(m:GetPivot() * CFrame.new(mid.X + s * ((hi.X - lo.X) / 2 + now.X * 0.3), mid.Y - 0.3, mid.Z + 0.3) * CFrame.Angles(0, 0, math.rad(-18 * s)))
			for _, p in c:GetDescendants() do
				if p:IsA("BasePart") then
					p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Gear", true, false, false, false, false
					p.Parent = top
				end
			end
			c:Destroy()
		end
	end
	local foot = m:GetPivot() * CFrame.new(0, 0.25 - size.Y / 2, 0)
	local wide = math.min(size.X, size.Z)
	local function ring(name, r, y, color, clear)
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size = name, Enum.PartType.Cylinder, Vector3.new(0.3, r * 2, r * 2)
		p.CFrame = foot * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90))
		p.Color, p.Material, p.Transparency = color, Enum.Material.Neon, clear
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = m
		return p
	end
	local rim = ring("TierRing", wide * 0.62, -0.05, d.tier.color, 0.1)
	local core = ring("PowerRing", wide * 0.5, 0.08, d.glow, 0.25)
	if d.wild then rim.Transparency, core.Transparency = 0.85, 0.94 end
	if d.tier.rainbow then
		core:SetAttribute("Hue", 0.4)
		rim:AddTag("Rainbow")
		core:AddTag("Rainbow")
		for _, petal in m:GetDescendants() do if petal.Name == "CrownLeaf" or petal.Name == "Dew" then petal:AddTag("Rainbow") end end
	end
	local at = Instance.new("Attachment")
	at.CFrame = CFrame.Angles(0, 0, math.rad(-90))
	at.Parent = rim
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = d.tier.color, 8 + d.tierIndex, d.wild and 0.35 or 0.2 + d.tierIndex * 0.12, at
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", 0.8
	e.Color = ColorSequence.new(d.glow, d.tier.color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 + d.tierIndex * 0.08), NumberSequenceKeypoint.new(1, 0) })
	e.Rate, e.Lifetime, e.Speed = d.wild and 3 or 3 + d.tierIndex * 3, NumberRange.new(1, 1.8), NumberRange.new(2, 4)
	e.EmissionDirection, e.SpreadAngle, e.Parent = Enum.NormalId.Right, Vector2.new(35, 35), rim
	return m, size
end

-- UPGRADES ------------------------------------------------------------------
-- Bolts salvaged armor and guns onto a turret for each level above 1. Safe to call again after an upgrade.
local M = Enum.Material
local IRON, RUST, OLIVE, YELLOW, BLACK = Color3.fromRGB(84, 86, 90), Color3.fromRGB(134, 80, 52), Color3.fromRGB(96, 100, 68), Color3.fromRGB(226, 176, 52), Color3.fromRGB(38, 38, 42)
function Look.gear(m: Model, id: string, level: number)
	if C.Wild[id] then return end
	local done = m:GetAttribute("Gear") or 1
	local head, base = m:FindFirstChild("head"), m:FindFirstChild("base")
	if level <= done or not head or not base then return end
	m:SetAttribute("Gear", level)
	local pivot = m:GetPivot()
	local glow = C.turret(id).glow or C.Crops[C.turret(id).crop].color
	-- the size of a group, measured along the turret's own axes
	local function bounds(group)
		local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
		for _, d in group:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "Gear" then
				local cf = pivot:ToObjectSpace(d.CFrame)
				local x, y, z = cf.RightVector * d.Size.X / 2, cf.UpVector * d.Size.Y / 2, cf.LookVector * d.Size.Z / 2
				local e = x:Abs() + y:Abs() + z:Abs()
				lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
			end
		end
		return (lo + hi) / 2, hi - lo
	end
	local function add(group, shape, size, cf, color, mat)
		local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
		if shape and shape ~= "Wedge" then p.Shape = Enum.PartType[shape] end
		p.Name, p.Size, p.CFrame, p.Color, p.Material = "Gear", size, pivot * cf, color, mat or M.Metal
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, mat ~= M.Neon
		p.Parent = group
		return p
	end
	local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
	local side, along = A(0, 0, math.rad(90)), A(0, math.rad(90), 0) -- turns a cylinder upright, or along the barrel
	local bc, bs = bounds(base)
	local hc, hs = bounds(head)
	local foot = CF(bc.X, bc.Y - bs.Y / 2, bc.Z)
	local r = math.clamp(math.min(bs.X, bs.Z) / 2, 1.3, 4.4)
	local k = math.clamp(hs.X / 4, 0.7, 1.9)
	if done < 2 then
		-- Mk II: an iron collar, armor plates and a gun on each side
		add(base, "Cylinder", V(0.5, r * 2.3, r * 2.3), foot * CF(0, 0.3, 0) * side, IRON, M.DiamondPlate)
		add(base, "Cylinder", V(0.3, r * 2.45, r * 2.45), foot * CF(0, 0.12, 0) * side, RUST, M.CorrodedMetal)
		for i = 0, 3 do
			local at = foot * A(0, math.rad(45 + i * 90), 0) * CF(0, 1.15, -r * 1.12) * A(math.rad(14), 0, 0)
			add(base, nil, V(r * 0.95, 1.7, 0.2), at, i % 2 == 0 and OLIVE or RUST, i % 2 == 0 and M.Metal or M.CorrodedMetal)
			add(base, nil, V(r * 0.95, 0.22, 0.24), at * CF(0, 0.6, 0), YELLOW)
			for _, x in { -0.36, 0.36 } do add(base, "Ball", V(0.2, 0.2, 0.2), at * CF(x * r, -0.5, -0.12), BLACK) end
		end
		for _, s in { -1, 1 } do
			local at = CF(hc.X + s * (hs.X / 2 + 0.2 * k), hc.Y - hs.Y * 0.16, hc.Z - hs.Z * 0.1)
			add(head, nil, V(0.62, 0.72, 1.7) * k, at * CF(0, 0, 0.3 * k), OLIVE)
			add(head, nil, V(0.68, 0.16, 1.2) * k, at * CF(0, 0.42 * k, 0.3 * k), BLACK)
			add(head, "Cylinder", V(2.1, 0.32, 0.32) * k, at * CF(0, 0.04 * k, -1.4 * k) * along, IRON)
			add(head, "Cylinder", V(0.5, 0.5, 0.5) * k, at * CF(0, 0.04 * k, -2.3 * k) * along, BLACK)
			add(head, nil, V(0.5, 0.9, 0.7) * k, at * CF(s * 0.1 * k, -0.7 * k, 0.4 * k), RUST, M.CorrodedMetal)
		end
	end
	if level >= 3 and done < 3 then
		-- Mk III: spikes, a power ring and cells, a second pair of barrels, an optic and an antenna
		add(base, "Cylinder", V(0.22, r * 2.36, r * 2.36), foot * CF(0, 0.66, 0) * side, glow, M.Neon)
		add(base, "Cylinder", V(0.24, r * 2.16, r * 2.16), foot * CF(0, 0.7, 0) * side, IRON, M.DiamondPlate)
		for i = 0, 7 do
			local at = foot * A(0, math.rad(22.5 + i * 45), 0) * CF(0, 0.4, -r * 1.42)
			add(base, "Wedge", V(0.4, 0.5, 1.3), at, IRON, M.DiamondPlate)
		end
		for _, x in { -0.5, 0.5 } do
			add(base, "Cylinder", V(1.5, 0.6, 0.6), foot * CF(x, 1.3, r * 1.3) * side, BLACK)
			add(base, "Cylinder", V(0.5, 0.64, 0.64), foot * CF(x, 1.4, r * 1.3) * side, glow, M.Neon)
		end
		for _, s in { -1, 1 } do
			local at = CF(hc.X + s * (hs.X / 2 + 0.2 * k), hc.Y - hs.Y * 0.16, hc.Z - hs.Z * 0.1)
			add(head, "Cylinder", V(2.4, 0.3, 0.3) * k, at * CF(s * 0.44 * k, 0.04 * k, -1.5 * k) * along, IRON)
			add(head, "Cylinder", V(0.5, 0.5, 0.5) * k, at * CF(s * 0.44 * k, 0.04 * k, -2.6 * k) * along, BLACK)
			add(head, "Cylinder", V(0.14, 0.36, 0.36) * k, at * CF(s * 0.44 * k, 0.04 * k, -2.88 * k) * along, glow, M.Neon)
			add(head, "Cylinder", V(0.14, 0.36, 0.36) * k, at * CF(0, 0.04 * k, -2.58 * k) * along, glow, M.Neon)
			add(head, nil, V(0.24, 1.7, 2.1) * k, at * CF(s * 0.78 * k, 0.4 * k, 0.4 * k) * A(0, 0, math.rad(s * 14)), RUST, M.DiamondPlate)
			add(head, nil, V(0.28, 0.2, 2.1) * k, at * CF(s * 0.62 * k, 1.16 * k, 0.4 * k) * A(0, 0, math.rad(s * 14)), YELLOW)
		end
		local top = CF(hc.X, hc.Y + hs.Y / 2, hc.Z)
		add(head, nil, V(0.7, 0.5, 1.3) * k, top * CF(0, 0.1 * k, 0), BLACK)
		add(head, "Cylinder", V(0.16, 0.36, 0.36) * k, top * CF(0, 0.1 * k, -0.7 * k) * along, Color3.fromRGB(255, 60, 50), M.Neon)
		add(head, "Cylinder", V(2.6, 0.12, 0.12) * k, top * CF(0.5 * k, 1.2 * k, 0.7 * k) * side, IRON)
		add(head, "Ball", V(0.3, 0.3, 0.3) * k, top * CF(0.5 * k, 2.5 * k, 0.7 * k), Color3.fromRGB(255, 60, 50), M.Neon)
	end
	local GOLD = Color3.fromRGB(240, 184, 70)
	if level >= 4 and done < 4 then
		-- Mk IV: a gold collar, four braced pylons with lamps, and gold trim on the armor
		add(base, "Cylinder", V(0.34, r * 2.7, r * 2.7), foot * CF(0, 0.2, 0) * side, GOLD, M.Metal)
		for i = 0, 3 do
			local at = foot * A(0, math.rad(i * 90), 0) * CF(0, 0, -r * 1.5)
			add(base, nil, V(0.5, 2.6, 0.5), at * CF(0, 1.3, 0) * A(math.rad(-10), 0, 0), IRON, M.DiamondPlate)
			add(base, nil, V(0.62, 0.3, 0.62), at * CF(0, 2.6, 0.22), GOLD)
			add(base, "Ball", V(0.6, 0.6, 0.6), at * CF(0, 3, 0.26), glow, M.Neon)
		end
		for _, s in { -1, 1 } do add(head, nil, V(0.2, 0.3, 2.3) * k, CF(hc.X + s * (hs.X / 2 + 1.05 * k), hc.Y + hs.Y * 0.1, hc.Z), GOLD) end
	end
	if level >= 5 and done < 5 then
		-- Mk V: a floating halo of power and a crown
		for i = 0, 11 do
			local at = CF(hc.X, hc.Y + hs.Y / 2 + 1.7 * k, hc.Z) * A(0, math.rad(i * 30), 0) * CF(0, 0, -math.max(hs.X, 2.4) * 0.55)
			add(head, nil, V(0.75 * k, 0.16, 0.2), at, glow, M.Neon)
			if i % 2 == 0 then add(head, "Wedge", V(0.3, 0.9, 0.35) * k, at * CF(0, 0.45 * k, 0), GOLD) end
		end
		add(base, "Cylinder", V(0.16, r * 3.1, r * 3.1), foot * CF(0, 0.08, 0) * side, glow:Lerp(BLACK, 0.45), M.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = glow, 16, 1.6, add(head, "Ball", V(0.5, 0.5, 0.5) * k, CF(hc.X, hc.Y + hs.Y / 2 + 1.7 * k, hc.Z), glow, M.Neon)
	end
end

return Look
