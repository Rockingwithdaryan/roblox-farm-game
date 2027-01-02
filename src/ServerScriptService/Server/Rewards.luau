-- Crates, looks, the story, daily jobs and gifts, and the Robux shop. The server decides everything here.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Market = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local C = require(RS.Shared.Config)
local L = require(RS.Shared.Loot)
local Q = require(RS.Shared.Quests)
local F = require(RS.Shared.Flair)
local N = require(RS.Shared.Npcs)
local P = require(RS.Shared.Places)
local Data = require(script.Parent.Data)
local Town = require(script.Parent.Town)
local W = require(script.Parent.Combat)
local Z = require(script.Parent.Zombies)
local State, Net = RS.State, RS.Net
local calls = Town.calls
local rng = Random.new()
local R = {}

local function give(plr, id: string, n: number)
	if id == "coins" then Data.coins(plr, n, "crates, story and gifts") else Data.give(plr, id, n) end
end
local function listed(items): string
	local t = {}
	for _, q in items do table.insert(t, q[1] == "coins" and q[2] .. " coins" or q[2] .. " " .. C.itemName(q[1])) end
	return table.concat(t, ", ")
end

-- Less shaking and flashing, for players who want it.
function calls.calm(plr, on, setting)
	local profile = Data.get(plr)
	if not profile or type(on) ~= "boolean" then return false end
	if setting == nil then profile.calm = on
	elseif setting == "particles" then profile.lowParticles = on
	elseif setting == "blood" then profile.bloodOff = on
	elseif setting == "autofire" then profile.noAutofire = on
	elseif setting == "hints" then profile.noHints = on
	else return false end
	Data.touch(plr)
	return true
end

-- CRATES ---------------------------------------------------------------------------
local function openOne(plr, p, id: string)
	if not Data.take(plr, "crate_" .. id, 1) then return nil end
	local rarity, item = L.roll(id, rng)
	local out = { id = item.id, n = item.n, rarity = rarity, chance = L.chance(id, rarity, true) }
	if item.look then
		if p.looks[item.id] then
			out.petals = L.Rarity[rarity].petals
			p.petals += out.petals
		else p.looks[item.id] = true end
	elseif item.weapon then
		local id, hub = item.weapon, State:GetAttribute("Role") == "Lobby"
		if p.weapons[id] or hub and (p.vault.weapons[id] or p.pack.weapons[id]) then
			out.petals = L.Rarity[rarity].petals
			p.petals += out.petals
		elseif hub then
			-- won in the depot: legendary ones are theirs for good, the rest comes along on the next run
			if C.keptWeapon(id) then p.vault.weapons[id] = true else p.pack.weapons[id] = true end
		else
			W.grant(plr, id)
		end
	else give(plr, item.id, item.n) end
	p.opened += 1
	Data.touch(plr)
	Data.note(plr, "open", id)
	local char = plr.Character
	if char and (R.shownAt or 0) < os.clock() - 0.1 then
		R.shownAt = os.clock()
		Net.Fx:FireAllClients("Opened", char:GetPivot().Position, rarity)
	end
	if rarity >= 5 then
		task.delay(5, function() Data.toast(nil, plr.DisplayName .. " pulled a " .. L.Rarity[rarity].name .. ": " .. C.itemName(item.id) .. "!", "gold") end)
	end
	return out
end
function calls.open(plr, id)
	local p = Data.get(plr)
	local out = p and type(id) == "string" and L.Crates[id] and openOne(plr, p, id)
	if not out then return false, "You don't have that crate" end
	return true, out
end
-- Every crate the player has, one after another, each with the same roll as a single one
function calls.openAll(plr)
	local p = Data.get(plr)
	if not p then return false end
	local all = {}
	for _, id in L.CrateOrder do
		while #all < 300 do
			local out = openOne(plr, p, id)
			if not out then break end
			table.insert(all, out)
		end
	end
	if #all == 0 then return false, "You have no crates" end
	return true, all
end

