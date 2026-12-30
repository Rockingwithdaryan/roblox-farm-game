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

-- top left: day, time and coins. It starts below Roblox's own buttons
local dayGroup = group({ Position = px(10, 62), Size = px(226, 66) })
art(dayGroup, "hud_plate", 34, 8, 188, 48, 0.42)
art(dayGroup, "portrait_frame", 0, 0, 64, 64, nil, nil, 2)
local sunArt = art(dayGroup, "icon_sun", 13, 13, 38, 38, nil, nil, 3)
local moonArt = art(dayGroup, "icon_moon", 13, 13, 38, 38, nil, nil, 3)
local dayText = words(dayGroup, 72, 12, 80, 20, 17)
local clock = words(dayGroup, 140, 12, 72, 20, 13, col.dim, RIGHT)
art(dayGroup, "icon_coin", 71, 32, 18, 18)
local coins = words(dayGroup, 92, 31, 80, 20, 16, col.gold)
local dayFill = gauge(dayGroup, 162, 37, 50, 10, rgb(255, 211, 107))

-- under it: what to do next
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
local goalHead = make("TextLabel", { Size = U(1, -24, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Font = Kit.head, TextSize = 14, TextColor3 = col.gold, Text = "Next step", TextXAlignment = LEFT, Parent = goalIn })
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

-- top center: the Heart Tree
local treeGroup = group({ AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 6), Size = px(332, 66) }, 1.2)
local hpBar = art(treeGroup, "fuel_gauge", 30, 14, 302, 28, 0.32)
local hpIn = make("Frame", { Position = px(24, 8), Size = U(1, -48, 0, 12), BackgroundTransparency = 1, Parent = hpBar })
local hpFill = Kit.picture("bar_fill", { Size = UDim2.fromScale(1, 1), ImageColor3 = rgb(255, 127, 182), Parent = hpIn }, 0.5)
art(treeGroup, "portrait_frame", 0, 0, 56, 56, nil, nil, 2)
art(treeGroup, "icon_tree", 9, 8, 38, 38, nil, nil, 3)
local treeLabel = words(treeGroup, 60, 43, 110, 18, 14)
art(treeGroup, "icon_sun", 166, 43, 18, 18)
local sunFill = gauge(treeGroup, 186, 47, 64, 10, rgb(255, 211, 107))
local hpText = words(treeGroup, 232, 43, 96, 18, 14, nil, RIGHT)

-- top right: the wave
local waveGroup = group({ AnchorPoint = V2(1, 0), Position = U(1, -12, 0, 62), Size = px(160, 48), Visible = false })
Kit.picture("hud_plate", { Size = UDim2.fromScale(1, 1), Parent = waveGroup }, 0.42)
art(waveGroup, "icon_skull", 8, 7, 34, 34)
local waveText = words(waveGroup, 48, 5, 200, 20, 16, col.gold)
local waveLeft = words(waveGroup, 48, 24, 300, 18, 13)

-- bottom center: seeds. Bottom left: health, ammo and the weapons in hand, so the middle and lower right stay clear for the gun
local function slot(parent, x: number, size: number, i: number | string, key: string, fn)
	local b = make("TextButton", { Position = px(x, 0), Size = px(size, size), BackgroundTransparency = 1, AutoButtonColor = false, Parent = parent })
	local off = Kit.picture("slot", { Size = UDim2.fromScale(1, 1), Parent = b }, 0.42)
	local on = Kit.picture("slotOn", { Size = UDim2.fromScale(1, 1), Visible = false, Parent = b }, 0.42)
	Kit.icon(key, { Size = U(1, -10, 1, -12), Position = px(5, 5), ZIndex = 2, Parent = b })
	local n = make("TextLabel", { AnchorPoint = V2(1, 1), Position = U(1, -3, 1, 1), Size = px(size, 16), Font = Kit.head, TextSize = 13, TextXAlignment = RIGHT, Outline = 1.5, ZIndex = 3, Parent = b })
	make("TextLabel", { Position = px(5, 1), Size = px(12, 14), Font = Kit.head, TextSize = 11, TextColor3 = col.dim, Outline = 1.5, Text = tostring(i), ZIndex = 3, Parent = b })
	b.Activated:Connect(fn)
	return { button = b, count = n, off = off, on = on }
