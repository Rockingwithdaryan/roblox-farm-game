-- Crates, rarities, looks to wear and the shop's contents.
-- The odds here are the only copy: the server rolls with them and the menus print them, so the two can't disagree.
local rgb = Color3.fromRGB
local L = {}

-- ODDS ------------------------------------------------------------------------
-- Chances are whole numbers out of L.Total, so 1 is exactly 0.001%. Every crate's list must add up to L.Total.
L.Total = 100000
L.Rarity = {
	{ name = "Common", color = rgb(176, 186, 170), petals = 5 },
	{ name = "Uncommon", color = rgb(96, 208, 104), petals = 12 },
	{ name = "Rare", color = rgb(64, 156, 255), petals = 35 },
	{ name = "Epic", color = rgb(190, 84, 255), petals = 110 },
	{ name = "Legendary", color = rgb(255, 176, 36), petals = 350 },
	{ name = "Prismatic", color = rgb(255, 110, 200), petals = 5000, rainbow = true },
}
L.CrateOrder = { "rusty", "army", "king" }
L.Crates = {
	rusty = { name = "Salvage Crate", odds = { 62000, 26000, 9500, 2200, 299, 1 }, desc = "Survive a night, finish jobs or clear a small ruin.", body = rgb(126, 82, 54), band = rgb(92, 94, 98) },
	army = { name = "Halden Crate", odds = { 35000, 36000, 21000, 6500, 1499, 1 }, desc = "Clear a dangerous ruin or finish a story chapter.", body = rgb(84, 98, 62), band = rgb(214, 170, 60) },
	king = { name = "Royal Crate", odds = { 0, 30000, 42000, 21000, 6990, 10 }, desc = "Defeat a boss.", body = rgb(78, 34, 96), band = rgb(255, 200, 80) },
}

