-- Townsfolk, friendship, shops, daily orders and the farm's service points.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local N = require(RS.Shared.Npcs)
local Data = require(script.Parent.Data)
local Ledger = require(script.Parent.Ledger)
local Scav = require(game:GetService("ReplicatedStorage").Shared.Scav)
local Farm = require(script.Parent.Farm)
local Z = require(script.Parent.Zombies)
local T = require(script.Parent.Turrets)
local W = require(script.Parent.Combat)
local Box = require(script.Parent.Box)
local State = RS.State
local Net = RS.Net

local Town = { roots = {}, order = {} }
local folder = workspace:WaitForChild("Npcs")
local Folk = require(script.Parent.Folk)

local function day() return State:GetAttribute("Day") end
local function hearts(plr, id) return C.hearts(Data.get(plr).friends[id]) end

local function befriend(plr, id, n)
	local p = Data.get(plr)
	local before = hearts(plr, id)
	p.friends[id] = math.clamp((p.friends[id] or 0) + n, 0, C.PointsPerHeart * C.MaxHearts)
	local after = hearts(plr, id)
	Data.touch(plr)
	if after > before then
		Data.toast(plr, N.List[id].name .. " likes you more. Hearts: " .. after, "heart")
		for need, r in N.List[id].reward do
			local key = id .. need
			if after >= need and not p.rewards[key] then
				p.rewards[key] = true
				Data.give(plr, r[1], r[2])
				Data.toast(plr, N.List[id].name .. " gave you " .. r[2] .. " " .. C.itemName(r[1]), "heart")
			end
		end
	end
end

Town.befriend = befriend
local function near(plr, id)
	local root, char = Town.roots[id], plr.Character
	return State:GetAttribute("Phase") == "Day" and root and char and (char:GetPivot().Position - root.Position).Magnitude < 24
end

