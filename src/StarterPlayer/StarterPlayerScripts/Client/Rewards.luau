-- Crates and their opening, looks, quests, the Robux shop, notes, the morning report and the quest beacon.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Market = game:GetService("MarketplaceService")
local Tags = game:GetService("CollectionService")
local C = require(RS.Shared.Config)
local L = require(RS.Shared.Loot)
local Q = require(RS.Shared.Quests)
local F = require(RS.Shared.Flair)
local N = require(RS.Shared.Npcs)
local P = require(RS.Shared.Places)
local Kit = require(script.Parent.Kit)
local Hud = require(script.Parent.Hud)
local Fx = require(script.Parent.Fx)
local Menus = require(script.Parent.Menus)
local make, col, rgb = Kit.make, Kit.color, Color3.fromRGB
local R = {}
function R.refresh() end -- filled in by R.start
local V2, U, px = Vector2.new, UDim2.new, UDim2.fromOffset
local LEFT, RIGHT, CENTER = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
-- pieces for the pages drawn on a menu's canvas
local function art(parent, piece, x, y, w, h, scale, tint, z)
	return Kit.picture(piece, { Position = px(x, y), Size = px(w, h), ImageColor3 = tint or Color3.new(1, 1, 1), ZIndex = z or 1, Parent = parent }, scale)
end
local function words(parent, text, x, y, w, h, size, color, align, plain)
	return make("TextLabel", { Position = px(x, y), Size = px(w, h), Font = not plain and Kit.head or nil, Text = text, TextSize = size, TextColor3 = color or col.text, TextXAlignment = align or LEFT, TextWrapped = true, ZIndex = 3, Parent = parent })
end
local function push(parent, x, y, w, h, color, text, size, fn, off)
	local b, label = Kit.button({ Position = px(x, y), Size = px(w, h), Active = not off, ZIndex = 4, Parent = parent }, off and col.dim or color, text, size)
	label.TextColor3 = off and col.dim or col.text
	local busy = false
	if not off then b.Activated:Connect(function() if busy then return end busy = true fn() busy = false end) end
	return b
end
local function hue(at: number): Color3 return Color3.fromHSV((os.clock() * 0.25 + at) % 1, 0.75, 1) end

local function face(id: string, props)
	if id == "coins" then
		local size = props.Size
		local c = Kit.coin(props, 10)
		c.Size = size
		return c
	end
	return Kit.icon(Kit.itemKey(id), props)
end
local function named(id: string, n: number): string
	return id == "coins" and n .. " Coins" or (n > 1 and n .. " " or "") .. C.itemName(id)
end

-- OPENING A CRATE --------------------------------------------------------------------
-- The server has already rolled. The light climbs one rarity at a time and stops at the real one.
local WORDS = { "POP!", "BAM!", "WHAM!", "KAPOW!", "LEGENDARY!", "PRISMATIC!" }
local opening = false
function R.opening(): boolean return opening end
local function shine(model, color)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Gem" or d.Name == "Shine" or d.Name:find("glow")) then d.Color = color end
	end
