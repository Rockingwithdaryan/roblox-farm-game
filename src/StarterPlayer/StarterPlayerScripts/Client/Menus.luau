-- Menus: bag, selling, offering to the tree, turret building, shops and conversations.
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local C = require(RS.Shared.Config)
local N = require(RS.Shared.Npcs)
local Loot = require(RS.Shared.Loot)
local Look = require(RS.Shared.TurretLook)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Day = require(script.Parent.Day)
local make, col = Kit.make, Kit.color

local Menus = {}
local current, redraw, anchor = nil, nil, nil
local roaming = { bag = true, quests = true, crates = true, odds = true, looks = true, relics = true, robux = true, map = true } -- menus that stay open while walking

-- The one window every menu uses. The sign hangs over its top edge. Most menus fill the list; quests and crates draw on the canvas.
local SMALL = Vector2.new(760, 530)
local frame, page = Kit.board({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(SMALL.X, SMALL.Y), Round = 24, Visible = false, Active = true, ZIndex = 20, Parent = Kit.gui }, col.paper, 12)
frame:SetAttribute("Solid", true)
local grow = make("UIScale", { Parent = frame }) -- lists of buttons are bigger under a finger
local head = Kit.picture("title_bar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(480, 62), ZIndex = 5, Parent = frame }, 0.7)
local sign = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = head }, { Kit.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center) })
local signArt = make("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1, Parent = sign })
local title = make("TextLabel", { LayoutOrder = 2, Size = UDim2.new(0, 0, 1, -4), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 27, Outline = 2, Parent = sign })
local close = Kit.button({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -26, 0, 5), Size = UDim2.fromOffset(46, 44), ZIndex = 5, Parent = frame }, col.berry, "", 30)
Kit.picture("close", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(24, 24), Parent = close })
local note = make("TextLabel", { Position = UDim2.fromOffset(16, 20), Size = UDim2.new(1, -150, 0, 42), TextSize = 16, TextWrapped = true, TextColor3 = col.inkDim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = page })
local wallet = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 34), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = page }, { Kit.list(Enum.FillDirection.Horizontal, 6) })
Kit.coin({ LayoutOrder = 1, Parent = wallet }, 24)
local purse = make("TextLabel", { LayoutOrder = 2, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 20, TextColor3 = col.gold, Outline = 1.5, Parent = wallet })
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(6, 66), Size = UDim2.new(1, -10, 1, -72), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = page })
local canvas = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = frame })
local rows = Kit.list(nil, 8)
rows.VerticalAlignment = Enum.VerticalAlignment.Top
rows.Parent = list
make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6), Parent = list })

local talk, wheel
local function cover()
	local on = frame.Visible or (talk ~= nil and talk.Visible) or (wheel ~= nil and wheel.Visible)
	Hud.cover(on)
	-- Roblox's own thumbstick and jump button would lie over the page
	pcall(function() game:GetService("GuiService").TouchControlsEnabled = not on end)
end
frame:GetPropertyChangedSignal("Visible"):Connect(cover)
function Menus.close()
	if not current then return end
	current, redraw, anchor = nil, nil, nil
	frame.Visible = false
end
close.Activated:Connect(Menus.close)

local function clear()
	for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	canvas:ClearAllChildren()
end
local SIGNS = { map = "icon_map", bag = "icon_bag", quests = "icon_quests", crates = "icon_key", odds = "icon_key", looks = "icon_petal", relics = "icon_weapon", robux = "icon_shop", depot = "icon_bus", mystery = "icon_weapon", feed = "icon_tree", build = "icon_turret", market = "icon_sell", sell = "icon_sell", shed = "icon_workshop" }

-- How much bigger windows are under a finger: as far as the screen has room for them. w, h: the window with its sign
local function room(w: number, h: number, most: number): number
	if UIS.PreferredInput ~= Enum.PreferredInput.Touch then return 1 end
	local s = Kit.gui.AbsoluteSize / Kit.gui:FindFirstChildOfClass("UIScale").Scale
	return math.clamp(math.min((s.X - 24) / w, (s.Y - 24) / h), 1, most)
end
Menus.room = room

-- size: set for menus that draw their own page on the canvas
local function show(id: string, name: string, text: string, draw, size: Vector2?)
	Kit.draw(false)
	local fresh = current ~= id
	current = id
	title.Text, note.Text = name, text
	signArt:ClearAllChildren()
	signArt.Visible = SIGNS[id] ~= nil
	if SIGNS[id] then Kit.picture(SIGNS[id], { Size = UDim2.fromScale(1, 1), Parent = signArt }) end
	list.Visible, note.Visible, wallet.Visible, canvas.Visible = not size, not size, not size, size ~= nil
	redraw = function()
		purse.Text = (Kit.profile and Kit.profile.coins or 0)
		local keep = list.CanvasPosition
		clear()
		draw(canvas)
		list.CanvasPosition = keep
	end
	local full = size or SMALL
	grow.Scale = id == "map" and 1 or room(full.X, full.Y + 50, 1.6)
	frame.Size = UDim2.fromOffset(full.X, full.Y)
	if fresh then
		list.CanvasPosition = Vector2.zero
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		anchor = root and root.Position
		if not size then
			frame.Size = UDim2.fromOffset(full.X - 45, full.Y - 35)
			Kit.tween(frame, 0.2, { Size = UDim2.fromOffset(full.X, full.Y) }, Enum.EasingStyle.Back)
		end
	end
	frame.Visible = true
	redraw()
end

