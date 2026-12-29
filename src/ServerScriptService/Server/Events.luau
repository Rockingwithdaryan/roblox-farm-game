-- THE LIVING WORLD: rolls each day's weather, market news, daytime event and special night, and runs them.
-- Everything is rolled at dawn and saved with the farm (w.events), so joining again gives the same day.
-- What there is and how often: Shared.Events. Rewards are personal: each player takes theirs once, and their own save remembers it (profile.evt).
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local P = require(RS.Shared.Places)
local E = require(RS.Shared.Events)
local N = require(RS.Shared.Npcs)
local Data = require(script.Parent.Data)
local Ledger = require(script.Parent.Ledger)
local Farm = require(script.Parent.Farm)
local Town = require(script.Parent.Town)
local Z = require(script.Parent.Zombies)
local W = require(script.Parent.Combat)
local Roam = require(script.Parent.Roam)
local State, Net = RS.State, RS.Net
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local rng = Random.new()

local M = { calls = {}, force = {} } -- force: set by the Studio hacks panel. { kind, weather, market, night }
local ev = {} -- saved: next (tomorrow's weather), market, last, lastNight, today
local folder = Instance.new("Folder")
folder.Name = "Event"
folder.Parent = workspace
local run = 0 -- counts days, so loops of an old event know they are over
local live = {} -- the event going on now
local function flat(v: Vector3): Vector3 return V(v.X, 0, v.Z) end

-- MARKS AND NEWS -------------------------------------------------------------------------------
local marks = {}
local function mark(id: string, at: Vector3?, name: string?, sub: string?, icon: string?, color: Color3?)
	marks[id] = at and { id = id, name = name, sub = sub, x = math.floor(at.X), z = math.floor(at.Z), icon = icon, color = (color or rgb(255, 211, 107)):ToHex() } or nil
	local list = {}
	for _, m in marks do table.insert(list, m) end
	State:SetAttribute("Marks", Http:JSONEncode(list))
end

-- WHERE -----------------------------------------------------------------------------------------
local TOWN = flat(P.Town)
local function safe(at: Vector3): boolean return C.inYard(at, 25) or C.inArena(at) or (flat(at) - TOWN).Magnitude < 370 end
local land = RaycastParams.new()
land.FilterType, land.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Terrain }
local solid = RaycastParams.new()
solid.FilterType, solid.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map, workspace.Farm, workspace.Terrain }
local things = OverlapParams.new()
things.FilterType, things.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { workspace.Map, workspace.Farm }

-- An open, level piece of ground between lo and hi studs from a point. wide: how much room it needs
local function open(x: number, z: number, lo: number, hi: number, wide: number): Vector3?
	for try = 1, 90 do
		local a, d = rng:NextNumber(0, 6.283), rng:NextNumber(lo, hi)
		local at = V(x + math.cos(a) * d, 0, z + math.sin(a) * d)
		if math.max(math.abs(at.X), math.abs(at.Z)) < 1650 and not safe(at) then
			local hit = workspace:Raycast(at + V(0, 400, 0), V(0, -500, 0), land)
			if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.93 then
				local y, level = hit.Position.Y, true
				for i = 0, 3 do
					local o = V(math.cos(i * 1.571), 0, math.sin(i * 1.571)) * wide / 2
					local q = workspace:Raycast(hit.Position + o + V(0, 30, 0), V(0, -60, 0), land)
					if not q or q.Material == Enum.Material.Water or math.abs(q.Position.Y - y) > (try > 60 and 3 or 1.8) then level = false break end
				end
				if level and #workspace:GetPartBoundsInBox(CF(hit.Position + V(0, 6.5, 0)), V(wide, 9, wide), things) == 0 then return hit.Position end
			end
		end
	end
	return nil
end
local function ground(at: Vector3): Vector3
	local hit = workspace:Raycast(V(at.X, 400, at.Z), V(0, -600, 0), land)
	return hit and hit.Position or at
end
local function facing(at: Vector3, to: Vector3): CFrame
	local d = flat(to - at)
	return CFrame.lookAlong(at, d.Magnitude > 0.1 and d.Unit or V(0, 0, -1))
end

-- WHAT IT LOOKS LIKE ----------------------------------------------------------------------------
-- A model by its name, or the first stand-in that exists. EV_ models are Blender's and may not be there yet.
local function place(names: { string }, cf: CFrame, scale: number?): Model
	local from = E.model(table.unpack(names))
	local m = from:Clone()
	local mine = from.Name:sub(1, 3) == "EV_"
	if scale and not mine then m:ScaleTo(m:GetScale() * scale) end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanTouch = true, false
			if d.Name:find("glow") or d.Name:find("cords") then d.CanCollide = false end
		elseif d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	local box, size = m:GetBoundingBox()
	-- stand it on the ground whatever its pivot is
	m:PivotTo(cf * (CF(0, size.Y / 2, 0) * box:ToObjectSpace(m:GetPivot())))
	m.Name = names[1]
	m.Parent = folder
	return m
end
local function part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, name: string?): Part
	local q = Instance.new("Part")
	q.Size, q.CFrame, q.Color, q.Material, q.Name, q.Anchored = size, cf, color, mat or Enum.Material.Metal, name or "Part", true
	q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	q.Parent = folder
	return q
end
-- the part a prompt sits on
local function handle(cf: CFrame, name: string?): Part
	local q = part(V(1, 1, 1), cf, rgb(255, 255, 255), nil, name or "Handle")
	q.Transparency, q.CanCollide, q.CanQuery, q.CanTouch = 1, false, false, false
	return q
end
local function smoke(at: CFrame, color: Color3)
	local h = handle(at, "Smoke")
	h:SetAttribute("Smoke", color) -- Client.EventFx draws it
	-- it has to be seen from far away, so it is sent to everyone wherever they are
	local m = Instance.new("Model")
	m.Name, m.ModelStreamingMode, m.Parent = "SmokeColumn", Enum.ModelStreamingMode.Persistent, folder
	h.Parent = m
	return h
end

-- PEOPLE AND PROMPTS -------------------------------------------------------------------------------
local function near(plr, at: Vector3, reach: number): boolean
	local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	return r ~= nil and hum ~= nil and hum.Health > 0 and (r.Position - at).Magnitude < reach