-- Changes one slot of the loadout: melee, one or two. Not during a fight.
function calls.loadout(plr, slot, id)
	if type(slot) ~= "string" or type(id) ~= "string" or not Data.get(plr) then return false end
	if not C.calm() then return false, "Choose your weapons before the wave" end
	return W.slot(plr, slot, id)
end

-- Any look or weapon from the crates can also be bought outright with petals, which come from duplicates.
function calls.unlock(plr, id)
	local p, k = Data.get(plr), type(id) == "string" and L.look[id]
	local relic = type(id) == "string" and L.relic[id:match("^weapon_(.+)") or ""]
	if relic then
		local price = L.cost(relic)
		if p.vault.weapons[relic.id] then return false end
		if p.petals < price then return false, "You need " .. price .. " petals" end
		p.petals -= price
		p.vault.weapons[relic.id] = true -- bought with petals, so it is kept whatever its rarity
		if State:GetAttribute("Role") ~= "Lobby" then W.grant(plr, relic.id) end
		Data.touch(plr)
		return true, C.Weapons[relic.id].name .. " is yours for good. Pick it in the depot, then buy it from Bram during the run"
	end
	if not k or k.shop or p.looks[id] then return false end
	local cost = L.cost(k)
	if p.petals < cost then return false, "You need " .. cost .. " petals" end
	p.petals -= cost
	p.looks[id] = true
	Data.touch(plr)
	return true, k.name .. " is yours"
end

function R.dress(plr)
	local p, char = Data.get(plr), plr.Character
	if not p or not char or not char:FindFirstChild("HumanoidRootPart") then return end
	F.aura(char, p.wear.aura)
	plr:SetAttribute("Wrap", p.wear.wrap)
	if plr == Data.host then State:SetAttribute("Trim", p.wear.trim) end
	local tag = char.HumanoidRootPart:FindFirstChild("VipTag")
	if p.bought.vip and not tag then
		tag = Instance.new("BillboardGui")
		tag.Name, tag.Size, tag.StudsOffset, tag.MaxDistance, tag.PlayerToHideFrom = "VipTag", UDim2.fromOffset(90, 26), Vector3.new(0, 4.6, 0), 90, plr
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Text, t.Font, t.TextSize, t.TextColor3, t.Parent = UDim2.fromScale(1, 1), 1, "\u{2605} VIP", Enum.Font.FredokaOne, 20, Color3.fromRGB(255, 214, 90), tag
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color, s.Parent = 2, Color3.fromRGB(70, 42, 10), t
		tag.Parent = char.HumanoidRootPart
	end
end
function calls.wear(plr, id)
	local p, k = Data.get(plr), type(id) == "string" and L.look[id]
	if not k or not p.looks[id] then return false end
	p.wear[k.kind] = p.wear[k.kind] ~= id and id or nil
	Data.touch(plr)
	R.dress(plr)
	local a = W.ammo[plr]
	if k.kind == "wrap" and a and W.armed(plr) then W.hold(plr, a.held) end
	return true
end

-- A crate left on the ground. As soon as one player touches it, everyone in the server gets one. If nobody does, it is collected for them.
local WAITS = 20
local lying = {} -- the crates nobody has picked up yet
-- someone who leaves takes their share along
function R.leave(plr)
	for _, id in lying do Data.give(plr, "crate_" .. id, 1) end
end
local drops = Instance.new("Folder")
drops.Name = "Drops"
drops.Parent = workspace
function R.drop(pos: Vector3, id: string)
	local m = F.crate(id)
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.random() * 6, 0))
	m:SetAttribute("Crate", id)
	m.Parent = drops
	lying[m] = id
	Net.Fx:FireAllClients("Drop", pos, id)
	task.spawn(function()
		local finder
		for _ = 1, WAITS * 4 do
			task.wait(0.25)
			for _, q in Z.people() do
				if (q.pos - pos).Magnitude < 9 then finder = q.plr break end
			end
			if finder then break end
		end
		lying[m] = nil
		for _, plr in Players:GetPlayers() do
			Data.give(plr, "crate_" .. id, 1)
			Net.Push:FireClient(plr, "Gain", "crate_" .. id, 1, pos + Vector3.new(0, 4, 0))
			Net.Push:FireClient(plr, "Found", id, finder and finder ~= plr and finder.DisplayName or nil, finder == nil)
		end
		m:Destroy()
	end)
