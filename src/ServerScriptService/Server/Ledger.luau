-- Playtest numbers: where coins come from and go, who does the damage, and how each night ends.
-- Prints to the server log only (F9, Server), after every night and when a player leaves. Nothing is saved or sent anywhere.
-- Switch it off with Config.Track before the game opens to everyone.
local Players = game:GetService("Players")
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
local State = game:GetService("ReplicatedStorage").State
local L = {}
local people = {} -- player -> { got, spent, did }: this day and night, and the whole visit
local fight, hits, sides = {}, {}, {}
local firsts = {}
local born = os.clock()

local function book(plr)
	local b = people[plr]
	if not b then
		b = { got = {}, spent = {}, did = {}, allGot = {}, allSpent = {}, joined = os.clock() }
		people[plr] = b
	end
	return b
end
local function add(t, k, n) t[k] = (t[k] or 0) + n end
local function list(t): string
	local keys, sum = {}, 0
	for k, n in t do table.insert(keys, k) sum += n end
	table.sort(keys, function(a, b) return t[a] > t[b] end)
	for i, k in keys do keys[i] = k .. " " .. math.floor(t[k] + 0.5) end
	return math.floor(sum + 0.5) .. (#keys > 0 and " (" .. table.concat(keys, ", ") .. ")" or "")
end
local function say(...) print("[Playtest]", ...) end
local function clock(s: number): string return string.format("%d:%02d", s // 60, s % 60) end

function L.say(text: string) if C.Track then say(text) end end
function L.coins(plr, n: number, source: string?)
	if not C.Track or n == 0 then return end
	local b, k = book(plr), source or "other"
	if n > 0 then add(b.got, k, n) add(b.allGot, k, n) else add(b.spent, k, -n) add(b.allSpent, k, -n) end
end
-- things done: planted, harvested, turret placed and so on. The first of each is timed
function L.did(plr, what: string, detail: string?, n: number?)
	if not C.Track then return end
	add(book(plr).did, detail and what .. " " .. detail or what, n or 1)
	if firsts[what] then return end
	firsts[what] = true
	say("first " .. what .. " at " .. clock(os.clock() - book(plr).joined) .. " after joining, day " .. State:GetAttribute("Day"))
end
-- the first time something happens on this farm that no single player did
function L.first(what: string)
	if not C.Track or firsts[what] then return end
	firsts[what] = true
	say("first " .. what .. " at " .. clock(os.clock() - born) .. " after the farm opened, day " .. State:GetAttribute("Day"))
end
-- who hurt the tree, and from which side. After a lost night this is the cause
function L.tree(kind: string, side: string?, n: number)
	if not C.Track then return end
	add(hits, kind, n)
	add(sides, side or "?", n)
end
function L.rested(s: number) L.wait = (L.wait or 0) + s end
function L.damage(source: string, n: number) if C.Track then add(fight, source, n) end end
function L.night() table.clear(fight) table.clear(hits) table.clear(sides) L.at, L.wait = os.clock(), 0 end

function L.report(won: boolean, tally, treeLeft: number, night: number?)
	if not C.Track then return end
	local total = (fight.turret or 0) + (fight.player or 0) + (fight.other or 0)
	local function share(k) return math.floor((fight[k] or 0) / math.max(1, total) * 100 + 0.5) .. "%" end
	say(string.format("===== Night %d %s, %s long, %d players, %d of %d turrets, event %s", (night or State:GetAttribute("Day")), won and "SURVIVED" or "LOST", clock(os.clock() - (L.at or born)), #Players:GetPlayers(), State:GetAttribute("Turrets") or 0, State:GetAttribute("TurretCap") or 0, State:GetAttribute("Event") or "none"))
	say(string.format("damage to zombies %d: turrets %s, players %s, other %s. Tree took %d and ended at %d of %d", total, share("turret"), share("player"), share("other"), fight.tree or 0, math.max(0, treeLeft), State:GetAttribute("TreeMax")))
	say("of that night " .. clock(L.wait or 0) .. " was building time, " .. (State:GetAttribute("Wave") or 0) .. " of " .. (State:GetAttribute("Waves") or 0) .. " waves")
	if next(hits) then say((won and "the tree was hurt by " or "CAUSE OF DEFEAT: ") .. list(hits) .. ", sides " .. list(sides)) end
	for plr, b in people do
		if plr.Parent then
			local t = tally[plr]
			say(plr.DisplayName .. " kills " .. (t and t.kills or 0) .. ", turret kills " .. (t and t.turrets or 0) .. ", knocked out " .. (b.did.knockout or 0) .. " times")
			say("   coins in " .. list(b.got))
			say("   coins out " .. list(b.spent))
			b.did.knockout = nil
			local did = {}
			for k, n in b.did do table.insert(did, k .. " " .. n) end
			table.sort(did)
			say("   did " .. table.concat(did, ", "))
			b.got, b.spent, b.did = {}, {}, {}
		end
	end
end
Players.PlayerRemoving:Connect(function(plr)
	local b = people[plr]
	people[plr] = nil
	if b and C.Track then say(plr.DisplayName .. " left on day " .. State:GetAttribute("Day") .. " (" .. tostring(State:GetAttribute("Phase")) .. (State:GetAttribute("Building") and ", building" or State:GetAttribute("Phase") == "Night" and ", wave " .. (State:GetAttribute("Wave") or 0) or ", " .. C.clock(State:GetAttribute("Hour") or 0)) .. ")" .. " after " .. clock(os.clock() - b.joined) .. ". All coins in " .. list(b.allGot) .. ", out " .. list(b.allSpent)) end
end)
return L
