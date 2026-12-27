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
local roaming = { bag = true, quests = true, crates = true, odds = true, looks = true, relics = true, robux = true } -- menus that stay open while walking

-- The one window every menu uses. The sign hangs over its top edge. Most menus fill the list; quests and crates draw on the canvas.
local SMALL = Vector2.new(760, 530)
local frame, page = Kit.board({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 14), Size = UDim2.fromOffset(SMALL.X, SMALL.Y), Round = 24, Visible = false, Active = true, ZIndex = 20, Parent = Kit.gui }, col.paper, 12)
frame:SetAttribute("Solid", true)
local head = Kit.picture("title_bar", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(480, 62), ZIndex = 5, Parent = frame }, 0.7)
local sign = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = head }, { Kit.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center) })
local signArt = make("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(38, 38), BackgroundTransparency = 1, Parent = sign })
local title = make("TextLabel", { LayoutOrder = 2, Size = UDim2.new(0, 0, 1, -4), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 27, Outline = 2, Parent = sign })
local close = Kit.button({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -26, 0, 5), Size = UDim2.fromOffset(46, 44), ZIndex = 5, Parent = frame }, col.berry, "", 30)
Kit.picture("close", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(24, 24), Parent = close })
local note = make("TextLabel", { Position = UDim2.fromOffset(16, 22), Size = UDim2.new(1, -160, 0, 24), TextSize = 17, TextColor3 = col.inkDim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = page })
local wallet = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 34), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = page }, { Kit.list(Enum.FillDirection.Horizontal, 6) })
Kit.coin({ LayoutOrder = 1, Parent = wallet }, 24)
local purse = make("TextLabel", { LayoutOrder = 2, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 20, TextColor3 = col.gold, Outline = 1.5, Parent = wallet })
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(6, 54), Size = UDim2.new(1, -10, 1, -60), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = page })
local canvas = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = frame })
local rows = Kit.list(nil, 8)
rows.VerticalAlignment = Enum.VerticalAlignment.Top
rows.Parent = list
make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6), Parent = list })

