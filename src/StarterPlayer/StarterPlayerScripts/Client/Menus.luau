-- Menus: bag, selling, offering to the tree, turret building, shops and conversations.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local N = require(RS.Shared.Npcs)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Day = require(script.Parent.Day)
local make, col = Kit.make, Kit.color

local Menus = {}
local current, redraw, anchor = nil, nil, nil

local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 500), BackgroundColor3 = col.bg, Round = 18, Line = col.line, Visible = false, Active = true, ZIndex = 20, Parent = Kit.gui })
frame:SetAttribute("Solid", true)
local title = make("TextLabel", { Position = UDim2.fromOffset(24, 16), Size = UDim2.new(1, -220, 0, 34), Font = Kit.head, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left, Parent = frame })
local purse = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -72, 0, 18), Size = UDim2.fromOffset(200, 30), Font = Kit.head, TextSize = 22, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Right, Parent = frame })
local close = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 14), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = col.slot, Text = "\u{00D7}", TextSize = 28, Font = Kit.head, Round = 10, Parent = frame })
local note = make("TextLabel", { Position = UDim2.fromOffset(24, 54), Size = UDim2.new(1, -48, 0, 24), TextSize = 18, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame })
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(20, 90), Size = UDim2.new(1, -40, 1, -108), BackgroundTransparency = 1, ScrollBarThickness = 6, ScrollBarImageColor3 = col.line, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = frame })
local rows = Kit.list(nil, 8)
rows.VerticalAlignment = Enum.VerticalAlignment.Top
rows.Parent = list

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
		purse.Text = (Kit.profile and Kit.profile.coins or 0) .. " coins"
		local keep = list.CanvasPosition
		clear()
		draw()
		list.CanvasPosition = keep
	end
	if fresh then
		list.CanvasPosition = Vector2.zero
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		anchor = root and root.Position
		frame.Size = UDim2.fromOffset(680, 460)
		Kit.tween(frame, 0.2, { Size = UDim2.fromOffset(720, 500) }, Enum.EasingStyle.Back)
	end
	frame.Visible = true
	redraw()
end

