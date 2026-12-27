-- Starts every system and runs the day and night cycle.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Server = script.Parent
local Data = require(Server.Data)
local Farm = require(Server.Farm)
local Z = require(Server.Zombies)
local T = require(Server.Turrets)
local W = require(Server.Combat)
local Town = require(Server.Town)
local State = RS.State
local Net = RS.Net

for k, v in { Phase = "Day", Hour = C.DawnHour, Day = 1, TreeLevel = 1, TreeHP = C.Tree.baseHP, TreeMax = C.Tree.baseHP, Sun = 0, Wave = 0, Waves = 0, Left = 0, Weather = "Sun", EastOpen = false, Turrets = 0, TurretCap = C.Tree.turretCap, Lanes = "", HouseLevel = 1, HouseWall = 1, HouseFloor = 1 } do
	State:SetAttribute(k, v)
end

Farm.buildField("west")
Farm.setupChests()
Z.setupGates()
Z.setGates(0)
Town.setup()
local bell = false
Town.setupSpots(function(plr)
	if State:GetAttribute("Phase") ~= "Day" then return end
	bell = true
	Data.toast(nil, plr.DisplayName .. " rang the dusk bell!", "bad")
end)
Data.start()
T.start()
W.start()

local function world()
	local w = { day = State:GetAttribute("Day"), treeLevel = State:GetAttribute("TreeLevel"), treeHP = State:GetAttribute("TreeHP"), sun = State:GetAttribute("Sun") }
	Farm.export(w)
	T.export(w)
	return w
end

local ready = Instance.new("BindableEvent")
local started = false

local function onCharacter(plr, char)
	local hum = char:WaitForChild("Humanoid")
	Town.applyPerks(plr)
	if W.ammo[plr] and (State:GetAttribute("Phase") == "Night" or W.ammo[plr].drawn) then
		task.wait(0.5)
		W.hold(plr, W.ammo[plr].held)
	end
	hum.Died:Once(function()
		local p = Data.get(plr)
		if not p then return end
		local lost = math.min(math.floor(p.coins * C.DownPenalty), C.DownPenaltyMax)
		Data.coins(plr, -lost)
		Data.toast(plr, "You were knocked out and dropped " .. lost .. " coins", "bad")
	end)
end

local function onPlayer(plr)
	local p = Data.load(plr)
	if not p then return end
	if plr == Data.host and p.world and not started then
		local w = p.world
		State:SetAttribute("Day", w.day or 1)
		State:SetAttribute("TreeLevel", w.treeLevel or 1)
		State:SetAttribute("TreeMax", Z.treeMax())
		State:SetAttribute("TreeHP", w.treeHP or Z.treeMax())
		State:SetAttribute("Sun", w.sun or 0)
		Farm.import(w)
		T.import(w)
		T.refresh()
	elseif plr == Data.host and not started then
		Farm.furnish()
	end
	W.setup(plr)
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
	Data.save(plr, world())
	Data.profiles[plr] = nil
	W.ammo[plr] = nil
end)
game:BindToClose(function()
	local w = world()
	for _, plr in Players:GetPlayers() do task.spawn(Data.save, plr, w) end
	task.wait(2)
end)

-- Requests from clients ------------------------------------------------------
local calls = Town.calls
function calls.plot(plr, name, seed) return Farm.interact(plr, name, seed) end
function calls.place(plr, kind, id, pos, yaw)
	if typeof(pos) ~= "Vector3" or pos ~= pos or type(yaw) ~= "number" or yaw ~= yaw or type(id) ~= "string" then return false end
	local char = plr.Character
	if not char or (char:GetPivot().Position - pos).Magnitude > 60 then return false, "Too far away" end
	if kind == "turret" then return T.place(plr, id, pos, yaw) end
	return Farm.placeDecor(plr, id, pos, yaw)
