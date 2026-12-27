-- Menus: bag, selling, offering to the tree, turret building, shops and conversations.
local RS = game:GetService("ReplicatedStorage")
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
local roaming = { bag = true, quests = true, crates = true, looks = true, robux = true } -- menus that stay open while walking

local frame, page = Kit.board({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 530), Round = 24, Visible = false, Active = true, ZIndex = 20, Parent = Kit.gui }, col.paper, 12)
frame:SetAttribute("Solid", true)
local head = make("Frame", { Position = UDim2.fromOffset(42, 4), Size = UDim2.new(1, -84, 0, 54), BackgroundColor3 = col.bark, Round = 14, Line = col.wood, Parent = page })
Kit.shade(head, 0.3)
local title = make("TextLabel", { Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -250, 1, 0), Font = Kit.head, TextSize = 29, TextXAlignment = Enum.TextXAlignment.Left, Parent = head })
local wallet = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -66, 0.5, 0), Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = col.bg, Round = 18, Parent = head }, { Kit.list(Enum.FillDirection.Horizontal, 8) })
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 14), Parent = wallet })
Kit.coin({ LayoutOrder = 1, Parent = wallet }, 22)
local purse = make("TextLabel", { LayoutOrder = 2, Size = UDim2.fromOffset(0, 36), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 21, TextColor3 = col.gold, Parent = wallet })
local close = Kit.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(44, 44), Parent = head }, Kit.images.close and col.card or col.berry, Kit.images.close and "" or "\u{00D7}", 30)
Kit.picture("close", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(26, 26), Parent = close })
local note = make("TextLabel", { Position = UDim2.fromOffset(44, 63), Size = UDim2.new(1, -88, 0, 24), TextSize = 18, TextColor3 = col.inkDim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = page })
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(10, 92), Size = UDim2.new(1, -18, 1, -104), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = page })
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

local function clear() for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end end

local function show(id: string, name: string, text: string, draw)
	Kit.draw(false)
	local fresh = current ~= id
	current = id
	title.Text, note.Text = name, text
	redraw = function()
		purse.Text = (Kit.profile and Kit.profile.coins or 0)
		local keep = list.CanvasPosition
		clear()
		draw()
		list.CanvasPosition = keep
	end
	if fresh then
		list.CanvasPosition = Vector2.zero
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		anchor = root and root.Position
		frame.Size = UDim2.fromOffset(715, 495)
		Kit.tween(frame, 0.2, { Size = UDim2.fromOffset(760, 530) }, Enum.EasingStyle.Back)
	end
	frame.Visible = true
	redraw()
end

local n = 0
local function row(icon: string, name: string, desc: string, buttons)
	n += 1
	local r = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, 80), BackgroundColor3 = col.card, Round = 14, Line = col.edge, Parent = list })
	local box = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = col.slot, Round = 12, Line = col.wood, Parent = r })
	if Kit.Assets:FindFirstChild(icon) or icon:match("^crate_") or Loot.look[icon] then Kit.icon(icon, { Size = UDim2.fromScale(1, 1), Parent = box })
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
		label.TextColor3 = b.off and Color3.fromRGB(92, 70, 52) or col.text
		if not b.off then make("UIStroke", { Color = col.bark, Thickness = 1.2, Transparency = 0.35, Parent = label }) end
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
	if ok then Kit.sound("coin") end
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
function Menus.order(): number n += 1 return n end

-- The weapon crate by the shops: the real odds, before paying.
function Menus.mystery()
	show("mystery", "Mystery Weapon Crate", "Gives one weapon you don't own yet. These are your exact odds right now.", function()
		local total, left = 0, {}
		for id, w in C.CrateOdds do if not Kit.profile.weapons[id] then total += w table.insert(left, { id, w }) end end
		table.sort(left, function(a, b) return a[2] == b[2] and a[1] < b[1] or a[2] > b[2] end)
		row("P_CRATE", total == 0 and "You own every weapon" or "Open the crate", "Costs " .. C.CrateCost .. " coins", {
			{ text = "Open", off = total == 0 or Kit.profile.coins < C.CrateCost, color = col.honey, fn = function() if ask("mystery") then Menus.close() end end },
		})
		for _, q in left do row("W_" .. q[1]:upper(), C.Weapons[q[1]].name .. "  " .. Loot.percent(q[2] / total * 100), C.Weapons[q[1]].desc, {}) end
	end)
end

