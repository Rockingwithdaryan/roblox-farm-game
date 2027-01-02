-- What shows new players where to go: an arrow at the button to press (P.to), arrows that stand over squares of the field and
-- a circle on the ground for a turret (P.ground).
-- The arrow that shows new players what to press. Buttons are found by a tag, "Guide_<name>" (Kit.guide), so any page can
-- have one. Pointer.to takes a function that says what to point at now: a name, a button, a place in the world, or a list
-- of those, of which the first one on the screen is used.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Kit = require(script.Parent.Kit)
local make, col = Kit.make, Kit.color
local V2 = Vector2.new
local P = {}

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "Pointer", false, true, 12
gui.Parent = Kit.player:WaitForChild("PlayerGui")
local ring = make("Frame", { BackgroundTransparency = 1, Round = 12, Visible = false, Parent = gui })
local line = make("UIStroke", { Color = col.gold, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ring })
local arrow = Kit.picture("arrow_marker", { AnchorPoint = V2(0.5, 0.5), Visible = false, ZIndex = 3, Parent = gui })
local tag = make("TextLabel", { AnchorPoint = V2(0.5, 0.5), BackgroundTransparency = 0.1, BackgroundColor3 = Color3.fromRGB(30, 26, 22), Font = Kit.head, TextColor3 = col.gold, Round = 8, Visible = false, ZIndex = 4, Parent = gui })

local want: any = nil
function P.to(fn) want = fn end

local rolled = {} -- when a list was last scrolled for a button, so a player who scrolls away isn't held back
-- where a button is on the screen, or nil while it can't be seen. One that is scrolled out of its list is brought into view
local function area(o: GuiObject): (Vector2?, Vector2?)
	local at, size = o.AbsolutePosition, o.AbsoluteSize
	if size.X < 4 or size.Y < 4 then return nil end
	local up: Instance? = o
	while up and not up:IsA("LayerCollector") do
		if up:IsA("GuiObject") and not up.Visible then return nil end
		if up ~= o and up:IsA("ScrollingFrame") then
			local top, tall = up.AbsolutePosition.Y, up.AbsoluteSize.Y
			local off = at.Y < top and at.Y - top - 8 or at.Y + size.Y > top + tall and at.Y + size.Y - top - tall + 8 or 0
			local left, wide = up.AbsolutePosition.X, up.AbsoluteSize.X
			if up.ScrollingDirection == Enum.ScrollingDirection.X then
				-- a strip that runs sideways
				local far = at.X < left and at.X - left - 8 or at.X + size.X > left + wide and at.X + size.X - left - wide + 8 or 0
				if far ~= 0 then
					if os.clock() - (rolled[o.Name] or 0) < 4 and rolled.last == o then return nil end
					rolled[o.Name], rolled.last = os.clock(), o
					up.CanvasPosition += V2(far, 0)
					return nil
				end
				off = 0
			end
			if off ~= 0 then
				local most = math.max(0, up.AbsoluteCanvasSize.Y - tall)
				local to = math.clamp(up.CanvasPosition.Y + off, 0, most)
				if math.abs(to - up.CanvasPosition.Y) < 1 or os.clock() - (rolled[o.Name] or 0) < 4 and rolled.last == o then return nil end
				rolled[o.Name], rolled.last = os.clock(), o
				up.CanvasPosition = V2(up.CanvasPosition.X, to)
				return nil
			end
		end
		up = up.Parent
	end
	if not up or not (up :: LayerCollector).Enabled then return nil end
	return at - gui.AbsolutePosition, size
end
local function find(q: any): (Vector2?, Vector2?, any)
	if q == nil then return nil end
	if type(q) == "table" then
		for _, one in q do
			local at, size, what = find(one)
			if at then return at, size, what end
		end
		return nil
	elseif typeof(q) == "Vector3" then
		local v, on = workspace.CurrentCamera:WorldToViewportPoint(q)
		if not on then return nil end
		return V2(v.X, v.Y), Vector2.zero, q
	elseif type(q) == "string" then
		for _, b in CollectionService:GetTagged("Guide_" .. q) do
			if b:IsDescendantOf(Kit.player.PlayerGui) then
				local at, size = area(b)
				if at then return at, size, b end
			end
		end
		return nil
	end
	local at, size = area(q)
	return at, size, q
end