-- LOOKS -------------------------------------------------------------------------
-- kind: wrap (weapons), aura (around the player), kill (when a zombie falls), trim (every turret on the farm).
-- shop: only comes from that shop pack, never from a crate.
L.Kinds = { wrap = "Weapon wrap", aura = "Aura", kill = "Finisher", trim = "Turret trim" }
L.KindOrder = { "wrap", "aura", "kill", "trim" }
local M = Enum.Material
L.Looks = {
	{ id = "wrap_rust", kind = "wrap", rarity = 1, name = "Rustbucket", body = rgb(142, 82, 48), mat = M.CorrodedMetal, trim = rgb(70, 52, 42) },
	{ id = "wrap_forest", kind = "wrap", rarity = 2, name = "Forest Guard", body = rgb(74, 104, 58), trim = rgb(42, 50, 36) },
	{ id = "wrap_dust", kind = "wrap", rarity = 2, name = "Dust Runner", body = rgb(200, 172, 122), trim = rgb(96, 74, 52) },
	{ id = "wrap_cobalt", kind = "wrap", rarity = 3, name = "Cobalt", body = rgb(36, 88, 200), mat = M.Metal, trim = rgb(224, 230, 240) },
	{ id = "wrap_blood", kind = "wrap", rarity = 3, name = "Blood Moon", body = rgb(158, 20, 30), mat = M.Metal, trim = rgb(26, 24, 28) },
	{ id = "wrap_toxic", kind = "wrap", rarity = 4, name = "Toxic", body = rgb(34, 44, 32), trim = rgb(140, 255, 60), glow = true },
	{ id = "wrap_frost", kind = "wrap", rarity = 4, name = "Deep Frost", body = rgb(176, 222, 248), mat = M.Ice, trim = rgb(90, 210, 255), glow = true },
	{ id = "wrap_gold", kind = "wrap", rarity = 5, name = "Solid Gold", body = rgb(255, 190, 50), mat = M.Metal, trim = rgb(255, 232, 160), shine = 0.35 },
	{ id = "wrap_void", kind = "wrap", rarity = 5, name = "Voidheart", body = rgb(30, 16, 48), trim = rgb(178, 70, 255), glow = true },
	-- painted skins. variant: the MaterialVariant in MaterialService with the pattern and its glow. pulse: seconds for one breath of the glow. mote, rate: the specks that drift off the gun
	{ id = "wrap_dustpatrol", kind = "wrap", rarity = 1, name = "Dust Patrol", variant = "Wrap_DustPatrol", body = rgb(184, 146, 104), trim = rgb(229, 214, 177), mote = "112488866325106", rate = 0.35 },
	{ id = "wrap_breakwater", kind = "wrap", rarity = 1, name = "Breakwater", variant = "Wrap_Breakwater", body = rgb(81, 121, 139), trim = rgb(167, 207, 219), mote = "115298304411378", rate = 0.35 },
	{ id = "wrap_signal", kind = "wrap", rarity = 2, name = "Signal Loss", variant = "Wrap_SignalLoss", body = rgb(232, 103, 25), trim = rgb(255, 215, 103), mote = "134303927925294", rate = 0.8, pulse = 4 },
	{ id = "wrap_wildwood", kind = "wrap", rarity = 2, name = "Wildwood", variant = "Wrap_Wildwood", body = rgb(137, 176, 75), trim = rgb(210, 221, 134), mote = "72871432528094", rate = 0.8, pulse = 4 },
	{ id = "wrap_afterburn", kind = "wrap", rarity = 3, name = "Afterburn", variant = "Wrap_Afterburn", body = rgb(255, 66, 26), trim = rgb(255, 208, 97), mote = "79527777996339", rate = 1.65, pulse = 3 },
	{ id = "wrap_polar", kind = "wrap", rarity = 3, name = "Polar Shift", variant = "Wrap_PolarShift", body = rgb(40, 231, 251), trim = rgb(234, 255, 255), mote = "138782636111904", rate = 1.65, pulse = 3 },
	{ id = "wrap_ghost", kind = "wrap", rarity = 4, name = "Ghost Wire", variant = "Wrap_GhostWire", body = rgb(242, 52, 231), trim = rgb(88, 252, 255), mote = "86826069312950", rate = 2.6, pulse = 2.4 },
	{ id = "wrap_sakura", kind = "wrap", rarity = 4, name = "Sakura Night", variant = "Wrap_SakuraNight", body = rgb(255, 86, 136), trim = rgb(255, 225, 214), mote = "75632589081742", rate = 2.6, pulse = 2.4 },
	{ id = "wrap_spill", kind = "wrap", rarity = 5, name = "Toxic Spill", variant = "Wrap_ToxicSpill", body = rgb(118, 255, 0), trim = rgb(226, 255, 103), mote = "136504075887505", rate = 3.7, pulse = 1.8 },
	{ id = "wrap_sunking", kind = "wrap", rarity = 5, name = "Sun King", variant = "Wrap_SunKing", body = rgb(255, 152, 26), trim = rgb(255, 244, 167), mote = "108366180373332", rate = 3.7, pulse = 1.8 },
	{ id = "wrap_stareater", kind = "wrap", rarity = 6, name = "Star Eater", variant = "Wrap_StarEater", body = rgb(168, 83, 255), trim = rgb(255, 120, 203), mote = "92054882593179", rate = 4.6, pulse = 1.45 },
	{ id = "wrap_iris", kind = "wrap", rarity = 6, name = "Iridescence", variant = "Wrap_Iridescence", body = rgb(0, 238, 239), trim = rgb(229, 88, 255), mote = "117640217140112", rate = 4.6, pulse = 1.45 },
	{ id = "aura_dust", kind = "aura", rarity = 2, name = "Wanderer's Dust", color = rgb(210, 180, 130), color2 = rgb(150, 120, 90), rate = 8, size = 0.5 },
	{ id = "aura_firefly", kind = "aura", rarity = 3, name = "Fireflies", color = rgb(220, 255, 110), color2 = rgb(90, 220, 90), rate = 7, size = 0.35, ring = rgb(170, 240, 90) },
	{ id = "aura_flame", kind = "aura", rarity = 4, name = "Wildfire", color = rgb(255, 170, 50), color2 = rgb(255, 50, 20), rate = 26, size = 1.3, fire = true, ring = rgb(255, 110, 30) },
	{ id = "aura_halo", kind = "aura", rarity = 5, name = "Heartwood Halo", color = rgb(255, 170, 220), color2 = rgb(255, 230, 140), rate = 16, size = 0.45, ring = rgb(255, 140, 210), halo = rgb(255, 214, 110) },
	{ id = "kill_petals", kind = "kill", rarity = 2, name = "Petal Burst", color = rgb(255, 150, 206) },
	{ id = "kill_gold", kind = "kill", rarity = 3, name = "Jackpot Pop", color = rgb(255, 206, 60) },
	{ id = "kill_bolt", kind = "kill", rarity = 4, name = "Thunderstruck", color = rgb(130, 210, 255) },
	{ id = "kill_nova", kind = "kill", rarity = 5, name = "Supernova", color = rgb(200, 90, 255) },
	{ id = "trim_copper", kind = "trim", rarity = 2, name = "Copper Trim", color = rgb(236, 130, 70) },
	{ id = "trim_ice", kind = "trim", rarity = 4, name = "Glacier Trim", color = rgb(100, 220, 255) },
	{ id = "trim_sun", kind = "trim", rarity = 5, name = "Sunfire Trim", color = rgb(255, 190, 40) },
	-- shop only
	{ id = "wrap_ember", kind = "wrap", rarity = 4, shop = "starter", name = "First Ember", body = rgb(46, 34, 32), trim = rgb(255, 110, 30), glow = true },
	{ id = "wrap_sunforged", kind = "wrap", rarity = 5, shop = "vip", name = "Sunforged", body = rgb(250, 244, 226), trim = rgb(255, 180, 40), glow = true, shine = 0.15 },
	{ id = "aura_vip", kind = "aura", rarity = 5, shop = "vip", name = "Golden Hour", color = rgb(255, 224, 120), color2 = rgb(255, 160, 40), rate = 14, size = 0.5, ring = rgb(255, 200, 70) },
	{ id = "wrap_bubblegum", kind = "wrap", rarity = 4, shop = "neon", name = "Bubblegum", body = rgb(255, 120, 190), trim = rgb(90, 240, 255), glow = true },
	{ id = "wrap_circuit", kind = "wrap", rarity = 4, shop = "neon", name = "Circuit", body = rgb(18, 24, 40), trim = rgb(40, 230, 255), glow = true },
	{ id = "wrap_prism", kind = "wrap", rarity = 5, shop = "neon", name = "Prism", body = rgb(255, 255, 255), trim = rgb(255, 255, 255), glow = true, rainbow = true },
	{ id = "aura_sakura", kind = "aura", rarity = 4, shop = "auras", name = "Falling Blossom", color = rgb(255, 170, 214), color2 = rgb(255, 240, 248), rate = 18, size = 0.5, ring = rgb(255, 150, 206) },
	{ id = "aura_galaxy", kind = "aura", rarity = 5, shop = "auras", name = "Galaxy", color = rgb(130, 90, 255), color2 = rgb(70, 220, 255), rate = 24, size = 0.6, ring = rgb(110, 80, 255), halo = rgb(120, 200, 255) },
	{ id = "kill_pow", kind = "kill", rarity = 5, shop = "comic", name = "Comic Book", color = rgb(255, 225, 40), words = true },
	{ id = "trim_rainbow", kind = "trim", rarity = 5, shop = "comic", name = "Rainbow Trim", color = rgb(255, 255, 255), rainbow = true },
}
L.look = {}
for _, k in L.Looks do L.look[k.id] = k end

