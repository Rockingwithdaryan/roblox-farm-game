-- Editor helper: puts the barrier posts along the inside of the hedge, in Farm.BarrierPosts. Run alone:
-- require(game.ServerStorage.Tools.Posts:Clone()).build()
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local P = {}
function P.build()
	local farm = workspace.Farm
	if farm:FindFirstChild("BarrierPosts") then farm.BarrierPosts:Destroy() end
	local all = Instance.new("Folder")
	all.Name = "BarrierPosts"
	local skipped = 0
	local function post(at: Vector3)
		local cf = CFrame.lookAlong(at + Vector3.new(0, C.Ground, 0), -at)
		local rules = OverlapParams.new()
		rules.FilterDescendantsInstances, rules.FilterType = { workspace.Terrain, farm.Hedge }, Enum.RaycastFilterType.Exclude
		for _, q in workspace:GetPartBoundsInBox(cf * CFrame.new(0, 7, 0), Vector3.new(5, 10, 5), rules) do if q.CanCollide then skipped += 1 return end end
		local m = RS.Assets.BARRIER_POST:Clone()
		m:PivotTo(cf)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Enabled = Color3.fromRGB(255, 120, 200), 26, 1.6, false
		l.Parent = m:FindFirstChildWhichIsA("BasePart", true)
		m.Parent = all
	end
	for _, g in C.Gates do
		local side = Vector3.new(-g.dir.Z, 0, g.dir.X)
		for _, s in { -21, 21 } do post(g.dir * (C.WallRadius - 9) + side * s) end
	end
	for i = 0, 15 do
		local a = (i + 0.5) / 16 * math.pi * 2
		post(Vector3.new(math.cos(a), 0, math.sin(a)) * (C.WallRadius - 9))
	end
	all.Parent = farm
	return #all:GetChildren(), skipped
end
return P
