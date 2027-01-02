-- Fields, crops, the house, forage and treasure chests.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Ev = require(game:GetService("ReplicatedStorage").Shared.Events)
local Ledger = require(script.Parent.Ledger)
local Assets = RS.Assets
local State = RS.State
local Net = RS.Net

local Farm = { plots = {}, open = {} } -- open: which of Config.Fields can be farmed
local folder = workspace:WaitForChild("Farm")
local plotFolder = Instance.new("Folder")
plotFolder.Name = "Plots"
plotFolder.Parent = folder


local WILD = Color3.fromRGB(158, 124, 82)
local DRY = Color3.fromRGB(116, 78, 50)
local WET = Color3.fromRGB(66, 43, 30)

function Farm.anchor(model: Model, collide: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = collide
		end
	end
end

local function paint(p)
	p.part.Color = p.state == "wild" and WILD or (p.wet and WET or DRY)
	p.part.Material = p.state == "wild" and Enum.Material.Ground or Enum.Material.Mud
	p.part:SetAttribute("State", p.state)
	p.part:SetAttribute("Wet", p.wet)
	p.part:SetAttribute("Crop", p.crop)
	p.part:SetAttribute("Ripe", p.crop ~= nil and p.stage >= 3)
	p.part:SetAttribute("Left", p.crop and math.max(1, math.ceil(C.Crops[p.crop].days - p.grow)) or nil)
	p.part:SetAttribute("Quick", p.crop and p.quick or nil)
end

local function drawPlant(p)
	if p.model then p.model:Destroy() p.model = nil end
	if not p.crop then return end
	local m = Assets["C_" .. p.crop:upper()]:Clone()
	m:ScaleTo(m:GetScale() * ({ [0] = 0.3, 0.56, 0.95, 1.35 })[p.stage])
	Farm.anchor(m, false)
	local _, size = m:GetBoundingBox()
	m:PivotTo(CFrame.new(p.part.Position + Vector3.new(0, 0.2 + size.Y / 2, 0)) * CFrame.Angles(0, p.yaw, 0))
	m.Name = "Plant"
	m.Parent = p.part
	p.model = m
end

local function makePlot(field, col, row)
	local part = Instance.new("Part")
	part.Name = C.Fields[field].key .. "_" .. C.Fields[field].from + col .. "_" .. row
	part.Anchored = true
	part.Size = Vector3.new(C.TileSize - 0.6, 0.6, C.TileSize - 0.6)
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Position = C.tilePos(field, col, row) + Vector3.new(0, 0.2, 0)
	part.Parent = plotFolder
	local p = { part = part, state = "wild", wet = false, crop = nil, stage = 0, grow = 0, yaw = math.random() * 6.28 }
	Farm.plots[part.Name] = p
	paint(p)
end

function Farm.openField(i: number)
	if Farm.open[i] then return end
	Farm.open[i] = true
	State:SetAttribute("Field" .. i, true)
	for c = 1, C.Fields[i].cols do for r = 1, C.fieldRows() do makePlot(i, c, r) end end
	local weeds = folder:FindFirstChild("Weeds" .. i)
	if weeds then weeds:Destroy() end
end
-- a farm from before the four fields keeps every plot it had
local function oldRows()
	State:SetAttribute("FieldRows", C.OldRows)
	for i in Farm.open do
		for c = 1, C.Fields[i].cols do for r = C.Fields[i].rows + 1, C.OldRows do makePlot(i, c, r) end end
	end
end

-- One contextual action per click: till, plant, water or harvest.
function Farm.interact(plr, name: string, seed: string?)
	if State:GetAttribute("Phase") ~= "Day" then return false, "The soil sleeps at night" end
	local p = type(name) == "string" and Farm.plots[name]
	local char = plr.Character
	if not p or not char then return false end
	if (char:GetPivot().Position - p.part.Position).Magnitude > 26 then return false, "Too far away" end
	if p.state == "wild" then
		p.state = "tilled"
		p.wet = Ev.wet()
		paint(p)
		return true, "till"
	end
	if not p.crop then
		local crop = type(seed) == "string" and C.Crops[seed] and seed
		if not crop then return false, "Pick a seed first" end
		if not Data.take(plr, "seed_" .. crop, 1) then return false, "No " .. C.Crops[crop].name .. " seeds left" end
		Ledger.did(plr, "plant", crop)
		p.crop, p.stage, p.grow = crop, 0, 0
		p.quick = C.Crops[crop].days <= 1 and C.learning(Data.get(plr))
		drawPlant(p)
		paint(p)
		return true, "plant"
	end
	if p.stage >= 3 then
		local prof = Data.get(plr)
		local n = C.Crops[p.crop].yield + (prof.perks.greenthumb and 1 or 0)
		Data.give(plr, p.crop, n)
		Net.Push:FireClient(plr, "Gain", p.crop, n, p.part.Position)
		if math.random() < C.rareChance(p.crop) then
			Data.give(plr, "rare_" .. p.crop, 1)
			Net.Push:FireClient(plr, "Rare", p.crop, p.part.Position)
			for _, other in game:GetService("Players"):GetPlayers() do
				if other ~= plr then Data.toast(other, plr.DisplayName .. " found " .. C.RareSeeds[p.crop].name .. "!", "gold") end
			end
		end
		Data.note(plr, "harvest", p.crop)
		Ledger.did(plr, "harvest", p.crop)
		p.crop, p.stage, p.grow, p.wet = nil, 0, 0, false
		drawPlant(p)
		paint(p)
		return true, "harvest"
	end
	if not p.wet then
		p.wet = true
		if p.warm then p.twice = true end -- watered again after the heat dried it: it grows for two nights
		paint(p)
		Data.note(plr, "water", p.crop)
		return true, "water"
	end
	if p.quick then return false, "Watered. These first ones ripen in a few seconds" end
	local left = C.Crops[p.crop].days - p.grow
	return false, left <= 1 and "Watered for today. It is ripe tomorrow morning" or "Watered for today. Water it again tomorrow"
end

function Farm.tick(dt)
	local rain = Ev.wet()
	for _, p in Farm.plots do
		if p.crop and p.stage < 3 then
			if rain and not p.wet then p.wet = true paint(p) end
			-- only a new player's first crops grow while you watch
			if p.wet and p.quick then
				p.grow += dt / C.HourSeconds / C.FirstDay.quick
				local stage = math.min(3, math.floor(p.grow * 3 + 1e-4))
				if stage > p.stage then
					p.stage = stage
					drawPlant(p)
					paint(p)
				end
			end
		end
	end
end

-- A heatwave dries every field in the afternoon. The first watering still counts. Returns how many crops went dry.
function Farm.heat(): number
	local n = 0
	for _, p in Farm.plots do
		if p.crop and p.stage < 3 and p.wet and not p.quick then
			p.wet, p.warm = false, true
			paint(p)
			n += 1
		end
	end
	return n
end

-- Every dawn, crops that were watered grow by a day. The rest wait. Returns how many are ripe.
function Farm.dawn(): number
	local ripe = 0
	for _, p in Farm.plots do
		if p.crop and p.stage < 3 then
			if p.wet or p.warm then
				p.grow = math.floor(p.grow + 1e-4) + (p.twice and 2 or 1)
				p.stage = math.clamp(math.floor(p.grow / (p.quick and 1 or C.Crops[p.crop].days) * 3 + 1e-4), 1, 3)
				p.wet = p.stage < 3 and math.random() < C.shed("pipes")
				drawPlant(p)
			end
			paint(p)
		end
		p.warm, p.twice = nil, nil
		if p.crop and p.stage >= 3 then ripe += 1 end
	end
	return ripe
end

function Farm.wither(share: number)
	local lost = 0
	for _, p in Farm.plots do
		if p.crop and math.random() < share then
			p.crop, p.stage, p.grow, p.wet = nil, 0, 0, false
			drawPlant(p)
			paint(p)
			lost += 1
		end
	end
	return lost
end

-- Beds skip the day. Main sets Farm.onSleep.
function Farm.onSleep(_plr) end
function Farm.askSleep(_plr) end
function Farm.bedPrompt(part, name)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText, p.HoldDuration = "Sleep", name, 0.3
	p.MaxActivationDistance, p.RequiresLineOfSight = 10, false
	p.Parent = part
	p.Triggered:Connect(function(plr) Farm.askSleep(plr) end)
end

-- Wrecks: each one can be stripped for scrap once a day.
local wrecks = {}
local stripped, left = {}, {} -- today's stripped wrecks, and the wild plants still standing: { spot = kind }
function Farm.today(t)
	t.wrecks, t.wild = {}, {}
	for i in stripped do table.insert(t.wrecks, i) end
	for i in left do table.insert(t.wild, i) end
end
function Farm.setupWrecks()
	for _, m in workspace.Map:GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("Wreck") then
			local p = Instance.new("ProximityPrompt")
			p.ActionText, p.ObjectText, p.HoldDuration = "Strip for scrap", m:GetAttribute("Wreck"), 1.2
			p.MaxActivationDistance, p.RequiresLineOfSight = 14, false
			p.Parent = m.PrimaryPart
			local index = #wrecks + 1
			p.Triggered:Connect(function(plr)
				if not p.Enabled or not Data.get(plr) then return end
				p.Enabled = false
				stripped[index] = true
				local n = math.random(C.Scrap.least, C.Scrap.most)
				Data.give(plr, "scrap", n)
				Net.Push:FireClient(plr, "Gain", "scrap", n, m.PrimaryPart.Position + Vector3.new(0, 3, 0))
				Data.note(plr, "scrap")
				Net.Fx:FireAllClients("Plank", m.PrimaryPart.Position)
			end)
			table.insert(wrecks, p)
		end
	end
end
function Farm.resetWrecks(done)
	table.clear(stripped)
	for _, i in done or {} do stripped[i] = true end
	for i, p in wrecks do p.Enabled = not stripped[i] end
end

-- What a player built goes back to them, or to the host when they aren't here
function Farm.keeper(owner: number?, plr)
	local o = owner and game:GetService("Players"):GetPlayerByUserId(owner)
	return o and Data.get(o) and o or Data.host and Data.get(Data.host) and Data.host or plr
end

-- The house: a plain building with a few pieces in it. Nothing in it can be bought or moved. Its bed skips the day ------------
local house = folder:WaitForChild("House")
function Farm.furnish()
	if Farm.bed then return end
	for _, d in { { "BED", 24, 19, 0 }, { "RUG", 0, 0, 0 }, { "TABLE", -14, 8, 0 }, { "CHAIR", -14, 4.4, 180 }, { "CHAIR", -14, 11.6, 0 }, { "FLOORLAMP", 28, -21, 0 }, { "BOOKSHELF", 10, 24.5, 0 }, { "HOUSEPLANT", -28, 22, 0 } } do
		local m = Assets["D_" .. d[1]]:Clone()
		Farm.anchor(m, d[1] ~= "RUG")
		local _, size = m:GetBoundingBox()
		m:PivotTo(C.HouseAt * CFrame.new(d[2], 1 + size.Y / 2, d[3]) * CFrame.Angles(0, math.rad(d[4]), 0))
		m.Parent = house
		if d[1] == "BED" then
			Farm.bed = m
			Farm.bedPrompt(m:FindFirstChildWhichIsA("BasePart", true), "Your Bed")
		end
	end
end

-- Forage: respawns at marked spots every morning --------------------------
local wild = Instance.new("Folder")
wild.Name = "Forage"
wild.Parent = workspace
function Farm.spawnForage(saved)
	wild:ClearAllChildren()
	table.clear(left)
	local old = saved and {}
	for _, i in saved or {} do old[i] = true end
	local spots = workspace.Map.ForageSpots:GetChildren()
	for i, s in spots do
		if old and old[i] or not old and math.random() < 0.75 then
			left[i] = true
			local id = s:GetAttribute("Kind")
			local m = Assets["F_" .. id:upper()]:Clone()
			Farm.anchor(m, false)
			local _, size = m:GetBoundingBox()
			m:PivotTo(CFrame.new(s.Position + Vector3.new(0, size.Y / 2 - 0.1, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
			m.Name = id
			local part = m:FindFirstChildWhichIsA("BasePart", true)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText, prompt.ObjectText = "Gather", C.Forage[id].name
			prompt.MaxActivationDistance = 11
			prompt.RequiresLineOfSight = false
			prompt.Parent = part
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = C.Forage[id].color, 9, 0.8
			light.Parent = part
			local taken = false
			prompt.Triggered:Connect(function(plr)
				if taken or not Data.get(plr) then return end
				taken = true
				left[i] = nil
				local n = math.random(1, 2)
				Data.give(plr, id, n)
				Net.Push:FireClient(plr, "Gain", id, n, part.Position)
				Data.note(plr, "forage", id)
				m:Destroy()
			end)
			m.Parent = wild
		end
	end
end

local loot = {
	{ coins = 200, items = { seed_tomato = 6 } }, { coins = 260, items = { seed_corn = 6 } },
	{ coins = 300, items = { sunstone = 3 } }, { coins = 350, items = { seed_chili = 6 } },
	{ coins = 400, items = { seed_sunflower = 4 } }, { coins = 500, items = { seed_pumpkin = 4 } },
	-- the ruined places, in the order ServerStorage.Tools.Sites numbers them. Harder to reach pays more
	{ coins = 900, items = { scrap = 25, rare_pumpkin = 1 } }, { coins = 500, items = { scrap = 12, seed_corn = 8 } },
	{ coins = 600, items = { scrap = 20, seed_chili = 8 } }, { coins = 550, items = { scrap = 10, rare_tomato = 1 } },
	{ coins = 250, items = { scrap = 8, seed_tomato = 6 } }, { coins = 600, items = { scrap = 18, seed_sunflower = 6 } },
	{ coins = 450, items = { scrap = 10, rare_corn = 1 } },
	{ coins = 400, items = { scrap = 10, seed_corn = 8 } }, { coins = 700, items = { scrap = 16, rare_chili = 1 } }, { coins = 1500, items = { sunstone = 8, rare_sunflower = 1, crate_king = 1 } },
	-- the second set: Maple Court, the motel, SaveMore, Crane Heights, the Marigold, Checkpoint Nine, the school, Orchard Station
	{ coins = 550, items = { scrap = 14, seed_tomato = 10 } }, { coins = 350, items = { scrap = 10, rare_carrot = 1 } },
	{ coins = 600, items = { scrap = 18, seed_corn = 10 } }, { coins = 1000, items = { scrap = 26, rare_corn = 1 } },
	{ coins = 750, items = { scrap = 22, rare_lettuce = 1 } }, { coins = 1000, items = { scrap = 30, rare_chili = 1, crate_army = 1 } },
	{ coins = 600, items = { scrap = 14, rare_cabbage = 1 } }, { coins = 1300, items = { sunstone = 6, rare_sunflower = 1, crate_army = 1 } },
}
function Farm.setupChests()
	for _, chest in workspace.Map.Chests:GetChildren() do
		local part = chest.base
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = "Open", chest.Name:sub(1, 4) == "Site" and "Survivor's Stash" or "Treasure Chest"
		prompt.HoldDuration, prompt.MaxActivationDistance = 0.6, 11
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
		local key = chest.Name
		prompt.Triggered:Connect(function(plr)
			local p = Data.get(plr)
			if not p then return end
			if p.chests[key] then return Data.toast(plr, "You already emptied this chest") end
			p.chests[key] = true
			local l = loot[chest:GetAttribute("Loot")]
			Data.coins(plr, l.coins, "stashes")
			Ledger.did(plr, "stash")
			local found, rare = {}, false
			for id, n in l.items do
				Data.give(plr, id, n)
				table.insert(found, { id, n })
				rare = rare or id:match("^rare_") ~= nil
			end
			Net.Push:FireClient(plr, "Stash", l.coins, found, rare, chest:GetAttribute("Look"))
		end)
	end
end

-- Saving --------------------------------------------------------------------
function Farm.export(w)
	w.plots, w.rows, w.fields = {}, C.fieldRows(), {}
	for i in C.Fields do w.fields[i] = Farm.open[i] == true end
	w.byDay = 2 -- which set of growing times these plots were saved with
	for name, p in Farm.plots do
		if p.state ~= "wild" then w.plots[name] = { p.crop or "", p.stage, math.floor(p.grow * 100) / 100, p.wet or p.warm == true, p.quick or false, p.warm == true, p.twice == true } end
	end
	w.shed = {}
	for _, id in C.ShedOrder do w.shed[id] = State:GetAttribute("Shed_" .. id) or 0 end
end

function Farm.import(w)
	if not w.fields then w.fields, w.rows = { true, true, w.east == true, w.east == true }, C.OldRows end
	if w.rows == C.OldRows then oldRows() end
	for i, on in w.fields do if on and C.Fields[i] then Farm.openField(i) end end
	for id, n in w.shed or {} do if C.Shed[id] then State:SetAttribute("Shed_" .. id, n) end end
	for name, s in w.plots or {} do
		local p = Farm.plots[name]
		if p then
			p.state, p.crop, p.stage, p.grow, p.wet = "tilled", s[1] ~= "" and s[1] or nil, s[2], s[3], s[4]
			p.quick = s[5] or nil
			p.warm, p.twice = s[6] or nil, s[7] or nil
			if p.warm and not p.twice then p.wet = false end -- dried by the heat, and still waiting for its second watering
			-- growing times have changed since: keep how grown it looks, and let it finish on the new times. Ripe stays ripe
			if p.crop and not p.quick and w.byDay ~= 2 then p.grow = p.stage / 3 * C.Crops[p.crop].days end
			drawPlant(p)
			paint(p)
		end
	end
end

return Farm
