-- The compass under the Heart Tree's bar. By day it points to the tracked place and the story's next stop.
-- By night it shows the four gates: amber when a wave comes through one, red when zombies are at it. During a wave both pulse and send out a ring.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Atlas = require(script.Parent.Atlas)
local make, col, rgb = Kit.make, Kit.color, Color3.fromRGB
local V2, U, px = Vector2.new, UDim2.new, UDim2.fromOffset

local W, SPAN = 440, 80 -- W shrinks on narrow screens -- how wide it is, and how many degrees fit on each side of the middle
local STEP = (W / 2 - 16) / SPAN
local B = {}
local hot = {} -- when each side last had zombies at the tree

local box = make("Frame", { Name = "Compass", AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 74), Size = px(W, 30), BackgroundTransparency = 1, Parent = Kit.gui })
local size = make("UIScale", { Parent = box })
Kit.picture("hud_plate", { Size = UDim2.fromScale(1, 1), ImageTransparency = 0.12, Parent = box }, 0.36)
make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, -9), Size = px(20, 14), Text = "\u{25BC}", TextSize = 14, TextColor3 = col.gold, Outline = 1.5, ZIndex = 5, Parent = box })

-- letters and ticks that slide along the strip
local dial = {}
for a = 0, 345, 15 do
	local name = ({ [0] = "N", [45] = "NE", [90] = "E", [135] = "SE", [180] = "S", [225] = "SW", [270] = "W", [315] = "NW" })[a]
	local main = a % 90 == 0
	local o
	if name then
		o = make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Size = px(40, 28), Font = Kit.head, Text = name, TextSize = main and 24 or 14, TextColor3 = a == 0 and rgb(255, 120, 96) or main and col.text or col.dim, Outline = 1.5, ZIndex = 3, Parent = box })
	else
		o = make("Frame", { AnchorPoint = V2(0.5, 0.5), Size = px(2, 9), BackgroundColor3 = col.dim, ZIndex = 2, Parent = box })
	end
	dial[a] = o
end

-- a mark hanging under the strip. Past the ends it waits at the edge with an arrow that says which way to turn
local function mark(art: string, wide: number)
	local f = make("Frame", { AnchorPoint = V2(0.5, 0), Size = px(30, 30), BackgroundTransparency = 1, Visible = false, ZIndex = 4, Parent = box })
	local pop = make("UIScale", { Parent = f })
	local disc = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(27, 31, 37), BackgroundTransparency = 0.15, Round = 15, Line = col.gold, Parent = f })
	local pic = Kit.picture(art, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(20, 20), ZIndex = 2, Parent = f })
	-- a ring that runs outward, for a gate under attack
	local ping = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(30, 30), BackgroundTransparency = 1, Round = 40, Line = col.gold, Visible = false, Parent = f })
	ping.UIStroke.Thickness = 3
	local text = make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 1, 0), Size = px(wide, 15), Font = Kit.head, TextSize = 13, Outline = 1.5, ZIndex = 3, Parent = f })
	local turn = make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Size = px(20, 24), TextSize = 18, TextColor3 = col.gold, Outline = 1.5, Visible = false, ZIndex = 3, Parent = f })
	return { f = f, pop = pop, disc = disc, pic = pic, text = text, turn = turn, ping = ping }
end
local function set(m, d: number, color: Color3, stay: boolean): ()
	local out = math.abs(d) > SPAN
	m.f.Visible = stay or not out
	if not m.f.Visible then return end
	local s = math.sign(d)
	m.x = math.clamp(d, -SPAN, SPAN) * STEP
	m.disc.UIStroke.Color, m.turn.TextColor3 = color, color
	m.turn.Visible, m.turn.Text = out, s < 0 and "\u{25C0}" or "\u{25B6}"
	m.turn.Position = U(0.5, s * 25, 0.5, -1)
