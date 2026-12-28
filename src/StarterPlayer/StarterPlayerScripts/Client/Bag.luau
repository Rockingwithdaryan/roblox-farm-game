-- The inventory: loadout, weapons, skins, turrets, seeds, goods and decorations, with filters, sorting and search.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local C = require(RS.Shared.Config)
local N = require(RS.Shared.Npcs)
local L = require(RS.Shared.Loot)
local Look = require(RS.Shared.TurretLook)
local Flair = require(RS.Shared.Flair)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Day = require(script.Parent.Day)
local Menus = require(script.Parent.Menus)
local make, col, rgb = Kit.make, Kit.color, Color3.fromRGB
local V2, U, px = Vector2.new, UDim2.new, UDim2.fromOffset
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local WHITE = Color3.new(1, 1, 1)

local TABS = { { "weapons", "Weapons", "icon_weapon" }, { "skins", "Skins", "icon_petal" }, { "turrets", "Turrets", "icon_turret" }, { "seeds", "Seeds", "icon_seeds" }, { "goods", "Goods", "icon_basket" }, { "decor", "Decor", "icon_bed" } }
local SORTS = { weapons = { "Rarity", "Power", "Name" }, skins = { "Rarity", "Name" }, any = { "Best", "Amount", "Name" } }
local EMPTY = {
	weapons = "No weapon matches", skins = "No skin matches", turrets = "No mixed turrets yet. Mix two rare seeds at the cauldron on the farm",
	seeds = "No seeds. Marla sells them in Mossbrook", goods = "Nothing here yet. Harvest crops, gather wild plants and strip wrecks", decor = "No decorations. Wren sells them in Mossbrook",
}
local tab, query = "weapons", ""
local filter, order, chosen, scroll = {}, {}, {}, {}
local flash, spinner, rays = nil, nil, nil
local typing = false

local function art(parent, piece, x, y, w, h, scale, tint, z)
	return Kit.picture(piece, { Position = px(x, y), Size = px(w, h), ImageColor3 = tint or WHITE, ZIndex = z or 1, Parent = parent }, scale)
end
local function words(parent, text, x, y, w, h, size, color, align, plain)
	return make("TextLabel", { Position = px(x, y), Size = px(w, h), Font = not plain and Kit.head or nil, Text = text, TextSize = size, TextColor3 = color or col.text, TextXAlignment = align or LEFT, TextWrapped = true, Outline = not plain and 1.5 or nil, ZIndex = 4, Parent = parent })
end
local function push(parent, x, y, w, h, color, text, size, fn, off)
	local b, label = Kit.button({ Position = px(x, y), Size = px(w, h), Active = not off, ZIndex = 5, Parent = parent }, off and col.dim or color, text, size)
	label.TextColor3 = off and col.dim or col.text
	local busy = false
	if not off then b.Activated:Connect(function() if busy then return end busy = true fn() busy = false end) end
	return b
end
local function soft(c: Color3, n: number?) return c:Lerp(WHITE, n or 0.3) end

-- WHAT IS IN EACH TAB -------------------------------------------------------------------
-- group: which filter finds it. best: how the first sorting ranks it. act: the buttons, { text, color, off, fn }
local groups = {
	weapons = C.WeaponClasses,
	seeds = { { "seed", "Seeds" }, { "rare", "Rare seeds" } }, goods = { { "crop", "Crops" }, { "wild", "Wild plants" }, { "scrap", "Materials" } },
	decor = { { "indoor", "Furniture" }, { "wall", "Wall" }, { "outdoor", "Outdoor" } },
	skins = { { "own", "Owned" } }, turrets = {},
}
for i, r in L.Rarity do table.insert(groups.skins, { i, r.name }) end
for _, t in C.Tiers do table.insert(groups.turrets, { t.name, t.name }) end
table.insert(groups.turrets, { "Prismatic", "Prismatic" })
table.insert(groups.turrets, { "Legendary", "Legendary" })

local function power(id) local d = C.Weapons[id] return d.damage * (d.pellets or 1) * C.WeaponUpgradeScale[Kit.profile.weapons[id] or 0] / d.rate end
local function place(what, id) return { "Place it", col.leaf, false, function() Menus.close() Day.place(what, id) end } end
local function equip(slot, id)
	local ok, why = Kit.call("loadout", slot, id)
	if ok then flash = slot Kit.sound("coin", nil, 0.8) Kit.sound("click", nil, 0.6) elseif why then Hud.toast(why, "bad") end