end
function R.open(id: string)
	if opening then return end
	opening = true
	local ok, prize = Kit.call("open", id)
	if not ok then
		opening = false
		return Hud.toast(prize or "That crate would not open", "bad")
	end
	Menus.close()
	Hud.busy = true
	Hud.cover(true)
	local top = L.Rarity[prize.rarity]
	local skip, alive, finished = false, true, false
	local stage = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(8, 6, 14), BackgroundTransparency = 1, AutoButtonColor = false, Active = true, ZIndex = 60, Parent = Kit.gui })
	stage:SetAttribute("Solid", true)
	Kit.tween(stage, 0.3, { BackgroundTransparency = 0.18 })
	stage.Activated:Connect(function() skip = true end)
	local function wait(t) local e = os.clock() + t while alive and not skip and os.clock() < e do task.wait() end end
	local mid = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, Parent = stage })

	-- soft rings of light, then rays, both behind the crate
	local halos, rays = {}, {}
	for i = 1, 5 do
		local s = 180 + i * 90
		halos[i] = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s, s), BackgroundColor3 = L.Rarity[1].color, BackgroundTransparency = 0.9, Round = s / 2, ZIndex = 1, Parent = mid })
	end
	local fan = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1500, 1500), BackgroundTransparency = 1, ZIndex = 2, Parent = mid })
	for i = 1, 14 do
		local holder = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(i % 2 == 0 and 34 or 70, 1500), Rotation = i / 14 * 180, BackgroundColor3 = top.color, BackgroundTransparency = 1, Parent = fan })
		make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.25), NumberSequenceKeypoint.new(1, 1) }), Parent = holder })
		rays[i] = holder
	end

	local view = make("ViewportFrame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 520), BackgroundTransparency = 1, ZIndex = 5, Parent = mid })
	view.Ambient, view.LightColor, view.LightDirection = rgb(170, 165, 180), rgb(255, 246, 230), Vector3.new(-0.6, -1, 0.9)
	local cam = Instance.new("Camera")
	cam.FieldOfView, cam.CFrame = 32, CFrame.lookAt(Vector3.new(0, 6.4, -14.5), Vector3.new(0, 1.9, 0))
	cam.Parent = view
	view.CurrentCamera = cam
	local box
	local function put(model, color)
		if box then box:Destroy() end
		box = model
		shine(box, color)
		box.Parent = view
	end
	put(F.crate(id), L.Rarity[1].color)

	-- everything that moves each frame
	local shake, lift, turn, lid, spin, color = 0, 9, 0, 0, 0, L.Rarity[1].color
	local bits = {}
	local loop = RunService.RenderStepped:Connect(function(dt)
		if box and box.Parent then
			local now = os.clock()
			box:PivotTo(CFrame.new(math.sin(now * 61) * shake * 0.12, lift + math.abs(math.sin(now * 38)) * shake * 0.16, 0) * CFrame.Angles(math.sin(now * 47) * shake * 0.05, turn, math.sin(now * 53) * shake * 0.08))
			local l = box:FindFirstChild("lid")
			if l and lid > 0 then l:PivotTo(l:GetPivot() * CFrame.Angles(math.rad(lid), 0, 0)) lid = 0 end
		end
		fan.Rotation += dt * (14 + spin)
		if finished and top.rainbow then
			for i, r in rays do r.BackgroundColor3 = hue(i / 14) end
			for i, h in halos do h.BackgroundColor3 = hue(i / 8) end
		end
		for i = #bits, 1, -1 do
			local b = bits[i]
			b.t += dt
			b.v += V2(0, 900 * dt)
			b.p += b.v * dt
			b.o.Position = U(0.5, b.p.X, 0.5, b.p.Y)
			b.o.Rotation += b.r * dt
			if b.t > b.life then b.o:Destroy() table.remove(bits, i) end
		end
	end)
	local function confetti(n, base, power)
		for _ = 1, n do
			local a, s = math.random() * math.pi * 2, math.random(6, 16)
			local c = top.rainbow and Color3.fromHSV(math.random(), 0.75, 1) or math.random() < 0.6 and base or base:Lerp(Color3.new(1, 1, 1), 0.6)
			local o = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s, s * (0.5 + math.random())), BackgroundColor3 = c, Round = math.random() < 0.5 and s or 2, ZIndex = 9, Parent = mid })
			table.insert(bits, { o = o, p = V2(0, 0), v = V2(math.cos(a), math.sin(a) - 0.7) * power * (0.35 + math.random()), r = math.random(-500, 500), t = 0, life = 1.4 + math.random() })
		end
	end
	local function glow(c, strength)
		color = c
		for i, h in halos do Kit.tween(h, 0.18, { BackgroundColor3 = c, BackgroundTransparency = 1 - strength * (0.24 - i * 0.03) }) end
	end

	-- it drops in
	local drop = os.clock()
	while alive and not skip and os.clock() - drop < 0.38 do
		local u = (os.clock() - drop) / 0.38
		lift = 9 * (1 - u * u)
		task.wait()
	end
	lift = 0
	Kit.sound("thud", nil, 0.8)
	confetti(6, rgb(150, 130, 110), 260)
	wait(0.35)
	-- the light climbs
	for i = 1, prize.rarity do
		local r = L.Rarity[i]
		glow(r.color, 0.5 + i * 0.22)
		shine(box, r.color) -- the crate stays the one that was opened. Only its light changes
		shake = 0.5 + i * 0.35
		spin = i * 12
		for _, ray in rays do Kit.tween(ray, 0.2, { BackgroundColor3 = r.color, BackgroundTransparency = 1 - i * 0.07 }) end
		Kit.sound("click", nil, 0.6 + i * 0.22)
		Kit.sound("thud", nil, 0.7 + i * 0.16)
		confetti(4 + i * 3, r.color, 300 + i * 60)
		wait(0.2)
		shake = 0.25 + i * 0.12
		wait(i == prize.rarity and 0.55 or 0.3)
	end
	shake = 2.4
	wait(0.4)
	if not alive then return end

	-- POW
	finished = true
	shake, lid = 0, 105
	local white = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, ZIndex = 20, Parent = stage })
	Kit.tween(white, 0.45, { BackgroundTransparency = 1 }).Completed:Once(function() white:Destroy() end)
	Kit.sound("boom", nil, 1.5 - prize.rarity * 0.14)
	Kit.sound("coin", nil, 0.6 + prize.rarity * 0.1)
	confetti(24 + prize.rarity * 16, top.color, 620 + prize.rarity * 90)
	for _, ray in rays do ray.BackgroundTransparency = 0.72 - prize.rarity * 0.08 end
	glow(top.color, 1 + prize.rarity * 0.35)
	local star = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.5, -150), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, ZIndex = 12, Parent = mid })
	local pop = make("UIScale", { Scale = 0.2, Parent = star })
	for ring, q in { { 250, top.color:Lerp(Color3.new(), 0.35) }, { 214, rgb(255, 226, 60) } } do
		Kit.picture("fx_pow", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(q[1] * 1.7, q[1] * 1.2), Rotation = ring * 6 - 12, ImageColor3 = q[2], ScaleType = Enum.ScaleType.Stretch, ZIndex = ring, Parent = star }).ScaleType = Enum.ScaleType.Stretch
	end
	make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 90), Rotation = -7, Font = Kit.head, TextSize = prize.rarity >= 5 and 50 or 62, Text = WORDS[prize.rarity], TextColor3 = rgb(230, 40, 50), ZIndex = 5, Parent = star }, { make("UIStroke", { Thickness = 5, Color = Color3.new(1, 1, 1) }) })
	Kit.tween(pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	local out = prize.rarity >= 5 and 1.1 or 0.6
	task.delay(out, function() if star.Parent then Kit.tween(pop, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Once(function() star:Destroy() end) end end)
	if prize.rarity >= 5 then
		task.spawn(function() for i = 1, 4 do task.wait(0.35) if not alive then return end confetti(26, top.color, 760) Kit.sound("pop", nil, 0.8 + i * 0.15) end end)
	end
	-- the crate fades and the prize rises out of it on its card
	Kit.tween(view, 0.4, { Position = U(0.5, 0, 0.5, 200), ImageTransparency = 1 })
	local prizeCard = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.44, 190), Size = px(290, 384), BackgroundTransparency = 1, ZIndex = 30, Parent = stage })
	local grow = make("UIScale", { Scale = 0.3, Parent = prizeCard })
	Kit.picture("prize_card", { Size = UDim2.fromScale(1, 1), ImageColor3 = top.color, Parent = prizeCard }, 0.95)
	local spinRays = art(prizeCard, "fx_rays", 35, 40, 220, 220, nil, top.color:Lerp(Color3.new(1, 1, 1), 0.4))
	spinRays.ImageTransparency = 0.45
	face(prize.id, { Position = px(55, 58), Size = px(180, 176), ZIndex = 2, Parent = prizeCard })
	art(prizeCard, "ribbon_white", -58, -62, 406, 153, nil, top.color, 3)
	make("TextLabel", { Position = px(20, -40), Size = px(250, 62), Font = Kit.head, TextSize = 34, Text = top.name:upper(), Outline = 2.5, ZIndex = 4, Parent = prizeCard })
	local called = words(prizeCard, named(prize.id, prize.n), 22, 236, 246, 36, 27, nil, CENTER)
	called.TextScaled = true
	make("UITextSizeConstraint", { MaxTextSize = 27, Parent = called })
	make("UIStroke", { Color = rgb(24, 17, 14), Thickness = 2, Parent = called })
	local kind = L.look[prize.id]
	local gun = C.Weapons[prize.id:match("^weapon_(.+)") or ""]
	local about = prize.petals and "You already own it, so you get " .. prize.petals .. " petals" or kind and L.Kinds[kind.kind] .. ". Wear it now, or later in your inventory under " .. (kind.kind == "wrap" and "Skins" or "Looks") or gun and gun.kind .. ". " .. (Kit.hub() and not gun.relic and "It is packed for your next run" or "Equip it in your inventory") or "Sent to your bag"
	words(prizeCard, about, 24, 272, 242, 40, 16, rgb(240, 236, 228), CENTER, true)
	art(prizeCard, "distance_tag", 60, 320, 170, 36, 0.5)
	words(prizeCard, "Chance " .. L.percent(prize.chance), 60, 320, 170, 34, 16, col.gold, CENTER)
	Kit.tween(grow, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(prizeCard, 0.5, { Position = U(0.5, 0, 0.44, 0) }, Enum.EasingStyle.Back)
	Kit.tween(spinRays, 60, { Rotation = 900 }, Enum.EasingStyle.Linear)
	local row = make("Frame", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, 80), Size = px(560, 58), BackgroundTransparency = 1, ZIndex = 31, Parent = stage }, { Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center) })
	local function finish()
		if not alive then return end
		alive, opening = false, false
		loop:Disconnect()
		stage:Destroy()
		Hud.busy = false
		Hud.cover(false)
	end
	R.finish = finish
	local left = Kit.count("crate_" .. id)
	if left > 0 then
		local more = Kit.button({ LayoutOrder = 1, Size = UDim2.fromOffset(210, 52), Parent = row }, col.honey, "Open another (" .. left .. ")", 20)
		more.Activated:Connect(function() finish() R.open(id) end)
	end
	if kind and not prize.petals then
		local wear = Kit.button({ LayoutOrder = 2, Size = UDim2.fromOffset(120, 52), Parent = row }, col.berry, "Wear it", 20)
		wear.Activated:Connect(function() finish() Kit.call("wear", prize.id) Kit.sound("coin") end)
	end
	local done = Kit.button({ LayoutOrder = 3, Size = UDim2.fromOffset(120, 52), Parent = row }, col.leaf, "Done", 20)
	done.Activated:Connect(finish)
	if game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Gamepad then game:GetService("GuiService").SelectedObject = done end
	Kit.tween(row, 0.45, { Position = U(0.5, 0, 1, -36) }, Enum.EasingStyle.Back)
end

