-- The depot: everyone arrives here, visits the stores, forms a group on a boarding bay and rides to a farm.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local C = require(RS.Shared.Config)
local Data = require(script.Parent.Data)
local Travel = require(script.Parent.Travel)
local Rewards = require(script.Parent.Rewards)
local Town = require(script.Parent.Town)
local Run = require(script.Parent.Run)
local State, Net = RS.State, RS.Net
local K = C.Lobby
local L = {}

-- { id, pad, state (open, filling, leaving), list (the first is the leader), max, friends, at, info }
local bays, bayOf = {}, {}
local hall, on

local function show(b)
	local ids, names = {}, {}
	for _, plr in b.list do
		table.insert(ids, plr.UserId)
		table.insert(names, plr.DisplayName)
	end
	b.info:SetAttribute("Ids", HttpService:JSONEncode(ids))
	b.info:SetAttribute("Names", HttpService:JSONEncode(names))
	b.info:SetAttribute("Max", b.max)
	b.info:SetAttribute("Friends", b.friends)
	b.info:SetAttribute("At", b.at)
	b.info:SetAttribute("Phase", b.state) -- last, so a listener sees everything else already set
	b.info:SetAttribute("Rev", (b.info:GetAttribute("Rev") or 0) + 1)
end
local function reset(b) b.state, b.max, b.friends, b.at = "open", K.size, false, nil end
local function now(): number return workspace:GetServerTimeNow() end

local function leave(plr)
	local b = bayOf[plr]
	if not b then return end
	bayOf[plr] = nil
	if plr.Parent then plr:SetAttribute("Bay", nil) end
	local i = table.find(b.list, plr)
	if i then table.remove(b.list, i) end
	if #b.list == 0 then reset(b) end
	show(b)
end
local function off(plr, b) -- back onto the hall floor in front of the bay
	local char = plr.Character
	if char then char:PivotTo(b.pad.CFrame * CFrame.new((math.random() - 0.5) * 10, 4, b.pad.Size.Z / 2 + 7) * CFrame.Angles(0, 0, 0)) end
end

-- Whether someone may board, and the reason when they may not.
local function may(plr, b): (boolean, string?)
	if b.state == "leaving" then return false, "This bus is leaving" end
	if #b.list >= b.max then return false, "This group is full" end
	if b.friends and #b.list > 0 then
		local leader = b.list[1]
		if plr.PartyId ~= "" and plr.PartyId == leader.PartyId then return true end
		local ok, yes = pcall(function() return leader:IsFriendsWithAsync(plr.UserId) end)
		if not (ok and yes) then return false, "Only friends of " .. leader.DisplayName .. " can join this group" end
	end
	return true
