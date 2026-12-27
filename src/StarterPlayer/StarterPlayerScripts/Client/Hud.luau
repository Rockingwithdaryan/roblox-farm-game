-- Clock, coins, tree health, wave info, seed bar, ammo, toasts and goals.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Kit = require(script.Parent.Kit)
local Places = require(game:GetService("ReplicatedStorage").Shared.Places)
local make, col = Kit.make, Kit.color
local State = Kit.State

local Hud = { seed = "carrot", steps = {} }
local gui = Kit.gui
-- shrinks one piece of the screen, so the hands and weapon stay in view
local function small(o, n: number) make("UIScale", { Scale = n, Parent = o }) return o end

-- top left: day, time and coins
local clockBoard, info = Kit.board({ Size = UDim2.fromOffset(268, 108), Position = UDim2.fromOffset(14, 58), Parent = gui })
small(clockBoard, 0.76)
local badge = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = Color3.fromRGB(120, 188, 226), Round = 30, Line = col.wood, ClipsDescendants = true, Parent = info })
Kit.shade(badge, 0.2)
local orb = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = col.gold, Round = 15, Parent = badge })
local orbGlow = make("UIStroke", { Color = col.gold, Thickness = 5, Transparency = 0.6, Parent = orb })
local bite = make("Frame", { Position = UDim2.fromOffset(10, -4), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(44, 48, 96), Round = 14, Visible = false, Parent = orb })
local sunArt = Kit.picture("sun", { Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.07, 0.07), Parent = badge })
local moonArt = Kit.picture("moon", { Size = UDim2.fromScale(0.8, 0.8), Position = UDim2.fromScale(0.1, 0.1), Visible = false, Parent = badge })
orb.Visible = not (sunArt and moonArt)
local dayText = make("TextLabel", { Position = UDim2.fromOffset(82, 9), Size = UDim2.new(1, -94, 0, 26), Font = Kit.head, TextSize = 23, TextXAlignment = Enum.TextXAlignment.Left, Parent = info })
local clock = make("TextLabel", { Position = UDim2.fromOffset(82, 9), Size = UDim2.new(1, -94, 0, 26), TextSize = 19, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Right, Parent = info })
local track = make("Frame", { Position = UDim2.fromOffset(82, 41), Size = UDim2.new(1, -96, 0, 7), BackgroundColor3 = col.slot, Round = 4, Parent = info })
local sunDot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = col.gold, Round = 7, Line = col.bark, Parent = track })
Kit.coin({ Position = UDim2.fromOffset(82, 58), Parent = info }, 24)
local coins = make("TextLabel", { Position = UDim2.fromOffset(114, 55), Size = UDim2.new(1, -124, 0, 30), Font = Kit.head, TextSize = 25, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = info })

local goalBox = make("Frame", { Position = UDim2.fromOffset(14, 148), Size = UDim2.fromOffset(268, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = col.paper, Round = 12, Line = col.wood, Pad = 12, Visible = false, Parent = gui })
small(goalBox, 0.76)
make("TextLabel", { Size = UDim2.new(1, 0, 0, 18), Font = Kit.head, TextSize = 16, TextColor3 = Color3.fromRGB(176, 100, 30), Text = "Next step", TextXAlignment = Enum.TextXAlignment.Left, Parent = goalBox })
local goal = make("TextLabel", { Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 18, TextColor3 = col.ink, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = goalBox })

-- top center: the Heart Tree
local treeBoard, tree = Kit.board({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(460, 78), Parent = gui })
small(treeBoard, 0.72)
local _ = Kit.picture("tree", { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(56, 56), Parent = tree }) or Kit.icon("HEARTTREE", { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(60, 60), Parent = tree })
local treeLabel = make("TextLabel", { Position = UDim2.fromOffset(70, 5), Size = UDim2.new(1, -84, 0, 22), Font = Kit.head, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left, Parent = tree })
local sunLabel = make("TextLabel", { Position = UDim2.fromOffset(70, 5), Size = UDim2.new(1, -84, 0, 22), TextSize = 16, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = tree })
local function bar(y, h, color)
	local b = make("Frame", { Position = UDim2.fromOffset(70, y), Size = UDim2.new(1, -84, 0, h), BackgroundColor3 = col.slot, Round = h / 2, ClipsDescendants = true, Parent = tree })
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, Round = h / 2, Parent = b })
	Kit.shade(fill, 0.22)
	return fill, b
end
local hpFill, hpBar = bar(29, 18, col.good)
local hpText = make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 14, Outline = 1.5, ZIndex = 2, Parent = hpBar })
local sunFill = bar(51, 7, col.gold)