end
local collect = {}
function collect.weapons(p, out)
	for id, level in p.weapons do
		local d = C.Weapons[id]
		if d then
			local r, slot = L.Rarity[d.rarity], C.slotOf(p, id)
			local acts = {}
			for _, s in C.Slots do
				if C.fits(s[1], id) then
					local on = table.find(C.arsenal(p), id) and (slot or (d.melee and "melee" or "one")) == s[1]
					table.insert(acts, { on and "Equipped" or d.melee and "Equip" or s[2] , col.leaf, on, function() equip(s[1], id) end })
				end
			end
			local class = d.class
			for _, q in C.WeaponClasses do if q[1] == class then class = q[2]:gsub("s$", "") end end
			table.insert(out, {
				id = id, icon = "W_" .. id:upper(), name = d.name .. (level > 0 and " +" .. level or ""), color = r.color, rank = d.rarity, group = d.class, best = d.rarity * 1e5 + power(id), power = power(id), gun = true,
				tag = slot and ({ melee = "Melee", one = "1", two = "2" })[slot], sub = r.name .. " " .. (d.kind or class):lower(), text = d.desc, acts = acts,
				stats = {
					{ "Damage", math.floor(d.damage * (d.pellets or 1) * C.WeaponUpgradeScale[level] + 0.5), math.sqrt(d.damage * (d.pellets or 1) * C.WeaponUpgradeScale[level] / 700), rgb(242, 96, 80) },
					{ "Speed", string.format("%.1f/s", 1 / d.rate), math.sqrt(1 / d.rate / 18), rgb(255, 181, 46) },
					{ d.melee and "Reach" or "Magazine", d.melee and d.range or d.mag, d.melee and d.range / 16 or math.sqrt(d.mag / 100), rgb(96, 208, 104) },
					{ "Range", d.range .. " studs", math.sqrt(d.range / 460), rgb(64, 156, 255) },
				},
			})
		end
	end
end
function collect.skins(p, out)
	for i, k in L.Looks do
		if k.kind == "wrap" then
			local r, have, on, cost = L.Rarity[k.rarity], p.looks[k.id], p.wear.wrap == k.id, L.cost(k)
			local act
			if have then act = { on and "Take off" or "Wear it", on and col.wood or col.leaf, false, function() if Kit.call("wear", k.id) then Kit.sound("coin") end end }
			elseif k.shop then act = { "From the depot shop", col.berry, true }
			else act = { "Unlock: " .. cost .. " petals", col.honey, p.petals < cost, function() Menus.ask("unlock", k.id) end } end
			table.insert(out, { id = k.id, icon = k.id, skin = k.id, name = k.name, color = r.color, rank = k.rarity, group = k.rarity, own = have, best = k.rarity * 100 + (k.variant and 50 or 0) - i / 100, dark = not have,
				tag = on and "Worn" or nil, lock = not have, sub = r.name .. " weapon skin", text = (k.pulse and "Its pattern glows and pulses, and specks drift off the gun. " or k.variant and "Specks drift off the gun. " or "") .. (have and "It covers every gun. Crate weapons keep their own look." or "Found in crates, or bought with petals. You have " .. p.petals .. " petals."), acts = { act } })
		end
	end
end
function collect.turrets(p, out)
	for id, n in p.items do
		local d = id:match("^mix_") and C.turret(id)
		if d then
			table.insert(out, { id = id, icon = Look.key(id), name = d.name, n = n, color = d.tier.color, rank = math.min(6, d.tierIndex), group = d.tier.name, best = d.tierIndex * 1e4 + d.damage, sub = d.powerText, text = "Place it in the arena around the Heart Tree.",
				stats = { { "Damage", math.floor(d.damage), math.sqrt(d.damage / 500), rgb(242, 96, 80) }, { "Health", math.floor(d.hp), math.sqrt(d.hp / 2500), rgb(96, 208, 104) }, { "Range", math.floor(d.range), d.range / 80, rgb(64, 156, 255) } }, acts = { place("turret", id) } })
		end
	end