local n = 0
local Text = game:GetService("TextService")
local WIDE = SMALL.X - 62 -- a row
-- A row is as tall as its words need. A button can carry a price tag: cost (coins it takes), pay (coins it gives) or scrap (scrap it takes)
local function row(icon: string, name: string, desc: string, buttons)
	n += 1
	local space = 100
	for _, b in buttons do space += (b.w or 96) + 8 end
	local plain = desc:gsub("<[^>]->", "")
	local need = Text:GetTextSize(plain, 16, Enum.Font.BuilderSansMedium, Vector2.new(WIDE - space - 6, 1000)).Y
	local r = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, math.max(80, 37 + need + 14)), BackgroundTransparency = 1, Parent = list })
	Kit.picture("card", { Size = UDim2.fromScale(1, 1), Parent = r }, 0.6)
	local box = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Round = 8, Parent = r })
	Kit.picture("slot", { Name = "Art", Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 1, 8), Parent = box })
	if Kit.Art.ITEMS[icon] then Kit.picture(icon, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), Parent = box })
	elseif Kit.Assets:FindFirstChild(icon) or icon:match("^crate_") or icon:match("^E_") or Loot.look[icon] then Kit.icon(icon, { Size = UDim2.fromScale(1, 1), Parent = box })
	else make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = icon, Font = Kit.head, TextSize = 34, TextColor3 = col.gold, Parent = box }) end
	make("TextLabel", { Position = UDim2.fromOffset(84, 11), Size = UDim2.new(1, -space, 0, 26), Font = Kit.head, TextSize = 21, TextScaled = true, TextColor3 = col.ink, Text = name, TextXAlignment = Enum.TextXAlignment.Left, Parent = r }, { make("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 11 }) })
	make("TextLabel", { Position = UDim2.fromOffset(84, 37), Size = UDim2.new(1, -space, 1, -40), RichText = true, TextSize = 16, TextColor3 = col.inkDim, Text = desc, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	local x = -10
	for i = #buttons, 1, -1 do
		local b = buttons[i]
		local w = b.w or 96
		local price = b.cost or b.pay or b.scrap
		local btn, label = Kit.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, price and -13 or 0), Size = UDim2.fromOffset(w, price and 40 or 50), Active = not b.off, Parent = r }, b.off and Color3.fromRGB(196, 176, 146) or b.color or col.leaf, b.text, 17)
		label.TextColor3 = b.off and col.dim or col.text
		if price then
			local short = b.cost and (Kit.profile and Kit.profile.coins or 0) < b.cost or b.scrap and Kit.count("scrap") < b.scrap
			local tag = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0.5, 10), Size = UDim2.fromOffset(w, 24), BackgroundColor3 = Color3.fromRGB(38, 28, 22), BackgroundTransparency = 0.15, Round = 8, Parent = r }, {
				make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			if b.scrap then Kit.picture("icon_scrap", { LayoutOrder = 1, Size = UDim2.fromOffset(20, 20), Parent = tag }) else Kit.coin({ LayoutOrder = 1, Parent = tag }, 18) end
			make("TextLabel", { LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), Font = Kit.head, TextSize = 18, Text = b.cost == 0 and "Free" or (b.pay and "+" or "") .. price, TextColor3 = short and Color3.fromRGB(255, 120, 96) or col.gold, Parent = tag })
		end
		if not b.off then
			local waiting = false
			btn.Activated:Connect(function()
				if waiting then return end
				waiting = true
				b.fn()
				waiting = false
			end)
		end
		x -= w + 8
	end
	return r
end

local function ask(...)
	local ok, why = Kit.call(...)
	if why then Hud.toast(why, ok and "good" or "bad") end
	if ok then Hud.did((...)) Kit.sound("coin") end
	return ok
end

local function goods()
	local out = {}
	for _, id in C.CropOrder do if Kit.count(id) > 0 then table.insert(out, id) end end
	for id in C.Forage do if Kit.count(id) > 0 then table.insert(out, id) end end
	return out
end

-- for Client.Rewards
Menus.show, Menus.row, Menus.ask, Menus.list = show, row, ask, list
function Menus.open(): string? return current end
function Menus.talking(): boolean return talk.Visible or wheel.Visible end
function Menus.order(): number n += 1 return n end

-- The mystery box: every weapon in it with its exact odds. Spinning it happens at the box.
function Menus.mystery()
	local box = Loot.Box
	show("mystery", "Mystery Box", box.cost .. " coins a spin. These are the exact odds, the same for everyone.", function()
		row("icon_coin", "Already own it?", "You get " .. box.back .. " coins back and all your ammo is filled.", {})
		for _, w in box.weapons do
			local d, r = C.Weapons[w.id], Loot.Rarity[w.rarity]
			row("W_" .. w.id:upper(), d.name .. "  " .. Loot.percent(Loot.boxChance(w)), r.name .. ". " .. d.desc, {})
		end
	end)
end

function Menus.market() Menus.sell(true) end
function Menus.sell(town)
	local sure -- the crop that is about to be sold completely
	show("sell", town and "Town Market" or "Shipping Bin", town and "The town pays " .. math.floor(C.MarketBonus * 100 - 99.5) .. "% more than the bin on the farm." or "Sell crops and wild plants for coins here. The market in Mossbrook pays more.", function()
		local g = goods()
		if sure and Kit.count(sure) > 0 then
			local id, have = sure, Kit.count(sure)
			local t, what = C.Turrets[id], C.itemName(id)
			local function back() sure = nil Menus.redraw() end
			row("icon_turret", "Sell all: " .. what .. " x" .. have .. "?", C.tone("You need crops to build turrets!", col.gold) .. " " .. (t and "One " .. t.name .. " takes " .. t.need .. " " .. what:lower() .. ", and upgrades take more. Without turrets the nights get very hard." or "This is a wild plant, so turrets don't need it, but people in town like it as a gift."), {})
			row(Kit.itemKey(id), "Keep them", t and "Save them for turrets" or "Save them for later", { { text = "Keep them", w = 150, fn = back } })
			row("icon_sell", "Sell all " .. have, "You will have none left", { { text = "Sell all", w = 150, color = col.berry, pay = C.sellPrice(id, town) * have, fn = function() ask("sell", id, have) back() end } })
			return
		end
		sure = nil
		if #g == 0 then row("C_CARROT", "Nothing to sell yet", "Harvest crops or gather wild plants outside the farm.", {}) end
		for _, id in g do
			local have, price = Kit.count(id), C.sellPrice(id, town)
			row(Kit.itemKey(id), C.itemName(id) .. "  x" .. have, price .. " coins each", {
				{ text = "Sell 1", w = 84, pay = price, fn = function() ask("sell", id, 1) end },
				{ text = "Sell 5", w = 84, pay = price * 5, off = have < 5, fn = function() ask("sell", id, 5) end },
				{ text = "Sell all", w = 100, color = col.honey, pay = price * have, fn = function() sure = id Menus.redraw() end },
			})
		end
	end)
end

function Menus.feed()
	show("feed", "Heart Tree", "Crops heal the tree and fill its sunlight. At 100% you can release a Sunburst at night: a blast that burns and slows every zombie in the arena.", function()
		local g = goods()
		if #g == 0 then row("C_LETTUCE", "Nothing to offer", "Any crop or wild plant will do. Valuable ones give more light.", {}) end
		for _, id in g do
			local have, price = Kit.count(id), C.sellPrice(id)
			row(Kit.itemKey(id), C.itemName(id) .. "  x" .. have, string.format("+%d health, +%d%% sunlight each", price * C.Tree.feedHeal, math.ceil(price * C.Tree.feedSun)), {
				{ text = "Offer 1", fn = function() ask("feed", id, 1) end },
				{ text = "Offer 5", off = have < 5, fn = function() ask("feed", id, 5) end },
			})
		end
	end)