end
Z.drop = R.drop

-- STORY AND JOBS ------------------------------------------------------------------
local function matches(g, what, detail) return g.what == what and (not g.detail or g.detail == detail) end
local function chapter(p) return Q.Story[p.story.at] end
-- A note read before its chapter still counts.
local function catchUp(p)
	local s = chapter(p)
	if s and s.what == "note" and p.notes[s.detail] then p.story.n = s.n end
end

Data.note = function(plr, what, detail, n)
	local p = Data.get(plr)
	if not p then return end
	n = n or 1
	local s = chapter(p)
	if s and matches(s, what, detail) and p.story.n < s.n then
		p.story.n = math.min(s.n, p.story.n + n)
		Data.touch(plr)
		if p.story.n >= s.n then Net.Push:FireClient(plr, "Step", s.title, "Go back to " .. N.List[s.who].name) end
	end
	for _, j in p.jobs.list do
		local g = Q.Jobs[j[1]]
		if g and not j[3] and j[2] < g.n and matches(g, what, detail) then
			j[2] = math.min(g.n, j[2] + n)
			Data.touch(plr)
			if j[2] >= g.n then Net.Push:FireClient(plr, "Step", "Job done", g.text .. ". Collect it in Quests") end
		end
	end
end

Town.onTalk = function(plr, id)
	local p = Data.get(plr)
	local s = chapter(p)
	if not s or s.who ~= id then return nil end
	catchUp(p)
	if p.story.n < s.n then return s.ask end
	local items = {}
	for item, n in s.reward do
		give(plr, item, n)
		table.insert(items, { item, n })
	end
	p.story = { at = p.story.at + 1, n = 0 }
	catchUp(p)
	Data.touch(plr)
	Net.Push:FireClient(plr, "Chapter", s.title, listed(items), p.story.at)
	return s.done
end

function calls.job(plr, i)
	local p = Data.get(plr)
	local j = type(i) == "number" and p.jobs.list[i]
	if not j or j[3] or not Q.Jobs[j[1]] or j[2] < Q.Jobs[j[1]].n then return false end
	j[3] = true
	Data.coins(plr, Q.jobPay(p.jobs.day), "daily jobs")
	local all = true
	for _, o in p.jobs.list do all = all and o[3] == true end
	if all then
		Data.give(plr, "crate_rusty", 1)
		Net.Push:FireClient(plr, "Found", "rusty")
	end
	Data.touch(plr)
	return true, all and "All three done: +1 Salvage Crate" or "+" .. Q.jobPay(p.jobs.day) .. " coins"
end
function R.newDay(plr)
	local p, day = Data.get(plr), State:GetAttribute("Day")
	if not p then return end
	-- jobs last until this player's own next morning, whichever farm they visit
	if p.jobs.dawn == nil and p.jobs.day == day then p.jobs.dawn = p.dawns end
	if p.jobs.dawn == p.dawns then return end
	local pool = {}
	for i, g in Q.Jobs do if day >= (g.from or 1) then table.insert(pool, i) end end
	rng:Shuffle(pool)
	p.jobs = { day = day, dawn = p.dawns, list = {} }
	for i = 1, 3 do p.jobs.list[i] = { pool[i], 0, false } end
	Data.touch(plr)
end

