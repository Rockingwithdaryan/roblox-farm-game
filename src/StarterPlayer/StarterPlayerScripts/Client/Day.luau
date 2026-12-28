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
local dragging = false -- the mouse is held while a spot is being chosen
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
	return workspace:Raycast(ray.Origin, ray.Direction * 1000, pickParams)
end
-- the planted turret under the pointer, for build mode
function Day.turretAt(at: Vector2?): Model?
	local r = cast({ workspace.Turrets }, at)
	local o = r and r.Instance
	while o and o.Parent ~= workspace.Turrets do o = o.Parent end
	if o then return o end
	-- a near miss counts too: the closest one to the spot on the ground
	local g = cast({ workspace.Terrain }, at)
	local best, near = nil, 7.5
	if g then
		for _, m in workspace.Turrets:GetChildren() do
			local d = (m:GetPivot().Position - g.Position) * Vector3.new(1, 0, 1)
			if d.Magnitude < near then best, near = m, d.Magnitude end
		end
	end
	return best
end
function Day.touched(at: Vector2?): boolean return false end -- set by Build
function Day.changed() end -- set by Build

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

-- what the soil under the pointer needs, in words
local function describe(plot): string
	local crop = plot:GetAttribute("Crop")
	local click = UIS.PreferredInput == Enum.PreferredInput.Touch and "Tap" or "Click"
	if not crop then
		if plot:GetAttribute("State") == "wild" then return click .. " to dig" end
		if Hud.can then return "Empty. Pick a seed to plant here" end
		return click .. " to plant " .. C.Crops[Hud.seed].name:lower()
	end
	local name = C.Crops[crop].name
	if plot:GetAttribute("Ripe") then return name .. " is ripe! " .. click .. " to harvest" end
	if not plot:GetAttribute("Wet") then return name .. " is thirsty. " .. (Hud.can and "Hold to water" or "Use the watering can (Q)") end
	if plot:GetAttribute("Quick") then return name .. ": ripe in about a minute" end
	local left = plot:GetAttribute("Left") or 1
	return name .. (left <= 1 and ": ripe tomorrow morning" or ": ripe in " .. left .. " days")
end
local tag = Kit.make("BillboardGui", { Size = UDim2.fromOffset(280, 30), StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0), AlwaysOnTop = true, Enabled = false, ResetOnSpawn = false, Parent = Kit.player:WaitForChild("PlayerGui") })
local tagText = Kit.make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 17, Outline = 2, Parent = tag })

-- drops float over thirsty crops nearby
local drops = {}
local function thirst()
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	local n = 0
	if root and not Kit.armed() and not Kit.hub() then
		for _, p in workspace.Farm.Plots:GetChildren() do
			if n < 60 and p:GetAttribute("Crop") and not p:GetAttribute("Wet") and not p:GetAttribute("Ripe") and (p.Position - root.Position).Magnitude < 60 then
				n += 1
				local d = drops[n]
				if not d then
					d = Kit.make("BillboardGui", { Size = UDim2.fromScale(2, 2), StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0), LightInfluence = 0, ResetOnSpawn = false, Parent = Kit.player.PlayerGui })
					Kit.picture("icon_water", { Size = UDim2.fromScale(1, 1), Parent = d })
					drops[n] = d
				end
				d.Adornee, d.Enabled = p, true
			end
		end
	end
	for i = n + 1, #drops do drops[i].Enabled = false end
end

-- the can itself, in the right hand
local can
local function holdCan()
	local char = Kit.player.Character
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	local want = Hud.can and hand and not Kit.armed() and not Kit.hub() and not placing
	if can and (not want or can.Parent ~= char) then can:Destroy() can = nil end
	if not want or can then return end
	can = Instance.new("Model")
	can.Name = "WateringCan"
	local tin, dark = Color3.fromRGB(104, 142, 150), Color3.fromRGB(74, 98, 104)
	local at = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 - 0.85, -0.25)
	local function piece(size, cf, color, shape)
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Material = size, at * cf, color, Enum.Material.Metal
		p.Shape = shape or Enum.PartType.Block
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = hand, p, p
		p.Parent = can
		return p
	end
	local up = CFrame.Angles(0, 0, math.rad(90))
	piece(Vector3.new(1.3, 1.25, 1.25), up, tin, Enum.PartType.Cylinder)
	piece(Vector3.new(0.16, 1.35, 1.35), CFrame.new(0, 0.62, 0) * up, dark, Enum.PartType.Cylinder)
	piece(Vector3.new(0.16, 1.35, 1.35), CFrame.new(0, -0.6, 0) * up, dark, Enum.PartType.Cylinder)
	piece(Vector3.new(0.2, 0.2, 1.7), CFrame.new(0, 0.2, -1.1) * CFrame.Angles(math.rad(38), 0, 0), dark)
	piece(Vector3.new(0.18, 0.62, 0.62), CFrame.new(0, 0.78, -1.8) * CFrame.Angles(math.rad(38), 0, 0) * CFrame.Angles(0, math.rad(90), 0), tin, Enum.PartType.Cylinder)
	piece(Vector3.new(0.14, 0.14, 1.3), CFrame.new(0, 1.05, 0.05), dark)
	piece(Vector3.new(0.14, 0.5, 0.14), CFrame.new(0, 0.84, -0.55), dark)
	piece(Vector3.new(0.14, 0.5, 0.14), CFrame.new(0, 0.84, 0.65), dark)
	can.Parent = char