end

-- Mixed turrets being carried, best first.
local function mixes()
	local out = {}
	for id in Kit.profile.items do if id:match("^mix_") and C.turret(id) then table.insert(out, id) end end
	table.sort(out, function(a, b)
		local x, y = C.turret(a).tierIndex, C.turret(b).tierIndex
		if x == y then return a < b end
		return x > y
	end)
	return out
end
local function tint(r, color) Kit.Art.apply(r:FindFirstChildOfClass("Frame").Art, "slot_rarity", 0.5).ImageColor3 = color end
Menus.tint = tint
Menus.mixes = mixes
-- Menus.build, the turret panel, is in Client.Build

-- The workshop in the shed: scrap projects for the whole farm.
function Menus.shed()
	show("shed", "Salvage Workshop", "Upgrades for the whole farm, paid with scrap from wrecks. They are permanent.", function()
		local have = Kit.count("scrap")
		note.Text = "You have " .. have .. " scrap from wrecks. Upgrades are permanent and help the whole farm."
		for _, id in C.ShedOrder do
			local d, level = C.Shed[id], Kit.State:GetAttribute("Shed_" .. id) or 0
			local cost = C.shedCost(id, level)
			local text = d.desc:format(math.floor(d.step * math.min(level + 1, d.max or #C.ShedCosts) * 100 + 0.5))
			local ok = cost and have >= cost.scrap
			row(d.icon, d.name .. (level > 0 and "  Lv " .. level or ""), text, {
				{ text = not cost and "Finished" or ok and "Upgrade" or "Need scrap", w = 120, off = not ok, scrap = cost and cost.scrap, fn = function() ask("shed", "build", id) end },
			})
		end
		row("F_SCRAP", "Scrap  x" .. have, "Save it for the upgrades above, or sell what you don't need. " .. C.Scrap.coins .. " coins each", {
			{ text = "Sell " .. math.clamp(have, 1, 5), w = 120, pay = math.clamp(have, 1, 5) * C.Scrap.coins, color = col.honey, off = have < 1, fn = function() ask("shed", "melt") end },
		})
	end)
end

-- Menus.bag, the inventory, is in Client.Bag
Menus.goods = goods

-- MIXING TWO ESSENCES ----------------------------------------------------------------
-- The wheel: five slices, one for each strength, as wide as their real chance. The server has already chosen; the wheel turns until that slice is under the pointer.
local SPIN, RADIUS, CORE = 5.2, 202, 56
local wheelIn, skipSpin
wheel, wheelIn = Kit.board({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(980, 590), Round = 24, Visible = false, Active = true, ZIndex = 30, Parent = Kit.gui }, col.paper, 12)
wheel:SetAttribute("Solid", true)
local wheelGrow = make("UIScale", { Parent = wheel })
wheel:GetPropertyChangedSignal("Visible"):Connect(cover)
local ringBox = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 58, 0.5, 6), Size = UDim2.fromOffset(RADIUS * 2, RADIUS * 2), BackgroundColor3 = col.bark, Round = RADIUS, Parent = wheelIn })
local disc = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = ringBox })
Kit.picture("wheel_rim", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(484, 484), ZIndex = 2, Parent = ringBox })
local hub = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CORE * 2 + 8, CORE * 2 + 8), BackgroundColor3 = col.slot, Round = CORE + 4, Line = col.honey, ZIndex = 3, Parent = ringBox })
local pointer = Kit.picture("wheel_pointer", { AnchorPoint = Vector2.new(0.5, 0.2), Position = UDim2.new(0.5, 0, 0, -26), Size = UDim2.fromOffset(48, 64), ZIndex = 5, Parent = ringBox })
local side = make("Frame", { Position = UDim2.fromOffset(528, 26), Size = UDim2.new(1, -552, 1, -48), BackgroundTransparency = 1, Parent = wheelIn })
local skipper = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 9, Visible = false, Parent = wheel })
skipper.Activated:Connect(function() if skipSpin then skipSpin() end end)

-- paints the slices and returns where each one starts and ends, in degrees from the top
local function slices(odds)
	disc:ClearAllChildren()
	local spans, from = {}, 0
	for i, t in C.Tiers do
		local wide = odds[i] * 360
		spans[i] = { from, from + wide }
		local n = math.max(1, math.ceil(wide / 3))
		local step = wide / n
		for k = 1, n do
			local a = from + (k - 0.5) * step
			local mid = (RADIUS + CORE) / 2
			make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(math.rad(a)) * mid, 0.5, -math.cos(math.rad(a)) * mid), Size = UDim2.fromOffset(2 * RADIUS * math.tan(math.rad(step / 2)) + 1, RADIUS - CORE), Rotation = a, BackgroundColor3 = t.color:Lerp(Color3.fromRGB(24, 22, 30), 0.2), Parent = disc })
		end
		if wide >= 18 then
			local a = from + wide / 2
			make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(math.rad(a)) * 146, 0.5, -math.cos(math.rad(a)) * 146), Size = UDim2.fromOffset(120, 48), Rotation = a, Font = Kit.head, TextSize = wide > 45 and 21 or 14, Outline = 2, Text = t.name .. "\n" .. string.format("%.1f%%", odds[i] * 100), ZIndex = 2, Parent = disc })
		end
		from += wide
	end
	for _, s in spans do
		local a = math.rad(s[1])
		make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(a) * (RADIUS + CORE) / 2, 0.5, -math.cos(a) * (RADIUS + CORE) / 2), Size = UDim2.fromOffset(3, RADIUS - CORE), Rotation = s[1], BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = disc })
	end
	return spans
end

local function line(y, h, size, text, color, font)
	return make("TextLabel", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), Font = font and Kit.head or nil, TextSize = size, Text = text, TextColor3 = color or col.ink, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = side })
end