-- One gift for each calendar day (UTC). Missing days never costs anything.
local function today(): number return math.floor(os.time() / 86400) end
function calls.daily(plr)
	local p = Data.get(plr)
	if p.daily.last >= today() then return false, "Your next gift comes tomorrow" end
	p.daily = { last = today(), step = p.daily.step % #L.Daily + 1 }
	local gift = L.Daily[p.daily.step]
	for _, q in gift do give(plr, q[1], q[2]) end
	Data.touch(plr)
	plr:SetAttribute("Gift", false)
	return true, "Today's gift: " .. listed(gift)
end

-- NOTES ------------------------------------------------------------------------------
-- A small box beside the chest, where there is room for it. Returns the middle of its top, facing the same way as the chest.
local function letterStand(chest: Model): CFrame
	local home = chest:GetPivot()
	local skip = RaycastParams.new()
	skip.FilterDescendantsInstances = { chest, drops }
	local over = OverlapParams.new()
	over.FilterDescendantsInstances = { chest, drops, workspace.Terrain }
	local best = home * CFrame.new(5, 0, -1.5)
	for _, q in { { 5, -1 }, { -5, -1 }, { 5, -3 }, { -5, -3 }, { 4, -5 }, { -4, -5 }, { 6.5, 0 }, { -6.5, 0 }, { 0, -7 } } do
		local at = home * CFrame.new(q[1], 0, q[2])
		local r = workspace:Raycast(at.Position + Vector3.new(0, 3, 0), Vector3.new(0, -6, 0), skip)
		if r and math.abs(r.Position.Y - home.Y) < 1.6 then
			at += Vector3.new(0, r.Position.Y - home.Y, 0)
			if #workspace:GetPartBoundsInBox(at * CFrame.new(0, 2.2, 0), Vector3.new(2, 3.4, 2), over) == 0 then best = at break end
		end
	end
	local wood = Color3.fromRGB(112, 86, 62)
	for _, q in { { Vector3.new(1.9, 1.5, 1.9), 0.75, wood, Enum.Material.WoodPlanks }, { Vector3.new(2.1, 0.18, 2.1), 1.58, Color3.fromRGB(84, 64, 48), Enum.Material.Wood }, { Vector3.new(2.02, 0.16, 2.02), 0.14, Color3.fromRGB(84, 64, 48), Enum.Material.Wood } } do
		local b = Instance.new("Part")
		b.Name, b.Anchored, b.Size, b.CFrame, b.Color, b.Material, b.Parent = "LetterBox", true, q[1], best * CFrame.new(0, q[2], 0), q[3], q[4], drops
	end
	return best * CFrame.new(0, 1.67, 0)
end
local function placeNotes()
	for _, q in P.Points do
		local chest = workspace.Map.Chests:FindFirstChild(q.chest)
		if chest and Q.Notes[q.id] then
			local stand = letterStand(chest)
			local part = Instance.new("Part")
			part.Name, part.Size, part.Color, part.Material = "Note", Vector3.new(1.35, 1.75, 0.06), Color3.fromRGB(226, 208, 170), Enum.Material.SmoothPlastic
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			-- propped up on the box, leaning back a little, facing whoever comes up to the chest
			part.CFrame = stand * CFrame.new(0, 0.82, 0.12) * CFrame.Angles(math.rad(-16), 0, math.rad(3))
			-- written on both sides, with a wax seal and glitter around it, so it reads as a letter
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local g = Instance.new("SurfaceGui")
				g.Face, g.SizingMode, g.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60
				for i = 1, 7 do
					local ink = Instance.new("Frame")
					ink.BorderSizePixel, ink.BackgroundColor3 = 0, Color3.fromRGB(84, 62, 48)
					ink.Position, ink.Size = UDim2.fromScale(0.14, 0.1 + i * 0.09), UDim2.fromScale(i == 7 and 0.4 or 0.62 + (i * 37 % 10) / 100, 0.022)
					ink.Parent = g
				end
				local seal = Instance.new("Frame")
				seal.BackgroundColor3, seal.BorderSizePixel = Color3.fromRGB(170, 34, 34), 0
				seal.AnchorPoint, seal.Position, seal.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.74, 0.84), UDim2.fromOffset(20, 20)
				local round = Instance.new("UICorner")
				round.CornerRadius, round.Parent = UDim.new(1, 0), seal
				seal.Parent = g
				g.Parent = part
			end
			local glitter = Instance.new("ParticleEmitter")
			glitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			glitter.Color = ColorSequence.new(Color3.fromRGB(255, 236, 160), Color3.fromRGB(255, 190, 90))
			glitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
			glitter.Rate, glitter.Lifetime, glitter.Speed = 9, NumberRange.new(0.8, 1.7), NumberRange.new(0.6, 2)
			glitter.SpreadAngle, glitter.LightEmission, glitter.Rotation = Vector2.new(180, 180), 1, NumberRange.new(0, 360)
			glitter.Parent = part
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText, prompt.ObjectText, prompt.HoldDuration = "Read", "Letter", 0.3
			prompt.KeyboardKeyCode, prompt.GamepadKeyCode = Enum.KeyCode.F, Enum.KeyCode.ButtonY
			prompt.MaxActivationDistance, prompt.RequiresLineOfSight = 9, false
			prompt.Parent = part
			prompt.Triggered:Connect(function(plr)
				local p = Data.get(plr)
				if not p then return end
				Net.Push:FireClient(plr, "Note", q.id)
				if p.notes[q.id] then return end
				p.notes[q.id] = true
				Data.coins(plr, 100, "letters")
				Data.note(plr, "note", q.id)
			end)
			part.Parent = drops
		end
	end
