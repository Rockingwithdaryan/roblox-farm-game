-- Clock, coins, tree health, wave info, seed bar, ammo, toasts and goals.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local make, col = Kit.make, Kit.color
local State = Kit.State

local Hud = { seed = "carrot", steps = {} }
local gui = Kit.gui

-- top left: day, time and coins
local info = make("Frame", { Size = UDim2.fromOffset(236, 92), Position = UDim2.fromOffset(18, 58), BackgroundColor3 = col.bg, BackgroundTransparency = 0.12, Round = 14, Line = col.line, Parent = gui })
local dayText = make("TextLabel", { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 26), Font = Kit.head, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, Parent = info })
local clock = make("TextLabel", { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 26), TextSize = 20, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Right, Parent = info })
local track = make("Frame", { Position = UDim2.fromOffset(16, 39), Size = UDim2.new(1, -32, 0, 6), BackgroundColor3 = col.slot, Round = 3, Parent = info })
local sunDot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = col.gold, Round = 7, Parent = track })
local coins = make("TextLabel", { Position = UDim2.fromOffset(16, 53), Size = UDim2.new(1, -32, 0, 30), Font = Kit.head, TextSize = 26, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = info })

local goal = make("TextLabel", { Position = UDim2.fromOffset(20, 160), Size = UDim2.fromOffset(300, 60), TextSize = 19, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Outline = 2, RichText = true, Parent = gui })

-- top center: the Heart Tree
local tree = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.fromOffset(420, 62), BackgroundColor3 = col.bg, BackgroundTransparency = 0.12, Round = 14, Line = col.line, Parent = gui })
local treeLabel = make("TextLabel", { Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -32, 0, 22), Font = Kit.head, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = tree })
local sunLabel = make("TextLabel", { Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -32, 0, 22), TextSize = 16, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = tree })
local function bar(y, h, color)
	local b = make("Frame", { Position = UDim2.fromOffset(16, y), Size = UDim2.new(1, -32, 0, h), BackgroundColor3 = col.slot, Round = h / 2, ClipsDescendants = true, Parent = tree })
	return make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, Round = h / 2, Parent = b })
end
local hpFill, sunFill = bar(31, 12, col.good), bar(48, 5, col.gold)

local wave = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 58), Size = UDim2.fromOffset(300, 84), Font = Kit.head, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, Outline = 2.5, RichText = true, Visible = false, Parent = gui })

-- bottom: seeds by day, ammo by night
local seeds = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(620, 84), BackgroundTransparency = 1, Parent = gui }, { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) })
local slots = {}
for i, id in C.CropOrder do
	local b = make("TextButton", { LayoutOrder = i, Size = UDim2.fromOffset(68, 76), BackgroundColor3 = col.bg, BackgroundTransparency = 0.12, Round = 12, Parent = seeds })
	local line = make("UIStroke", { Color = col.line, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	Kit.icon("C_" .. id:upper(), { Size = UDim2.new(1, -8, 0, 50), Position = UDim2.fromOffset(4, 4), Parent = b })
	local n = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.new(1, 0, 0, 20), Font = Kit.head, TextSize = 17, Parent = b })
	make("TextLabel", { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(14, 16), TextSize = 13, TextColor3 = col.dim, Text = tostring(i), Parent = b })
	slots[id] = { button = b, line = line, count = n }
	b.Activated:Connect(function() Hud.pick(id) end)
end
local seedName = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -106), Size = UDim2.fromOffset(500, 24), Font = Kit.head, TextSize = 20, Outline = 2, Parent = gui })

local ammo = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -24), Size = UDim2.fromOffset(280, 92), BackgroundTransparency = 1, Visible = false, Parent = gui })
local gunName = make("TextLabel", { Size = UDim2.new(1, 0, 0, 26), TextSize = 20, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Right, Outline = 2, Parent = ammo })
local magText = make("TextLabel", { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 60), Font = Kit.head, TextSize = 52, RichText = true, TextXAlignment = Enum.TextXAlignment.Right, Outline = 3, Parent = ammo })
local health = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -26), Size = UDim2.fromOffset(260, 22), BackgroundColor3 = col.bg, Round = 11, Line = col.line, Visible = false, ClipsDescendants = true, Parent = gui })
local healthFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = col.bad, Round = 11, Parent = health })

local cross = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Visible = false, Parent = gui })
local ticks = {}
for i, d in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
	ticks[i] = { make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = d[1] == 0 and UDim2.fromOffset(2, 8) or UDim2.fromOffset(8, 2), BackgroundColor3 = col.text, Parent = cross }), d }
end
local hitMark = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), Text = "\u{00D7}", TextSize = 40, Font = Kit.head, TextTransparency = 1, Parent = gui })
Hud.spread = 0