end
local function prompt(on: BasePart, action: string, object: string, time: number, fn)
	local q = Instance.new("ProximityPrompt")
	q.ActionText, q.ObjectText, q.HoldDuration = action, object, time
	q.MaxActivationDistance, q.RequiresLineOfSight = 11, false
	local since = {}
	q.PromptButtonHoldBegan:Connect(function(plr) since[plr] = os.clock() end)
	q.Triggered:Connect(function(plr)
		local t = since[plr]
		since[plr] = nil
		if time > 0 and (not t or os.clock() - t < time * 0.7) then return end
		if State:GetAttribute("Phase") ~= "Day" or not Data.get(plr) or not near(plr, on.Position, 19) then return end
		fn(plr)
	end)
	q.Parent = on
	return q
end
-- an actor that Client.Puppets draws
local function actor(asset: string, name: string, role: string, at: Vector3, face: Vector3): Part
	local r = handle(CFrame.lookAlong(at, face), name)
	r.Size = V(2, 2, 2)
	for k, v in { Npc = "extra", Asset = asset, Label = name, Role = role } do r:SetAttribute(k, v) end
	r.Parent = workspace.Npcs
	table.insert(live.actors, r)
	return r
end

-- REWARDS --------------------------------------------------------------------------------------------
local function book(plr)
	local p = Data.get(plr)
	if not p then return nil end
	if not p.evt or p.evt.id ~= ev.today.uid then
		-- another farm has its own day. What was taken on the last few is remembered, so going back and forth gives nothing twice
		local past, mine = p.evtOld or {}, nil
		if p.evt then table.insert(past, 1, p.evt) end
		for i, e in past do if e.id == ev.today.uid then mine = table.remove(past, i) break end end
		while #past > 8 do table.remove(past) end
		p.evtOld, p.evt = past, mine or { id = ev.today.uid, got = {} }
	end
	return p.evt.got
end
local function took(plr, key: string): boolean
	local b = book(plr)
	return b == nil or b[key] ~= nil
end
local function pay(plr, items, at: Vector3?)
	for _, q in items do
		local id, n = q[1], q[2]
		if id == "coins" then Data.coins(plr, n, "events")
		elseif id == "ammo" then W.scavenge(plr)
		else Data.give(plr, id, n) end
		if at then Net.Push:FireClient(plr, "Gain", id, n, at) end
	end
end
-- pays once for each player and event. Returns whether it did
local function claim(plr, key: string, items, title: string, at: Vector3?): boolean
	local b = book(plr)
	if not b then return false end
	if b[key] then Data.toast(plr, "You already took what was in here") return false end
	b[key] = true
	pay(plr, items)
	Data.touch(plr)
	Ledger.did(plr, "event", ev.today.kind)
	Net.Push:FireClient(plr, "EventPaid", title, items, at)
	return true