end
local function mark(s, on: boolean) s.off.Visible, s.on.Visible = not on, on end
local seeds = group({ AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -14), Size = px(#C.CropOrder * 54 - 4, 50) }, 1.4)
local slots = {}
for i, id in C.CropOrder do slots[id] = slot(seeds, (i - 1) * 54, 50, i, "S_" .. id:upper(), function() Hud.pick(id) end) end
local seedName = make("TextLabel", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 0, -4), Size = px(300, 18), Font = Kit.head, TextSize = 15, Outline = 2, Parent = seeds })

local arms = group({ AnchorPoint = V2(0, 1), Position = U(0, 14, 1, -52), Size = px(400, 60), Visible = false })
local gunName = make("TextLabel", { Position = px(2, -20), Size = px(300, 18), Font = Kit.head, TextSize = 15, TextXAlignment = LEFT, Outline = 2, Parent = arms })
local armSlots, armCount = {}, ""
local armHint = make("TextLabel", { Position = px(2, -42), Size = px(460, 20), Font = Kit.head, TextSize = 15, TextColor3 = col.gold, Text = "Press 1, 2, 3 or Q to switch. Hold Ctrl to free the mouse", TextXAlignment = LEFT, Outline = 2, Visible = false, Parent = arms })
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
			if C.Weapons[id].rarity > 1 then Kit.Art.apply(s.off, "slot_rarity", 0.42).ImageColor3 = Loot.Rarity[C.Weapons[id].rarity].color end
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
	armHint.Visible = (State:GetAttribute("Day") or 1) <= 3 and not touch()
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

