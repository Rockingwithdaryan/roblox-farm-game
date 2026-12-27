-- Fields, crops, decorations, forage and treasure chests.
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Assets = RS.Assets
local State = RS.State
local Net = RS.Net

local Farm = { plots = {}, decor = {}, eastOpen = false }
local folder = workspace:WaitForChild("Farm")
local plotFolder = Instance.new("Folder")
plotFolder.Name = "Plots"
plotFolder.Parent = folder
local decorFolder = Instance.new("Folder")
decorFolder.Name = "Decor"
decorFolder.Parent = folder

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
end

local function drawPlant(p)
	if p.model then p.model:Destroy() p.model = nil end
	if not p.crop then return end
	local m = Assets["C_" .. p.crop:upper()]:Clone()
	m:ScaleTo(m:GetScale() * ({ [0] = 0.22, 0.42, 0.7, 1 })[p.stage])
	Farm.anchor(m, false)
	local _, size = m:GetBoundingBox()
	m:PivotTo(CFrame.new(p.part.Position + Vector3.new(0, 0.2 + size.Y / 2, 0)) * CFrame.Angles(0, p.yaw, 0))
	m.Name = "Plant"
	m.Parent = p.part
	p.model = m
end

local function makePlot(field, col, row)
	local part = Instance.new("Part")
	part.Name = field .. "_" .. col .. "_" .. row
	part.Anchored = true
	part.Size = Vector3.new(5.5, 0.6, 5.5)
	part.TopSurface = Enum.SurfaceType.Smooth
	part.Position = C.tilePos(field, col, row) + Vector3.new(0, 0.2, 0)
	part.Parent = plotFolder
	local p = { part = part, state = "wild", wet = false, crop = nil, stage = 0, grow = 0, yaw = math.random() * 6.28 }
	Farm.plots[part.Name] = p
	paint(p)
end

function Farm.buildField(field)
	local f = C.Fields[field]
	for c = 1, f.cols do for r = 1, f.rows do makePlot(field, c, r) end end
end

function Farm.openEast()
	if Farm.eastOpen then return end
	Farm.eastOpen = true
	State:SetAttribute("EastOpen", true)
	Farm.buildField("east")
	local weeds = folder:FindFirstChild("EastWeeds")
	if weeds then weeds:Destroy() end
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
		p.wet = State:GetAttribute("Weather") == "Rain"
		paint(p)
		return true, "till"
	end
	if not p.crop then
		local crop = type(seed) == "string" and C.Crops[seed] and seed
		if not crop then return false, "Pick a seed first" end
		if not Data.take(plr, "seed_" .. crop, 1) then return false, "No " .. C.Crops[crop].name .. " seeds left" end
		p.crop, p.stage, p.grow = crop, 0, 0
		drawPlant(p)
		paint(p)
		return true, "plant"
	end
	if p.stage >= 3 then
		local prof = Data.get(plr)
		local n = C.Crops[p.crop].yield + (prof.perks.greenthumb and 1 or 0)
		Data.give(plr, p.crop, n)
		Net.Push:FireClient(plr, "Gain", p.crop, n, p.part.Position)
		p.crop, p.stage, p.grow, p.wet = nil, 0, 0, false
		drawPlant(p)
		paint(p)
		return true, "harvest"
	end
	if not p.wet then
		p.wet = true
		paint(p)
		return true, "water"
	end
	return false, "Growing nicely. Come back soon"
end

function Farm.tick(dt)
	local rain = State:GetAttribute("Weather") == "Rain"
	for _, p in Farm.plots do
		if p.crop and p.stage < 3 then
			if rain and not p.wet then p.wet = true paint(p) end
			if p.wet then
				p.grow += dt / C.HourSeconds
				local stage = math.min(3, math.floor(p.grow / C.Crops[p.crop].hours * 3 + 1e-4))
				if stage > p.stage then
					p.stage = p.stage + 1
					p.wet = false
					drawPlant(p)
					paint(p)
				end
			end
		end
	end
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