function Menus.sell()
	show("sell", "Shipping Bin", "Sell what you don't need. Turrets are built from crops, so keep some back.", function()
		local g = goods()
		if #g == 0 then row("C_CARROT", "Nothing to sell yet", "Harvest crops or gather wild plants outside the farm.", {}) end
		for _, id in g do
			local have, price = Kit.count(id), C.sellPrice(id)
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
local function tint(r, color) r:FindFirstChildOfClass("Frame").BackgroundColor3 = color:Lerp(col.slot, 0.35) end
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
ringBox = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(420, 420), BackgroundColor3 = col.bark, Round = 210, Line = col.wood, Parent = wheelIn })
local rim = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = ringBox })
hub = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(224, 224), BackgroundColor3 = col.slot, Round = 112, Line = col.honey, ZIndex = 3, Parent = ringBox })
local pointer = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(30, 30), Rotation = 45, BackgroundColor3 = col.gold, Round = 6, Line = col.bark, ZIndex = 5, Parent = ringBox })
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
			pointer.Rotation = 57
			Kit.tween(pointer, 0.1, { Rotation = 45 })
		end
	end)
	spin.Completed:Once(function()
		ticking:Disconnect()
		if not wheel.Visible then return end
		edge.Color = d.tier.color
		hub.BackgroundColor3 = d.tier.color:Lerp(col.slot, 0.45)
		hub.Size = UDim2.fromOffset(180, 180)
		Kit.tween(hub, 0.5, { Size = UDim2.fromOffset(224, 224) }, Enum.EasingStyle.Back)
		prize.Text, prize.TextColor3 = d.name .. "!", d.tier.color:Lerp(col.ink, 0.45)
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
		local top = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, 176), BackgroundColor3 = Color3.fromRGB(30, 52, 52), Round = 18, Line = col.honey, Parent = list })
		local wash = Instance.new("UIGradient")
		wash.Color = ColorSequence.new(Color3.fromRGB(255,255,255), Color3.fromRGB(150,168,201))
		wash.Rotation = 28
		wash.Parent = top
		for i, p in { { pickA, "1   Shape" }, { pickB, "2   Power" } } do
			local box = make("Frame", { Position = UDim2.fromOffset(14 + (i - 1) * 118, 14), Size = UDim2.fromOffset(104, 104), BackgroundColor3 = p[1] and C.RareSeeds[p[1]].color:Lerp(col.slot, 0.35) or Color3.fromRGB(40, 73, 70), Round = 20, Line = p[1] and col.gold or Color3.fromRGB(104,155,136), Parent = top })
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
		local go, label = Kit.button({ Position = UDim2.fromOffset(506, 102), Size = UDim2.fromOffset(150, 56), Active = ready ~= nil, Parent = top }, ready and Color3.fromRGB(29,132,95) or Color3.fromRGB(196, 176, 146), "Mix seeds", 21)
		label.TextColor3 = ready and col.text or Color3.fromRGB(92, 70, 52)
		local sent = false
		go.Activated:Connect(function()
			if not (pickA and pickB) or sent then return end
			sent = true
			local a, b = pickA, pickB
			local ok, tier = Kit.call("mix", a, b)
			if ok then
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
				r:FindFirstChildOfClass("Frame").BackgroundColor3 = s.color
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
			for _, item in C.WeaponOrder do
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
				row(({ ironroot = "\u{2665}", quickpick = "R", swiftsap = "\u{00BB}", greenthumb = "+1" })[item], k.name, k.desc .. " Lasts forever.", { { text = p.perks[item] and "Owned" or "Drink " .. price, w = 120, off = p.perks[item] or p.coins < price, fn = function() ask("buy", id, item) end } })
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
local face = make("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(150, 158), BackgroundColor3 = Color3.fromRGB(150, 190, 176), Round = 14, Line = col.wood, ClipsDescendants = true, Parent = sheet })
local who = make("TextLabel", { Position = UDim2.fromOffset(186, 14), Size = UDim2.new(1, -210, 0, 30), Font = Kit.head, TextSize = 25, TextColor3 = Color3.fromRGB(160, 86, 28), TextXAlignment = Enum.TextXAlignment.Left, Parent = sheet })
local heartText = make("TextLabel", { Position = UDim2.fromOffset(186, 16), Size = UDim2.new(1, -210, 0, 26), TextSize = 21, TextColor3 = col.berry, TextXAlignment = Enum.TextXAlignment.Right, Parent = sheet })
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
	local function corner(x, w, text, key, pad, color, art, fn)
		local b = Kit.button({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, x, 1, -14), Size = UDim2.fromOffset(w, 54), Round = 14, Parent = Kit.gui }, color, "", 21)
		make("UIScale", { Scale = 0.74, Parent = b })
		local holder = make("Frame", { Size = UDim2.new(1, 0, 1, -5), BackgroundTransparency = 1, Parent = b }, { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) })
		Kit.key({ LayoutOrder = 1, Parent = holder }, key, pad)
		make("TextLabel", { LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), Font = Kit.head, TextSize = 20, Text = text, Outline = 1.5, Parent = holder })
		Kit.picture(art, { LayoutOrder = 3, Size = UDim2.fromOffset(34, 34), Parent = holder })
		b.Activated:Connect(fn)
		return b
	end
	local bag = corner(-20, Kit.images.bag and 146 or 112, "Bag", "B", "Up", col.wood, "bag", Menus.bag)
	local weapon = corner(-20, Kit.images.weapon and 184 or 150, "Weapon", "G", "Down", col.honey, "weapon", function() Kit.draw(true) end)
	weapon.Position = UDim2.new(1, -20, 1, -60)
	local extra = {}
	for i, q in Menus.extra or {} do
		extra[i] = corner(-20, 150, q[1], q[2], "", q[3], "", q[4])
		extra[i].Position = UDim2.new(1, -20, 1, -60 - i * 46)
		extra[i].Name = q[1]
	end
	Kit.Inputs.Common.Bag.Pressed:Connect(Menus.bag)
	local function phase()
		bag.Visible, weapon.Visible = not Kit.armed(), not Kit.armed()
		for _, b in extra do b.Visible = not Kit.armed() end
		if Kit.armed() or Kit.night() then Menus.close() endTalk() wheel.Visible = false end
	end
	Kit.armedChanged.Event:Connect(phase)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(phase)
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
