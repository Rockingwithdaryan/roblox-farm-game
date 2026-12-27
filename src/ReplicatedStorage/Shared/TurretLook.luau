-- Picks the model for a turret and dresses mixed ones in their tier's glow.
-- A mixed turret uses Assets.TR_<CROP> when it exists, and the normal T_<CROP> model until then.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Look = {}

function Look.key(id: string): string
	local d = C.turret(id)
	local rare = "TR_" .. d.crop:upper()
	return d.mix and RS.Assets:FindFirstChild(rare) and rare or "T_" .. d.crop:upper()
end

-- Returns a fresh model and its size. The size leaves out the glow.
function Look.make(id: string): (Model, Vector3)
	local d = C.turret(id)
	local m = RS.Assets[Look.key(id)]:Clone()
	if d.mix then m:ScaleTo(m:GetScale() * d.tier.size) end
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
	ring("PowerRing", wide * 0.5, 0.08, d.glow, 0.25)
	local at = Instance.new("Attachment")
	at.CFrame = CFrame.Angles(0, 0, math.rad(-90))
	at.Parent = rim
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Parent = d.tier.color, 8 + d.tierIndex, 0.2 + d.tierIndex * 0.12, at
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", 0.8
	e.Color = ColorSequence.new(d.glow, d.tier.color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35 + d.tierIndex * 0.08), NumberSequenceKeypoint.new(1, 0) })
	e.Rate, e.Lifetime, e.Speed = 3 + d.tierIndex * 3, NumberRange.new(1, 1.8), NumberRange.new(2, 4)
	e.EmissionDirection, e.SpreadAngle, e.Parent = Enum.NormalId.Right, Vector2.new(35, 35), rim
	return m, size
end

return Look