local wave = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 58), Size = UDim2.fromOffset(300, 84), Font = Kit.head, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, Outline = 2.5, RichText = true, Visible = false, Parent = gui })

-- bottom: a tray of seeds, or of weapons while one is drawn
local function tray(count: number)
	local w = count * 74 + 22
	local outer, inner = Kit.board({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(w, 98), Parent = gui }, col.bg, 7)
	Kit.list(Enum.FillDirection.Horizontal, 6, Enum.HorizontalAlignment.Center).Parent = inner
	small(outer, 0.7)
	return outer, inner
end
local function slot(parent, i: number, key: string, fn)
	local b = make("TextButton", { LayoutOrder = i, Size = UDim2.fromOffset(68, 74), BackgroundColor3 = col.slot, Round = 10, Parent = parent })
	Kit.shade(b, 0.3)
	local line = make("UIStroke", { Color = col.line, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	local off = Kit.picture("slot", { Size = UDim2.fromScale(1, 1), Parent = b }, 0.3)
	local on = Kit.picture("slotOn", { Size = UDim2.fromScale(1, 1), Visible = false, Parent = b }, 0.3)
	if off and on then b.BackgroundTransparency, line.Enabled = 1, false end
	Kit.icon(key, { Size = UDim2.new(1, -8, 0, 50), Position = UDim2.fromOffset(4, 4), Parent = b })
	local n = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -2), Size = UDim2.new(1, -4, 0, 20), Font = Kit.head, TextSize = 17, Outline = 1.5, Parent = b })
	make("TextLabel", { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(14, 16), TextSize = 14, TextColor3 = col.dim, Text = tostring(i), Parent = b })
	b.Activated:Connect(fn)
	return { button = b, line = line, count = n, off = off, on = on }
end
local function mark(s, on: boolean)
	if s.off and s.on then s.off.Visible, s.on.Visible = not on, on end
	s.line.Color, s.line.Thickness = on and col.gold or col.line, on and 4 or 2
	s.button.BackgroundColor3 = on and Color3.fromRGB(124, 92, 58) or col.slot
end
local seeds, seedRow = tray(#C.CropOrder)
local slots = {}
for i, id in C.CropOrder do slots[id] = slot(seedRow, i, "C_" .. id:upper(), function() Hud.pick(id) end) end
local seedName = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -86), Size = UDim2.fromOffset(500, 20), Font = Kit.head, TextSize = 16, Outline = 2, Parent = gui })

local arms, armRow, armSlots, armCount = nil, nil, {}, 0
function Hud.equip(_id: string) end -- set by Start
local function drawArms()
	local owned = {}
	for _, id in C.WeaponOrder do if Kit.profile and Kit.profile.weapons[id] then table.insert(owned, id) end end
	if #owned ~= armCount then
		armCount = #owned
		if arms then arms:Destroy() end
		arms, armRow = tray(#owned)
		-- weapons sit in the left corner, clear of the hands
		arms.UIScale.Scale, arms.AnchorPoint, arms.Position = 0.56, Vector2.new(0, 1), UDim2.new(0, 14, 1, -50)
		armSlots = {}
		for i, id in owned do armSlots[id] = slot(armRow, i, "W_" .. id:upper(), function() Hud.equip(id) end) end
	end
	if not arms then return end
	arms.Visible = Kit.armed()
	for id, s in armSlots do
		local a = Kit.ammo[id]
		s.count.Text = C.Weapons[id].melee and "" or a and tostring(a.mag + a.reserve) or ""
		mark(s, id == Hud.held)
	end
end

-- How to get back to farming. The mouse is locked in first person, so the key matters most.
local away = Kit.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -112), Size = UDim2.fromOffset(250, 48), Visible = false, Parent = gui }, col.honey, "", 19)
small(away, 0.62)
do
	local holder = make("Frame", { Size = UDim2.new(1, 0, 1, -5), BackgroundTransparency = 1, Parent = away }, { Kit.list(Enum.FillDirection.Horizontal, 9, Enum.HorizontalAlignment.Center) })
	Kit.key({ LayoutOrder = 1, Parent = holder }, "G", "D-pad down")
	make("TextLabel", { LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), Font = Kit.head, TextSize = 19, Text = "Put weapon away", Outline = 1.5, Parent = holder })
end
away.Activated:Connect(function() Kit.draw(false) end)

