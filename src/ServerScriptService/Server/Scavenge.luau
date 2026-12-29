-- Searching: prompts on everything tagged "Scav", the roll, the pay, and the three small puzzles.
-- Loot is personal. Each player's own save remembers what they emptied and on which of their mornings it fills up again,
-- so leaving and coming back or changing servers doesn't refill anything. Puzzles belong to the farm.
local Players = game:GetService("Players")
local Tags = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local S = require(RS.Shared.Scav)
local P = require(RS.Shared.Places)
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Ledger = require(script.Parent.Ledger)
local Z = require(script.Parent.Zombies)
local W = require(script.Parent.Combat)
local Town = require(script.Parent.Town)
local State, Net = RS.State, RS.Net
local M = { solved = {} }
local rng = Random.new()
local danger = {}
for _, p in P.Points do danger[p.id] = p.danger end

-- noise brings the zombies that are close enough to hear it
local function noise(plr, at: Vector3, reach: number)
	for _, z in Z.alive do
		if z.roam and not z.dead and (z.pos - at).Magnitude < reach then z.hunter, z.huntUntil = plr, os.clock() + 14 end
	end
end
local function near(plr, at: Vector3, reach: number): boolean
	local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	return r ~= nil and hum ~= nil and hum.Health > 0 and (r.Position - at).Magnitude < reach
end

-- A prompt that only counts when it was really held for its time, by someone standing next to it.
local function prompt(part: BasePart, action: string, object: string, time: number, fn)
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText, p.HoldDuration = action, object, time
	p.MaxActivationDistance, p.RequiresLineOfSight = S.Reach, false
	local since = {}
	p.PromptButtonHoldBegan:Connect(function(plr) since[plr] = os.clock() end)
	p.Triggered:Connect(function(plr)
		local t = since[plr]
		since[plr] = nil
		if not t or os.clock() - t < time * 0.7 or not near(plr, part.Position, S.Reach + 7) then return end
		fn(plr)
	end)
	p.Parent = part
	return p
end

local function pay(plr, id: string, n: number)
	if id == "coins" then Data.coins(plr, n, "searching")
	elseif id == "ammo" then W.scavenge(plr)
	elseif id == "bandage" then
		plr:SetAttribute("Bandaged", true)
		Town.applyPerks(plr)
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.Health = hum.MaxHealth end
	else Data.give(plr, id, n) end
end

function M.search(plr, model: Model)
	local p, key, kind = Data.get(plr), model.Name, model:GetAttribute("Kind")
	local k = S.Kinds[kind]
	if not p or not k or S.wait(p, key) > 0 then return end
	local room = model:GetAttribute("Behind")
	if room and not M.solved[room] then return end -- not through the wall of a locked room
	p.hunt[key] = p.dawns + k.days
	local place = model:GetAttribute("Place")
	local found = S.roll(kind, danger[place], rng)
	for _, q in found do pay(plr, q[1], q[2]) end
	Data.touch(plr)
	Ledger.did(plr, "search")
	Ledger.did(plr, "searched", place or "wild")
	Data.note(plr, "search", kind)
	local at = model.PrimaryPart.Position
	Net.Push:FireClient(plr, "Searched", key, at, found)
	if k.loud then noise(plr, at, k.loud) end
end

-- PUZZLES --------------------------------------------------------------------------
local function solve(id: string, plr)
	if M.solved[id] then return end
	M.solved[id] = true
	State:SetAttribute("Solved_" .. id, true)
	for _, d in Tags:GetTagged("ScavGate") do if d:GetAttribute("Puzzle") == id then d:Destroy() end end
	for _, l in Tags:GetTagged("ScavLamp") do
		if l:GetAttribute("Puzzle") == id then
			l.Color, l.Material = Color3.fromRGB(190, 255, 170), Enum.Material.Neon
			local g = Instance.new("PointLight")
			g.Color, g.Range, g.Brightness, g.Parent = l.Color, 22, 1.3, l
		end
	end
	if plr then
		Ledger.did(plr, "puzzle", id)
		Data.toast(nil, S.Puzzles[id].solved, "good")
	end
end
local start = {}
function start.fuel(parts)
	local at = parts.Generator
	local need = S.Puzzles.fuel.scrap
	local p
	p = prompt(at, "Repair with " .. need .. " scrap", "Generator", 1.5, function(plr)
		if M.solved.fuel then return end
		if not Data.take(plr, "scrap", need) then return Data.toast(plr, "You need " .. need .. " scrap to repair it", "bad") end
		p.Enabled = false
		solve("fuel", plr)
		noise(plr, at.Position, 90)
	end)
	p.Enabled = not M.solved.fuel
