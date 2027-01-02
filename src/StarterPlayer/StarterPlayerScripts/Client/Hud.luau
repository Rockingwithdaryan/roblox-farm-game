-- Clock, coins, tree health, wave info, seed bar, ammo, toasts and goals.
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Loot = require(RS.Shared.Loot)
local Kit = require(script.Parent.Kit)
local Notes = require(RS.Shared.Quests).Notes
local Places = require(game:GetService("ReplicatedStorage").Shared.Places)
local Scav = require(game:GetService("ReplicatedStorage").Shared.Scav)
local make, col = Kit.make, Kit.color
local State = Kit.State

local Hud = { seed = "carrot", steps = {}, stayAt = 0 }
local covered_ = function(): boolean return false end -- set below: a menu is open
local gui = Kit.gui
-- mixed turrets waiting in the inventory
function Hud.stored(): number
	local n = 0
	for id, have in Kit.profile and Kit.profile.items or {} do if id:match("^mix_") then n += have end end
	return n
end
-- the picture, name and color of anything that can be found: coins, crops, seeds, crates, weapons
local function lootIcon(id: string, props)
	if id == "coins" then
		local size = props.Size
		local c = Kit.coin(props, size.X.Offset)
		c.Size = size
		return c
	end
	return Kit.icon(Kit.itemKey(id), props)
end
local function lootText(it): (string, Color3)
	local id = it[1]
	if id == "coins" then return "+" .. it[2] .. " Coins", col.gold end
	local crop = C.Crops[id] or C.Crops[id:match("^seed_(.+)") or ""]
	return "+" .. it[2] .. " " .. C.itemName(id), crop and crop.color and crop.color:Lerp(Color3.new(1, 1, 1), 0.35) or id:match("^rare_") and col.gold or col.text
end
function Hud.did(what: string) Hud.steps[what] = (Hud.steps[what] or 0) + 1 end

local V2, U, px, rgb = Vector2.new, UDim2.new, UDim2.fromOffset, Color3.fromRGB
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local function touch(): boolean return UIS.PreferredInput == Enum.PreferredInput.Touch end
-- Every part of the screen is a group with its own scale: a third bigger on a touch screen
local groups = {}
local function group(props, big: number?)
	props.BackgroundTransparency, props.Parent = 1, gui
	local g = make("Frame", props)
	groups[make("UIScale", { Parent = g })] = big or 1.35
	return g
end
local function art(parent, piece, x, y, w, h, scale, tint, z)
	return Kit.picture(piece, { Position = px(x, y), Size = px(w, h), ImageColor3 = tint or Color3.new(1, 1, 1), ZIndex = z or 1, Parent = parent }, scale)
end
local function words(parent, x, y, w, h, size, color, align, font)
	return make("TextLabel", { Position = px(x, y), Size = px(w, h), Font = font == nil and Kit.head or nil, TextSize = size, TextColor3 = color or col.text, TextXAlignment = align or LEFT, Outline = 1.5, ZIndex = 3, Parent = parent })
end
local function gauge(parent, x, y, w, h, color)
	return Kit.bar({ Position = px(x, y), Size = px(w, h), Parent = parent }, color)
end

local GREY, SLATE = rgb(75, 81, 92), rgb(21, 24, 30)
-- top left: day, time, coins and scrap, with the day's progress along its lower edge. It starts below Roblox's own buttons
local dayGroup = group({ Position = px(14, 58), Size = px(262, 46) })
Kit.pill({ Size = U(1, 0, 0, 42), Parent = dayGroup })
local sunArt = art(dayGroup, "icon_sun", 4, 2, 37, 37, nil, nil, 3)
local moonArt = art(dayGroup, "icon_moon", 4, 2, 37, 37, nil, nil, 3)
local dayText = words(dayGroup, 46, 3, 70, 20, 17)
local clock = words(dayGroup, 46, 21, 70, 15, 12, col.dim)
make("Frame", { Position = px(116, 7), Size = px(1, 27), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.82, Parent = dayGroup })
art(dayGroup, "icon_coin", 124, 10, 22, 22)
local coins = words(dayGroup, 149, 10, 90, 22, 17, col.gold)
local scrapArt = art(dayGroup, "icon_scrap", 194, 8, 26, 26, nil, rgb(255, 255, 255))
local scrapText = words(dayGroup, 222, 10, 60, 22, 17, rgb(217, 222, 230))
local dayFill = Kit.line({ Position = px(12, 38), Size = U(1, -24, 0, 7), ZIndex = 2, Parent = dayGroup }, rgb(255, 211, 107))
Hud.day = dayGroup

-- under it: the list of the lesson, or of the ruined place the player is in
local goalBox = group({ Position = px(12, 134), Size = px(236, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false })
Kit.picture("card", { Size = UDim2.fromScale(1, 1), Parent = goalBox }, 0.42)
art(goalBox, "quest_marker", 7, 9, 34, 34)
art(goalBox, "icon_pin", 16, 18, 16, 16)
local goalIn = make("Frame", { Position = px(48, 10), Size = px(176, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = goalBox })
make("UIPadding", { PaddingBottom = UDim.new(0, 12), Parent = goalIn })
make("Frame", { Size = px(1, 40), BackgroundTransparency = 1, Parent = goalIn }) -- never shorter than its marker
-- the player can fold it into a small square with its arrow button, and the whole square opens it again.
-- On a phone it folds by itself after a few seconds
local folded, small, folding = false, false, 0
local SQUARE = 52
local foldB = make("TextButton", { AnchorPoint = V2(1, 0), Position = U(1, 0, 0, 0), Size = px(46, 40), BackgroundTransparency = 1, Text = "", ZIndex = 6, Parent = goalBox })
local arrow = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(1, -21, 0, 19), Size = px(16, 16), BackgroundTransparency = 1, Rotation = 180, ZIndex = 7, Parent = goalBox })
for side = -1, 1, 2 do make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, side * 3.4, 0.5, 0), Size = px(11, 3.5), Rotation = -45 * side, BackgroundColor3 = col.gold, Round = 2, ZIndex = 7, Parent = arrow }) end
local newDot = make("Frame", { Position = U(1, -15, 0, 5), Size = px(10, 10), BackgroundColor3 = col.berry, Round = 5, Visible = false, ZIndex = 7, Parent = goalBox }) -- something changed while it was folded
local function squeeze(on: boolean)
	if on == small then return end
	small = on
	folding += 1
	local turn = folding
	local scale = goalBox.AbsoluteSize.X / goalBox.Size.X.Offset
	local high = goalBox.AbsoluteSize.Y / scale
	newDot.Visible = false
	goalBox.AutomaticSize, goalBox.Size, goalBox.ClipsDescendants = Enum.AutomaticSize.None, px(goalBox.Size.X.Offset, high), true
	Kit.tween(arrow, 0.22, { Rotation = on and 0 or 180, Position = on and U(1, -13, 1, -12) or U(1, -21, 0, 19) })
	foldB.Size = on and UDim2.fromScale(1, 1) or px(46, 40)
	task.spawn(function()
		goalIn.Visible = true
		if not on then game:GetService("RunService").Heartbeat:Wait() end -- its text is measured again
		if folding ~= turn then return end
		Kit.tween(goalBox, 0.22, { Size = on and px(SQUARE, SQUARE) or px(236, math.max(SQUARE, goalIn.AbsoluteSize.Y / scale + 10)) })
		task.wait(0.24)
		if folding ~= turn then return end
		goalBox.ClipsDescendants = false
		if on then goalIn.Visible = false else goalBox.AutomaticSize, goalBox.Size = Enum.AutomaticSize.Y, px(236, 0) end
	end)
