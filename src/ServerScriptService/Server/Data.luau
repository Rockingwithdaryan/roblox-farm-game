-- Player profiles: loading, saving, coins and items.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS.Shared.Config)
local Net = RS.Net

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
		weapons = { pitchfork = 0, popper = 0 }, loadout = { "popper" },
		perks = {}, friends = {}, talked = {}, gifted = {}, rewards = {}, chests = {},
		kills = 0, nights = 0, tips = {}, world = nil,
		looks = {}, wear = {}, petals = 0, opened = 0, bought = {}, notes = {}, best = 0,
		story = { at = 1, n = 0 }, jobs = { day = 0, list = {} }, daily = { last = 0, step = 0 },
	}
end

function Data.get(plr) return Data.profiles[plr] end
function Data.touch(plr) dirty[plr] = true end

function Data.push(plr)
	local p = Data.profiles[plr]
	if not p then return end
	local view = table.clone(p)
	view.world = nil
	Net.Push:FireClient(plr, "Profile", view)
end

function Data.coins(plr, n: number)
	local p = Data.profiles[plr]
	if not p then return end
	p.coins = math.max(0, math.floor(p.coins + n + 0.5))
	dirty[plr] = true
end

function Data.spend(plr, n: number): boolean
	local p = Data.profiles[plr]
	if not p or p.coins < n then return false end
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

function Data.load(plr)
	local p
	local loadFailed = false
	if store then
		local ok, res = pcall(function() return store:GetAsync("User_" .. plr.UserId) end)
		if ok then p = res else loadFailed = true end
	end
	local base = fresh()
	if p then
		for k, v in base do if p[k] == nil then p[k] = v end end
	else
		p = base
	end
	if not plr.Parent then return nil end
	Data.profiles[plr] = p
	-- never overwrite a real save with a blank profile after a failed read
	plr:SetAttribute("NoSave", loadFailed)
	if loadFailed and game.PlaceId ~= 0 then Data.toast(plr, "Your save could not be loaded, so this session won't be saved.", "bad") end
	if not Data.host then Data.host = plr end
	return p
end

function Data.save(plr, world)
	local p = Data.profiles[plr]
	if not p or not store or plr:GetAttribute("NoSave") then return end
	if plr == Data.host and world then p.world = world end
	local ok, err = pcall(function()
		store:UpdateAsync("User_" .. plr.UserId, function() return p, { plr.UserId } end)
	end)
	if not ok then warn("Save failed:", err) end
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