local vignette = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 20, 16), BackgroundTransparency = 1, ZIndex = -1, Parent = gui })
local fade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 9, 14), BackgroundTransparency = 1, ZIndex = 50, Parent = gui })
local banner = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(900, 70), Font = Kit.head, TextSize = 58, TextTransparency = 1, ZIndex = 51, Parent = gui })
local bannerLine = make("UIStroke", { Thickness = 4, Color = col.bg, Transparency = 1, Parent = banner })
local under = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 38), Size = UDim2.fromOffset(900, 30), TextSize = 24, TextTransparency = 1, ZIndex = 51, Parent = gui })

local toasts = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -142), Size = UDim2.fromOffset(560, 200), BackgroundTransparency = 1, ZIndex = 40, Parent = gui })
local tl = Kit.list(nil, 6, Enum.HorizontalAlignment.Center)
tl.VerticalAlignment = Enum.VerticalAlignment.Bottom
tl.Parent = toasts
local order = 0

function Hud.toast(text: string, kind: string?)
	order += 1
	local t = make("TextLabel", { LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), BackgroundTransparency = 0.08, BackgroundColor3 = col.bg, Text = text, TextColor3 = col[kind or "text"] or col.text, TextSize = 19, Round = 10, ZIndex = 40, Parent = toasts })
	make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), Parent = t })
	local all = toasts:GetChildren()
	if #all > 5 then for _, o in all do if o:IsA("TextLabel") and o.LayoutOrder <= order - 4 then o:Destroy() end end end
	task.delay(3.4, function()
		if t.Parent then Kit.tween(t, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 }).Completed:Once(function() t:Destroy() end) end
	end)
end

function Hud.banner(text: string, sub: string?, color: Color3?, hold: number?)
	banner.Text, under.Text = text, sub or ""
	banner.TextColor3 = color or col.text
	banner.TextTransparency, under.TextTransparency, bannerLine.Transparency = 1, 1, 1
	banner.Position = UDim2.fromScale(0.5, 0.33)
	Kit.tween(banner, 0.45, { TextTransparency = 0, Position = UDim2.fromScale(0.5, 0.3) }, Enum.EasingStyle.Back)
	Kit.tween(bannerLine, 0.45, { Transparency = 0 })
	Kit.tween(under, 0.6, { TextTransparency = 0 })
	local mine = text .. os.clock()
	Hud.bannerId = mine
	task.delay(hold or 2.6, function()
		if Hud.bannerId ~= mine then return end
		Kit.tween(banner, 0.6, { TextTransparency = 1 })
		Kit.tween(bannerLine, 0.6, { Transparency = 1 })
		Kit.tween(under, 0.6, { TextTransparency = 1 })
	end)
end

function Hud.fade(hold: number)
	Kit.tween(fade, 0.9, { BackgroundTransparency = 0 })
	task.delay(hold, function() Kit.tween(fade, 1.2, { BackgroundTransparency = 1 }) end)
end

function Hud.hit(head: boolean)
	hitMark.TextColor3 = head and col.gold or col.text
	hitMark.TextTransparency = 0
	Kit.tween(hitMark, 0.22, { TextTransparency = 1 })
end
function Hud.hurt()
	vignette.BackgroundTransparency = 0.6
	Kit.tween(vignette, 0.5, { BackgroundTransparency = 1 })
end

function Hud.pick(id: string)
	Hud.seed = id
	Kit.sound("click")
	Hud.refresh()
end

function Hud.gun(id: string, reloading: boolean)
	local d, a = C.Weapons[id], Kit.ammo[id]
	local level = Kit.profile and Kit.profile.weapons[id] or 0
	gunName.Text = d.name .. (level > 0 and " +" .. level or "")
	if d.melee then magText.Text = "\u{221E}"
	elseif reloading then magText.Text = '<font size="32">Reloading</font>'
	elseif a then magText.Text = a.mag .. '<font size="28" color="rgb(196,176,148)"> / ' .. a.reserve .. "</font>" end
end

local shown = 0
function Hud.refresh()
	local p = Kit.profile
	if not p then return end
	for _, id in C.CropOrder do
		local s, n = slots[id], Kit.count("seed_" .. id)
		s.count.Text = tostring(n)
		s.count.TextColor3 = n > 0 and col.text or col.bad
		s.button.BackgroundTransparency = n > 0 and 0.12 or 0.5
		s.line.Color = Hud.seed == id and col.gold or col.line
		s.line.Thickness = Hud.seed == id and 3 or 2
	end
	seedName.Text = C.Crops[Hud.seed].name .. " Seeds"
	Hud.goals()
end