local ammo = small(make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -18, 1, -14), Size = UDim2.fromOffset(280, 92), BackgroundTransparency = 1, Visible = false, Parent = gui }), 0.7)
local gunName = make("TextLabel", { Size = UDim2.new(1, 0, 0, 26), TextSize = 20, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Right, Outline = 2, Parent = ammo })
local magText = make("TextLabel", { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 60), Font = Kit.head, TextSize = 52, RichText = true, TextXAlignment = Enum.TextXAlignment.Right, Outline = 3, Parent = ammo })
local health = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 24, 1, -18), Size = UDim2.fromOffset(280, 32), BackgroundColor3 = col.bg, Round = 16, Visible = false, ClipsDescendants = true, Parent = gui })
small(health, 0.72)
make("UIStroke", { Color = col.wood, Thickness = 4, Parent = health })
local healthFill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = col.bad, Round = 16, Parent = health })
Kit.shade(healthFill, 0.25)
local healthText = make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 18, Outline = 1.5, ZIndex = 2, Parent = health })

local heartArt = Kit.picture("heart", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -12), Size = UDim2.fromOffset(34, 34), ZIndex = 3, Parent = gui })
local cross = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Visible = false, Parent = gui })
local ticks = {}
for i, d in { { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } } do
	ticks[i] = { make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = d[1] == 0 and UDim2.fromOffset(2, 8) or UDim2.fromOffset(8, 2), BackgroundColor3 = col.text, Parent = cross }), d }
end
local hitMark = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), Text = "\u{00D7}", TextSize = 40, Font = Kit.head, TextTransparency = 1, Parent = gui })
Hud.spread = 0
-- fades the crosshair while the gun is not ready to fire
function Hud.focus(n: number) for _, t in ticks do t[1].BackgroundTransparency = 1 - n end end

local vignette = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(150, 20, 16), BackgroundTransparency = 1, ZIndex = -1, Parent = gui })
local fade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 9, 14), BackgroundTransparency = 1, ZIndex = 50, Parent = gui })
local banner = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(900, 70), Font = Kit.head, TextSize = 58, TextTransparency = 1, ZIndex = 51, Parent = gui })
local bannerLine = make("UIStroke", { Thickness = 4, Color = col.bg, Transparency = 1, Parent = banner })
local under = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 38), Size = UDim2.fromOffset(900, 30), TextSize = 24, TextTransparency = 1, ZIndex = 51, Parent = gui })

local toasts = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 74), Size = UDim2.fromOffset(560, 200), BackgroundTransparency = 1, ZIndex = 40, Parent = gui })
small(toasts, 0.8)
local tl = Kit.list(nil, 6, Enum.HorizontalAlignment.Center)
tl.VerticalAlignment = Enum.VerticalAlignment.Top
tl.Parent = toasts
local order = 0