local talk, wheel
local function cover() Hud.cover(frame.Visible or (talk ~= nil and talk.Visible) or (wheel ~= nil and wheel.Visible)) end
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
local SIGNS = { bag = "icon_bag", quests = "icon_quests", crates = "icon_key", odds = "icon_key", looks = "icon_petal", relics = "icon_weapon", robux = "icon_shop", depot = "icon_bus", mystery = "icon_weapon", feed = "icon_tree", build = "icon_turret", market = "icon_sell", sell = "icon_sell", shed = "icon_workshop" }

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
local function row(icon: string, name: string, desc: string, buttons)
	n += 1
	local r = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, 80), BackgroundTransparency = 1, Parent = list })
	Kit.picture("card", { Size = UDim2.fromScale(1, 1), Parent = r }, 0.6)
	local box = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1, Round = 8, Parent = r })
	Kit.picture("slot", { Name = "Art", Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 1, 8), Parent = box })
	if Kit.Art.ITEMS[icon] then Kit.picture(icon, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), Parent = box })
	elseif Kit.Assets:FindFirstChild(icon) or icon:match("^crate_") or Loot.look[icon] then Kit.icon(icon, { Size = UDim2.fromScale(1, 1), Parent = box })
	else make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = icon, Font = Kit.head, TextSize = 34, TextColor3 = col.gold, Parent = box }) end
	local space = 100
	for _, b in buttons do space += (b.w or 96) + 8 end
	make("TextLabel", { Position = UDim2.fromOffset(84, 11), Size = UDim2.new(1, -space, 0, 26), Font = Kit.head, TextSize = 21, TextColor3 = col.ink, Text = name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
	make("TextLabel", { Position = UDim2.fromOffset(84, 37), Size = UDim2.new(1, -space, 0, 34), TextSize = 16, TextColor3 = col.inkDim, Text = desc, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	local x = -10
	for i = #buttons, 1, -1 do
		local b = buttons[i]
		local w = b.w or 96
		local btn, label = Kit.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(w, 50), Active = not b.off, Parent = r }, b.off and Color3.fromRGB(196, 176, 146) or b.color or col.leaf, b.text, 17)
		label.TextColor3 = b.off and col.dim or col.text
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
	show("sell", town and "Town Market" or "Shipping Bin", town and "The town pays " .. math.floor(C.MarketBonus * 100 - 99.5) .. "% more than the bin on the farm." or "Sell what you don't need. The market in Mossbrook pays more.", function()
		local g = goods()
		if #g == 0 then row("C_CARROT", "Nothing to sell yet", "Harvest crops or gather wild plants outside the farm.", {}) end
		for _, id in g do
			local have, price = Kit.count(id), C.sellPrice(id, town)
			row(Kit.itemKey(id), C.itemName(id) .. "  x" .. have, price .. " coins each", {
				{ text = "Sell 1", fn = function() ask("sell", id, 1) end },
				{ text = "All +" .. price * have, w = 116, fn = function() ask("sell", id, have) end },
			})
		end
	end)
end

function Menus.feed()
	show("feed", "Heart Tree", "Offer crops to heal the tree and store sunlight for the Sunburst.", function()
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
local function mixRow(id)
	local d = C.turret(id)
	tint(row(Look.key(id), d.name .. (Kit.count(id) > 1 and "  x" .. Kit.count(id) or ""), string.format("%s. %d damage, %d health, %d range", d.powerText, d.damage, d.hp, d.range), {
		{ text = "Place", w = 110, color = col.honey, fn = function() Menus.close() Day.place("turret", id) end },
	}), d.tier.color)
end

function Menus.build()
	show("build", "Turret Workbench", "Turrets planted: " .. Kit.State:GetAttribute("Turrets") .. " of " .. Kit.State:GetAttribute("TurretCap") .. ". Walk up to one later to upgrade or repair it.", function()
		for _, id in mixes() do mixRow(id) end
		for _, id in C.CropOrder do
			local d = C.Turrets[id]
			local have = Kit.count(id)
			local ok = have >= d.need and Kit.profile.coins >= d.coins
			row("T_" .. id:upper(), d.name, d.desc .. "\n" .. have .. "/" .. d.need .. " " .. C.Crops[id].name .. " and " .. d.coins .. " coins", {
				{ text = ok and "Place" or "Need more", w = 110, off = not ok, fn = function() Menus.close() Day.place("turret", id) end },
			})
		end
	end)
end

-- The workshop in the shed: scrap projects for the whole farm.
function Menus.shed()
	show("shed", "Salvage Workshop", "Strip wrecks along the roads for scrap. Every project helps the whole farm.", function()
		local have = Kit.count("scrap")
		for _, id in C.ShedOrder do
			local d, level = C.Shed[id], Kit.State:GetAttribute("Shed_" .. id) or 0
			local cost = C.ShedCosts[level + 1]
			local text = d.desc:format(math.floor(d.step * math.min(level + 1, #C.ShedCosts) * 100 + 0.5))
			if cost then text ..= "\n" .. have .. "/" .. cost.scrap .. " scrap and " .. cost.coins .. " coins" end
			local ok = cost and have >= cost.scrap and Kit.profile.coins >= cost.coins
			row(d.icon, d.name .. (level > 0 and "  Lv " .. level or ""), text, {
				{ text = not cost and "Finished" or ok and "Build" or "Need more", w = 110, off = not ok, fn = function() ask("shed", "build", id) end },
			})
		end
		row("F_SCRAP", "Scrap  x" .. have, "Melt down what you don't need for " .. C.Scrap.coins .. " coins each", {
			{ text = "Melt 5", off = have < 1, fn = function() ask("shed", "melt") end },
		})
	end)
end

function Menus.bag()
	if current == "bag" then return Menus.close() end
	if wheel.Visible then return end
	if Kit.night() then return end
	show("bag", "Bag", "Rare finds, crops, wild plants and decorations you are carrying.", function()
		local any = false
		for _, id in mixes() do any = true mixRow(id) end
		for _, id in C.CropOrder do
			local r, have = C.RareSeeds[id], Kit.count("rare_" .. id)
			if have > 0 then
				any = true
				tint(row("C_" .. id:upper(), r.name .. "  x" .. have, "Rare. " .. r.power .. ": " .. r.desc .. " Mix it at the cauldron", {}), r.color)
			end
		end
		if Kit.count("scrap") > 0 then
			any = true
			row("F_SCRAP", "Scrap  x" .. Kit.count("scrap"), "Spend it on projects at the workshop in the shed", {})
		end
		for _, id in C.DecorOrder do
			if Kit.count("decor_" .. id) > 0 then
				any = true
				row("D_" .. id:upper(), C.Decor[id].name .. "  x" .. Kit.count("decor_" .. id), C.Decor[id].wall and "Hangs on a wall in your house" or C.Decor[id].indoor and "Furniture for your house" or "Decoration for your farm or house", { { text = "Place", fn = function() Menus.close() Day.place("decor", id) end } })
			end
		end
		for _, id in goods() do
			any = true
			local fans = {}
			for _, who in N.Order do if N.taste(who, id) == "love" and C.hearts(Kit.profile.friends[who]) >= 1 then table.insert(fans, N.List[who].name:match("^%S+ ?%S*")) end end
			row(Kit.itemKey(id), C.itemName(id) .. "  x" .. Kit.count(id), "Sells for " .. C.sellPrice(id) .. (#fans > 0 and ". Loved by " .. table.concat(fans, ", ") or ""), {})
		end
		if not any then row("C_CARROT", "Your bag is empty", "Seeds are on the bar at the bottom of the screen.", {}) end
	end)
end

-- MIXING RARE SEEDS -----------------------------------------------------------------
-- The wheel: a ring of coloured pegs, more pegs for likelier tiers. The server has already chosen the prize.
local PEGS, SPIN = 24, 5.2
local wheelIn, hub, prize, about, wheelButtons, ringBox
wheel, wheelIn = Kit.board({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(560, 640), Round = 24, Visible = false, Active = true, ZIndex = 30, Parent = Kit.gui }, col.paper, 12)
wheel:SetAttribute("Solid", true)
wheel:GetPropertyChangedSignal("Visible"):Connect(cover)
ringBox = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), Size = UDim2.fromOffset(404, 404), BackgroundColor3 = col.bark, Round = 202, Parent = wheelIn })
Kit.picture("wheel_rim", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(484, 484), ZIndex = 2, Parent = ringBox })
local rim = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = ringBox })
hub = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(224, 224), BackgroundColor3 = col.slot, Round = 112, Line = col.honey, ZIndex = 3, Parent = ringBox })
local pointer = Kit.picture("wheel_pointer", { AnchorPoint = Vector2.new(0.5, 0.2), Position = UDim2.new(0.5, 0, 0, -26), Size = UDim2.fromOffset(48, 64), ZIndex = 5, Parent = ringBox })
prize = make("TextLabel", { Position = UDim2.new(0, 10, 0, 454), Size = UDim2.new(1, -20, 0, 36), Font = Kit.head, TextSize = 28, TextColor3 = col.ink, Parent = wheelIn })
about = make("TextLabel", { Position = UDim2.new(0, 20, 0, 490), Size = UDim2.new(1, -40, 0, 44), TextSize = 17, TextColor3 = col.inkDim, TextWrapped = true, Parent = wheelIn })
wheelButtons = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.fromOffset(330, 50), BackgroundTransparency = 1, Parent = wheelIn }, { Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center) })