local health = group({ AnchorPoint = V2(0, 1), Position = U(0, 14, 1, -10), Size = px(270, 34) })
local healthFill = gauge(health, 26, 9, 190, 18, rgb(226, 72, 61))
art(health, "icon_heart", 0, 0, 34, 34, nil, nil, 3)
local healthText = words(health, 224, 7, 50, 20, 16)
local ammo = group({ AnchorPoint = V2(0, 1), Position = U(0, 290, 1, -4), Size = px(150, 44), Visible = false })
Kit.picture("hud_plate", { Size = UDim2.fromScale(1, 1), Parent = ammo }, 0.42)
art(ammo, "icon_ammo", 8, 7, 30, 30)
local magText = make("TextLabel", { Position = px(42, 0), Size = U(1, -50, 1, -2), Font = Kit.head, TextSize = 25, RichText = true, TextXAlignment = LEFT, Outline = 2, ZIndex = 3, Parent = ammo })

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
		task.wait(q.button and 6 or #news > 1 and 1.8 or q.hold or 3)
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

-- WHO IS COMING: a card under the wave plate with every kind in the wave and how to deal with it
local coming = group({ AnchorPoint = V2(1, 0), Position = U(1, -12, 0, 122), Size = px(236, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false }, 1.25)
Kit.picture("hud_plate", { Size = UDim2.fromScale(1, 1), ImageTransparency = 0.08, Parent = coming }, 0.42)
local comingIn = make("Frame", { Position = px(12, 8), Size = px(212, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = coming }, { Kit.list(nil, 3) })
make("UIPadding", { PaddingBottom = UDim.new(0, 14), Parent = comingIn })
local comingId, comingOn = 0, false
function Hud.nextWave(_w: number, _total: number, kinds, head: string, hold: number?, names)
	comingId += 1
	local mine = comingId
	for _, c in comingIn:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	if names then
		local last = #names > 1 and " and " .. names[#names] or ""
		Hud.fromText = #names > 3 and "From all four gates" or "From the " .. (#names > 1 and table.concat(names, ", ", 1, #names - 1) .. last or names[1] or ""):lower() .. (#names > 1 and " gates" or " gate")
		Hud.from = {}
		for _, n in names do Hud.from[n] = true end
	end
	make("TextLabel", { LayoutOrder = 0, Size = U(1, 0, 0, 22), Font = Kit.head, TextSize = 17, TextColor3 = col.gold, Text = head, TextXAlignment = LEFT, Outline = 1.5, ZIndex = 3, Parent = comingIn })
	-- where they will come from, so turrets can go where they are needed
	if names then make("TextLabel", { LayoutOrder = 0, Size = U(1, 0, 0, 36), TextSize = 15, TextColor3 = col.bad:Lerp(col.text, 0.4), Text = Hud.fromText, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, Outline = 1.5, ZIndex = 3, Parent = comingIn }) end
	for i, q in kinds do
		if i > (touch() and 3 or 7) then break end
		local d = C.Zombies[q[1]]
		local r = make("Frame", { LayoutOrder = i, Size = U(1, 0, 0, 38), BackgroundTransparency = 1, Parent = comingIn })
		Kit.icon("Z_" .. (d.model or (d.look or q[1]):upper()), { Size = px(36, 36), ZIndex = 3, Parent = r })
		words(r, 42, 0, 170, 20, 16, d.boss and col.bad or d.tint and d.tint:Lerp(Color3.new(1, 1, 1), 0.35) or col.text).Text = (q[2] > 1 and q[2] .. " " or "") .. d.name .. (q[2] > 1 and "s" or "")
		words(r, 42, 18, 170, 16, 13, col.dim, LEFT, false).Text = d.boss and "Boss" or C.ZombieTips[q[1]] or ""
	end
	comingOn = Kit.night()
	task.delay(hold or 16, function() if comingId == mine then comingOn = false end end)
end

-- BUILDING TIME: the clock and the Ready button, in the corner where the wave plate is during a wave
local plan = group({ AnchorPoint = V2(1, 0), Position = U(1, -12, 0, 62), Size = px(236, 54), Visible = false, ZIndex = 8 }, 1.25)
Kit.picture("hud_plate", { Size = UDim2.fromScale(1, 1), ZIndex = 8, Parent = plan }, 0.42)
local planTime = make("TextLabel", { Position = px(14, 4), Size = px(90, 28), Font = Kit.head, TextSize = 25, TextColor3 = col.gold, TextXAlignment = LEFT, Outline = 2, ZIndex = 9, Parent = plan })
local planSub = make("TextLabel", { Position = px(14, 30), Size = px(100, 16), TextSize = 13, TextColor3 = col.dim, TextXAlignment = LEFT, ZIndex = 9, Parent = plan })
local readyB, readyText = Kit.button({ AnchorPoint = V2(1, 0.5), Position = U(1, -8, 0.5, 0), Size = px(116, 40), ZIndex = 9, Parent = plan }, col.leaf, "Ready", 16)
-- while the build panel hides the wave's card on a touch screen, this still says where they come from
local planFrom = make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 1, 4), Size = px(330, 20), Font = Kit.head, TextSize = 15, TextColor3 = col.bad:Lerp(col.text, 0.4), Text = "", Outline = 2, Visible = false, ZIndex = 9, Parent = plan })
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
local beat, planAside = -1, false
RunService.Heartbeat:Connect(function()
	local ends = State:GetAttribute("BuildEnds")
	local on = Kit.night() and State:GetAttribute("Building") == true and ends ~= nil and not Hud.busy
	-- on a touch screen the build panel stands in the right corner, so the clock moves to the middle,
	-- between it and the day, in the place of the tree's bar and the compass
	local aside = touch() and Kit.gui:GetAttribute("Building") == true
	plan.Visible, waveGroup.Visible = on, Kit.night() and not on
	planFrom.Visible, planFrom.Text = aside, Hud.fromText or ""
	coming.Visible = comingOn and not aside and Kit.night()
	if planAside ~= (on and aside) then
		planAside = on and aside
		plan.AnchorPoint = V2(aside and 0.5 or 1, 0)
		plan.Position = U(1, -12, 0, 62)
		toasts.Position = U(0.5, 0, 0, Hud.low or 132)
	end
	treeGroup.Visible = not Kit.hub() and not (touch() and Kit.gui:GetAttribute("Building") == true)
	local panel = planAside and gui:FindFirstChild("Build")
	if panel then
		local ui = gui:FindFirstChildOfClass("UIScale")
		local s = ui and ui.Scale or 1
		local from, to = dayGroup.AbsolutePosition.X + dayGroup.AbsoluteSize.X, panel.AbsolutePosition.X
		local room = to - from > plan.AbsoluteSize.X + 8
		plan.Position = px((room and (from + to) / 2 or dayGroup.AbsolutePosition.X + plan.AbsoluteSize.X / 2) / s - gui.AbsolutePosition.X / s, room and 24 or 200 * Kit.tall())
	end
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
local headText = make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0.5, 70), Size = px(240, 30), Font = Kit.head, TextSize = 24, Text = "HEADSHOT", TextColor3 = col.gold, TextTransparency = 1, Outline = 2, Parent = gui })
headText.UIStroke.Transparency = 1
local body, told = 0, 0
-- says so when a shot hit the head, and reminds a new player who only ever hits the body
local function headshot(head: boolean)
	if head then
		body = 0
		headText.TextTransparency, headText.UIStroke.Transparency = 0, 0
		Kit.tween(headText, 0.7, { TextTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		Kit.tween(headText.UIStroke, 0.7, { Transparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		return
	end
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
	if State:GetAttribute("Phase") == "Night" and not (Hud.tutor and State:GetAttribute("Building")) then
		goal.Text = State:GetAttribute("Building") and "Place, mix and upgrade turrets. They are locked once the wave starts. Press Ready when you are done" or State:GetAttribute("Day") <= 2 and Kit.say("Protect the Heart Tree. Hold E at a broken gate to repair it, and aim for the head.") or ""
		goalBox.Visible = goal.Text ~= ""
		goalHead.Text, goal.Visible, checks.Visible = State:GetAttribute("Building") and "Get ready" or "Survive", true, false
		return
	end
	goal.Visible, checks.Visible = not Hud.tutor, Hud.tutor ~= nil
	goalHead.Text = Hud.tutor and Hud.tutor[1] or "Next step"
	if Hud.tutor then goal.Text = "" goalBox.Visible = true return end
	local hour = State:GetAttribute("Hour") or 6
	local text = ""
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if hour > C.WarnHour and root and not C.inArena(root.Position) then text = "Night is close. At " .. C.clock(C.DuskHour) .. " you are taken to the arena, wherever you are"
	elseif State:GetAttribute("Day") <= 2 then
		if not s.till then text = touch() and "Tap soil in the field to till it" or "Click the soil in the field to till it"
		elseif not s.plant then text = touch() and "Pick a seed below, then tap tilled soil" or "Click tilled soil to plant a seed. Keys 1 to 8 pick the seed"
		elseif not s.water then text = touch() and "Tap the blue drop over a crop to water it. Watered crops grow overnight" or "Click the blue drop over a crop to water it. Watered crops grow overnight"
		elseif not s.harvest then text = "Harvest ripe crops. Keep some for tonight, turrets are built from them, and sell the rest at the bin by the field"
		elseif hour < 18 then text = "There is daylight left. Explore the ruins for treasure and scrap, or visit the shops in Mossbrook"
		elseif (s.shed or 0) == 0 and Kit.count("scrap") >= C.ShedCosts[1].scrap then text = "You have enough scrap for a project. Visit the workshop in the shed"
		else text = "Night is close. Sleep in the bed in your house to skip to nightfall. The earlier you sleep, the bigger the bonus" end
	elseif State:GetAttribute("Day") % C.BossEvery == 0 then
		text = C.Zombies[C.boss(State:GetAttribute("Day"))].name .. " comes tonight. Save the Sunburst for him"
	elseif C.Events[State:GetAttribute("Event") or ""] then
		local e = C.Events[State:GetAttribute("Event")]
		text = "Tonight: " .. e.name .. ". " .. e.desc
	end
	-- the nights keep growing, so the arena should too
	local day, have, cap = State:GetAttribute("Day"), State:GetAttribute("Turrets") or 0, State:GetAttribute("TurretCap") or 0
	if day >= 3 and hour <= C.WarnHour and have < math.min(cap, 2 + day * 2) then
		text = (text ~= "" and text .. "\n\n" or "") .. "You have " .. have .. (have == 1 and " turret" or " turrets") .. " and room for " .. cap - have .. " more. " .. (Hud.stored() > 0 and Hud.stored() .. " more in your inventory. " or "") .. "Mix crops at the cauldron, or keep some for tonight"
		text = Kit.say(text)
	end
	-- after the first day the mystery takes over
	if State:GetAttribute("Day") >= 2 then
		local story = Hud.story()
		if story ~= "" then text = text ~= "" and text .. "\n\n" .. story or story end
	end
	goal.Text = text
	goalBox.Visible = text ~= ""
end

function Hud.goals()
	goals()
	-- while building, the number keys pick turrets, so the seeds step aside
	seeds.Visible = not covered and not Kit.armed() and not Kit.night() and not Kit.hub() and not Kit.gui:GetAttribute("Building")
	-- a phone has no room to keep it up: it shows for a few seconds whenever it changes. Distances change all the time and don't count
	local key = goalHead.Text .. checked .. goal.Text:gsub("%S+ %d+m", "")
	if key ~= wrote then
		if folded and wrote ~= "" then newDot.Visible = true end
		wrote, wroteAt = key, os.clock()
	end
	local fold = folded or touch() and not Hud.tutor and os.clock() - wroteAt > 8
	squeeze(fold)
	if covered or Kit.gui:GetAttribute("Building") then goalBox.Visible = false end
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
	local shown = not on and not Kit.armed() and not Kit.night() and not Kit.hub()
	seeds.Visible = shown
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
local stay = Kit.picture("banner_stay_inside", { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 130), Size = px(480, 82), ImageTransparency = 1, ZIndex = 41, Parent = gui })
function Hud.stay()
	if os.clock() - Hud.stayAt < 7 then return end
	Hud.stayAt = os.clock()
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
	local k = Kit.tall()
	for scale, big in groups do scale.Scale = t and big * k or 1 end
	-- the bars at the bottom stay between the thumbs
	if k > 1 then for _, g in { seeds, arms, ammo } do g:FindFirstChildOfClass("UIScale").Scale = 1.45 end end
	away.Position = t and U(1,14,0.5,-45) or U(1,12,0.5,0)
	away.Size = px(128, t and 42 or 34)
	-- Roblox's own buttons take a fixed strip at the top, which is a bigger share of a small screen
	local ui = gui:FindFirstChildOfClass("UIScale")
	local top = t and math.max(62, (game:GetService("GuiService"):GetGuiInset().Y + 2) / (ui and ui.Scale or 1)) or 62
	dayGroup.Position = px(10, top)
	health.AnchorPoint, health.Position = V2(0, t and 0 or 1), t and px(14, top + 90 * k) or U(0, 14, 1, -10)
	goalBox.Position = t and px(12, top + 140 * k) or px(12, 134)
	Hud.low = t and math.floor(150 * k) or 132 -- where messages start, under the compass and what hangs from it
	toasts.Position = U(0.5, 0, 0, Hud.low)
	-- beside the round buttons on a touch screen, and on a tablet below the compass's marks
	coming.Position = t and U(1, Kit.armed() and -12 or -12 - 74 * k, 0, 62 + 72 * k + (k > 1 and not Kit.armed() and 46 or 0)) or U(1, -12, 0, 122)
	arms.AnchorPoint, arms.Position = V2(t and 0.5 or 0, 1), t and U(0.5, -60, 1, -12) or U(0, 14, 1, -52)
	ammo.AnchorPoint, ammo.Position = V2(0, 1), t and U(0.5, k > 1 and 96 or 76, 1, -12) or U(0, 290, 1, -4)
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
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BackgroundColor3 = Color3.new(1, 1, 1), Round = 5, ZIndex = 3, Parent = hpIn })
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
		end
		for _, t in ticks do t[1].Position = UDim2.new(0.5, t[2][1] * (7 + Hud.spread), 0.5, t[2][2] * (7 + Hud.spread)) end
		local hum = Kit.player.Character and Kit.player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			healthFill.Size = U(math.clamp(hum.Health / hum.MaxHealth, 0, 1), -2, 1, -2)
			healthText.Text = tostring(math.ceil(hum.Health))
		end
		n += dt
		if n < 0.15 then return end
		n = 0
		local night = Kit.night()
		local hour = State:GetAttribute("Hour") or 6
		dayText.Text = (night and "Night " or "Day ") .. (State:GetAttribute("Day") or 1)
		local h, m = math.floor(hour), math.floor(hour % 1 * 6) * 10
		clock.Text = night and "" or string.format("%d:%02d %s", (h - 1) % 12 + 1, m, h < 12 and "am" or "pm")
		-- the small bar fills through the day, and at night through the waves
		local waves = math.max(1, State:GetAttribute("Waves") or 1)
		dayFill.Size = U(math.clamp(night and (State:GetAttribute("Wave") or 0) / waves or (hour - C.DawnHour) / (C.DuskHour - C.DawnHour), 0, 1), -2, 1, -2)
		dayFill.ImageColor3 = night and rgb(143, 184, 232) or hour > C.WarnHour and rgb(255, 140, 80) or rgb(255, 211, 107)
		sunArt.Visible, moonArt.Visible = not night, night
		local hp, max = State:GetAttribute("TreeHP") or 1, State:GetAttribute("TreeMax") or 1
		hpText.Text = string.format("%d / %d", hp, max)
		hpFill.Size = UDim2.fromScale(hp / max, 1)
		hpFill.ImageColor3 = hp / max < 0.35 and col.bad or rgb(255, 127, 182)
		local sun = State:GetAttribute("Sun") or 0
		local full = sun >= C.Tree.pulseNeed
		-- once in every wave
		local round = (State:GetAttribute("Day") or 1) * 10 + (State:GetAttribute("Wave") or 0)
		if full and Kit.fighting() and Hud.sunTold ~= round and (State:GetAttribute("Left") or 0) > 0 then
			Hud.sunTold = round
			task.delay(9, function() if Kit.fighting() and (State:GetAttribute("Sun") or 0) >= C.Tree.pulseNeed then Hud.toast(touch() and "Sunburst is ready! Hold the button at the Heart Tree to burn every zombie" or "Sunburst is ready! Hold E at the Heart Tree to burn every zombie", "gold") end end)
		end
		sunFill.Size = U(math.min(1, sun / C.Tree.pulseNeed), -2, 1, -2)
		treeLabel.Text = full and "Sunburst ready" or "Heart Tree Lv " .. (State:GetAttribute("TreeLevel") or 1)
		treeLabel.TextColor3 = full and col.gold or col.text
		if night then
			local w = State:GetAttribute("Wave") or 0
			local rest = State:GetAttribute("Building") == true
			waveText.Text = rest and w > 0 and "Wave " .. w .. " cleared" or w == 0 and "Get ready" or "Wave " .. w .. " of " .. waves
			waveLeft.Text = w == 0 and "They are coming" or math.max(0, State:GetAttribute("Left") or 0) .. " left  \u{00B7}  " .. (State:GetAttribute("Lanes") or "")
			waveGroup.Size = px(math.max(150, 66 + math.max(waveText.TextBounds.X, waveLeft.TextBounds.X) / math.max(0.1, waveText.AbsoluteSize.Y / 20)), 48)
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
