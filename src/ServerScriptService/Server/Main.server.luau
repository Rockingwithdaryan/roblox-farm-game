-- Starts every system and runs the day and night cycle. On a public server it runs the depot instead.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Server = script.Parent
local Data = require(Server.Data)
local Ledger = require(Server.Ledger)
local Farm = require(Server.Farm)
local Box = require(Server.Box)
local Z = require(Server.Zombies)
local T = require(Server.Turrets)
local W = require(Server.Combat)
local Town = require(Server.Town)
local Rewards = require(Server.Rewards)
local Roam = require(Server.Roam)
local Scavenge = require(Server.Scavenge)
local Titans = require(script.Parent.Titans)
local Events = require(Server.Events)
local State = RS.State
local Net = RS.Net
local Travel = require(Server.Travel)
local Lobby = require(Server.Lobby)

for k, v in { Phase = "Day", Hour = C.DawnHour, Day = 1, TreeLevel = 1, TreeHP = C.Tree.baseHP, TreeMax = C.Tree.baseHP, Sun = 0, Wave = 0, Waves = 0, Left = 0, Weather = "clear", Turrets = 0, TurretCap = C.Tree.turretCap, Lanes = "", HouseLevel = 1, HouseWall = 1, HouseFloor = 1 } do
	if k ~= "Phase" then State:SetAttribute(k, v) end
end
Data.start()
if Travel.role() == "Lobby" then Lobby.run() end
State:SetAttribute("Role", "Farm")
State:SetAttribute("Phase", "Day") -- the players' screens wait for this

local Barrier = require(Server.Barrier)
Barrier.setup()

Farm.openField(1)
Farm.setupChests()
Z.setupGates()
Z.setGates(0)
Town.setup()
Town.setupSpots()
Farm.setupWrecks()
Town.onShed = function(id)
	T.refresh()
	if id == "press" then for _, plr in Players:GetPlayers() do W.refill(plr) end end
end

-- Sleeping: once everyone is in bed the day rushes by, and each sleeper is paid for the hours they gave up.
local asleep = {} -- player = { hour, position }
local rushing = false
local function checkSleep()
	local n, all = 0, 0
	for _, plr in Players:GetPlayers() do
		if Data.get(plr) then
			all += 1
			if asleep[plr] then n += 1 end
		end
	end
	if n > 0 and n >= all and not rushing then
		rushing = true
		Net.Push:FireAllClients("Slept")
	end
	return n, all
end
-- The bed asks first: sleeping skips the rest of the day.
Farm.askSleep = function(plr)
	if State:GetAttribute("Phase") ~= "Day" or rushing or not Data.get(plr) then return end
	if asleep[plr] then return Farm.onSleep(plr) end
	if C.learning(Data.get(plr)) then return Data.toast(plr, "Finish Juniper's tutorial first. Sleeping skips the whole day", "bad") end
	local hour = State:GetAttribute("Hour")
	if hour > C.Sleep.latest then return Farm.onSleep(plr) end
	local hours = math.floor(C.DuskHour - hour + 0.5)
	local dry = 0
	for _, p in Farm.plots do if p.crop and p.stage < 3 and not p.wet then dry += 1 end end
	Net.Push:FireClient(plr, "AskSleep", hours, C.sleepCoins(hours, State:GetAttribute("Day")), math.floor(hours * C.Sleep.damage * 100 + 0.5), dry)
end
Farm.onSleep = function(plr)
	local char = plr.Character
	if State:GetAttribute("Phase") ~= "Day" or rushing or not char or not Data.get(plr) then return end
	if asleep[plr] then
		asleep[plr] = nil
		return Data.toast(plr, "You got up")
	end
	if State:GetAttribute("Hour") > C.Sleep.latest then return Data.toast(plr, "It is too late to sleep. Night is almost here", "bad") end
	asleep[plr] = { hour = State:GetAttribute("Hour"), at = char:GetPivot().Position }
	local n, all = checkSleep()
	if n < all then Data.toast(nil, plr.DisplayName .. " is resting (" .. n .. " of " .. all .. "). Night comes early once everyone sleeps") end
end
Roam.start()
Scavenge.start()
Titans.start()
Events.start()
T.start()
W.start()

