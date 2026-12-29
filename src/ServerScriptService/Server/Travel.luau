-- Moving players between the depot (the lobby everyone joins) and a group's own farm.
-- Both are this same place: public servers are the depot, reserved servers are farms.
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local Data = require(script.Parent.Data)
local T = {}
local STUDIO = RunService:IsStudio()
-- Studio only: fires when a teleport can't be tried here, so the farm can start in this same server instead
T.stay = Instance.new("BindableEvent")

local function joined(plr) return plr:GetJoinData().TeleportData end
-- What this server is for: "Lobby" or "Farm".
function T.role(): string
	if not STUDIO then return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 and "Farm" or "Lobby" end
	-- a Studio test has no private server id, so the first player's luggage tells
	local plr = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
	local d = joined(plr)
	if type(d) == "table" and d.to then return d.to end
	return C.Lobby.studio
end
-- Whose farm this is. A changed value could only load the sender's own farm, so it is safe to believe.
function T.leader(plr): number?
	local d = joined(plr)
	return type(d) == "table" and type(d.leader) == "number" and d.leader or nil
end
-- Which run this server is for
function T.run(plr): string?
	local d = joined(plr)
	return type(d) == "table" and type(d.run) == "string" and d.run or nil
end
-- Studio tests can't reach the saves, so there the profiles travel along. A published game never does this.
function T.luggage(plr)
	local d = STUDIO and joined(plr)
	return type(d) == "table" and type(d.profiles) == "table" and d.profiles[tostring(plr.UserId)] or nil
end
Data.luggage = T.luggage

local tries = {}
local function stuck(plr, why: string?)
	tries[plr] = nil
	if not plr.Parent or not plr:GetAttribute("Moving") then return end
	plr:SetAttribute("Moving", nil)
	Data.stayed(plr)
	if STUDIO then
		warn("Teleport not possible in this test:", why)
		T.stay:Fire()
		return
	end
	Data.toast(plr, "The bus broke down. Please try again", "bad")
end
TeleportService.TeleportInitFailed:Connect(function(plr, result, message, placeId, options)
	tries[plr] = (tries[plr] or 0) + 1
	if tries[plr] > 3 or STUDIO then return stuck(plr, message) end
	task.wait(result == Enum.TeleportResult.Flooded and 12 or 2)
	-- the same options lead to the same farm, so nobody is split from the group
	if plr.Parent then
		local ok, err = pcall(function() TeleportService:TeleportAsync(placeId, { plr }, options) end)
		if not ok then stuck(plr, err) end
	end
end)
Players.PlayerRemoving:Connect(function(plr) tries[plr] = nil end)

local function go(list, to: string, leader: number?, world, run: string?): boolean
	-- everything is saved before anyone leaves, and nothing here saves over it afterwards
	local left, failed = #list, false
	for _, plr in list do Data.held[plr] = true end -- from here on nothing they do counts
	for _, plr in list do
		task.spawn(function()
			if not Data.save(plr, world, true) then failed = true end
			left -= 1
		end)
	end
	while left > 0 do task.wait(0.05) end
	-- someone may have quit while the saves were written. Without the leader there is no farm to ride to
	local here, led = {}, leader == nil
	for _, plr in list do if plr.Parent then table.insert(here, plr) led = led or plr.UserId == leader end end
	list = here
	if #list == 0 then return false end
	if not led then
		for _, plr in list do Data.stayed(plr) Data.toast(plr, "The leader left, so the bus waits. Form a new group", "bad") end
		return false
	end
	if failed then
		for _, plr in list do
			Data.stayed(plr)
			Data.toast(plr, "Your progress could not be saved, so the bus waited. Please try again", "bad")
		end
		return false
	end
	local data = { to = to, leader = leader, run = run }
	if STUDIO then
		data.profiles = {}
		for _, plr in list do data.profiles[tostring(plr.UserId)] = Data.profiles[plr] end
	end
	local options = Instance.new("TeleportOptions")
	if to == "Farm" then options.ReservedServerId = run end
	options:SetTeleportData(data)
	for _, plr in list do
		plr:SetAttribute("Moving", true)
		Data.push(plr, "Travel", to)
	end
	local ok, err = pcall(function() TeleportService:TeleportAsync(game.PlaceId, list, options) end)
	if not ok then
		for _, plr in list do stuck(plr, err) end
		return false
	end
	task.delay(STUDIO and 20 or 45, function() for _, plr in list do stuck(plr, "no answer") end end)
	return true
end
function T.farm(list, leader: Player): boolean return go(list, "Farm", leader.UserId, nil, HttpService:GenerateGUID(false)) end
-- back into the run they left: the same server if it still stands, or a new one that picks up their saved farm
function T.back(plr): boolean
	local p = Data.get(plr)
	return p ~= nil and p.run ~= nil and go({ plr }, "Farm", plr.UserId, nil, p.run.id)
end
-- the whole group at once, for a run that is paused
function T.pause(list, world): boolean return go(list, "Lobby", nil, world) end
function T.lobby(plr, world): boolean return go({ plr }, "Lobby", nil, world) end
return T