end

local function work(plot, sweeping: boolean?)
	if busy or not plot then return end
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if (root.Position - plot.Position).Magnitude > 25 then return Hud.toast("Walk a little closer") end
	busy = true
	lastPlot = plot
	local ok, what, wet
	if Hud.can and not plot:GetAttribute("Ripe") then
		if sweeping and plot:GetAttribute("Wet") then busy = false return end
		ok, what, wet = Kit.call("water", plot.Name)
		if sweeping and not ok then what = nil end
	else
		ok, what = Kit.call("plot", plot.Name, Hud.seed)
	end
	busy = false
	if ok then
		gesture.t, gesture.kind = os.clock(), what
		Hud.did(what)
		for _, at in wet or { plot.Position } do effects[what](at + Vector3.new(0, 0.5, 0)) end
	elseif what then
		Hud.toast(what)
	end
end

-- PLACEMENT ------------------------------------------------------------------
-- The see-through copy follows the pointer until a spot is chosen (placing.spot). Nothing is built before "Place it" is pressed.
-- On a phone it can be dragged with a finger, or sent somewhere with a tap.
local function touch(): boolean return UIS.PreferredInput == Enum.PreferredInput.Touch end
local bar = Kit.make("Frame", { Name = "PlaceBar", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(436, 98), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 14, Parent = Kit.gui })
bar:SetAttribute("Solid", true)
Kit.picture("card", { Size = UDim2.fromScale(1, 1), Parent = bar }, 0.5)
local barText = Kit.make("TextLabel", { Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -28, 0, 36), TextSize = 16, TextWrapped = true, ZIndex = 4, Parent = bar })
local placeB = Kit.button({ Position = UDim2.fromOffset(12, 43), Size = UDim2.fromOffset(180, 46), ZIndex = 5, Parent = bar }, Kit.color.leaf, "Place it", 20)
local turnB = Kit.button({ Position = UDim2.fromOffset(200, 43), Size = UDim2.fromOffset(108, 46), ZIndex = 5, Parent = bar }, Kit.color.sky, "Turn", 18)
local cancelB = Kit.button({ Position = UDim2.fromOffset(316, 43), Size = UDim2.fromOffset(108, 46), ZIndex = 5, Parent = bar }, Kit.color.berry, "Cancel", 18)
function Day.stop()
	if ghost then ghost.model:Destroy() ghost = nil end
	if placing and placing.move and placing.move.Parent then
		for _, d in placing.move:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0 end end
	end
	placing = nil
	bar.Visible = false
	game:GetService("ProximityPromptService").Enabled = true
	Kit.gui:SetAttribute("Placing",false)
	Day.changed()
end
function Day.held(): string? return placing and not placing.move and placing.id or nil end
function Day.placing(): boolean return placing ~= nil end
-- moving a turret that stands already: the ghost has its armor, and the real one fades until it lands
function Day.move(model: Model, id: string, level: number)
	Day.place("turret", id)
	if not placing or not ghost then return end
	placing.move = model
	Look.gear(ghost.model, id, level)
	for _, d in ghost.model:GetDescendants() do
		if d:IsA("BasePart") then d.Anchored, d.CanCollide, d.CanQuery, d.Transparency = true, false, false, math.max(d.Transparency, 0.35) end
	end
	for _, d in model:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = 0.75 end end
end
function Day.place(kind: string, id: string)
	if Kit.hub() then return end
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
	game:GetService("ProximityPromptService").Enabled = false -- E means "Place it" for now
	Kit.gui:SetAttribute("Placing",true)
end
-- Where the held item would go: position, turn, and whether it fits there.
local function target(at: Vector2?)
	local decor = placing.kind == "decor"
	local r = cast(decor and { workspace.Terrain, workspace.Farm.House } or { workspace.Terrain }, at)
	if not r then return nil end
	local east, pos, turn = Kit.State:GetAttribute("EastOpen"), r.Position, yaw
	if not decor then return pos, turn end
	if C.Decor[placing.id].wall then
		local n = r.Normal
		if math.abs(n.Y) > 0.3 then return pos, turn, "This hangs on a wall" end
		pos += n * ghost.size.Z / 2
		turn = math.atan2(-n.X, -n.Z)
	end
	return pos, turn