local function spinWheel(body: string, power: string, tier: number, bonus: string?)
	local d = C.turret(C.mixId(body, power, tier))
	local odds = C.mixOdds(body, power)
	local calm = require(script.Parent.Glow).calm
	local spans = slices(odds)
	hub:ClearAllChildren()
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hub })
	local edge = make("UIStroke", { Color = col.honey, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = hub })
	Kit.icon(Look.key(body), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84), Parent = hub })
	-- beside the wheel: what is being made, and what each color means
	side:ClearAllChildren()
	line(0, 32, 26, C.Crops[body].name .. " Turret + " .. C.RareSeeds[power].power, col.gold, true).TextScaled = false
	line(34, 44, 17, "The wheel decides how strong it is. A wider slice comes up more often.", col.inkDim)
	local rows = {}
	for i, t in C.Tiers do
		local r = make("Frame", { Position = UDim2.fromOffset(0, 86 + (i - 1) * 62), Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = t.color:Lerp(Color3.fromRGB(17, 28, 40), 0.72), Round = 12, Line = t.color:Lerp(Color3.fromRGB(17, 28, 40), 0.4), Parent = side })
		Kit.picture("TIER_" .. i, { Position = UDim2.fromOffset(4, 5), Size = UDim2.fromOffset(44, 44), Parent = r })
		make("TextLabel", { Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -150, 0, 24), Font = Kit.head, TextSize = 20, Text = t.name, TextXAlignment = Enum.TextXAlignment.Left, Outline = 1.5, Parent = r })
		make("TextLabel", { Position = UDim2.fromOffset(52, 28), Size = UDim2.new(1, -150, 0, 20), TextSize = 15, TextColor3 = col.dim, Text = "Damage x" .. t.stat .. (t.both and ", and a second bonus" or ""), TextXAlignment = Enum.TextXAlignment.Left, Parent = r })
		make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 90, 1, 0), Font = Kit.head, TextSize = 22, Text = string.format("%.1f%%", odds[i] * 100), TextXAlignment = Enum.TextXAlignment.Right, Outline = 1.5, Parent = r })
		rows[i] = r
	end
	line(400, 60, 15, C.wildLabel() .. "\n" .. Kit.say("Click to skip the spin."), col.inkDim)

	disc.Rotation = 0
	wheelGrow.Scale = room(1000, 610, 1.4)
	wheel.Visible, skipper.Visible = true, true
	-- the winning slice stops under the pointer, anywhere along its width
	local s = spans[tier]
	local goal = 360 * (calm and 1 or 6) - (s[1] + (s[2] - s[1]) * (0.12 + math.random() * 0.76))
	local lit = 0
	local function under()
		local a = -disc.Rotation % 360
		for i, q in spans do
			if a >= q[1] and a < q[2] and lit ~= i then
				lit = i
				Kit.sound("click", nil, 1 + i * 0.12)
				pointer.Rotation = 14
				Kit.tween(pointer, 0.12, { Rotation = 0 })
				for k, r in rows do r.UIStroke.Thickness = k == i and 3 or 1 r.UIStroke.Color = k == i and C.Tiers[k].color or C.Tiers[k].color:Lerp(Color3.fromRGB(17, 28, 40), 0.4) end
			end
		end
	end
	local turning = disc:GetPropertyChangedSignal("Rotation"):Connect(under)
	local ended = false
	local function finish()
		if ended then return end
		ended, skipSpin, skipper.Visible = true, nil, false
		disc.Rotation = goal
		turning:Disconnect()
		if not wheel.Visible then return Hud.toast(Kit.say(d.name .. " is in your inventory (I), under Turrets"), "good") end
		for k, r in rows do if k ~= tier then r.BackgroundTransparency = 0.6 end end
		edge.Color = d.tier.color
		Kit.sound("coin", nil, 0.6 + tier * 0.12)
		if tier >= 4 then Kit.sound("boom", nil, 1.3) end
		task.wait(1)
		if not wheel.Visible then return end
		-- the result takes the list's place
		side:ClearAllChildren()
		local tone = d.tier.color:Lerp(Color3.new(1, 1, 1), 0.25)
		line(0, 24, 19, "You made a turret!", col.inkDim, true)
		local name = line(24, 40, 32, d.name, tone, true)
		name.TextWrapped, name.TextScaled = false, true
		make("UITextSizeConstraint", { MaxTextSize = 32, Parent = name })
		local box = make("Frame", { Position = UDim2.fromOffset(0, 72), Size = UDim2.fromOffset(170, 170), BackgroundColor3 = d.tier.color:Lerp(col.slot, 0.5), Round = 16, Line = d.tier.color, Parent = side })
		Kit.icon(Look.key(C.mixId(body, power, tier)), { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), Parent = box })
		Kit.picture("TIER_" .. tier, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 10, 1, 10), Size = UDim2.fromOffset(64, 64), ZIndex = 3, Parent = box })
		local pop = make("UIScale", { Scale = 0.5, Parent = box })
		Kit.tween(pop, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		for i, q in { { "Strength", d.tier.name .. ", damage x" .. d.tier.stat, d.tier.color }, { "Damage", math.floor(d.damage) .. " a hit", col.text }, { "Range", math.floor(d.range) .. " studs", col.text } } do
			make("TextLabel", { Position = UDim2.fromOffset(186, 76 + (i - 1) * 54), Size = UDim2.new(1, -186, 0, 20), TextSize = 15, TextColor3 = col.inkDim, Text = q[1], TextXAlignment = Enum.TextXAlignment.Left, Parent = side })
			make("TextLabel", { Position = UDim2.fromOffset(186, 94 + (i - 1) * 54), Size = UDim2.new(1, -186, 0, 26), Font = Kit.head, TextSize = 20, TextColor3 = q[3], Text = q[2], TextXAlignment = Enum.TextXAlignment.Left, Parent = side })
		end
		-- shrinks to fit, so a long pair of bonuses is never cut off
		local about = line(250, 124, 18, "Turret: " .. C.toned(C.Turrets[body].desc) .. "\n" .. C.bonuses(d, true))
		about.RichText, about.TextScaled = true, true
		make("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 11, Parent = about })
		if bonus then line(376, 44, 18, "Lucky! You also got a " .. C.Wild[bonus].name .. ".", col.gold, true) Kit.sound("boom", nil, 1.5) end
		for i, b in {
			{ "Place it now", col.leaf, function()
				local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
				if root and not C.inArena(root.Position) then
					if not Kit.call("hop") then return Hud.toast(Kit.say("It is saved in your inventory (I), under Turrets")) end
					task.wait(0.5)
				end
				Menus.build(d.id or C.mixId(body, power, tier))
			end },
			{ "Keep it for later", col.wood, function() Hud.toast(Kit.say(d.name .. " is in your inventory (I), under Turrets"), "good") end },
		} do
			local btn = Kit.button({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) * 0.5, (i - 1) * 6, 1, -22), Size = UDim2.new(0.5, -6, 0, 58), Parent = side }, b[2], b[1], 19)
			btn.Activated:Connect(function() wheel.Visible = false b[3]() end)
		end
	end
	local spin = Kit.tween(disc, calm and 1.2 or SPIN, { Rotation = goal }, Enum.EasingStyle.Quint)
	spin.Completed:Once(finish)
	skipSpin = function() spin:Cancel() end
