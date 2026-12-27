-- Daytime tools: working the soil, and placing turrets and decorations.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Look = require(RS.Shared.TurretLook)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Fx = require(script.Parent.Fx)

local Day = {}
local actions = Kit.Inputs:WaitForChild("Day")
local ghost, placing, yaw = nil, nil, 0
local gesture = { t = -9, kind = "till" }
local busy, lastPlot = false, nil
local pickParams = RaycastParams.new()
pickParams.FilterType = Enum.RaycastFilterType.Include

local function pointer(): Vector2
	if UIS.PreferredInput == Enum.PreferredInput.Gamepad then return workspace.CurrentCamera.ViewportSize / 2 end
	return UIS:GetMouseLocation()
end
local function cast(list, at: Vector2?)
	local p = at or pointer()
	local ray = workspace.CurrentCamera:ViewportPointToRay(p.X, p.Y)
	pickParams.FilterDescendantsInstances = list
	return workspace:Raycast(ray.Origin, ray.Direction * 400, pickParams)
end

local outline = Instance.new("SelectionBox")
outline.LineThickness, outline.SurfaceTransparency = 0.05, 0.85
outline.Parent = workspace

local function plotAt(at: Vector2?)
	local r = cast({ workspace.Farm.Plots, workspace.Terrain }, at)
	local part = r and r.Instance
	if part and part.Parent == workspace.Farm.Plots then return part end
	-- clicking a plant counts as clicking its soil
	while part and part.Parent do
		if part.Parent == workspace.Farm.Plots then return part end
		part = part.Parent
	end
	return nil
end

local effects = {
	till = function(p) Fx.burst(p, Color3.fromRGB(116, 78, 50), 8, 16, 0.6) Kit.sound("dig", p) end,
	plant = function(p) Fx.burst(p, Color3.fromRGB(230, 210, 150), 5, 10, 0.25) Kit.sound("pop", p, 0.8) end,
	water = function(p)
		for i = 1, 8 do task.delay(i * 0.03, function() Fx.burst(p + Vector3.new(0, 3, 0), Color3.fromRGB(110, 190, 240), 1, 8, 0.3) end) end
		Kit.sound("water", p)
	end,
	harvest = function(p) Fx.burst(p + Vector3.new(0, 1, 0), Color3.fromRGB(130, 200, 90), 8, 20, 0.45) Kit.sound("pop", p, 1.3) end,
}

local function work(plot)
	if busy or not plot then return end
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if (root.Position - plot.Position).Magnitude > 25 then return Hud.toast("Walk a little closer") end
	busy = true
	lastPlot = plot
	local ok, what = Kit.call("plot", plot.Name, Hud.seed)
	busy = false
	if ok then
		gesture.t, gesture.kind = os.clock(), what
		Hud.did(what)
		effects[what](plot.Position + Vector3.new(0, 0.5, 0))
	elseif what then
		Hud.toast(what)
	end
end

-- PLACEMENT ------------------------------------------------------------------
function Day.stop()
	if ghost then ghost.model:Destroy() ghost = nil end
	placing = nil
	Kit.gui:SetAttribute("Placing",false)
end
function Day.placing(): boolean return placing ~= nil end
function Day.place(kind: string, id: string)
	Day.stop()
	if Kit.night() then return Hud.toast("You can only build in the day", "bad") end
	Kit.draw(false)
	local model, size
	if kind == "turret" then
		model, size = Look.make(id)
	else
		model = Kit.Assets["D_" .. id:upper()]:Clone()
		size = select(2, model:GetBoundingBox())
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.Transparency = true, false, false, math.max(d.Transparency, 0.35) end
	end
	local glow = Instance.new("Highlight")
	glow.FillTransparency, glow.Parent = 0.55, model
	local range
	if kind == "turret" then
		local r = C.turret(id).range
		range = Fx.part(Vector3.new(0.15, r * 2, r * 2), CFrame.new(), Kit.color.gold, Enum.Material.ForceField, Enum.PartType.Cylinder)
		range.Parent = model
	end
	model.Parent = workspace
	ghost = { model = model, size = size, glow = glow, range = range }
	placing = { kind = kind, id = id }
	Kit.gui:SetAttribute("Placing",true)
	Hud.toast(UIS.PreferredInput == Enum.PreferredInput.Touch and "Tap the ground to place it" or "Click to place, R to turn, X to stop")