end
-- the same rules the server checks: does it fit there, and if not, why?
local function fits(pos: Vector3): (boolean, string?)
	local east = Kit.State:GetAttribute("EastOpen")
	if placing.kind == "decor" then
		local ok, why = C.canDecorate(placing.id, pos, east, Kit.State:GetAttribute("HouseLevel"))
		return ok, why
	end
	local ok, why = C.canPlace(pos)
	if not ok then return false, why end
	for _, m in workspace.Turrets:GetChildren() do
		if m ~= placing.move and ((m:GetPivot().Position - pos) * Vector3.new(1, 0, 1)).Magnitude < C.TurretSpacing then return false, "Too close to another turret" end
	end
	return true
end
-- without a pointer, the copy floats a little ahead of the player
local function ahead(): Vector2? return touch() and workspace.CurrentCamera.ViewportSize * Vector2.new(0.42, 0.42) or nil end
local function choose(at: Vector2?)
	local pos, turn, why = target(at)
	if not pos then return end
	placing.spot, placing.turn, placing.why = pos, turn, why
end
-- where the copy is now
local function where()
	if not placing.spot then return target(ahead()) end
	local wall = placing.kind == "decor" and C.Decor[placing.id].wall
	return placing.spot, wall and placing.turn or yaw, placing.why