end
local asking = {}
local function join(plr, b)
	if asking[plr] or bayOf[plr] then return end
	asking[plr] = true
	local ok, why = may(plr, b)
	asking[plr] = nil
	if not plr.Parent or bayOf[plr] then return end
	-- the check can take a moment, so look again
	if ok and (b.state == "leaving" or #b.list >= b.max) then ok, why = false, "This group is full" end
	if not ok then
		Data.toast(plr, why or "You can't join this group", "bad")
		return off(plr, b)
	end
	table.insert(b.list, plr)
	bayOf[plr] = b
	plr:SetAttribute("Bay", b.id)
	if #b.list == 1 then b.state, b.at = "filling", now() + K.wait end
	if #b.list >= b.max then b.at = math.min(b.at, now() + K.full) end
	show(b)
end

local function depart(b)
	b.state = "leaving"
	show(b)
	local list = table.clone(b.list)
	if Travel.farm(list, list[1]) then
		-- the bay opens again as soon as this group is gone
		task.delay(6, function()
			for _, plr in list do if bayOf[plr] == b then leave(plr) end end
			reset(b)
			show(b)
		end)
	else
		for _, plr in list do leave(plr) if plr.Parent then off(plr, b) end end
		reset(b)
		show(b)
	end
end

local calls = {}
function calls.leave(plr)
	local b = bayOf[plr]
	if not b or b.state == "leaving" then return false end
	leave(plr)
	off(plr, b)
	return true
end
-- The Play button: straight to an empty bay
function calls.quick(plr)
	if bayOf[plr] or not plr.Character then return false end
	for _, b in bays do
		if b.state == "open" then
			plr.Character:PivotTo(b.pad.CFrame * CFrame.new(0, 4, 0))
			return true
		end
	end
	return false, "Every bus is filling up. Hop into a group, or wait a moment"
end
local function led(plr)
	local b = bayOf[plr]
	return b and b.list[1] == plr and b.state == "filling" and b or nil
end
function calls.size(plr, n)
	local b = led(plr)
	if not b or type(n) ~= "number" or n ~= n then return false end
	b.max = math.clamp(math.floor(n), math.max(1, #b.list), K.size)
	show(b)
	return true
end
function calls.friends(plr, yes)
	local b = led(plr)
	if not b then return false end
	b.friends = yes == true
	show(b)
	return true
end
function calls.go(plr)
	local b = led(plr)
	if not b then return false end
	b.at = math.min(b.at, now() + 3)
	show(b)
	return true
end
function calls.hello(plr) Data.touch(plr) return true end
-- One legendary weapon and one rare turret can come along on a run. Picking the same one again leaves it here.
function calls.bring(plr, kind, id)
	local p = Data.get(plr)
	if not p or kind ~= "weapon" and kind ~= "turret" or type(id) ~= "string" or not p.vault[kind .. "s"][id] then return false end
	p.bring[kind] = p.bring[kind] ~= id and id or nil
	Data.touch(plr)
	return true
end
local going = {}
function calls.rejoin(plr)
	local p = Data.get(plr)
	if not p or going[plr] then return false end
	if not Run.open(p) then return false, "That run is over" end
	leave(plr)
	going[plr] = true
	local ok = Travel.back(plr)
	going[plr] = nil
	return ok
end
function calls.play(plr) plr:SetAttribute("Playing", true) return true end

local function inside(pad: BasePart, pos: Vector3): boolean
	local p, s = pad.CFrame:PointToObjectSpace(pos), pad.Size
	return math.abs(p.X) < s.X / 2 and math.abs(p.Z) < s.Z / 2 and p.Y > -2 and p.Y < 14
end
local function watch()
	while on do
		task.wait(0.2)
		for _, plr in Players:GetPlayers() do
			local char, b = plr.Character, bayOf[plr]
			local at = char and Data.get(plr) and char:GetPivot().Position
			if at and b and b.state ~= "leaving" and not inside(b.pad, at) then leave(plr)
			elseif at and not b then
				for _, q in bays do if inside(q.pad, at) then task.spawn(join, plr, q) break end end
			end
		end
		for _, b in bays do if b.state == "filling" and now() >= b.at then task.spawn(depart, b) end end
	end
end

-- Runs the depot. In a published game it never returns. In a Studio test it returns when the teleport can't be
-- tried there, and the farm then starts in this same server with the same players.
function L.run()
	on = true
	State:SetAttribute("Role", "Lobby")
	hall = game:GetService("ServerStorage").Depot:Clone()
	hall.Parent = workspace
	workspace.SpawnLocation.Enabled = false
	for i = 1, #hall.Bays:GetChildren() do
		local info = Instance.new("Configuration")
		info.Name = "Bay" .. i
		info.Parent = State
		bays[i] = { id = i, pad = hall.Bays["Bay" .. i].Pad, list = {}, info = info }
		reset(bays[i])
		show(bays[i])
	end
	State:SetAttribute("Bays", #bays)
	State:SetAttribute("Phase", "Day")

	local function place(char)
		task.wait()
		if on and char.Parent and (char:GetPivot().Position - hall.Spawn.Position).Magnitude > 300 then char:PivotTo(hall.Spawn.CFrame + Vector3.new(math.random(-8, 8), 5, math.random(-5, 5))) end
	end
	local conns = {}
	local function arrive(plr)
		if not Data.load(plr) then return end
		plr:SetAttribute("Moving", nil)
		Rewards.join(plr, true)
		Data.touch(plr)
		local function dress(char)
			place(char)
			if not plr:HasAppearanceLoaded() then task.wait(1.5) end
			if char.Parent then Rewards.dress(plr) end
		end
		table.insert(conns, plr.CharacterAdded:Connect(dress))
		if plr.Character then dress(plr.Character) end
	end
	table.insert(conns, Players.PlayerAdded:Connect(arrive))
	for _, plr in Players:GetPlayers() do task.spawn(arrive, plr) end
	table.insert(conns, Players.PlayerRemoving:Connect(function(plr)
		leave(plr)
		Data.save(plr, nil, true)
		Data.profiles[plr] = nil
	end))
	game:BindToClose(function()
		if not on then return end
		Data.close()
	end)

	-- only what makes sense here. Farming, shops in town and weapons wait for the farm
	for _, name in { "open", "openAll", "unlock", "wear", "daily", "job", "calm", "tryPack" } do calls[name] = Town.calls[name] end
	Net.Call.OnServerInvoke = function(plr, name, ...)
		local fn = type(name) == "string" and calls[name]
		if not fn or not Data.get(plr) or plr:GetAttribute("Moving") then return false end
		if Data.Keep[name] then Data.soon(plr) end -- it touches what they own for good
	return fn(plr, ...)
	end
	task.spawn(watch)
	Travel.stay.Event:Wait()

	-- Studio only from here
	on = false
	Data.leader = nil
	for _, b in bays do for _, plr in table.clone(b.list) do leave(plr) end end
	for _, c in conns do c:Disconnect() end
	workspace.SpawnLocation.Enabled = true
	for _, plr in Players:GetPlayers() do if plr.Character then plr.Character:PivotTo(workspace.SpawnLocation.CFrame + Vector3.new(math.random(-6, 6), 5, math.random(-6, 6))) end end
	hall:Destroy()
end
return L
