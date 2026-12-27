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
local V2, U = Vector2.new, UDim2.new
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
		local better = i > F.boxes[id] and F.box(i) -- the crate only ever changes into a better one
		if better then put(better, r.color) else shine(box, r.color) end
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
		for i = 0, 3 do make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(q[1], q[1] * 0.62), Rotation = i * 45 + 8, BackgroundColor3 = q[2], ZIndex = ring, Parent = star }) end
	end
	make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 90), Rotation = -7, Font = Kit.head, TextSize = prize.rarity >= 5 and 50 or 62, Text = WORDS[prize.rarity], TextColor3 = rgb(230, 40, 50), ZIndex = 5, Parent = star }, { make("UIStroke", { Thickness = 5, Color = Color3.new(1, 1, 1) }) })
	Kit.tween(pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	local out = prize.rarity >= 5 and 1.1 or 0.6
	task.delay(out, function() if star.Parent then Kit.tween(pop, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Once(function() star:Destroy() end) end end)
	if prize.rarity >= 5 then
		task.spawn(function() for i = 1, 4 do task.wait(0.35) if not alive then return end confetti(26, top.color, 760) Kit.sound("pop", nil, 0.8 + i * 0.15) end end)
	end
	-- the crate sinks away and the prize rises out of it
	Kit.tween(view, 0.5, { Position = U(0.5, 0, 0.5, 190), Size = UDim2.fromOffset(330, 330), ImageTransparency = 0.25 })
	local show = make("Frame", { AnchorPoint = V2(0.5, 0.5), Position = U(0.5, 0, 0.5, 60), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 8, Parent = mid })
	face(prize.id, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Parent = show })
	Kit.tween(show, 0.6, { Position = U(0.5, 0, 0.5, -40), Size = UDim2.fromOffset(270, 270) }, Enum.EasingStyle.Back)

	local card = make("Frame", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, 260), Size = UDim2.fromOffset(620, 200), BackgroundTransparency = 1, ZIndex = 30, Parent = stage })
	local tag = make("TextLabel", { AnchorPoint = V2(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = top.color:Lerp(Color3.new(), 0.25), Text = top.name:upper(), Font = Kit.head, TextSize = 19, Round = 15, Line = top.color, Outline = 1.5, Parent = card })
	make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), Parent = tag })
	make("TextLabel", { Position = UDim2.fromOffset(0, 36), Size = U(1, 0, 0, 44), Font = Kit.head, TextSize = 38, Outline = 3, Text = named(prize.id, prize.n), Parent = card })
	local kind = L.look[prize.id]
	make("TextLabel", { Position = UDim2.fromOffset(0, 82), Size = U(1, 0, 0, 24), TextSize = 18, TextColor3 = col.dim, Outline = 1.5, Parent = card,
		Text = (prize.petals and "You already own it, so you get " .. prize.petals .. " petals" or kind and L.Kinds[kind.kind] .. ". Wear it from Crates, Looks" or "Sent to your bag") .. "   \u{00B7}   Chance: " .. L.percent(prize.chance) })
	local row = make("Frame", { AnchorPoint = V2(0.5, 1), Position = U(0.5, 0, 1, -8), Size = UDim2.fromOffset(500, 56), BackgroundTransparency = 1, Parent = card }, { Kit.list(Enum.FillDirection.Horizontal, 12, Enum.HorizontalAlignment.Center) })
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
	Kit.tween(card, 0.45, { Position = U(0.5, 0, 1, -20) }, Enum.EasingStyle.Back)
end