-- CRATE WEAPONS -------------------------------------------------------------------
-- Twelve weapons that only come from crates. Their numbers are in Config.Weapons, their models are Assets.W_<ID>.
L.Relics = {
	{ id = "whiteout", rarity = 4 }, { id = "basilisk", rarity = 4 }, { id = "ripsaw", rarity = 4 }, { id = "leviathan", rarity = 4 }, { id = "requiem", rarity = 4 },
	{ id = "cindermaw", rarity = 5 }, { id = "eventide", rarity = 5 }, { id = "sunfall", rarity = 5 }, { id = "bloodmoon", rarity = 5 }, { id = "encore", rarity = 5 }, { id = "hivequeen", rarity = 5 }, { id = "stormbell", rarity = 5 },
}
L.relic = {}
for _, k in L.Relics do L.relic[k.id] = k end

-- Blades with ordinary numbers. They are also weapons of a run: Common to Rare ones are gone when it ends, and can't be had for petals.
L.Blades = { { id = "broadsword", rarity = 1 }, { id = "battleaxe", rarity = 2 }, { id = "hedgefang", rarity = 2 }, { id = "katana", rarity = 3 }, { id = "backfire", rarity = 3 } }
L.blade = {}
for _, k in L.Blades do L.blade[k.id] = k end

