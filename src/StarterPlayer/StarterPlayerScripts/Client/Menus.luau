-- Menus: bag, selling, turret building, shops and conversations.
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
local roaming = { bag = true, quests = true, crates = true, odds = true, looks = true, relics = true, robux = true, map = true, radio = true, pack = true, special = true } -- menus that stay open while walking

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
Kit.guide(close, "menu_close")
local note = make("TextLabel", { Position = UDim2.fromOffset(16, 20), Size = UDim2.new(1, -150, 0, 42), TextSize = 16, TextWrapped = true, TextColor3 = col.inkDim, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = page })
local wallet = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 34), Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Parent = page }, { Kit.list(Enum.FillDirection.Horizontal, 6) })
local purseCoin = Kit.coin({ LayoutOrder = 1, Parent = wallet }, 24)
local purseScrap = Kit.icon("F_SCRAP", { LayoutOrder = 1, Size = UDim2.fromOffset(32, 32), Visible = false, Parent = wallet }) -- the workshop is paid in scrap
local purse = make("TextLabel", { LayoutOrder = 2, Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, Font = Kit.head, TextSize = 20, TextColor3 = col.gold, Outline = 1.5, Parent = wallet })
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(6, 66), Size = UDim2.new(1, -10, 1, -72), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Parent = page })
local canvas = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = frame })
local rows = Kit.list(nil, 8)
rows.VerticalAlignment = Enum.VerticalAlignment.Top
rows.Parent = list
make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 6), Parent = list })

local talk
local function cover()
	local on = frame.Visible or (talk ~= nil and talk.Visible)
	Hud.cover(on)
	-- Roblox's own thumbstick and jump button would lie over the page
	pcall(function() game:GetService("GuiService").TouchControlsEnabled = not on end)
end
frame:GetPropertyChangedSignal("Visible"):Connect(cover)
-- with a controller, something on the page has to be picked, or its buttons can't be reached
local GuiService = game:GetService("GuiService")
local function pick()
	if UIS.PreferredInput ~= Enum.PreferredInput.Gamepad then return end
	local at = GuiService.SelectedObject
	if not at or not at:IsDescendantOf(frame) then GuiService:Select(frame) end
end
function Menus.close()
	if not current then return end
	local at = GuiService.SelectedObject
	if at and at:IsDescendantOf(frame) then GuiService.SelectedObject = nil end
	current, redraw, anchor = nil, nil, nil
	frame.Visible = false
end
close.Activated:Connect(Menus.close)

local function clear()
	for _, c in list:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
	canvas:ClearAllChildren()
end
local SIGNS = { map = "icon_map", bag = "icon_bag", quests = "icon_quests", crates = "icon_key", odds = "icon_key", looks = "icon_petal", relics = "icon_weapon", robux = "icon_shop", depot = "icon_bus", mystery = "icon_weapon", build = "icon_turret", market = "icon_sell", sell = "icon_sell", shed = "icon_workshop" }

-- How much bigger windows are under a finger: as far as the screen has room for them. w, h: the window with its sign
local function room(w: number, h: number, most: number): number
	if UIS.PreferredInput ~= Enum.PreferredInput.Touch then return 1 end
	local s = Kit.gui.AbsoluteSize / Kit.gui:FindFirstChildOfClass("UIScale").Scale
	return math.clamp(math.min((s.X - 24) / w, (s.Y - 24) / h), 1, most)
end
Menus.room = room

-- how many the player has stands out in every text: "You have 24", "(have 3)" and "x12" at the end
local function counted(text: string): string
	local gold = "#" .. col.gold:ToHex()
	text = text:gsub("(You have )(%d[%d,]*)", '%1<font color="' .. gold .. '">%2</font>')
	text = text:gsub("(%(have )(%d[%d,]*)", '%1<font color="' .. gold .. '">%2</font>')
	return (text:gsub("  (x%d+)$", '  <font color="' .. gold .. '">%1</font>'))