-- OPENING ALL OF THEM: one page with everything that came out, the best first
function R.openAll()
	if opening then return end
	opening = true
	local ok, all = Kit.call("openAll")
	opening = false
	if not ok then return Hud.toast(all or "Those crates would not open", "bad") end
	-- the same prize twice is one card with a number
	local cards, by, petals = {}, {}, 0
	for _, q in all do
		petals += q.petals or 0
		local key = q.id .. (q.petals and "+" or "")
		if by[key] then by[key].n += q.n by[key].times += 1 by[key].petals = q.petals and by[key].petals + q.petals
		else by[key] = table.clone(q) by[key].times = 1 table.insert(cards, by[key]) end
	end
	table.sort(cards, function(a, b) if a.rarity == b.rarity then return a.id < b.id end return a.rarity > b.rarity end)
	local fresh = true
	Kit.sound("boom", nil, 1.3)
	Menus.show("haul", "Opened " .. #all .. " crates", "", function(page)
		words(page, "Everything is in your inventory." .. (petals > 0 and " Things you already owned became " .. petals .. " petals." or ""), 42, 44, 896, 26, 18, col.dim, CENTER, true)
		local grid = make("ScrollingFrame", { Position = px(36, 78), Size = px(908, 386), BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = col.wood, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ZIndex = 2, Parent = page }, {
			make("UIGridLayout", { CellSize = px(170, 182), CellPadding = px(8, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }), make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }) })
		for i, q in cards do
			local r = L.Rarity[q.rarity]
			local cell = make("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Parent = grid })
			local card = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = cell })
			Kit.picture("prize_card", { Size = UDim2.fromScale(1, 1), ImageColor3 = r.color:Lerp(Color3.new(1, 1, 1), 0.2), Parent = card }, 0.5)
			words(card, r.name, 6, 8, 158, 22, 16, r.color:Lerp(Color3.new(1, 1, 1), 0.4), CENTER)
			face(q.id, { Position = px(45, 32), Size = px(80, 80), ZIndex = 2, Parent = card })
			local title = words(card, named(q.id, q.n), 8, 114, 154, 38, 17, nil, CENTER)
			title.TextScaled = true
			make("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 10, Parent = title })
			words(card, q.petals and "Owned: +" .. q.petals .. " petals" or "Chance " .. L.percent(q.chance) .. (q.times > 1 and "  x" .. q.times or ""), 6, 153, 158, 20, 14, col.gold, CENTER, true)
			if fresh then
				local pop = make("UIScale", { Scale = 0, Parent = card })
				Kit.tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, nil, math.min(i, 12) * 0.05)
			end
		end
		fresh = false
		if Kit.hub() then push(page, 390, 476, 200, 52, col.leaf, "Done", 21, function() Menus.crateMenu() end)
		else
			push(page, 286, 476, 200, 52, col.leaf, "Done", 21, function() Menus.crateMenu() end)
			push(page, 496, 476, 200, 52, col.sky, "Open inventory", 19, function() Menus.bag("weapons") end)
		end
	end, V2(980, 556))
end

-- CRATES MENU ---------------------------------------------------------------------------
local chosen
function Menus.crates()
	if Menus.open() == "crates" then return Menus.close() end
	if Menus.talking() or Hud.busy then return end
	if Kit.night() then return Hud.toast("Crates can be opened by day, after the night", "bad") end
	if Kit.night() or opening then return end
	Menus.crateMenu()
end
function Menus.crateMenu(id: string?)
	chosen = id or chosen
	if not chosen then
		-- start on the best crate there is to open
		chosen = L.CrateOrder[1]
		for _, k in L.CrateOrder do if Kit.count("crate_" .. k) > 0 then chosen = k end end
	end
	Menus.show("crates", "Crates", "", function(page)
		local p = Kit.profile
		local c, have = L.Crates[chosen], Kit.count("crate_" .. chosen)
		for i, key in L.CrateOrder do
			local d, n = L.Crates[key], Kit.count("crate_" .. key)
			local b = make("TextButton", { Position = px(42 + (i - 1) * 178, 54), Size = px(166, 142), BackgroundTransparency = 1, ZIndex = 2, Parent = page })
			Kit.picture("prize_card", { Size = UDim2.fromScale(1, 1), ImageColor3 = d.band:Lerp(Color3.new(1, 1, 1), 0.35), Parent = b }, 0.5)
			Kit.icon("crate_" .. key, { Position = px(33, 12), Size = px(100, 90), ZIndex = 2, Parent = b })
			words(b, d.name, 6, 102, 154, 24, 17, nil, CENTER)
			if key == chosen then art(b, "focus_ring", -6, -6, 178, 154, 0.5, nil, 3) end
			art(b, "count_badge", 144, -10, 30, 30, 0.6, nil, 4)
			words(b, tostring(n), 139, -10, 40, 28, 15, nil, CENTER).ZIndex = 5
			b.Activated:Connect(function() Kit.sound("click") Menus.crateMenu(key) end)
		end
		art(page, "fx_glow", 96, 176, 440, 330, nil, c.band).ImageTransparency = 0.45
		Kit.icon("crate_" .. chosen, { Position = px(196, 226), Size = px(240, 190), ZIndex = 2, Parent = page })
		words(page, c.name .. "  x" .. have, 42, 204, 548, 32, 25, c.band:Lerp(Color3.new(1, 1, 1), 0.3), CENTER)
		words(page, c.desc .. " Crates are earned by playing, never sold.", 66, 418, 500, 40, 16, col.dim, CENTER, true)
		local every = 0
		for _, key in L.CrateOrder do every += Kit.count("crate_" .. key) end
		push(page, 42, 474, 132, 54, col.honey, have > 0 and "Open 1" or "None", 20, function() R.open(chosen) end, have < 1)
		push(page, 182, 474, 168, 54, col.leaf, every > 1 and "Open all " .. every or "Open all", 20, function() R.openAll() end, every < 2)
		if Kit.hub() then
			push(page, 358, 474, 118, 54, col.sky, "Weapons", 17, function() Menus.relics() end)
			push(page, 484, 474, 106, 54, col.plum, "Looks", 18, function() Menus.looks() end)
		else push(page, 358, 474, 232, 54, col.sky, "Skins and looks", 18, function() Menus.bag("skins") end) end

		-- the real odds, always beside the crate: the same table the server rolls with
		art(page, "choice_card", 612, 48, 326, 486, 0.62)
		words(page, "Odds in this crate", 632, 68, 286, 34, 22, nil, CENTER)
		for i, r in L.Rarity do
			local y = 112 + (i - 1) * 54
			art(page, "card", 636, y, 278, 48, 0.45)
			if r.rainbow then art(page, "slot_prismatic", 641, y + 3, 42, 42, nil, nil, 2) else art(page, "slot_rarity", 641, y + 3, 42, 42, nil, r.color, 2) end
			art(page, "icon_star", 649, y + 11, 26, 26, nil, r.color:Lerp(Color3.new(1, 1, 1), 0.35), 3)
			local none = c.odds[i] == 0
			words(page, r.name, 694, y, 120, 46, 18, none and col.dim or r.color:Lerp(Color3.new(1, 1, 1), 0.25))
			words(page, L.percent(L.chance(chosen, i)), 794, y, 106, 46, 18, none and col.dim or col.text, RIGHT)
		end
		push(page, 660, 442, 230, 46, col.wood, "See every prize", 17, function() Menus.odds(chosen) end)
		words(page, "The exact numbers the game rolls with", 632, 492, 286, 20, 14, col.dim, CENTER, true)
	end, V2(980, 556))
end