local inNight = false -- a night is being fought. Whoever leaves now comes back to its first wave, with the tree as hurt as it is
local over = false -- the tree died: there is no farm left to save
local started = false -- until the farm has begun its day there is nothing new to save, and the old save must not be touched
local function world()
	if over or not started then return nil end
	local w = { day = State:GetAttribute("Day"), treeLevel = State:GetAttribute("TreeLevel"), treeHP = math.max(1, State:GetAttribute("TreeHP")), treeMax = Z.treeMax(), sun = State:GetAttribute("Sun") }
	Farm.export(w)
	Scavenge.export(w)
	T.export(w)
	Events.export(w)
	w.night = inNight or nil
	w.nightPaid = inNight and Z.paid or nil -- a night that starts again doesn't pay twice for the same boss
	if State:GetAttribute("Phase") == "Day" and not inNight then
		-- how far this day has come and what was already taken, so that joining again doesn't fill everything up
		w.hour = State:GetAttribute("Hour")
		w.today = { order = Town.order, packs = Roam.done, lairs = Titans.done }
		Farm.today(w.today)
	end
	return w
end

local ready = Instance.new("BindableEvent")

local resume, nightFirst = nil, false -- a saved day that was not over yet, or a night to start again
local arrive
local function onCharacter(plr, char)
	local hum = char:WaitForChild("Humanoid")
	task.spawn(function()
		char:WaitForChild("HumanoidRootPart", 5)
		task.wait(0.1)
		arrive(plr)
	end)
	Town.applyPerks(plr)
	task.spawn(function()
		if not plr:HasAppearanceLoaded() then task.wait(1.5) end
		if char.Parent then Rewards.dress(plr) end
	end)
	if W.armed(plr) and W.ammo[plr] then
		task.wait(0.5)
		if W.armed(plr) and W.ammo[plr] then W.hold(plr, W.ammo[plr].held) end
	end
	hum.Died:Once(function()
		local p = Data.get(plr)
		if not p then return end
		local lost = math.min(math.floor(p.coins * C.DownPenalty), C.DownPenaltyMax)
		Ledger.did(plr, State:GetAttribute("Phase") == "Night" and "knockout" or "knockout by day")
		Data.coins(plr, -lost, "knocked out")
		Data.toast(plr, "You were knocked out and dropped " .. lost .. " coins", "bad")
	end)
end

local function onPlayer(plr)
	local p = Data.load(plr)
	if not p then return end
	plr:SetAttribute("Moving", nil)
	-- The farm belongs to whoever led the group. Anyone who arrives first waits for them.
	Data.leader = Data.leader or Travel.leader(plr)
	local waited = 0
	Data.held[plr] = true -- nothing can be bought on a farm that isn't there yet
	while not Data.host and Data.leader and Data.leader ~= plr.UserId and waited < 100 and plr.Parent do waited += task.wait(0.25) end
	if not plr.Parent then return end
	-- the one who owns this farm never came: nobody else's farm is put at risk instead
	if not Data.host and Data.leader and Data.leader ~= plr.UserId then
		Data.toast(plr, "The group's leader didn't arrive. The bus takes you back", "bad")
		return Travel.lobby(plr)
	end
	if not Data.host then Data.host = plr end
	Data.held[plr] = nil
	if plr == Data.host and p.world and not started then
		local w = p.world
		State:SetAttribute("Day", w.day or 1)
		State:SetAttribute("TreeLevel", w.treeLevel or 1)
		State:SetAttribute("TreeMax", Z.treeMax())
		-- the tree has more health than it used to: an old save keeps the same share of it
		State:SetAttribute("TreeHP", w.treeHP and math.min(1, w.treeHP / (w.treeMax or 500 + (w.treeLevel or 1) * 500)) * Z.treeMax() or Z.treeMax())
		State:SetAttribute("Sun", w.sun or 0)
		Farm.import(w)
		Scavenge.import(w)
		-- the house is the only place to sleep, so an older farm that never had a bed gets one
		local bed = Data.count(plr, "decor_bed") > 0
		for _, d in Farm.decor do bed = bed or d.id == "bed" end
		if not bed then
			Data.give(plr, "decor_bed", 1)
			task.delay(12, Data.toast, plr, "There is a bed in your inventory. Place it in your house to sleep", "good")
		end
		T.import(w)
		T.refresh()
		Events.import(w)
		nightFirst = w.night == true
		if nightFirst then Z.repeated(w.nightPaid) end
		if not nightFirst and w.today and w.hour then resume = { hour = w.hour, today = w.today } end
	elseif plr == Data.host and not started then
		Farm.furnish()
	end
	W.setup(plr)
	Rewards.join(plr)
	Data.touch(plr)
	plr.CharacterAdded:Connect(function(char) onCharacter(plr, char) end)
	if plr.Character then task.spawn(onCharacter, plr, plr.Character) end
	-- the clock waits until someone has really finished loading in
	while plr.Parent and plr.Presence ~= Enum.PlayerPresence.Connected do task.wait(0.25) end
	if plr.Parent and not started then started = true ready:Fire() end