-- CRATES MENU ---------------------------------------------------------------------------
local looking = "rusty"
function Menus.crates()
	if Menus.open() == "crates" then return Menus.close() end
	if Kit.night() or opening then return end
	for _, id in L.CrateOrder do if Kit.count("crate_" .. id) > 0 then looking = id end end
	Menus.show("crates", "Loot Crates", "Earned by playing, never sold. The odds below are the exact ones the game rolls with.", function()
		local p = Kit.profile
		for _, id in L.CrateOrder do
			local c, have = L.Crates[id], Kit.count("crate_" .. id)
			Menus.tint(Menus.row("crate_" .. id, c.name .. "  x" .. have, c.desc, {
				{ text = looking == id and "Odds \u{2193}" or "Odds", w = 90, color = looking == id and col.honey or col.wood, fn = function() looking = id Menus.refresh() end },
				{ text = "Open", w = 100, off = have < 1, fn = function() R.open(id) end },
			}), c.band)
		end
		Menus.row("\u{273F}", "Looks  \u{00B7}  " .. p.petals .. " petals", "Wraps, auras, finishers and turret trims. Duplicates turn into petals, which buy any look you choose.", {
			{ text = "Looks", w = 100, color = col.berry, fn = function() Menus.looks() end },
		})
		-- the full odds for the chosen crate, straight from the table the server rolls with
		local c = L.Crates[looking]
		local function line(h, props) return make("Frame", { LayoutOrder = Menus.order(), Size = U(1, -16, 0, h), BackgroundColor3 = props.color or col.card, BackgroundTransparency = props.clear or 0, Round = 8, Parent = Menus.list }) end
		local function text(f, t, x, w, size, color, right) make("TextLabel", { Position = U(0, x, 0, 0), Size = U(w, -x - 14, 1, 0), Text = t, TextSize = size, Font = size > 18 and Kit.head or nil, TextColor3 = color, TextXAlignment = right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left, Parent = f }) end
		text(line(34, { clear = 1 }), "What's inside the " .. c.name, 6, 1, 21, col.ink)
		for i, r in L.Rarity do
			if c.odds[i] > 0 then
				local head = line(32, { color = r.color:Lerp(rgb(30, 24, 30), 0.35) })
				if r.rainbow then make("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 120, 120)), ColorSequenceKeypoint.new(0.35, rgb(255, 230, 120)), ColorSequenceKeypoint.new(0.65, rgb(120, 230, 255)), ColorSequenceKeypoint.new(1, rgb(230, 130, 255)) }), Parent = head }) end
				text(head, r.name, 14, 1, 19, col.text)
				text(head, L.percent(L.chance(looking, i)), 14, 1, 19, col.text, true)
				for _, e in L.Pool[i] do
					local f = line(24, { clear = 0.45 })
					local k = L.look[e.id]
					text(f, named(e.id, e.n) .. (k and "  (" .. L.Kinds[k.kind]:lower() .. ")" or "") .. (k and p.looks[e.id] and "  \u{2713} owned" or ""), 26, 1, 16, col.ink)
					text(f, L.percent(L.chance(looking, i, true)), 14, 1, 16, col.inkDim, true)
				end
			end
		end
		local foot = line(44, { clear = 1 })
		make("TextLabel", { Size = U(1, -20, 1, 0), Position = UDim2.fromOffset(6, 0), TextWrapped = true, TextSize = 15, TextColor3 = col.inkDim, TextXAlignment = Enum.TextXAlignment.Left, Text = "A look you already own turns into petals. Nothing changes these odds. Probabilities for single items are rounded, so the total may not equal 100%.", Parent = foot })
	end)
end

-- LOOKS -------------------------------------------------------------------------------------
function Menus.looks()
	Menus.show("looks", "Looks", "One of each kind can be worn. Looks never change damage or health.", function()
		local p = Kit.profile
		Menus.row("\u{273F}", p.petals .. " petals", "Come from duplicate looks. Spend them on any look from the crates.", { { text = "Crates", w = 100, color = col.honey, fn = function() Menus.crates() end } })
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

-- QUESTS -----------------------------------------------------------------------------------------
local function chapter()
	local p = Kit.profile
	return p and Q.Story[p.story.at], p and p.story.n or 0
end
function Menus.quests()
	if Menus.open() == "quests" then return Menus.close() end
	if Kit.night() or opening then return end
	Menus.show("quests", "Quests", "The story waits for you. Jobs are new each morning on the farm.", function()
		local p = Kit.profile
		local s, n = chapter()
		if s then
			local d = N.List[s.who]
			local ready = n >= s.n
			Menus.tint(Menus.row(d.asset, "Chapter " .. p.story.at .. ": " .. s.title, ready and "Done! Go and talk to " .. d.name .. "." or s.goal .. (s.n > 1 and "  (" .. n .. "/" .. s.n .. ")" or ""), {}), col.gold)
			local r = make("TextLabel", { LayoutOrder = Menus.order(), Size = U(1, -16, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 17, TextColor3 = col.inkDim, TextXAlignment = Enum.TextXAlignment.Left, Text = s.ask, Parent = Menus.list })
			make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingBottom = UDim.new(0, 6), Parent = r })
		else Menus.row("HEARTTREE", "The story is finished, for now", "Two trees, one root. Keep the light on.", {}) end
		local gift = Kit.player:GetAttribute("Gift")
		local step = p.daily.step % #L.Daily + 1
		local what = {}
		for _, q in L.Daily[gift and step or step] do table.insert(what, named(q[1], q[2])) end
		Menus.tint(Menus.row(Kit.itemKey(L.Daily[step][1][1] == "coins" and "sunstone" or L.Daily[step][1][1]), "Daily gift " .. step .. " of " .. #L.Daily, (gift and "Today: " or "Next time: ") .. table.concat(what, ", ") .. ". Missing a day never resets it.", {
			{ text = gift and "Collect" or "Tomorrow", w = 120, off = not gift, color = col.berry, fn = function() if Menus.ask("daily") then Menus.refresh() end end },
		}), col.heart)
		local pay = Q.jobPay(p.jobs.day)
		for i, j in p.jobs.list do
			local g = Q.Jobs[j[1]]
			if g then
				local full = j[2] >= g.n
				Menus.row(j[3] and "\u{2713}" or tostring(i), g.text, j[3] and "Paid" or j[2] .. " of " .. g.n .. ". Pays " .. pay .. " coins", { { text = j[3] and "Done" or full and "Collect" or "Not yet", w = 110, off = j[3] or not full, fn = function() Menus.ask("job", i) end } })
			end
		end
		Menus.row("crate_rusty", "Finish all three jobs", "Collect all three today for a Salvage Crate.", {})
		for _, q in P.Points do
			if Q.Notes[q.id] then
				local have = p.notes[q.id]
				Menus.row(have and "\u{270E}" or "?", have and Q.Notes[q.id][1] or "A note, somewhere in " .. q.name, have and "Found at " .. q.name or string.rep("\u{2620}", q.danger) .. "  Danger " .. q.danger .. " of 3", have and { { text = "Read", w = 90, color = col.wood, fn = function() R.note(q.id) end } } or {})
			end
		end
	end)