-- The odds of one crate, straight from the table the server rolls with. The chances come first, so nothing has to be scrolled.
function Menus.odds(id: string)
	local c = L.Crates[id]
	Menus.show("odds", c.name .. " odds", "The exact odds the game rolls with. Nothing you do changes them.", function()
		local p, have = Kit.profile, Kit.count("crate_" .. id)
		local top = Menus.row("crate_" .. id, c.name .. "  x" .. have, c.desc, {
			{ text = "Back", w = 90, color = col.wood, fn = function() Menus.crateMenu(id) end },
			{ text = "Open", w = 100, off = have < 1, fn = function() R.open(id) end },
		})
		Menus.tint(top, c.band)
		local function line(h, props) return make("Frame", { LayoutOrder = Menus.order(), Size = U(1, -16, 0, h), BackgroundColor3 = props.color or col.card, BackgroundTransparency = props.clear or 0, Round = 8, Parent = Menus.list }) end
		local function text(f, t, x, size, color, right) make("TextLabel", { Position = U(0, x, 0, 0), Size = U(1, -x - 14, 1, 0), Text = t, TextSize = size, Font = size > 18 and Kit.head or nil, TextColor3 = color, Outline = size > 18 and 1.5 or nil, TextXAlignment = right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left, Parent = f }) end
		local function tier(i, h, size)
			local r = L.Rarity[i]
			local f = line(h, { color = r.color:Lerp(rgb(30, 24, 30), 0.35) })
			if r.rainbow then make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 120, 120)), ColorSequenceKeypoint.new(0.35, rgb(255, 230, 120)), ColorSequenceKeypoint.new(0.65, rgb(120, 230, 255)), ColorSequenceKeypoint.new(1, rgb(230, 130, 255)) }), Parent = f }) end
			text(f, r.name, 16, size, col.text)
			text(f, L.percent(L.chance(id, i)), 16, size, col.text, true)
		end
		for i in L.Rarity do if c.odds[i] > 0 then tier(i, 38, 23) end end
		text(line(34, { clear = 1 }), "Every prize inside", 6, 21, col.ink)
		for i in L.Rarity do
			if c.odds[i] > 0 then
				tier(i, 30, 19)
				for _, e in L.Pool[i] do
					local f = line(24, { clear = 0.45 })
					local k = L.look[e.id]
					text(f, named(e.id, e.n) .. (k and "  (" .. L.Kinds[k.kind]:lower() .. ")" or "") .. (e.weapon and "  (" .. C.Weapons[e.weapon].kind:lower() .. ")" or "") .. ((k and p.looks[e.id] or e.weapon and p.weapons[e.weapon]) and "  \u{2713} owned" or ""), 26, 16, col.ink)
					text(f, L.percent(L.chance(id, i, true)), 14, 16, col.inkDim, true)
				end
			end
		end
		make("TextLabel", { Size = U(1, -20, 1, 0), Position = UDim2.fromOffset(6, 0), TextWrapped = true, TextSize = 15, TextColor3 = col.inkDim, TextXAlignment = Enum.TextXAlignment.Left, Text = "A look or crate weapon you already own turns into petals. Probabilities for single items are rounded, so the total may not equal 100%.", Parent = line(44, { clear = 1 }) })
	end)
end

-- CRATE WEAPONS ---------------------------------------------------------------------------
function Menus.relics()
	Menus.show("relics", "Crate Weapons", "From crates, or bought with petals. The ones you own for good can come along on a run.", function()
		local p = Kit.profile
		Menus.row("icon_petal", p.petals .. " petals", "Come from duplicate prizes. Spend them on the weapon you want.", { { text = "Crates", w = 100, color = col.honey, fn = function() Menus.crates() end } })
		for _, k in L.Relics do
			local d, level, on = C.Weapons[k.id], p.weapons[k.id], C.slotOf(p, k.id) ~= nil
			local own, b = p.vault.weapons[k.id]
			if Kit.hub() then on = p.bring.weapon == k.id end
			if own and Kit.hub() then b = { text = on and "Leave it" or "Pick it", w = 130, color = on and col.wood or nil, fn = function() if Menus.ask("bring", "weapon", k.id) then Menus.refresh() end end }
			elseif own and not level then b = { text = "Yours", w = 130, off = true }
			elseif level then b = { text = on and "Equipped" or "Equip", w = 130, off = on, fn = function() if Menus.ask("loadout", d.melee and "melee" or "two", k.id) then Menus.refresh() end end }
			else b = { text = L.cost(k) .. " petals", w = 130, color = col.honey, off = p.petals < L.cost(k), fn = function() Menus.ask("unlock", "weapon_" .. k.id) end } end
			Menus.tint(Menus.row("W_" .. k.id:upper(), d.name .. ((level or 0) > 0 and " +" .. level or "") .. (on and "  \u{2713}" or ""), L.Rarity[k.rarity].name .. " " .. d.kind:lower() .. ". " .. d.desc, { b }), L.Rarity[k.rarity].color)
		end
	end)
end

-- LOOKS -------------------------------------------------------------------------------------
function Menus.looks()
	Menus.show("looks", "Looks", "One of each kind can be worn. Looks never change damage or health.", function()
		local p = Kit.profile
		Menus.row("icon_petal", p.petals .. " petals", "Come from duplicate looks. Spend them on any look from the crates.", { { text = "Crates", w = 100, color = col.honey, fn = function() Menus.crates() end } })
		for _, kind in L.KindOrder do
			for _, k in L.Looks do
				if k.kind == kind then
					local have, on, cost = p.looks[k.id], p.wear[kind] == k.id, L.cost(k)
					local b
					if have then b = { text = on and "Take off" or "Wear", w = 120, color = on and col.wood or col.leaf, fn = function() if Kit.call("wear", k.id) then Kit.sound("coin") end end }
					elseif k.shop then b = { text = "In the shop", w = 120, color = col.berry, fn = function() Menus.robux() end }
					else b = { text = cost .. " petals", w = 120, color = col.honey, off = p.petals < cost, fn = function() Menus.ask("unlock", k.id) end } end
					Menus.tint(Menus.row(k.id, k.name .. (on and "  \u{2713}" or ""), L.Rarity[k.rarity].name .. " " .. L.Kinds[kind]:lower(), { b }), L.Rarity[k.rarity].color)
				end
			end
		end
	end)
end

-- THE SHOP --------------------------------------------------------------------------------------
local prices = {}
function Menus.robux()
	if Menus.open() == "robux" then return Menus.close() end
	if not Kit.hub() then return Hud.toast("The Supply Shop is at the depot. The bus there is in Quests", "text") end
	if Kit.night() or opening then return end
	Menus.show("robux", "Shop", "Looks and extras only. Every pack lists exactly what you get, and you keep it forever.", function()
		local p = Kit.profile
		for _, key in L.ShopOrder do
			local d = L.Shop[key]
			local icon = "D_BED"
			for _, k in L.Looks do if k.shop == key then icon = k.id break end end
			local b
			if p.bought[key] then b = { text = "Owned", w = 130, off = true, fn = function() end }
			elseif d.pass > 0 then
				b = { text = prices[key] and "R$ " .. prices[key] or "Buy", w = 130, fn = function() Market:PromptGamePassPurchase(Kit.player, d.pass) end }
			elseif RunService:IsStudio() then b = { text = "Try (Studio)", w = 130, color = col.wood, fn = function() Kit.call("tryPack", key) end }
			else b = { text = "Coming soon", w = 130, off = true, fn = function() end } end
			Menus.tint(Menus.row(icon, d.name, d.desc, { b }), d.color)
		end
	end)
end