-- WHAT CRATES HOLD ------------------------------------------------------------------
-- Inside a rarity every entry is equally likely. Crate weapons, and looks that aren't in the shop, join their rarity's list by themselves.
L.Pool = {
	{ { id = "coins", n = 120 }, { id = "scrap", n = 6 }, { id = "seed_tomato", n = 4 }, { id = "seed_corn", n = 3 }, { id = "glowcap", n = 3 } },
	{ { id = "coins", n = 300 }, { id = "scrap", n = 14 }, { id = "seed_chili", n = 5 }, { id = "sunstone", n = 3 } },
	{ { id = "coins", n = 700 }, { id = "rare_carrot", n = 1 }, { id = "rare_lettuce", n = 1 }, { id = "rare_cabbage", n = 1 }, { id = "rare_tomato", n = 1 }, { id = "rare_corn", n = 1 }, { id = "seed_pumpkin", n = 6 } },
	{ { id = "coins", n = 1600 }, { id = "rare_chili", n = 1 }, { id = "rare_sunflower", n = 1 }, { id = "rare_pumpkin", n = 1 }, { id = "mix_tomato_chili_3", n = 1 } },
	{ { id = "coins", n = 4000 }, { id = "mix_pumpkin_sunflower_4", n = 1 } },
	{ { id = "mix_pumpkin_sunflower_6", n = 1 } },
}
for _, k in L.Relics do table.insert(L.Pool[k.rarity], { id = "weapon_" .. k.id, n = 1, weapon = k.id }) end
for _, k in L.Blades do table.insert(L.Pool[k.rarity], { id = "weapon_" .. k.id, n = 1, weapon = k.id }) end
for _, k in L.Looks do if not k.shop then table.insert(L.Pool[k.rarity], { id = k.id, n = 1, look = true }) end end
for id, c in L.Crates do
	local sum = 0
	for _, o in c.odds do sum += o end
	assert(sum == L.Total, id .. " odds add up to " .. sum .. ", not " .. L.Total)
end