end

-- A found note, on parchment.
local sheet, page = Kit.board({ AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(560, 370), Round = 24, Visible = false, Active = true, ZIndex = 45, Parent = Kit.gui }, col.paper, 12)
sheet:SetAttribute("Solid", true)
local noteHead = make("TextLabel", { Position = UDim2.fromOffset(24, 14), Size = U(1, -48, 0, 34), Font = Kit.head, TextSize = 24, TextColor3 = rgb(160, 86, 28), Parent = page })
local noteText = make("TextLabel", { Position = UDim2.fromOffset(28, 56), Size = U(1, -56, 1, -124), Font = Enum.Font.PatrickHand, TextSize = 25, TextColor3 = col.ink, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextXAlignment = Enum.TextXAlignment.Left, Parent = page })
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
	local b, inside = Kit.board({ AnchorPoint = V2(0, 0.5), Position = U(0, -340, 0.6, 0), Size = UDim2.fromOffset(310, 232), ZIndex = 35, Parent = Kit.gui })
	make("UIScale", { Scale = 0.86, Parent = b })
	make("TextLabel", { Position = UDim2.fromOffset(18, 10), Size = U(1, -36, 0, 30), Font = Kit.head, TextSize = 23, TextColor3 = t.won and col.gold or col.bad, TextXAlignment = Enum.TextXAlignment.Left, Text = "Night " .. t.day .. (t.won and " survived" or " lost"), Parent = inside })
	local lines = { { "Zombies", t.kills }, { "Headshots", t.heads }, { "Coins from kills", t.coins }, { "Night bonus", t.reward }, { "Crates", t.won and "+1 Salvage" or "None" } }
	for i, q in lines do
		make("TextLabel", { Position = UDim2.fromOffset(18, 16 + i * 32), Size = U(1, -36, 0, 28), TextSize = 19, TextColor3 = col.dim, TextXAlignment = Enum.TextXAlignment.Left, Text = q[1], Parent = inside })
		local v = make("TextLabel", { Position = UDim2.fromOffset(18, 16 + i * 32), Size = U(1, -36, 0, 28), Font = Kit.head, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right, Text = "", Parent = inside })
		task.delay(0.6 + i * 0.28, function() v.Text = tostring(q[2]) Kit.sound("click", nil, 0.8 + i * 0.12) end)
	end
	Kit.tween(b, 0.5, { Position = U(0, 14, 0.6, 0) }, Enum.EasingStyle.Back)
	task.delay(10, function() Kit.tween(b, 0.4, { Position = U(0, -340, 0.6, 0) }).Completed:Once(function() b:Destroy() end) end)
end