end
function calls.equip(plr, id) return type(id) == "string" and W.equip(plr, id) end
function calls.draw(plr, on) return W.draw(plr, on == true) end
function calls.reload(plr) return W.reload(plr) end
function calls.hello(plr) Data.touch(plr) W.push(plr) return true end
Net.Call.OnServerInvoke = function(plr, name, ...)
	local fn = type(name) == "string" and calls[name]
	if not fn or not Data.get(plr) then return false end
	return fn(plr, ...)
end

-- Health comes back after a few seconds without being hit
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, p in Z.people() do
			if os.clock() - (p.plr:GetAttribute("HitAt") or 0) > 5 then p.hum.Health = math.min(p.hum.MaxHealth, p.hum.Health + 8) end
		end
	end
end)

-- The cycle ----------------------------------------------------------------------
local function gather()
	for i, plr in Players:GetPlayers() do
		local char = plr.Character
		if char then
			local a = (i - 1) / math.max(1, #Players:GetPlayers()) * math.pi * 2 + math.pi / 8 -- clear of Elder Sorrel and the workbenches
			local pos = Vector3.new(math.cos(a), 0, math.sin(a)) * 96 + Vector3.new(0, C.Ground + 4, 0)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum.Sit = false end
			pcall(function() plr:RequestStreamAroundAsync(pos, 2) end)
			char:PivotTo(CFrame.lookAlong(pos, (pos * Vector3.new(1, 0, 1)).Unit))
		end
	end
end

local function runDay()
	local d = State:GetAttribute("Day")
	bell = false
	State:SetAttribute("Weather", (d > 1 and math.random() < 0.25) and "Rain" or "Sun")
	State:SetAttribute("Hour", C.DawnHour)
	State:SetAttribute("Phase", "Day")
	Z.setGates(0)
	T.refresh()
	Town.newDay()
	Farm.spawnForage()
	Net.Push:FireAllClients("Dawn", d)
	local hour, warned, last = C.DawnHour, false, os.clock()
	while hour < C.DuskHour do
		task.wait(0.2)
		local now = os.clock()
		local dt = now - last
		last = now
		-- the bell fast-forwards the sun, and crops still get those hours
		local speed = bell and 40 or 1
		hour = math.min(C.DuskHour, hour + dt * speed / C.HourSeconds)
		State:SetAttribute("Hour", hour)
		Farm.tick(dt * speed)
		Town.tick(dt)
		Z.addSun(dt * speed / C.HourSeconds * C.Tree.sunPerHour)
		if not warned and hour > C.WarnHour then
			warned = true
			Net.Push:FireAllClients("Warn")
		end
	end
end

local function runNight()
	local d = State:GetAttribute("Day")
	Net.Push:FireAllClients("Dusk", d)
	task.wait(1.6) -- the screen fades while everyone is brought to the tree
	State:SetAttribute("Phase", "Night")
	Z.setGates(C.PlanksPerGate)
	T.refresh()
	gather()
	for _, plr in Players:GetPlayers() do
		W.refill(plr)
		if W.ammo[plr] then W.hold(plr, W.ammo[plr].held) end
	end
	task.wait(5)
	local won = Z.runNight(d)
	local reward = 60 + d * 30
	if won then
		for _, plr in Players:GetPlayers() do
			Data.coins(plr, reward)
			local p = Data.get(plr)
			if p then p.nights += 1 end
		end
		Z.healTree(Z.treeMax() * 0.25)
	else
		local lost = Farm.wither(0.4)
		for _, plr in Players:GetPlayers() do
			local p = Data.get(plr)
			if p then Data.coins(plr, -math.floor(p.coins * 0.2)) end
		end
		State:SetAttribute("TreeHP", Z.treeMax() * 0.5)
		reward = lost
	end
	Net.Push:FireAllClients("NightOver", won, d, reward)
	task.wait(5)
	State:SetAttribute("Day", d + 1)
	State:SetAttribute("Wave", 0)
	State:SetAttribute("Left", 0)
	for _, plr in Players:GetPlayers() do W.draw(plr, false) W.hold(plr, nil) end
	local w = world()
	for _, plr in Players:GetPlayers() do task.spawn(Data.save, plr, w) end
end

if not started then ready.Event:Wait() end
while true do
	runDay()
	runNight()
end