end
-- Where the held item would go: position, turn, and whether it fits there.
local function target(at: Vector2?)
	local decor = placing.kind == "decor"
	local r = cast(decor and { workspace.Terrain, workspace.Farm.House } or { workspace.Terrain }, at)
	if not r then return nil end
	local east, pos, turn = Kit.State:GetAttribute("EastOpen"), r.Position, yaw
	if not decor then return pos, turn, C.canPlace(pos, east) end
	if C.Decor[placing.id].wall then
		local n = r.Normal
		if math.abs(n.Y) > 0.3 then return pos, turn, false end
		pos += n * ghost.size.Z / 2
		turn = math.atan2(-n.X, -n.Z)
	end
	return pos, turn, C.canDecorate(placing.id, pos, east, Kit.State:GetAttribute("HouseLevel"))
end
local function confirm(at: Vector2?)
	if busy then return end
	local pos, turn = target(at)
	if not pos then return end
	busy = true
	local ok, why = Kit.call("place", placing.kind, placing.id, pos, turn)
	busy = false
	if why then Hud.toast(why, ok and "good" or "bad") end
	if ok then
		Hud.did("place_" .. placing.kind)
		Kit.sound("thud", pos)
		Fx.ring(pos + Vector3.new(0, 0.4, 0), 6, Kit.color.good, 0.5)
		local more
		if placing and placing.id:match("^mix_") then more = Kit.count(placing.id) > 1
		elseif placing and placing.kind == "turret" then more = Kit.count(placing.id) - C.Turrets[placing.id].need >= C.Turrets[placing.id].need
		elseif placing then more = Kit.count("decor_" .. placing.id) > 1 end
		if not more then Day.stop() end
	end
end

-- A tool swing layered on top of the normal character animation.
local poses = {
	till = function(t) return -150 + 200 * math.clamp((t - 0.3) / 0.35, 0, 1), 0 end,
	water = function(t) return -75 + math.sin(t * 9) * 6, 20 end,
	plant = function(t) return -40 - math.sin(t * math.pi) * 30, 0 end,
	harvest = function(t) return -30 - t * 90, 0 end,
}
local function animate()
	local t = (os.clock() - gesture.t) / 0.5
	if t >= 1 then return end
	local char = Kit.player.Character
	local joint = char and char:FindFirstChild("RightShoulder", true)
	if not joint then return end
	local pitch, roll = poses[gesture.kind](t)
	local weight = math.min(1, t * 8, (1 - t) * 6)
	joint.Transform = joint.Transform:Lerp(CFrame.Angles(math.rad(-pitch), 0, math.rad(roll)), weight)
end

function Day.start()
	actions.Use.Pressed:Connect(function()
		if Kit.armed() or Kit.overUi(UIS:GetMouseLocation()) then return end
		if placing then confirm() else work(plotAt()) end
	end)
	actions.Rotate.Pressed:Connect(function() yaw += math.rad(45) end)
	actions.Cancel.Pressed:Connect(Day.stop)
	UIS.TouchTapInWorld:Connect(function(pos, used)
		if used or Kit.armed() then return end
		if placing then confirm(pos) else work(plotAt(pos)) end
	end)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(Day.stop)
	Kit.armedChanged.Event:Connect(function() if Kit.drawn then Day.stop() end end)
	RunService.PreSimulation:Connect(animate)
	local plots = workspace.Farm:WaitForChild("Plots")
	local nextSweep = 0
	RunService.PreRender:Connect(function()
		if Kit.armed() then outline.Adornee = nil return end
		if ghost then
			outline.Adornee = nil
			local pos, turn, ok = target()
			if pos then
				local wall = placing.kind == "decor" and C.Decor[placing.id].wall
				ghost.model:PivotTo(CFrame.new(pos + Vector3.new(0, wall and 0 or ghost.size.Y / 2, 0)) * CFrame.Angles(0, turn, 0))
				if ghost.range then ghost.range.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)) end
				ghost.glow.FillColor = ok and Kit.color.good or Kit.color.bad
			end
			return
		end
		local plot = plots.Parent and UIS.PreferredInput ~= Enum.PreferredInput.Touch and plotAt() or nil
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local near = plot and root and (root.Position - plot.Position).Magnitude < 25
		outline.Adornee = near and plot or nil
		if near then
			local c = plot:GetAttribute("Ripe") and Kit.color.gold or (plot:GetAttribute("Crop") and not plot:GetAttribute("Wet")) and Color3.fromRGB(110, 190, 240) or Kit.color.text
			outline.Color3, outline.SurfaceColor3 = c, c
			-- hold and sweep to work a whole row
			if actions.Use:GetState() and plot ~= lastPlot and os.clock() > nextSweep and not Kit.overUi(UIS:GetMouseLocation()) then
				nextSweep = os.clock() + 0.08
				task.spawn(work, plot)
			end
		end
	end)
end

return Day