end
local goalHead = make("TextLabel", { Size = U(1, -24, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Font = Kit.head, TextSize = 14, TextColor3 = col.gold, Text = "", TextXAlignment = LEFT, Parent = goalIn })
local goal = make("TextLabel", { Position = px(0, 23), Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 15, TextColor3 = col.text, TextWrapped = true, RichText = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, Parent = goalIn })

-- the tutorial's checklist takes the note's place while there is one: { title, { text, done }, ... }
local checks = make("Frame", { Position = px(0, 26), Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, Parent = goalIn }, { Kit.list(nil, 4) })
local checked = ""
function Hud.checklist(list)
	Hud.tutor = list
	local key = ""
	for i, q in list or {} do key ..= i == 1 and q or q[1] .. tostring(q[2]) end
	if key ~= checked then
		checked = key
		for _, c in checks:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
		for i, q in list or {} do
			if i > 1 then
				local r = make("Frame", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = checks })
				Kit.picture(q[2] and "check_done" or "check_empty", { Size = px(18, 18), Parent = r })
				make("TextLabel", { Position = px(24, 1), Size = U(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 15, TextColor3 = col.text, TextTransparency = q[2] and 0.45 or 0, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = q[1], Parent = r })
			end
		end
	end
	Hud.goals()
end

-- top center: the Heart Tree, and a thin golden line that fills for the Sunburst
local treeGroup = group({ AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 8), Size = px(330, 36) })
local hpFill, hpIn = Kit.line({ Position = px(16, 7), Size = U(1, -16, 0, 20), Parent = treeGroup }, rgb(240, 120, 178))
local treeLabel = words(treeGroup, 42, 7, 120, 20, 14)
local hpText = make("TextLabel", { Position = px(16, 7), Size = U(1, -16, 0, 20), Font = Kit.head, TextSize = 14, Outline = 1.5, ZIndex = 3, Parent = treeGroup })
local sunFill = Kit.line({ Position = px(34, 29), Size = U(1, -46, 0, 6), Parent = treeGroup }, rgb(255, 211, 107))
local treeDisc = make("Frame", { Size = px(36, 36), BackgroundColor3 = rgb(20, 23, 28), Round = 18, Line = rgb(255, 140, 195), ZIndex = 3, Parent = treeGroup })
art(treeDisc, "icon_tree", 4, 3, 28, 28, nil, nil, 4)

-- top right: the wave
local waveGroup = group({ AnchorPoint = V2(1, 0), Position = U(1, -14, 0, 14), Size = px(204, 46), Visible = false })
Kit.pill({ Size = UDim2.fromScale(1, 1), Parent = waveGroup })
art(waveGroup, "icon_skull", 6, 5, 36, 36)
local waveText = words(waveGroup, 48, 4, 200, 20, 17, col.gold)
local waveLeft = words(waveGroup, 48, 23, 120, 17, 13)
local waveFrom = words(waveGroup, 84, 23, 110, 17, 13, rgb(255, 122, 102), RIGHT)

-- bottom center: seeds. Bottom left: health, ammo and the weapons in hand, so the middle and lower right stay clear for the gun
local function slot(parent, x: number, size: number, i: number | string, key: string, fn)
	local b = make("TextButton", { Position = px(x, 0), Size = px(size, size), BackgroundTransparency = 1, AutoButtonColor = false, Parent = parent })
	local plate = Kit.pill({ Size = UDim2.fromScale(1, 1), Parent = b }, 9)
	Kit.icon(key, { Size = U(1, -10, 1, -12), Position = px(5, 5), ZIndex = 2, Parent = b })
	local n = make("TextLabel", { AnchorPoint = V2(1, 1), Position = U(1, -3, 1, 1), Size = px(size, 16), Font = Kit.head, TextSize = 13, TextXAlignment = RIGHT, Outline = 1.5, ZIndex = 3, Parent = b })
	make("TextLabel", { Position = px(5, 1), Size = px(12, 14), Font = Kit.head, TextSize = 11, TextColor3 = col.dim, Outline = 1.5, Text = tostring(i), ZIndex = 3, Parent = b })
	b.Activated:Connect(fn)
	return { button = b, count = n, line = plate.UIStroke, edge = GREY }
end
local function mark(s, on: boolean) s.line.Color, s.line.Thickness = on and col.gold or s.edge, on and 3 or 2 end
local seeds = group({ AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -14), Size = px(#C.CropOrder * 54 - 4, 50) }, 1.4)
local slots = {}
for i, id in C.CropOrder do slots[id] = slot(seeds, (i - 1) * 54, 50, i, "S_" .. id:upper(), function() Hud.pick(id) end) end
local seedName = make("TextLabel", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 0, -4), Size = px(300, 18), Font = Kit.head, TextSize = 15, Outline = 2, Parent = seeds })

local arms = group({ AnchorPoint = V2(0, 1), Position = U(0, 14, 1, -52), Size = px(400, 60), Visible = false })
local gunName = make("TextLabel", { Position = px(2, -20), Size = px(300, 18), Font = Kit.head, TextSize = 15, TextXAlignment = LEFT, Outline = 2, Parent = arms })
local armSlots, armCount = {}, ""
function Hud.equip(_id: string) end -- set by Start
local function place()
	local owned = C.arsenal(Kit.profile)
	for i, id in owned do if armSlots[id] then armSlots[id].button.Position = px((i - 1) * 66, 0) end end
	arms.Size = px(#owned * 66 - 6, 60)
end
local function drawArms()
	local owned = C.arsenal(Kit.profile)
	local key = table.concat(owned, " ")
	if key ~= armCount then
		armCount = key
		for _, s in armSlots do s.button:Destroy() end
		armSlots = {}
		for i, id in owned do
			local s = slot(arms, (i - 1) * 66, 60, i, "W_" .. id:upper(), function() Hud.equip(id) end)
			if C.Weapons[id].rarity > 1 then s.edge = Loot.Rarity[C.Weapons[id].rarity].color end
			armSlots[id] = s
		end
	end
	arms.Visible = Kit.armed()
	place()
	for id, s in armSlots do
		local a = Kit.ammo[id]
		s.count.Text = C.Weapons[id].melee and "" or a and tostring(a.mag + a.reserve) or ""
		mark(s, id == Hud.held)
	end
end

-- How to get back to farming. The mouse is locked in first person, so the key matters most.
local away = make("TextButton", { AnchorPoint = V2(0, 0.5), Position = U(1, 12, 0.5, 0), Size = px(128, 34), BackgroundTransparency = 1, Visible = false, Parent = arms })
do
	local row = Kit.list(Enum.FillDirection.Horizontal, 7)
	row.HorizontalAlignment, row.VerticalAlignment = Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center
	local holder = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(1.25, 1.25), BackgroundTransparency = 1, ZIndex = 2, Parent = away }, { row })
	make("UIScale", { Scale = 0.8, Parent = holder })
	Kit.key({ LayoutOrder = 1, Parent = holder }, "G", "D-pad down")
	make("TextLabel", { LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = px(0, 28), Font = Kit.head, TextSize = 18, Text = "Put away", Outline = 2, Parent = holder })