local function spinWheel(body: string, power: string, tier: number)
	local id = C.mixId(body, power, tier)
	local d = C.turret(id)
	-- share out the pegs, at least one each, and spread each tier around the ring
	local counts, total, bag = {}, 0, {}
	for i, share in C.mixOdds(body, power) do counts[i] = math.max(1, math.floor(share * PEGS + 0.5)) total += counts[i] end
	counts[1] += PEGS - total
	for i, n in counts do for k = 1, n do table.insert(bag, { i, (k - 0.5) / n + i * 0.013 }) end end
	table.sort(bag, function(a, b) return a[2] < b[2] end)
	rim:ClearAllChildren()
	local options = {}
	for i, b in bag do
		local a = (i - 1) / PEGS * 360
		local t = C.Tiers[b[1]]
		local peg = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.sin(math.rad(a)) * 162, 0.5, -math.cos(math.rad(a)) * 162), Size = UDim2.fromOffset(38, 76), Rotation = a, BackgroundColor3 = t.color, Round = 9, Line = col.bark, Parent = rim })
		Kit.shade(peg, 0.3)
		make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, TextSize = 24, Outline = 1.5, Text = ({ "I", "II", "III", "IV", "V" })[b[1]], Parent = peg })
		if b[1] == tier then table.insert(options, a) end
	end
	hub:ClearAllChildren()
	make("UICorner", { CornerRadius = UDim.new(0, 112), Parent = hub })
	local edge = make("UIStroke", { Color = col.honey, Thickness = 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = hub })
	Kit.icon(Look.key(id), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84), Parent = hub })
	for _, c in wheelButtons:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	prize.Text, prize.TextColor3 = C.RareSeeds[body].name .. " + " .. C.RareSeeds[power].name, col.ink
	about.Text = "The cauldron is choosing..."
	rim.Rotation = 0
	wheel.Visible = true
	local goal = 360 * 6 - options[math.random(#options)] + (math.random() - 0.5) * 9
	local spin = Kit.tween(rim, SPIN, { Rotation = goal }, Enum.EasingStyle.Quint)
	local last = 0
	local ticking = rim:GetPropertyChangedSignal("Rotation"):Connect(function()
		local step = math.floor(rim.Rotation / (360 / PEGS) + 0.5)
		if step ~= last then
			last = step
			Kit.sound("click", nil, 1.3)
			pointer.Rotation = 14
			Kit.tween(pointer, 0.1, { Rotation = 0 })
		end
	end)
	spin.Completed:Once(function()
		ticking:Disconnect()
		if not wheel.Visible then return end
		edge.Color = d.tier.color
		hub.BackgroundColor3 = d.tier.color:Lerp(col.slot, 0.45)
		hub.Size = UDim2.fromOffset(180, 180)
		Kit.tween(hub, 0.5, { Size = UDim2.fromOffset(224, 224) }, Enum.EasingStyle.Back)
		prize.Text, prize.TextColor3 = d.name .. "!", d.tier.color:Lerp(col.ink, 0.25)
		about.Text = string.format("%s. %d damage, %d health, %d range", d.powerText, d.damage, d.hp, d.range)
		Kit.sound("coin", nil, 0.6 + tier * 0.12)
		if tier >= 4 then Kit.sound("boom", nil, 1.3) end
		for i, b in { { "Place it", col.leaf, function() Day.place("turret", id) end }, { "Keep it", col.wood, function() end } } do
			local btn = Kit.button({ LayoutOrder = i, Size = UDim2.fromOffset(150, 48), Parent = wheelButtons }, b[2], b[1], 20)
			btn.Activated:Connect(function() wheel.Visible = false b[3]() end)
		end
	end)
end

local pickA, pickB
function Menus.mix()
	if wheel.Visible then return end
	pickA, pickB = nil, nil
	show("mix", "Seed Cauldron", "Choose a rare seed for the turret shape, then one for its power.", function()
		local function have(id, other) return Kit.count("rare_" .. id) - (other == id and 1 or 0) end
		if pickA and have(pickA, pickB) < 1 then pickA = nil end
		if pickB and have(pickB, pickA) < 1 then pickB = nil end
		n += 1
		local top = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, 176), BackgroundColor3 = Color3.fromRGB(44, 40, 62), Round = 10, Line = col.plum, Parent = list })
		local wash = Instance.new("UIGradient")
		wash.Color = ColorSequence.new(Color3.fromRGB(255,255,255), Color3.fromRGB(150,168,201))
		wash.Rotation = 28
		wash.Parent = top
		for i, p in { { pickA, "1   Shape" }, { pickB, "2   Power" } } do
			local box = make("Frame", { Position = UDim2.fromOffset(14 + (i - 1) * 118, 14), Size = UDim2.fromOffset(104, 104), BackgroundColor3 = p[1] and C.RareSeeds[p[1]].color:Lerp(col.slot, 0.35) or col.slot, Round = 10, Line = p[1] and col.gold or col.line, Parent = top })
			if p[1] then Kit.icon("C_" .. p[1]:upper(), { Size = UDim2.fromScale(1, 1), Parent = box })
			else make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "+", Font = Kit.head, TextSize = 48, TextColor3 = col.gold, Parent = box }) end
			make("TextLabel", { Position = UDim2.fromOffset(14 + (i - 1) * 118, 122), Size = UDim2.fromOffset(104, 42), TextSize = 16, TextWrapped = true, TextColor3 = col.paper, Text = p[1] and (i == 1 and C.Crops[p[1]].name .. " Turret" or C.RareSeeds[p[1]].power) or p[2], Parent = top })
		end
		local ready = pickA and pickB
		local odds = C.mixOdds(pickA or "carrot", pickB or "carrot")
		for i, t in C.Tiers do
			local chip = make("Frame", { Position = UDim2.fromOffset(252 + (i - 1) * 82, 14), Size = UDim2.fromOffset(76, 74), BackgroundColor3 = t.color:Lerp(Color3.fromRGB(17,28,40), 0.62), BackgroundTransparency = ready and 0 or 0.35, Round = 12, Line = t.color, Parent = top })
			make("Frame", { Position = UDim2.fromOffset(8, 65), Size = UDim2.fromOffset(60, 4), BackgroundColor3 = t.color, Round = 2, Parent = chip })
			make("TextLabel", { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 30), Font = Kit.head, TextSize = 21, Outline = 1.5, Text = ready and string.format("%.1f%%", odds[i] * 100) or "–", Parent = chip })
			make("TextLabel", { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 0, 22), TextSize = 14, Outline = 1, Text = t.name, Parent = chip })
		end
		make("TextLabel", { Position = UDim2.fromOffset(252, 96), Size = UDim2.fromOffset(240, 68), TextSize = 16, TextWrapped = true, TextColor3 = col.paper, TextXAlignment = Enum.TextXAlignment.Left, Text = ready and "Mythic and Worldroot turrets inherit both powers." or "Choose two seeds to see your odds. Find rare seeds by harvesting crops.", Parent = top })
		local go, label = Kit.button({ Position = UDim2.fromOffset(506, 102), Size = UDim2.fromOffset(150, 56), Active = ready ~= nil, Parent = top }, ready and col.leaf or col.wood, "Mix seeds", 21)
		label.TextColor3 = ready and col.text or col.dim
		local sent = false
		go.Activated:Connect(function()
			if not (pickA and pickB) or sent then return end
			sent = true
			local a, b = pickA, pickB
			local ok, tier = Kit.call("mix", a, b)
			if ok then
				Hud.did("mix")
				Menus.close()
				spinWheel(a, b, tier)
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
				tint(row("C_" .. id:upper(), r.name .. "  x" .. count, C.Crops[id].name .. " Turret shape, or " .. r.power .. ": " .. r.desc, {
					{ text = pickA == id and "Shape \u{2713}" or "Shape", w = 92, color = pickA == id and col.honey or nil, off = pickA ~= id and have(id, pickB) < 1, fn = function() pickA = pickA ~= id and id or nil Menus.refresh() end },
					{ text = pickB == id and "Power \u{2713}" or "Power", w = 92, color = pickB == id and col.honey or nil, off = pickB ~= id and have(id, pickA) < 1, fn = function() pickB = pickB ~= id and id or nil Menus.refresh() end },
				}), r.color)
			end
		end
		if not any then row("C_PUMPKIN", "No rare seeds yet", string.format("Each harvest has a chance: %d%% for carrots, up to %d%% for pumpkins.", C.rareChance("carrot") * 100 + 0.5, C.rareChance("pumpkin") * 100 + 0.5), {}) end
	end)