-- Decorations -----------------------------------------------------------
function Farm.addDecor(id: string, pos: Vector3, yaw: number)
	local m = Assets["D_" .. id:upper()]:Clone()
	Farm.anchor(m, true)
	local _, size = m:GetBoundingBox()
	m:PivotTo(CFrame.new(pos.X, C.Ground + size.Y / 2, pos.Z) * CFrame.Angles(0, yaw, 0))
	m.Name = id
	m.Parent = decorFolder
	if id == "lantern" then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 200, 120), 32, 1.6
		l.Parent = m:FindFirstChildWhichIsA("BasePart", true)
	end
	local rec = { id = id, pos = pos, yaw = yaw, model = m }
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Pick up", C.Decor[id].name
	prompt.HoldDuration, prompt.MaxActivationDistance = 0.8, 7
	prompt.RequiresLineOfSight = false
	prompt.Parent = m:FindFirstChildWhichIsA("BasePart", true)
	prompt.Triggered:Connect(function(plr)
		if rec.gone or State:GetAttribute("Phase") ~= "Day" then return end
		rec.gone = true
		table.remove(Farm.decor, table.find(Farm.decor, rec))
		m:Destroy()
		Data.give(plr, "decor_" .. id, 1)
	end)
	table.insert(Farm.decor, rec)
end

function Farm.placeDecor(plr, id, pos, yaw)
	if not C.Decor[id] then return false end
	local ok, why = C.canPlace(pos, Farm.eastOpen)
	if not ok then return false, why end
	if #Farm.decor >= 80 then return false, "The farm is full of decorations" end
	if not Data.take(plr, "decor_" .. id, 1) then return false, "You don't have one" end
	Farm.addDecor(id, pos, yaw)
	return true, "Placed"
end

-- Forage: respawns at marked spots every morning --------------------------
local wild = Instance.new("Folder")
wild.Name = "Forage"
wild.Parent = workspace
function Farm.spawnForage()
	wild:ClearAllChildren()
	local spots = workspace.Map.ForageSpots:GetChildren()
	for _, s in spots do
		if math.random() < 0.6 then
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
				if taken then return end
				taken = true
				local n = math.random(1, 2)
				Data.give(plr, id, n)
				Net.Push:FireClient(plr, "Gain", id, n, part.Position)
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
}
function Farm.setupChests()
	for i, chest in workspace.Map.Chests:GetChildren() do
		local part = chest:FindFirstChildWhichIsA("BasePart", true)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText, prompt.ObjectText = "Open", "Treasure Chest"
		prompt.HoldDuration, prompt.MaxActivationDistance = 0.6, 11
		prompt.RequiresLineOfSight = false
		prompt.Parent = part
		local key = chest.Name
		prompt.Triggered:Connect(function(plr)
			local p = Data.get(plr)
			if not p then return end
			if p.chests[key] then return Data.toast(plr, "You already emptied this chest") end
			p.chests[key] = true
			local l = loot[(i - 1) % #loot + 1]
			Data.coins(plr, l.coins)
			local text = "+" .. l.coins .. " coins"
			for id, n in l.items do
				Data.give(plr, id, n)
				text ..= ", " .. n .. " " .. C.itemName(id)
			end
			Data.toast(plr, "Treasure! " .. text, "good")
		end)
	end
end

-- Saving --------------------------------------------------------------------
function Farm.export(w)
	w.plots, w.decor, w.east = {}, {}, Farm.eastOpen
	for name, p in Farm.plots do
		if p.state ~= "wild" then w.plots[name] = { p.crop or "", p.stage, math.floor(p.grow * 100) / 100, p.wet } end
	end
	for _, d in Farm.decor do table.insert(w.decor, { d.id, math.floor(d.pos.X * 10) / 10, math.floor(d.pos.Z * 10) / 10, d.yaw }) end
end

function Farm.import(w)
	if w.east then Farm.openEast() end
	for name, s in w.plots or {} do
		local p = Farm.plots[name]
		if p then
			p.state, p.crop, p.stage, p.grow, p.wet = "tilled", s[1] ~= "" and s[1] or nil, s[2], s[3], s[4]
			drawPlant(p)
			paint(p)
		end
	end
	for _, d in w.decor or {} do Farm.addDecor(d[1], Vector3.new(d[2], C.Ground, d[3]), d[4]) end
end

return Farm