-- A short guided path for the first days.
function Hud.goals()
	local p, s = Kit.profile, Hud.steps
	if not p then return end
	if State:GetAttribute("Phase") == "Night" then
		goal.Text = State:GetAttribute("Day") <= 2 and "Protect the Heart Tree. Nail planks back on the gates and aim for the head." or ""
		return
	end
	local hour = State:GetAttribute("Hour") or 6
	local text = ""
	if State:GetAttribute("Day") <= 2 then
		if not s.till then text = "Click the soil in the west field to till it"
		elseif not s.plant then text = "Click tilled soil to plant a seed. Keys 1 to 8 pick the seed"
		elseif not s.water then text = "Click a dry crop to water it. Crops get thirsty at every growth stage"
		elseif State:GetAttribute("Turrets") == 0 then text = "Build a Carrot Turret at the workbench by the barn, and guard a gate with it"
		elseif not s.harvest then text = "Harvest ripe crops, then sell them at the bin by your house or keep them for turrets"
		elseif hour < 17 then text = "Follow the east road to Mossbrook. The shopkeepers are inside their shops"
		else text = "Night is close. Ring the Dusk Bell near your house when you are ready" end
	elseif State:GetAttribute("Day") % C.BossEvery == 0 then
		text = "The Harvest King walks tonight. Fill the tree with sunlight"
	end
	goal.Text = text ~= "" and '<font color="rgb(255,203,96)"><b>Goal</b></font>  ' .. text or ""
end

local function phase()
	local night, armed = Kit.night(), Kit.armed()
	seeds.Visible, seedName.Visible = not armed, not armed
	ammo.Visible, health.Visible, cross.Visible, wave.Visible = armed, armed, armed, night
	Hud.goals()
end

function Hud.start()
	State:GetAttributeChangedSignal("Phase"):Connect(phase)
	Kit.armedChanged.Event:Connect(phase)
	phase()
	local n = 0
	RunService.PreRender:Connect(function(dt)
		local p = Kit.profile
		if p then
			shown += (p.coins - shown) * math.min(1, dt * 10)
			coins.Text = string.format("%d coins", math.floor(shown + 0.5))
		end
		for _, t in ticks do t[1].Position = UDim2.new(0.5, t[2][1] * (7 + Hud.spread), 0.5, t[2][2] * (7 + Hud.spread)) end
		local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
		if hum then healthFill.Size = UDim2.fromScale(hum.Health / hum.MaxHealth, 1) end
		n += dt
		if n < 0.15 then return end
		n = 0
		local night = Kit.night()
		local hour = State:GetAttribute("Hour") or 6
		dayText.Text = "Day " .. (State:GetAttribute("Day") or 1)
		local h, m = math.floor(hour), math.floor(hour % 1 * 6) * 10
		clock.Text = night and "Night" or string.format("%d:%02d %s", (h - 1) % 12 + 1, m, h < 12 and "am" or "pm")
		sunDot.Position = UDim2.fromScale(night and 1 or (hour - C.DawnHour) / (C.DuskHour - C.DawnHour), 0.5)
		sunDot.BackgroundColor3 = night and Color3.fromRGB(170, 190, 255) or col.gold
		local hp, max = State:GetAttribute("TreeHP") or 1, State:GetAttribute("TreeMax") or 1
		treeLabel.Text = string.format("Heart Tree  Lv %d   %d/%d", State:GetAttribute("TreeLevel") or 1, hp, max)
		hpFill.Size = UDim2.fromScale(hp / max, 1)
		hpFill.BackgroundColor3 = hp / max < 0.35 and col.bad or col.good
		local sun = State:GetAttribute("Sun") or 0
		sunFill.Size = UDim2.fromScale(sun / C.Tree.pulseNeed, 1)
		sunLabel.Text = sun >= C.Tree.pulseNeed and "Sunburst ready" or string.format("Sunlight %d%%", sun)
		if night then
			local w = State:GetAttribute("Wave") or 0
			wave.Text = w == 0 and "They are coming" or string.format('Wave %d of %d\n<font size="20" color="rgb(196,176,148)">%d left  ·  %s</font>', w, State:GetAttribute("Waves"), math.max(0, State:GetAttribute("Left")), State:GetAttribute("Lanes"))
		end
		Hud.goals()
	end)
end

function Hud.gain(text: string, pos: Vector3, color: Color3?)
	local p = Instance.new("Attachment")
	p.WorldPosition = pos
	p.Parent = workspace.Terrain
	local b = make("BillboardGui", { Size = UDim2.fromOffset(200, 40), StudsOffset = Vector3.new(0, 2, 0), AlwaysOnTop = true, Parent = p })
	local l = make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = text, Font = Kit.head, TextSize = 24, TextColor3 = color or col.good, Outline = 2, Parent = b })
	Kit.tween(b, 1.1, { StudsOffset = Vector3.new(0, 6, 0) })
	Kit.tween(l.UIStroke, 1.1, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Kit.tween(l, 1.1, { TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In).Completed:Once(function() p:Destroy() end)
end

return Hud