-- Picks a prize. Returns the rarity and the entry from L.Pool.
function L.roll(crate: string, rng: Random): (number, any)
	local r, at = rng:NextInteger(1, L.Total), 0
	for i, o in L.Crates[crate].odds do
		at += o
		if r <= at then return i, L.Pool[i][rng:NextInteger(1, #L.Pool[i])] end
	end
	error("odds")
end
-- The chance of one rarity, or of one entry in it, as a percentage.
function L.chance(crate: string, rarity: number, single: boolean?): number
	return L.Crates[crate].odds[rarity] / L.Total * 100 / (single and #L.Pool[rarity] or 1)
end
-- What a look or a crate weapon costs in petals, for players who would sooner choose than open crates.
function L.cost(k): number return L.Rarity[k.rarity].petals * 6 end
function L.percent(n: number): string
	if n == 0 then return "0%" end
	local digits = math.clamp(math.ceil(-math.log10(n)) + 4, 3, 9)
	return (string.format("%." .. digits .. "f", n):gsub("0+$", ""):gsub("%.$", "")) .. "%"
end

-- THE MYSTERY BOX ------------------------------------------------------------------
-- Stands in the arena. Hold E, it spins, and it gives one weapon.
-- TO ADD A WEAPON: put it in Config.Weapons, add a line here, and take its share from the others so all the shares add up to L.Total.
-- share: chances out of L.Total (100000), so 1000 is 1%. The server rolls with this list, and the sign and the menu print it.
-- Shares never change with what a player owns. A weapon they already have pays back `back` coins and fills their ammo.
L.Box = {
	cost = 800, back = 320, spin = 4.6, keep = 20, -- keep: seconds it waits to be taken. After that it is handed over anyway
	weapons = {
		{ id = "harrow", rarity = 1, share = 9000 }, { id = "latch", rarity = 1, share = 8500 }, { id = "deputy", rarity = 1, share = 8000 },
		{ id = "cutdown", rarity = 1, share = 7500 }, { id = "rattle", rarity = 1, share = 7500 }, { id = "longspur", rarity = 1, share = 7000 },
		{ id = "husker", rarity = 2, share = 6500 }, { id = "longstalk", rarity = 2, share = 5500 }, { id = "switchback", rarity = 2, share = 5500 }, { id = "marshal", rarity = 2, share = 5500 },
		{ id = "gatekeeper", rarity = 2, share = 5500 }, { id = "copperline", rarity = 2, share = 5500 }, { id = "ranger", rarity = 2, share = 5500 },
		{ id = "gourd", rarity = 3, share = 2600 }, { id = "kestrel", rarity = 3, share = 1900 }, { id = "undertow", rarity = 3, share = 1900 }, { id = "lookout", rarity = 3, share = 1800 },
		{ id = "breach", rarity = 3, share = 1700 }, { id = "ox", rarity = 3, share = 1600 }, { id = "sunlance", rarity = 3, share = 1400 },
	},
	relics = { [4] = 13, [5] = 5 }, -- each crate weapon's share, by rarity: 0.1% for all twelve together
}
for _, k in L.Relics do table.insert(L.Box.weapons, { id = k.id, rarity = k.rarity, share = L.Box.relics[k.rarity], relic = true }) end
do
	local sum = 0
	for _, w in L.Box.weapons do sum += w.share end
	assert(sum == L.Total, "The mystery box's shares add up to " .. sum .. ", not " .. L.Total)
end
function L.rollBox(rng: Random)
	local r, at = rng:NextInteger(1, L.Total), 0
	for _, w in L.Box.weapons do
		at += w.share
		if r <= at then return w end
	end
	error("odds")
end
-- A player's very first spin is free and always gives a Common weapon they don't have yet. Players are not told, so no odds are shown for it: the box, the menu and the card only show the odds of paid spins
function L.firstBox(p, rng: Random)
	if p.boxed then return nil end
	local list = {}
	for _, w in L.Box.weapons do if w.rarity == 1 and not w.relic and p.weapons[w.id] == nil then table.insert(list, w) end end
	return #list > 0 and list[rng:NextInteger(1, #list)] or nil
end
function L.boxChance(w): number return w.share / L.Total * 100 end

-- A gift for coming back on a new calendar day. Missing days never resets it.
L.Daily = {
	{ { "coins", 150 } }, { { "scrap", 10 } }, { { "crate_rusty", 1 } }, { { "coins", 400 } }, { { "rare_carrot", 1 }, { "rare_lettuce", 1 } }, { { "seed_pumpkin", 5 } }, { { "crate_army", 2 } },
}

-- THE ROBUX SHOP -----------------------------------------------------------------------
-- Every pack says exactly what is in it. Nothing here is random, and coins, crates and luck are never sold:
-- selling them would turn the crates and the cauldron into paid random items under Roblox's rules.
-- pass: the game pass id, once the game is published and the pass has been made. 0 shows "Coming soon".
L.ShopOrder = { "starter", "vip", "neon", "auras", "comic", "house" }
L.Shop = {
	starter = { name = "Starter Pack", pass = 0, desc = "The First Ember wrap, 2 lantern posts, a lucky gnome and 10 tomato seeds.", color = rgb(255, 130, 50), items = { { "decor_lantern", 2 }, { "decor_gnome", 1 }, { "seed_tomato", 10 } } },
	vip = { name = "Heartwood VIP", pass = 0, desc = "A gold VIP name tag, the Golden Hour aura and the Sunforged wrap.", color = rgb(255, 204, 70) },
	neon = { name = "Neon Wraps", pass = 0, desc = "Three weapon wraps: Bubblegum, Circuit and the color-shifting Prism.", color = rgb(255, 90, 200) },
	auras = { name = "Aura Pack", pass = 0, desc = "Two auras: Falling Blossom and Galaxy.", color = rgb(130, 100, 255) },
	comic = { name = "Comic Book Pack", pass = 0, desc = "Zombies go POW, and your turrets wear a rainbow trim.", color = rgb(255, 225, 40) },
	house = { name = "Starlit Home", pass = 0, desc = "Starlit walls and a glowing gold floor for your house.", color = rgb(90, 120, 220) },
}
return L