end
local awayBack = Kit.picture("btn_slate", { Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = away }, 0.4)
away.Activated:Connect(function() Kit.draw(false) end)

local health = group({ AnchorPoint = V2(0, 1), Position = U(0, 14, 1, -10), Size = px(226, 28) })
local healthFill, healthBar = Kit.line({ Position = px(14, 5), Size = U(1, -14, 0, 17), Parent = health }, rgb(226, 72, 61))
art(health, "icon_heart", -2, -1, 29, 29, nil, nil, 3)
local healthText = make("TextLabel", { Position = px(20, 5), Size = U(1, -20, 0, 17), Font = Kit.head, TextSize = 13, Outline = 1.5, ZIndex = 3, Parent = health })
Hud.health = health
local ammo = group({ AnchorPoint = V2(0, 1), Position = U(0, 290, 1, -8), Size = px(122, 40), Visible = false })
Kit.pill({ Size = UDim2.fromScale(1, 1), Parent = ammo })
art(ammo, "icon_ammo", 5, 5, 28, 28)
local magText = make("TextLabel", { Position = px(38, 0), Size = U(1, -42, 1, -1), Font = Kit.head, TextSize = 24, RichText = true, TextXAlignment = LEFT, Outline = 2, ZIndex = 3, Parent = ammo })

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
local under = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.3, 38), Size = UDim2.new(0.8, 0, 0, 90), TextSize = 24, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTransparency = 1, ZIndex = 51, Parent = gui }, { make("UISizeConstraint", { MaxSize = V2(900, 90) }) })
local underLine = make("UIStroke", { Thickness = 2, Color = col.bg, Transparency = 1, Parent = under })

local toasts = group({ AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 132), Size = px(560, 200), ZIndex = 40 }, 1.1) -- under the compass
local tl = Kit.list(nil, 6, Enum.HorizontalAlignment.Center)
tl.VerticalAlignment = Enum.VerticalAlignment.Top
tl.Parent = toasts
local order = 0

function Hud.toast(text: string, kind: string?)
	text = Kit.say(text)
	order += 1
	local t = Kit.picture("distance_tag", { LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.X, Size = px(0, 36), ZIndex = 40, Parent = toasts }, 0.5)
	-- numbers stand out in gold
	local shown = text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub("[%+%-]?%d[%d:,%.]*%%?", function(n) return '<font color="#FFC84A">' .. n .. "</font>" end)
	local label = make("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = U(0, 0, 1, -2), Font = Kit.head, RichText = true, Text = shown, TextColor3 = col[kind or "text"] or col.text, TextSize = 16, Outline = 1.5, Parent = t })
	make("UIPadding", { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24), Parent = t })
	local all = {}
	for _, o in toasts:GetChildren() do if o:IsA("GuiObject") then table.insert(all, o) end end
	if #all > 4 then for _, o in all do if o.LayoutOrder <= order - 4 then o:Destroy() end end end
	task.delay(2.8, function()
		if not t.Parent then return end
		Kit.tween(label.UIStroke, 0.4, { Transparency = 1 })
		Kit.tween(label, 0.4, { TextTransparency = 1 })
		Kit.tween(t, 0.4, { ImageTransparency = 1 }).Completed:Once(function() t:Destroy() end)
	end)
end

function Hud.banner(text: string, sub: string?, color: Color3?, hold: number?)
	banner.Text, under.Text = text, Kit.say(sub or "")
	banner.TextColor3 = color or col.text
	banner.TextTransparency, under.TextTransparency, bannerLine.Transparency = 1, 1, 1
	-- under the "stay inside" plate and the messages, or under a big card
	local low = Hud.newsUp and 190 or os.clock() - Hud.stayAt < 4 and 130 or 0
	Hud.bannerEnds = os.clock() + (hold or 2.6) + 0.5
	banner.Position, under.Position = U(0.5, 0, 0.33, low), U(0.5, 0, 0.3, low + 38)
	Kit.tween(banner, 0.45, { TextTransparency = 0, Position = U(0.5, 0, 0.3, low) }, Enum.EasingStyle.Back)
	Kit.tween(bannerLine, 0.45, { Transparency = 0 })
	underLine.Transparency = 1
	Kit.tween(under, 0.6, { TextTransparency = 0 })
	Kit.tween(underLine, 0.6, { Transparency = 0.2 })
	local mine = text .. os.clock()
	Hud.bannerId = mine
	task.delay(hold or 2.6, function()
		if Hud.bannerId ~= mine then return end
		Kit.tween(banner, 0.6, { TextTransparency = 1 })
		Kit.tween(bannerLine, 0.6, { Transparency = 1 })
		Kit.tween(under, 0.6, { TextTransparency = 1 })
		Kit.tween(underLine, 0.6, { Transparency = 1 })
	end)
end

