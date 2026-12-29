-- Player profiles: loading, saving, coins and items.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Net = RS.Net
local Ledger = require(script.Parent.Ledger)

local Data = { profiles = {}, host = nil }
local dirty = {}
local store
do
	local ok, s = pcall(function() return DataStoreService:GetDataStore("Farm_v2") end)
	store = ok and s or nil
end

local function fresh()
	return {
		coins = C.StartCoins, items = table.clone(C.StartItems),
		weapons = { pitchfork = 0, popper = 0 }, kit = { melee = "pitchfork", one = "popper" },
		perks = {}, friends = {}, talked = {}, gifted = {}, rewards = {}, chests = {},
		kills = 0, nights = 0, tips = {}, tutorial = 0, world = nil,
		looks = {}, wear = {}, petals = 0, opened = 0, bought = {}, notes = {}, best = 0,
		hunt = {}, dawns = 0, been = {}, -- things searched, this player's own count of mornings, places visited
		story = { at = 1, n = 0 }, jobs = { day = 0, list = {} }, daily = { last = 0, step = 0 },
	}
end

function Data.get(plr) return Data.profiles[plr] end
function Data.touch(plr) dirty[plr] = true end

-- Sends the profile, or any other message by name.
function Data.push(plr, name: string?, ...)
	if name then return Net.Push:FireClient(plr, name, ...) end
	local p = Data.profiles[plr]
	if not p then return end
	local view = table.clone(p)
	view.world, view.day = nil, p.world and p.world.day or 1
	Net.Push:FireClient(plr, "Profile", view)
end

-- source: where the coins come from or go, for the playtest numbers
function Data.coins(plr, n: number, source: string?)
	local p = Data.profiles[plr]
	if not p then return end
	Ledger.coins(plr, n, source)
	p.coins = math.max(0, math.floor(p.coins + n + 0.5))
	dirty[plr] = true
end

function Data.spend(plr, n: number, source: string?): boolean
	local p = Data.profiles[plr]
	if not p or p.coins < n then return false end
	Ledger.coins(plr, -n, source)
	p.coins -= n
	dirty[plr] = true
	return true
end

function Data.count(plr, id: string): number
	local p = Data.profiles[plr]
	return p and p.items[id] or 0
end

function Data.give(plr, id: string, n: number)
	local p = Data.profiles[plr]
	if not p then return end
	p.items[id] = (p.items[id] or 0) + n
	dirty[plr] = true
end

function Data.take(plr, id: string, n: number): boolean
	local p = Data.profiles[plr]
	if not p or n < 1 or (p.items[id] or 0) < n then return false end
	p.items[id] -= n
	if p.items[id] <= 0 then p.items[id] = nil end
	dirty[plr] = true
	return true
end

-- Tells the quests that a player did something. Rewards fills this in.
function Data.note(_plr, _what: string, _detail: string?, _n: number?) end

function Data.toast(plr, text: string, kind: string?)
	if plr then Net.Push:FireClient(plr, "Toast", text, kind) else Net.Push:FireAllClients("Toast", text, kind) end
end

function Data.luggage(_plr) return nil end -- set by Travel
function Data.load(plr)
	local p
	if Data.profiles[plr] then return Data.profiles[plr] end -- Studio: the farm took over from the depot
	local loadFailed = false
	if store then
		local ok, res = pcall(function() return store:GetAsync("User_" .. plr.UserId) end)
		if ok then p = res else loadFailed = true end
	end
	if loadFailed then p = Data.luggage(plr) end
	local base = fresh()
	if p then
		-- Juniper became the guide on the farm, and Wren took over the carpentry with everyone's friendship
		if p.friends and p.friends.juniper then
			p.friends.wren = math.max(p.friends.wren or 0, p.friends.juniper)
			p.friends.juniper = nil
			for _, n in { 3, 6, 9 } do
				if p.rewards and p.rewards["juniper" .. n] then p.rewards["wren" .. n], p.rewards["juniper" .. n] = true, nil end
			end
			for _, k in { "talked", "gifted" } do if p[k] then p[k].wren, p[k].juniper = p[k].juniper, nil end end
		end
		if not p.kit and p.weapons then p.kit = C.firstKit(p) end
		for k, v in base do if p[k] == nil then p[k] = v end end
	else
		p = base
	end
	if not plr.Parent then return nil end
	Data.profiles[plr] = p
	-- never overwrite a real save with a blank profile after a failed read
	plr:SetAttribute("NoSave", loadFailed)
	if loadFailed and game.PlaceId ~= 0 then Data.toast(plr, "Your save could not be loaded, so this session won't be saved.", "bad") end
	return p
end

-- Returns false only when a save was tried and failed.
function Data.save(plr, world): boolean
	local p = Data.profiles[plr]
	if p and plr == Data.host and world then p.world = world end
	-- once someone is on the bus, the next server owns their save
	if not p or not store or plr:GetAttribute("NoSave") or plr:GetAttribute("Moving") then return true end
	local ok, err = pcall(function()
		store:UpdateAsync("User_" .. plr.UserId, function() return p, { plr.UserId } end)
	end)
	if not ok then warn("Save failed:", err) end
	return ok
end

-- The Heart Tree died, so this player's farm starts over: land, crops, turrets, tree, workshop, day count, coins and materials.
-- Weapons and their levels, tonics, looks, crates, decorations, friendships, story and opened stashes stay.
function Data.fallen(plr)
	local p = Data.profiles[plr]
	if not p then return end
	-- decorations from the lost farm go back in the bag, except the furniture every new farm gets
	local free = { bed = 1, rug = 1, table = 1, chair = 2, floorlamp = 1, bookshelf = 1, houseplant = 1 }
	local keep = {}
	for id, n in p.items do if id:match("^crate_") or id:match("^decor_") then keep[id] = n end end
	for _, d in p.world and p.world.decor or {} do
		if (free[d[1]] or 0) > 0 then free[d[1]] -= 1 else keep["decor_" .. d[1]] = (keep["decor_" .. d[1]] or 0) + 1 end
	end
	for id, n in C.StartItems do keep[id] = (keep[id] or 0) + n end
	p.items, p.coins, p.world = keep, C.StartCoins, nil
	p.lost = (p.lost or 0) + 1
	dirty[plr] = true
end

function Data.start()
	task.spawn(function()
		while true do
			task.wait(0.15)
			for plr in dirty do
				dirty[plr] = nil
				if plr.Parent then Data.push(plr) end
			end
		end
	end)
end

return Data