end
Players.PlayerAdded:Connect(onPlayer)
for _, plr in Players:GetPlayers() do task.spawn(onPlayer, plr) end
Players.PlayerRemoving:Connect(function(plr)
	local host = plr == Data.host
	Box.leave(plr)
	Rewards.leave(plr)
	local w = world()
	-- the farm leaves with its owner: from now on nobody can take anything from it
	if host then Data.frozen = true end
	Data.save(plr, w, true)
	Data.profiles[plr] = nil
	W.ammo[plr] = nil
	if not host or over then return end
	for try = 1, 3 do
		for _, q in Players:GetPlayers() do
			if not q:GetAttribute("Moving") then
				Data.toast(q, "The owner of this farm left, so the farm closes. The bus takes you back to the depot", "bad")
				task.spawn(Travel.lobby, q)
			end
		end
		task.wait(25)
		if #Players:GetPlayers() == 0 then return end
	end
	for _, q in Players:GetPlayers() do q:Kick("The owner of this farm left. Your own progress is saved.") end
end)
game:BindToClose(function()
	Data.close(started and world() or nil)
end)
-- and every couple of minutes, so a crash costs little
task.spawn(function()
	while true do
		task.wait(140)
		if started and not over and not Data.frozen then
			for _, plr in Players:GetPlayers() do
				if not over and not Data.frozen and Data.profiles[plr] then task.spawn(Data.save, plr, plr == Data.host and world() or nil) end
				task.wait(1.5)
			end
		end
	end
end)

-- Requests from clients ------------------------------------------------------
local calls = Town.calls
for name, fn in Events.calls do calls[name] = fn end
function calls.plot(plr, name, seed) return Farm.interact(plr, name, seed) end
function calls.sleep(plr)
	-- only from the bedside
	local char = plr.Character
	if not char then return false end
	for _, d in Farm.decor do
		if d.id == "bed" and (d.model:GetPivot().Position - char:GetPivot().Position).Magnitude < 18 then
			Farm.onSleep(plr)
			return true
		end
	end
	return false
end
function calls.place(plr, kind, id, pos, yaw)
	if typeof(pos) ~= "Vector3" or pos ~= pos or type(yaw) ~= "number" or not (math.abs(yaw) < 1e4) or type(id) ~= "string" then return false end
	yaw %= 2 * math.pi
	local char = plr.Character
	if not char or (char:GetPivot().Position - pos).Magnitude > (kind == "turret" and C.TurretReach or 60) then return false, "Too far away" end
	if kind == "turret" then return T.place(plr, id, pos, yaw) end
	return Farm.placeDecor(plr, id, pos, yaw)
end
function calls.equip(plr, id) return type(id) == "string" and W.equip(plr, id) end
function calls.draw(plr, on) return W.draw(plr, on == true) end
function calls.reload(plr) return W.reload(plr) end
-- the title screen has been closed
function calls.play(plr) plr:SetAttribute("Playing", true) return true end
function calls.tutorial(plr, n)
	local p = Data.get(plr)
	if type(n) ~= "number" or n ~= n or n % 1 ~= 0 or n <= p.tutorial or n > C.Tutorial.Done or not C.learning(p) and p.tutorial == 0 then return false end
	-- skipping ahead still pays every gift on the way, once
	for at, gift in C.Tutorial.gifts do
		if at > p.tutorial and at <= n then for id, k in gift do if id == "coins" then Data.coins(plr, k, "tutorial") else Data.give(plr, id, k) end end end
	end
	p.tutorial = n
	Data.touch(plr)
	if n == C.Tutorial.Done then Net.Push:FireClient(plr, "Found", "rusty") end
	return true