local n = 0
local function row(icon: string, name: string, desc: string, buttons)
	n += 1
	local r = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -10, 0, 78), BackgroundColor3 = col.panel, Round = 12, Parent = list })
	local box = make("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = col.slot, Round = 10, Parent = r })
	if Kit.Assets:FindFirstChild(icon) then Kit.icon(icon, { Size = UDim2.fromScale(1, 1), Parent = box })
	else make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = icon, Font = Kit.head, TextSize = 34, TextColor3 = col.gold, Parent = box }) end
	local space = 100
	for _, b in buttons do space += (b.w or 96) + 8 end
	make("TextLabel", { Position = UDim2.fromOffset(84, 11), Size = UDim2.new(1, -space, 0, 26), Font = Kit.head, TextSize = 21, Text = name, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
	make("TextLabel", { Position = UDim2.fromOffset(84, 37), Size = UDim2.new(1, -space, 0, 34), TextSize = 16, TextColor3 = col.dim, Text = desc, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	local x = -10
	for i = #buttons, 1, -1 do
		local b = buttons[i]
		local w = b.w or 96
		local btn = make("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(w, 46), Text = b.text, TextWrapped = true, Font = Kit.head, TextSize = 17, Round = 10, BackgroundColor3 = b.off and col.slot or b.color or Color3.fromRGB(94, 142, 68), TextColor3 = b.off and col.dim or col.text, Parent = r })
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

function Menus.build()
	show("build", "Turret Workbench", "Turrets planted: " .. Kit.State:GetAttribute("Turrets") .. " of " .. Kit.State:GetAttribute("TurretCap") .. ". Walk up to one later to upgrade or repair it.", function()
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

function Menus.bag()
	if current == "bag" then return Menus.close() end
	if Kit.night() then return end
	show("bag", "Bag", "Crops, wild plants and decorations you are carrying.", function()
		local any = false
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
				local r = row(" ", s.name .. " " .. set[4], on and "In use now" or "Changes every room", { { text = on and "In use" or "Use " .. style, w = 110, off = on or p.coins < style, fn = function() if ask("house", set[1], i) then Menus.refresh() end end } })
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
						{ text = cost and "Upgrade " .. price or "Max", w = 130, off = not cost or p.coins < price, color = Color3.fromRGB(176, 122, 48), fn = function() ask("buy", id, item) end },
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
local talk = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = UDim2.fromOffset(820, 190), BackgroundColor3 = col.bg, Round = 18, Line = col.line, Visible = false, Active = true, ZIndex = 25, Parent = Kit.gui })
talk:SetAttribute("Solid", true)
local face = make("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(150, 158), BackgroundColor3 = col.slot, Round = 12, ClipsDescendants = true, Parent = talk })
local who = make("TextLabel", { Position = UDim2.fromOffset(186, 14), Size = UDim2.new(1, -210, 0, 30), Font = Kit.head, TextSize = 25, TextColor3 = col.gold, TextXAlignment = Enum.TextXAlignment.Left, Parent = talk })
local heartText = make("TextLabel", { Position = UDim2.fromOffset(186, 16), Size = UDim2.new(1, -210, 0, 26), TextSize = 21, TextColor3 = col.heart, TextXAlignment = Enum.TextXAlignment.Right, Parent = talk })
local said = make("TextLabel", { Position = UDim2.fromOffset(186, 48), Size = UDim2.new(1, -210, 0, 70), TextSize = 21, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = talk })
local choices = make("Frame", { Position = UDim2.fromOffset(186, 128), Size = UDim2.new(1, -210, 0, 46), BackgroundTransparency = 1, Parent = talk }, { Kit.list(Enum.FillDirection.Horizontal, 10) })
local talkId, talkFrom

local function endTalk() talk.Visible = false talkId = nil end
local function choice(text, color, fn)
	local b = make("TextButton", { Size = UDim2.fromOffset(150, 44), Text = text, Font = Kit.head, TextSize = 19, BackgroundColor3 = color, Round = 10, Parent = choices })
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
	choice(({ orders = "See the order", tree = "Grow the tree" })[d.shop] or "Shop", Color3.fromRGB(94, 142, 68), function() endTalk() shop(id) end)
	choice("Give a gift", Color3.fromRGB(184, 84, 104), function() endTalk() gifts(id) end)
	choice("Goodbye", col.slot, endTalk)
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
	local bag = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20), Size = UDim2.fromOffset(92, 52), Text = "Bag", Font = Kit.head, TextSize = 22, BackgroundColor3 = col.bg, Round = 12, Line = col.line, Parent = Kit.gui })
	bag.Activated:Connect(Menus.bag)
	local weapon = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -122, 1, -20), Size = UDim2.fromOffset(118, 52), Text = "Weapon", Font = Kit.head, TextSize = 22, BackgroundColor3 = col.bg, Round = 12, Line = col.line, Parent = Kit.gui })
	weapon.Activated:Connect(function() Kit.draw(true) end)
	local tip = make("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -118), Size = UDim2.fromOffset(300, 24), Text = "G to put it away", TextSize = 17, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Right, Outline = 2, Visible = false, Parent = Kit.gui })
	Kit.Inputs.Common.Bag.Pressed:Connect(Menus.bag)
	local function phase()
		bag.Visible, weapon.Visible, tip.Visible = not Kit.armed(), not Kit.armed(), Kit.drawn
		if Kit.armed() or Kit.night() then Menus.close() endTalk() end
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
				if current and current ~= "bag" and anchor and (root.Position - anchor).Magnitude > 9 then Menus.close() end
				if talkId and talkFrom and (root.Position - talkFrom).Magnitude > 9 then endTalk() end
			end
		end
	end)
end

return Menus