end
-- size: set for menus that draw their own page on the canvas
local function show(id: string, name: string, text: string, draw, size: Vector2?)
	Kit.draw(false)
	local fresh = current ~= id
	current = id
	title.Text, note.Text = name, text
	signArt:ClearAllChildren()
	signArt.Visible = SIGNS[id] ~= nil
	if SIGNS[id] then Kit.picture(SIGNS[id], { Size = UDim2.fromScale(1, 1), Parent = signArt }) end
	note.RichText = true
	note.Text = counted(note.Text)
	list.Visible, note.Visible, wallet.Visible, canvas.Visible = not size, not size, not size, size ~= nil
	redraw = function()
		purseCoin.Visible, purseScrap.Visible = id ~= "shed", id == "shed"
		purse.Text = Kit.profile and (id == "shed" and Kit.count("scrap") or Kit.hub() and C.StartCoins + Kit.profile.pack.coins or Kit.profile.coins) or 0
		local keep = list.CanvasPosition
		clear()
		draw(canvas)
		list.CanvasPosition = keep
		if frame.Visible then pick() end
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
	name, desc = counted(name), counted(desc)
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
	make("TextLabel", { Position = UDim2.fromOffset(84, 11), Size = UDim2.new(1, -space, 0, 26), Font = Kit.head, TextSize = 21, TextScaled = true, RichText = true, TextColor3 = col.ink, Text = name, TextXAlignment = Enum.TextXAlignment.Left, Parent = r }, { make("UITextSizeConstraint", { MaxTextSize = 21, MinTextSize = 11 }) })
	make("TextLabel", { Position = UDim2.fromOffset(84, 37), Size = UDim2.new(1, -space, 1, -40), RichText = true, TextSize = 16, TextColor3 = col.inkDim, Text = desc, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	local x = -10
	for i = #buttons, 1, -1 do
		local b = buttons[i]
		local w = b.w or 96
		local price = b.cost or b.pay or b.scrap
		local btn, label = Kit.button({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, price and -13 or 0), Size = UDim2.fromOffset(w, price and 40 or 50), Active = not b.off, Parent = r }, b.off and Color3.fromRGB(196, 176, 146) or b.color or col.leaf, b.text, 17)
		label.TextColor3 = b.off and col.dim or col.text
		if b.guide and not b.off then Kit.guide(btn, b.guide) end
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
function Menus.talking(): boolean return talk.Visible end
function Menus.order(): number n += 1 return n end

-- The mystery box: every weapon in it with its exact odds. Spinning it happens at the box.
function Menus.mystery()
	local box = Loot.Box
	show("mystery", "Mystery Box", (Kit.profile and Loot.firstBox(Kit.profile, Random.new()) and "Your first spin is free. " or "") .. "These are the exact odds of every " .. box.cost .. " coin spin, the same for everyone.", function()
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
				{ text = "Sell 1", w = 84, pay = price, guide = _ == 1 and "sell" or nil, fn = function() ask("sell", id, 1) end },
				{ text = "Sell 5", w = 84, pay = price * 5, off = have < 5, fn = function() ask("sell", id, 5) end },
				{ text = "Sell all", w = 100, color = col.honey, pay = price * have, fn = function() sure = id Menus.redraw() end },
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
	show("shed", "Salvage Workshop", "Upgrades for the whole farm, paid with scrap from wrecks. They last for the whole run.", function()
		local have = Kit.count("scrap")
		note.Text = "You have " .. C.tone(tostring(have), col.gold) .. " scrap from wrecks. Upgrades help the whole farm for the rest of the run."
		for _, id in C.ShedOrder do
			local d, level = C.Shed[id], Kit.State:GetAttribute("Shed_" .. id) or 0
			local cost = C.shedCost(id, level)
			local text = d.desc:format(math.floor(d.step * math.min(level + 1, d.max or #C.ShedCosts) * 100 + 0.5))
			local ok = cost and have >= cost.scrap
			row(d.icon, d.name .. (level > 0 and "  Lv " .. level or ""), text, {
				{ text = not cost and "Finished" or ok and "Upgrade" or "Need scrap", w = 120, off = not ok, guide = "shed", scrap = cost and cost.scrap, fn = function() ask("shed", "build", id) end },
			})
		end
		row("F_SCRAP", "Scrap  x" .. have, "Save it for the upgrades above, or sell what you don't need. " .. C.scrapPrice() .. " coins each", {
			{ text = "Sell " .. math.clamp(have, 1, 5), w = 120, pay = math.clamp(have, 1, 5) * C.scrapPrice(), color = col.honey, off = have < 1, fn = function() ask("shed", "melt") end },
		})
	end)
end

-- Menus.bag, the inventory, is in Client.Bag
Menus.goods = goods

-- MIXING ----------------------------------------------------------------
-- Two different crops: the body and the shot. An Essence can go in as well. What comes out is shown before anything is paid.
local body, shot, extra
local known = {} -- turrets made since joining: the first of a kind says NEW!
local function made(id: string, bonus: string?)
	local d = C.turret(id)
	local first = not known[id]
	known[id] = true
	local tint = d.tier.color:Lerp(Color3.new(1, 1, 1), 0.2)
	local crop = (d.glow or C.Crops[d.crop].color):Lerp(d.tier.color, 0.35)
	show("mixed", first and "New turret!" or "Turret built!", "", function(on)
		local function center(y, w, h) return { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(w, h) } end
		local function pic(name, y, w, h, color, z, clear)
			local p = center(y, w, h)
			p.ImageColor3, p.ZIndex, p.ImageTransparency, p.Parent = color, z, clear or 0, on
			return Kit.picture(name, p)
		end
		-- light behind it: two fans of rays that turn against each other, and a glow that breathes
		local glow = pic("fx_glow", 158, 420, 420, crop, 1, 0.25)
		local back, front = pic("fx_rays", 158, 400, 400, crop, 2, 0.35), pic("fx_rays", 158, 300, 300, Color3.fromRGB(255, 232, 160), 3, 0.3)
		-- the turret itself, turning
		local p = center(158, 300, 250)
		p.BackgroundTransparency, p.ZIndex, p.Parent = 1, 4, on
		local view = make("ViewportFrame", p)
		view.Ambient, view.LightColor, view.LightDirection = Color3.fromRGB(190, 180, 175), Color3.fromRGB(255, 246, 228), Vector3.new(-0.8, -1, 1)
		local model = Look.make(id)
		local box, size = model:GetBoundingBox()
		model.WorldPivot = box
		model.Parent = view
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.42, -1).Unit * size.Magnitude / 2 / math.tan(math.rad(15)) * 0.95, Vector3.zero)
		cam.Parent = view
		view.CurrentCamera = cam
		local pop = make("UIScale", { Scale = 0.3, Parent = view })
		Kit.tween(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		local badge
		if first then
			badge = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 150, 0, 76), Size = UDim2.fromOffset(150, 106), BackgroundTransparency = 1, Rotation = 12, ZIndex = 6, Parent = on }, { make("UIScale", { Scale = 1 }) })
			Kit.picture("fx_pow", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(255, 84, 64), ZIndex = 6, Parent = badge })
			make("TextLabel", { Size = UDim2.fromScale(1, 1), Font = Kit.head, Text = "NEW!", TextSize = 34, TextColor3 = Color3.fromRGB(255, 240, 120), Outline = 3, ZIndex = 7, Parent = badge })
		end
		task.spawn(function()
			while view.Parent and on.Parent do
				local now = os.clock()
				model:PivotTo(CFrame.Angles(0, now * 0.9, 0))
				back.Rotation, front.Rotation = now * 14 % 360, -now * 22 % 360
				glow.ImageTransparency = 0.3 + math.sin(now * 3) * 0.12
				if badge then badge.UIScale.Scale = 1 + math.sin(now * 6) * 0.07 end
				task.wait()
			end
		end)
		local function line(y, h, size, text, color, head)
			local q = center(y, 500, h)
			q.Font, q.RichText, q.Text, q.TextColor3, q.TextSize, q.TextScaled, q.TextWrapped, q.Outline, q.ZIndex, q.Parent = head and Kit.head or nil, true, text, color, size, true, true, head and 2 or nil, 5, on
			make("TextLabel", q, { make("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 10 }) })
		end
		line(302, 34, 28, d.name, tint, true)
		line(354, 64, 16, C.bonuses(d, true), col.text)
		if bonus then line(398, 24, 17, "Lucky! You also got a " .. C.turret(bonus).name, C.turret(bonus).tier.color:Lerp(Color3.new(1, 1, 1), 0.3), true) end
		local r = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local here = C.canBuild() and r and C.inArena(r.Position)
		if not here then line(422, 22, 15, Kit.say("It waits in your inventory. Walk to the arena and press B to build it."), col.dim) end
		local function push(x, text, color, fn)
			local b = Kit.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, x, 1, -16), Size = UDim2.fromOffset(190, 50), ZIndex = 6, Parent = on }, color, text, 20)
			b.Activated:Connect(function() Kit.sound("click") fn() end)
			return b
		end
		if here then Kit.guide(push(-102, "Place it now", col.leaf, function() Menus.close() Menus.build(id) end), "place_now")
		else push(-102, "Nice!", col.leaf, function() Menus.close() end) end
		push(102, "Mix another", col.plum, function() Menus.mix() end)
	end, Vector2.new(560, 500))