end
-- marks that would lie on each other are pushed apart, and none hangs past the ends of the strip
local function spread(list)
	local on = {}
	for _, m in list do
		if m.f.Visible then
			m.half = math.max(m.text.Text ~= "" and #m.text.Text * 3.9 or 0, m.turn.Visible and 34 or 17)
			table.insert(on, m)
		end
	end
	table.sort(on, function(a, b) return a.x < b.x end)
	local edge = W / 2 + 6
	for i, m in on do m.x = math.max(m.x, i == 1 and m.half - edge or on[i - 1].x + on[i - 1].half + m.half + 4) end
	for i = #on, 1, -1 do local m = on[i] m.x = math.min(m.x, i == #on and edge - m.half or on[i + 1].x - on[i + 1].half - m.half - 4) end
	for _, m in on do m.f.Position = U(0.5, m.x, 0, 25) end
end
local pin, story = mark("map_marker", 150), mark("quest_marker", 60)
-- today's event, while the player looks its way
local today = mark("icon_target", 150)
today.pic.Visible = false
local glyph = make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(20, 20), TextScaled = true, Text = "", ZIndex = 2, Parent = today.f })
local gates = {}
for i, g in C.Gates do
	local m = mark("icon_shield", 90)
	m.at = g.dir * C.WallRadius
	-- the same name stands over the gate itself
	local tip = Instance.new("Attachment")
	tip.Name, tip.WorldPosition, tip.Parent = "GateName", m.at + Vector3.new(0, 34, 0), workspace.Terrain
	local sign = make("BillboardGui", { Size = px(150, 30), AlwaysOnTop = true, MaxDistance = 700, Enabled = false, ResetOnSpawn = false, Adornee = tip, Parent = Kit.player.PlayerGui })
	m.sign, m.name = sign, make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 19, Text = g.name .. " Gate", Outline = 2, Parent = sign })
	gates[i] = m
end

function B.alarm(side: string) hot[side] = os.clock() + 9 end

local function heading(v: Vector3): number return math.deg(math.atan2(v.X, -v.Z)) end
local function gap(a: number, b: number): number return (a - b + 180) % 360 - 180 end
-- how many zombies stand near each gate or are inside on its side
local busy, looked = {}, 0
local function look()
	if os.clock() - looked < 0.3 then return end
	looked = os.clock()
	for _, g in C.Gates do busy[g.name] = 0 end
	for _, z in workspace.Zombies:GetChildren() do
		if z:IsA("BasePart") and not z:GetAttribute("Dead") then
			local best, name = 0.5, nil
			for _, g in C.Gates do
				local n = g.dir:Dot(z.Position)
				if n > best then best, name = n, g.name end
			end
			if name and z.Position.Magnitude < C.WallRadius + 22 then busy[name] += 1 end
		end
	end
end

local function fit()
	local t = UIS.PreferredInput == Enum.PreferredInput.Touch
	box.Position = U(0.5, 0, 0, t and 86 * Kit.tall() or 74)
	size.Scale = t and 1.2 or 1
	-- it ends before the plates in the two upper corners
	local ui = Kit.gui:FindFirstChildOfClass("UIScale")
	local half = workspace.CurrentCamera.ViewportSize.X / (ui and ui.Scale or 1) / 2 - (t and 12 + 306 * Kit.tall() or 250) - 14
	W = math.clamp(half * 2 / size.Scale, 220, 440)
	STEP = (W / 2 - 16) / SPAN
	box.Size = px(W, 30)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(fit) end)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
fit()