-- SOMETHING NEW: a big card in the middle of the screen, one after another. { head, icon, name, text, color }
local news, showing, newsCard = {}, false, nil
local function nextNews()
	showing = true
	while #news > 0 do
		while Hud.busy or (covered_() and not Kit.night()) or os.clock() < (Hud.bannerEnds or 0) do task.wait(0.2) end
		Hud.newsUp = true
		local q = table.remove(news, 1)
		local color = q.color or col.gold
		local card = group({ AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.32, 0), Size = px(470, 176), ZIndex = 45 }, 1)
		local scale = card:FindFirstChildOfClass("UIScale")
		groups[scale] = nil
		newsCard = card
		local big = touch() and 0.85 or 0.8
		scale.Scale = 0.4
		Kit.picture("card", { Size = U(1, 0, 1, -22), Position = px(0, 22), ZIndex = 45, Parent = card }, 0.7)
		local ribbon = make("Frame", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 0), Size = px(320, 42), BackgroundColor3 = color:Lerp(rgb(30, 20, 16), 0.45), Round = 10, Line = color, ZIndex = 46, Parent = card })
		make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 23, Text = q.head, Outline = 2, ZIndex = 47, Parent = ribbon })
		local box = make("Frame", { Position = px(20, 54), Size = px(104, 104), BackgroundTransparency = 1, ZIndex = 46, Parent = card })
		Kit.picture("slot", { Size = UDim2.fromScale(1, 1), ZIndex = 46, Parent = box }, 0.6)
		if Kit.Art.ITEMS[q.icon] then Kit.picture(q.icon, { Position = px(12, 12), Size = U(1, -24, 1, -24), ZIndex = 47, Parent = box })
		else Kit.icon(q.icon, { Position = px(6, 6), Size = U(1, -12, 1, -12), ZIndex = 47, Parent = box }) end
		make("TextLabel", { Position = px(138, 52), Size = px(316, 34), Font = Kit.head, TextSize = 27, TextScaled = true, Text = q.name, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.25), Outline = 2, TextXAlignment = LEFT, ZIndex = 47, Parent = card }, { make("UITextSizeConstraint", { MaxTextSize = 27 }) })
		make("TextLabel", { Position = px(138, 88), Size = px(316, 74), TextSize = 18, TextWrapped = true, Text = Kit.say(q.text or ""), TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 47, Parent = card })
		-- what was in it, each with its picture and in its own color
		for i, it in q.items or {} do
			if i > 6 then break end
			local x, y = 138 + (i - 1) % 2 * 160, 88 + (i - 1) // 2 * 28
			local text, tint = lootText(it)
			lootIcon(it[1], { Position = px(x, y), Size = px(26, 26), ZIndex = 47, Parent = card })
			make("TextLabel", { Position = px(x + 31, y), Size = px(126, 26), Font = Kit.head, TextSize = 17, TextScaled = true, Text = text, TextColor3 = tint, Outline = 1.5, TextXAlignment = LEFT, ZIndex = 47, Parent = card }, { make("UITextSizeConstraint", { MaxTextSize = 17 }) })
		end
		if q.button and not Kit.armed() then
			local b = Kit.button({ AnchorPoint = V2(1, 1), Position = U(1, -18, 1, -12), Size = px(150, 40), ZIndex = 48, Parent = card }, col.leaf, q.button[1], 18)
			b.Activated:Connect(function() b.Visible = false Kit.sound("click") q.button[2]() end)
		end
		Kit.tween(scale, 0.35, { Scale = big }, Enum.EasingStyle.Back)
		Kit.sound("coin", nil, 0.7)
		-- walk: a few steps put the card away, so it is never in the way
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local from, t, ends = root and root.Position, os.clock(), q.button and 6 or #news > 1 and 1.8 or q.hold or 3
		while os.clock() - t < ends do
			task.wait(0.1)
			if q.walk and from and root.Parent and os.clock() - t > 0.7 and (root.Position - from).Magnitude > 5 then break end
		end
		Kit.tween(scale, 0.25, { Scale = 0.3 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
		card:Destroy()
		newsCard = nil
		Hud.newsUp = false
	end
	showing = false
end
function Hud.got(q)
	table.insert(news, q)
	if not showing then task.spawn(nextNews) end
end

-- WHAT WAS PICKED UP: one line for each thing, with its picture, right of the middle
local pile = group({ AnchorPoint = V2(0, 1), Position = U(0.5, 150, 0.7, 0), Size = px(250, 240), ZIndex = 20 }, 1.15)
do
	local l = Kit.list(nil, 5)
	l.VerticalAlignment, l.Parent = Enum.VerticalAlignment.Bottom, pile
end
local piled = 0
function Hud.loot(items)
	for i, it in items do
		task.delay((i - 1) * 0.25, function()
			piled += 1
			local text, tint = lootText(it)
			local r = make("Frame", { LayoutOrder = piled, Size = px(0, 42), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = rgb(24, 27, 32), BackgroundTransparency = 0.15, Round = 10, Line = tint:Lerp(rgb(60, 54, 46), 0.4), ZIndex = 20, Parent = pile })
			local grow = make("UIScale", { Scale = 0.4, Parent = r })
			lootIcon(it[1], { Position = px(6, 3), Size = px(36, 36), ZIndex = 21, Parent = r })
			make("TextLabel", { Position = px(48, 0), Size = px(0, 42), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 19, Text = text .. "   ", TextColor3 = tint, Outline = 1.5, ZIndex = 21, Parent = r })
			Kit.tween(grow, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			task.wait(4.5)
			Kit.tween(grow, 0.2, { Scale = 0 }, Enum.EasingStyle.Quad).Completed:Once(function() r:Destroy() end)
		end)
	end
end

-- WHO IS COMING: one line under the clock with every kind in the wave and its gates.
-- With the mouse on it, or after a tap, a card below says how to deal with each of them
local soon = group({ AnchorPoint = V2(1, 0), Position = U(1, -14, 0, 69), Size = px(262, 46), Visible = false })
local soonB = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = soon })
Kit.pill({ Size = UDim2.fromScale(1, 1), Parent = soon })
local soonIn = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = soon })
local coming = group({ AnchorPoint = V2(1, 0), Position = U(1, -14, 0, 170), Size = px(262, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 9 }, 1.25)
Kit.pill({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.05, Parent = coming })
local comingIn = make("Frame", { Position = px(12, 8), Size = px(238, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = coming }, { Kit.list(nil, 3) })
make("UIPadding", { PaddingBottom = UDim.new(0, 14), Parent = comingIn })
local peek, peekTill = false, 0
soonB.MouseEnter:Connect(function() peek = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse end)
soonB.MouseLeave:Connect(function() peek = false end)
soonB.Activated:Connect(function() if not peek then peekTill = os.clock() < peekTill and 0 or os.clock() + 7 end end)
function Hud.nextWave(_w: number, _total: number, kinds, head: string, _hold: number?, names)
	for _, c in comingIn:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	soonIn:ClearAllChildren()
	local where = names and #names > 3 and "All four" or names and table.concat(names, ", ") or ""
	if names then
		Hud.from = {}
		for _, n in names do Hud.from[n] = true end
	end
	-- where they will come from, so turrets can go where they are needed
	-- a phone has no room for the gates here: the compass shows them
	local small = touch()
	local wide = names and not small and math.clamp(#where * 8 + 12, 52, 120) or 0
	-- wider when many kinds come
	local full = small and 16 + math.max(3, #kinds) * 44 or math.clamp(wide + 20 + #kinds * 48, 262, 350)
	soon.Size = px(full, 46)
	local gate = words(soonIn, full - 8 - wide, 5, wide, 20, 15, rgb(255, 122, 102), RIGHT)
	gate.Text, gate.TextScaled = small and "" or where, true
	make("UITextSizeConstraint", { MaxTextSize = 15, Parent = gate })
	words(soonIn, full - 8 - wide, 24, wide, 15, 12, col.dim, RIGHT, false).Text = names and not small and (#names > 1 and "gates" or "gate") or ""
	make("TextLabel", { LayoutOrder = 0, Size = U(1, 0, 0, 22), Font = Kit.head, TextSize = 17, TextColor3 = col.gold, Text = head, TextXAlignment = LEFT, Outline = 1.5, ZIndex = 3, Parent = comingIn })
	local step = math.min(56, (full - 14 - wide) / math.max(1, #kinds))
	for i, q in kinds do
		local d = C.Zombies[q[1]]
		local pic = "Z_" .. (d.model or (d.look or q[1]):upper())
		Kit.icon(pic, { Position = px(6 + (i - 1) * step, 3), Size = px(38, 38), ZIndex = 2, Parent = soonIn })
		words(soonIn, 6 + (i - 1) * step + math.min(28, step - 16), 24, 40, 18, 13, d.boss and col.bad or col.text).Text = "x" .. q[2]
		if i > (touch() and 4 or 7) then continue end
		local r = make("Frame", { LayoutOrder = i, Size = U(1, 0, 0, 38), BackgroundTransparency = 1, Parent = comingIn })
		Kit.icon(pic, { Size = px(36, 36), ZIndex = 3, Parent = r })
		words(r, 42, 0, 196, 20, 16, d.boss and col.bad or d.tint and d.tint:Lerp(Color3.new(1, 1, 1), 0.35) or col.text).Text = (q[2] > 1 and q[2] .. " " or "") .. d.name .. (q[2] > 1 and "s" or "")
		words(r, 42, 18, 196, 16, 13, col.dim, LEFT, false).Text = d.boss and "Boss" or C.ZombieTips[q[1]] or ""
	end
end

-- BUILDING TIME: the clock and the Ready button, in the corner where the wave plate is during a wave
local plan = group({ AnchorPoint = V2(1, 0), Position = U(1, -14, 0, 14), Size = px(262, 50), Visible = false, ZIndex = 8 })
Kit.pill({ Size = UDim2.fromScale(1, 1), Parent = plan })
local planTime = make("TextLabel", { Position = px(12, 2), Size = px(110, 28), Font = Kit.head, TextSize = 25, TextColor3 = col.gold, TextXAlignment = LEFT, Outline = 2, ZIndex = 9, Parent = plan })
local planSub = make("TextLabel", { Position = px(12, 28), Size = px(112, 16), TextSize = 13, TextColor3 = col.dim, TextXAlignment = LEFT, ZIndex = 9, Parent = plan })
local readyB, readyText = Kit.button({ AnchorPoint = V2(1, 0.5), Position = U(1, -8, 0.5, 0), Size = px(122, 38), ZIndex = 9, Parent = plan }, col.leaf, "Ready", 17)
Kit.guide(readyB, "ready")
local asking = false
local function ready()
	if asking or not State:GetAttribute("Building") or not Kit.night() then return end
	asking = true
	Kit.sound("click")
	pcall(Kit.call, "ready")
	asking = false
end
readyB.Activated:Connect(ready)
UIS.InputBegan:Connect(function(i, used) if not used and (i.KeyCode == Enum.KeyCode.H or i.KeyCode == Enum.KeyCode.ButtonSelect) then ready() end end)
local beat = -1
RunService.Heartbeat:Connect(function()
	local ends = State:GetAttribute("BuildEnds")
	local on = Kit.night() and State:GetAttribute("Building") == true and ends ~= nil and not Hud.busy
	plan.Visible, waveGroup.Visible = on, Kit.night() and not on
	soon.Visible = on and soonIn:FindFirstChildWhichIsA("GuiObject") ~= nil
	coming.Visible = soon.Visible and (peek or os.clock() < peekTill)
	treeGroup.Visible = not Kit.hub()
	if not on then return end
	local left = math.max(0, math.ceil(ends - workspace:GetServerTimeNow()))
	planTime.Text = string.format("%d:%02d", left // 60, left % 60)
	planTime.TextColor3 = left <= 10 and col.bad or col.gold
	if left ~= beat and left <= 5 and left > 0 then Kit.sound("click", nil, 1.5) end
	beat = left
	local n, all, mine = 0, 0, Kit.player:GetAttribute("Ready") == true
	for _, p in game:GetService("Players"):GetPlayers() do all += 1 if p:GetAttribute("Ready") then n += 1 end end
	local wave = (State:GetAttribute("Wave") or 0) + 1
	planSub.Text = all > 1 and n .. " of " .. all .. " ready" or "until wave " .. wave
	readyText.Text = mine and "Not yet" or touch() and "Ready" or UIS.PreferredInput == Enum.PreferredInput.Gamepad and "Ready (Select)" or "Ready (H)"
end)

-- THE TREE IS BEING HIT: a red plate under the compass for as long as it goes on
local alarm = make("Frame", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 110), Size = px(410, 46), BackgroundColor3 = rgb(150, 26, 20), BackgroundTransparency = 0.08, Round = 12, Line = rgb(255, 190, 120), Visible = false, ZIndex = 42, Parent = gui })
Kit.picture("icon_tree", { Position = px(8, 5), Size = px(36, 36), ZIndex = 43, Parent = alarm })
local alarmText = make("TextLabel", { Position = px(50, 2), Size = U(1, -58, 1, -4), Font = Kit.head, TextSize = 20, TextScaled = true, Outline = 2, ZIndex = 43, Parent = alarm }, { make("UITextSizeConstraint", { MaxTextSize = 20 }) })
local alarmAt, alarmSide = -99, nil
function Hud.treeAlarm(side: string) alarmSide = side alarmAt = os.clock() end
function Hud.treeHit() alarmAt = os.clock() end
RunService.Heartbeat:Connect(function()
	local on = Kit.night() and os.clock() - alarmAt < 3.5
	alarm.Visible = on
	alarm.Position = U(0.5, 0, 0, (Hud.low or 132) - 22)
	if not on then return end
	alarmText.Text = "The Heart Tree is under attack" .. (alarmSide and ": " .. alarmSide .. " side" or "") .. "!"
	alarm.BackgroundColor3 = rgb(150, 26, 20):Lerp(rgb(226, 60, 40), math.sin(os.clock() * 8) * 0.5 + 0.5)
end)

function Hud.fade(hold: number)
	Kit.tween(fade, 0.9, { BackgroundTransparency = 0 })
	task.delay(hold, function() Kit.tween(fade, 1.2, { BackgroundTransparency = 1 }) end)
end

local downAt = -9
local body, told = 0, 0
-- reminds a new player who only ever hits the body
local function headshot(head: boolean)
	if head then body = 0 return end
	body += 1
	if body >= 14 and told < 3 and (State:GetAttribute("Day") or 1) <= 3 then
		body, told = 0, told + 1
		Hud.toast(touch() and "Aim for the head! Headshots do about double damage. Tap the aim button to shoot straighter" or "Aim for the head! Headshots do about double damage. Hold the right mouse button to shoot straighter", "gold")
	end
end
function Hud.hit(head: boolean)
	headshot(head)
	if os.clock() - downAt < 0.2 then return end -- the red mark of a kill stays a moment
	hitMark.TextColor3, hitMark.TextSize = head and col.gold or col.text, 40
	hitMark.TextTransparency = 0
	Kit.tween(hitMark, 0.22, { TextTransparency = 1 })
end
-- a zombie this player brought down: a bigger red mark and a short knock, higher for a headshot
function Hud.down(head: boolean)
	downAt = os.clock()
	hitMark.TextColor3, hitMark.TextSize = col.bad, 62
	hitMark.TextTransparency = 0
	Kit.tween(hitMark, 0.34, { TextTransparency = 1, TextSize = 40 })
	Kit.sound("pop", nil, head and 1.5 or 0.8)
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

local out = nil -- the gun that ran dry
function Hud.gun(id: string, reloading: boolean)
	Hud.held = id
	drawArms()
	local d, a = C.Weapons[id], Kit.ammo[id]
	local level = Kit.profile and Kit.profile.weapons[id] or 0
	gunName.Text = d.name .. (level > 0 and " +" .. level or "")
	gunName.TextColor3 = d.rarity > 1 and Loot.Rarity[d.rarity].color or col.text
	if d.melee then magText.Text = "\u{221E}"
	elseif reloading then magText.Text = '<font size="16">Reloading</font>'
	elseif a then magText.Text = a.mag .. '<font size="15" color="rgb(196,190,180)"> / ' .. a.reserve .. "</font>" end
	local dry = a ~= nil and not d.melee and a.mag + a.reserve <= 0
	magText.TextColor3 = dry and Color3.fromRGB(255, 110, 90) or col.text
	if dry and out ~= id then Hud.toast("Out of ammo. Zombies drop more. Until then, use your melee weapon", "bad") end
	if a or d.melee then out = dry and id or out ~= id and out or nil end
end

local shown = 0
function Hud.refresh()
	local p = Kit.profile
	if not p then return end
	for _, id in C.CropOrder do
		local s, n = slots[id], Kit.count("seed_" .. id)
		s.count.Text = tostring(n)
		s.count.TextColor3 = n > 0 and col.text or col.bad
		mark(s, Hud.seed == id)
	end
	seedName.Text = C.Crops[Hud.seed].name .. " Seeds"
	drawArms()
	Hud.goals()
end

function Hud.story(): string return "" end -- set by Rewards
-- A short guided path for the first days.
local covered = false
covered_ = function() return covered end
local wrote, wroteAt = "", 0
local function goals()
	local p, s = Kit.profile, Hud.steps
	if not p then return end
	if Kit.hub() then goalBox.Visible = false return end
	-- only Juniper's lesson and the list of a ruined place use the box now. There is no "Next step" note (the owner's wish)
	local list = Hud.tutor ~= nil and not (State:GetAttribute("Phase") == "Night" and not State:GetAttribute("Building"))
	goalHead.Text = list and Hud.tutor[1] or ""
	goal.Visible, checks.Visible, goalBox.Visible = false, true, list
end

-- THE QUEST LINE: the one quest the player picked in the Quests menu, in one short line. With nothing picked it can show a short hint
local questLine = group({ Position = px(18, 108), Size = px(0, 24), AutomaticSize = Enum.AutomaticSize.X, Visible = false })
local questPin = art(questLine, "icon_pin", 0, 0, 23, 23, nil, nil, 2)
local questText = make("TextLabel", { Position = px(28, 0), Size = px(0, 23), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 15, RichText = true, Outline = 2, ZIndex = 2, Parent = questLine })
-- HOW MANY TURRETS STAND, while the player is in the arena
local guards = group({ AnchorPoint = V2(1, 0), Position = U(1, -14, 0, 14), Size = px(142, 40), Visible = false })
Kit.pill({ Size = UDim2.fromScale(1, 1), Parent = guards })
Kit.icon("T_CORN", { Position = px(4, 2), Size = px(35, 35), ZIndex = 2, Parent = guards })
local guardText = words(guards, 42, 2, 60, 20, 17)
guardText.RichText = true
words(guards, 42, 21, 60, 14, 12, col.dim, LEFT, false).Text = "Turrets"
local guardFill = Kit.line({ Position = px(94, 15), Size = px(38, 9), Parent = guards }, rgb(255, 181, 46))
-- what would help right now, for a player who picked no quest. Settings can turn these off
local hint, hinted = "", 0
local function hints(): string
	if os.clock() - hinted < 1.5 then return hint end
	hinted = os.clock()
	local p = Kit.profile
	hint = ""
	if not p or p.noHints or Kit.night() then return hint end
	local ripe, dry, grow = 0, 0, 0
	local plots = workspace:FindFirstChild("Farm") and workspace.Farm:FindFirstChild("Plots")
	for _, q in plots and plots:GetChildren() or {} do
		if q:GetAttribute("Crop") then
			grow += 1
			if q:GetAttribute("Ripe") then ripe += 1 elseif not q:GetAttribute("Wet") then dry += 1 end
		end
	end
	local seed = 0
	for _, id in C.CropOrder do seed += Kit.count("seed_" .. id) end
	local have, cap = State:GetAttribute("Turrets") or 0, State:GetAttribute("TurretCap") or 0
	hint = ripe > 0 and "Harvest your ripe crops"
		or dry > 0 and "Water your crops"
		or Hud.stored() > 0 and have < cap and "Place your mixed turret in the arena"
		or (State:GetAttribute("Hour") or 0) > C.WarnHour and "Night is close. Get ready in the arena"
		or grow == 0 and seed > 0 and "Plant your seeds"
		or grow == 0 and p.coins >= 20 and "Buy seeds in town"
		or "Search the ruins for loot"
	return hint
end
local function lines()
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	local clear = not Kit.hub() and not (covered and touch())
	local have, cap = State:GetAttribute("Turrets") or 0, State:GetAttribute("TurretCap") or 0
	guards.Visible = clear and root ~= nil and C.inArena(root.Position)
	guardText.Text = C.tone(tostring(have), have >= cap and col.bad or col.gold) .. " / " .. cap
	guardFill.Size = UDim2.fromScale(math.clamp(have / math.max(1, cap), 0, 1), 1)
	local free = clear and not covered and not Kit.armed() and not Hud.tutor and not Kit.gui:GetAttribute("Building")
	local text = free and Hud.story() or ""
	local tip = text == "" and free and hints() or ""
	questLine.Visible, questText.Text = text ~= "" or tip ~= "", text ~= "" and text or tip
	questPin.ImageColor3 = text ~= "" and Color3.new(1, 1, 1) or rgb(160, 205, 255)
	-- under whatever stands in the upper right corner: the clock and the zombies, the wave, or on a phone by day the Menu button
	local z = Kit.zoom()
	local k = touch() and 0.8 * z or 1
	guards.Position = U(1, touch() and -8 * z or -14, 0, soon.Visible and (touch() and 8 * z + 107 * k or 121) or plan.Visible and (touch() and 8 * z + 56 * k or 70) or waveGroup.Visible and (touch() and 8 * z + 52 * k or 66) or touch() and 62 * z or 14)
end

function Hud.goals()
	goals()
	lines()
	-- while building, the number keys pick turrets, so the seeds step aside
	seeds.Visible = not covered and not Kit.armed() and not Kit.hub() and not Kit.gui:GetAttribute("Building")
	-- a phone has no room to keep it up: it shows for a few seconds whenever it changes. Distances change all the time and don't count
	local key = goalHead.Text .. checked
	if key ~= wrote then
		if folded and wrote ~= "" then newDot.Visible = true end
		wrote, wroteAt = key, os.clock()
	end
	local fold = folded or touch() and not Hud.tutor and os.clock() - wroteAt > 8
	squeeze(fold)
	-- on touch screens the turret card stands in the same place
	local stats = touch() and Kit.gui:FindFirstChild("TurretCard")
	if covered or stats and stats.Visible then goalBox.Visible = false end
end

foldB.Activated:Connect(function()
	Kit.sound("click")
	folded = not small
	wroteAt = os.clock()
	Hud.goals()
end)

-- The seed bar steps aside while a menu or conversation is open.
function Hud.cover(on: boolean)
	on = on or Hud.busy == true -- a crate is being opened
	covered = on
	banner.Visible, under.Visible = not on, not on
	local place = gui:FindFirstChild("PlaceBar") -- the bar for placing a turret waits under an open page
	if place then place.Visible = not on and gui:GetAttribute("Placing") == true end
	if newsCard then newsCard.Visible = not on or Kit.night() end -- it doesn't lie over an open page
	health.Visible = not on and not Kit.hub()
	Hud.goals()
end
-- the depot has no clock, tree or crops
local function hub()
	dayGroup.Visible = not Kit.hub()
	Hud.cover(covered)
	Hud.goals()
end
State:GetAttributeChangedSignal("Role"):Connect(hub)

-- "Stay inside until dawn", when the barrier shuts and when someone walks into it
local stay = Kit.picture("banner_stay_inside", { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 112), Size = px(480, 82), ImageTransparency = 1, ZIndex = 41, Parent = gui })
function Hud.stay()
	if os.clock() - Hud.stayAt < 7 then return end
	Hud.stayAt = os.clock()
	stay.Position = U(0.5, 0, 0, (Hud.low or 112) - 2)
	stay.Size = px(570, 98)
	Kit.tween(stay, 0.25, { ImageTransparency = 0, Size = px(480, 82) }, Enum.EasingStyle.Back)
	toasts.Position = U(0.5, 0, 0, (Hud.low or 132) + 86) -- messages move under it
	task.delay(3.6, function()
		Kit.tween(stay, 0.5, { ImageTransparency = 1 })
		task.wait(0.5)
		toasts.Position = U(0.5, 0, 0, Hud.low or 132)
	end)
end

local function phase()
	local armed = Kit.armed()
	Hud.cover(covered)
	ammo.Visible, cross.Visible = armed, armed
	Hud.fit()
	drawArms()
	-- weapons cannot be put away at night, so the prompt is for the day only
	away.Visible = Kit.drawn
	Hud.goals()
end

-- names a ruined place the first time the player walks into it, and lists what there is to do while inside
local seen = {}
Hud.clear = {} -- names of the places cleared today, set by Rewards
State:GetAttributeChangedSignal("Day"):Connect(function() Hud.clear = {} end)
local site
local function chores(p)
	local prof = Kit.profile
	if not prof or Hud.tutor and Hud.tutor ~= site then return end
	local list
	if p then
		list = { p.name }
		if p.chest then table.insert(list, { "Find and open the survivor's stash", prof.chests[p.chest] == true }) end
		if Notes[p.id] then table.insert(list, { "Read the letter beside the stash", prof.notes ~= nil and prof.notes[p.id] ~= nil }) end
		local things, left = Scav.list(p.id), 0
		for _, q in things do if Scav.wait(prof, q.key) == 0 then left += 1 end end
		if #things > 0 then table.insert(list, { "Search what is lying around (" .. #things - left .. " of " .. #things .. ")", left == 0 }) end
		if Scav.Puzzles[p.id] then table.insert(list, { "Get into the " .. Scav.Puzzles[p.id].name:lower(), State:GetAttribute("Solved_" .. p.id) == true }) end
		if p.danger then table.insert(list, { "Defeat the zombies here", Hud.clear[p.name] == true }) end
		if #list < 2 then list = nil end
	end
	if not list and not site then return end
	site = list
	Hud.checklist(list)
end
local function places()
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if not root or Kit.night() or Kit.hub() then return chores(nil) end
	local here
	for _, p in Places.Points do
		if (root.Position - Vector3.new(p.x, root.Position.Y, p.z)).Magnitude < p.r then here = p end
		if not seen[p.name] and (root.Position - Vector3.new(p.x, root.Position.Y, p.z)).Magnitude < p.r then
			seen[p.name] = true
			Hud.banner(p.name, p.sub, Color3.fromRGB(240, 206, 140), 3.4)
		end
	end
	-- the towns and the landmarks of the map have names too
	for _, p in Places.Map.marks do
		local far = p.id == "town" and 190 or 105
		if not seen[p.name] and math.abs(root.Position.X - p.x) < far and math.abs(root.Position.Z - p.z) < far then
			seen[p.name] = true
			if p.x * p.x + p.z * p.z > 640000 or p.id == "mill" then Hud.banner(p.name, p.sub, Color3.fromRGB(240, 206, 140), 3.4) end
		end
	end
	chores(here)
end

game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(function() task.defer(function() Hud.fit() end) end)
-- touch screens get bigger pieces, with health under the day and the weapons in the middle, clear of the thumbs
local function fit()
	local t = touch()
	local k, z = Kit.tall(), Kit.zoom()
	for scale, big in groups do scale.Scale = t and big * k or 1 end
	local function set(g, pc: number, phone: number) g:FindFirstChildOfClass("UIScale").Scale = t and phone * z or pc end
	local ui = gui:FindFirstChildOfClass("UIScale")
	local s = ui and ui.Scale or 1
	local view = workspace.CurrentCamera.ViewportSize.X
	local wide = (gui.AbsoluteSize.X > 100 and gui.AbsoluteSize.X or view) / s
	-- Roblox's own buttons take a fixed strip at the top, which is a bigger share of a small screen
	local top = math.max(t and 44 * z or 58, ((t and game:GetService("GuiService"):GetGuiInset().Y or 52) + 2) / s)
	set(dayGroup, 1, 0.86)
	dayGroup.Position = px(t and 8 * z or 14, top)
	-- what is in the middle ends before the plates in the two upper corners
	Hud.mid = math.min(t and 135 * z or 190, wide / 2 - (t and 236 * z or 350))
	set(treeGroup, 1, 0.9)
	treeGroup.Position, treeGroup.Size = U(0.5, 0, 0, t and 4 * z or 8), px(math.min(t and 266 or 330, Hud.mid * 2 / (t and 0.9 * z or 1)), 36)
	set(health, Kit.armed() and 1.2 or 1, 0.9)
	health.Size = px(t and 170 or 226, 28)
	health.AnchorPoint, health.Position = V2(0, t and 0 or 1), t and px(8 * z, top + 43 * z) or U(0, 14, 1, -10)
	set(questLine, 1, 0.84)
	questLine.Position = t and px(10 * z, top + 72 * z) or px(18, top + 50)
	goalBox.Position = t and px(8 * z, top + 72 * z) or px(14, top + 56)
	Hud.low = t and math.floor(92 * z) or 122 -- where messages start, under the compass and what hangs from it
	toasts.Position = U(0.5, 0, 0, Hud.low)
	local edge, up = t and -8 * z or -14, t and 8 * z or 14
	for _, g in { plan, soon, waveGroup, guards } do set(g, 1, 0.8) end
	plan.Position, waveGroup.Position = U(1, edge, 0, up), U(1, edge, 0, up)
	soon.Position = U(1, edge, 0, t and up + 0.8 * z * 55 or 69)
	coming.Position = t and U(1, edge - 220 * z, 0, 100 * z) or U(1, edge, 0, 168)
	set(seeds, 1, k > 1 and 1.05 or 0.8)
	seeds.Position = U(0.5, t and -12 * z or 0, 1, t and -7 * z or -14)
	set(arms, 1.15, k > 1 and 0.95 or 0.77)
	set(ammo, 1.15, k > 1 and 1.1 or 0.92)
	arms.AnchorPoint, arms.Position = V2(t and 0.5 or 0, 1), t and U(0.5, (k > 1 and -70 or -58) * z, 1, -7 * z) or U(0, 14, 1, -52)
	ammo.AnchorPoint, ammo.Position = V2(0, 1), t and U(0.5, (k > 1 and 32 or 26) * z, 1, -7 * z) or U(0, 300, 1, -8)
	away.Position = t and U(1,14,0.5,-45) or U(1,12,0.5,0)
	away.Size = px(128, t and 42 or 34)
	if Kit.profile then place() end
end
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() task.defer(fit) end)

function Hud.fit() fit() end
function Hud.start()
	fit()
	hub()
	task.spawn(function() while task.wait(1) do places() end end)
	-- the tree's bar flashes whenever it is hurt
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BackgroundColor3 = Color3.new(1, 1, 1), Round = 40, ZIndex = 3, Parent = hpIn })
	local before = State:GetAttribute("TreeHP") or 0
	State:GetAttributeChangedSignal("TreeHP"):Connect(function()
		local hp = State:GetAttribute("TreeHP")
		if hp < before then
			flash.BackgroundTransparency = 0.25
			Kit.tween(flash, 0.3, { BackgroundTransparency = 1 })
			Hud.treeHit()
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
			scrapText.Text = tostring(Kit.count("scrap"))
			-- the plate is as wide as its numbers
			local x = 156 + 10 * math.max(3, #coins.Text)
			scrapArt.Position, scrapText.Position = px(x, 8), px(x + 28, 10)
			dayGroup.Size = px(x + 40 + 10 * math.max(2, #scrapText.Text), 46)
		end
		for _, t in ticks do t[1].Position = UDim2.new(0.5, t[2][1] * (7 + Hud.spread), 0.5, t[2][2] * (7 + Hud.spread)) end
		local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			healthFill.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
			healthText.Text = tostring(math.ceil(hum.Health))
		end
		n += dt
		if n < 0.15 then return end
		n = 0
		local night = Kit.night()
		local hour = State:GetAttribute("Hour") or 6
		dayText.Text = (night and "Night " or "Day ") .. (State:GetAttribute("Practice") and 0 or State:GetAttribute("Day") or 1)
		local h, m = math.floor(hour), math.floor(hour % 1 * 6) * 10
		clock.Text = night and "Stay inside" or string.format("%d:%02d %s", (h - 1) % 12 + 1, m, h < 12 and "am" or "pm")
		-- the small bar fills through the day, and at night through the waves
		local waves = math.max(1, State:GetAttribute("Waves") or 1)
		dayFill.Size = UDim2.fromScale(math.clamp(night and (State:GetAttribute("Wave") or 0) / waves or (hour - C.DawnHour) / (C.DuskHour - C.DawnHour), 0, 1), 1)
		dayFill.BackgroundColor3 = night and rgb(143, 184, 232) or hour > C.WarnHour and rgb(255, 140, 80) or rgb(255, 211, 107)
		sunArt.Visible, moonArt.Visible = not night, night
		local hp, max = State:GetAttribute("TreeHP") or 1, State:GetAttribute("TreeMax") or 1
		hpText.Text = string.format("%d / %d", hp, max)
		hpFill.Size = UDim2.fromScale(math.clamp(hp / max, 0, 1), 1)
		hpFill.BackgroundColor3 = hp / max < 0.35 and col.bad or rgb(240, 120, 178)
		local sun = State:GetAttribute("Sun") or 0
		local full = sun >= C.Tree.pulseNeed
		-- once in every wave
		local round = (State:GetAttribute("Day") or 1) * 10 + (State:GetAttribute("Wave") or 0)
		if full and Kit.fighting() and Hud.sunTold ~= round and (State:GetAttribute("Left") or 0) > 0 then
			Hud.sunTold = round
			task.delay(9, function() if Kit.fighting() and (State:GetAttribute("Sun") or 0) >= C.Tree.pulseNeed then Hud.toast(touch() and "Sunburst is ready! Hold the button at the Heart Tree to burn every zombie" or "Sunburst is ready! Hold E at the Heart Tree to burn every zombie", "gold") end end)
		end
		sunFill.Size = UDim2.fromScale(math.min(1, sun / C.Tree.pulseNeed), 1)
		treeLabel.Text = full and "Sunburst!" or "Lv " .. (State:GetAttribute("TreeLevel") or 1)
		treeDisc.UIStroke.Color = full and col.gold or rgb(255, 140, 195)
		treeLabel.TextColor3 = full and col.gold or col.text
		if night then
			local w = State:GetAttribute("Wave") or 0
			local rest = State:GetAttribute("Building") == true
			waveText.Text = rest and w > 0 and "Wave " .. w .. " cleared" or w == 0 and "Get ready" or "Wave " .. w .. " of " .. waves
			waveLeft.Text = w == 0 and "They are coming" or math.max(0, State:GetAttribute("Left") or 0) .. " left"
			local lanes = State:GetAttribute("Lanes") or ""
			waveFrom.Text = w == 0 and "" or select(2, lanes:gsub(",", "")) > 2 and "All gates" or lanes
			waveGroup.Size = px(math.clamp(104 + (w == 0 and 60 or #waveFrom.Text * 8), 190, 260), 46)
			waveFrom.Position = px(waveGroup.Size.X.Offset - 120, 23)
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