end
local function confirm()
	if busy or not placing then return end
	local pos, turn, bad = where()
	if not pos then return end
	local fine, reason = fits(pos)
	if bad or not fine then
		Kit.sound("click", nil, 0.7)
		return Hud.toast(bad or reason or "It doesn't fit there", "bad")
	end
	busy = true
	local ok, why
	if placing.move then ok, why = Kit.call("turret", placing.move, "move", pos, turn)
	else ok, why = Kit.call("place", placing.kind, placing.id, pos, turn) end
	busy = false
	if why then Hud.toast(why, ok and "good" or "bad") end
	if ok then
		Hud.did("place_" .. placing.kind)
		Kit.sound("thud", pos)
		Fx.ring(pos + Vector3.new(0, 0.4, 0), 6, Kit.color.good, 0.5)
		-- keep the same thing in hand while there is enough for another
		if not placing or placing.move then return Day.stop() end
		placing.spot = nil
		-- on a phone the next one waits beside it
		if touch() and placing.kind == "turret" then
			for i = 0, 7 do
				local next = pos + CFrame.Angles(0, math.rad(i * 45), 0) * Vector3.new(C.TurretSpacing + 1.5, 0, 0)
				if fits(next) then placing.spot = next break end
			end
		end
		busy = true
		task.wait(0.12) -- what was spent arrives a moment later
		busy = false
		if not placing then return end
		local more
		if placing.kind == "turret" then
			local d = C.turret(placing.id)
			more = (Kit.State:GetAttribute("Turrets") or 0) < (Kit.State:GetAttribute("TurretCap") or 0)
			if d.mix then more = more and Kit.count(placing.id) > 0
			else more = more and Kit.count(placing.id) >= d.need and Kit.profile.coins >= d.coins end
		else more = Kit.count("decor_" .. placing.id) > 0 end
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
		if placing then
			if touch() then return end
			-- a gamepad has no pointer for the button: the second press confirms
			if placing.spot and UIS.PreferredInput == Enum.PreferredInput.Gamepad then return confirm() end
			choose()
			dragging = true
			Kit.sound("click")
		elseif not Day.touched() then work(plotAt()) end
	end)
	placeB.Activated:Connect(function() if placing and (placing.spot or touch()) then confirm() end end)
	turnB.Activated:Connect(function() Kit.sound("click") yaw += math.rad(45) end)
	cancelB.Activated:Connect(function() Kit.sound("click") Day.stop() end)
	UIS.InputBegan:Connect(function(i, used)
		if not used and placing and placing.spot and (i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.Return) then confirm() end
	end)
	actions.Rotate.Pressed:Connect(function() if Kit.armed() then return end yaw += math.rad(45) end)
	-- the first press lifts it off the chosen spot, the second puts it away
	actions.Cancel.Pressed:Connect(function() if placing and placing.spot and not touch() then placing.spot = nil else Day.stop() end end)
	actions.Can.Pressed:Connect(function()
		if Kit.armed() or Kit.hub() or Kit.gui:GetAttribute("Building") then return end
		Day.stop()
		Hud.takeCan()
	end)
	task.spawn(function() while true do thirst() holdCan() task.wait(0.25) end end)
	-- a finger dragged over the field waters as it goes, and the view holds still while it does
	local sweep, held, grip
	local function inset() return game:GetService("GuiService"):GetGuiInset() end
	UIS.TouchStarted:Connect(function(input, used)
		if not used and placing and ghost and not sweep then
			-- a finger on the see-through copy picks it up. The view holds still while it is dragged
			local cam = workspace.CurrentCamera
			local finger = Vector2.new(input.Position.X, input.Position.Y) + inset()
			local foot = where()
			if not foot then return end
			local mid, seen = cam:WorldToViewportPoint(foot + Vector3.new(0, ghost.size.Y / 2, 0))
			local top = cam:WorldToViewportPoint(foot + Vector3.new(0, ghost.size.Y, 0))
			local r = math.max(56, math.abs(top.Y - mid.Y) * 1.6)
			if seen and (Vector2.new(mid.X, mid.Y) - finger).Magnitude < r then
				local base = cam:WorldToViewportPoint(foot)
				sweep, held, grip = input, cam.CFrame - cam.Focus.Position, Vector2.new(base.X, base.Y) - finger
			end
			return
		end
		if used or not Hud.can or Kit.armed() or placing then return end
		if plotAt(Vector2.new(input.Position.X, input.Position.Y) + game:GetService("GuiService"):GetGuiInset()) then
			local cam = workspace.CurrentCamera
			sweep, held = input, cam.CFrame - cam.Focus.Position
		end
	end)
	UIS.InputEnded:Connect(function(input) if input == sweep then sweep, grip = nil, nil end end)
	RunService:BindToRenderStep("HoldView", Enum.RenderPriority.Camera.Value + 1, function()
		if sweep then workspace.CurrentCamera.CFrame = held + workspace.CurrentCamera.Focus.Position end
	end)
	UIS.TouchMoved:Connect(function(input, used)
		if grip and input == sweep then
			if placing then choose(Vector2.new(input.Position.X, input.Position.Y) + inset() + grip) end
			return
		end
		if used or not Hud.can or Kit.armed() or placing then return end
		local plot = plotAt(Vector2.new(input.Position.X, input.Position.Y) + game:GetService("GuiService"):GetGuiInset())
		if plot and plot ~= lastPlot and not plot:GetAttribute("Ripe") then task.spawn(work, plot, true) end
	end)
	UIS.TouchTapInWorld:Connect(function(pos, used)
		if used or Kit.armed() then return end
		if placing then choose(pos) Kit.sound("click") elseif not Day.touched(pos) then work(plotAt(pos)) end
	end)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(Day.stop)
	Kit.armedChanged.Event:Connect(function() if Kit.drawn then Day.stop() end end)
	RunService.PreSimulation:Connect(animate)
	local plots = workspace.Farm:WaitForChild("Plots")
	local nextSweep = 0
	RunService.PreRender:Connect(function()
		tag.Enabled = false
		if Kit.armed() then outline.Adornee = nil return end
		if ghost then
			outline.Adornee = nil
			if dragging then
				if actions.Use:GetState() and not touch() then choose() else dragging = false end
			end
			local me = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
			-- walked far away, or taken to the arena: it comes along
			if placing.spot and me and (me.Position - placing.spot).Magnitude > (placing.kind == "turret" and 220 or 60) then placing.spot = nil end
			local pos, turn, bad = where()
			local ok, why = false, bad
			if pos and not bad then ok, why = fits(pos) end
			local set = placing.spot ~= nil or touch()
			barText.Text = pos and not ok and (why or "It doesn't fit there")
				or touch() and "Drag it, or tap the ground to move it. Then press Place it."
				or placing.spot and "Good spot? Press E to place it, or click somewhere else."
				or "Click the ground to choose a spot. R turns it, X puts it away."
			barText.TextColor3 = pos and not ok and Kit.color.bad or Kit.color.text
			placeB.Label.Text = placing.move and "Move it here" or "Place it"
			placeB.Label.TextColor3 = set and ok and Kit.color.text or Kit.color.dim
			placeB.Face.ImageTransparency = set and ok and 0 or 0.55
			bar.Position = UDim2.new(0.5, touch() and Kit.gui:GetAttribute("Building") and -150 or 0, 1, (touch() or Kit.gui:GetAttribute("Building")) and -14 or -118)
			bar.Visible = true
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
			if not Kit.overUi(UIS:GetMouseLocation()) then tag.Adornee, tag.Enabled, tagText.Text = plot, true, describe(plot) end
			-- hold and sweep to work a whole row
			if actions.Use:GetState() and plot ~= lastPlot and os.clock() > nextSweep and not Kit.overUi(UIS:GetMouseLocation()) then
				nextSweep = os.clock() + 0.08
				task.spawn(work, plot, true)
			end
		end
	end)
end

return Day