function Hud.toast(text: string, kind: string?)
	order += 1
	local t = make("TextLabel", { LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 36), BackgroundTransparency = 0.08, BackgroundColor3 = col.bg, Text = text, TextColor3 = col[kind or "text"] or col.text, TextSize = 19, Round = 12, Line = col.wood, ZIndex = 40, Parent = toasts })
	make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), Parent = t })
	local all = toasts:GetChildren()
	if #all > 5 then for _, o in all do if o:IsA("TextLabel") and o.LayoutOrder <= order - 4 then o:Destroy() end end end
	task.delay(3.4, function()
		if t.Parent then Kit.tween(t.UIStroke, 0.4, { Transparency = 1 }) Kit.tween(t, 0.4, { TextTransparency = 1, BackgroundTransparency = 1 }).Completed:Once(function() t:Destroy() end) end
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
	Hud.held = id
	drawArms()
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
		if not s.on then s.button.BackgroundTransparency = n > 0 and 0 or 0.5 end
		mark(s, Hud.seed == id)
	end
	seedName.Text = C.Crops[Hud.seed].name .. " Seeds"
	drawArms()
	Hud.goals()
end

function Hud.story(): string return "" end -- set by Rewards
-- A short guided path for the first days.
function Hud.goals()
	local p, s = Kit.profile, Hud.steps
	if not p then return end
	if State:GetAttribute("Phase") == "Night" then
		goal.Text = State:GetAttribute("Day") <= 2 and "Protect the Heart Tree. Nail planks back on the gates and aim for the head." or ""
		goalBox.Visible = goal.Text ~= ""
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
		elseif (s.shed or 0) == 0 and Kit.count("scrap") >= C.ShedCosts[1].scrap then text = "You have enough scrap for a project. Visit the workshop in the shed"
		else text = "Night is close. Sleep in your bed to skip to nightfall. The earlier you sleep, the bigger the bonus" end
	elseif State:GetAttribute("Day") % C.BossEvery == 0 then
		text = C.Zombies[C.boss(State:GetAttribute("Day"))].name .. " comes tonight. Fill the tree with sunlight"
	elseif C.Events[State:GetAttribute("Event") or ""] then
		local e = C.Events[State:GetAttribute("Event")]
		text = "Tonight: " .. e.name .. ". " .. e.desc
	end
	-- after the first day the mystery takes over
	if State:GetAttribute("Day") >= 2 then
		local story = Hud.story()
		if story ~= "" then text = text ~= "" and text .. "\n\n" .. story or story end
	end
	goal.Text = text
	goalBox.Visible = text ~= ""
end

-- The seed tray steps aside while a menu or conversation is open.
local covered = false
function Hud.cover(on: boolean)
	on = on or Hud.busy == true -- a crate is being opened
	covered = on
	seeds.Visible, seedName.Visible = not on and not Kit.armed(), not on and not Kit.armed()
end

local function phase()
	local night, armed = Kit.night(), Kit.armed()
	Hud.cover(covered)
	ammo.Visible, health.Visible, cross.Visible, wave.Visible = armed, armed, armed, night
	if heartArt then heartArt.Visible = armed end
	drawArms()
	-- weapons cannot be put away at night, so the prompt is for the day only
	away.Visible = Kit.drawn and not night
	if away.Visible then
		away.Position = UDim2.new(0, -40, 1, -112)
		Kit.tween(away, 0.35, { Position = UDim2.new(0, 14, 1, -112) }, Enum.EasingStyle.Back)
	end
	Hud.goals()
end

-- names a ruined place the first time the player walks into it
local seen = {}
local function places()
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if not root or Kit.night() then return end
	for _, p in Places.Points do
		if not seen[p.name] and (root.Position - Vector3.new(p.x, root.Position.Y, p.z)).Magnitude < p.r then
			seen[p.name] = true
			Hud.banner(p.name, p.sub, Color3.fromRGB(240, 206, 140), 3.4)
		end
	end
end

function Hud.start()
	task.spawn(function() while task.wait(1) do places() end end)
	-- the tree's bar flashes whenever it is hurt
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BackgroundColor3 = Color3.new(1, 1, 1), Round = 9, ZIndex = 3, Parent = hpBar })
	local before = State:GetAttribute("TreeHP") or 0
	State:GetAttributeChangedSignal("TreeHP"):Connect(function()
		local hp = State:GetAttribute("TreeHP")
		if hp < before then
			flash.BackgroundTransparency = 0.25
			Kit.tween(flash, 0.3, { BackgroundTransparency = 1 })
		end
		before = hp
	end)
	State:GetAttributeChangedSignal("Phase"):Connect(phase)
	Kit.armedChanged.Event:Connect(phase)
	phase()
	local n = 0
	RunService.PreRender:Connect(function(dt)
		local p = Kit.profile
		if p then
			shown += (p.coins - shown) * math.min(1, dt * 10)
			coins.Text = tostring(math.floor(shown + 0.5))
		end
		for _, t in ticks do t[1].Position = UDim2.new(0.5, t[2][1] * (7 + Hud.spread), 0.5, t[2][2] * (7 + Hud.spread)) end
		local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			healthFill.Size = UDim2.fromScale(hum.Health / hum.MaxHealth, 1)
			healthText.Text = math.ceil(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
		end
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
		orb.BackgroundColor3 = night and Color3.fromRGB(226, 232, 255) or col.gold
		if sunArt and moonArt then sunArt.Visible, moonArt.Visible = not night, night end
		orbGlow.Color, bite.Visible = orb.BackgroundColor3, night
		badge.BackgroundColor3 = night and Color3.fromRGB(44, 48, 96) or hour > C.WarnHour and Color3.fromRGB(240, 150, 104) or Color3.fromRGB(120, 188, 226)
		local hp, max = State:GetAttribute("TreeHP") or 1, State:GetAttribute("TreeMax") or 1
		treeLabel.Text = "Heart Tree  Lv " .. (State:GetAttribute("TreeLevel") or 1)
		hpText.Text = string.format("%d / %d", hp, max)
		hpFill.Size = UDim2.fromScale(hp / max, 1)
		hpFill.BackgroundColor3 = hp / max < 0.35 and col.bad or col.good
		local sun = State:GetAttribute("Sun") or 0
		sunFill.Size = UDim2.fromScale(sun / C.Tree.pulseNeed, 1)
		sunLabel.Text = sun >= C.Tree.pulseNeed and "Sunburst ready" or string.format("Sunlight %d%%", sun)
		if night then
			local w = State:GetAttribute("Wave") or 0
			wave.Text = w == 0 and "They are coming" or string.format('Wave %d of %d\n<font size="16" color="rgb(196,176,148)">%d left  ·  %s</font>', w, State:GetAttribute("Waves"), math.max(0, State:GetAttribute("Left")), State:GetAttribute("Lanes"))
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
