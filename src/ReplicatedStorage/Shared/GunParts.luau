-- Cuts the moving pieces out of each one-piece gun when the game starts, so a reload takes out the gun's own magazine.
-- Studio can't save cut meshes in the place file, which is why this runs in the game, once per player.
-- A gun whose model already has parts named mag, slide, pump, drum or round1 to round6 is used as it is.
-- If a W_ model is replaced, keep its pieces unjoined and check that the rule here still finds them. A gun that can't be cut stays in one piece.
local G = game:GetService("GeometryService")
local RS = game:GetService("ReplicatedStorage")
local Parts = { ready = {} }
-- Which loose piece belongs to what. c: middle, s: size, both before scaling and measured from the grip, barrel toward -Z.
local rules = {
	W_HUSKER = function(c, s)
		if c.Y - s.Y / 2 < -0.45 and c.Z < -0.5 then return "mag" end
		if math.abs(c.X) > 0.12 and math.abs(c.Y - 0.46) < 0.03 and c.Z < -0.7 then return "slide" end
	end,
	W_SUNLANCE = function(c, s)
		if c.Y - s.Y / 2 < -0.5 and c.Z < -0.5 then return "mag" end
		if math.abs(c.X) > 0.12 and math.abs(c.Y - 0.47) < 0.03 and c.Z < -0.6 and c.Z > -0.8 and s.Z < 0.3 then return "slide" end
	end,
	W_LONGSTALK = function(c) if math.abs(c.Z + 0.689) < 0.03 and math.abs(c.Y - 0.033) < 0.03 then return "mag" end end,
	W_POPPER = function(c, s)
		if c.Y < -0.33 and s.Z > 0.3 then return "mag" end
		if c.Y > 0.42 then return "slide" end
	end,
	W_HARROW = function(c, s) if c.Z < -1.2 and c.Z > -2.2 and c.Y < 0.15 and s.Z < 1.1 then return "pump" end end,
	W_GOURD = function(c, s)
		if s.X > 1 then return "drum" end
		if math.abs(s.X - 0.366) < 0.02 and math.abs(s.Y - 0.366) < 0.02 or math.abs(s.X - 0.258) < 0.01 and s.Z < 0.02 then
			return "round" .. (math.floor(math.atan2(c.Y - 0.167, c.X) / math.rad(60)) % 6 + 1)
		end
	end,
}
local function cut(name: string)
	local model = RS.Assets:WaitForChild(name):Clone()
	local source = model:FindFirstChildWhichIsA("MeshPart", true)
	local scale, pivot = model:GetScale(), model:GetPivot()
	local far = Instance.new("Part")
	far.Size, far.CFrame = Vector3.one * 0.1, source.CFrame * CFrame.new(8, 0, 0)
	local groups, boxes = {}, {}
	-- subtracting something out of reach changes nothing, but hands back every loose piece on its own
	for _, p in G:SubtractAsync(source, { far }, { SplitApart = true }) do
		local c, s = pivot:PointToObjectSpace(p.ExtentsCFrame.Position) / scale, p.Size / scale
		local g = rules[name](c, s) or "body"
		groups[g] = groups[g] or {}
		table.insert(groups[g], p)
		if s.Z > 0.03 then
			local b = boxes[g]
			boxes[g] = b and { b[1]:Min(c - s / 2), b[2]:Max(c + s / 2) } or { c - s / 2, c + s / 2 }
		end
	end
	for g, list in groups do
		local first = table.remove(list, 1)
		local whole = #list > 0 and G:UnionAsync(first, list, { SplitApart = false })[1] or first
		whole.Name, whole.Color, whole.Material, whole.TextureID, whole.Anchored = g, source.Color, source.Material, source.TextureID, true
		-- where the piece sits and how big it is, measured from the grip
		whole:SetAttribute("At", (boxes[g][1] + boxes[g][2]) / 2 * scale)
		whole:SetAttribute("Box", (boxes[g][2] - boxes[g][1]) * scale)
		whole.Parent = source.Parent
	end
	source:Destroy()
	model:PivotTo(pivot)
	return model
end
function Parts.start(done: (string) -> ())
	for name in rules do
		task.spawn(function()
			local ok, model = pcall(cut, name)
			if not ok then return warn("Could not cut " .. name .. " into pieces: " .. tostring(model)) end
			Parts.ready[name] = model
			done(name)
		end)
	end
end
-- The cut gun when there is one, otherwise the plain model.
function Parts.clone(name: string)
	return (Parts.ready[name] or RS.Assets[name]):Clone()
end
return Parts