end
-- the bus back to the depot
function calls.depot(plr)
	if State:GetAttribute("Phase") ~= "Day" then return false, "The bus only runs by day" end
	local w = nil
	if plr == Data.host then
		w = world()
		Data.frozen = true
	end
	return Travel.lobby(plr, w)
end
function calls.hello(plr) Data.touch(plr) W.push(plr) return true end
local rates = setmetatable({}, { __mode = "k" })
Net.Call.OnServerInvoke = function(plr, name, ...)
	-- far more than anyone can press
	local now, q = os.clock(), rates[plr] or { 80, os.clock() }
	rates[plr] = q
	q[1], q[2] = math.min(80, q[1] + (now - q[2]) * 30), now
	if q[1] < 1 then return false end
	q[1] -= 1
	local fn = type(name) == "string" and calls[name]
	if not started then return false end -- nothing counts until the farm has begun its day. The screens ask again by themselves
	if not fn or not Data.get(plr) or plr:GetAttribute("Moving") then return false end
	return fn(plr, ...)
end

-- Health comes back after a few seconds without being hit
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, p in Z.people() do
			if os.clock() - (p.plr:GetAttribute("HitAt") or 0) > 5 then p.hum.Health = math.min(p.hum.MaxHealth, p.hum.Health + math.max(8, p.hum.MaxHealth * 0.05)) end
		end
	end
end)