-- THE NEXT RUN, in the depot: go back into the last run, or pick what comes along -----------------------
function Menus.nextRun()
	if Menus.open() == "run" then return Menus.close() end
	if opening then return end
	Menus.show("run", "Your next run", "Every run starts fresh. Pick one legendary weapon to buy and one rare turret to build in it.", function()
		local p = Kit.profile
		if p.canRejoin then
			Menus.row("icon_bus", "Go back to your run", p.run and p.run.paused and "Paused on day " .. (p.day or 1) .. ". It waits for you, and a friend who paused with you can go back too. Starting a new run ends it." or "Day " .. (p.day or 1) .. ". You can return for " .. C.Rejoin / 60 .. " minutes after leaving. Starting a new run ends it.", { { text = "Go back", w = 130, color = col.honey, fn = function()
				local ok, why = Kit.call("rejoin")
				if not ok then Hud.toast(why or "The bus can't leave right now. Try again", "bad") end
			end } })
		end
		local function pick(kind, id, icon, name, about, color)
			local on = p.bring[kind] == id
			Menus.tint(Menus.row(icon, name .. (on and "  \u{2713}" or ""), about, { { text = on and "Leave it" or "Pick it", w = 130, color = on and col.wood or nil, fn = function()
				if Kit.call("bring", kind, id) then Kit.sound("coin") Menus.refresh() end
			end } }), color)
		end
		local any = false
		for _, k in L.Relics do
			if p.vault.weapons[k.id] then any = true pick("weapon", k.id, "W_" .. k.id:upper(), C.Weapons[k.id].name, L.Rarity[k.rarity].name .. " weapon. Bram sells it to you during the run for " .. C.unlockWeapon(k.id) .. " coins" .. (select(2, C.unlockWeapon(k.id)) > 1 and ", after the first boss. " or ". ") .. C.Weapons[k.id].desc, L.Rarity[k.rarity].color) end
		end
		if not any then Menus.row("icon_weapon", "No legendary weapon yet", "Crates and the mystery box can hold one. Once found, it is yours for good.", {}) end
		local ids = {}
		for id in p.vault.turrets do if C.turret(id) then table.insert(ids, id) end end
		table.sort(ids)
		for _, id in ids do local d = C.turret(id) pick("turret", id, Kit.itemKey(id), d.name, "Make it at the cauldron from " .. C.unlockTurret(id) .. " " .. C.Crops[d.crop].name .. " and " .. select(2, C.unlockTurret(id)) .. " coins" .. (select(3, C.unlockTurret(id)) > 1 and ", after the first boss. " or ". ") .. (d.desc or ""), L.Rarity[5].color) end
		if #ids == 0 then Menus.row("icon_turret", "No rare turret yet", "Wildbloom plants from crates, or from mixing with an Essence, are yours for good.", {}) end
		-- won here in the depot and waiting for the bus
		local wait = {}
		if p.pack.coins > 0 then table.insert(wait, p.pack.coins .. " coins") end
		for id in p.pack.weapons do table.insert(wait, C.Weapons[id].name) end
		for id, n in p.pack.items do table.insert(wait, n .. " " .. C.itemName(id)) end
		if #wait > 0 then Menus.row("icon_bag", "Packed for your next run", table.concat(wait, ", "), {}) end
	end)
end

-- THE BUS BACK ----------------------------------------------------------------------------------
function Menus.depot()
	if Menus.open() == "depot" then return Menus.close() end
	if Kit.night() or opening or Kit.hub() then return end
	Menus.show("depot", "Back to the depot?", "The stores, the crates on show and new groups are there.", function()
		Menus.row("icon_bus", "Ride to the depot", "You can come back to this run for 10 minutes. After that, or if you start another, it is over.", {
			{ text = "Stay", w = 90, color = col.wood, fn = function() Menus.close() end },
			{ text = "Ride", w = 100, fn = function() if Kit.call("depot") == false then Hud.toast("The bus can't leave right now. Try again", "bad") end end },
		})
		if Kit.State:GetAttribute("CanPause") then
			Menus.row("icon_moon", "Pause the run", "Only today. Your farm waits, and you can go on another day. Everyone in the group has to agree, and all of you ride to the depot.", {
				{ text = "Pause", w = 100, color = col.honey, fn = function()
					local ok, why = Kit.call("pause")
					if ok then Menus.close() Hud.toast("You want to pause the run") elseif why then Hud.toast(why, "bad") end
				end },
			})
		end
	end)
end

-- QUESTS -----------------------------------------------------------------------------------------
local function chapter()
	local p = Kit.profile
	return p and Q.Story[p.story.at], p and p.story.n or 0
end
-- Each tab is a list of entries: icon, name, about, n and of (progress), done, locked, and draw or text, checks, pays and button for the paper beside it
local TABS = { { "Story", "icon_story" }, { "Daily", "icon_clock" }, { "Explore", "icon_map" }, { "More", "icon_gear" } }
local tab, picked = 1, 1
-- R.shown: the one quest on the screen, "story" or the number of a job. The player picks it here
local function showing(id)
	local on = R.shown == id
	return { on and "Hide from screen" or "Show on screen", true, function() R.shown = not on and id or nil Hud.goals() Menus.refresh() end }