end
local essences = false -- which tab of the cauldron is open
-- in the arena crops are mixed from the build panel, away from the cauldron
local function field(): boolean
	local r = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	return Kit.night() or r ~= nil and C.inArena(r.Position)
end
function Menus.mix(a: string?, b: string?)
	if a and b then body, shot = a, b end -- a recipe from the page of special turrets
	if Kit.fighting() then return Hud.toast("The cauldron is locked while a wave is on", "bad") end
	extra, essences = nil, false
	if a and b then for _, id in C.CropOrder do if not extra and Kit.count("rare_" .. id) > 0 then extra = id end end end
	roaming.mix, roaming.mixed = field() or nil, true
	show("mix", "Cauldron", "Pick two different crops: the body gives a bonus, the gun decides the attack." .. (field() and "" or " It waits in your inventory until you place it in the arena."), function()
		if extra and Kit.count("rare_" .. extra) < 1 then extra = nil end
		n += 1
		-- a finished pair needs more room, for up to six lines about what it does
		local both0 = body and shot
		local low = both0 and 66 or 0
		local top = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, both0 and 262 or 196), BackgroundColor3 = Color3.fromRGB(44, 40, 62), Round = 10, Line = col.plum, Parent = list })
		make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 168, 201)), Rotation = 28, Parent = top })
		local both = body and shot
		local pic = both and C.turret(C.crossId(body, shot, extra))
		for i, p in {
			{ body and Look.key(body), "1. Body", body and C.Crops[body].name .. " body" or "Gives a bonus", body and C.Crops[body].color },
			{ shot and "C_" .. shot:upper(), "2. Gun", shot and C.Crops[shot].name .. " gun" or "How it attacks", shot and C.Crops[shot].color },
			{ extra and "E_" .. extra:upper(), "3. Essence", extra and C.RareSeeds[extra].power or "Optional bonus", extra and C.RareSeeds[extra].color },
		} do
			local x = 12 + (i - 1) * 116
			-- a press on a slot shows what can go in it
			make("TextButton", { Position = UDim2.fromOffset(x, 4), Size = UDim2.fromOffset(108, 138), BackgroundTransparency = 1, ZIndex = 5, Parent = top }).Activated:Connect(function()
				essences = i == 3
				Kit.sound("click")
				Menus.redraw()
			end)
			make("TextLabel", { Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(104, 22), Font = Kit.head, TextSize = 18, TextColor3 = col.gold, Text = p[2], Outline = 1.5, Parent = top })
			local box = make("Frame", { Position = UDim2.fromOffset(x + 14, 32), Size = UDim2.fromOffset(76, 76), BackgroundColor3 = p[1] and p[4]:Lerp(col.slot, 0.6) or col.slot, Round = 10, Line = p[1] and col.gold or col.line, Parent = top })
			if p[1] then Kit.icon(p[1], { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Parent = box })
			else make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = i == 3 and "+" or "?", Font = Kit.head, TextSize = 46, TextColor3 = i == 3 and col.dim or col.gold, Parent = box }) end
			make("TextLabel", { Position = UDim2.fromOffset(x - 3, 110), Size = UDim2.fromOffset(112, 32), TextSize = 15, TextScaled = true, TextWrapped = true, TextColor3 = col.paper, TextYAlignment = Enum.TextYAlignment.Top, Text = p[3], Parent = top }, { make("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 10 }) })
		end
		local function text(y, h, size, value, color, header)
			return make("TextLabel", { Position = UDim2.fromOffset(368, y), Size = UDim2.new(1, -380, 0, h), Font = header and Kit.head or nil, RichText = true, TextSize = size, TextScaled = true, TextWrapped = true, TextColor3 = color or col.text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Outline = header and 1.5 or nil, Text = value, Parent = top }, { make("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = 10 }) })
		end
		local a, b, coins, able = 0, 0, 0, false
		if both then
			a, b, coins = C.mixCost(body, shot)
			able = C.calm() and Kit.count(body) >= a and Kit.count(shot) >= b and Kit.profile.coins >= coins
			text(8, 28, 23, pic.name, pic.tier.color:Lerp(Color3.new(1, 1, 1), 0.4), true)
			text(36, 100, 15, C.bonuses(pic, true))
			text(138, 18, 15, string.format("Damage %d   Range %d   %.1f attacks a second", pic.damage, pic.range, 1 / pic.rate), col.paper)
			if extra then text(158, 46, 12, C.wildLabel(), col.dim) end
		else
			text(8, 28, 22, "Mix two crops", col.gold, true)
			text(38, 104, 16, body and "Now pick the crop for its gun." or shot and "Now pick the crop for its body." or "A corn body with a carrot gun fires piercing darts 25% faster. Turn it around and you get a stream of kernels that reaches 30% farther. An Essence adds one more ability.")
		end
		-- the price, and what is still missing in red
		local cost = make("TextLabel", { Position = UDim2.fromOffset(14, 146 + low), Size = UDim2.new(1, -190, 0, 44), RichText = true, TextSize = 17, TextScaled = true, TextWrapped = true, TextColor3 = col.text, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = top }, { make("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 11 }) })
		if both then
			local function part(have, need, name) return C.tone(need .. " " .. name, have >= need and col.good or col.bad) .. " (have " .. have .. ")" end
			cost.Text = "Costs " .. part(Kit.count(body), a, C.Crops[body].name) .. ",  " .. part(Kit.count(shot), b, C.Crops[shot].name) .. ",  " .. C.tone(coins .. " coins", Kit.profile.coins >= coins and col.good or col.bad) .. (extra and "  and 1 " .. C.RareSeeds[extra].name or "")
		end
		local go, label = Kit.button({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 144 + low), Size = UDim2.fromOffset(150, 46), Active = able, Parent = top }, able and col.leaf or col.wood, "Mix", 23)
		label.TextColor3 = able and col.text or col.dim
		if able then Kit.guide(go, "mix_go") end
		local sent = false
		go.Activated:Connect(function()
			if not able or sent then return end
			sent = true
			local ok, id, bonus = Kit.call("mix", body, shot, extra)
			if ok then
				Hud.did("mix")
				Kit.sound("boom", nil, 1.5)
				Kit.sound("coin", nil, 0.7)
				made(id, bonus)
			else
				sent = false
				Hud.toast(id or "The cauldron fizzles", "bad")
			end
		end)
		-- the rare turret picked in the depot, built from its own crop
		local run = Kit.profile.run
		if run and run.turret and C.turret(run.turret) then
			local d = C.turret(run.turret)
			local need, price, from = C.unlockTurret(run.turret, run.built)
			local early = (Kit.State:GetAttribute("Day") or 1) < from
			local ok = C.calm() and not early and Kit.count(d.crop) >= need and Kit.profile.coins >= price
			tint(row(Look.key(run.turret), d.name, (early and "Unlocks once the first boss is beaten. " or "") .. "Takes " .. C.tone(need .. " " .. C.Crops[d.crop].name, Kit.count(d.crop) >= need and col.good or col.bad) .. " (have " .. Kit.count(d.crop) .. ") and " .. C.tone(price .. " coins", Kit.profile.coins >= price and col.good or col.bad) .. ". Each one after it costs more.", {
				{ text = "Make", w = 104, color = col.honey, off = not ok, fn = function()
					local id = run.turret
					local done, why = Kit.call("rare")
					if done then Hud.did("mix") Kit.sound("boom", nil, 1.5) made(id) elseif why then Hud.toast(why, "bad") end
				end },
			}), d.tier.color)
		end
		-- crops and Essences have a tab each
		local kinds = 0
		for _, id in C.CropOrder do kinds += Kit.count("rare_" .. id) end
		n += 1
		local tabs = make("Frame", { LayoutOrder = n, Size = UDim2.new(1, -16, 0, 44), BackgroundTransparency = 1, Parent = list })
		for i, q in { { "Crops", col.leaf }, { "Essences (" .. kinds .. ")", col.plum }, { "Special turrets", col.honey } } do
			local on = i < 3 and essences == (i == 2)
			local b, word = Kit.button({ Name = "Tab" .. i, Position = UDim2.new((i - 1) / 3, (i - 1) * 2, 0, 0), Size = UDim2.new(1 / 3, -4, 1, 0), Parent = tabs }, q[2], q[1], 18)
			if not on then b.Face.ImageTransparency = i == 3 and 0.2 or 0.55 word.TextTransparency = i == 3 and 0 or 0.25 end
			if i == 1 and essences then Kit.guide(b, "tab_crops") end
			b.Activated:Connect(function()
				Kit.sound("click")
				if i == 3 then return Menus.special() end
				essences = i == 2
				Menus.redraw()
			end)
		end
		if essences then
			local found = false
			for _, id in C.CropOrder do
				local r, count = C.RareSeeds[id], Kit.count("rare_" .. id)
				if count > 0 then
					found = true
					tint(row("E_" .. id:upper(), r.name .. "  x" .. count, "Adds: " .. C.tone(r.desc, r.color:Lerp(Color3.new(1, 1, 1), 0.25)), {
						{ text = extra == id and "Added \u{2713}" or "Add", w = 104, color = extra == id and col.honey or col.plum, fn = function() extra = extra ~= id and id or nil Menus.redraw() end },
					}), r.color)
				end
			end
			if not found then row("E_PUMPKIN", "No Essences yet", "An Essence gives a mixed turret one more ability. You don't need one to mix. They are rare finds in crates, chests and labs, and once in a while in a harvest.", {}) end
			return
		end
		local any = false
		-- what the tutorial's arrow suggests: a cabbage body with a carrot gun, or whatever there is enough of
		local function good(id, other) return id ~= other and Kit.count(id) >= math.ceil(C.Turrets[id].need * C.Mix.crops) end
		local function best(first, other) if good(first, other) then return first end for _, id in C.CropOrder do if good(id, other) then return id end end return nil end
		local forBody = not body and best("cabbage", shot)
		local forShot = body and not shot and best("carrot", body)
		for _, id in C.CropOrder do
			local have = Kit.count(id)
			if have > 0 or body == id or shot == id then
				any = true
				local need = math.ceil(C.Turrets[id].need * C.Mix.crops)
				tint(row("C_" .. id:upper(), C.Crops[id].name .. "  x" .. have, "Body: " .. C.toned(C.Bodies[id].text) .. "\nGun: " .. C.toned(C.Shots[id]) .. '\n<font size="21" color="#' .. (have >= need and "ffc63d" or "ff7a5c") .. '"><b>\u{2605} Takes ' .. need .. " " .. C.Crops[id].name .. "</b></font>", {
					{ text = body == id and "Body \u{2713}" or "Body", w = 104, color = body == id and col.honey or nil, off = shot == id or have < 1, guide = forBody == id and "mix_body" or nil, fn = function() body = body ~= id and id or nil Menus.redraw() end },
					{ text = shot == id and "Gun \u{2713}" or "Gun", w = 104, color = shot == id and col.honey or col.sky, off = body == id or have < 1, guide = forShot == id and "mix_gun" or nil, fn = function() shot = shot ~= id and id or nil Menus.redraw() end },
				}), C.Crops[id].color)
			end
		end
		if not any then row("C_CARROT", "No crops yet", "Harvest some crops first. You need two different kinds.", {}) end
	end)
end

-- HOW TO GET SPECIAL TURRETS: the five pairs, the lucky plants, and what can only be found
function Menus.special()
	show("special", "Special Turrets", "The strongest turrets, and how to get each one.", function()
		local jar = 0
		for _, id in C.CropOrder do jar += Kit.count("rare_" .. id) end
		local here = C.calm() and not Kit.fighting()
		row("E_PUMPKIN", "Start with an Essence  x" .. jar, "Every special mix needs one, and any kind works. They come from chests, crates, traders and events. Now and then a harvested plant hides one.", {})
		for _, k in { "chili_tomato", "cabbage_lettuce", "chili_corn", "corn_sunflower", "pumpkin_sunflower" } do
			local a, b = k:match("^(%a+)_(%a+)$")
			local x, y, coins = C.mixCost(a, b)
			local ok = here and jar > 0 and Kit.count(a) >= x and Kit.count(b) >= y and Kit.profile.coins >= coins
			local function part(id, need) return C.tone(need .. " " .. C.Crops[id].name, Kit.count(id) >= need and col.good or col.bad) end
			tint(row(C.Blooms[k][1], C.Blooms[k][2], "Mix " .. part(a, x) .. " and " .. part(b, y) .. " with " .. C.tone("any Essence", jar > 0 and col.good or col.bad) .. " and " .. C.tone(coins .. " coins", Kit.profile.coins >= coins and col.good or col.bad) .. ". Either crop can be the body. It always works.", {
				{ text = ok and "Mix it" or "Missing", w = 104, color = col.plum, off = not ok, fn = function()
					if field() or Menus.nearMixer() then Menus.mix(a, b) else Hud.toast("Go to the cauldron on the farm to mix it", "gold") end
				end },
			}), C.Crops[a].color)
		end
		-- the lucky ones: the same odds the server rolls
		for from = 1, 5, 4 do
			local names = {}
			for i = from, from + 3 do table.insert(names, C.Wild[C.WildOrder[i] ].wild) end
			local d = C.Wild[C.WildOrder[from] ]
			tint(row(Look.key(C.WildOrder[from]), d.tier.name .. " plants", C.tone(string.format("%.1f%% each", d.weight / 100), col.gold) .. ", as a bonus whenever you mix with an Essence: " .. table.concat(names, ", ") .. ". You keep them after a run.", {}), d.tier.color)
		end
		tint(row("TR_SUNFLOWER", "Mythic and Prismatic turrets", "These can't be mixed. Crates can hold either one. The Black Market sells a Mythic one, and the old research lab grows one when it wakes up. You keep them after a run.", {
			{ text = "Crate odds", w = 118, color = col.honey, fn = function() Menus.crates() end },
		}), C.Tiers[4].color)
	end)
end
-- the cauldron only works close to it by day
function Menus.nearMixer(): boolean
	local r = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	local s = workspace:FindFirstChild("Farm") and workspace.Farm.Spots:FindFirstChild("Mixer")
	return r ~= nil and s ~= nil and ((s.Position - r.Position) * Vector3.new(1, 0, 1)).Magnitude < 16
end

-- TOWN ---------------------------------------------------------------------------
local function shop(id: string)
	local d = N.List[id]
	local h = C.hearts(Kit.profile.friends[id])
	local function text(have) return have > 0 and string.format("%d hearts with %s: %d%% off", have, d.name, have * C.DiscountPerHeart * 100) or "Give " .. d.name .. " a gift each day. Every heart makes everything here cheaper." end
	show("shop_" .. id, d.name .. "'s " .. ({ seeds = "Seeds", weapons = "Forge", tonics = "Tonics", orders = "Kitchen", tree = "Blessings" })[d.shop], text(h), function()
		local p = Kit.profile
		local hearts = C.hearts(p.friends[id])
		if d.shop == "seeds" then
			for _, item in C.CropOrder do
				local c = C.Crops[item]
				local price = C.seedPrice(item, hearts)
				local locked = hearts < c.hearts
				row("S_" .. item:upper(), c.name .. " Seeds", locked and "Marla sells these at " .. c.hearts .. (c.hearts == 1 and " heart" or " hearts") .. ". Give her gifts" or string.format("%s. One plant gives %d, worth %d coins. You have %d", C.ripens(item), c.yield, c.yield * c.sell, Kit.count("seed_" .. item)), {
					{ text = "Buy 1", off = locked or p.coins < price, w = 80, cost = price, fn = function() ask("buy", id, item, 1) end },
					{ text = "Buy 5", off = locked or p.coins < price * 5, w = 80, cost = price * 5, fn = function() ask("buy", id, item, 5) end },
				})
			end
		elseif d.shop == "weapons" then
			-- Bram sells one thing: the legendary weapon unlocked for this run. Everything owned he upgrades
			local pick = p.run and p.run.weapon
			if pick and C.Weapons[pick] and not p.weapons[pick] then
				local cost, from = C.unlockWeapon(pick)
				local price, early = C.price(cost, hearts), (Kit.State:GetAttribute("Day") or 1) < from
				row("W_" .. pick:upper(), C.Weapons[pick].name, early and "Your pick for this run. Bram has it ready once the first boss is beaten" or "Your pick for this run. " .. C.Weapons[pick].desc, {
					{ text = "Buy", w = 130, cost = price, off = early or p.coins < price, color = col.honey, fn = function() ask("buy", id, pick) end },
				})
			end
			local stock = {}
			for _, item in C.WeaponOrder do if p.weapons[item] then table.insert(stock, item) end end
			for _, item in C.BladeOrder do if p.weapons[item] then table.insert(stock, item) end end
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
		elseif d.shop == "tonics" then
			for _, item in C.PerkOrder do
				local k = C.Perks[item]
				local price = C.price(k.price, hearts)
				row(({ ironroot = "icon_heart", heartwood = "icon_heart", goldroot = "icon_heart", quickpick = "icon_reload", swiftsap = "icon_run", greenthumb = "icon_plus" })[item], k.name, k.desc .. " Lasts the whole run.", { { text = p.perks[item] and "Owned" or "Drink", w = 120, cost = not p.perks[item] and price or nil, off = p.perks[item] or p.coins < price, fn = function() ask("buy", id, item) end } })
			end
		elseif d.shop == "orders" then
			local item, count, pay = Kit.State:GetAttribute("OrderItem"), Kit.State:GetAttribute("OrderCount"), Kit.State:GetAttribute("OrderCoins")
			row("icon_sell", "Sell your crops", "Pays " .. math.floor(C.MarketBonus * 100 - 99.5) .. "% more than the bin on the farm", { { text = "Sell", w = 110, fn = function() Menus.sell(true) end } })
			row("C_" .. item:upper(), "Today's order: " .. count .. " " .. C.Crops[item].name, "Pays " .. pay .. " coins and the whole town hears about it. You have " .. Kit.count(item), { { text = "Deliver", w = 110, off = Kit.count(item) < count, fn = function() ask("order") end } })
		else
			local level = Kit.State:GetAttribute("TreeLevel")
			local cost = C.Tree.upgradeCost[level]
			local price = cost and C.price(cost, hearts)
			row("HEARTTREE", "Heart Tree level " .. level, cost and string.format("Next: +%d health, +%d turrets, stronger Sunburst", C.Tree.hpPerLevel, C.Tree.capPerLevel) or "In full bloom", { { text = cost and "Grow" or "Max", w = 120, cost = price, off = not cost or p.coins < price, fn = function() ask("buy", id, "tree") end } })
		end
	end)
end

-- Sleeping skips the day, so the bed asks first.
function Menus.sleep(hours: number, coins: number, percent: number, dry: number)
	local dusk = C.clock(C.DuskHour)
	show("sleep", "Sleep?", "This skips the whole day! You wake up in the arena at " .. dusk .. " to fight.", function()
		row("icon_bed", "Sleep until " .. dusk, string.format("Skips %d hours. Bonus: +%d coins and +%d%% weapon damage tonight", hours, coins, percent), { { text = "Sleep", w = 130, color = col.berry, fn = function() Menus.close() Kit.call("sleep") end } })
		row("icon_run", "Stay up", "Use the daylight to farm, explore and visit the town", { { text = "Stay up", w = 130, fn = function() Menus.close() end } })
		if dry > 0 then row("icon_water", dry .. (dry == 1 and " crop is" or " crops are") .. " still thirsty", "Crops only grow overnight if you water them first", {}) end
	end)
end

-- At the start of a run, for anyone who has played before. Newcomers always get the lesson
function Menus.lesson()
	roaming.lesson = true
	show("lesson", "Do you want the tutorial?", "You have played before, so it is up to you.", function()
		row("icon_run", "Skip it", "Start farming right away", { { text = "Skip", w = 140, fn = function() Menus.close() end } })
		row("icon_info", "Play the tutorial", "Juniper shows you farming, exploring, turrets and the first night again. You can skip the rest at any time", { { text = "Play it", w = 140, color = col.honey, fn = function() Menus.close() Menus.guide(true) end } })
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
		choice(({ weapons = "Upgrade weapons", orders = "Sell crops", tree = "Grow the tree" })[d.shop] or "Shop", col.leaf, function() endTalk() shop(id) end)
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
	if current == "bag" and Menus.same() or current == "map" or current == "pack" then return end
	if redraw then redraw() end
end

function Menus.start()
	Kit.State.AttributeChanged:Connect(function(name) if current == "shed" and name:match("^Shed_") or name:match("^Deal_") or current == "radio" and (name == "News" or name == "Marks") then Menus.refresh() end end)
	-- THE BUTTONS: Menu, Weapon and Build on the right, Map beside the compass, Radio beside the day, and the Bag at the end of the seeds.
	-- Everything else is on the small Menu page (U)
	local side = make("Frame", { Name = "Buttons", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = Kit.gui })
	local px, U, V2, rgb = UDim2.fromOffset, UDim2.new, Vector2.new, Color3.fromRGB
	local all = {}
	local function keycap(b, key, pad)
		local cap = Kit.key({ Position = px(-7, -8), ZIndex = 5, Parent = b }, key, pad)
		make("UIScale", { Scale = 0.68, Parent = cap })
		if pad == "" then
			-- no gamepad button opens this one
			local function hide() if UIS.PreferredInput == Enum.PreferredInput.Gamepad then cap.Visible = false end end
			UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function() task.defer(hide) end)
			hide()
		end
		return cap
	end
	local function badge(b)
		local dot = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(1, -3, 0, 3), Size = px(21, 21), BackgroundColor3 = rgb(226, 56, 45), Round = 20, Line = rgb(255, 255, 255), Visible = false, ZIndex = 6, Parent = b })
		local label = make("TextLabel", { Size = U(1, 0, 1, -1), Font = Kit.head, TextSize = 13, ZIndex = 7, Parent = dot })
		return function(n: number)
			dot.Visible, label.Text = n > 0, n > 99 and "99+" or tostring(n)
			dot.Size = px(n > 99 and 34 or n > 9 and 27 or 21, 21)
		end
	end
	local function corner(text, key, pad, art, fn)
		local b = make("TextButton", { Name = text, Size = px(58, 58), BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.06, AutoButtonColor = false, Round = 14, Line = rgb(89, 96, 108), Parent = side })
		make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(50, 56, 66), rgb(21, 24, 30)), Parent = b })
		local grow = make("UIScale", { Parent = b })
		if art == "grid" then
			for i = 0, 3 do make("Frame", { Position = px(17 + i % 2 * 13, 9 + i // 2 * 13), Size = px(11, 11), BackgroundColor3 = rgb(255, 196, 84), Round = 3, Line = rgb(94, 58, 18), ZIndex = 2, Parent = b }).UIStroke.Thickness = 1.5 end
		elseif Kit.Art.ITEMS[art] then Kit.picture(art, { Position = px(10, 3), Size = px(38, 38), ZIndex = 2, Parent = b })
		else make("TextLabel", { Position = px(13, 5), Size = px(32, 32), Text = "📻", TextScaled = true, ZIndex = 2, Parent = b }) end
		make("TextLabel", { Name = "Label", AnchorPoint = V2(0.5, 0), Position = U(0.5, 0, 0, 39), Size = px(80, 16), Font = Kit.head, TextSize = 13, Text = text, Outline = 1.5, ZIndex = 3, Parent = b })
		keycap(b, key, pad)
		b.MouseEnter:Connect(function() b.UIStroke.Color = col.gold end)
		b.MouseLeave:Connect(function() b.UIStroke.Color = rgb(89, 96, 108) end)
		b.Activated:Connect(function() Kit.sound("click") fn() end)
		all[text] = { b = b, grow = grow, badge = badge(b) }
		return b
	end
	corner("Bag", "I", "Up", "icon_bag", function() Menus.bag() end)
	Kit.guide(corner("Build", "B", "Left", "icon_turret", function() Menus.toggleBuild() end), "side_build")
	corner("Map", "M", "", "icon_map", function() Menus.map() end)
	corner("Radio", "Y", "", "icon_radio", function() Menus.radio() end)
	corner("Shop", "L", "", "icon_shop", function() Menus.robux() end)
	corner("Weapon", "G", "Down", "icon_weapon", function() Kit.draw(true) end)
	corner("Menu", "U", "Right", "grid", function() Menus.small() end)

	-- THE SMALL MENU: what is not needed in the middle of the work
	local counts = {} -- how many things wait behind a tile: Menus.waiting("Quests", 2)
	local mini = make("TextButton", { Name = "SmallMenu", Size = px(330, 250), BackgroundTransparency = 1, AutoButtonColor = false, Visible = false, Active = true, ZIndex = 18, Parent = Kit.gui })
	mini:SetAttribute("Solid", true)
	local miniGrow = make("UIScale", { Parent = mini })
	Kit.picture("panel", { Size = UDim2.fromScale(1, 1), ZIndex = 18, Parent = mini }, 0.42)
	local miniHead = Kit.picture("title_bar", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0, 3), Size = px(180, 44), ZIndex = 19, Parent = mini }, 0.5)
	make("TextLabel", { Size = U(1, 0, 1, -3), Font = Kit.head, TextSize = 21, Text = "Menu", Outline = 2, ZIndex = 20, Parent = miniHead })
	local miniClose = Kit.button({ AnchorPoint = V2(0.5, 0.5), Position = U(1, -16, 0, 6), Size = px(40, 38), ZIndex = 20, Parent = mini }, col.berry, "", 20)
	Kit.picture("close", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.5, -1), Size = px(18, 18), ZIndex = 21, Parent = miniClose })
	local tiles = make("Frame", { Position = px(26, 38), Size = px(278, 190), BackgroundTransparency = 1, ZIndex = 19, Parent = mini })
	local function miniShut() mini.Visible = false end
	miniClose.Activated:Connect(function() Kit.sound("click") miniShut() end)
	local function miniDraw()
		tiles:ClearAllChildren()
		local hub = Kit.hub()
		local list = hub and {
			{ "Quests", "icon_quests", "J", function() Menus.quests() end }, { "Crates", "icon_crate_rare", "K", function() Menus.crates() end }, { "Settings", "icon_gear", nil, function() Menus.settings() end },
		} or {
			{ "Quests", "icon_quests", "J", function() Menus.quests() end }, { "Crates", "icon_crate_rare", "K", function() Menus.crates() end }, { "Turrets", "icon_turret", nil, function() Menus.special() end },
			{ "Tutorial", "icon_info", nil, function() if Menus.guide then Menus.guide() end end }, { "Settings", "icon_gear", nil, function() Menus.settings() end }, { "Depot", "icon_bus", nil, function() Menus.depot() end },
		}
		mini.Size = px(330, hub and 152 or 250)
		for i, q in list do
			local b = make("TextButton", { Name = q[1], Position = px((i - 1) % 3 * 95, (i - 1) // 3 * 97), Size = px(88, 90), BackgroundColor3 = rgb(27, 31, 38), AutoButtonColor = true, Round = 10, Line = rgb(59, 65, 75), ZIndex = 19, Parent = tiles })
			Kit.picture(q[2], { Position = px(19, 8), Size = px(50, 50), ZIndex = 20, Parent = b })
			make("TextLabel", { Position = px(0, 62), Size = px(88, 20), Font = Kit.head, TextSize = 15, Text = q[1], Outline = 1.5, ZIndex = 20, Parent = b })
			if q[3] then keycap(b, q[3], "").Position = px(4, 4) end
			badge(b)(counts[q[1]] or 0)
			b.Activated:Connect(function() Kit.sound("click") miniShut() q[4]() end)
		end
	end
	function Menus.small()
		if mini.Visible then return miniShut() end
		if Menus.talking() or Hud.busy or Kit.armed() then return end
		Menus.close()
		miniDraw()
		mini.Visible = true
	end
	function Menus.waiting(name: string, n: number)
		if counts[name] == n then return end
		counts[name] = n
		local sum = 0
		for _, v in counts do sum += v end
		all.Menu.badge(sum)
		if mini.Visible then miniDraw() end
	end
	Kit.Inputs.Common:WaitForChild("Menu").Pressed:Connect(function() if not UIS:GetFocusedTextBox() then Menus.small() end end)
	local bagKey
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
	Kit.Inputs.Common.Bag.Pressed:Connect(function() bagKey() end)
	-- where each button stands, and which ones there are now. Places on a touch screen are in the pixels of a phone 390 high (Kit.zoom)
	local function lay()
		local t, z, tall = UIS.PreferredInput == Enum.PreferredInput.Touch, Kit.zoom(), Kit.tall() > 1
		local hub, night, free = Kit.hub(), Kit.night(), not Kit.armed() and not Hud.busy
		local making = Kit.gui:GetAttribute("Building") == true or Kit.gui:GetAttribute("Placing") == true
		local page = current ~= nil or Menus.talking()
		local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
		local out = free and not (t and page) -- a page needs the whole of a phone
		if mini.Visible and (not free or page or making) then miniShut() end
		local open = t and mini.Visible
		local function set(name, on, size, anchor, at)
			local q = all[name]
			q.b.Visible = on
			if on then q.b.AnchorPoint, q.b.Position, q.grow.Scale = anchor, at, size / 58 * (t and z or 1) end
		end
		local low = V2(1, 1)
		local near = root ~= nil and C.inArena(root.Position)
		if t then
			-- above Roblox's jump button, which has two sizes
			local ui = Kit.gui:FindFirstChildOfClass("UIScale").Scale
			local view = workspace.CurrentCamera.ViewportSize
			local big = math.min(view.X, view.Y) > 500
			local x, y = (big and -110 or -60) / ui, -(big and 218 or 98) / ui
			local wide = big and 58 or 48
			set("Weapon", out and not hub and not making and not open, wide, V2(0.5, 1), U(1, x, 1, y))
			set("Build", out and not hub and near and C.canBuild() and not making and not open, wide, V2(0.5, 1), U(1, x, 1, y - (wide + 8) * z))
			if night then set("Menu", out and not making, wide, V2(0.5, 1), U(1, x - (wide + 10) * z, 1, y))
			else set("Menu", out and not making, wide, V2(1, 0), U(1, -8 * z, 0, 8 * z)) end
			set("Bag", out and not making and not open, hub and wide or tall and 52 or 40, hub and V2(1, 0) or V2(0, 1), hub and U(1, -8 * z, 0, (wide + 16) * z) or U(0.5, -12 * z + 214 * (tall and 1.05 or 0.8) * z + 7 * z, 1, -7 * z))
			set("Shop", out and hub and not open, wide, V2(1, 0), U(1, -8 * z, 0, (wide * 2 + 24) * z))
			set("Map", out and not hub and not night, 42, V2(0, 0), U(0.5, (Hud.mid or 190) + 8 * z, 0, 13 * z))
			set("Radio", out and not hub and not night, 40, V2(0, 0.5), px(8 * z + 162 * z, Hud.health.Position.Y.Offset + 13 * z))
		else
			set("Menu", out and not making, 58, low, U(1, -16, 1, -16))
			set("Weapon", out and not hub and not making, 58, low, U(1, -16, 1, -90))
			set("Build", out and not hub and near and C.canBuild() and not making, 58, low, U(1, -16, 1, -164))
			set("Shop", out and hub, 58, low, U(1, -16, 1, -90))
			if hub then set("Bag", out, 58, low, U(1, -16, 1, -164)) else set("Bag", out and not making and not page, 50, V2(0, 1), U(0.5, 224, 1, -14)) end
			set("Map", out and not hub and not night, 46, V2(0, 0), U(0.5, (Hud.mid or 190) + 12, 0, 26))
			set("Radio", out and not hub and not night, 46, V2(0, 0), px(24 + Hud.day.Size.X.Offset, Hud.day.Position.Y.Offset - 1))
		end
		if mini.Visible then
			miniGrow.Scale = t and 1.1 * z or 1
			mini.AnchorPoint, mini.Position = t and V2(0.5, 0.5) or low, t and U(0.5, 0, 0.5, 10) or U(1, -88, 1, -16)
		end
	end
	task.spawn(function() while true do lay() task.wait(0.1) end end)
	local wasNight = Kit.night()
	local function phase()
		if Kit.armed() or Kit.night() ~= wasNight then Menus.close() endTalk() miniShut() end
		wasNight = Kit.night()
		lay()
	end
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(phase)
	Kit.armedChanged.Event:Connect(phase)
	Kit.gui:GetAttributeChangedSignal("Building"):Connect(lay)
	Kit.gui:GetAttributeChangedSignal("Placing"):Connect(lay)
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