end
function start.hospital(parts)
	-- the order is new on every farm server, and the chart in the first tent shows it
	local order = { "Red", "Green", "Blue" }
	rng:Shuffle(order)
	local label = parts.Clue:FindFirstChildWhichIsA("TextLabel", true)
	if label then label.Text = "RESTART THE COLD STORE\n1. " .. order[1]:upper() .. "\n2. " .. order[2]:upper() .. "\n3. " .. order[3]:upper() end
	local at, all = 1, {}
	for color, shade in S.Colors do
		local s = parts["Switch" .. color]
		s.Color = shade
		all[color] = prompt(s, "Flip", color .. " switch", 0.3, function(plr)
			if M.solved.hospital then return end
			if order[at] == color then
				s.Material = Enum.Material.Neon
				at += 1
				if at <= 3 then return end
				for _, p in all do p.Enabled = false end
				solve("hospital", plr)
			else
				at = 1
				for c in S.Colors do parts["Switch" .. c].Material = Enum.Material.SmoothPlastic end
				Data.toast(plr, "The breaker trips. A chart in one of the tents may show the order", "bad")
				noise(plr, s.Position, 60)
			end
		end)
		all[color].Enabled = not M.solved.hospital
	end
end
function start.city(parts)
	local card, found = rng:NextInteger(1, 3), false
	for i = 1, 3 do
		local desk = parts["Guard" .. i]
		local p
		p = prompt(desk, "Look for a key card", "Guard's Desk", 0.9, function(plr)
			if i ~= card then
				p.Enabled = false
				return Data.toast(plr, "No key card here. Try the guard's desk on another floor", "bad")
			end
			if found then return end
			found = true
			for k = 1, 3 do parts["Guard" .. k].ProximityPrompt.Enabled = false end
			State:SetAttribute("KeyCard", true)
			Data.toast(nil, "Key card found! It opens the records room on the 6th floor of Skyline Tower", "good")
		end)
		p.Enabled = not M.solved.city
	end
	local p
	p = prompt(parts.Reader, "Use the key card", "Records Room", 0.8, function(plr)
		if not found then return Data.toast(plr, "Locked. The guards kept the card in a desk on floor 2, 3 or 4", "bad") end
		p.Enabled = false
		solve("city", plr)
	end)
	p.Enabled = not M.solved.city
end

-- SAVING AND DAYS --------------------------------------------------------------------
function M.export(w) w.solved = table.clone(M.solved) end
function M.import(w) for id in w.solved or {} do if S.Puzzles[id] then solve(id) end end end
-- a new morning for everyone here: things fill up, and yesterday's bandages come off
function M.dawn()
	for _, plr in Players:GetPlayers() do
		local p = Data.get(plr)
		if p then
			p.dawns += 1
			for key, at in p.hunt do if at <= p.dawns then p.hunt[key] = nil end end
			plr:SetAttribute("Bandaged", nil)
			Town.applyPerks(plr)
			Data.touch(plr)
		end
	end
end

function M.start()
	for _, m in Tags:GetTagged("Scav") do
		local k = S.Kinds[m:GetAttribute("Kind")]
		if k and m.PrimaryPart and m:IsDescendantOf(workspace) then prompt(m.PrimaryPart, k.verb, k.name, k.time, function(plr) M.search(plr, m) end) end
	end
	for _, f in Tags:GetTagged("ScavPuzzle") do
		local id, parts = f:GetAttribute("Puzzle"), {}
		for _, d in f:GetDescendants() do if d:IsA("BasePart") then parts[d.Name] = d end end
		if start[id] then
			local ok, err = pcall(start[id], parts)
			if not ok then warn("puzzle " .. id, err) end
		end
	end
	-- who has been where, and for how long (playtest numbers, and the map's visited marks)
	task.spawn(function()
		while true do
			task.wait(2)
			if State:GetAttribute("Phase") == "Day" then
				for _, plr in Players:GetPlayers() do
					local p, r = Data.get(plr), plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
					if p and r then
						for _, q in P.Points do
							if (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(q.x, 0, q.z)).Magnitude < q.r then
								Ledger.did(plr, "seconds in", q.id, 2)
								if not p.been[q.id] then p.been[q.id] = true Data.touch(plr) end
							end
						end
					end
				end
			end
		end
	end)
end
return M