-- WHERE TO GO --------------------------------------------------------------------------------------
-- The story's next stop: a place with a note, or a townsperson to talk to.
local function goal(): (Vector3?, string?, string?)
	local s, n = chapter()
	if not s then return nil end
	if n >= s.n then
		for _, r in workspace.Npcs:GetChildren() do if r:GetAttribute("Npc") == s.who then return r.Position, "Talk to " .. N.List[s.who].name, "npc" end end
		return nil, "Talk to " .. N.List[s.who].name
	end
	if s.what == "note" then
		for _, q in P.Points do if q.id == s.detail then return Vector3.new(q.x, 20, q.z), s.goal, "place" end end
	end
	return nil, s.goal .. (s.n > 1 and "  (" .. n .. "/" .. s.n .. ")" or "")
end
local ARROWS = { "\u{2191}", "\u{2197}", "\u{2192}", "\u{2198}", "\u{2193}", "\u{2199}", "\u{2190}", "\u{2196}" }
function Hud.story(): string
	local s = chapter()
	if not s then return "" end
	local at, text = goal()
	local root = Kit.player.Character and Kit.player.Character:FindFirstChild("HumanoidRootPart")
	if at and root then
		local to = workspace.CurrentCamera.CFrame:VectorToObjectSpace((at - root.Position) * Vector3.new(1, 0, 1))
		local far = ((at - root.Position) * Vector3.new(1, 0, 1)).Magnitude
		text ..= string.format("  %s %dm", ARROWS[math.floor(math.deg(math.atan2(to.X, -to.Z)) / 45 + 0.5) % 8 + 1], far / 3)
	end
	return '<font color="rgb(176,100,30)"><b>' .. s.title .. "</b></font>\n" .. text
end

function R.start()
	local push = {}
	R.push = push
	function push.Note(id) R.note(id) end
	function push.Report(t) task.delay(4.4, R.report, t) end
	function push.Found(id)
		Hud.banner(L.Crates[id].name .. "!", "Press K to open it by day", L.Crates[id].band, 2.4)
		Kit.sound("coin", nil, 0.8)
	end
	-- news waits until the note has been read
	local function read() local t = os.clock() while sheet.Visible and os.clock() - t < 60 do task.wait(0.2) end end
	function push.Step(title, sub) read() Hud.banner(title, sub, col.good, 3) Kit.sound("coin", nil, 0.65) end
	function push.Chapter(title, reward, nextAt)
		read()
		Hud.banner(title, "Chapter complete: " .. reward, col.gold, 4.5)
		Kit.sound("bell", nil, 1.6)
		local s = Q.Story[nextAt]
		if s then task.delay(5.5, function() Hud.banner(s.title, s.goal, rgb(240, 206, 140), 4) end) end
	end
	function push.Cleared(name) Hud.banner(name .. " is clear", "They'll be back tomorrow. So will the loot", col.good, 3.4) Kit.sound("bell", nil, 1.8) end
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
		local b = Kit.gui:FindFirstChild(name)
		return b and make("TextLabel", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 0, BackgroundColor3 = col.bad, Font = Kit.head, TextSize = 18, Round = 15, Line = col.text, ZIndex = 4, Visible = false, Parent = b })
	end
	local crateDot, questDot = dot("Crates"), dot("Quests")
	function R.refresh()
		local p = Kit.profile
		if not p then return end
		local n = 0
		for _, id in L.CrateOrder do n += Kit.count("crate_" .. id) end
		local q = Kit.player:GetAttribute("Gift") and 1 or 0
		for _, j in p.jobs.list do if not j[3] and Q.Jobs[j[1]] and j[2] >= Q.Jobs[j[1]].n then q += 1 end end
		if crateDot then crateDot.Text, crateDot.Visible = tostring(n), n > 0 end
		if questDot then questDot.Text, questDot.Visible = tostring(q), q > 0 end
	end
	Kit.player:GetAttributeChangedSignal("Gift"):Connect(R.refresh)
	Kit.State:GetAttributeChangedSignal("Phase"):Connect(function() if Kit.night() and R.finish and opening then R.finish() end if Kit.night() then sheet.Visible = false end end)
	Kit.Inputs.Common.Quests.Pressed:Connect(function() Menus.quests() end)
	Kit.Inputs.Common.Crates.Pressed:Connect(function() Menus.crates() end)
	Kit.Inputs.Common.Shop.Pressed:Connect(function() Menus.robux() end)
end
Menus.extra = {
	{ "Quests", "J", col.leaf:Lerp(col.wood, 0.25), function() Menus.quests() end },
	{ "Crates", "K", col.berry, function() Menus.crates() end },
	{ "Shop", "L", rgb(92, 122, 190), function() Menus.robux() end },
}
return R