local goal, nextLook, since, last = nil, 0, 0, nil
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now > nextLook then
		nextLook = now + 0.1
		local ok, q = pcall(function() return want and want() end)
		goal = ok and q or nil
	end
	local at, size, what = nil, nil, nil
	if goal and Kit.gui.Enabled then at, size, what = find(goal) end
	local on = at ~= nil
	if on and what ~= last then since = now end
	last = what
	-- half a moment after a page opens, so it doesn't flicker while things are drawn anew
	on = on and now - since > 0.15 or on and typeof(what) == "Vector3"
	local world = on and size == Vector2.zero
	ring.Visible, arrow.Visible, tag.Visible = on and not world, on, on
	if not on then return end
	local screen = gui.AbsoluteSize
	local s = math.clamp(math.min(screen.X / 1280, screen.Y / 720), 0.62, 1.5)
	local beat = math.sin(now * 6)
	local grow = 5 * s + beat * 2.5 * s
	ring.Position, ring.Size = UDim2.fromOffset(at.X - grow, at.Y - grow), UDim2.fromOffset(size.X + grow * 2, size.Y + grow * 2)
	line.Thickness, line.Transparency = 4 * s, 0.15 + beat * 0.15
	-- above the button, or below it when there is no room
	local big, bob = 54 * s, (beat + 1) * 7 * s
	local middle = at.X + size.X / 2
	local below = at.Y < big + 50 * s
	local y = below and at.Y + size.Y + big / 2 + 8 * s + bob or at.Y - big / 2 - 8 * s - bob
	arrow.Size, arrow.Position, arrow.Rotation = UDim2.fromOffset(big, big), UDim2.fromOffset(middle, y), below and 180 or 0
	tag.Text = type(goal) == "table" and goal.word or UIS.PreferredInput == Enum.PreferredInput.Touch and "Tap here" or UIS.PreferredInput == Enum.PreferredInput.Gamepad and "This one" or "Click here"
	tag.TextSize, tag.Size = math.max(12, 17 * s), UDim2.fromOffset(math.max(72, 100 * s), math.max(20, 28 * s))
	local half = tag.Size.X.Offset / 2 + 6
	tag.Position = UDim2.fromOffset(math.clamp(middle, half, screen.X - half), y + (below and 1 or -1) * (big / 2 + 14 * s))
end)

-- MARKS IN THE WORLD: they stand still where they are, so they don't jump about when the view turns.
-- fn gives a list of up to four points for arrows, or { circle = point } for the spot where a turret should go
local spot: any = nil
function P.ground(fn) spot = fn end
local marks = {}
for i = 1, 4 do
	local a = Instance.new("Attachment")
	a.Name, a.Parent = "TutorialMark" .. i, workspace.Terrain
	local b = make("BillboardGui", { Name = "Mark" .. i, Size = UDim2.fromScale(3.4, 3.4), SizeOffset = V2(0, 0.5), LightInfluence = 0, MaxDistance = 160, Enabled = false, ResetOnSpawn = false, Adornee = a, Parent = Kit.player.PlayerGui })
	Kit.picture("arrow_marker", { Size = UDim2.fromScale(1, 1), Parent = b })
	marks[i] = { a, b }
end
local pad = Instance.new("Part")
pad.Name, pad.Anchored, pad.CanCollide, pad.CanQuery, pad.CanTouch, pad.Transparency, pad.Size = "TurretCircle", true, false, false, false, 1, Vector3.new(1, 0.2, 1)
local GREEN = Color3.fromRGB(120, 255, 120) -- the circle of a turret's reach is gold, so this one isn't
local function disc(outer: number, inner: number, clear: number)
	local h = Instance.new("CylinderHandleAdornment")
	h.Radius, h.InnerRadius, h.Height, h.Color3, h.Transparency, h.CFrame = outer, inner, 0.12, GREEN, clear, CFrame.Angles(math.rad(90), 0, 0)
	h.Adornee, h.Parent = pad, pad
	return h
end
local edge, fill = disc(5, 4.1, 0), disc(4.1, 0, 0.6)
local sign = make("BillboardGui", { Name = "CircleSign", Size = UDim2.fromOffset(170, 30), StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0), SizeOffset = V2(0, 0.5), LightInfluence = 0, MaxDistance = 220, AlwaysOnTop = true, Enabled = false, ResetOnSpawn = false, Adornee = pad, Parent = Kit.player.PlayerGui })
make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Kit.head, TextSize = 20, TextColor3 = GREEN, Outline = 2, Text = "Turret goes here", Parent = sign })
local list, look = nil, 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now > look then
		look = now + 0.1
		local ok, q = pcall(function() return spot and spot() end)
		list = ok and q or nil
		for i, m in marks do
			local at = list and list[i]
			m[2].Enabled = at ~= nil
			if at then m[1].WorldPosition = at end
		end
		local at = list and list.circle
		pad.Parent, sign.Enabled = at and workspace or nil, at ~= nil
		if at then pad.Position = at end
	end
	if not list then return end
	local beat = math.sin(now * 3.5)
	if list.circle then
		edge.Radius, edge.InnerRadius, fill.Transparency = 5 + beat * 0.25, 4.1 + beat * 0.25, 0.62 + beat * 0.1
	else
		for _, m in marks do m[2].StudsOffsetWorldSpace = Vector3.new(0, 0.35 + beat * 0.3, 0) end
	end
end)
return P