end

-- THE ROBUX SHOP ----------------------------------------------------------------------
local function grant(plr, key: string)
	local p, d = Data.get(plr), L.Shop[key]
	if not p or not d or p.bought[key] then return end
	p.bought[key] = true
	for _, k in L.Looks do if k.shop == key then p.looks[k.id] = true end end
	for _, q in d.items or {} do give(plr, q[1], q[2]) end
	Data.touch(plr)
	R.dress(plr)
	Net.Push:FireClient(plr, "Bought", key)
end
-- Owned means bought. A free trial also counts as having the pass, but it must not give anything to keep.
local function owned(plr, pass: number): boolean
	local ok, own = pcall(function() return Market:UserOwnsGamePassAsync(plr.UserId, pass) end)
	return ok and own ~= nil and own.Owned == true
end
-- Passes are checked on joining, so a purchase made on the website counts too.
local function checkPasses(plr)
	for key, d in L.Shop do
		if d.pass > 0 then
			if owned(plr, d.pass) and plr.Parent then grant(plr, key) end
		end
	end
end
Market.PromptGamePassPurchaseFinished:Connect(function(plr, pass, bought)
	if not bought then return end
	-- ask Roblox as well, because this event alone can be faked
	for _ = 1, 5 do
		if owned(plr, pass) then
			for key, d in L.Shop do if d.pass == pass then grant(plr, key) end end
			return
		end
		task.wait(2)
	end
	if plr.Parent then Data.toast(plr, "Your purchase is on its way. Rejoin if it doesn't show up", "gold") end
end)
-- Studio only: tries a pack out without buying it. The save is switched off so nothing free is kept.
function calls.tryPack(plr, key)
	if not RunService:IsStudio() or type(key) ~= "string" or not L.Shop[key] then return false end
	plr:SetAttribute("NoSave", true)
	grant(plr, key)
	return true
end

function R.join(plr, lobby: boolean?)
	local p = Data.get(plr)
	if not p then return end
	if not lobby then R.newDay(plr) end -- jobs follow the farm's own days
	catchUp(p)
	plr:SetAttribute("Gift", p.daily.last < today())
	if plr:FindFirstChild("leaderstats") then return end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, q in { { "Nights", "nights" }, { "Kills", "kills" } } do
		local v = Instance.new("IntValue")
		v.Name, v.Value, v.Parent = q[1], p[q[2]], stats
	end
	stats.Parent = plr
	task.spawn(checkPasses, plr)
end
task.spawn(function()
	while true do
		task.wait(2)
		for _, plr in Players:GetPlayers() do
			local p, s = Data.get(plr), plr:FindFirstChild("leaderstats")
			if p and s then s.Nights.Value, s.Kills.Value = p.nights, p.kills end
		end
	end
end)
placeNotes()
return R