local goalAt, asked = nil, 0
RunService.PreRender:Connect(function()
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	local night = Kit.night()
	box.Visible = root ~= nil and not Kit.hub() and not Hud.busy and not (Kit.gui:GetAttribute("Building") == true and UIS.PreferredInput == Enum.PreferredInput.Touch)
	for _, m in gates do m.sign.Enabled = night and box.Visible end
	if not box.Visible then return end
	local cam = workspace.CurrentCamera.CFrame
	local v = cam.LookVector
	if math.abs(v.Y) > 0.99 then v = v.Y < 0 and cam.UpVector or -cam.UpVector end -- looking straight down or up
	local now = heading(v)
	for a, o in dial do
		local d = gap(a, now)
		o.Visible = math.abs(d) < SPAN
		if o.Visible then
			o.Position = U(0.5, d * STEP, 0.5, 0)
			local fade = math.clamp((math.abs(d) - SPAN + 16) / 16, 0, 1)
			if o:IsA("TextLabel") then o.TextTransparency = fade o.UIStroke.Transparency = 0.25 + 0.75 * fade else o.BackgroundTransparency = 0.35 + 0.65 * fade end
		end
	end
	local function to(at: Vector3): (number, number)
		local d = (at - root.Position) * Vector3.new(1, 0, 1)
		return gap(heading(d), now), d.Magnitude
	end
	if night then
		pin.f.Visible, story.f.Visible, today.f.Visible = false, false, false
		look()
		local lanes = Kit.State:GetAttribute("Lanes") or ""
		local left = (Kit.State:GetAttribute("Left") or 0) > 0
		local building = Kit.State:GetAttribute("Building") == true
		for i, g in C.Gates do
			local m = gates[i]
			local n = busy[g.name] or 0
			local red = n > 0 or (hot[g.name] or 0) > os.clock()
			local amber = left and lanes:find(g.name, 1, true) ~= nil or building and Hud.from ~= nil and Hud.from[g.name] == true
			local color = red and rgb(255, 74, 58) or amber and col.gold or col.dim
			local d = to(m.at)
			set(m, d, color, red or amber)
			if m.red ~= red then m.red = red Kit.Art.apply(m.pic, red and "icon_skull" or "icon_shield") end
			m.pic.ImageTransparency, m.disc.BackgroundTransparency = (red or amber) and 0 or 0.4, (red or amber) and 0.1 or 0.45
			m.disc.BackgroundColor3 = red and rgb(96, 20, 16) or rgb(27, 31, 37)
			local under = (red or amber) and not building
			m.pop.Scale = under and (red and 1.22 or 1.12) + math.sin(os.clock() * (red and 9 or 6)) * 0.13 or 1
			m.ping.Visible = under
			if under then
				local k = os.clock() * (red and 1.6 or 1) % 1
				m.ping.Size, m.ping.UIStroke.Color, m.ping.UIStroke.Transparency = px(28 + 34 * k, 28 + 34 * k), color, k
			end
			m.text.Text, m.text.TextColor3 = (red or amber) and g.name .. (n > 0 and " x" .. n or "") or "", color:Lerp(col.text, 0.3)
			m.name.TextColor3 = red and rgb(255, 110, 92) or amber and col.gold or col.text
		end
		spread(gates)
		return
	end
	for _, m in gates do m.f.Visible = false end
	if os.clock() - asked > 0.5 then asked = os.clock() goalAt = not Hud.tutor and Hud.target and Hud.target() or nil end
	local at = Atlas.pin and Vector3.new(Atlas.pin.x, 0, Atlas.pin.z)
	if at then
		local d, far = to(at)
		set(pin, d, rgb(90, 220, 255), true)
		pin.text.Text = far < 40 and "You are here" or string.format("%s %dm", Atlas.pin.name, far / 3)
		pin.text.Visible = true
	else pin.f.Visible = false end
	local e = Atlas.live()
	if e and not (Atlas.pin and Atlas.pin.id == e.id) then
		local d, far = to(Vector3.new(e.x, 0, e.z))
		set(today, d, e.tone, false)
		glyph.Text, today.text.Text = e.glyph, string.format("%dm", far / 3)
	else today.f.Visible = false end
	if goalAt and not (at and ((goalAt - at) * Vector3.new(1, 0, 1)).Magnitude < 50) then -- one mark is enough for one place
		local d, far = to(goalAt)
		set(story, d, col.gold, true)
		story.text.Text = string.format("%dm", far / 3)
	else story.f.Visible = false end
	if at and (today.f.Visible or story.f.Visible) and #pin.text.Text > 14 then pin.text.Text = pin.text.Text:match("%d+m$") or pin.text.Text end
	spread({ pin, today, story })
end)
return B