end
function collect.seeds(p, out)
	for i, id in C.CropOrder do
		local c, r = C.Crops[id], C.RareSeeds[id]
		if Kit.count("seed_" .. id) > 0 then
			table.insert(out, { id = "seed_" .. id, icon = "C_" .. id:upper(), name = c.name .. " Seeds", n = Kit.count("seed_" .. id), color = rgb(150, 190, 120), rank = 1, group = "seed", best = i, sub = "Seeds",
				text = c.hours .. " hours to grow. Each " .. c.name:lower() .. " sells for " .. c.sell .. " coins.", acts = { { "Plant these", col.leaf, false, function() Menus.close() Hud.pick(id) end } } })
		end
		if Kit.count("rare_" .. id) > 0 then
			table.insert(out, { id = "rare_" .. id, icon = "C_" .. id:upper(), name = r.name, n = Kit.count("rare_" .. id), color = r.color, rank = 4, group = "rare", best = 100 + i, sub = "Rare seed: " .. r.power, text = r.desc .. " Mix two rare seeds at the cauldron on the farm.", acts = {} })
		end
	end
end
function collect.goods(p, out)
	for _, id in Menus.goods() do
		local fans = {}
		for _, who in N.Order do if N.taste(who, id) == "love" and C.hearts(p.friends[who]) >= 1 then table.insert(fans, N.List[who].name:match("^%S+ ?%S*")) end end
		local crop = C.Crops[id]
		table.insert(out, { id = id, icon = Kit.itemKey(id), name = C.itemName(id), n = Kit.count(id), color = crop and rgb(255, 181, 46) or C.Forage[id].color, rank = crop and 1 or 2, group = crop and "crop" or "wild", best = C.sellPrice(id), sub = crop and "Crop" or "Wild plant",
			text = "Sells for " .. C.sellPrice(id) .. " coins, or " .. C.sellPrice(id, true) .. " at the town market." .. (#fans > 0 and " Loved by " .. table.concat(fans, ", ") .. "." or ""), acts = {} })
	end
	if Kit.count("scrap") > 0 then table.insert(out, { id = "scrap", icon = "F_SCRAP", name = "Scrap", n = Kit.count("scrap"), color = rgb(160, 172, 184), rank = 1, group = "scrap", best = 1e4, sub = "Material", text = "Spend it on projects at the workshop in the shed.", acts = {} }) end
end
function collect.decor(p, out)
	for _, id in C.DecorOrder do
		local d, n = C.Decor[id], Kit.count("decor_" .. id)
		if n > 0 then
			table.insert(out, { id = "decor_" .. id, icon = "D_" .. id:upper(), name = d.name, n = n, color = rgb(214, 170, 120), rank = 1, group = d.wall and "wall" or d.indoor and "indoor" or "outdoor", best = d.price, sub = d.wall and "Wall piece" or d.indoor and "Furniture" or "Decoration",
				text = d.wall and "Hangs on a wall in your house." or d.indoor and "Furniture for your house." or "For your farm or your house.", acts = { place("decor", id) } })
		end
	end
end
local function listed(all)
	local out, f, s, q = {}, filter[tab], order[tab] or (SORTS[tab] or SORTS.any)[1], query:lower()
	for _, e in all do
		if (not f or e.group == f or f == "own" and e.own) and (q == "" or (e.name .. " " .. e.sub):lower():find(q, 1, true)) then table.insert(out, e) end
	end
	table.sort(out, function(a, b)
		local x, y = a.best, b.best
		if s == "Name" then x, y = b.name, a.name elseif s == "Amount" then x, y = a.n or 0, b.n or 0 elseif s == "Power" then x, y = a.power, b.power end
		if x == y then return a.id < b.id end
		return x > y
	end)
	return out
end

-- a picture that wears the player's skin
local function picture(key, props, skin)
	local v = Kit.icon(key, props)
	local m = v:FindFirstChildOfClass("Model")
	if m and skin then Flair.paint(m, skin) end
	-- guns are long and low, so they can fill more of the frame than Kit.icon leaves room for
	if m and v.CurrentCamera and key:sub(1, 2) == "W_" and key ~= "W_PITCHFORK" then
		local _, s = m:GetBoundingBox()
		local up = math.tan(math.rad(15))
		local far = math.max(s.Y / 2 / up, s.Z / 2 / (up * props.Size.X.Offset / props.Size.Y.Offset)) * 1.08 + s.X / 2
		v.CurrentCamera.CFrame = CFrame.lookAt(v.CurrentCamera.CFrame.Position.Unit * far, Vector3.zero)
	end
	return v, m
end
-- skins are shown on the first gun of the loadout that can wear one
local function dummy(p): string
	for _, id in C.arsenal(p) do if not C.Weapons[id].melee and not C.Weapons[id].relic then return "W_" .. id:upper() end end
	return "W_HUSKER"
end

local function draw(page)
	local p = Kit.profile
	spinner, rays = nil, nil
	for i, t in TABS do
		local on = t[1] == tab
		local b = make("TextButton", { Position = px(34 + (i - 1) * 148, on and 42 or 45), Size = px(142, on and 50 or 46), BackgroundTransparency = 1, ZIndex = 3, Parent = page })
		Kit.picture(on and "tab_on" or "tab_off", { Size = UDim2.fromScale(1, 1), Parent = b }, 0.6)
		art(b, t[3], 12, 9, 28, 28, nil, nil, 4)
		words(b, t[2], 44, 0, 94, 46, 19, on and col.gold or col.text)
		b.Activated:Connect(function()
			if tab == t[1] then return end
			tab, query, typing = t[1], "", false
			Kit.sound("click")
			Menus.redraw()
		end)
	end
	local hunt = make("TextBox", { Position = px(930, 47), Size = px(156, 38), BackgroundColor3 = col.slot, Round = 10, Line = col.line, FontFace = Kit.body, TextSize = 18, TextColor3 = col.text, PlaceholderText = "Search", PlaceholderColor3 = col.dim, Text = query, ClearTextOnFocus = false, ZIndex = 4, Parent = page })

	local top = 100
	if tab == "weapons" then
		-- the loadout: one melee weapon, two guns, and a place for a class
		for i, s in { C.Slots[1], C.Slots[2], C.Slots[3], { "class", "Class" } } do
			local id = C.arsenal(p)[i]
			local d = id and C.Weapons[id]
			local color = d and L.Rarity[d.rarity].color or col.line
			local b = make("TextButton", { Position = px(34 + (i - 1) * 265, 100), Size = px(257, 116), BackgroundTransparency = 1, ZIndex = 2, Parent = page })
			Kit.picture("prize_card", { Size = UDim2.fromScale(1, 1), ImageColor3 = soft(color, 0.35), ImageTransparency = i == 4 and 0.35 or 0, Parent = b }, 0.5)
			words(b, s[2]:upper(), 14, 7, 160, 20, 15, soft(color, 0.45))
			if i == 4 then
				art(b, "icon_lock", 96, 24, 60, 60, nil, nil, 3)
				words(b, "Coming later", 8, 84, 241, 26, 19, col.dim, CENTER)
			elseif d then
				art(b, "fx_glow", 48, 4, 160, 100, nil, color, 1).ImageTransparency = 0.45
				picture("W_" .. id:upper(), { Position = px(38, 14), Size = px(181, 78), ZIndex = 3, Parent = b }, p.wear.wrap)
				words(b, d.name, 8, 86, 241, 25, 20, nil, CENTER)
				art(b, "count_badge", 220, 6, 28, 28, 0.6, nil, 4)
				words(b, tostring(i), 220, 5, 28, 27, 16, nil, CENTER).ZIndex = 5
			else
				words(b, "+", 0, 20, 257, 50, 44, col.gold, CENTER)
				words(b, "Choose a gun below", 8, 84, 241, 26, 18, col.dim, CENTER)
			end
			if flash == s[1] then
				local glow = art(b, "focus_ring", -8, -8, 273, 132, 0.5, nil, 6)
				local pop = make("UIScale", { Scale = 1.1, Parent = b })
				Kit.tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
				Kit.tween(glow, 0.9, { ImageTransparency = 1 })
			end
			b.Activated:Connect(function()
				Kit.sound("click")
				if i == 4 then return Hud.toast("Classes are coming in a later update", "gold") end
				if id then chosen.weapons = id end
				filter.weapons = (i == 1) and "melee" or nil
				Menus.redraw()
			end)
		end
		flash = nil
		top = 226
	end

	local all = {}
	collect[tab](p, all)
	-- filters: only the ones that would find something
	local chips = make("Frame", { Position = px(34, top), Size = px(712, 36), BackgroundTransparency = 1, ZIndex = 3, Parent = page }, { Kit.list(Enum.FillDirection.Horizontal, 5) })
	local present = {}
	for _, e in all do present[e.group] = true if e.own then present.own = true end end
	if filter[tab] and not present[filter[tab]] then filter[tab] = nil end
	local shown = { { nil, "All" } }
	for _, g in groups[tab] do if present[g[1]] then table.insert(shown, g) end end
	for i, g in shown do
		local on = filter[tab] == g[1]
		local b = make("TextButton", { LayoutOrder = i, Size = px(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = on and col.gold or col.slot, Round = 17, Text = g[2], Font = Kit.head, TextSize = 16, TextColor3 = on and col.bark or col.text, Parent = chips }, { make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
		b.Activated:Connect(function() filter[tab], scroll[tab] = g[1], nil Kit.sound("click") Menus.redraw() end)
	end
	local ways = SORTS[tab] or SORTS.any
	local way = order[tab] or ways[1]
	push(page, 758, top - 1, 328, 38, col.sky, "Sort by: " .. way, 18, function()
		order[tab], scroll[tab] = ways[table.find(ways, way) % #ways + 1], nil
		Kit.sound("click")
		Menus.redraw()
	end)

	local grid = make("ScrollingFrame", { Position = px(30, top + 44), Size = px(720, 556 - top), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 2, Parent = page }, {
		make("UIGridLayout", { CellSize = px(168, 142), CellPadding = px(8, 10), SortOrder = Enum.SortOrder.LayoutOrder }), make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 8) }) })
	local side = make("Frame", { Position = px(758, top + 44), Size = px(328, 556 - top), BackgroundTransparency = 1, ZIndex = 2, Parent = page })
	local gun = tab == "skins" and dummy(p)

	-- the big picture of the chosen thing, what it does and what to do with it
	local function detail(e)
		side:ClearAllChildren()
		spinner, rays = nil, nil
		Kit.picture("choice_card", { Size = UDim2.fromScale(1, 1), Parent = side }, 0.5)
		if not e then return end
		local high = side.Size.Y.Offset
		local tall = high > 400
		local h = tall and 200 or 92
		local hold = make("Frame", { Position = px(14, 12), Size = px(300, h), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2, Parent = side })
		art(hold, "fx_glow", 10, h / 2 - 130, 280, 260, nil, e.color).ImageTransparency = 0.2
		if e.rank >= 3 then
			rays = Kit.picture("fx_rays", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(330, 330), ImageColor3 = soft(e.color, 0.2), ImageTransparency = 0.45, Parent = hold })
		end
		local v, m = picture(gun or e.icon, { Position = px(20, 2), Size = px(260, h - 4), ZIndex = 3, Parent = hold }, e.skin or e.gun and p.wear.wrap)
		spinner = m
		v.Size = px(240, h - 14)
		Kit.tween(v, 0.25, { Size = px(260, h - 4) }, Enum.EasingStyle.Back)
		local y = tall and h + 12 or h + 6
		words(side, e.name, 12, y, 304, 30, 25, soft(e.color, 0.35), CENTER)
		words(side, e.sub .. (e.n and "  x" .. e.n or ""), 12, y + 28, 304, 20, 16, col.dim, CENTER, true)
		y += tall and 54 or 48
		for _, s in e.stats or {} do
			words(side, s[1], 20, y, 84, 18, 15, col.text)
			local fill = Kit.bar({ Position = px(106, y + 3), Size = px(124, 13), ZIndex = 3, Parent = side }, s[4])
			fill.Size = U(0, 0, 1, -2)
			Kit.tween(fill, 0.4, { Size = U(math.clamp(s[3], 0.06, 1), -2, 1, -2) })
			words(side, tostring(s[2]), 236, y, 76, 18, 15, col.text, RIGHT)
			y += tall and 22 or 18
		end
		local foot = high - 56
		make("TextLabel", { Position = px(18, y + 2), Size = px(292, math.max(20, (#e.acts > 0 and foot or high - 12) - y - 4)), Text = e.text, TextSize = tall and 18 or 15, TextScaled = false, TextColor3 = col.text, TextWrapped = true, TextXAlignment = CENTER, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4, Parent = side })
		local w = (300 - (#e.acts - 1) * 8) / math.max(1, #e.acts)
		for i, a in e.acts do push(side, 14 + (i - 1) * (w + 8), foot, w, tall and 48 or 44, a[2], a[1], 18, a[4], a[3]) end
	end

	local rings = {}
	local function fill()
		for _, c in grid:GetChildren() do if c:IsA("GuiObject") then c:Destroy() end end
		rings = {}
		local items = listed(all)
		local at = nil
		for _, e in items do if e.id == chosen[tab] then at = e end end
		at = at or items[1]
		chosen[tab] = at and at.id
		for i, e in items do
			local b = make("TextButton", { LayoutOrder = i, BackgroundTransparency = 1, Parent = grid })
			local face = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = b })
			local pop = make("UIScale", { Parent = face })
			Kit.picture("prize_card", { Size = UDim2.fromScale(1, 1), ImageColor3 = soft(e.color, e.dark and 0 or 0.35), Parent = face }, 0.5)
			art(face, "fx_glow", 24, 4, 120, 104, nil, e.color, 1).ImageTransparency = e.dark and 0.8 or 0.35
			local v = picture(gun or e.icon, { Position = px(10, 14), Size = px(148, 90), ZIndex = 2, Parent = face }, e.skin)
			if e.dark then v.ImageTransparency = 0.45 end
			make("TextLabel", { Position = px(6, 106), Size = px(156, 28), Font = Kit.head, Text = e.name, TextScaled = true, TextColor3 = soft(e.color, 0.45), Outline = 1.5, ZIndex = 4, Parent = face }, { make("UITextSizeConstraint", { MaxTextSize = 19, MinTextSize = 12 }) })
			if e.tag then
				local t = Kit.picture("pill", { Position = px(6, 5), Size = px(#e.tag > 1 and 66 or 34, 26), ImageColor3 = col.gold, ZIndex = 4, Parent = face }, 0.5)
				make("TextLabel", { Size = U(1, 0, 1, -2), Font = Kit.head, Text = e.tag, TextSize = 16, Outline = 1.5, ZIndex = 5, Parent = t })
			end
			if e.lock then art(face, "icon_lock", 134, 6, 28, 28, nil, nil, 4) end
			if e.n and e.n > 1 then words(face, "x" .. e.n, 90, 5, 70, 24, 19, col.gold, RIGHT) end
			local ring = art(face, "focus_ring", -6, -6, 180, 154, 0.5, nil, 5)
			ring.Visible = e == at
			rings[e.id] = ring
			b.MouseEnter:Connect(function() Kit.tween(pop, 0.12, { Scale = 1.05 }) end)
			b.MouseLeave:Connect(function() Kit.tween(pop, 0.12, { Scale = 1 }) end)
			b.Activated:Connect(function()
				if rings[chosen[tab]] then rings[chosen[tab]].Visible = false end
				chosen[tab], ring.Visible = e.id, true
				Kit.sound("click")
				detail(e)
			end)
		end
		if #items == 0 then
			words(page, query ~= "" and "Nothing called \"" .. query .. "\"" or EMPTY[tab], 90, top + 120, 600, 60, 22, col.dim, CENTER).Name = "Nothing"
		end
		detail(at)
	end
	fill()
	grid.CanvasPosition = V2(0, scroll[tab] or 0)
	local mine = tab
	grid:GetPropertyChangedSignal("CanvasPosition"):Connect(function() if grid.Parent and tab == mine then scroll[mine] = grid.CanvasPosition.Y end end)
	hunt:GetPropertyChangedSignal("Text"):Connect(function()
		if hunt.Text == query then return end
		query = hunt.Text:sub(1, 24)
		local none = page:FindFirstChild("Nothing")
		if none then none:Destroy() end
		fill()
	end)
	hunt.Focused:Connect(function() typing = true end)
	hunt.FocusLost:Connect(function() typing = false end)
end

-- Coins and ammo change all the time. Only a change to what is owned or worn is worth drawing the page again
local last = ""
local function mark(): string
	local p, t = Kit.profile, {}
	for _, set in { p.items, p.weapons, p.kit, p.looks, p.wear } do for k, v in set do table.insert(t, k .. "=" .. tostring(v)) end end
	table.sort(t)
	return table.concat(t, ",") .. p.petals
end
function Menus.same(): boolean
	local now = mark()
	if now == last or typing then return true end
	last = now
	return false
end
function Menus.bag(page: string?)
	if Menus.open() == "bag" and type(page) ~= "string" then return Menus.close() end
	if Menus.talking() or Kit.night() or Kit.hub() then return end
	if type(page) == "string" then tab = page end
	query, typing, last = "", false, mark()
	Menus.show("bag", "Inventory", "", draw, V2(1120, 620))
end
RunService.RenderStepped:Connect(function(dt)
	if Menus.open() ~= "bag" then return end
	if spinner and spinner.Parent then spinner:PivotTo(CFrame.Angles(0, math.sin(os.clock() * 0.9) * 0.7, 0)) end
	if rays and rays.Parent then rays.Rotation += dt * 14 end
end)
-- the skins' patterns are fetched ahead, or the guns would show up white at first
task.delay(6, function()
	local set = {}
	for _, k in L.Looks do table.insert(set, k.variant and game:GetService("MaterialService"):FindFirstChild(k.variant)) end
	game:GetService("ContentProvider"):PreloadAsync(set)
end)
return Menus.bag