end
local entries = {
	function(p)
		local out = {}
		local s, n = chapter()
		if s then
			local d, ready = N.List[s.who], n >= s.n
			local pays = {}
			for id, k in s.reward do table.insert(pays, { id, k }) end
			table.sort(pays, function(a, b) return a[1] < b[1] end)
			table.insert(out, { icon = d.asset, name = s.title, about = ready and "Go and talk to " .. d.name or s.goal, n = math.min(n, s.n), of = s.n, text = s.ask, pays = pays,
				checks = { { s.goal, ready }, { "Talk to " .. d.name, false } }, button = showing("story") })
			if Q.Story[p.story.at + 1] then table.insert(out, { icon = "icon_lock", name = "Chapter " .. p.story.at + 1, about = "Finish the chapter above first", locked = true, text = "The story goes on once this chapter is done." }) end
		else table.insert(out, { icon = "icon_tree", name = "The story is finished, for now", about = "Two trees, one root", text = "Two trees, one root. Keep the light on." }) end
		for i = math.min(p.story.at - 1, #Q.Story), 1, -1 do
			local q = Q.Story[i]
			table.insert(out, { icon = N.List[q.who].asset, name = q.title, about = q.goal, done = true, text = q.done, checks = { { q.goal, true } } })
		end
		return out
	end,
	function(p)
		local out = {}
		local gift = Kit.player:GetAttribute("Gift")
		local step = p.daily.step % #L.Daily + 1
		table.insert(out, { icon = "icon_gift", name = "Daily gift " .. step .. " of " .. #L.Daily, about = gift and "Ready to collect" or "Come back tomorrow", done = not gift, pays = L.Daily[step],
			text = "One gift for each day you play. Missing a day never resets it.", button = { "Collect", gift, function() if Menus.ask("daily") then Menus.refresh() end end } })
		local pay, paid = Q.jobPay(p.jobs.day), 0
		for i, j in p.jobs.list do
			local g = Q.Jobs[j[1]]
			if g then
				local full = j[2] >= g.n
				if j[3] then paid += 1 end
				table.insert(out, { icon = ({ kill = "icon_skull", head = "icon_target", harvest = "icon_basket", water = "icon_water", scrap = "icon_scrap", forage = "icon_seeds", clear = "icon_skull", plank = "icon_shield", gift = "icon_gift", order = "icon_bag", sell = "icon_sell" })[g.what] or "icon_star",
					name = g.text, about = j[3] and "Paid" or full and "Done! Collect your coins" or "New jobs come each morning", n = math.min(j[2], g.n), of = g.n, done = j[3], pays = { { "coins", pay } },
					text = "A job for today on the farm.", checks = { { g.text, full } }, button = not j[3] and not full and showing(i) or { j[3] and "Paid" or "Collect", full and not j[3], function() Menus.ask("job", i) end } })
			end
		end
		table.insert(out, { icon = "icon_crate_common", name = "Finish all the jobs", about = "Collect all three today", n = paid, of = 3, done = paid >= 3, pays = { { "crate_rusty", 1 } }, text = "Collect all three jobs in one day for a Salvage Crate. It goes straight into your crates." })
		return out
	end,
	function(p)
		local out = {}
		for _, q in P.Points do
			if Q.Notes[q.id] then
				local have = p.notes[q.id]
				table.insert(out, { icon = have and "icon_story" or "icon_map", name = q.name, about = have and "Note found: " .. Q.Notes[q.id][1] or "Danger " .. q.danger .. " of 3. A note is hidden here", done = have,
					title = have and Q.Notes[q.id][1] or q.name, hand = have, text = have and Q.Notes[q.id][2] or (q.sub or "") .. "\n\nSomebody left a note here. Find it to read their part of the story." })
			end
		end
		return out
	end,
	function(p)
		local out = {}
		if Menus.guide and not Kit.hub() then table.insert(out, { icon = "icon_info", name = "How to play", about = "The tutorial again", text = "Juniper walks you through farming, exploring, turrets and nights again.", button = { "Show me", true, function() Menus.close() Menus.guide() end } }) end
		if not Kit.hub() then table.insert(out, { icon = "icon_bus", name = "Back to the depot", about = "The stores and new groups", text = "Take the bus to the stores, or to join another group. You can come back to this run for 10 minutes. After that it is over.", button = { "Take the bus", true, function() Menus.depot() end } }) end
		table.insert(out, { icon = "icon_gear", name = "Calm effects", about = p.calm and "On" or "Off", text = "Turns off camera shake and bright flashes.", button = { p.calm and "Turn off" or "Turn on", true, function() Kit.call("calm", not p.calm) end } })
		table.insert(out, { icon = "icon_gear", name = "Fewer particles", about = p.lowParticles and "On" or "Off", text = "Reduces combat particles and hides spent casings.", button = { p.lowParticles and "Turn off" or "Turn on", true, function() Kit.call("calm", not p.lowParticles, "particles") end } })
		table.insert(out, { icon = "icon_gear", name = "Zombie blood", about = p.bloodOff and "Off" or "On", text = "Show stylized mist and short-lived impact marks.", button = { p.bloodOff and "Turn on" or "Turn off", true, function() Kit.call("calm", not p.bloodOff, "blood") end } })
		if game:GetService("UserInputService").TouchEnabled then table.insert(out, { icon = "icon_gear", name = "Auto fire", about = p.noAutofire and "Off" or "On", text = "On a touch screen your gun fires by itself while a zombie is in the crosshair.", button = { p.noAutofire and "Turn on" or "Turn off", true, function() Kit.call("calm", not p.noAutofire, "autofire") end } }) end
		return out
	end,
}
local function questPage(page)
	local p = Kit.profile
	for i, q in TABS do
		local b = make("TextButton", { Position = px(42 + (i - 1) * 110, 50), Size = px(106, 38), BackgroundTransparency = 1, ZIndex = 2, Parent = page })
		Kit.picture(i == tab and "tab_on" or "tab_off", { Size = UDim2.fromScale(1, 1), Parent = b }, 0.5)
		art(b, q[2], 8, 6, 25, 25, nil, nil, 2)
		words(b, q[1], 37, 0, 66, 36, 16)
		b.Activated:Connect(function() tab, picked = i, 1 Kit.sound("click") Menus.refresh() end)
	end
	local all = entries[tab](p)
	picked = math.clamp(picked, 1, #all)
	local scroll = make("ScrollingFrame", { Position = px(36, 98), Size = px(454, 424), BackgroundTransparency = 1, ScrollBarThickness = 7, ScrollBarImageColor3 = col.wood, CanvasSize = px(0, #all * 104), Parent = page })
	scroll.CanvasPosition = V2(0, math.max(0, picked * 104 - 424))
	for i, e in all do
		local b = make("TextButton", { Position = px(4, (i - 1) * 104), Size = px(436, 98), BackgroundTransparency = 1, Parent = scroll })
		Kit.picture(i == picked and "card_selected" or "card", { Size = UDim2.fromScale(1, 1), Parent = b }, 0.6)
		art(b, i == picked and "slot_selected" or "slot", 12, 13, 72, 72, nil, nil, 2)
		local where = { Position = px(24, 25), Size = px(48, 48), ZIndex = 3, Parent = b }
		if Kit.Art.ITEMS[e.icon] then Kit.picture(e.icon, where) else where.Position, where.Size = px(16, 17), px(64, 64) Kit.icon(e.icon, where) end
		local name = words(b, e.name, 96, e.of and 10 or 20, 290, 24, 19, e.locked and col.dim or col.text)
		name.TextTruncate, name.TextWrapped = Enum.TextTruncate.AtEnd, false
		local about = words(b, e.about, 96, e.of and 34 or 45, 322, e.of and 20 or 36, 15, col.dim, LEFT, true)
		about.TextYAlignment = Enum.TextYAlignment.Top
		if e.of then
			about.TextTruncate, about.TextWrapped = Enum.TextTruncate.AtEnd, false
			local full = e.n >= e.of
			local fill = Kit.bar({ Position = px(96, 63), Size = px(236, 18), ZIndex = 2, Parent = b }, full and rgb(92, 184, 92) or rgb(255, 181, 46))
			fill.Size = U(e.n / e.of, -2, 1, -2)
			words(b, full and "Done" or e.n .. " / " .. e.of, 342, 61, 84, 20, 15, full and col.good or col.text)
		end
		if e.done then art(b, "ready_tick", 392, 8, 32, 32, nil, nil, 3) end
		b.Activated:Connect(function() picked = i Kit.sound("click") Menus.refresh() end)
	end

	-- the chosen one, on paper
	local e = all[picked]
	local paper = art(page, "checklist_paper", 494, 44, 382, 424, 0.85)
	local box = make("Frame", { Position = px(44, 78), Size = U(1, -88, 1, -112), BackgroundTransparency = 1, Parent = paper })
	local flow = Kit.list(nil, 9, Enum.HorizontalAlignment.Center)
	flow.VerticalAlignment, flow.Parent = Enum.VerticalAlignment.Top, box
	local n = 0
	local function line(text, size, color, font, align)
		n += 1
		return make("TextLabel", { LayoutOrder = n, Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = text, TextWrapped = true, Font = font, TextSize = size, TextColor3 = color, TextXAlignment = align or LEFT, Parent = box })
	end
	line(e.title or e.name, 22, col.pen, Kit.head, CENTER)
	if e.text then line(e.text, e.hand and 21 or 16, col.pen, e.hand and Enum.Font.PatrickHand or nil) end
	for _, q in e.checks or {} do
		n += 1
		local r = make("Frame", { LayoutOrder = n, Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = box })
		Kit.picture(q[2] and "check_done" or "check_empty", { Size = px(24, 24), Parent = r })
		make("TextLabel", { Position = px(32, 3), Size = U(1, -32, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = q[1], TextWrapped = true, Font = Kit.head, TextSize = 15, TextColor3 = col.pen, TextXAlignment = LEFT, Parent = r })
	end
	if e.pays then
		line("REWARD", 14, col.rust, Kit.head, CENTER)
		n += 1
		local r = make("Frame", { LayoutOrder = n, Size = U(1, 0, 0, 66), BackgroundTransparency = 1, Parent = box }, { Kit.list(Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center) })
		for i, q in e.pays do
			local slot = Kit.picture("slot", { LayoutOrder = i, Size = px(66, 66), Parent = r })
			face(q[1], { Position = px(11, 7), Size = px(44, 44), ZIndex = 2, Parent = slot })
			make("TextLabel", { AnchorPoint = V2(1, 1), Position = U(1, -6, 1, -3), Size = px(56, 18), Text = tostring(q[2]), Font = Kit.head, TextSize = 15, TextXAlignment = RIGHT, Outline = 2, ZIndex = 3, Parent = slot })
		end
	end
	if e.button then push(page, 575, 474, 220, 54, col.leaf, e.button[1], 21, e.button[3], not e.button[2]) end
end
function Menus.quests()
	if Menus.open() == "quests" then return Menus.close() end
	if Menus.talking() or Hud.busy then return end
	if Kit.night() then return Hud.toast("Quests can be read by day, after the fight", "bad") end
	if Kit.night() or opening then return end
	Menus.show("quests", "Quests", "", questPage, V2(900, 556))
end

-- A found note, on parchment.
local sheet, page = Kit.board({ AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(560, 370), Round = 24, Visible = false, Active = true, ZIndex = 45, Parent = Kit.gui }, col.note, 12)
sheet:SetAttribute("Solid", true)
local noteHead = make("TextLabel", { Position = UDim2.fromOffset(24, 14), Size = U(1, -48, 0, 34), Font = Kit.head, TextSize = 24, TextColor3 = col.rust, Parent = page })
local noteText = make("TextLabel", { Position = UDim2.fromOffset(28, 56), Size = U(1, -56, 1, -124), Font = Enum.Font.PatrickHand, TextSize = 25, TextColor3 = col.pen, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left, Parent = page })
local put = Kit.button({ AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -10), Size = UDim2.fromOffset(150, 48), Parent = page }, col.leaf, "Put it away", 19)
local noteFrom
put.Activated:Connect(function() sheet.Visible = false end)
function R.note(id: string)
	local q = Q.Notes[id]
	if not q then return end
	Kit.draw(false)
	noteHead.Text, noteText.Text = q[1], q[2]
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	noteFrom = root and root.Position
	sheet.Visible = true
	Kit.sound("swing", nil, 0.7)
end

-- The morning report slides in from the left, and leaves by itself.
function R.report(t)
	local b, inside = Kit.board({ AnchorPoint = V2(0, 0.5), Position = U(0, -340, 0.6, 0), Size = UDim2.fromOffset(330, 264), ZIndex = 35, Parent = Kit.gui })
	make("UIScale", { Scale = 0.86, Parent = b })
	make("TextLabel", { Position = UDim2.fromOffset(18, 10), Size = U(1, -36, 0, 30), Font = Kit.head, TextSize = 23, TextColor3 = t.won and col.gold or col.bad, TextXAlignment = Enum.TextXAlignment.Left, Text = "Night " .. t.day .. (t.won and " survived" or " lost"), Parent = inside })
	local lines = { { "Your kills", t.kills }, { "Headshots", t.heads }, { "Turret kills", t.turrets or 0 }, { "Damage by turrets", (t.share or 0) .. "%" }, { "Damage by you", (t.mine or 0) .. "%" }, { "Coins from kills", t.coins }, { "Night bonus", t.reward }, { "Crates", t.won and "+1 Salvage" or "None" } }
	-- what turrets did besides damage
	if (t.healed or 0) > 0 then table.insert(lines, 6, { "Turrets healed the tree", t.healed }) end
	if (t.held or 0) > 0 then table.insert(lines, 6, { "Zombies slowed for", t.held .. " s" }) end
	-- a phone has room for less, above the thumbstick
	local small = game:GetService("UserInputService").TouchEnabled and workspace.CurrentCamera.ViewportSize.Y < 500
	if small then
		for i = #lines, 1, -1 do if lines[i][1] == "Headshots" or lines[i][1] == "Coins from kills" or lines[i][1] == "Crates" then table.remove(lines, i) end end
	end
	local at = small and 0.44 or 0.6
	local rows = #lines
	if t.best then
		make("TextLabel", { Position = UDim2.fromOffset(18, 16 + (rows + 1) * 32), Size = U(1, -36, 0, 24), TextSize = 17, TextColor3 = col.gold, Font = Kit.head, TextXAlignment = Enum.TextXAlignment.Left, Text = "Best turret", Parent = inside })
		make("TextLabel", { Position = UDim2.fromOffset(18, 38 + (rows + 1) * 32), Size = U(1, -36, 0, 40), TextSize = 18, TextColor3 = col.text, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left, Text = t.best.name .. ": " .. t.best.kills .. (t.best.kills == 1 and " kill, " or " kills, ") .. t.best.share .. "% of all damage", Parent = inside })
	end
	b.Size = UDim2.fromOffset(330, 72 + rows * 32 + (t.best and 72 or 0))
	for i, q in lines do
		make("TextLabel", { Position = UDim2.fromOffset(18, 16 + i * 32), Size = U(1, -36, 0, 28), TextSize = 19, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = q[1], Parent = inside })
		local v = make("TextLabel", { Position = UDim2.fromOffset(18, 16 + i * 32), Size = U(1, -36, 0, 28), Font = Kit.head, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = inside })
		task.delay(0.6 + i * 0.2, function() v.Text = tostring(q[2]) Kit.sound("click", nil, 0.8 + i * 0.12) end)
	end
	Kit.tween(b, 0.5, { Position = U(0, 14, at, 0) }, Enum.EasingStyle.Back)
	task.delay(14, function() Kit.tween(b, 0.4, { Position = U(0, -340, 0.6, 0) }).Completed:Once(function() b:Destroy() end) end)
end

-- WHERE TO GO --------------------------------------------------------------------------------------
-- The story's next stop: a place with a note, or a townsperson to talk to.
local function goal(): (Vector3?, string?, string?)
	local s, n = chapter()
	if not s then return nil end
	if n >= s.n then
		for _, r in workspace.Npcs:GetChildren() do if r:GetAttribute("Npc") == s.who then return r.Position, "Talk to " .. N.List[s.who].name, "npc" end end
		local home = N.List[s.who].home -- too far away to be loaded
		return home, "Talk to " .. N.List[s.who].name, home and "npc" or nil
	end
	if s.what == "note" then
		for _, q in P.Points do if q.id == s.detail then return Vector3.new(q.x, 20, q.z), s.goal, "place" end end
	end
	return nil, s.goal .. (s.n > 1 and "  (" .. n .. "/" .. s.n .. ")" or "")
end
local ARROWS = { "\u{2191}", "\u{2197}", "\u{2192}", "\u{2198}", "\u{2193}", "\u{2199}", "\u{2190}", "\u{2196}" }
Hud.target = goal -- for the compass and the map
function Hud.story(): string
	local p, pick = Kit.profile, R.shown
	if not p or not pick then return "" end
	if type(pick) == "number" then
		local j = p.jobs.list[pick]
		local g = j and Q.Jobs[j[1]]
		if not g or j[3] then return "" end
		return g.text .. "  " .. C.tone(j[2] >= g.n and "Done!" or j[2] .. " / " .. g.n, col.gold)
	end
	local s = chapter()
	if not s then return "" end
	local at, text = goal()
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if at and root then
		local to = workspace.CurrentCamera.CFrame:VectorToObjectSpace((at - root.Position) * Vector3.new(1, 0, 1))
		local far = ((at - root.Position) * Vector3.new(1, 0, 1)).Magnitude
		text ..= string.format("  %s %dm", ARROWS[math.floor(math.deg(math.atan2(to.X, -to.Z)) / 45 + 0.5) % 8 + 1], far / 3)
	end
	return C.tone(s.title, col.gold) .. "  " .. text
end

function R.start()
	local push = {}
	R.push = push
	function push.Note(id) R.note(id) end
	function push.Report(t) task.delay(4.4, R.report, t) end
	-- by: who touched it, if it wasn't this player. auto: nobody did
	function push.Found(id, by, auto)
		Hud.got({ head = "You got a crate!", icon = "crate_" .. id, name = L.Crates[id].name, color = L.Crates[id].band, 			text = by and by .. " found it, so everyone gets one. " .. (Kit.night() and "Open it in the morning." or "Press K to open it.") or auto and "Nobody picked it up, so it was brought to you. " .. (Kit.night() and "Open it in the morning." or "Press K to open it.") or Kit.night() and "Open it in the morning: press K for your crates." or "Press K to open it. Weapons, skins and Essences can be inside." })
	end
	-- news waits until the note has been read
	local function read() local t = os.clock() while sheet.Visible and os.clock() - t < 60 do task.wait(0.2) end end
	function push.Step(title, sub)
		read()
		local job = title == "Job done"
		Hud.got({ head = job and "Daily job done!" or "Quest step done!", icon = "icon_quests", name = job and "Collect your reward" or title, color = col.good, hold = 2.4,
			text = sub .. (job and " (press J)" or " for your reward") })
	end
	function push.Chapter(title, reward, nextAt)
		read()
		Hud.got({ head = "Quest complete!", icon = "icon_story", name = title, text = "Your reward: " .. reward, color = col.gold })
		Kit.sound("bell", nil, 1.6)
		local s = Q.Story[nextAt]
		if s then task.delay(3.6, function() Hud.banner(s.title, s.goal, rgb(240, 206, 140), 3) end) end
	end
	function push.Cleared(name) Hud.clear[name] = true Hud.banner(name .. " is clear", "They'll be back tomorrow. So will the loot", col.good, 3.4) Kit.sound("bell", nil, 1.8) end
	function push.Bought(key) Hud.banner(L.Shop[key].name, "Thank you! Everything in it is yours", L.Shop[key].color, 3.6) Kit.sound("coin", nil, 0.6) end

	-- anything tagged Rainbow slides through every color
	RunService.Heartbeat:Connect(function()
		for _, d in Tags:GetTagged("Rainbow") do if d:IsA("BasePart") then d.Color = hue(d:GetAttribute("Hue") or 0) end end
	end)

	-- shop prices come from Roblox, once there are passes to ask about
	task.spawn(function()
		for key, d in L.Shop do
			if d.pass > 0 then
				local ok, info = pcall(function() return Market:GetProductInfo(d.pass, Enum.InfoType.GamePass) end)
				if ok and info then prices[key] = info.PriceInRobux end
			end
		end
	end)

	-- turret trims: a glowing plate under every turret, drawn here so it costs the server nothing
	local plates = {}
	local function trim()
		for _, p in plates do p:Destroy() end
		table.clear(plates)
		local k = L.look[Kit.State:GetAttribute("Trim") or ""]
		if not k then return end
		for i, m in workspace.Turrets:GetChildren() do
			if m:IsA("Model") then
				local box, size = m:GetBoundingBox()
				local wide = math.min(size.X, size.Z) * 1.5
				local p = Fx.part(Vector3.new(0.16, wide, wide), CFrame.new(box.X, C.Ground + 0.12, box.Z) * CFrame.Angles(0, 0, math.rad(90)), k.color, Enum.Material.Neon, Enum.PartType.Cylinder)
				p.Transparency = 0.25
				if k.rainbow then p:SetAttribute("Hue", i * 0.13) p:AddTag("Rainbow") end
				table.insert(plates, p)
			end
		end
	end
	Kit.State:GetAttributeChangedSignal("Trim"):Connect(trim)
	Kit.State:GetAttributeChangedSignal("Turrets"):Connect(function() task.delay(0.2, trim) end)
	task.delay(1, trim)

	-- a pillar of light over the next story place, and a mark over whoever is waiting to talk
	local pillar = Fx.part(Vector3.new(400, 5, 5), CFrame.new(), rgb(255, 214, 110), Enum.Material.Neon, Enum.PartType.Cylinder)
	pillar.Transparency = 1
	local mark = make("BillboardGui", { Size = UDim2.fromOffset(60, 70), StudsOffsetWorldSpace = Vector3.new(0, 11, 0), AlwaysOnTop = true, MaxDistance = 900, Enabled = false, ResetOnSpawn = false, Parent = Kit.player.PlayerGui })
	make("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "!", Font = Kit.head, TextSize = 54, TextColor3 = col.gold, Outline = 4, Parent = mark })
	task.spawn(function()
		while true do
			task.wait(0.4)
			local at, _, kind = goal()
			local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
			local day = not Kit.night()
			local far = at and root and ((at - root.Position) * Vector3.new(1, 0, 1)).Magnitude or 0
			pillar.Transparency = day and kind == "place" and far > 90 and 0.72 or 1
			if kind == "place" then pillar.CFrame = CFrame.new(at.X, 200, at.Z) * CFrame.Angles(0, 0, math.rad(90)) end
			mark.Enabled = false
			if day and kind == "npc" then
				for _, r in workspace.Npcs:GetChildren() do if r:GetAttribute("Npc") == Q.Story[Kit.profile.story.at].who then mark.Adornee, mark.Enabled = r, true end end
			end
			if sheet.Visible and noteFrom and root and (root.Position - noteFrom).Magnitude > 12 then sheet.Visible = false end
			-- your own aura would fill the screen in first person
			local aura = Kit.player.Character and Kit.player.Character:FindFirstChild("Aura")
			if aura then
				local hide = Kit.armed()
				for _, d in aura:GetDescendants() do
					if d:IsA("BasePart") then d.LocalTransparencyModifier = hide and 1 or 0
					elseif d:IsA("ParticleEmitter") or d:IsA("Light") then d.Enabled = not hide end
				end
			end
		end
	end)

	-- dots on the buttons when something is waiting
	local function dot(name)
		local b = Menus.side:FindFirstChild(name)
		if not b then return nil end
		local plate = Kit.picture("count_badge", { AnchorPoint = V2(0.5, 0.5), Position = U(1, -4, 0, 4), Size = px(24, 24), ZIndex = 4, Visible = false, Parent = b }, 0.5)
		local label = make("TextLabel", { Size = U(1, 0, 1, -1), Font = Kit.head, TextSize = 13, Parent = plate })
		return function(n: number)
			plate.Visible, label.Text = n > 0, n > 99 and "99+" or tostring(n)
			plate.Size = px(n > 99 and 36 or n > 9 and 28 or 24, 24)
		end
	end
	local crateDot, questDot = dot("Crates"), dot("Quests")
	function R.refresh()
		local p = Kit.profile
		if not p then return end
		local n = 0
		for _, id in L.CrateOrder do n += Kit.count("crate_" .. id) end
		local q = Kit.player:GetAttribute("Gift") and 1 or 0
		for _, j in p.jobs.list do if not j[3] and Q.Jobs[j[1]] and j[2] >= Q.Jobs[j[1]].n then q += 1 end end
		if crateDot then crateDot(n) end
		if questDot then questDot(q) end
	end
	Kit.player:GetAttributeChangedSignal("Gift"):Connect(R.refresh)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(function() if Kit.night() and R.finish and opening then R.finish() end if Kit.night() then sheet.Visible = false end end)
	-- stands, counters and the bus open their menu
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(p)
		local menu = p:GetAttribute("Menu")
		if menu and Menus[menu] and Menus.open() ~= menu then Menus[menu]() end
	end)
	-- things on stands turn slowly, near the player only
	RunService.PreRender:Connect(function(dt)
		local eye = workspace.CurrentCamera.CFrame.Position
		for _, m in Tags:GetTagged("Spin") do
			if m:IsDescendantOf(workspace) and (m:GetPivot().Position - eye).Magnitude < 160 then m:PivotTo(m:GetPivot() * CFrame.Angles(0, dt * 0.7, 0)) end
		end
	end)
	Kit.Inputs.Common.Quests.Pressed:Connect(function() Menus.quests() end)
	Kit.Inputs.Common.Crates.Pressed:Connect(function() Menus.crates() end)
	Kit.Inputs.Common.Shop.Pressed:Connect(function() Menus.robux() end)
end
Menus.extra = {
	{ "Quests", "J", col.leaf, function() Menus.quests() end, "icon_quests" },
	{ "Crates", "K", col.berry, function() Menus.crates() end, "icon_crate_common" },
	{ "Shop", "L", col.sky, function() Menus.robux() end, "icon_shop" },
}
return R