end

local pickA, pickB
function Menus.mix()
	if wheel.Visible then return end
	pickA, pickB = nil, nil
	show("mix", "Cauldron", "Mix two Essences into one turret. Pick which is the turret and which is the bonus.", function()
		local function have(id, other) return Kit.count("rare_" .. id) - (other == id and 1 or 0) end
		if pickA and have(pickA, pickB) < 1 then pickA = nil end
		if pickB and have(pickB, pickA) < 1 then pickB = nil end
		n += 1
		local top = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, 216), BackgroundColor3 = Color3.fromRGB(44, 40, 62), Round = 10, Line = col.plum, Parent = list })
		local wash = Instance.new("UIGradient")
		wash.Color = ColorSequence.new(Color3.fromRGB(255,255,255), Color3.fromRGB(150,168,201))
		wash.Rotation = 28
		wash.Parent = top
		-- the first slot shows the turret it becomes, the second the jar that gives the bonus
		for i, p in { { pickA, "1. Turret", "What it is" }, { pickB, "2. Bonus", "What its hits do" } } do
			local x = 14 + (i - 1) * 118
			make("TextLabel", { Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(104, 22), Font = Kit.head, TextSize = 18, TextColor3 = col.gold, Text = p[2], Outline = 1.5, Parent = top })
			local box = make("Frame", { Position = UDim2.fromOffset(x + 4, 34), Size = UDim2.fromOffset(96, 96), BackgroundColor3 = p[1] and C.RareSeeds[p[1]].color:Lerp(col.slot, 0.55) or col.slot, Round = 10, Line = p[1] and col.gold or col.line, Parent = top })
			if p[1] then Kit.icon(i == 1 and Look.key(p[1]) or "E_" .. p[1]:upper(), { Size = UDim2.fromScale(1, 1), Parent = box })
			else make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "?", Font = Kit.head, TextSize = 48, TextColor3 = col.gold, Parent = box }) end
			make("TextLabel", { Position = UDim2.fromOffset(x - 6, 134), Size = UDim2.fromOffset(116, 52), TextSize = 16, TextWrapped = true, TextColor3 = col.paper, TextYAlignment = Enum.TextYAlignment.Top, Text = p[1] and (i == 1 and C.Crops[p[1]].name .. " Turret" or C.RareSeeds[p[1]].power) or p[3], Parent = top })
		end
		make("TextLabel", { Position = UDim2.fromOffset(115, 60), Size = UDim2.fromOffset(20, 40), Font = Kit.head, TextSize = 26, Text = "+", Outline = 1.5, Parent = top })
		local ready = pickA and pickB
		make("TextLabel", { Position = UDim2.fromOffset(256, 6), Size = UDim2.new(1, -268, 0, 66), RichText = true, TextSize = 17, TextScaled = true, TextWrapped = true, TextColor3 = ready and col.text or col.dim, TextXAlignment = Enum.TextXAlignment.Left,
			Text = ready and "You get a " .. C.Crops[pickA].name .. " Turret. " .. C.toned(C.Turrets[pickA].desc) .. "\nBonus: " .. C.tone(C.RareSeeds[pickB].desc, C.RareSeeds[pickB].color:Lerp(Color3.new(1, 1, 1), 0.25)) or pickA and "Now pick the Essence that gives its bonus." or pickB and "Now pick the Essence that decides which turret you get." or "Pick one Essence for the turret and one for its bonus. Then a wheel decides how strong it is.", Parent = top }, { make("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 11 }) })
		local odds = C.mixOdds(pickA or "carrot", pickB or "carrot")
		for i, t in C.Tiers do
			local chip = make("Frame", { Position = UDim2.fromOffset(256 + (i - 1) * 86, 80), Size = UDim2.fromOffset(80, 60), BackgroundColor3 = t.color:Lerp(Color3.fromRGB(17,28,40), 0.62), BackgroundTransparency = ready and 0 or 0.35, Round = 12, Line = t.color, Parent = top })
			make("TextLabel", { Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, 28), Font = Kit.head, TextSize = 20, Outline = 1.5, Text = ready and string.format("%.1f%%", odds[i] * 100) or "?", Parent = chip })
			make("TextLabel", { Position = UDim2.fromOffset(0, 33), Size = UDim2.new(1, 0, 0, 20), TextSize = 14, Outline = 1, Text = t.name, Parent = chip })
		end
		make("TextLabel", { Position = UDim2.fromOffset(256, 146), Size = UDim2.fromOffset(250, 62), TextSize = 15, TextWrapped = true, TextColor3 = col.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = ready and C.wildLabel() or "Essences turn up when you harvest crops.", Parent = top })
		local go, label = Kit.button({ Position = UDim2.fromOffset(526, 150), Size = UDim2.fromOffset(150, 56), Active = ready ~= nil, Parent = top }, ready and col.leaf or col.wood, "Mix", 23)
		label.TextColor3 = ready and col.text or col.dim
		local sent = false
		go.Activated:Connect(function()
			if not (pickA and pickB) or sent then return end
			sent = true
			local a, b = pickA, pickB
			local ok, tier, bonus = Kit.call("mix", a, b)
			if ok then
				Hud.did("mix")
				Menus.close()
				spinWheel(a, b, tier, bonus)
			else
				sent = false
				Hud.toast(tier or "The cauldron fizzles", "bad")
			end
		end)
		local any = false
		for _, id in C.CropOrder do
			local r, count = C.RareSeeds[id], Kit.count("rare_" .. id)
			if count > 0 then
				any = true
				tint(row("E_" .. id:upper(), r.name .. "  x" .. count, "Turret: " .. C.Crops[id].name .. " Turret. " .. C.toned(C.Turrets[id].desc) .. "\nBonus: " .. C.tone(r.desc, r.color:Lerp(Color3.new(1, 1, 1), 0.25)), {
					{ text = pickA == id and "Turret \u{2713}" or "Turret", w = 104, color = pickA == id and col.honey or nil, off = pickA ~= id and have(id, pickB) < 1, fn = function() pickA = pickA ~= id and id or nil Menus.refresh() end },
					{ text = pickB == id and "Bonus \u{2713}" or "Bonus", w = 104, color = pickB == id and col.honey or col.sky, off = pickB ~= id and have(id, pickA) < 1, fn = function() pickB = pickB ~= id and id or nil Menus.refresh() end },
				}), r.color)
			end
		end
		if not any then row("E_PUMPKIN", "No Essences yet", string.format("Each harvest has a chance to drop one: %d%% for carrots, up to %d%% for pumpkins.", C.rareChance("carrot") * 100 + 0.5, C.rareChance("pumpkin") * 100 + 0.5), {}) end
	end)
end

function Menus.house()
	show("house", "Your House", "Expand it and restyle it. Friendship with Wren in Mossbrook lowers these prices.", function()
		local p, H = Kit.profile, C.House
		local hearts, level = C.hearts(p.friends.wren), Kit.State:GetAttribute("HouseLevel")
		local cost = H.costs[level]
		local price = cost and C.price(cost, hearts)
		row("D_BED", cost and "Build the " .. H.names[level + 1]:lower() or "Fully expanded", cost and ({ "A bright new wing on one side of the hall.", "A second wing on the other side.", "Stairs and a whole new floor above the hall." })[level] or "Every room is yours to decorate.", {
			{ text = cost and "Build it" or "Done", w = 130, cost = price, off = not cost or p.coins < price, fn = function() ask("house", "expand") end },
		})
		local style = C.price(H.styleCost, hearts)
		for _, set in { { "wall", H.walls, "HouseWall", "walls" }, { "floor", H.floors, "HouseFloor", "floors" } } do
			for i, s in set[2] do
				local on = Kit.State:GetAttribute(set[3]) == i
				local locked = s.shop and not p.bought[s.shop]
				local r = row(" ", s.name .. " " .. set[4], on and "In use now" or locked and "Comes with the " .. Loot.Shop[s.shop].name .. " pack" or "Changes every room", { { text = on and "In use" or locked and "Locked" or "Use", w = 110, cost = not on and not locked and style or nil, off = on or locked or p.coins < style, fn = function() if ask("house", set[1], i) then Menus.refresh() end end } })
				local swatch = r:FindFirstChildOfClass("Frame")
				swatch.BackgroundColor3, swatch.BackgroundTransparency, swatch.Art.Visible = s.color, 0, false
			end
		end
	end)
end

-- TOWN ---------------------------------------------------------------------------
local function shop(id: string)
	local d = N.List[id]
	local h = C.hearts(Kit.profile.friends[id])
	local function text(have) return have > 0 and string.format("%d hearts with %s: %d%% off", have, d.name, have * C.DiscountPerHeart * 100) or "Give " .. d.name .. " a gift each day. Every heart makes everything here cheaper." end
	show("shop_" .. id, d.name .. "'s " .. ({ seeds = "Seeds", weapons = "Forge", decor = "Workshop", tonics = "Tonics", orders = "Kitchen", tree = "Blessings" })[d.shop], text(h), function()
		local p = Kit.profile
		local hearts = C.hearts(p.friends[id])
		if d.shop == "seeds" then
			for _, item in C.CropOrder do
				local c = C.Crops[item]
				local price = C.price(c.seed, hearts)
				local locked = hearts < c.hearts
				row("S_" .. item:upper(), c.name .. " Seeds", locked and "Marla sells these at " .. c.hearts .. (c.hearts == 1 and " heart" or " hearts") .. ". Give her gifts" or string.format("%s. One plant gives %d, worth %d coins. You have %d", C.ripens(item), c.yield, c.yield * c.sell, Kit.count("seed_" .. item)), {
					{ text = "Buy 1", off = locked or p.coins < price, w = 80, cost = price, fn = function() ask("buy", id, item, 1) end },
					{ text = "Buy 5", off = locked or p.coins < price * 5, w = 80, cost = price * 5, fn = function() ask("buy", id, item, 5) end },
				})
			end
		elseif d.shop == "weapons" then
			-- Bram sells nothing: he upgrades whatever the player owns
			local stock = {}
			for _, item in C.WeaponOrder do if p.weapons[item] then table.insert(stock, item) end end
			for _, item in C.BoxOrder do if p.weapons[item] then table.insert(stock, item) end end
			for _, item in C.RelicOrder do if p.weapons[item] then table.insert(stock, item) end end
			for _, item in stock do
				local w, level = C.Weapons[item], p.weapons[item]
				do
					local cost = C.WeaponUpgradeCost[level + 1]
					local price = cost and C.price(cost, hearts)
					row("W_" .. item:upper(), w.name .. (level > 0 and " +" .. level or ""), "Damage " .. math.floor(w.damage * C.WeaponUpgradeScale[level]) .. (cost and " to " .. math.floor(w.damage * C.WeaponUpgradeScale[level + 1]) or ". Fully upgraded"), {
						{ text = cost and "Upgrade" or "Max", w = 130, cost = price, off = not cost or p.coins < price, color = col.honey, fn = function() ask("buy", id, item) end },
					})
				end
			end
			row("icon_target", "Looking for a new weapon?", "I don't sell them, I make yours better. Spin the mystery box in the arena, or open crates", {})
		elseif d.shop == "decor" then
			for _, item in C.DecorOrder do
				local price = C.price(C.Decor[item].price, hearts)
				row("D_" .. item:upper(), C.Decor[item].name, (C.Decor[item].indoor and "For your house. " or "For the farm or house. ") .. "You have " .. Kit.count("decor_" .. item), { { text = "Buy", w = 110, cost = price, off = p.coins < price, fn = function() ask("buy", id, item) end } })
			end
		elseif d.shop == "tonics" then
			for _, item in C.PerkOrder do
				local k = C.Perks[item]
				local price = C.price(k.price, hearts)
				row(({ ironroot = "icon_heart", heartwood = "icon_heart", goldroot = "icon_heart", quickpick = "icon_reload", swiftsap = "icon_run", greenthumb = "icon_plus" })[item], k.name, k.desc .. " Lasts forever.", { { text = p.perks[item] and "Owned" or "Drink", w = 120, cost = not p.perks[item] and price or nil, off = p.perks[item] or p.coins < price, fn = function() ask("buy", id, item) end } })
			end
		elseif d.shop == "orders" then
			local item, count, pay = Kit.State:GetAttribute("OrderItem"), Kit.State:GetAttribute("OrderCount"), Kit.State:GetAttribute("OrderCoins")
			row("C_" .. item:upper(), "Today's order: " .. count .. " " .. C.Crops[item].name, "Pays " .. pay .. " coins and the whole town hears about it. You have " .. Kit.count(item), { { text = "Deliver", w = 110, off = Kit.count(item) < count, fn = function() ask("order") end } })
		else
			local level = Kit.State:GetAttribute("TreeLevel")
			local cost = C.Tree.upgradeCost[level]
			local price = cost and C.price(cost, hearts)
			row("HEARTTREE", "Heart Tree level " .. level, cost and string.format("Next: +%d health, +%d turrets, stronger Sunburst", C.Tree.hpPerLevel, C.Tree.capPerLevel) or "In full bloom", { { text = cost and "Grow" or "Max", w = 120, cost = price, off = not cost or p.coins < price, fn = function() ask("buy", id, "tree") end } })
		end
	end)
end

-- Decorations have a page of their own (H), apart from the inventory.
function Menus.decor()
	show("decor", "Decorations", "Furniture for your house and pieces for the farm. Place one, then " .. Kit.say("click") .. " where it goes.", function()
		local any = false
		for _, id in C.DecorOrder do
			local d, have = C.Decor[id], Kit.count("decor_" .. id)
			if have > 0 then
				any = true
				row("D_" .. id:upper(), d.name .. "  x" .. have, d.wall and "Hangs on a wall in your house" or d.indoor and "Furniture for your house" or "For the farm or your house", { { text = "Place", w = 110, fn = function() Menus.close() Day.place("decor", id) end } })
			end
		end
		if not any then row("icon_house", "Nothing to place yet", "Wren in Mossbrook sells furniture and decorations.", {}) end
	end)
end
-- Sleeping skips the day, so the bed asks first.
function Menus.sleep(hours: number, coins: number, percent: number, dry: number)
	local dusk = C.clock(C.DuskHour)
	show("sleep", "Sleep?", "This skips the whole day! You wake up in the arena at " .. dusk .. " to fight.", function()
		row("icon_bed", "Sleep until " .. dusk, string.format("Skips %d hours. Bonus: +%d coins and +%d%% weapon damage tonight", hours, coins, percent), { { text = "Sleep", w = 130, color = col.berry, fn = function() Menus.close() Kit.call("sleep") end } })
		row("icon_run", "Stay up", "Use the daylight to farm, explore and build turrets", { { text = "Stay up", w = 130, fn = function() Menus.close() end } })
		if dry > 0 then row("icon_watering_can", dry .. (dry == 1 and " crop is" or " crops are") .. " still thirsty", "Crops only grow overnight if you water them first", {}) end
	end)
end

local function gifts(id: string)
	show("gift_" .. id, "Gift for " .. N.List[id].name, "One gift a day fills hearts, and hearts make their shop cheaper. Everyone has favorites.", function()
		local g = goods()
		if #g == 0 then row("F_MOONPETAL", "Nothing to give", "Bring a crop or something you gathered.", {}) end
		for _, item in g do
			row(Kit.itemKey(item), C.itemName(item) .. "  x" .. Kit.count(item), "", { { text = "Give", fn = function()
				local ok, reply = Kit.call("gift", id, item)
				if ok then Menus.talk(id, reply) else Hud.toast(reply or "Move closer", "bad") end
			end } })
		end
	end)
end

-- Conversation box
local sheet
talk, sheet = Kit.board({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(860, 214), Round = 24, Visible = false, Active = true, ZIndex = 25, Parent = Kit.gui }, col.paper, 12)
talk:SetAttribute("Solid", true)
talk:GetPropertyChangedSignal("Visible"):Connect(cover)
local face = make("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(150, 158), BackgroundColor3 = Color3.fromRGB(92, 116, 122), Round = 10, Line = col.gold, ClipsDescendants = true, Parent = sheet })
local who = make("TextLabel", { Position = UDim2.fromOffset(186, 14), Size = UDim2.new(1, -210, 0, 30), Font = Kit.head, TextSize = 25, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = sheet })
local heartText = make("TextLabel", { Position = UDim2.fromOffset(186, 16), Size = UDim2.new(1, -210, 0, 26), TextSize = 21, TextColor3 = col.heart, TextXAlignment = Enum.TextXAlignment.Right, Parent = sheet })
local said = make("TextLabel", { Position = UDim2.fromOffset(186, 48), Size = UDim2.new(1, -210, 0, 70), TextSize = 21, TextColor3 = col.ink, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = sheet })
local choices = make("Frame", { Position = UDim2.fromOffset(186, 128), Size = UDim2.new(1, -210, 0, 46), BackgroundTransparency = 1, Parent = sheet }, { Kit.list(Enum.FillDirection.Horizontal, 10) })
local talkId, talkFrom
local talkGrow = make("UIScale", { Parent = talk })

local function endTalk() talk.Visible = false talkId = nil end
function Menus.hush() if talk.Visible then endTalk() end end -- ends a talk so that a menu can open
local function choice(text, color, fn)
	local b = Kit.button({ Size = UDim2.fromOffset(160, 48), Parent = choices }, color, text, 19)
	b.Activated:Connect(fn)
end

function Menus.talk(id: string, line: string)
	Menus.close()
	Kit.draw(false)
	local d = N.List[id]
	talkId = id
	Hud.did("talk_" .. id)
	line = Kit.say(line)
	for _, c in face:GetChildren() do if c:IsA("ViewportFrame") then c:Destroy() end end
	local v = Kit.icon(d.asset, { Size = UDim2.fromScale(1, 1), Parent = face })
	local model = v:FindFirstChildOfClass("Model")
	local head = model and model:FindFirstChild("head")
	if head then
		local cf = head:GetBoundingBox()
		v.CurrentCamera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(-1.6, 0.4, -6.4), cf.Position - Vector3.new(0, 0.5, 0))
	end
	who.Text = d.name
	local h = C.hearts(Kit.profile and Kit.profile.friends[id])
	heartText.Text = d.guide and "" or string.rep("\u{2665}", h) .. string.rep("\u{2661}", C.MaxHearts - h)
	for _, c in choices:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	if d.guide then
		choice("Another tip", col.leaf, function()
			local next = line
			while next == line do next = N.Tips[math.random(#N.Tips)] end
			Menus.talk(id, next)
		end)
		choice("How to play", col.sky, function() endTalk() if Menus.guide then Menus.guide() end end)
	else
		choice(({ weapons = "Upgrade weapons", orders = "See the order", tree = "Grow the tree" })[d.shop] or "Shop", col.leaf, function() endTalk() shop(id) end)
		choice("Give a gift", col.berry, function() endTalk() gifts(id) end)
	end
	choice("Goodbye", col.wood, endTalk)
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	talkFrom = root and root.Position
	-- bigger on a tablet. A phone keeps its size, clear of the thumbs
	local view = workspace.CurrentCamera.ViewportSize
	talkGrow.Scale = view.X / view.Y < 1.6 and room(1000, 300, 1.25) or 1
	talk.Visible = true
	said.Text = line
	said.MaxVisibleGraphemes = 0
	task.spawn(function()
		for i = 1, utf8.len(line) do
			if said.Text ~= line then return end
			said.MaxVisibleGraphemes = i
			if i % 4 == 0 then Kit.sound("click", nil, 1.4 + #id * 0.1) end
			task.wait(0.022)
		end
	end)
end

function Menus.redraw() if redraw then redraw() end end
function Menus.same(): boolean return false end -- set by Bag: nothing in the inventory changed
function Menus.refresh()
	if current == "bag" and Menus.same() or current == "map" then return end
	if redraw then redraw() end
end

function Menus.start()
	Kit.State.AttributeChanged:Connect(function(name) if current == "shed" and name:match("^Shed_") then Menus.refresh() end end)
	-- a labelled button with its key beside the name
	-- the buttons down the right side: a picture, its key, and its name beside it
	local side = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(50, 300), BackgroundTransparency = 1, Parent = Kit.gui })
	local sideScale = make("UIScale", { Parent = side })
	local function fit()
		local t = UIS.PreferredInput == Enum.PreferredInput.Touch
		sideScale.Scale = t and 1.3 * Kit.tall() or 1
		side.Position = UDim2.new(1, -14, t and 0.64 or 1, t and 0 or -14) -- above the jump button
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
	fit()
	local function corner(text, key, pad, art, fn)
		local b = make("TextButton", { Name = text, AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(50, 50), BackgroundTransparency = 1, AutoButtonColor = false, Parent = side })
		local plate = Kit.picture("slot", { Size = UDim2.fromScale(1, 1), Parent = b }, 0.42)
		local on = Kit.picture("slot_selected", { Size = UDim2.fromScale(1, 1), Visible = false, Parent = b }, 0.42)
		Kit.picture(art, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(34, 34), ZIndex = 2, Parent = b })
		local cap = Kit.key({ Position = UDim2.fromOffset(-12, 27), ZIndex = 3, Parent = b }, key, pad)
		make("UIScale", { Scale = 0.72, Parent = cap })
		if pad == "" then
			-- no gamepad button opens this one
			local function hide() if UIS.PreferredInput == Enum.PreferredInput.Gamepad then cap.Visible = false end end
			UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function() task.defer(hide) end)
			hide()
		end
		make("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -18, 0.5, 0), Size = UDim2.fromOffset(110, 20), Font = Kit.head, TextSize = 15, Text = text, Outline = 2, TextXAlignment = Enum.TextXAlignment.Right, Parent = b })
		b.MouseEnter:Connect(function() plate.Visible, on.Visible = false, true end)
		b.MouseLeave:Connect(function() plate.Visible, on.Visible = true, false end)
		b.Activated:Connect(fn)
		return b
	end
	local bagKey
	local bag = corner("Inventory", "I", "Up", "icon_bag", function() Menus.bag() end)
	local build = corner("Build", "B", "Left", "icon_turret", function() Menus.toggleBuild() end)
	local decor = corner("Decorate", "H", "", "icon_house", function() Menus.decor() end)
	local map = corner("Map", "M", "", "icon_map", function() Menus.map() end)
	-- One press of I can arrive here two or three times (the action below, the input action, the plain key), and which ones do differs between computers.
	-- So every way in is listened to and only the first one counts. Without this the inventory opened and closed again at once.
	local bagAt = 0
	function bagKey()
		if game:GetService("RunService"):IsStudio() then print("I was pressed. Open menu:", current, "busy:", Menus.talking(), "typing:", UIS:GetFocusedTextBox() ~= nil) end
		if os.clock() - bagAt < 0.25 or UIS:GetFocusedTextBox() then return end
		bagAt = os.clock()
		Menus.bag()
		-- counted from when the page is up. Drawing it can take longer than the wait above on a busy computer, and then the
		-- second arrival of the same press, which had been waiting its turn, closed the inventory the moment it opened
		bagAt = os.clock()
	end
	UIS.InputBegan:Connect(function(input) if input.KeyCode == Enum.KeyCode.I then bagKey() end end)
	-- I also zooms Roblox's own camera, so that is stopped here
	game:GetService("ContextActionService"):BindActionAtPriority("KeepZoom", function(_, state)
		if state == Enum.UserInputState.Begin then bagKey() end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.I)
	local weapon = corner("Weapon", "G", "Down", "icon_weapon", function() Kit.draw(true) end)
	local extra = {}
	for i, q in Menus.extra or {} do extra[i] = corner(q[1], q[2], "", q[5], q[4]) end
	Menus.side = side
	Kit.Inputs.Common.Decor.Pressed:Connect(function()
		if Kit.hub() or Kit.night() then return end
		if current == "decor" then Menus.close() else Menus.decor() end
	end)
	Kit.Inputs.Common.Bag.Pressed:Connect(function() bagKey() end)
	local function phase()
		-- the depot has the shop, the farm has the bag and weapons
		local hub, free = Kit.hub(), not Kit.armed()
		bag.Visible, weapon.Visible = free, free and not hub
		build.Visible, map.Visible, decor.Visible = free and not hub, free and not hub, free and not hub
		for _, b in extra do b.Visible = free and (hub or b.Name ~= "Shop") end
		local up, over = 0, 0
		local most = UIS.PreferredInput == Enum.PreferredInput.Touch and 4 or 99 -- two columns on a phone
		for _, b in { bag, build, decor, map, weapon, table.unpack(extra) } do
			if b.Visible then
				b.Position = UDim2.new(1, over, 1, -up)
				up += 56
				if up >= most * 56 then up, over = 0, over - 130 end
			end
		end
		if UIS.PreferredInput == Enum.PreferredInput.Touch and (Kit.gui:GetAttribute("Building") or Kit.gui:GetAttribute("Placing")) then
			for _, b in { bag, build, decor, map, weapon, table.unpack(extra) } do b.Visible = false end -- the build panel and its buttons need the room
		end
		if Kit.armed() or Kit.night() then Menus.close() endTalk() wheel.Visible = false end
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(phase)
	Kit.armedChanged.Event:Connect(phase)
	Kit.gui:GetAttributeChangedSignal("Building"):Connect(phase)
	Kit.gui:GetAttributeChangedSignal("Placing"):Connect(phase)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(phase)
	Kit.State:GetAttributeChangedSignal("Role"):Connect(phase)
	phase()
	-- menus close when you walk away
	task.spawn(function()
		while true do
			task.wait(0.3)
			local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				if current and not roaming[current] and anchor and (root.Position - anchor).Magnitude > 9 then Menus.close() end
				if talkId and talkFrom and (root.Position - talkFrom).Magnitude > 9 then endTalk() end
			end
		end
	end)
end

return Menus