function Town.onTalk(_plr, _id: string): string? return nil end -- set by Rewards: the story comes first
function Town.setup()
	for id, d in N.List do
		local root = Instance.new("Part")
		root.Name = id
		root.Size, root.Transparency, root.Anchored = Vector3.new(2, 2, 2), 1, true
		root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
		root:SetAttribute("Npc", id)
		root.CFrame = CFrame.lookAlong(d.home, d.face)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = d.guide and "Ask for a tip" or "Talk", d.name
		prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 12, false
		prompt.Parent = root
		prompt.Triggered:Connect(function(plr)
			local p = Data.get(plr)
			if not p or State:GetAttribute("Phase") ~= "Day" then return end
			-- the first meeting is an introduction
			local line = not d.guide and p.talked[id] == nil and d.hello or Town.onTalk(plr, id) or d.guide and N.Tips[math.random(#N.Tips)] or N.lineFor(id, hearts(plr, id), day())
			if not d.guide and p.talked[id] ~= day() then
				p.talked[id] = day()
				befriend(plr, id, C.TalkPoints)
			end
			Net.Push:FireClient(plr, "Talk", id, line)
		end)
		root.Parent = folder
		Town.roots[id] = root
	end
	Folk.start(Town.roots)
end

-- Everyone with a shop, and the people in the streets, are moved by Server.Folk. Only the guide is left here.
function Town.tick(dt)
	Folk.tick(dt, State:GetAttribute("Hour"))
	for id, root in Town.roots do
		local d = N.List[id]
		if d.at then continue end
		local goal = (os.clock() + #id * 7) % 46 > 34 and d.stroll or d.home
		local to = (goal - root.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude > 0.6 then
			root.CFrame = CFrame.lookAlong(root.Position + to.Unit * math.min(5 * dt, to.Magnitude), to.Unit)
		else
			root.CFrame = CFrame.lookAlong(root.Position, d.face)
		end
	end
end

function Town.special(): (string?, number?, number?) return nil end -- set by Events
function Town.newDay(saved)
	Folk.reset()
	if saved and C.Crops[saved.item or ""] then
		Town.order = { item = saved.item, count = saved.count, coins = saved.coins, done = saved.done or {}, big = saved.big }
		State:SetAttribute("OrderItem", saved.item)
		State:SetAttribute("OrderCount", saved.count)
		State:SetAttribute("OrderCoins", saved.coins)
		return
	end
	-- a food shortage asks for a big load instead
	local big, count, pay = Town.special()
	if big then
		Town.order = { item = big, count = count, coins = pay, done = {}, big = true }
		State:SetAttribute("OrderItem", big)
		State:SetAttribute("OrderCount", count)
		State:SetAttribute("OrderCoins", pay)
		return
	end
	local pool = {}
	-- only crops there has been time to grow
	for i, id in C.CropOrder do if i <= 2 or C.Crops[id].days < day() then table.insert(pool, id) end end
	local item = pool[math.random(#pool)]
	local n = math.random(4, 8)
	Town.order = { item = item, count = n, coins = math.floor(C.Crops[item].sell * n * 2), done = {} }
	State:SetAttribute("OrderItem", item)
	State:SetAttribute("OrderCount", n)
	State:SetAttribute("OrderCoins", Town.order.coins)
end

local calls = {}

-- amounts come from the client, so reject NaN, infinity and fractions
local function whole(v)
	v = tonumber(v) or 1
	return v == v and math.clamp(math.floor(v), 1, 999) or 1
end

function calls.gift(plr, id, item)
	if type(id) ~= "string" or not N.List[id] or N.List[id].guide or not near(plr, id) then return false end
	if type(item) ~= "string" or not C.sellPrice(item) then return false, "They can't use that" end
	local p = Data.get(plr)
	if p.gifted[id] == day() then return false, "You already gave a gift today" end
	if not Data.take(plr, item, 1) then return false, "You don't have one" end
	p.gifted[id] = day()
	local taste = N.taste(id, item)
	befriend(plr, id, C.GiftPoints[taste])
	Data.note(plr, "gift", id)
	return true, ({ love = "I love this! How did you know?", like = "Oh, how kind. Thank you!", neutral = "Thank you. I'll find a use for it.", dislike = "Oh. You shouldn't have. Really." })[taste], taste
end

function calls.buy(plr, id, item, amount)
	local shop = N.List[id] and N.List[id].shop
	if not shop or not near(plr, id) or type(item) ~= "string" then return false end
	local h, p = hearts(plr, id), Data.get(plr)
	if shop == "seeds" then
		local d = C.Crops[item]
		if not d then return false end
		if h < d.hearts then return false, "Needs " .. d.hearts .. " hearts" end
		local n = math.min(whole(amount), 50)
		if not Data.spend(plr, C.seedPrice(item, h) * n, "seeds") then return false, "Not enough coins" end
		Data.give(plr, "seed_" .. item, n)
		return true, "+" .. n .. " " .. d.name .. " Seeds"
	elseif shop == "weapons" then
		local d = C.Weapons[item]
		if not d then return false end
		local level = p.weapons[item]
		if level then
			local cost = C.WeaponUpgradeCost[level + 1]
			if not cost then return false, "Fully upgraded" end
			if not Data.spend(plr, C.price(cost, h), "weapon upgrades") then return false, "Not enough coins" end
			p.weapons[item] = level + 1
			Data.touch(plr)
			return true, d.name .. " is now level " .. level + 1
		end
		if p.run and p.run.weapon == item then
			local cost, from = C.unlockWeapon(item)
			if State:GetAttribute("Day") < from then return false, "Bram has it ready once the first boss is beaten" end
			if not Data.spend(plr, C.price(cost, h), "unlocked weapon") then return false, "Not enough coins" end
			W.grant(plr, item)
			return true, d.name .. " is yours for this run. Put it in your loadout with I"
		end
		return false, "Bram only upgrades weapons. New ones come from crates and the mystery box"
	elseif shop == "decor" then
		local d = C.Decor[item]
		if not d then return false end
		if not Data.spend(plr, C.price(d.price, h), "decor") then return false, "Not enough coins" end
		Data.give(plr, "decor_" .. item, 1)
		return true, "+1 " .. d.name .. ". It is in your inventory, under Decor"
	elseif shop == "tonics" then
		local d = C.Perks[item]
		if not d then return false end
		if p.perks[item] then return false, "You already drank that one" end
		if not Data.spend(plr, C.price(d.price, h), "tonics") then return false, "Not enough coins" end
		p.perks[item] = true
		Data.touch(plr)
		Town.applyPerks(plr)
		return true, d.desc
	elseif shop == "tree" then
		local level = State:GetAttribute("TreeLevel")
		local cost = C.Tree.upgradeCost[level]
		if not cost then return false, "The tree is in full bloom" end
		if not Data.spend(plr, C.price(cost, h), "tree") then return false, "Not enough coins" end
		State:SetAttribute("TreeLevel", level + 1)
		State:SetAttribute("TreeMax", Z.treeMax())
		Z.healTree(1e6)
		T.refresh()
		return true, "The Heart Tree grew to level " .. level + 1
	end
	return false
end

function calls.order(plr)
	local o = Town.order
	if not near(plr, "pell") then return false end
	if o.done[tostring(plr.UserId)] then return false, "Already delivered today" end
	if not Data.take(plr, o.item, o.count) then return false, "Needs " .. o.count .. " " .. C.Crops[o.item].name end
	o.done[tostring(plr.UserId)] = true
	Data.coins(plr, o.coins, "Pell's order")
	Data.note(plr, "order")
	for _, id in N.Order do befriend(plr, id, id == "pell" and 50 or 10) end
	return true, "Delicious! +" .. o.coins .. " coins"
end

local function nearPart(plr, part)
	return plr.Character and (plr.Character:GetPivot().Position - part.Position).Magnitude < 22
end
local spots = workspace.Farm.Spots

function calls.sell(plr, item, amount)
	local town = spots:FindFirstChild("Market") ~= nil and nearPart(plr, spots.Market)
	if not town and not nearPart(plr, spots.Bin) then return false end
	local price = type(item) == "string" and C.sellPrice(item, town)
	if not price then return false end
	local n = math.min(whole(amount), Data.count(plr, item))
	if n < 1 or not Data.take(plr, item, n) then return false, "None left" end
	Data.coins(plr, price * n, C.Crops[item] and "crops sold" or "wild plants sold")
	Data.note(plr, "sell", item, price * n)
	return true, "+" .. price * n .. " coins"
end

function calls.feed(plr, item, amount)
	local at = plr.Character and plr.Character:GetPivot().Position * Vector3.new(1, 0, 1)
	if not at or at.Magnitude > 96 or at.Magnitude < 1 then return false end
	local price = type(item) == "string" and C.sellPrice(item)
	if not price then return false end
	if State:GetAttribute("Sun") >= C.Tree.pulseNeed and State:GetAttribute("TreeHP") >= Z.treeMax() then return false, "The tree is full of light" end
	local n = math.min(whole(amount), Data.count(plr, item))
	if n < 1 or not Data.take(plr, item, n) then return false, "None left" end
	Z.healTree(price * n * C.Tree.feedHeal)
	Z.addSun(price * n * C.Tree.feedSun)
	Net.Fx:FireAllClients("LevelUp", at.Unit * 71 + Vector3.new(0, 3, 0))
	return true, "The tree drinks it in"
end

-- Mixing two different crops, with an Essence or without. The same picks always give the same turret.
-- Only while building at night. By day the cauldron shows what a pair would become.
function calls.mix(plr, body, shot, essence)
	if not C.canBuild() then return false, State:GetAttribute("Phase") == "Day" and "Turrets are mixed at night, from " .. C.clock(C.DuskHour) or "The cauldron is locked while a wave is on" end
	local p = Data.get(plr)
	if not p or type(body) ~= "string" or type(shot) ~= "string" or not C.Turrets[body] or not C.Turrets[shot] then return false end
	if essence ~= nil and (type(essence) ~= "string" or not C.RareSeeds[essence]) then return false end
	if body == shot then return false, "Pick two different crops" end
	local a, b, coins = C.mixCost(body, shot)
	if Data.count(plr, body) < a or Data.count(plr, shot) < b then return false, "Needs " .. a .. " " .. C.Crops[body].name .. " and " .. b .. " " .. C.Crops[shot].name end
	if essence and Data.count(plr, "rare_" .. essence) < 1 then return false, "You don't have that Essence" end
	if not Data.spend(plr, coins, "mixing") then return false, "Needs " .. coins .. " coins" end
	Data.take(plr, body, a)
	Data.take(plr, shot, b)
	if essence then Data.take(plr, "rare_" .. essence, 1) end
	local id = C.crossId(body, shot, essence)
	Data.give(plr, id, 1)
	local bonus = essence and C.wildBonus(math.random(1, 10000)) or nil
	if bonus then Data.give(plr, bonus, 1) end
	Ledger.did(plr, "mix", id)
	Data.note(plr, "mix")
	if bonus then Data.toast(nil, plr.DisplayName .. " got a " .. C.turret(bonus).name .. " from the cauldron!", "gold") end
	return true, id, bonus
end

-- The rare turret this player unlocked for the run, grown from crops and coins
function calls.rare(plr)
	local p = Data.get(plr)
	local id = p and p.run and p.run.turret
	if not id then return false end
	if not C.canBuild() then return false, "Turrets are built at night, from " .. C.clock(C.DuskHour) end
	local d = C.turret(id)
	local need, coins, from = C.unlockTurret(id, p.run.built)
	if State:GetAttribute("Day") < from then return false, "It can be built once the first boss is beaten" end
	if Data.count(plr, d.crop) < need then return false, "Needs " .. need .. " " .. C.Crops[d.crop].name end
	if not Data.spend(plr, coins, "rare turrets") then return false, "Needs " .. coins .. " coins" end
	Data.take(plr, d.crop, need)
	p.run.built = (p.run.built or 0) + 1
	Data.give(plr, id, 1)
	Ledger.did(plr, "rare turret", id)
	return true, d.name .. " is ready to place"
end

-- Expanding and restyling the house. Wren's friendship makes it cheaper.
function calls.house(plr, action, value)
	if State:GetAttribute("Phase") ~= "Day" or not nearPart(plr, workspace.Farm.House.Level1.Desk) then return false end
	local h, level = hearts(plr, "wren"), State:GetAttribute("HouseLevel")
	if action == "expand" then
		local cost = C.House.costs[level]
		if not cost then return false, "Your house is as grand as it gets" end
		if not Data.spend(plr, C.price(cost, h), "house") then return false, "Not enough coins" end
		Farm.setHouse(level + 1, nil, nil, plr)
		Data.toast(nil, C.House.names[level + 1] .. " built!", "good")
		return true
	end
	local list = action == "wall" and C.House.walls or action == "floor" and C.House.floors
	if not list or type(value) ~= "number" or not list[value] then return false end
	if State:GetAttribute(action == "wall" and "HouseWall" or "HouseFloor") == value then return false end
	if list[value].shop and not Data.get(plr).bought[list[value].shop] then return false, "That comes with the Starlit Home pack" end
	if not Data.spend(plr, C.price(C.House.styleCost, h), "house") then return false, "Not enough coins" end
	Farm.setHouse(level, action == "wall" and value or nil, action == "floor" and value or nil)
	return true, list[value].name .. " it is"
end

-- The salvage workshop in the shed. Projects belong to the whole farm.
function calls.shed(plr, action, id)
	if State:GetAttribute("Phase") ~= "Day" or not nearPart(plr, spots.Shed) then return false end
	if action == "melt" then
		local n = math.min(5, Data.count(plr, "scrap"))
		if n < 1 or not Data.take(plr, "scrap", n) then return false, "No scrap left" end
		Data.coins(plr, n * C.scrapPrice(), "scrap sold")
		return true
	end
	local d = action == "build" and type(id) == "string" and C.Shed[id]
	if not d then return false end
	local level = State:GetAttribute("Shed_" .. id) or 0
	local cost = C.shedCost(id, level)
	if not cost then return false, "This project is finished" end
	if Data.count(plr, "scrap") < cost.scrap then return false, "Not enough scrap. Strip the wrecks along the roads" end
	if not Data.take(plr, "scrap", cost.scrap) then return false end
	State:SetAttribute("Shed_" .. id, level + 1)
	if Town.onShed then Town.onShed(id) end
	Data.toast(nil, d.name .. " level " .. level + 1 .. " built!", "good")
	return true
end

Town.calls = calls

function Town.applyPerks(plr)
	local p, char = Data.get(plr), plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not p or not hum then return end
	local max = 100
	for id, d in C.Perks do if d.health and p.perks[id] then max += d.health end end
	if plr:GetAttribute("Bandaged") then max += Scav.Bandage end
	if hum.MaxHealth ~= max then hum.MaxHealth = max hum.Health = max end
end

local function prompt(part, action, object, hold, fn)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText, p.HoldDuration = action, object, hold
	p.MaxActivationDistance, p.RequiresLineOfSight = part:GetAttribute("Reach") or 11, false
	p.Parent = part
	p.Triggered:Connect(fn)
	return p
end

function Town.setupSpots()
	-- the blocked doorways in the house open the plans for the room behind them
	for i = 2, 3 do
		local cap = workspace.Farm.House:FindFirstChild("Cap" .. i)
		local plaque = cap and cap:FindFirstChild("Plaque")
		if plaque then
			local q = Instance.new("ProximityPrompt")
			q.ActionText, q.ObjectText = "Build this room", C.House.names[i]
			q.MaxActivationDistance, q.RequiresLineOfSight, q.Parent = 11, false, plaque
			q.Triggered:Connect(function(plr) Net.Push:FireClient(plr, "Open", "house") end)
		end
	end
	prompt(spots.Bin, "Sell", "Shipping Bin", 0, function(plr) Net.Push:FireClient(plr, "Open", "sell") end)
	if spots:FindFirstChild("Market") then prompt(spots.Market, "Sell your crops", "Town Market", 0, function(plr) Net.Push:FireClient(plr, "Open", "market") end) end
	prompt(workspace.Farm.House.Level1.Desk, "Plan your house", "Drafting Desk", 0, function(plr) Net.Push:FireClient(plr, "Open", "house") end)
	prompt(spots.Mixer, "Plan a mix for tonight", "Cauldron", 0, function(plr)
		if State:GetAttribute("Phase") == "Day" then Net.Push:FireClient(plr, "Open", "mix") else Data.toast(plr, "Mix from the build panel (B)", "bad") end
	end)
	-- the Heart Tree itself, from any side of its planter
	for _, spot in spots:GetChildren() do
		if spot.Name:sub(1, 4) == "Tree" then
			local tree = prompt(spot, "Offer crops", "Heart Tree", 0, function(plr)
				if not C.calm() then
					local ok, why = Z.pulse(plr)
					if not ok then Data.toast(plr, why, "bad") end
				else
					Net.Push:FireClient(plr, "Open", "feed")
				end
			end)
			for _, name in { "Phase", "Building" } do State:GetAttributeChangedSignal(name):Connect(function() tree.ActionText = C.calm() and "Offer crops" or "Release Sunburst (burns all zombies)" end) end
		end
	end
	prompt(spots.Shed, "Use the workshop", "Salvage Workshop", 0, function(plr) Net.Push:FireClient(plr, "Open", "shed") end)
	prompt(spots.Ammo, "Refill ammo (" .. C.AmmoCost .. "c)", "Ammo Barrel", 0.3, function(plr)
		if Data.spend(plr, C.AmmoCost, "ammo") then W.refill(plr) Data.toast(plr, "Ammo refilled", "good")
		else Data.toast(plr, "Not enough coins", "bad") end
	end)
	Box.setup(prompt)
	for i, f in C.Fields do
		if f.cost > 0 then
			local p = prompt(spots["Field" .. i], "Clear the field (" .. f.cost .. "c)", "Overgrown Field", 1, function(plr)
				if Farm.open[i] then return end
				if not Data.spend(plr, f.cost, "fields") then return Data.toast(plr, "Not enough coins", "bad") end
				Farm.openField(i)
				Ledger.did(plr, "field")
				Data.toast(nil, "A new field is ready to farm!", "good")
			end)
			p.Enabled = not Farm.open[i]
			State:GetAttributeChangedSignal("Field" .. i):Connect(function() p.Enabled = false end)
		end
	end
end

return Town