end

function Menus.house()
	show("house", "Your House", "Expand it and restyle it. Friendship with Juniper lowers these prices.", function()
		local p, H = Kit.profile, C.House
		local hearts, level = C.hearts(p.friends.juniper), Kit.State:GetAttribute("HouseLevel")
		local cost = H.costs[level]
		local price = cost and C.price(cost, hearts)
		row("D_BED", cost and "Build the " .. H.names[level + 1]:lower() or "Fully expanded", cost and ({ "A bright new wing on one side of the hall.", "A second wing on the other side.", "Stairs and a whole new floor above the hall." })[level] or "Every room is yours to decorate.", {
			{ text = cost and "Build " .. price or "Done", w = 130, off = not cost or p.coins < price, fn = function() ask("house", "expand") end },
		})
		local style = C.price(H.styleCost, hearts)
		for _, set in { { "wall", H.walls, "HouseWall", "walls" }, { "floor", H.floors, "HouseFloor", "floors" } } do
			for i, s in set[2] do
				local on = Kit.State:GetAttribute(set[3]) == i
				local locked = s.shop and not p.bought[s.shop]
				local r = row(" ", s.name .. " " .. set[4], on and "In use now" or locked and "Comes with the " .. Loot.Shop[s.shop].name .. " pack" or "Changes every room", { { text = on and "In use" or locked and "Locked" or "Use " .. style, w = 110, off = on or locked or p.coins < style, fn = function() if ask("house", set[1], i) then Menus.refresh() end end } })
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
	local function text(have) return have > 0 and string.format("%d hearts with %s: %d%% off", have, d.name, have * C.DiscountPerHeart * 100) or "Become friends for better prices." end
	show("shop_" .. id, d.name .. "'s " .. ({ seeds = "Seeds", weapons = "Forge", decor = "Workshop", tonics = "Tonics", orders = "Kitchen", tree = "Blessings" })[d.shop], text(h), function()
		local p = Kit.profile
		local hearts = C.hearts(p.friends[id])
		if d.shop == "seeds" then
			for _, item in C.CropOrder do
				local c = C.Crops[item]
				local price = C.price(c.seed, hearts)
				local locked = hearts < c.hearts
				row("C_" .. item:upper(), c.name .. " Seeds", locked and "Marla sells these at " .. c.hearts .. " hearts" or string.format("%d coins. %d hours to grow, sells for %d. You have %d", price, c.hours, c.sell, Kit.count("seed_" .. item)), {
					{ text = "Buy 1", off = locked or p.coins < price, w = 80, fn = function() ask("buy", id, item, 1) end },
					{ text = "Buy 5", off = locked or p.coins < price * 5, w = 80, fn = function() ask("buy", id, item, 5) end },
				})
			end
		elseif d.shop == "weapons" then
			local stock = table.clone(C.WeaponOrder)
			for _, item in C.RelicOrder do if p.weapons[item] then table.insert(stock, item) end end -- Bram will work on anything
			for _, item in stock do
				local w, level = C.Weapons[item], p.weapons[item]
				if level then
					local cost = C.WeaponUpgradeCost[level + 1]
					local price = cost and C.price(cost, hearts)
					row("W_" .. item:upper(), w.name .. (level > 0 and " +" .. level or ""), "Damage " .. math.floor(w.damage * C.WeaponUpgradeScale[level]) .. (cost and " to " .. math.floor(w.damage * C.WeaponUpgradeScale[level + 1]) or ". Fully upgraded"), {
						{ text = cost and "Upgrade " .. price or "Max", w = 130, off = not cost or p.coins < price, color = col.honey, fn = function() ask("buy", id, item) end },
					})
				else
					local price, need = C.price(w.price, hearts), w.hearts or 0
					row("W_" .. item:upper(), w.name, w.desc .. (hearts < need and " Needs " .. need .. " hearts." or ""), { { text = "Buy " .. price, w = 130, off = hearts < need or p.coins < price, fn = function() ask("buy", id, item) end } })
				end
			end
		elseif d.shop == "decor" then
			for _, item in C.DecorOrder do
				local price = C.price(C.Decor[item].price, hearts)
				row("D_" .. item:upper(), C.Decor[item].name, (C.Decor[item].indoor and "For your house. " or "For the farm or house. ") .. "You have " .. Kit.count("decor_" .. item), { { text = "Buy " .. price, w = 110, off = p.coins < price, fn = function() ask("buy", id, item) end } })
			end
		elseif d.shop == "tonics" then
			for _, item in C.PerkOrder do
				local k = C.Perks[item]
				local price = C.price(k.price, hearts)
				row(({ ironroot = "icon_heart", quickpick = "icon_reload", swiftsap = "icon_run", greenthumb = "icon_plus" })[item], k.name, k.desc .. " Lasts forever.", { { text = p.perks[item] and "Owned" or "Drink " .. price, w = 120, off = p.perks[item] or p.coins < price, fn = function() ask("buy", id, item) end } })
			end
		elseif d.shop == "orders" then
			local item, count, pay = Kit.State:GetAttribute("OrderItem"), Kit.State:GetAttribute("OrderCount"), Kit.State:GetAttribute("OrderCoins")
			row("C_" .. item:upper(), "Today's order: " .. count .. " " .. C.Crops[item].name, "Pays " .. pay .. " coins and the whole town hears about it. You have " .. Kit.count(item), { { text = "Deliver", w = 110, off = Kit.count(item) < count, fn = function() ask("order") end } })
		else
			local level = Kit.State:GetAttribute("TreeLevel")
			local cost = C.Tree.upgradeCost[level]
			local price = cost and C.price(cost, hearts)
			row("HEARTTREE", "Heart Tree level " .. level, cost and string.format("Next: +%d health, +%d turrets, stronger Sunburst", C.Tree.hpPerLevel, C.Tree.capPerLevel) or "In full bloom", { { text = cost and "Grow " .. price or "Max", w = 120, off = not cost or p.coins < price, fn = function() ask("buy", id, "tree") end } })
		end
	end)
end

local function gifts(id: string)
	show("gift_" .. id, "Gift for " .. N.List[id].name, "One gift a day. Everyone has favorites.", function()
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

local function endTalk() talk.Visible = false talkId = nil end
local function choice(text, color, fn)
	local b = Kit.button({ Size = UDim2.fromOffset(160, 48), Parent = choices }, color, text, 19)
	b.Activated:Connect(fn)
end

function Menus.talk(id: string, line: string)
	Menus.close()
	Kit.draw(false)
	local d = N.List[id]
	talkId = id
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
	heartText.Text = string.rep("\u{2665}", h) .. string.rep("\u{2661}", C.MaxHearts - h)
	for _, c in choices:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	choice(({ orders = "See the order", tree = "Grow the tree" })[d.shop] or "Shop", col.leaf, function() endTalk() shop(id) end)
	choice("Give a gift", col.berry, function() endTalk() gifts(id) end)
	choice("Goodbye", col.wood, endTalk)
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	talkFrom = root and root.Position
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

function Menus.refresh()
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
		sideScale.Scale = t and 1.3 or 1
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
	local bag = corner("Bag", "B", "Up", "icon_bag", Menus.bag)
	local weapon = corner("Weapon", "G", "Down", "icon_weapon", function() Kit.draw(true) end)
	local extra = {}
	for i, q in Menus.extra or {} do extra[i] = corner(q[1], q[2], "", q[5], q[4]) end
	Menus.side = side
	Kit.Inputs.Common.Bag.Pressed:Connect(function() if not Kit.hub() then Menus.bag() end end)
	local function phase()
		-- the depot has the shop, the farm has the bag and weapons
		local hub, free = Kit.hub(), not Kit.armed()
		bag.Visible, weapon.Visible = free and not hub, free and not hub
		for _, b in extra do b.Visible = free and (hub or b.Name ~= "Shop") end
		local up = 0
		for _, b in { bag, weapon, table.unpack(extra) } do
			if b.Visible then b.Position = UDim2.new(1, 0, 1, -up) up += 56 end
		end
		if Kit.armed() or Kit.night() then Menus.close() endTalk() wheel.Visible = false end
	end
	Kit.armedChanged.Event:Connect(phase)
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