end
local function crop(plr): string -- a crop this player may already buy
	local h = C.hearts(Data.get(plr).friends.marla or 0)
	local list = {}
	for _, id in C.CropOrder do if C.Crops[id].hearts <= h then table.insert(list, id) end end
	return list[rng:NextInteger(1, #list)]
end
local function essence(): string
	return "rare_" .. C.CropOrder[rng:NextInteger(1, #C.CropOrder)]
end
-- coins worth going out for on any day, a little more as the nights grow
local function coins(base: number): number
	return math.floor(base * (1 + math.min(ev.today.day, 20) * 0.03) * rng:NextNumber(0.85, 1.15))
end
local function tell(text: string, kind: string?) for _, plr in Players:GetPlayers() do Data.toast(plr, text, kind) end end
local function party(): number return math.max(1, #Players:GetPlayers()) end

-- ZOMBIES OF AN EVENT ---------------------------------------------------------------------------------
-- kinds: what they are. clear: called once when the last one is gone
local function horde(at: Vector3, n: number, wide: number, tough: number, clear, kinds)
	local day, pack = ev.today.day, { left = 0, list = {}, at = at }
	local pool = {}
	for _, k in kinds or { "shambler", "shambler", "crawler", "shadow", "husk" } do if day + 1 >= (C.Zombies[k].from or 1) then table.insert(pool, k) end end
	for i = 1, n do
		local a = i / n * 6.283 + rng:NextNumber(-0.3, 0.3)
		local spot = nil
		for try = 0, 9 do -- never inside a wall or under a floor, where nobody could reach it
			local b = a + try * 0.7
			local q = ground(at + V(math.cos(b), 0, math.sin(b)) * rng:NextNumber(wide * 0.6, wide) * (1 - try * 0.06))
			if #workspace:GetPartBoundsInBox(CF(q + V(0, 4.5, 0)), V(3, 6, 3), things) == 0 then spot = q break end
		end
		spot = spot or at + V(math.cos(a), 0, math.sin(a)) * 3
		local z = Z.make(pool[rng:NextInteger(1, #pool)], day, spot, V(math.cos(a + 3), 0, math.sin(a + 3)), tough)
		z.root:SetAttribute("Ruin", true)
		z.home, z.stage, z.wait = spot, "roam", 0
		pack.left += 1
		table.insert(pack.list, z)
		z.roam = function(_, plr)
			pack.left -= 1
			if plr and math.random() < 0.3 then W.scavenge(plr) end
			if pack.left == 0 and clear then clear(z.pos, plr) end
		end
	end
	table.insert(live.packs, pack)
	return pack
end
-- they walk to where something happened
local function lure(pack, to: Vector3)
	for _, z in pack.list do z.home = to + V(rng:NextNumber(-12, 12), 0, rng:NextNumber(-12, 12)) z.hurry, z.wait = true, 0 end
end

-- THE TWELVE EVENTS ------------------------------------------------------------------------------------
-- where: picks the place, saved with the day. Returns position and the name of what is near it.
-- begin: builds it. Runs again when the farm is loaded half way through the day.
local kinds = {}
local function byPoint(danger: { number }, lo: number, hi: number, wide: number, skip: { string }?)
	return function()
		local list = {}
		for _, p in P.Points do
			-- the first events are close and easy
			if table.find(danger, p.danger) and not table.find(skip or {}, p.id) and (ev.today.day > 3 or V(p.x, 0, p.z).Magnitude < 1300) then table.insert(list, p) end
		end
		rng:Shuffle(list)
		for _, p in list do
			local at = open(p.x, p.z, p.r + lo, p.r + hi, wide)
			if at then return at, p.name end
		end
		return nil
	end
end
-- beside a road
local function byRoad()
	local list = {}
	for _, d in workspace.Farm.Roads:GetDescendants() do
		if d:IsA("BasePart") and math.max(d.Size.X, d.Size.Z) > 9 and not safe(d.Position) and flat(d.Position).Magnitude > 380 then table.insert(list, d.Position) end
	end
	rng:Shuffle(list)
	for i = 1, math.min(25, #list) do
		local at = open(list[i].X, list[i].Z, 14, 34, 20)
		if at then
			local name, best = "the road", math.huge
			for _, set in { P.Points, P.Map.marks } do
				for _, p in set do
					local d = (V(p.x, 0, p.z) - flat(at)).Magnitude
					if d < best and p.id ~= "arena" then name, best = p.name, d end
				end
			end
			return at, name
		end
	end
	return byPoint({ 1, 2 }, 25, 80, 20)()
end

local function shop(at: Vector3, kind: string)
	local dark = kind == "black"
	local cf = facing(at, V(0, 0, 0))
	place({ dark and "EV_STALL_DARK" or "EV_STALL", "P_STALL" }, cf)
	local seller = actor(dark and "NPC_WREN" or "NPC_PELL", dark and "The Masked Trader" or "Traveling Merchant", dark and "Rare goods, today only" or "Goods from far away", at + cf:VectorToWorldSpace(V(E.model("EV_STALL") and 3.2 or 0, E.model("EV_STALL") and 1.84 or 0, E.model("EV_STALL") and 1 or -6)), cf.LookVector)
	if dark then seller:SetAttribute("Tint", rgb(78, 70, 92)) end
	local h = handle(cf * CF(0, 3, -5.5))
	prompt(h, "Trade", dark and "The Masked Trader" or "Traveling Merchant", 0, function(plr) Net.Push:FireClient(plr, "Trader") end)
	live.shop = h
	-- the goods are the same for everyone, one of each for every player
	if not ev.today.stock then
		local list = {}
		local function add(id, n, cost) table.insert(list, { id, n, cost }) end
		local pick = table.clone(C.CropOrder)
		rng:Shuffle(pick)
		local function ess(factor) -- never the same one twice
			local id = table.remove(pick)
			add("rare_" .. id, 1, math.floor((220 + C.Crops[id].seed * 5) * factor / 10) * 10)
		end
		if dark then
			local body, power = C.CropOrder[rng:NextInteger(1, #C.CropOrder)], C.CropOrder[rng:NextInteger(1, #C.CropOrder)]
			add(C.mixId(body, power, 4), 1, 3200)
			ess(0.9) ess(0.9) ess(0.9)
			add("sunstone", 4, 340)
			add("scrap", 15, 330)
		else
			ess(1.1)
			if rng:NextNumber() < 0.5 then ess(1.1) end
			local id = C.CropOrder[rng:NextInteger(3, #C.CropOrder)]
			add("seed_" .. id, 6, math.floor(C.Crops[id].seed * 6 * 0.75)) -- also seeds that Marla would not sell yet
			add("scrap", 10, 210)
			add("ammo", 1, 60)
		end
		ev.today.stock = list
	end
	State:SetAttribute("Stock", Http:JSONEncode(ev.today.stock))
end
kinds.merchant = { where = byRoad, begin = shop }
kinds.black = { where = byPoint({ 2, 3 }, 20, 70, 18), begin = shop }
function M.calls.trade(plr, i)
	local q = ev.today and ev.today.stock and type(i) == "number" and ev.today.stock[i]
	if not q or not live.shop or not near(plr, live.shop.Position, 24) then return false, "The trader is gone" end
	if took(plr, "buy" .. i) then return false, "You already bought that" end
	if q[1] == "ammo" and not W.ammo[plr] then return false end
	if not Data.spend(plr, q[3], "traders") then return false, "Not enough coins" end
	book(plr)["buy" .. i] = true
	pay(plr, { { q[1], q[2] } })
	Data.touch(plr)
	Ledger.did(plr, "event", ev.today.kind)
	return true, "Bought " .. (q[1] == "ammo" and "ammo" or (q[2] > 1 and q[2] .. " " or "") .. C.itemName(q[1]))
end

kinds.convoy = { where = byRoad, begin = function(at)
	local names = { "WR_Van", "WR_Patrol", "WR_Pickup" }
	for i = 1, 3 do
		local spot = ground(at + V((i - 2) * 17, 0, (i % 2) * 9 - 4))
		local cf = CF(spot) * CFrame.Angles(0, i * 1.1 + at.X, 0)
		place({ "EV_TRUCK", names[i] }, cf * CF(0, -0.3, 0) * CFrame.Angles(0, 0, i == 2 and 0.12 or 0))
		local h = handle(cf * CF(6.5, 3, 0))
		h:SetAttribute("Key", "truck" .. i)
		prompt(h, "Search", "Convoy truck", 1.6, function(plr) claim(plr, "truck" .. i, { { "scrap", rng:NextInteger(3, 5) }, { "coins", coins(22) }, { "ammo", 1 } }, "Convoy truck", h.Position) end)
	end
	smoke(CF(at + V(0, 4, 0)), rgb(60, 58, 56))
	horde(at, 3 + party(), 22, 1.2)
end }
kinds.shipment = { where = byRoad, begin = function(at)
	for i = 1, 3 do
		local spot = i == 2 and at or open(at.X, at.Z, 14, 45, 8) or ground(at + V(i * 9, 0, 6))
		local cf = CF(spot) * CFrame.Angles(0, i * 2.2, 0)
		place({ "EV_SHIPMENT", "P_CRATE" }, cf, 0.75)
		local h = handle(cf * CF(0, 2.5, -2.4))
		h:SetAttribute("Key", "box" .. i)
		prompt(h, "Open", "Farm supplies", 1.2, function(plr) claim(plr, "box" .. i, { { "seed_" .. crop(plr), rng:NextInteger(3, 4) }, { "coins", coins(18) } }, "Farm supplies", h.Position) end)
	end
end }
kinds.distress = { where = byPoint({ 1, 2 }, 25, 80, 16), begin = function(at)
	local who = actor("NPC_WREN", "Stranded Survivor", "Needs help", at, V(0, 0, -1))
	who:SetAttribute("Tint", rgb(190, 170, 140))
	local flare = place({ "EV_FLARE", "PR_Barrier" }, CF(at + V(5, 0, 2)), 0.4)
	flare.Name = "Flare"
	smoke(CF(at + V(5, 1.5, 2)), rgb(255, 70, 50))
	local free = live.today.done == true
	prompt(who, "Talk", "Stranded Survivor", 0, function(plr)
		if not free then return Data.toast(plr, "Help! Get rid of the zombies first", "bad") end
		if took(plr, "saved") then return Data.toast(plr, "Thank you again. I'll be on my way") end
		local friend = N.Order[rng:NextInteger(1, #N.Order)]
		if claim(plr, "saved", { { "coins", coins(110) } }, "Survivor saved", who.Position) then
			Town.befriend(plr, friend, 25)
			Data.toast(plr, "The survivor is " .. N.List[friend].name .. "'s friend. They like you more now", "heart")
		end
	end)
	if not free then
		horde(at, 5 + party() * 2, 18, 1.2, function()
			free, live.today.done = true, true
			tell("The survivor is safe. Talk to them", "good")
		end)
	end
end }
kinds.airdrop = { where = byPoint({ 1, 2, 3 }, 30, 110, 18), begin = function(at, _, again)
	local function land()
		local cf = CF(at) * CFrame.Angles(0, at.X, 0)
		place({ "EV_SUPPLY", "P_CRATE" }, cf)
		if RS.Assets:FindFirstChild("EV_PARACHUTE_DOWN") then place({ "EV_PARACHUTE_DOWN" }, cf * CF(13, 0, 3)) end
		smoke(CF(at + V(3, 4, -1.5)), rgb(255, 96, 40))
		local h = handle(cf * CF(0, 3, -3.6))
		h:SetAttribute("Key", "drop")
		prompt(h, "Open", "Supply drop", 3, function(plr)
			claim(plr, "drop", { { "coins", coins(70) }, { "scrap", 5 }, { "sunstone", 1 }, { "crate_rusty", 1 }, { "ammo", 1 } }, "Supply drop", h.Position)
		end)
		local pack = horde(at, 7 + party() * 2, 70, 1.35)
		lure(pack, at)
	end
	if again and live.today.landed then return land() end
	live.tick = function(hour)
		if hour < 8 or live.flown then return end
		live.flown = true
		local mine = run
		local way = CFrame.Angles(0, rng:NextNumber(0, 6.28), 0).LookVector
		Net.Fx:FireAllClients("Airdrop", at, way)
		tell("A plane! Watch where the parachute comes down", "gold")
		task.delay(24, function() -- as long as Client.Events takes to bring it down
			if run ~= mine then return end
			live.today.landed = true
			land()
			tell("The supply drop has landed. Follow the smoke", "gold")
		end)
	end
end }
kinds.infest = { where = function()
	local list = {}
	for _, p in P.Points do if p.danger <= (ev.today.day < 8 and 2 or 3) and not Roam.done[p.id] then table.insert(list, p) end end
	rng:Shuffle(list)
	for _, p in list do
		local at = Roam.spot(p, 9)
		if at then return at, p.name end
	end
	return nil
end, begin = function(at, name)
	if live.today.done then return end
	for i = 1, 3 do
		local o = V(math.cos(i * 2.1), 0, math.sin(i * 2.1)) * 7
		local m = place({ "Z_POD" }, CF(ground(at + o)), 0.6 + i * 0.12)
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CanCollide = false end end
	end
	smoke(CF(at + V(0, 3, 0)), rgb(120, 170, 60))
	horde(at, 11 + party() * 3, 20, 1.6, function(pos)
		live.today.done = true
		mark("event")
		for _, q in Z.people() do
			if (flat(q.pos) - flat(at)).Magnitude < 160 then claim(q.plr, "nest", { { "coins", coins(120) }, { "scrap", 4 } }, name .. " is clean again", pos) end
		end
		Z.drop(pos + V(4, 0, 0), "army")
	end)
end }
kinds.crystal = { where = byPoint({ 1, 2 }, 25, 100, 26), begin = function(at)
	for i = 1, 5 do
		local a = i * 1.2566
		local spot = ground(at + V(math.cos(a), 0, math.sin(a)) * 10)
		local m = place({ "EV_CRYSTAL", "N_CRYSTAL" }, CF(spot) * CFrame.Angles(0, a, 0), 0.5 + i % 2 * 0.12)
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		m:SetAttribute("Hum", true)
		local h = handle(CF(spot + V(-math.cos(a), 0.4, -math.sin(a)) * 5 + V(0, 2.4, 0)))
		h:SetAttribute("Key", "cr" .. i)
		prompt(h, "Chip", "Glowing crystal", 1.4, function(plr)
			-- 30% each. Whoever had no luck on the first four gets one from the fifth
			local got = book(plr)
			local n = 0
			for k = 1, 5 do if got["cr" .. k] then n += 1 end end
			local lucky = not got["cr" .. i] and (rng:NextNumber() < 0.3 or n == 4 and not got.essence)
			local items = { { "coins", coins(14) } }
			if lucky then table.insert(items, { essence(), 1 }) end
			if claim(plr, "cr" .. i, items, lucky and "An Essence!" or "Crystal dust", h.Position) and lucky then got.essence = true end
		end)
	end
end }
kinds.radio = { where = byPoint({ 1, 2 }, 25, 90, 18), begin = function(at)
	local cf = CF(at) * CFrame.Angles(0, at.Z, 0)
	local h
	if RS.Assets:FindFirstChild("EV_TRANSMITTER") then
		place({ "EV_TRANSMITTER" }, cf)
		h = handle(cf * CF(3, 3, -3.5))
	else
		place({ "P_CRATE" }, cf, 0.6)
		part(V(0.5, 15, 0.5), cf * CF(0, 9, 0), rgb(110, 96, 84))
		for i = 1, 3 do part(V(5 - i, 0.25, 0.25), cf * CF(0, 8 + i * 2.4, 0), rgb(110, 96, 84)) end
		local tip = part(V(0.9, 0.9, 0.9), cf * CF(0, 16.8, 0), rgb(255, 75, 58), Enum.Material.Neon, "beacon")
		tip.Shape = Enum.PartType.Ball
		h = handle(cf * CF(0, 3, -3))
	end
	h:SetAttribute("Static", true) -- Client.Events makes it crackle
	local function cache()
		h:SetAttribute("Static", nil)
		local t = live.today
		if not t.cache then
			local spot = open(at.X, at.Z, 70, 150, 8) or open(at.X, at.Z, 20, 70, 6) or ground(at + V(20, 0, 0))
			t.cache = { spot.X, spot.Y, spot.Z }
		end
		local spot = V(t.cache[1], t.cache[2], t.cache[3])
		local box = place({ "CC_NORTHLINE", "P_CRATE" }, CF(spot))
		local q = handle(CF(spot + V(0, 2.6, -2.5)))
		q:SetAttribute("Key", "cache")
		prompt(q, "Open", "Hidden cache", 2, function(plr) claim(plr, "cache", { { "coins", coins(85) }, { essence(), 1 }, { "scrap", 4 }, { "ammo", 1 } }, "Hidden cache", spot + V(0, 3, 0)) end)
		mark("event", spot, "Hidden Cache", "The transmitter was sending this spot", "📦", E.Rarities.uncommon.color)
		horde(spot, 3 + party(), 24, 1.2)
		return box
	end
	if live.today.done then return cache() end
	local p
	p = prompt(h, "Tune", "Broken transmitter", 4, function(plr)
		if live.today.done then return end
		live.today.done = true
		p.Enabled = false
		cache()
		tell(plr.DisplayName .. " tuned the transmitter. It was hiding a location: look at the map", "gold")
	end)
end }
kinds.elite = { where = byPoint({ 1, 2, 3 }, 30, 120, 14), begin = function(at)
	if live.today.done then return end
	local kind = ev.today.day >= C.Zombies.husk.from and "husk" or "brute"
	local z = Z.make(kind, ev.today.day, at, V(0, 0, -1), 4.5 + party() * 1.5)
	z.root:SetAttribute("Ruin", true)
	z.root:SetAttribute("Elite", true)
	z.home, z.stage, z.wait, z.speed = at, "roam", 0, z.speed * 1.25
	z.damage *= 1.25
	table.insert(live.packs, { list = { z }, at = at, far = true })
	z.roam = function()
		live.today.done = true
		mark("event")
		for _, q in Z.people() do
			if (q.pos - z.pos).Magnitude < 170 then claim(q.plr, "elite", { { "coins", coins(170) }, { "sunstone", 2 }, { essence(), 1 } }, "The Wandering Elite fell", z.pos) end
		end
		Z.drop(z.pos + V(4, 0, 0), "army")
	end
	-- it walks from place to place, and the mark follows
	local goal, moved, before = nil, 0, z.pos
	live.tick = function()
		if z.dead or os.clock() - moved < 4 then return end
		moved = os.clock()
		if not goal or (flat(goal) - flat(z.pos)).Magnitude < 40 or (z.pos - before).Magnitude < 1.5 then
			local list = {}
			for _, p in P.Points do
				local d = (V(p.x, 0, p.z) - flat(z.pos)).Magnitude
				if d > 90 and d < 700 then table.insert(list, V(p.x, 0, p.z)) end
			end
			goal = #list > 0 and list[rng:NextInteger(1, #list)] or at
		end
		before = z.pos
		local way = flat(goal) - flat(z.pos)
		local home = z.pos + way.Unit * math.min(30, way.Magnitude)
		if not safe(home) then z.home, z.wait = home, 0 else goal = nil end
		z.hurry = true
		mark("event", z.pos, "Wandering Elite", "It keeps moving. The mark follows it", "💀", E.Rarities.rare.color)
	end
end }
kinds.evac = { where = byPoint({ 1, 2 }, 25, 80, 14, { "camp", "drivein", "fair", "motel", "city" }), begin = function(at)
	if live.today.done then return end
	local list, leader = {}, nil
	local looks = { "NPC_PELL", "NPC_MARLA", "NPC_OSRIC" }
	for i = 1, 3 do
		local r = actor(looks[i], "Survivor", "Wants to reach Mossbrook", ground(at + V(i * 4 - 8, 0, i % 2 * 3)), V(0, 0, -1))
		r:SetAttribute("Tint", rgb(196, 180, 156))
		list[i] = { root = r, pos = r.Position, stuck = 0 }
		prompt(r, "Lead the way", "Survivor", 0, function(plr)
			leader = plr
			tell(plr.DisplayName .. " leads the survivors to Mossbrook. Stay close and keep zombies away", "good")
			mark("event", TOWN, "Bring Them Here", "Lead the survivors into Mossbrook", "🚸", E.Rarities.rare.color)
		end)
	end
	local far, sprung = (flat(at) - TOWN).Magnitude, 0
	live.step = function(dt, people)
		if live.today.done then return end
		local lead = nil
		for _, q in people do if q.plr == leader then lead = q end end
		local head = list[1].pos
		if not lead or (lead.pos - head).Magnitude > 190 then return end
		for _, z in Z.alive do if z.roam and not z.def.prop and (z.pos - head).Magnitude < 24 then return end end -- too scared to move
		-- two ambushes on the way
		local left = (flat(head) - TOWN).Magnitude
		if sprung < 2 and left < far * (sprung == 0 and 0.72 or 0.45) and left > 420 then
			sprung += 1
			local spot = open(head.X, head.Z, 45, 70, 6) or head + V(50, 0, 0)
			lure(horde(spot, 4 + party(), 10, 1.2), head)
			tell("Ambush! Protect the survivors", "bad")
		end
		for i, s in list do
			local goal = lead.pos - (flat(lead.pos - s.pos).Magnitude > 0.1 and flat(lead.pos - s.pos).Unit or V(0, 0, 1)) * (4 + i * 3.4)
			local to = flat(goal - s.pos)
			if to.Magnitude > 1.5 then
				local way, clear = to.Unit, nil
				for _, turn in s.stuck > 3 and { 0 } or { 0, 40, -40, 80, -80 } do
					local d = CFrame.Angles(0, math.rad(turn), 0) * way
					if s.stuck > 3 or not workspace:Raycast(s.pos + V(0, 3, 0), d * 3.2, solid) then clear = d break end
				end
				if clear then
					local new = s.pos + clear * math.min((to.Magnitude > 30 and 30 or 19) * dt, to.Magnitude)
					local hit = workspace:Raycast(V(new.X, s.pos.Y + 7, new.Z), V(0, -30, 0), solid)
					if hit and (hit.Position.Y - s.pos.Y < 4 or s.stuck > 3) then
						s.pos = hit.Position
						s.stuck = math.max(0, s.stuck - dt * (s.stuck > 3 and 1 or 3))
					else s.stuck += dt end
				else s.stuck += dt end
				s.root.CFrame = CFrame.lookAlong(s.pos, way)
			end
		end
		if left < 330 then
			live.today.done = true
			mark("event")
			for _, q in people do
				if (q.pos - head).Magnitude < 170 then
					if claim(q.plr, "evac", { { "coins", coins(190) }, { "seed_" .. crop(q.plr), 6 }, { "sunstone", 1 } }, "Survivors brought home", head) then
						for _, id in N.Order do Town.befriend(q.plr, id, 12) end
					end
				end
			end
			for _, s in list do
				local pr = s.root:FindFirstChildOfClass("ProximityPrompt")
				if pr then pr:Destroy() end
				s.root:SetAttribute("Role", "Safe at last")
			end
		end
	end
end }
kinds.research = { where = function()
	local p
	for _, q in P.Points do if q.id == "station" then p = q end end
	local at = Roam.spot(p, 14) or open(p.x, p.z, p.r, p.r + 60, 14)
	return at, p.name
end, begin = function(at)
	local pod = place({ "EV_CRYSTAL", "N_CRYSTAL" }, CF(at), 0.6)
	pod.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	pod:SetAttribute("Hum", true)
	local on, need = live.today.consoles or {}, 3
	live.today.consoles = on
	local h = handle(CF(at + V(0, 3, -5)))
	h:SetAttribute("Key", "lab")
	local open_ = prompt(h, "Take", "Research samples", 2, function(plr)
		local body, power = C.CropOrder[rng:NextInteger(1, #C.CropOrder)], C.CropOrder[rng:NextInteger(1, #C.CropOrder)]
		claim(plr, "lab", { { C.mixId(body, power, 4), 1 }, { essence(), 1 }, { essence(), 1 }, { essence(), 1 }, { "sunstone", 3 } }, "Research breakthrough", at + V(0, 5, 0))
	end)
	local function count(): number local n = 0 for i = 1, need do if on[tostring(i)] then n += 1 end end return n end
	open_.Enabled = count() >= need
	for i = 1, need do
		local a = i * 2.094
		local spot = ground(at + V(math.cos(a), 0, math.sin(a)) * 13)
		local cf = facing(spot, at)
		part(V(3, 3.2, 1.6), cf * CF(0, 1.6, 0), rgb(84, 92, 96))
		local screen = part(V(2.5, 1.5, 0.2), cf * CF(0, 3.6, 0.3) * CFrame.Angles(0.35, 0, 0), on[tostring(i)] and rgb(120, 255, 170) or rgb(255, 110, 70), Enum.Material.Neon)
		local c = handle(cf * CF(0, 3, 2.2))
		local p
		p = prompt(c, "Start", "Console " .. i, 2.5, function(plr)
			if on[tostring(i)] then return end
			on[tostring(i)] = true
			p.Enabled, screen.Color = false, rgb(120, 255, 170)
			local n = count()
			tell(n < need and "Console " .. i .. " is running. " .. need - n .. " to go" or "The lab opened its samples!", "gold")
			open_.Enabled = n >= need
			lure(horde(at, 3 + party(), 45, 1.3), plr.Character and plr.Character:GetPivot().Position or at)
		end)
		p.Enabled = not on[tostring(i)]
	end
end }

local function clearEvent()
	run += 1
	for _, pack in live.packs or {} do
		for _, z in pack.list do
			if not z.dead then
				z.dead = true
				Z.alive[tostring(z.id)] = nil
				z.root:Destroy()
			end
		end
	end
	for _, a in live.actors or {} do a:Destroy() end
	folder:ClearAllChildren()
	live = { packs = {}, actors = {} }
	State:SetAttribute("Stock", nil)
	table.clear(marks)
	mark("event")
end

-- THE ROLLS --------------------------------------------------------------------------------------------
local function weighted(order: { string }, weight): string?
	local sum = 0
	for _, id in order do sum += weight(id) end
	if sum <= 0 then return nil end
	local r = rng:NextNumber(0, sum)
	for _, id in order do
		r -= weight(id)
		if r < 0 then return id end
	end
	return order[#order]
end
local function hardNight(day: number): boolean return C.boss(day) ~= nil and C.boss(day) ~= false end
local function rollWeather(day: number): string
	return weighted(E.WeatherOrder, function(id)
		local w = E.Weather[id]
		if day < (w.from or 1) or w.hard and hardNight(day) or id ~= "clear" and id == State:GetAttribute("Weather") then return 0 end
		return w.weight
	end) or "clear"
end
-- An event of the day's rarity. When that rarity has nothing left to give, the next more common one is tried
local function rollKind(day: number, calm: boolean): string?
	if day < E.From then return nil end
	local r, at = rng:NextInteger(1, 100), 1
	for i, id in E.Rarity do
		r -= E.Rarities[id].share
		if r <= 0 then at = i break end
	end
	if day <= E.OnlyCommon then at = 1 end
	for i = at, 1, -1 do
		local id = weighted(E.DayOrder, function(k)
			local e = E.Day[k]
			return (e.rarity ~= E.Rarity[i] or day < (e.from or 1) or k == ev.last or e.hard and calm) and 0 or 1
		end)
		if id then return id end
	end
	return nil
end
local function rollNight(day: number, calm: boolean): string?
	if day < C.EventFrom or hardNight(day) or rng:NextNumber() >= C.EventChance then return nil end
	return weighted(C.EventOrder, function(id)
		local e = C.Events[id]
		return (day < (e.from or 1) or id == ev.lastNight or e.hard and calm) and 0 or e.weight
	end)
end
-- market news stays for a few days, so it is a plan of its own: { kind, crop, from, to }
local function rollMarket(day: number, want: string?)
	if ev.market and day > ev.market.to then ev.market = nil end
	if not want and (ev.market or day < 2 or rng:NextNumber() >= E.MarketChance) then return end
	local kind = want or weighted(E.MarketOrder, function(id) return id == ev.lastMarket and 0 or E.Market[id].weight end)
	local q, id = E.Market[kind], nil
	if q.crop then
		local list = {}
		for i, c in C.CropOrder do
			local d = C.Crops[c]
			-- early on only what a new farm can grow
			if (q.ahead ~= "grow" or d.days <= 4) and (d.hearts == 0 or day > 6) then table.insert(list, c) end
		end
		id = list[rng:NextInteger(1, #list)]
	end
	local ahead = q.ahead == "grow" and C.Crops[id].days + 1 or q.ahead
	ev.market = { kind = kind, crop = id, from = day + ahead, to = day + ahead + q.long - 1 }
	if q.order then ev.market.count = rng:NextInteger(12, 16) end
	ev.lastMarket = kind
end
local function deals(day: number)
	for k in State:GetAttributes() do if k:sub(1, 5) == "Deal_" then State:SetAttribute(k, nil) end end
	local w = E.Weather[ev.today.weather]
	if w.essence then State:SetAttribute("Deal_essence", w.essence) end
	local m = ev.market
	if not m or day < m.from or day > m.to then return end
	local q = E.Market[m.kind]
	if m.kind == "shortage" then State:SetAttribute("Deal_sell_" .. m.crop, q.up) end
	for _, id in q.sells or {} do State:SetAttribute("Deal_sell_" .. id, q.up) end
	if q.scrap then State:SetAttribute("Deal_scrap", q.scrap) end
	if q.seeds then State:SetAttribute("Deal_seed_" .. m.crop, q.seeds) end
	if q.shops then State:SetAttribute("Deal_shops", q.shops) end
	if q.shed then State:SetAttribute("Deal_shed", q.shed) end
end
-- Pell's order while the town is short of food. Server.Town asks
function Town.special()
	local m, day = ev.market, State:GetAttribute("Day")
	if not m or not E.Market[m.kind].order or day < m.from or day > m.to then return nil end
	return m.crop, m.count, math.floor(C.Crops[m.crop].sell * m.count * E.OrderPay)
end
local function when(day: number, at: number): string
	local n = at - day
	return n <= 1 and "tomorrow" or "in " .. n .. " days"
end
local function marketLine(day: number): string?
	local m = ev.market
	if not m then return nil end
	local q = E.Market[m.kind]
	local name = m.crop and C.Crops[m.crop].name or ""
	if m.crop and q.order then name = m.count .. " " .. name end
	local function fill(text) return (text:gsub("{(%a+)}", { crop = name, when = when(day, m.from) })) end
	if day < m.from then return fill(q.soon) end
	return fill(q.now) .. (m.to > day and " Tomorrow too." or m.to > m.from and " Last day." or "")
end
local function news(day: number)
	local t = ev.today
	local list = {}
	local w = E.Weather[t.weather]
	table.insert(list, { k = "weather", i = w.icon, h = w.name, t = w.say })
	if t.kind then
		local e = E.Day[t.kind]
		table.insert(list, { k = "event", i = e.icon, h = e.name, t = e.say:format(t.near), r = e.rarity, todo = e.todo, at = "event" })
	end
	local line = marketLine(day)
	if line then table.insert(list, { k = "market", i = E.Market[ev.market.kind].icon, h = "Market", t = line }) end
	local e = C.Events[t.night or ""]
	local boss = C.boss(day)
	if e then table.insert(list, { k = "night", i = e.icon, h = "Tonight: " .. e.name, t = e.desc .. " " .. e.tip .. ".", hard = e.hard })
	elseif boss then table.insert(list, { k = "night", i = "👑", h = "Tonight: " .. C.Zombies[boss].name, t = "Something huge is on its way to the Heart Tree. Fill the tree with sunlight and repair every gate.", hard = true })
	else table.insert(list, { k = "night", i = "🌙", h = "Tonight", t = "No special warnings. " .. C.threat(day) }) end
	local n = E.Weather[ev.next]
	table.insert(list, { k = "next", i = n.icon, h = "Tomorrow", t = n.name .. (hardNight(day + 1) and ". A boss is expected tomorrow night." or " expected.") })
	State:SetAttribute("News", Http:JSONEncode(list))
end

-- THE DAY -------------------------------------------------------------------------------------------------
-- again: this day was already rolled, and the farm was loaded in the middle of it
function M.dawn(day: number, again: boolean)
	clearEvent()
	local f = M.force
	M.force = {}
	local old = ev.today
	local same = again and old and old.day == day
	if not same then
		local weather = f.weather or day > 1 and ev.next or "clear"
		-- a warning given yesterday stands, unless there was none
		ev.today = { day = day, uid = Http:GenerateGUID(false):sub(1, 12), weather = E.Weather[weather] and weather or "clear" }
		rollMarket(day, f.market)
		local calm = E.Weather[ev.today.weather].hard == true or hardNight(day)
		local kind = f.kind or rollKind(day, calm)
		if kind then
			local ok, at, name = pcall(kinds[kind].where)
			if ok and at then
				ev.today.kind, ev.today.near = kind, name
				ev.today.at = { math.floor(at.X * 10) / 10, math.floor(at.Y * 100) / 100, math.floor(at.Z * 10) / 10 }
				ev.last = kind
				calm = calm or E.Day[kind].hard == true
			else warn("No room for event", kind, not ok and at or "") end
		end
		ev.today.night = f.night or rollNight(day, calm)
		ev.lastNight = ev.today.night
		State:SetAttribute("Weather", ev.today.weather)
		ev.next = rollWeather(day + 1)
	end
	local t = ev.today
	State:SetAttribute("EventId", t.uid)
	State:SetAttribute("Weather", t.weather)
	State:SetAttribute("Event", t.night)
	deals(day)
	live.today = t
	if t.kind and t.at and kinds[t.kind] then
		local e, at = E.Day[t.kind], V(t.at[1], t.at[2], t.at[3])
		if not t.done then mark("event", at, e.name, e.todo, e.icon, E.Rarities[e.rarity].color) end
		local ok, err = pcall(kinds[t.kind].begin, at, t.kind == "infest" and t.near or t.kind, same)
		if not ok then warn("event error", t.kind, err) end
	end
	news(day)
	Ledger.say(string.format("day %d: weather %s, event %s, market %s, night %s", day, t.weather, t.kind or "none", ev.market and ev.market.kind or "none", t.night or "none"))
end

local function roofed(pos: Vector3): boolean return workspace:Raycast(pos + V(0, 2, 0), V(0, 90, 0), solid) ~= nil end
local nextBolt, nextBurn = 0, 0
function M.tick(_dt: number, hour: number)
	local t = ev.today
	if not t then return end
	if live.tick then
		local ok, err = pcall(live.tick, hour)
		if not ok then warn("event tick", err) live.tick = nil end
	end
	local now = os.clock()
	if t.weather == "heat" and hour >= E.HeatHour and not t.dried then
		t.dried = true
		if Farm.heat() > 0 then tell("The heat dried out your fields. Water them again and they grow twice tonight", "gold") end
	elseif t.weather == "thunder" and now > nextBolt and hour < C.DuskHour - 0.3 then
		nextBolt = now + rng:NextNumber(5, 9)
		local list = {}
		for _, q in Z.people() do if not safe(q.pos) then table.insert(list, q) end end
		local q = list[rng:NextInteger(1, math.max(1, #list))]
		if q then
			local at = ground(q.pos + V(rng:NextNumber(-13, 13), 0, rng:NextNumber(-13, 13)))
			Net.Fx:FireAllClients("Bolt", at, 1.7) -- the ground sparks first
			task.delay(1.7, function()
				if State:GetAttribute("Phase") ~= "Day" then return end
				for _, o in Z.people() do
					if (o.pos - at).Magnitude < 10 and not roofed(o.pos) then
						o.hum:TakeDamage(math.min(22, math.max(0, o.hum.Health - 5))) -- it hurts, but it never finishes anyone
						Net.Fx:FireClient(o.plr, "Hurt", at)
					end
				end
				for _, z in table.clone(Z.alive) do if z.roam and not z.dead and (z.pos - at).Magnitude < 10 then Z.damage(z, 120) end end
			end)
		end
	elseif t.weather == "toxic" and now > nextBurn then
		nextBurn = now + E.Toxic.every
		for _, q in Z.people() do
			local out = not safe(q.pos) and not roofed(q.pos)
			q.plr:SetAttribute("Toxic", out or nil)
			if out and q.hum.Health > E.Toxic.floor then q.hum:TakeDamage(math.min(E.Toxic.hurt, q.hum.Health - E.Toxic.floor)) end
		end
	end
end
function M.dusk()
	clearEvent()
	State:SetAttribute("Weather", "clear")
	for _, plr in Players:GetPlayers() do plr:SetAttribute("Toxic", nil) end
end
function M.survived()
	local e = C.Events[State:GetAttribute("Event") or ""]
	if e and e.crate then
		for _, plr in Players:GetPlayers() do
			Data.give(plr, "crate_" .. e.crate, 1)
			Net.Push:FireClient(plr, "Found", e.crate, nil, false)
		end
	end
end
-- Studio only, from the hacks panel: this day again, with something chosen
function M.test(q)
	if State:GetAttribute("Phase") ~= "Day" or not ev.today then return end
	local t = ev.today
	M.force = { kind = q.kind or t.kind, weather = q.weather or t.weather, night = q.night or t.night, market = q.market }
	ev.next = nil
	M.dawn(State:GetAttribute("Day"), false)
end
function M.export(w) w.events = ev end
function M.import(w)
	if type(w.events) == "table" then ev = w.events end
end

-- EVERY TENTH OF A SECOND: event zombies and followers walk
function M.start()
	State:SetAttribute("Marks", "[]")
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.1)
			local now = os.clock()
			local dt = math.min(now - last, 0.3)
			last = now
			if State:GetAttribute("Phase") ~= "Day" or not live.packs then continue end
			if #live.packs == 0 and not live.step then continue end
			local people = Z.people()
			for _, pack in live.packs do
				for _, z in pack.list do
					if z.dead then continue end
					local close = pack.far == true
					for _, q in people do close = close or (q.pos - z.pos).Magnitude < 260 end
					if close then
						local ok, err = pcall(Roam.step, z, dt, now, people)
						if not ok then warn("event zombie error", err) end
					end
				end
			end
			if live.step then
				local ok, err = pcall(live.step, dt, people)
				if not ok then warn("event step", err) live.step = nil end
			end
		end
	end)
	-- the farmhouse radio
	local home = folder
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Radio", workspace
	local floor = workspace:Raycast(V(459, 7, -259), V(0, -8, 0), solid)
	local cf = CF(459, floor and floor.Position.Y or 3, -259) * CFrame.Angles(0, math.pi, 0)
	part(V(3.4, 2.4, 2.4), cf * CF(0, 1.2, 0), rgb(112, 88, 64), Enum.Material.WoodPlanks)
	if RS.Assets:FindFirstChild("EV_RADIO") then place({ "EV_RADIO" }, cf * CF(0, 2.4, 0))
	else
		part(V(2.6, 1.5, 1), cf * CF(0, 3.15, 0), rgb(92, 104, 84))
		part(V(1, 1, 0.1), cf * CF(-0.6, 3.15, -0.52), rgb(38, 36, 34))
		part(V(1, 0.4, 0.1), cf * CF(0.6, 3.5, -0.52), rgb(255, 203, 92), Enum.Material.Neon)
		for i = 0, 1 do part(V(0.3, 0.3, 0.2), cf * CF(0.35 + i * 0.5, 2.9, -0.55), rgb(38, 36, 34)) end
		part(V(0.08, 2.4, 0.08), cf * CF(1.1, 5, 0.2) * CFrame.Angles(0, 0, -0.25), rgb(180, 180, 176))
	end
	local h = handle(cf * CF(0, 3.2, -1.2), "Speaker")
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText, p.MaxActivationDistance, p.RequiresLineOfSight = "Listen", "Emergency Radio", 11, false
	p.Parent = h
	p.Triggered:Connect(function(plr) Net.Push:FireClient(plr, "Radio") end)
	folder = home
end
return M