-- Moves someone to a ring around the Heart Tree at nightfall, or into the middle of the farm at dawn
local function seat(plr, i: number, dawn: boolean)
	local char = plr.Character
	if not char then return end
	local a = (i - 1) / math.max(1, #Players:GetPlayers()) * math.pi * 2 + math.pi / 8 -- clear of the mystery box
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local pos = dawn and C.Yard.home + dir * 7 + Vector3.new(0, 4, 0) or dir * 96 + Vector3.new(0, C.Ground + 4, 0)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.Sit = false end
	pcall(function() plr:RequestStreamAroundAsync(pos, 2) end)
	if char.Parent then char:PivotTo(CFrame.lookAlong(pos, dawn and Vector3.new(0, 0, -1) or dir)) end
end
local function gather(dawn: boolean)
	for i, plr in Players:GetPlayers() do task.spawn(seat, plr, i, dawn) end
end
-- The spawn is on the farm, so anyone who arrives or gets back up at night is put in the arena
function arrive(plr)
	if State:GetAttribute("Phase") == "Night" then seat(plr, table.find(Players:GetPlayers(), plr) or 1, false) end
end

-- Build mode: working on a turret that stands already, and a quick way between the farm and the arena
function calls.turret(plr, model, what, pos, yaw)
	local char = plr.Character
	if typeof(model) ~= "Instance" or type(what) ~= "string" or not char or (char:GetPivot().Position * Vector3.new(1, 0, 1)).Magnitude > C.TurretReach then return false end
	return T.manage(plr, model, what, pos, yaw)
end
function calls.hop(plr)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or State:GetAttribute("Phase") ~= "Day" or rushing then return false end
	local at = char:GetPivot().Position
	local arena = C.inArena(at)
	if not arena and not C.inYard(at, 40) then return false, "Walk back to the farm first" end
	asleep[plr] = nil
	seat(plr, table.find(Players:GetPlayers(), plr) or 1, arena)
	return true
end

-- The cycle ----------------------------------------------------------------------
local fought = false -- a night has just ended, so everyone is still in the arena
local function runDay()
	local d = State:GetAttribute("Day")
	local back = resume -- the rest of a day that was saved half way
	resume = nil
	rushing = false
	table.clear(asleep)
	Farm.resetWrecks(back and back.today.wrecks)
	Roam.done, Titans.done = back and back.today.packs or {}, back and back.today.lairs or {}
	for _, plr in Players:GetPlayers() do plr:SetAttribute("Rested", nil) end
	Events.dawn(d, back ~= nil) -- the weather, the market, today's event, tonight, and what the radio says about them
	local first = State:GetAttribute("Day") == 1 and C.FirstDay.hour or C.DawnHour
	if back then first = math.clamp(back.hour, first, C.DuskHour) end
	State:SetAttribute("Hour", first)
	State:SetAttribute("Phase", "Day")
	for _, plr in Players:GetPlayers() do Rewards.newDay(plr) end
	Z.setGates(0)
	Barrier.set(false)
	if fought then fought = false gather(true) end
	T.refresh()
	Town.newDay(back and back.today.order)
	Farm.spawnForage(back and back.today.wild)
	Net.Push:FireAllClients("Dawn", d)
	local hour, warned, last = first, false, os.clock()
	local lastCall = false
	local held = 0
	-- The first morning waits for the title screen, and the first evening for the tutorial.
	local function hold(dt)
		if d > 1 or rushing or held > C.FirstDay.waitMost then return false end
		local playing, learning = false, false
		for _, plr in Players:GetPlayers() do
			if plr:GetAttribute("Playing") then playing = true learning = learning or C.learning(Data.get(plr)) end
		end
		local wait = not playing or hour >= C.FirstDay.waitHour and learning
		if wait then held += dt end
		return wait
	end
	while hour < C.DuskHour do
		task.wait(0.2)
		local now = os.clock()
		local dt = now - last
		last = now
		-- anyone who walks off has got up again
		if not rushing and next(asleep) then
			for plr, s in asleep do
				if not plr.Parent or not plr.Character or (plr.Character:GetPivot().Position - s.at).Magnitude > 12 then asleep[plr] = nil end
			end
			checkSleep()
		end
		-- sleeping fast-forwards the sun, and crops still get those hours
		local speed = rushing and 160 or 1
		local held = hold(dt)
		if not held then hour = math.min(C.DuskHour, hour + dt * speed / C.HourSeconds) end
		State:SetAttribute("Hour", hour)
		Farm.tick(dt * speed)
		Town.tick(dt)
		Events.tick(dt, hour)
		if not held then Z.addSun(dt * speed / C.HourSeconds * C.Tree.sunPerHour) end
		if not warned and not rushing and hour > C.WarnHour then
			warned = true
			Net.Push:FireAllClients("Warn")
		end
		if not lastCall and not rushing and hour > C.LastWarnHour then
			lastCall = true
			Net.Push:FireAllClients("LastWarn")
		end
	end
	if rushing then
		for plr, s in asleep do
			if plr.Parent then
				local hours = math.floor(C.DuskHour - s.hour + 0.5)
				local coins = C.sleepCoins(hours, d)
				Data.coins(plr, coins, "sleeping")
				plr:SetAttribute("Rested", 1 + hours * C.Sleep.damage)
				Net.Push:FireClient(plr, "Rested", coins, math.floor(hours * C.Sleep.damage * 100 + 0.5))
			end
		end
	end
end

-- BUILDING TIME: two minutes before the first wave and a break after each one. Weapons are away, the view is the ordinary one,
-- and turrets can be built, mixed and upgraded. It ends early once everyone has pressed Ready.
function calls.ready(plr)
	if not State:GetAttribute("Building") or not Data.get(plr) then return false end
	plr:SetAttribute("Ready", not plr:GetAttribute("Ready") or nil)
	return true
end
local function arm(on: boolean)
	for _, plr in Players:GetPlayers() do
		plr:SetAttribute("Ready", nil)
		if W.ammo[plr] then
			if on then W.hold(plr, W.ammo[plr].held) else W.draw(plr, false) end
		end
	end
end
Z.rest = function(seconds: number)
	local ends = workspace:GetServerTimeNow() + seconds
	State:SetAttribute("BuildEnds", ends)
	State:SetAttribute("Building", true)
	arm(false)
	T.refresh()
	while workspace:GetServerTimeNow() < ends do
		task.wait(0.2)
		local n, all = 0, 0
		for _, plr in Players:GetPlayers() do
			if Data.get(plr) and not plr:GetAttribute("Moving") then
				all += 1
				if plr:GetAttribute("Ready") then n += 1 end
			end
		end
		if n > 0 and n >= all then break end
	end
	State:SetAttribute("Building", nil)
	State:SetAttribute("BuildEnds", nil)
	arm(true)
	T.refresh()
end

local function runNight()
	local d = State:GetAttribute("Day")
	inNight = true
	Net.Push:FireAllClients("Dusk", d)
	Events.dusk()
	Roam.clear()
	Titans.clear()
	task.wait(1.6) -- the screen fades while everyone is brought to the tree
	State:SetAttribute("BuildEnds", workspace:GetServerTimeNow() + C.BuildTime)
	State:SetAttribute("Building", true) -- before the phase, so no screen goes into first person for a moment
	State:SetAttribute("Phase", "Night")
	Z.setGates(C.PlanksPerGate)
	T.refresh()
	gather(false)
	task.wait(0.4)
	Barrier.set(true) -- once everyone is in the arena
	for _, plr in Players:GetPlayers() do
		W.refill(plr)
	end
	task.wait(1)
	Ledger.night()
	local won = Z.runNight(d)
	local reward = 60 + d * 30
	local treeLeft = State:GetAttribute("TreeHP")
	if won then
		for _, plr in Players:GetPlayers() do
			Data.coins(plr, reward, "night survived")
			local p = Data.get(plr)
			if p then
				p.nights += 1
				p.best = math.max(p.best, d)
				Data.give(plr, "crate_rusty", 1)
				Data.note(plr, "night")
				-- the lessons end after the second night, and their gift is paid all the same
				if p.nights > 1 and p.tutorial > 0 and p.tutorial < C.Tutorial.Done then calls.tutorial(plr, C.Tutorial.Done) end
			end
		end
		Z.healTree(Z.treeMax() * C.Tree.dawnHeal)
		Events.survived()
		-- the night counts from this moment, even for someone who closes the game on the next screen
		State:SetAttribute("Day", d + 1)
		State:SetAttribute("Ripe", Farm.dawn())
		Scavenge.dawn()
		inNight = false
		Z.repeated(nil)
		local w = world()
		for _, plr in Players:GetPlayers() do task.spawn(Data.save, plr, w) end
	else
	end
	Ledger.report(won, Z.tally, treeLeft, d)
	if not won then
		-- the farm belongs to the host, so only their save starts over. Friends still have their own tree
		local host = Data.host
		if host and Data.profiles[host] then Data.profiles[host].world = world() Data.fallen(host) end
		over = true
		for _, plr in Players:GetPlayers() do task.spawn(Data.save, plr) end
		for _, plr in Players:GetPlayers() do Net.Push:FireClient(plr, "NightOver", false, d, plr == host) end
	else Net.Push:FireAllClients("NightOver", true, d, reward) end
	for plr, t in Z.tally do if plr.Parent then Net.Push:FireClient(plr, "Report", { won = won, day = d, kills = t.kills, turrets = t.turrets, heads = t.heads, coins = t.coins, reward = won and reward or 0 }) end end
	if not won then
		-- GAME OVER: everyone goes back to the depot, and this server is done
		task.wait(8)
		for try = 1, 3 do
			for _, plr in Players:GetPlayers() do
				if not plr:GetAttribute("Moving") then
					W.draw(plr, false)
					W.hold(plr, nil)
					task.spawn(Travel.lobby, plr)
				end
			end
			local t = os.clock()
			repeat
				task.wait(1)
				local moving = false
				for _, plr in Players:GetPlayers() do moving = moving or plr:GetAttribute("Moving") == true end
			until not moving and os.clock() - t > 5 or os.clock() - t > 60
			if #Players:GetPlayers() == 0 then break end
		end
		-- the bus never came: joining again starts in the depot too
		for _, plr in Players:GetPlayers() do plr:Kick("The Heart Tree died and this farm is over. Join again to start a new one.") end
		while true do task.wait(60) end
	end
	task.wait(5)
	State:SetAttribute("Wave", 0)
	State:SetAttribute("Left", 0)
	for _, plr in Players:GetPlayers() do W.draw(plr, false) W.hold(plr, nil) end
	fought = true
	if won then task.delay(11, function() Net.Push:FireAllClients("Found", "rusty") end) end
	Net.Push:FireAllClients("Homeward")
	task.wait(1.4) -- the screen fades while everyone is taken to the farm
end

if not started then ready.Event:Wait() end
while true do
	if nightFirst then
		nightFirst = false
		Events.dawn(State:GetAttribute("Day"), true)
	else
		runDay()
	end
	runNight()
end
