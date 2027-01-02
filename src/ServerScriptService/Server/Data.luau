-- Player profiles: loading, saving, coins and items.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Net = RS.Net
local Ledger = require(script.Parent.Ledger)
local Run = require(script.Parent.Run)
local function depot(): boolean return RS.State:GetAttribute("Role") == "Lobby" end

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
	view.day, view.canRejoin = p.world and p.world.day or 1, Run.open(p)
	view.world, view.lock, view.by, view.old, view.oldDecor = nil, nil, nil, nil, nil
	Net.Push:FireClient(plr, "Profile", view)
end

-- source: where the coins come from or go, for the playtest numbers
function Data.coins(plr, n: number, source: string?)
	local p = open(plr)
	if not p then return end
	-- in the depot there is no run to spend them in, so they wait for the next one
	if n > 0 and depot() then p.pack.coins += n dirty[plr] = true return end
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

-- lent: something of another player's, so it doesn't become this one's for good
function Data.give(plr, id: string, n: number, lent: boolean?)
	local p = open(plr)
	if not p then return end
	dirty[plr] = true
	if depot() and not C.keptItem(id) then
		if C.keptTurret(id) then p.vault.turrets[id] = true else p.pack.items[id] = (p.pack.items[id] or 0) + n end
		return
	end
	p.items[id] = (p.items[id] or 0) + n
	if C.keptTurret(id) and not lent then p.vault.turrets[id] = true end
	if C.keptItem(id) or C.keptTurret(id) then Data.soon(plr) end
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
	local new = p == nil or p.items == nil
	if p then
		if not p.kit and p.weapons then p.kit = C.firstKit(p) end
		for k, v in base do if p[k] == nil then p[k] = v end end
	else
		p = base
	end
	-- decorating is gone (2027-01-02). What a player had of it is put aside, in case it ever returns
	for _, bag in { p.items, p.pack and p.pack.items or {} } do
		for id, n in table.clone(bag) do
			if id:match("^decor_") then
				p.oldDecor = p.oldDecor or {}
				p.oldDecor[id], bag[id] = (p.oldDecor[id] or 0) + n, nil
			end
		end
	end
	p.uid = plr.UserId
	Run.adopt(p, new)
	-- the run they left is over by now
	if depot() and p.run and not Run.open(p) then Run.strip(p) end
	if not plr.Parent then
		-- they left while it was loading: take this server's name off the save again, or the next server would wait for it
		if store and not loadFailed then
			pcall(function()
				store:UpdateAsync("User_" .. plr.UserId, function(old)
					if not old or not old.lock or old.lock.id ~= ME then return nil end
					old.lock = nil
					return old, { plr.UserId }
				end)
			end)
		end
		return nil
	end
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
	-- everyone carries the farm of the run they are in, so any of them can come back to it after a lost connection
	if p and p.run and not depot() then
		if world then p.world = world end
		p.run.at, p.run.host, p.run.paused = os.time(), plr == Data.host or nil, nil
	end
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
-- Something they keep for good has changed (a crate, a legendary weapon, a look): save it within seconds, so a crash can't take it.
local due, savedAt = {}, {}
local GAP = 15 -- seconds between two of these for one player
function Data.soon(plr) due[plr] = true end
Data.Keep = { open = true, openAll = true, unlock = true, wear = true, daily = true, job = true, tryPack = true, bring = true } -- requests that change such things
function Data.world() return nil end -- Main sets this on a farm
-- a trip that didn't happen: they stay, and saving goes on
function Data.stayed(plr)
	Data.held[plr], finished[plr] = nil, nil
	local p = Data.profiles[plr]
	if p and p.run then p.run.left = nil end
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

-- The Heart Tree died, so the run is over for everyone in it. What stays is in Run.strip.
function Data.fallen(plr)
	local p = Data.profiles[plr]
	if not p then return end
	Run.strip(p)
	p.lost = (p.lost or 0) + 1
	dirty[plr] = true
end

function Data.start()
	task.spawn(function()
		while true do
			task.wait(2)
			for plr in due do
				if not plr.Parent or not Data.profiles[plr] then due[plr], savedAt[plr] = nil, nil
				elseif not Data.frozen and not Data.held[plr] and os.clock() - (savedAt[plr] or 0) > GAP then
					due[plr], savedAt[plr] = nil, os.clock()
					task.spawn(Data.save, plr, Data.world())
				end
			end
		end
	end)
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
