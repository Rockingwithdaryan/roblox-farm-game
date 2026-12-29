-- Player profiles: loading, saving, coins and items.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Net = RS.Net
local Ledger = require(script.Parent.Ledger)

-- frozen: the farm is closing, so nobody can change anything any more. held: players who are on their way out.
-- Both make every function here refuse, so nothing can be moved between a farm and a bag after it was saved.
local Data = { profiles = {}, host = nil, frozen = false, held = setmetatable({}, { __mode = "k" }) }
local RunService = game:GetService("RunService")
local ME = game:GetService("HttpService"):GenerateGUID(false) -- this server, in the lock on a save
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

local function open(plr) return not Data.frozen and not Data.held[plr] and Data.profiles[plr] or nil end
function Data.get(plr) return open(plr) end
function Data.touch(plr) dirty[plr] = true end
local purse = {}

-- Sends the profile, or any other message by name.
function Data.push(plr, name: string?, ...)
	if name then return Net.Push:FireClient(plr, name, ...) end
	local p = Data.profiles[plr]
	if not p then return end
	local view = table.clone(p)
	view.world, view.day, view.lock, view.by = nil, p.world and p.world.day or 1, nil, nil
	Net.Push:FireClient(plr, "Profile", view)
end

-- source: where the coins come from or go, for the playtest numbers
function Data.coins(plr, n: number, source: string?)
	local p = open(plr)
	if not p then return end
	Ledger.coins(plr, n, source)
	p.coins = math.max(0, math.floor(p.coins + n + 0.5))
	purse[plr] = true -- only the number travels, not the whole profile
end

function Data.spend(plr, n: number, source: string?): boolean
	local p = open(plr)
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
	local p = open(plr)
	if not p then return end
	p.items[id] = (p.items[id] or 0) + n
	dirty[plr] = true
end

function Data.take(plr, id: string, n: number): boolean
	local p = open(plr)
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
-- Only one server may hold a save. Loading writes this server's name on it, saving checks the name is still there,
-- and the last save takes it off. A server that crashed never takes it off, so after half a minute the next one goes ahead.
local STALE, TRIES = 420, 9
local function claim(key: string, id: number, force: boolean): (boolean, any)
	local busy = false
	local ok, res = pcall(function()
		return store:UpdateAsync(key, function(old)
			busy = false
			local l = old and old.lock
			if l and l.id ~= ME and not force and os.time() - (l.at or 0) < STALE then busy = true return nil end
			old = old or {}
			old.lock = { id = ME, at = os.time() }
			return old, { id }
		end)
	end)
	if not ok then return false, "error" end
	if busy then return false, "busy" end
	return true, res
end
function Data.load(plr)
	local p
	if Data.profiles[plr] then return Data.profiles[plr] end -- Studio: the farm took over from the depot
	local loadFailed = false
	if store then
		local errors = 0
		loadFailed = true
		for try = 1, TRIES do
			local ok, res = claim("User_" .. plr.UserId, plr.UserId, try == TRIES)
			if ok then p, loadFailed = res, false break end
			if res == "error" then errors += 1 end
			if not plr.Parent or RunService:IsStudio() or errors >= 5 then break end
			if try == 2 then Data.toast(plr, "Loading your save. This can take a moment") end
			task.wait(res == "busy" and 3.5 or errors * 1.5)
		end
		-- never start someone over because Roblox had a hiccup
		if loadFailed and plr.Parent and not RunService:IsStudio() then
			plr:Kick("Your save could not be loaded right now. Nothing is lost. Please join again in a minute.")
			return nil
		end
	end
	if loadFailed then p = Data.luggage(plr) end
	if p and p.saves == nil then p.saves = 0 end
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

-- Returns false only when a save was tried and failed. last: they are leaving, so the next server may have the save.
local saving, finished = {}, {}
local function write(plr, last: boolean): boolean
	local p, lost = Data.profiles[plr], false
	local n = (p.saves or 0) + 1
	local ok, err = pcall(function()
		store:UpdateAsync("User_" .. plr.UserId, function(old)
			lost = false
			local l = old and old.lock
			-- someone else has it now, or has saved since
			if l and l.id ~= ME or old and not l and old.by ~= ME and (old.saves or 0) > (p.saves or 0) then lost = true return nil end
			local copy = table.clone(p)
			copy.saves, copy.by, copy.lock = n, ME, not last and { id = ME, at = os.time() } or nil
			return copy, { plr.UserId }
		end)
	end)
	if lost then
		warn("Save refused: this player's save is open on another server")
		plr:SetAttribute("NoSave", true)
		if plr.Parent and not last then plr:Kick("Your farm was opened on another server.") end
		return true
	end
	if ok then p.saves = n else warn("Save failed:", err) end
	return ok
end
function Data.save(plr, world, last: boolean?): boolean
	local p = Data.profiles[plr]
	if p and plr == Data.host and world then p.world = world end
	-- once someone is on the bus, the next server owns their save
	if not p or not store or plr:GetAttribute("NoSave") or plr:GetAttribute("Moving") then return true end
	while saving[plr] do task.wait(0.1) end
	if finished[plr] then return true end
	saving[plr] = true
	local ok = false
	for try = 1, last and 5 or 2 do
		ok = write(plr, last == true)
		if ok then break end
		task.wait(try * 1.2)
	end
	saving[plr] = nil
	if ok and last then
		finished[plr] = true
		task.delay(60, function() finished[plr] = nil end)
	end
	return ok
end
-- a trip that didn't happen: they stay, and saving goes on
function Data.stayed(plr)
	Data.held[plr], finished[plr] = nil, nil
	if plr == Data.host then Data.frozen = false end
end
-- The server is closing: every save has to land first. Roblox gives it 30 seconds.
function Data.close(world)
	Data.frozen = true
	local left = 0
	for plr in Data.profiles do
		left += 1
		task.spawn(function() Data.save(plr, world, true) left -= 1 end)
	end
	local t = os.clock()
	repeat task.wait(0.1) until left <= 0 and next(saving) == nil or os.clock() - t > 26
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
				purse[plr] = nil
				if plr.Parent then Data.push(plr) end
			end
			for plr in purse do
				purse[plr] = nil
				local p = Data.profiles[plr]
				if p and plr.Parent then Net.Push:FireClient(plr, "Purse", p.coins) end
			end
		end
	end)
end

return Data
