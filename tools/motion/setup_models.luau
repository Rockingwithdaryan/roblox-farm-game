-- Run once from Studio's command bar, in Edit mode, after importing the five GLB files anywhere into the Workspace (or Assets).
-- Puts every piece at its modeled size and place, names it, turns the front to -Z, puts the pivot on the grip and moves the model to Assets.
-- It prints one line for each model. It can be run again.
local V, CF = Vector3.new, CFrame.new
local Assets = game:GetService("ReplicatedStorage").Assets
-- The importer may turn a mesh half round. The script works that out from the vertices. If it can't, or a model still points backward, set true or false here.
local TURNED: { [string]: boolean } = {}
-- lean: on which side of its middle most of the first piece's vertices lie when the front is -Z
local LIST = {
	W_KATANA = { pivot = V(0, 0.33, 0.55), left = V(0, 0, 0.8), lean = 1, parts = { body = { V(0, 0.5426, -1.735), V(0.6424, 1.1339, 7.43) } } },
	W_BROADSWORD = { pivot = V(0, 0.33, 0.65), left = V(0, 0, 0.72), lean = 1, parts = { body = { V(0, 0.32, -1.8), V(0.36, 2.0049, 7.6) } } },
	W_BATTLEAXE = { pivot = V(0, 0.33, 0.65), left = V(0, 0, 0.85), lean = -1, parts = { body = { V(0, 0.195, -0.3268), V(0.598, 2.25, 4.6265) } } },
	W_HEDGEFANG = { pivot = V(0.9, 0, 0.05), off = V(-1.8, 0, 0), lean = 1, parts = { right = { V(0.9, -0.0725, -0.8291), V(0.6106, 1.5897, 3.261) } } },
	W_BACKFIRE = { pivot = V(0.9, 0, 0.3), off = V(-1.8, 0, 0), lean = -1, parts = {
		right = { V(1.1377, 0.3939, 0.1671), V(1.7955, 2.0478, 2.3341) },
		right_glow = { V(1.2032, 0.458, 0.1944), V(1.5263, 1.8359, 2.3688) },
		right_piston = { V(0.9, 0, -1.31), V(1.1, 1.1, 1.02) },
	} },
}
local function turned(name: string, part: MeshPart, lean: number): boolean
	if TURNED[name] ~= nil then return TURNED[name] end
	local ok, back = pcall(function()
		local mesh = game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(part.MeshId))
		local low, high, sum, n = math.huge, -math.huge, 0, 0
		for _, id in mesh:GetVertices() do
			local z = mesh:GetPosition(id).Z
			low, high, sum, n = math.min(low, z), math.max(high, z), sum + z, n + 1
		end
		mesh:Destroy()
		return (sum / n - (low + high) / 2) * lean < 0
	end)
	if not ok then warn(name .. ": can't read the mesh, so check which way it points: " .. tostring(back)) return false end
	return back
end
for name, q in LIST do
	-- what was imported comes before an older copy in Assets
	local from = workspace:FindFirstChild(name, true) or Assets:FindFirstChild(name)
	if not from then warn(name .. " isn't here") continue end
	-- the left piece is the right one mirrored
	for part, at in table.clone(q.parts) do
		if part:find("^right") then q.parts[(part:gsub("^right", "left"))] = { at[1] * V(-1, 1, 1), at[2] } end
	end
	local found, n, want = {}, 0, 0
	for _ in q.parts do want += 1 end
	for _, p in from:GetDescendants() do
		local key = p:IsA("MeshPart") and p.Name:gsub("^" .. name .. "_", "")
		if key and q.parts[key] and not found[key] then found[key] = p n += 1 end
	end
	if n ~= want then warn(name .. ": found " .. n .. " of " .. want .. " pieces. Left as it was") continue end
	local flip = turned(name, found.body or found.right, q.lean)
	local m = Instance.new("Model")
	for key, p in found do
		for _, d in p:GetDescendants() do if d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy() end end
		p.Name, p.Size = key, q.parts[key][2]
		p.CFrame = CF(q.parts[key][1]) * (flip and CFrame.Angles(0, math.pi, 0) or CFrame.identity)
		p.PivotOffset = CFrame.identity
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		if key:find("glow") then p.Material = Enum.Material.Neon end
		p.Parent = m
	end
	m.Name, m.PrimaryPart, m.WorldPivot = name, nil, CF(q.pivot)
	m:SetAttribute("KeepPivot", true)
	m:SetAttribute("Left", q.left)
	m:SetAttribute("Off", q.off)
	from:Destroy()
	local old = Assets:FindFirstChild(name)
	if old then old:Destroy() end
	m.Parent = Assets
	print(name .. " is ready" .. (flip and ", turned to face the front" or ""))
end
