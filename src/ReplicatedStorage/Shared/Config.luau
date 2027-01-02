-- All tunable game data lives here. Change numbers here to rebalance the game.
local C = {}
local rgb = Color3.fromRGB
local Loot = require(game:GetService("ReplicatedStorage").Shared.Loot)

C.Ground = 2 -- height of the flat farm ground
C.WallRadius = 300 -- hedge ring and barrier radius
C.PlanterRadius = 70 -- outside edge of the stone ring around the Heart Tree
C.TreeHarm = 0.6 -- share of a zombie's damage that the tree takes, so there is time to run back and save it
C.TreeRadius = 73 -- how close zombies stand to hit the tree

-- TIME ---------------------------------------------------------------
C.HourSeconds = 32 -- real seconds per in-game hour in the day, so a day lasts 8 minutes
C.DawnHour = 6
C.DuskHour = 21
C.WarnHour = 18.5
C.LastWarnHour = 20 -- the second, louder warning
-- 21 reads "9 PM"
function C.clock(h: number): string
	local whole = math.floor(h)
	local m = math.floor((h - whole) * 60 + 0.5)
	return string.format(m > 0 and "%d:%02d %s" or "%d%.0s %s", (whole - 1) % 12 + 1, m, whole % 24 >= 12 and "PM" or "AM")
end

-- ECONOMY ------------------------------------------------------------
C.Track = true -- prints playtest numbers to the server log (Server.Ledger). Switch off before the game opens to everyone
-- The depot: biggest group, seconds before a bus leaves, seconds once it is full.
-- studio is where a Studio test begins: "Lobby", or "Farm" to skip the depot.
C.Lobby = { size = 4, wait = 30, full = 6, studio = "Lobby" }

C.StartCoins = 250
C.StartItems = { seed_carrot = 10, seed_lettuce = 6, carrot = 6, cabbage = 3 } -- enough for a mixed turret on the first night
C.DownPenalty = 0.02 -- share of coins lost when knocked out: only a little
C.DownPenaltyMax = 50

-- CROPS: days = nights a crop needs before it is ripe. It grows overnight, if it was watered that day (or it rained).
-- Profit for each tile and day runs from 24 coins (carrot) to 36 (pumpkin), so quick crops stay useful and patient ones pay a little more.
C.CropOrder = { "carrot", "lettuce", "cabbage", "tomato", "corn", "chili", "sunflower", "pumpkin" }
C.Crops = {
	carrot = { name = "Carrot", days = 1, seed = 8, sell = 12, yield = 3, color = rgb(240, 130, 40), hearts = 0 },
	lettuce = { name = "Lettuce", days = 1, seed = 12, sell = 20, yield = 2, color = rgb(130, 200, 70), hearts = 0 },
	cabbage = { name = "Cabbage", days = 2, seed = 20, sell = 26, yield = 3, color = rgb(90, 170, 110), hearts = 0 },
	tomato = { name = "Tomato", days = 2, seed = 26, sell = 22, yield = 4, color = rgb(220, 60, 45), hearts = 1 },
	corn = { name = "Corn", days = 2, seed = 34, sell = 25, yield = 4, color = rgb(245, 205, 70), hearts = 2 },
	chili = { name = "Chili", days = 3, seed = 42, sell = 29, yield = 5, color = rgb(215, 35, 35), hearts = 3 },
	sunflower = { name = "Sunflower", days = 3, seed = 60, sell = 55, yield = 3, color = rgb(255, 200, 40), hearts = 4 },
	pumpkin = { name = "Pumpkin", days = 4, seed = 85, sell = 116, yield = 2, color = rgb(235, 120, 30), hearts = 5 },
}

-- TURRETS: built from crops plus coins ---------------------------------
-- mode: how its gun attacks (fire in Server.Turrets, shots in Client.Fx). The gun of a mix is that of its second crop.
C.Turrets = {
	carrot = { name = "Carrot Turret", need = 4, coins = 45, hp = 120, range = 72, rate = 1.15, damage = 30, mode = "pierce", pierce = 3, width = 2.6 },
	lettuce = { name = "Lettuce Turret", need = 5, coins = 60, hp = 130, range = 36, rate = 1.4, damage = 8, mode = "gust", push = 9 },
	cabbage = { name = "Cabbage Turret", need = 5, coins = 105, hp = 170, range = 84, rate = 3.3, damage = 150, mode = "cannon", big = 1.4 },
	tomato = { name = "Tomato Turret", need = 6, coins = 160, hp = 140, range = 62, rate = 2.6, damage = 18, mode = "acid", splash = 8.5, slow = 0.7, linger = 4 },
	corn = { name = "Corn Turret", need = 7, coins = 185, hp = 150, range = 78, rate = 0.19, damage = 6.5, mode = "stream" },
	chili = { name = "Chili Turret", need = 7, coins = 230, hp = 170, range = 30, rate = 0.25, damage = 9, mode = "flame", dot = 10 },
	sunflower = { name = "Sunflower Turret", need = 4, coins = 300, hp = 140, range = 80, rate = 4.4, damage = 190, mode = "ray", charge = 1.1, width = 3.4 },
	pumpkin = { name = "Pumpkin Turret", need = 3, coins = 345, hp = 600, range = 48, rate = 4, damage = 240, mode = "mine", splash = 14, most = 3 },
}
for id, d in C.Turrets do d.crop = id end
-- a lobbed cabbage: seconds in the air and how high it goes, from the distance. The server and the screen use the same
function C.lob(dist: number): (number, number) return 0.45 + dist / 130, 6 + dist * 0.28 end
C.TurretMaxLevel = 5
C.TurretRank = { "", " Mk II", " Mk III", " Mk IV", " Mk V" }
C.TurretLevelScale = { 1, 1.6, 2.5, 3.7, 5.2 }
C.TurretReach = 400 -- how far from the player a turret can be put down, so the whole arena can be built from one place
-- what the next level costs: crops, then coins. UpgradeBase keeps the cheapest turrets from being nearly free to upgrade
C.UpgradeBase = 70
function C.turretUpgrade(def, level: number): (number, number)
	return def.need * (level >= 3 and 2 or 1), (def.coins + C.UpgradeBase) * level * (level >= 3 and 2 or 1)
end
-- What removing a turret gives back: half of everything it cost, upgrades too. The turret itself is gone
function C.turretRefund(id: string, level: number): ({ [string]: number }, number)
	local d, crops, coins = C.turret(id), {}, 0
	local body, shot = id:match("^mix_(%a+)_(%a+)_x")
	if body then
		local a, b, c = C.mixCost(body, shot)
		crops[body], crops[shot], coins = a, b, c
	else crops[d.crop], coins = d.need, d.coins end
	for l = 1, level - 1 do
		local n, c = C.turretUpgrade(d, l)
		crops[d.crop] = (crops[d.crop] or 0) + n
		coins += c
	end
	for id, n in crops do crops[id] = math.floor(n / 2) end
	return crops, math.floor(coins / 2)
end
-- the same in words: "2 Carrot, 1 Corn and 40 coins"
function C.refundText(id: string, level: number): string
	local crops, coins = C.turretRefund(id, level)
	local t = {}
	for _, crop in C.CropOrder do if (crops[crop] or 0) > 0 then table.insert(t, crops[crop] .. " " .. C.Crops[crop].name) end end
	return table.concat(t, ", ") .. (#t > 0 and " and " or "") .. coins .. " coins"
end
C.TurretSize = 1.25 -- every turret model is made this much bigger, on the ground and in the hand
C.TurretSpacing = 7.5
C.TurretPay = 0.8 -- the share of a zombie's coins that everyone gets when a turret stops it

-- ESSENCES AND MIXED TURRETS ---------------------------------------
-- Two different crops go in the cauldron: the first is the BODY, the second the SHOT it fires. The same pair always gives the same turret.
-- An Essence (rare_<crop> in the code) is a rare third ingredient that adds a bonus ability. Essences come from crates, chests and, seldom, a harvest.
function C.ripens(id: string): string
	local n = C.Crops[id].days
	return n == 1 and "Ripe the next morning" or "Ripe after " .. n .. " nights"
end
C.RareDrop = { least = 0.01, most = 0.04 } -- chance per harvested plant, cheapest crop to priciest
C.RareSeeds = {
	carrot = { name = "Twinroot Essence", power = "Twin Shot", desc = "Some hits jump to a second zombie.", color = rgb(255, 150, 50) },
	lettuce = { name = "Frostleaf Essence", power = "Frost", desc = "Now and then it freezes a small group for a moment.", color = rgb(140, 225, 255) },
	cabbage = { name = "Thunderhead Essence", power = "Blast", desc = "Some hits set off an extra explosion.", color = rgb(150, 255, 170) },
	tomato = { name = "Venomvine Essence", power = "Venom", desc = "Hits add poison that builds up.", color = rgb(170, 90, 255) },
	corn = { name = "Quicksilk Essence", power = "Frenzy", desc = "Short bursts of much faster firing.", color = rgb(255, 235, 90) },
	chili = { name = "Hellpepper Essence", power = "Wildfire", desc = "Zombies it kills explode into flames.", color = rgb(255, 70, 40) },
	sunflower = { name = "Dawnpetal Essence", power = "Dawnburst", desc = "Every few seconds a beam from the sky hits the strongest zombie in range.", color = rgb(255, 205, 120) },
	pumpkin = { name = "Ironrind Essence", power = "Iron Grip", desc = "Vines hold the strongest zombie in place. Bosses only for a moment.", color = rgb(255, 130, 200) },
}
-- The old tiers. The cauldron doesn't make them any more: they are finds, from crates, the trader and events.
-- stat: damage and health. power: strength of the bonus.
C.Tiers = {
	{ name = "Sturdy", weight = 50, luck = 0, stat = 1.5, range = 1, power = 1, size = 1, color = rgb(170, 190, 150) },
	{ name = "Blooming", weight = 28, luck = 0.5, stat = 2, range = 1.05, power = 1.25, size = 1.05, color = rgb(90, 200, 255) },
	{ name = "Grand", weight = 14, luck = 1.5, stat = 2.8, range = 1.1, power = 1.6, size = 1.12, color = rgb(190, 110, 255) },
	{ name = "Mythic", weight = 6.5, luck = 3, stat = 4, range = 1.2, power = 2.2, size = 1.2, color = rgb(255, 180, 50), both = true },
	{ name = "Worldroot", weight = 1.5, luck = 5, stat = 6, range = 1.35, power = 3, size = 1.32, color = rgb(255, 90, 170), both = true },
}
-- Tier 6 never comes out of the cauldron. It is the Prismatic plant, the rarest prize in the crates.
C.Prismatic = { name = "Prismatic", stat = 9, range = 1.5, power = 4, size = 1.4, color = rgb(255, 110, 200), both = true, rainbow = true }
-- WHAT AN ESSENCE DOES. Each effect has its own pause (every, in seconds), so a fast gun can't set it off nonstop.
-- share: its damage, as a part of what the gun deals in that time. That way it is worth the same on a slow gun and a fast one.
C.Powers = {
	carrot = { every = 1, share = 0.45, reach = 18 },
	lettuce = { every = 7, reach = 7.5, time = 1.3 },
	cabbage = { every = 1.8, share = 0.5, reach = 8 },
	tomato = { every = 0.3, share = 0.06, most = 10, time = 4 }, -- share for each dose, and most doses on one zombie
	corn = { every = 9, time = 3, faster = 2.1 },
	chili = { every = 0.6, share = 0.18, reach = 11, time = 3 }, -- share of the dead zombie's health
	sunflower = { every = 6, share = 0.55 },
	pumpkin = { every = 8, time = 2.6, boss = 0.6 },
}

-- Today's market and weather (Server.Events sets them as Deal_... on State). 1 is an ordinary day.
-- The server and the menus read the same number, so the price on screen is always the price paid.
function C.deal(what: string): number return game:GetService("ReplicatedStorage").State:GetAttribute("Deal_" .. what) or 1 end
function C.rareChance(crop: string): number
	local first, last = C.Crops[C.CropOrder[1]], C.Crops[C.CropOrder[#C.CropOrder]]
	local t = math.clamp((C.Crops[crop].seed - first.seed) / (last.seed - first.seed), 0, 1)
	return math.min(1, (C.RareDrop.least + (C.RareDrop.most - C.RareDrop.least) * t) * C.deal("essence"))
end
function C.mixId(body: string, power: string, tier: number): string return "mix_" .. body .. "_" .. power .. "_" .. tier end

-- WHAT EACH CROP DOES IN A MIX. The first crop is the body and gives a bonus. The second is the gun, and works like that crop's own turret.
-- A plain turret is its own body, with half of the bonus (half).
C.Bodies = {
	carrot = { text = "reaches 30% farther", half = "reaches 15% farther" },
	lettuce = { text = "hits slow zombies by 20%", half = "hits slow zombies by 10%" },
	cabbage = { text = "30% more damage to giants, glowing zombies and bosses", half = "15% more damage to giants, glowing zombies and bosses" },
	tomato = { text = "20% chance of double damage", half = "10% chance of double damage" },
	corn = { text = "fires 25% faster", half = "fires 12% faster" },
	chili = { text = "hits harder the longer it fires, up to 35%", half = "hits harder the longer it fires, up to 17%" },
	sunflower = { text = "turrets close to it fire 12% faster", half = "turrets close to it fire 6% faster" },
	pumpkin = { text = "5% more damage for each zombie in range, up to 40%", half = "2.5% more damage for each zombie in range, up to 20%" },
}
C.Pass = { range = 0.3, slow = 0.2, slowTime = 2, big = 0.3, double = 0.2, speed = 0.25, heat = 0.35, heatEach = 0.05, aura = 0.12, auraReach = 20, crowd = 0.4, crowdEach = 0.05 }
C.AcidHurt = 1.15 -- a zombie standing in acid takes this much more damage from everything
C.Shots = {
	carrot = "slow darts that pierce three zombies in a line", lettuce = "gusts of leaves that push a crowd back", cabbage = "one huge cabbage at the strongest zombie", tomato = "acid pools that slow zombies and make them take 15% more damage",
	corn = "a nonstop stream of kernels", chili = "a cone of fire at close range", sunflower = "a charged sunbeam through everyone in its line", pumpkin = "spiked pumpkin mines, up to three at a time",
}
-- body, and how much of its bonus (1 is all). Range and speed are part of the numbers on screen, the rest happens in Server.Turrets.
local function bonus(d, body: string, pass: number)
	d.base, d.pass = body, pass
	if body == "carrot" then d.range *= 1 + C.Pass.range * pass elseif body == "corn" then d.rate /= 1 + C.Pass.speed * pass end
end
local raw = {}
for id, d in C.Turrets do
	raw[id] = table.clone(d)
	raw[id].stat = 1
	d.stat = 1
	bonus(d, id, 0.5)
	d.desc = "Fires " .. C.Shots[id] .. ". Its body " .. (C.Bodies[id].half:match("^%d") and "gives " or C.Bodies[id].half:match("^turrets") and "helps: " or "") .. C.Bodies[id].half .. "."
end
C.Mix = { stat = 1.3, essence = 1.6, bloom = 2, crops = 0.6, coins = 0.6 } -- strength of a mix, with an Essence, with a special pair; and the share of both turrets' prices it costs
function C.crossId(body: string, shot: string, essence: string?): string return "mix_" .. body .. "_" .. shot .. "_x" .. (essence or "") end
-- what a mix takes: crops for the body, crops for the shot, coins
function C.mixCost(body: string, shot: string): (number, number, number)
	local a, b = C.Turrets[body], C.Turrets[shot]
	return math.ceil(a.need * C.Mix.crops), math.ceil(b.need * C.Mix.crops), math.floor((a.coins + b.coins) * C.Mix.coins / 5 + 0.5) * 5
end
-- Turrets are placed, removed and upgraded at any time but during a wave: by day, before the first wave and in the break after each one (the owner's wish).
C.BreakTime = 120 -- pressing Ready ends it early
C.ReadyTime = 15 -- once most of the group is ready, the wave starts after this many seconds
function C.buildTime(day: number): number return day == 1 and 240 or 120 end -- the first night has Juniper's lesson in it
-- no wave is on: by day, and in the building time at night (State.Building)
function C.calm(): boolean
	local s = game:GetService("ReplicatedStorage").State
	return s:GetAttribute("Building") == true or s:GetAttribute("Phase") == "Day"
end
C.canBuild = C.calm

-- Stats of any turret: a plain crop id, a mix such as mix_cabbage_carrot_x or mix_cabbage_carrot_xtomato (with an Essence), or an old find such as mix_corn_chili_4.
-- Five pairs bloom into something special with an Essence, whichever crop is the body: { model, name }
C.Blooms = {
	chili_tomato = { "TR_DRAGONFRUIT", "Dragonfruit" }, cabbage_lettuce = { "TR_FROSTLOTUS", "Frost Lotus" }, chili_corn = { "TR_THUNDERORCHID", "Thunder Orchid" },
	corn_sunflower = { "TR_SOLARBLOOM", "Solar Bloom" }, pumpkin_sunflower = { "TR_VOIDROSE", "Void Rose" },
}
function C.bloom(id: string): any
	local a, b, n = id:match("^mix_(%a+)_(%a+)_(%w+)$")
	return n and ((tonumber(n) or 0) >= #C.Tiers or n:match("^x%a")) and C.Blooms[a < b and a .. "_" .. b or b .. "_" .. a] or nil
end
-- Bonus roll is independent of the regular tier, in units of 1/10000.
C.Wild = {}
C.WildOrder = {}
for i,row in {
	{"Brassbloom", "Legendary", Color3.fromHex("#ffb222"), 20, 0.2, 52, "Rapid seed bursts", 40},
	{"Haymaker", "Legendary", Color3.fromHex("#ff332c"), 88, 0.7, 10, "Alternating punches and knockback", 40},
	{"Snapjaw", "Legendary", Color3.fromHex("#ff369e"), 155, 1.4, 11, "Devours weakened walkers", 40},
	{"Briarlock", "Legendary", Color3.fromHex("#26f488"), 55, 3.8, 42, "Snaring roots", 40},
	{"Pyrodrake", "Mythic", Color3.fromHex("#ff5514"), 26, 0.25, 24, "Burning breath", 10},
	{"Tempest", "Mythic", Color3.fromHex("#588bff"), 88, 1.5, 52, "Chain lightning", 10},
	{"Rimebell", "Mythic", Color3.fromHex("#3aeaff"), 105, 3.2, 42, "Freezing pulse", 10},
	{"Eclipse", "Mythic", Color3.fromHex("#b234ff"), 140, 3.8, 42, "Gravity well", 10},
} do
	local id = "mix_wild_" .. row[1]:lower() .. "_1"
	local d = table.clone(raw[C.CropOrder[i]])
	d.crop, d.mix, d.wild, d.mode = C.CropOrder[i], true, row[1], "wild"
	d.damage,d.rate,d.range,d.hp,d.coins,d.need = row[4],row[5],row[6],i<=4 and 360 or 440,175,4
	d.name,d.desc,d.powerText,d.glow = row[2].." "..row[1],row[7],row[7],row[3]
	d.tierIndex,d.tier,d.weight = i<=4 and 7 or 8,{name=row[2],color=row[3],size=1,range=1,power=1},row[8]
	d.powers = {}
	C.Wild[id] = d
	table.insert(C.WildOrder,id)
end
function C.wildBonus(ticket)
	for _,id in C.WildOrder do
		ticket -= C.Wild[id].weight
		if ticket <= 0 then return id end
	end
end
function C.wildLabel()
	return string.format("Every mix with an Essence can also give a bonus plant: 4 Legendary at %.1f%% each, 4 Mythic at %.1f%% each.",C.Wild[C.WildOrder[1]].weight/100,C.Wild[C.WildOrder[5]].weight/100)
end
local mixed = {}
local function cross(id: string): any
	local body, shot, extra = id:match("^mix_(%a+)_(%a+)_x(%a*)$")
	if not body or body == shot or not C.Turrets[body] or not C.Turrets[shot] or extra ~= "" and not C.RareSeeds[extra] then return nil end
	local bloom, essence = C.bloom(id), extra ~= "" and C.RareSeeds[extra] or nil
	local d = table.clone(raw[shot])
	local stat = bloom and C.Mix.bloom or essence and C.Mix.essence or C.Mix.stat
	d.mix, d.body, d.shot, d.essence = true, body, shot, essence and extra or nil
	d.crop, d.need = body, C.Turrets[body].need -- upgrades take the body's crop
	d.coins = math.floor((C.Turrets[body].coins + C.Turrets[shot].coins) * (essence and 0.75 or 0.6) / 5 + 0.5) * 5
	d.damage *= stat
	d.stat = stat
	if d.dot then d.dot *= stat end
	bonus(d, body, 1)
	d.powers = essence and { [extra] = true } or {}
	d.tierIndex = bloom and 4 or essence and 3 or 1
	d.tier = { name = essence and "Infused" or "Mixed", color = essence and essence.color or C.Crops[body].color, size = essence and 1.12 or 1.04, range = 1, power = 1, stat = stat }
	d.glow = C.Crops[shot].color
	d.name = (essence and essence.power .. " " or "") .. (bloom and bloom[2] or C.Crops[shot].name .. " " .. C.Crops[body].name .. " Turret")
	d.powerText = essence and essence.power or C.Bodies[body].text
	d.desc = "Fires " .. C.Shots[shot] .. ". Body: " .. C.Bodies[body].text .. "." .. (essence and " " .. essence.desc or "")
	return d
end
function C.turret(id: string): any
	if C.Turrets[id] then return C.Turrets[id] end
	if C.Wild[id] then return C.Wild[id] end
	if mixed[id] then return mixed[id] end
	local new = cross(id)
	if new then mixed[id] = new return new end
	local body, power, n = id:match("^mix_(%a+)_(%a+)_(%d)$")
	local tier = C.Tiers[tonumber(n)] or tonumber(n) == 6 and C.Prismatic
	if not tier or not C.Turrets[body] or not C.RareSeeds[power] then return nil end
	local d = table.clone(raw[body])
	d.mix, d.tier, d.tierIndex = true, tier, tonumber(n)
	d.powers = { [power] = true }
	if tier.both then d.powers[body] = true end
	d.name = tier.name .. " " .. C.Crops[body].name .. " Turret"
	if C.bloom(id) then d.name = tier.name .. " " .. C.bloom(id)[2] end
	d.damage *= tier.stat
	d.stat = tier.stat
	bonus(d, body, tier.both and 1 or 0.5)
	d.hp *= tier.stat
	d.range *= tier.range
	d.coins *= 2
	if d.dot then d.dot *= tier.stat end
	d.glow = C.RareSeeds[power].color
	local list = {}
	for _, c in { power, body } do if d.powers[c] and not table.find(list, C.RareSeeds[c].power) then table.insert(list, C.RareSeeds[c].power) end end
	d.powerText = table.concat(list, " and ")
	d.desc = "Fires " .. C.Shots[body] .. ". " .. C.RareSeeds[power].desc .. (tier.both and power ~= body and " " .. C.RareSeeds[body].desc or "")
	mixed[id] = d
	return d
end
-- The same text with every ability in its own color, for labels with RichText on
local TONES = {
	{ "poison", rgb(196, 134, 255) }, { "slow zombies", rgb(140, 225, 255) }, { "push", rgb(140, 225, 255) }, { "freezes", rgb(140, 225, 255) }, { "cone of fire", rgb(255, 128, 72) }, { "flames", rgb(255, 128, 72) }, { "[Bb]urning", rgb(255, 128, 72) },
	{ "explode%a*", rgb(150, 255, 170) }, { "explosion", rgb(150, 255, 170) }, { "acid pools", rgb(190, 235, 90) }, { "pierce", rgb(255, 235, 90) }, { "%d+%%? faster", rgb(255, 235, 90) }, { "%d+%% farther", rgb(255, 190, 110) }, { "much faster", rgb(255, 235, 90) }, { "double damage", rgb(255, 120, 110) }, { "more damage", rgb(255, 120, 110) },
	{ "strongest zombie", rgb(255, 205, 120) }, { "sunbeam", rgb(255, 225, 120) }, { "mines", rgb(255, 170, 80) }, { "second zombie", rgb(255, 170, 80) }, { "lightning", rgb(140, 170, 255) }, { "[Ss]naring roots", rgb(110, 245, 160) }, { "Gravity well", rgb(206, 130, 255) }, { "knockback", rgb(255, 120, 110) }, { "Devours", rgb(255, 120, 190) }, { "Rapid", rgb(255, 235, 90) },
}
function C.tone(text: string, color: Color3): string return '<font color="#' .. color:ToHex() .. '">' .. text .. "</font>" end
function C.toned(text: string): string
	for _, q in TONES do text = text:gsub(q[1], function(w) return C.tone(w, q[2]) end) end
	return text
end
-- the names of a mixed turret's bonuses, each in its color. lines: also what each one does
function C.bonuses(d, lines: boolean?): string
	if d.wild then return C.tone(d.desc, d.tier.color:Lerp(Color3.new(1, 1, 1), 0.25)) end
	local list = {}
	if d.shot then
		local white = Color3.new(1, 1, 1)
		local function add(short, long, color) table.insert(list, C.tone(lines and long or short, color:Lerp(white, 0.35))) end
		add(C.Crops[d.shot].name .. " gun", "Gun: fires " .. C.Shots[d.shot] .. ".", C.Crops[d.shot].color)
		add(C.Bodies[d.body].text, "Body: " .. C.Bodies[d.body].text .. ".", C.Crops[d.body].color)
		if d.essence then add(C.RareSeeds[d.essence].power, C.RareSeeds[d.essence].power .. ": " .. C.RareSeeds[d.essence].desc, C.RareSeeds[d.essence].color) end
		return table.concat(list, lines and "\n" or " + ")
	end
	for _, id in C.CropOrder do
		local r = C.RareSeeds[id]
		if d.powers[id] then table.insert(list, C.tone(lines and r.power .. ": " .. r.desc or r.power, r.color:Lerp(Color3.new(1, 1, 1), 0.25))) end
	end
	return table.concat(list, lines and "\n" or " + ")
end
function C.turretCrop(id: string): string return C.turret(id).crop end
-- The numbers of a turret at a level, for every card that shows them: { word, value, share of a full bar }. The workshop's turret upgrade counts.
function C.turretStats(d, level: number?)
	local hit = d.damage * C.TurretLevelScale[level or 1] * (1 + C.shed("plating"))
	local function fill(n, most) return math.clamp(math.sqrt(n / most), 0.04, 1) end
	local function show(n) return n < 20 and (("%.1f"):format(n):gsub("%.0$", "")) or tostring(math.floor(n + 0.5)) end
	return {
		{ "Damage", show(hit), fill(hit, 1500) },
		{ "Attacks a second", show(1 / d.rate), fill(1 / d.rate, 7) },
		{ "Damage a second", show(hit / d.rate), fill(hit / d.rate, 500) },
		{ "Range", show(d.range), fill(d.range, 130) },
	}
end

-- WEAPONS --------------------------------------------------------------
C.QuickReload = 0.8 -- share of the reload time when a round is still loaded
-- How long a reload takes. Topping up a gun that still has a round in it is quicker, because it needs no racking.
-- A gun that is fed one by one (single) takes as long as the shells that go in. g: { mag, reserve }
function C.reloadTime(d, g): number
	if d.single then return d.reload * (0.4 + 0.1 * math.clamp(math.min(d.mag - g.mag, g.reserve), 1, 6)) end
	return d.reload * (g.mag > 0 and C.QuickReload or 1)
end
C.WeaponOrder = { "pitchfork", "popper", "harrow", "husker", "longstalk", "gourd", "sunlance" }
C.Weapons = {
	pitchfork = { name = "Field Axe", slot = "melee", price = 0, damage = 45, rate = 0.6, range = 9, melee = true, desc = "Never runs dry." },
	popper = { name = "Service Pistol", price = 0, damage = 22, head = 2, rate = 0.17, mag = 12, reserve = 48, reload = 1.6, range = 220, spread = 0.8, recoil = 1, color = rgb(150, 230, 90), desc = "A trusty sidearm." },
	harrow = { name = "Pump Shotgun", price = 450, damage = 17, head = 1.5, rate = 0.8, mag = 6, reserve = 24, reload = 3.2, single = true, range = 80, spread = 4.5, pellets = 8, recoil = 3.5, color = rgb(255, 190, 90), hearts = 0, desc = "Clears a gate in one blast." },
	husker = { name = "AK-47", price = 900, damage = 12, head = 1.7, rate = 0.1, mag = 30, reserve = 120, reload = 2.3, range = 160, spread = 2, auto = true, recoil = 0.7, color = rgb(250, 220, 90), hearts = 2, desc = "Steady automatic fire." },
	longstalk = { name = "M24 Rifle", price = 1400, damage = 130, head = 3, rate = 0.9, mag = 6, reserve = 24, reload = 2.45, range = 400, spread = 0.1, pierce = 3, recoil = 4, color = rgb(160, 255, 190), hearts = 3, desc = "One shot pierces three zombies." },
	gourd = { name = "Grenade Launcher", price = 2600, damage = 190, rate = 1.1, mag = 6, reserve = 12, reload = 4.2, range = 200, spread = 0.4, splash = 15, recoil = 5, color = rgb(255, 140, 40), hearts = 5, desc = "Explosive rounds." },
	sunlance = { name = "M4 Carbine", price = 6000, damage = 34, head = 1.5, rate = 0.06, mag = 90, reserve = 180, reload = 2.8, range = 250, spread = 0.3, auto = true, pierce = 4, recoil = 0.3, color = rgb(255, 235, 130), hearts = 8, desc = "High-capacity automatic rifle. The mystery box can give it early." },
}
-- Crate weapons (which crate rarity each has is in Loot.Relics). They can't be bought.
-- act: how the weapon attacks (Client.Arcana aims it, Server.Arcana does the damage). how: the one-line hint shown when it is drawn.
-- charge: seconds to a full charge. power: extra numbers for its swings, handled in Server.Combat. cleave: how many zombies one swing can hit.
C.RelicOrder = {}
for _, k in Loot.Relics do table.insert(C.RelicOrder, k.id) end
for id, d in {
	whiteout = { name = "Whiteout", kind = "Frost lance", act = "charge", charge = 1.1, damage = 460, head = 2.5, rate = 0.3, mag = 5, reserve = 25, reload = 2.3, range = 420, spread = 0, recoil = 4, zoom = 38, color = rgb(150, 225, 255), how = "Hold to charge, let go to fire. Hit frozen zombies to shatter them", desc = "Charge a lance of ice that goes through everyone and freezes them solid. Hit a frozen zombie to shatter it." },
	basilisk = { name = "Basilisk", kind = "Venom lobber", act = "glob", damage = 60, rate = 0.5, mag = 8, reserve = 40, reload = 2.1, range = 150, spread = 0, recoil = 2, color = rgb(90, 235, 120), how = "Lobs venom that leaves a burning pool. Aim at their feet", desc = "Lobs venom that bursts into a pool. Zombies that walk through it slow down and melt." },
	ripsaw = { name = "Ripsaw", kind = "Blade thrower", act = "blade", damage = 125, rate = 0.42, mag = 6, reserve = 30, reload = 2.2, range = 130, spread = 0, recoil = 1.6, color = rgb(255, 150, 60), how = "The blade jumps between zombies, then flies back into the gun", desc = "Fires a saw blade that jumps between seven zombies, then flies back into the gun." },
	leviathan = { name = "Leviathan", kind = "Abyssal harpoon", act = "hook", damage = 260, head = 1.8, rate = 0.8, mag = 4, reserve = 20, reload = 2.2, range = 240, spread = 0, recoil = 4, color = rgb(70, 240, 210), how = "Fire to skewer a line of zombies. Fire again to reel them in", desc = "Skewers up to five zombies on one chain. Fire again to reel them all in." },
	requiem = { name = "Requiem", kind = "Pipe organ cannon", act = "lock", damage = 190, rate = 0.5, mag = 12, reserve = 48, reload = 2.6, range = 220, spread = 0, splash = 9, recoil = 3, color = rgb(230, 130, 255), how = "Hold and sweep over zombies to mark them. Let go to play the notes", desc = "Hold to mark up to six zombies, then let go. One exploding note hunts down each of them." },
	cindermaw = { name = "Cindermaw", kind = "Dragon breath", act = "breath", damage = 24, rate = 0.1, mag = 80, reserve = 240, reload = 2.2, range = 36, spread = 0, recoil = 0.12, color = rgb(255, 110, 40), how = "Hold to breathe fire. The ground keeps burning", desc = "Breathes a stream of dragon fire and sets the ground alight." },
	eventide = { name = "Eventide", kind = "Gravity cannon", act = "orb", damage = 480, rate = 0.9, mag = 4, reserve = 16, reload = 2.4, range = 170, spread = 0, splash = 18, recoil = 4, color = rgb(170, 90, 255), how = "Fire a dark star. Fire again to burst it", desc = "A slow dark star drags zombies along with it. You choose the moment it bursts." },
	sunfall = { name = "Sunfall", kind = "Phoenix bow", act = "rain", charge = 1, damage = 120, rate = 1, mag = 6, reserve = 30, reload = 2.2, range = 190, spread = 0, recoil = 1.4, color = rgb(255, 180, 60), how = "Hold to widen the circle, let go to rain fire arrows on it", desc = "Mark a circle on the ground and burning arrows rain down on it. Hold longer for more arrows." },
	bloodmoon = { name = "Bloodmoon", kind = "Crescent scythe", act = "scythe", cool = 3, damage = 165, rate = 0.62, range = 14, melee = true, cleave = 8, color = rgb(255, 60, 70), power = { arc = 0.6, feed = 3 }, how = "Swing to heal yourself. Right click throws the scythe out and back", desc = "Wide cuts that heal you. The aim button throws it out and back through the horde." },
	encore = { name = "Encore", kind = "Sonic blaster", act = "beat", beat = 0.6, damage = 75, rate = 0.45, mag = 16, reserve = 64, reload = 2, range = 62, spread = 0, recoil = 2, color = rgb(80, 240, 255), how = "Fire when the ring closes. Four on the beat makes it huge", desc = "Fire on the beat. Every shot in time makes the next one wider, louder and stronger." },
	hivequeen = { name = "Hivequeen", kind = "Hive launcher", act = "hive", damage = 62, rate = 0.7, mag = 3, reserve = 18, reload = 2.4, range = 140, spread = 0, recoil = 2, color = rgb(255, 200, 50), how = "Hives stick where they land and the bees do the hunting. Three at once", desc = "Plants up to three hives. Their bees hunt every zombie nearby on their own." },
	stormbell = { name = "Stormbell", kind = "Thunder hammer", act = "hammer", cool = 4, damage = 210, rate = 0.85, range = 12, melee = true, cleave = 5, color = rgb(120, 200, 255), power = { storm = 130 }, how = "Swing for lightning. Right click leaps and slams the ground", desc = "Every swing forks lightning. The aim button leaps into the air and crashes down on the horde." },
} do
	d.relic, d.rarity, d.price = true, Loot.relic[id].rarity, 0
	C.Weapons[id] = d
end
-- Right click does an ability on these instead of aiming (Whiteout, the sniper, keeps its scope). It uses no ammo. cool: seconds until the next one.
-- The damage is in Server.Powers, the pictures are in Client.PowersFx. Bloodmoon's and Stormbell's are older and live in Arcana.
for id, q in {
	basilisk = { "Stone Gaze", 12 }, ripsaw = { "Saw Ring", 14 }, leviathan = { "Tidal Wave", 12 }, requiem = { "Grand Chord", 14 }, cindermaw = { "Fireball", 10 },
	eventide = { "Dark Step", 12 }, sunfall = { "Phoenix", 14 }, encore = { "Bass Drop", 12 }, hivequeen = { "Swarm", 14 },
	bloodmoon = { "Crescent Throw", C.Weapons.bloodmoon.cool }, stormbell = { "Thunder Leap", C.Weapons.stormbell.cool },
} do C.Weapons[id].alt = { name = q[1], cool = q[2] } end
-- Weapons that only come from the mystery box. Their odds are in Loot.Box, and Bram can upgrade them like any other.
C.BoxOrder = { "latch", "deputy", "cutdown", "rattle", "longspur", "switchback", "marshal", "gatekeeper", "copperline", "ranger", "kestrel", "undertow", "lookout", "breach", "ox" }
for id, d in {
	latch = { name = "Latch", class = "pistol", damage = 19, head = 2, rate = 0.13, mag = 15, reserve = 75, reload = 1.5, range = 200, spread = 1, recoil = 0.9, desc = "A compact pistol that fires as fast as you can tap." },
	deputy = { name = "Deputy", class = "pistol", damage = 56, head = 2.4, rate = 0.36, mag = 6, reserve = 36, reload = 2.1, range = 180, spread = 0.8, recoil = 2.2, desc = "Snub revolver. Six hard hits." },
	cutdown = { name = "Cutdown", class = "shotgun", damage = 21, head = 1.4, rate = 0.32, mag = 2, reserve = 24, reload = 1.7, range = 48, spread = 7, pellets = 10, recoil = 5, desc = "Sawed-off double barrel. Two shots, both of them huge." },
	rattle = { name = "Rattle", class = "smg", damage = 9.5, head = 1.6, rate = 0.075, mag = 32, reserve = 160, reload = 2, range = 120, spread = 3, auto = true, recoil = 0.55, desc = "Scrap submachine gun. Loud, shaky and quick." },
	longspur = { name = "Longspur", class = "sniper", damage = 110, head = 3, rate = 1.05, mag = 5, reserve = 25, reload = 2.5, range = 400, spread = 0.1, pierce = 2, recoil = 3.6, zoom = 32, desc = "An old hunting rifle that goes through two at once." },
	switchback = { name = "Switchback", class = "smg", damage = 12, head = 1.7, rate = 0.07, mag = 24, reserve = 144, reload = 1.6, range = 130, spread = 2.4, auto = true, recoil = 0.6, desc = "A machine pistol with a long magazine and a short temper." },
	marshal = { name = "Marshal", class = "pistol", damage = 98, head = 2.6, rate = 0.44, mag = 6, reserve = 36, reload = 2.2, range = 260, spread = 0.4, pierce = 2, recoil = 3.4, zoom = 24, desc = "Heavy revolver. One round goes through two zombies." },
	gatekeeper = { name = "Gatekeeper", class = "shotgun", damage = 21, head = 1.5, rate = 0.76, mag = 7, reserve = 28, reload = 3.2, single = true, range = 85, spread = 4, pellets = 8, recoil = 3.6, desc = "A heavy pump shotgun that keeps a gate shut." },
	copperline = { name = "Copperline", class = "rifle", damage = 82, head = 2.6, rate = 0.42, mag = 10, reserve = 50, reload = 3.2, single = true, range = 320, spread = 0.3, pierce = 2, recoil = 2.4, zoom = 26, desc = "Lever rifle. Work the lever as fast as you dare." },
	ranger = { name = "Ranger", class = "rifle", damage = 17, head = 1.7, rate = 0.095, mag = 30, reserve = 150, reload = 2.2, range = 220, spread = 1.1, auto = true, recoil = 0.6, desc = "Patrol carbine. Steady and easy to aim." },
	kestrel = { name = "Kestrel", class = "rifle", damage = 21, head = 1.7, rate = 0.08, mag = 36, reserve = 180, reload = 2.1, range = 230, spread = 0.9, auto = true, pierce = 2, recoil = 0.55, desc = "Compact bullpup rifle. Rounds pass through the first zombie." },
	undertow = { name = "Undertow", class = "smg", damage = 15, head = 1.6, rate = 0.055, mag = 60, reserve = 240, reload = 2.2, range = 130, spread = 2.2, auto = true, recoil = 0.45, desc = "Drum-fed submachine gun. Sixty rounds before you blink." },
	lookout = { name = "Lookout", class = "sniper", damage = 200, head = 3.2, rate = 0.85, mag = 8, reserve = 32, reload = 2.45, range = 460, spread = 0.05, pierce = 4, recoil = 4.2, zoom = 46, desc = "Scoped rifle. One shot, up to four zombies." },
	breach = { name = "Breach", class = "shotgun", damage = 15, head = 1.4, rate = 0.28, mag = 12, reserve = 60, reload = 2.4, range = 75, spread = 5, pellets = 8, auto = true, recoil = 2.6, desc = "Automatic shotgun. Hold the trigger and lean in." },
	ox = { name = "Ox", class = "heavy", damage = 26, head = 1.6, rate = 0.09, mag = 100, reserve = 200, reload = 3.4, range = 240, spread = 2, auto = true, pierce = 2, recoil = 0.8, desc = "Light machine gun. A hundred rounds on the belt." },
} do
	d.price, d.box, d.color = 0, true, rgb(255, 214, 140)
	C.Weapons[id] = d
end
-- BLADES: melee weapons from crates (Loot.Blades has their rarity). sold: Bram has it in town as well.
-- rate is the time between two blows of Client.Motions, beats makes single blows of the combo take longer. arc: how far to the side it reaches (lower is wider).
-- shove: studs a zombie is knocked back. finish: what the last blow adds. after: which blow that is, as many as the combo has. damage: times the usual.
-- bleed: more damage over 1.5 seconds, blast: an explosion, both as a share of the weapon's damage.
C.BladeOrder = { "broadsword", "battleaxe", "hedgefang", "katana", "backfire" }
for id, d in {
	broadsword = { name = "Broadsword", kind = "Scrap sword", sold = true, damage = 62, rate = 0.72, range = 10, cleave = 4, arc = 0.35, color = rgb(214, 226, 244), how = "Steady cuts with a little more reach than the axe", desc = "An old blade with a wrench for a guard. Steady cuts, and four zombies in one swing." },
	battleaxe = { name = "Battle Axe", kind = "Heavy axe", sold = true, damage = 115, rate = 0.95, range = 10, cleave = 4, arc = 0.3, shove = 5, color = rgb(255, 196, 76), how = "Slow and heavy. Every hit knocks them back", desc = "Half road sign, half saw blade. Slow, but every hit knocks zombies back." },
	hedgefang = { name = "Hedgefang", kind = "Twin blades", sold = true, damage = 28, rate = 0.28, beats = { 1, 1, 1, 1.4, 2.2 }, range = 8.5, cleave = 3, arc = 0.4, finish = { after = 5, damage = 2, bleed = 1.5 }, color = rgb(146, 232, 88), how = "Keep cutting. The fifth blow uses both blades and makes them bleed", desc = "Hedge shears, one for each hand. Very fast, and the fifth blow cuts twice as deep and makes them bleed." },
	katana = { name = "Katana", kind = "Long blade", damage = 74, rate = 0.46, range = 12.5, cleave = 6, arc = 0.1, color = rgb(104, 232, 214), how = "Fast, wide cuts with a long reach", desc = "Fast, wide cuts that reach further than any other blade you can carry into a run." },
	backfire = { name = "Backfire", kind = "Engine fists", damage = 60, rate = 0.38, beats = { 1, 1, 1.5, 2 }, range = 8, cleave = 2, arc = 0.5, finish = { after = 4, damage = 1, blast = 2, radius = 9, reach = 5 }, color = rgb(255, 122, 44), how = "Get close. The fourth punch uses both fists and explodes", desc = "Two engines for fists. Short reach, hard punches, and the fourth one explodes." },
} do
	d.slot, d.class, d.melee, d.price = "melee", "melee", true, 0
	C.Weapons[id] = d
end
for _, k in Loot.Blades do C.Weapons[k.id].rarity = k.rarity end
-- class sorts weapons in the inventory
for id, class in { pitchfork = "melee", popper = "pistol", harrow = "shotgun", husker = "rifle", longstalk = "sniper", gourd = "heavy", sunlance = "rifle" } do C.Weapons[id].class = class end
C.Weapons.pitchfork.rarity, C.Weapons.popper.rarity = 1, 1
for _, w in Loot.Box.weapons do C.Weapons[w.id].rarity = w.rarity end
for _, id in C.RelicOrder do C.Weapons[id].class = C.Weapons[id].melee and "melee" or "exotic" end
C.WeaponClasses = { { "pistol", "Pistols" }, { "smg", "SMGs" }, { "shotgun", "Shotguns" }, { "rifle", "Rifles" }, { "sniper", "Snipers" }, { "heavy", "Heavy" }, { "exotic", "Exotic" }, { "melee", "Melee" } }

-- LOADOUT: one melee weapon and two primary weapons, kept in the profile as kit = { melee, one, two }.
C.Slots = { { "melee", "Melee" }, { "one", "Primary 1" }, { "two", "Primary 2" } }
function C.fits(slot: string, id: string): boolean
	local d = C.Weapons[id]
	return d ~= nil and (slot == "melee" or slot == "one" or slot == "two") and (d.melee == true) == (slot == "melee")
end
function C.slotOf(p, id: string): string?
	for slot, held in p.kit do if held == id then return slot end end
	return nil
end
-- What a player has with them, in the order of the number keys. There is always a melee weapon and a gun.
function C.arsenal(p): { string }
	if not p then return {} end
	local kit = p.kit or {}
	local list = { kit.melee and p.weapons[kit.melee] and C.fits("melee", kit.melee) and kit.melee or "pitchfork" }
	for _, slot in { "one", "two" } do
		local id = kit[slot]
		if id and p.weapons[id] and C.fits(slot, id) and not table.find(list, id) then table.insert(list, id) end
	end
	if #list == 1 then table.insert(list, "popper") end
	return list
end
-- The first loadout of a save from before there were loadouts: the crate weapon it carried, then the best guns it owns.
function C.firstKit(p)
	local kit = { melee = "pitchfork" }
	local function add(id)
		if not id or not p.weapons[id] or not C.Weapons[id] then return end
		if C.Weapons[id].melee then kit.melee = id elseif not kit.one then kit.one = id elseif not kit.two and kit.one ~= id then kit.two = id end
	end
	add(p.carry)
	for i = #C.WeaponOrder, 2, -1 do add(C.WeaponOrder[i]) end
	return kit
end
-- RUNS: every bus ride is a new run. What a player keeps between runs is in profile.vault, and one of each can be brought along.
C.RunNights = 25 -- after these the run goes on as endless
-- after nights 5, 10, 15 and 20 a group can pause its run and go on another day
function C.canPause(day: number): boolean return day > 1 and (day - 1) % 5 == 0 and day <= C.RunNights end
C.Rejoin = 600 -- seconds to get back into a run after leaving it
function C.keptWeapon(id: string): boolean return C.Weapons[id] ~= nil and (C.Weapons[id].rarity or 1) >= 5 end
function C.keptTurret(id: string): boolean return id:match("^mix_wild_") ~= nil or (tonumber(id:match("^mix_%a+_%a+_(%d)$")) or 0) >= 4 end
-- The legendary weapon and the rare turret picked in the depot are unlocked for the run, not handed over: Bram sells the weapon, and the turret
-- is made at the cauldron from crops and coins. Mythic ones wait until the first boss is beaten. Each further turret costs more.
C.Unlock = { weapon = { 1800, 3200 }, turret = { 500, 1000 }, crops = { 6, 10 }, mythicDay = C.BossEvery and C.BossEvery + 1 or 6 }
function C.unlockWeapon(id: string): (number, number)
	local top = (C.Weapons[id].rarity or 1) >= 6
	return C.Unlock.weapon[top and 2 or 1], top and C.Unlock.mythicDay or 1
end
-- crops of its kind, coins, and the first night it can be built
function C.unlockTurret(id: string, built: number?): (number, number, number)
	local d = C.turret(id)
	local top = d.wild and d.tierIndex >= 8
	return C.Unlock.crops[top and 2 or 1], C.Unlock.turret[top and 2 or 1] * (1 + (built or 0)), top and C.Unlock.mythicDay or 1
end
function C.keptItem(id: string): boolean return id:match("^crate_") ~= nil or id:match("^decor_") ~= nil end
C.WeaponUpgradeCost = { 460, 1380, 3450, 7500, 13800, 23000 }
C.WeaponUpgradeScale = { [0] = 1, 1.5, 2.2, 3.2, 4.4, 5.8, 7.5 }
-- Ammo is scarce: guns are filled at nightfall, and after that zombies drop it. There is no box that sells it (the owner's wish).
-- drop: chance for each zombie that falls in a wave, whoever stops it. sure: after this many without a drop the next one has it.
-- share: how much of a gun's spare rounds one pickup gives. last: seconds it stays. boss: how many a boss leaves
C.Ammo = { drop = 0.096, sure = 18, share = 0.25, last = 60, boss = 3 }
function C.ammoPickup(id: string): number return math.ceil(C.Weapons[id].reserve * C.Ammo.share) end

-- TONICS (perks for the rest of the run) ---------------------------------------------
C.PerkOrder = { "ironroot", "heartwood", "goldroot", "quickpick", "swiftsap", "greenthumb" }
C.Perks = {
	-- health: how much each one adds to the 100 everyone starts with
	ironroot = { name = "Ironroot Tonic", price = 800, health = 75, desc = "+75 health." },
	heartwood = { name = "Heartwood Draught", price = 3500, health = 100, desc = "+100 health, for the harder nights." },
	goldroot = { name = "Goldroot Elixir", price = 9000, health = 150, desc = "+150 health. Osric's strongest brew." },
	quickpick = { name = "Quickpick Tonic", price = 700, desc = "Reload 40% faster." },
	swiftsap = { name = "Swift Sap", price = 600, desc = "Run 20% faster." },
	greenthumb = { name = "Greenthumb Brew", price = 900, desc = "+1 crop from every harvest." },
}

-- DECORATIONS ------------------------------------------------------------
-- indoor pieces only go inside the house. wall pieces hang on its walls.
C.DecorOrder = { "bed", "sofa", "armchair", "table", "chair", "rug", "bookshelf", "wardrobe", "stove", "fireplace", "floorlamp", "houseplant", "clock", "painting", "sconce", "flowerpot", "bench", "lantern", "scarecrow", "gnome", "fountain" }
C.Decor = {
	bed = { name = "Quilted Bed", price = 220, indoor = true },
	sofa = { name = "Sofa", price = 180, indoor = true },
	armchair = { name = "Armchair", price = 110, indoor = true },
	table = { name = "Oak Table", price = 120, indoor = true },
	chair = { name = "Oak Chair", price = 45, indoor = true },
	rug = { name = "Woven Rug", price = 90, indoor = true, soft = true },
	bookshelf = { name = "Bookshelf", price = 160, indoor = true },
	wardrobe = { name = "Wardrobe", price = 170, indoor = true },
	stove = { name = "Kitchen Stove", price = 240, indoor = true },
	fireplace = { name = "Stone Fireplace", price = 400, indoor = true },
	floorlamp = { name = "Floor Lamp", price = 75, indoor = true },
	houseplant = { name = "House Plant", price = 55, indoor = true },
	clock = { name = "Tall Clock", price = 260, indoor = true },
	painting = { name = "Painting", price = 95, indoor = true, wall = true },
	sconce = { name = "Wall Lamp", price = 65, indoor = true, wall = true },
	flowerpot = { name = "Flower Pot", price = 40 },
	bench = { name = "Garden Bench", price = 80 },
	lantern = { name = "Lantern Post", price = 120 },
	scarecrow = { name = "Scarecrow", price = 200 },
	gnome = { name = "Lucky Gnome", price = 350 },
	fountain = { name = "Stone Fountain", price = 1200 },
}

-- FORAGE -------------------------------------------------------------------
C.Forage = {
	berry = { name = "Wild Berries", sell = 14, color = rgb(120, 60, 180) },
	glowcap = { name = "Glowcap", sell = 24, color = rgb(80, 220, 220) },
	moonpetal = { name = "Moonpetal", sell = 36, color = rgb(210, 190, 255) },
	sunstone = { name = "Sunstone", sell = 70, color = rgb(255, 190, 60) },
}

-- THE HEART TREE ---------------------------------------------------------
C.Tree = {
	baseHP = 2500, hpPerLevel = 1000, maxLevel = 7,
	upgradeCost = { 2000, 4000, 7500, 12000, 18000, 26000 },
	turretCap = 10, capPerLevel = 4,
	pulseNeed = 100, pulseDamage = 150, pulsePerLevel = 120,
	sunPerHour = 7, -- sunlight stored per daylight hour: a whole day fills it
	dawnHeal = 0.25, -- share of its health that comes back after a night
}

-- ZOMBIES ------------------------------------------------------------------
C.Zombies = {
	-- THE FIVE ARCHETYPES (models: Z_WALKER, Z_GIANT, Z_SHADOW, Z_CRAWLER, Z_BLOATER). look: which body it wears, if not its own id
	shambler = { name = "Walker", look = "walker", hp = 70, speed = 10, damage = 12, rate = 1.2, coins = 10, scale = 1, reach = 5, height = 6 },
	-- treeOnly: walks past players and turrets, straight to the Heart Tree
	brute = { name = "Giant", look = "giant", treeOnly = true, hp = 480, speed = 8, damage = 40, rate = 1.9, coins = 60, scale = 1, reach = 8, height = 12, from = 6 },
	shadow = { name = "Shadow", hp = 30, speed = 24, damage = 24, rate = 1, coins = 18, scale = 1, reach = 5, height = 5.6, from = 3 },
	crawler = { name = "Crawler", hp = 50, speed = 13, damage = 9, rate = 1, coins = 11, scale = 1, reach = 5, height = 2.4, from = 2 },
	-- fuse: a player this close sets it off. It stops, swells for fuseTime seconds, then blows up (blast is the radius)
	bloater = { name = "Bloater", tint = rgb(150, 220, 90), plain = true, hp = 90, speed = 9, damage = 14, burst = 45, rate = 1.8, coins = 30, scale = 1, reach = 5, height = 6.4, from = 4, blast = 16, fuse = 9, fuseTime = 1.1 },
	-- THE SPECIAL ONES
	-- look: borrows another zombie's body and habits. tint: washes it in a color
	husk = { name = "Halden Husk", look = "walker", tint = rgb(108, 124, 92), hp = 230, speed = 9, damage = 16, rate = 1.3, coins = 32, scale = 1, reach = 5, height = 6, from = 7, armor = true },
	screamer = { name = "Screamer", look = "walker", tint = rgb(190, 120, 255), hp = 80, speed = 13, damage = 8, rate = 1, coins = 34, scale = 1, reach = 5, height = 5.4, from = 8 },
	gilded = { name = "Gilded Walker", look = "walker", tint = rgb(255, 200, 50), hp = 160, speed = 15, damage = 6, rate = 1.4, coins = 120, scale = 1, reach = 5, height = 6, rare = true },
	king = { name = "The Harvest King", model = "HARVEST", glow = rgb(255, 150, 50), hp = 4300, speed = 8, damage = 70, rate = 2, coins = 600, scale = 1, reach = 12, height = 16, boss = true, cool = 7, hurt = 34, moves = { { "Quake", 38 }, { "Meteors", 60 }, { "Salvo", 80 }, { "Star", 36, true }, { "Spiral", 56, true } } },
	warden = { name = "The Rootbound Warden", look = "king", model = "ROOTBOUND", tint = rgb(120, 200, 255), hp = 4100, speed = 10, damage = 60, rate = 1.6, coins = 900, scale = 1, reach = 12, height = 16, boss = true, brings = "shadow", cool = 6, hurt = 32, moves = { { "Vines", 60 }, { "Volley", 64 }, { "Star", 36 }, { "Storm", 46, true }, { "Salvo", 80, true } } },
}
-- MINI BOSSES (Server.Titans has their attacks, Shared.BossTracks their animations). moves: the attacks, how close a target must be for each, and true if it waits for half health.
-- cool: seconds between attacks. hurt: damage of a clean hit
for id, d in {
	jackknuckle = { name = "Jackknuckle", tint = rgb(255, 92, 74), hp = 2300, speed = 13, damage = 20, rate = 1.3, coins = 260, reach = 9, height = 16, moves = { { "DoubleTake", 17 }, { "Salvo", 72 }, { "Leap", 52 }, { "Flurry", 19, true }, { "Volley", 60, true } }, cool = 3.6, hurt = 26 },
	belladonna = { name = "Belladonna", tint = rgb(190, 110, 255), hp = 2500, speed = 8, damage = 18, rate = 1.8, coins = 280, reach = 9, height = 17, moves = { { "Sporefall", 58 }, { "Volley", 64 }, { "Vines", 60 }, { "Star", 36, true }, { "Spiral", 56, true } }, cool = 6, hurt = 26 },
	wreckmaster = { name = "The Wreckmaster", tint = rgb(255, 176, 60), hp = 3100, speed = 9, damage = 24, rate = 1.9, coins = 320, reach = 10, height = 18, moves = { { "Derail", 44 }, { "Salvo", 72 }, { "Charge", 54 }, { "Quake", 34, true }, { "Volley", 60, true } }, cool = 5, hurt = 36 },
	deadair = { name = "Dead Air", tint = rgb(90, 220, 255), hp = 2850, speed = 9, damage = 20, rate = 1.7, coins = 320, reach = 10, height = 19, moves = { { "Blackout", 40 }, { "Spiral", 56 }, { "Static", 60 }, { "Storm", 46, true }, { "Salvo", 72, true } }, cool = 6, hurt = 30 },
	kiln = { name = "Kiln", tint = rgb(255, 110, 40), hp = 3800, speed = 7.5, damage = 26, rate = 2.1, coins = 360, reach = 11, height = 21, moves = { { "Boilover", 27 }, { "Volley", 64 }, { "Meteors", 60 }, { "Eruption", 18, true }, { "Spiral", 56, true } }, cool = 5, hurt = 10 },
} do
	d.look, d.boss, d.mini, d.plain, d.scale = id, true, true, true, 1
	C.Zombies[id] = d
end
C.Zombies.pod = { name = "Spore Pod", look = "pod", hp = 70, speed = 0, damage = 0, rate = 9, coins = 0, scale = 1, reach = 0, height = 5, rare = true, plain = true, prop = true, tint = rgb(190, 255, 120) }
C.MiniOrder = { "jackknuckle", "belladonna", "wreckmaster", "deadair", "kiln" }
-- Which mini boss joins a wave. From night 4 one leads the last wave (the big boss has every fifth night), and from night 8 another comes halfway.
function C.mini(day: number, wave: number, waves: number): string?
	if day < 4 then return nil end
	local n = day - math.floor(day / C.BossEvery) - 4
	if wave == waves and day % C.BossEvery ~= 0 then return C.MiniOrder[n % 5 + 1] end
	if day >= 8 and wave == math.ceil(waves / 2) then return C.MiniOrder[(n + 2) % 5 + 1] end
	return nil
end
-- Where each mini boss walks by day. Beaten, it leaves a crate and comes back the next morning
C.Lairs = {
	{ kind = "belladonna", place = "Crystal Hollow", x = 0, z = -1225, r = 40 },
	{ kind = "deadair", place = "the graveyard", x = 10, z = 1215, r = 45 },
	{ kind = "jackknuckle", place = "the funfair", x = -1140, z = 1245, r = 40 },
	{ kind = "wreckmaster", place = "the freight yard", x = 1090, z = 1290, r = 45 },
	{ kind = "kiln", place = "the Old Ruins", x = -1210, z = 45, r = 40 },
}
C.LairHP = 1.6 -- they are tougher at home
-- Below half health a boss is enraged. speed: how much faster it walks. rest: how much of the pause between attacks is left. swing: the same for its plain blows
C.Rage = { speed = 1.5, rest = 0.4, swing = 0.55 }
C.GildedChance = 0.0096 -- of each zombie in a night. It drops a crate
-- Bosses take turns, one every fifth night.
function C.boss(day: number): string? return day % C.BossEvery == 0 and (day / C.BossEvery % 2 == 1 and "king" or "warden") or nil end
-- SPECIAL NIGHTS: announced at dawn. speed and pay multiply, count multiplies the size of each wave.
C.EventChance = 0.45
C.EventFrom = 4 -- the first night that can be a special one
C.EventOrder = { "blood", "fog", "stampede", "gilded", "shadow", "crawl", "outbreak", "blackout", "march", "siege", "eclipse" }
-- weight: how often. from: the first night it can come. hard: never together with hard weather or a hard daytime event.
-- mix: how many times more often a kind of zombie comes. The wave gets smaller or bigger to match, so its health in total stays that of an ordinary night times force.
-- tip: what the morning radio tells players to do about it
C.Events = {
	blood = { name = "Blood Moon", icon = "🔴", weight = 10, hard = true, tip = "Bigger, faster waves. Repair the gates and bring turrets that slow", desc = "Zombies are faster, and every kill pays double.", speed = 1.18, force = 1.1, pay = 2, color = rgb(255, 70, 60) },
	fog = { name = "Dead Fog", icon = "🌫️", weight = 12, tip = "You won't see them coming. Trust the turrets and watch the compass", desc = "You can't see far. Kills pay 50% more.", pay = 1.5, color = rgb(170, 190, 180) },
	stampede = { name = "Stampede", icon = "🐾", weight = 12, tip = "They all come through one gate in each wave. Keep room to move your fight", desc = "Everything comes through one gate.", force = 1.2, oneGate = true, pay = 1.2, color = rgb(255, 170, 80) },
	gilded = { name = "Golden Horde", icon = "🪙", weight = 10, tip = "Look for golden zombies and don't let one get away", desc = "Golden zombies carry crates. Catch them.", golden = 5, color = rgb(255, 210, 70) },
	shadow = { name = "Shadow Night", icon = "👤", weight = 9, from = 5, tip = "Shadows are fast but weak. Bring quick turrets and stay near them", desc = "Shadows hunt in packs tonight.", mix = { shadow = 7 }, pay = 1.3, color = rgb(150, 120, 235) },
	crawl = { name = "Crawling Nightmare", icon = "🕷️", weight = 9, from = 5, tip = "Lots of low, quick targets. Turrets that hit many at once do best", desc = "The ground is full of crawlers.", mix = { crawler = 7 }, pay = 1.3, color = rgb(190, 150, 90) },
	outbreak = { name = "Explosive Outbreak", icon = "💥", weight = 9, from = 6, tip = "Shoot bloaters from far away. One blast can clear the ones around it", desc = "Bloaters everywhere. Keep your distance.", mix = { bloater = 7 }, pay = 1.4, color = rgb(160, 225, 90) },
	blackout = { name = "Blackout", icon = "🔦", weight = 9, from = 5, tip = "Every lamp goes out. Fight close to the Heart Tree, it still glows", desc = "The lamps are dead. Only the tree gives light.", dark = true, pay = 1.4, color = rgb(130, 150, 190) },
	march = { name = "Giant March", icon = "🦶", weight = 7, from = 10, hard = true, tip = "Giants walk straight to the tree. Plant turrets with strong single hits", desc = "Giants march on the Heart Tree.", mix = { brute = 8 }, pay = 1.5, color = rgb(230, 130, 90) },
	siege = { name = "Siege Night", icon = "🛡️", weight = 7, from = 11, hard = true, tip = "Armored Husks. Aim for the head, and upgrade the turrets you have", desc = "Armored Husks come from every gate.", mix = { husk = 6 }, allGates = true, pay = 1.5, color = rgb(140, 165, 120) },
	eclipse = { name = "Eclipse", icon = "🌑", weight = 2, from = 14, hard = true, tip = "The worst night there is. Repair every gate and plant everything you own", desc = "Everything at once, in the dark. Survivors earn an Army Crate.", dark = true, mix = { shadow = 2.5, bloater = 2, husk = 2, screamer = 2, brute = 1.6 }, speed = 1.06, force = 1.15, pay = 2, crate = "army", color = rgb(255, 120, 60) },
}
-- RUINS BY DAY: zombies wait in the ruined places. danger is set for each place in Places.Points.
C.Ruins = {
	-- first: how many on day 1. hp and hurt: how much tougher and stronger than on a night
	{ count = 8, first = 4, hurt = 1.2, kinds = { "shambler", "shambler", "crawler", "crawler" }, hp = 1.4, crates = { "rusty" } },
	{ count = 15, first = 7, hurt = 1.35, kinds = { "shambler", "shambler", "crawler", "shadow", "husk" }, hp = 1.8, crates = { "army" } },
	{ count = 21, first = 10, hurt = 1.5, kinds = { "shambler", "shadow", "crawler", "husk", "screamer", "bloater" }, hp = 2.2, crates = { "army", "rusty" } },
}
-- THE FIRST DAYS: smaller waves on nights 1 and 2, quick crops that a learning player plants ripen in FirstDay.quick hours, and the sun waits for anyone still in the tutorial.
C.FirstNights = { 0.6, 0.8, 0.65, 0.75, 0.8, 0.85, 0.95, 0.75, 0.85, 0.85, 0.95, 0.85, 0.95 } -- share of the full wave size on each of the first nights
C.FirstWaves = { 2, 2, 3, 3, 3, 3, 3 } -- and how many waves they have. After that there are 4
C.WaveBoost = { 1, 1, 1, 1, 1, 1.15, 1.15, 1.05, 1.05, 1.25, 1.25 } -- fewer waves than there once were, so each one is bigger. After that 1.45
C.TopUp = 2 -- until this night, Juniper refills everyone's ammo between waves
C.Party = { 1, 1.6, 2.15, 2.65 } -- how much bigger a wave is for 1 to 4 players
C.FirstNightsTree = { 0.4, 0.7, 0.85 } -- and how hard they hit the tree
C.FirstDay = { hour = 12, quick = 0.3, waitHour = 16.5, waitMost = 900, buildMost = 180 } -- buildMost: how long the first night waits for a new player's first turret
-- The tutorial, saved as profile.tutorial: 0 is new, Done is finished. Gifts are given once, when that step is reached.
C.Tutorial = { Done = 99, Ready = 6, Built = 7, Shed = 8, gifts = { [5] = { carrot = 3, cabbage = 3, rare_lettuce = 1, coins = 100 }, [8] = { scrap = 10 }, [99] = { crate_rusty = 1, coins = 100 } } }
function C.learning(p): boolean return p ~= nil and p.nights <= 1 and (p.tutorial or 0) < C.Tutorial.Done end
C.MarketBonus = 1.25 -- the town pays this much more than the shipping bin
C.MaxAlive = 40 -- at once, for phones. The rest of a wave comes as soon as there is room
-- THE HORDE: a quarter more zombies, each a fifth weaker (the owner's wish, 2027-01-02). Only the ordinary ones of a wave: bosses and the zombies in the ruins are as they were.
-- What falls from a zombie is set for this many: C.Ammo, C.Scrap.zombie, C.GildedChance and C.PowerDrop are four fifths of what they were.
C.Horde = { count = 1.25, hp = 0.8, hurt = 0.8, pay = 0.8 }
C.PowerDrop = 0.029 -- the chance of a power-up
C.PartyMore = 0.15 -- each player after the first: this much more zombies and boss health, on top of C.Party
C.PlanksPerGate = 6
C.PlankHP = 22 -- 45 until 2027-01-02: it took them too long to break through
C.PlankTime = 0.55 -- seconds of holding for each plank
C.RepairCoins = 8
-- One line on each kind for the "who is coming" card
C.ZombieTips = {
	shambler = "Slow. Aim for the head", crawler = "Low and quick", shadow = "Very fast, but weak", brute = "Only attacks the tree", bloater = "Explodes. Keep away",
	husk = "Armored. Shoot the head", screamer = "Calls more zombies", gilded = "Pays 12 times the coins",
}
-- Turrets and crops are never attacked. Zombies want the players and the tree.
C.BossEvery = 5

function C.waves(day: number): number
	return C.FirstWaves[day] or 4
end
-- how many gates open: one on the first two nights, all four from night 8. The third wave and later open one more
function C.lanes(day: number, wave: number): number
	return math.clamp((day >= 8 and 4 or day >= 6 and 3 or day >= 3 and 2 or 1) + (wave > 2 and 1 or 0), 1, 4)
end
function C.waveSize(day: number, wave: number, players: number): number
	local gentle, night = C.FirstNights[day] or 1, day
	day = math.min(day, C.RunNights) + math.max(0, day - C.RunNights) * 0.4 -- endless nights grow slower
	return math.floor((5 + day * 1.6 + wave * 2) * (C.Party[players] or 1 + (players - 1) * 0.55) * gentle * (C.WaveBoost[night] or 1.45) * (1 + (players - 1) * C.PartyMore) * C.Horde.count)
end
-- HOW THE HORDE GROWS. Every night is harder than the one before it, slowly at first and faster after the first week.
-- Weapons (+6), turrets (Mk V), tonics, the tree and the workshop are what keep up with it.
-- Night 5: 1.6 times the health. Night 10: 2.6. Night 15: 4.2. Night 20: 6.3. Night 30: 13.
function C.hpScale(day: number): number
	local d = math.min(day, C.RunNights)
	return (1 + (d - 1) * 0.14) * 1.04 ^ math.max(0, d - 6) * (1 + (day - d) * 0.04)
end
-- how hard they hit: 1.4 times on night 10, 1.9 on night 20, never more than 3.5
function C.hurtScale(day: number): number return math.min(3.5, 1 + math.max(0, day - 2) * 0.05) end
-- and what a kill pays, so upgrades stay in reach. Kept low, because the waves grow too and farming should stay worth it
function C.payScale(day: number): number return 1 + math.min(40, day - 1) * 0.03 end
-- HARDENED zombies, from night 6: twice the health, a third more damage, more pay. They glow red.
C.Hardened = { from = 6, step = 0.03, most = 0.35, hp = 2, damage = 1.35, pay = 1.6 }
function C.hardChance(day: number): number return day < C.Hardened.from and 0 or math.min(C.Hardened.most, (day - C.Hardened.from + 1) * C.Hardened.step) end
-- a line for the start of the night. Players are never told how much stronger the zombies are (the owner's wish)
function C.threat(day: number): string
	if day > C.RunNights then return "They keep coming. Hold the Heart Tree for as long as you can" end
	if day >= 18 then return "The ground shakes. Protect the Heart Tree" end
	if day >= 11 then return "You can hear them from here. Protect the Heart Tree" end
	if C.hardChance(day) > 0 then return "Watch for the ones that glow red. Protect the Heart Tree" end
	return "They are coming. Protect the Heart Tree"end

-- FRIENDSHIP -----------------------------------------------------------------
C.PointsPerHeart = 100
C.MaxHearts = 10
C.DiscountPerHeart = 0.03
C.GiftPoints = { love = 80, like = 45, neutral = 20, dislike = -20 }
C.TalkPoints = 20

function C.hearts(points: number): number
	return math.clamp(math.floor((points or 0) / C.PointsPerHeart), 0, C.MaxHearts)
end
function C.price(base: number, hearts: number): number
	return math.max(1, math.floor(base * (1 - hearts * C.DiscountPerHeart) * C.deal("shops") + 0.5))
end
function C.seedPrice(crop: string, hearts: number): number return C.price(C.Crops[crop].seed * C.deal("seed_" .. crop), hearts) end

-- ITEMS -------------------------------------------------------------------------
function C.itemName(id: string): string
	if id == "coins" then return "Coins" end
	if id == "ammo" then return "Ammo" end
	if Loot.look[id] then return Loot.look[id].name end
	local crate = id:match("^crate_(.+)")
	if crate then return Loot.Crates[crate].name end
	local weapon = id:match("^weapon_(.+)")
	if weapon then return C.Weapons[weapon].name end
	local seed = id:match("^seed_(.+)")
	if seed then return C.Crops[seed].name .. " Seeds" end
	local rare = id:match("^rare_(.+)")
	if rare then return C.RareSeeds[rare].name end
	if id == "scrap" then return "Scrap" end
	if id:match("^mix_") then return C.turret(id).name end
	local decor = id:match("^decor_(.+)")
	if decor then return C.Decor[decor].name end
	local d = C.Crops[id] or C.Forage[id]
	return d and d.name or id
end
function C.sellPrice(id: string, town: boolean?): number?
	local d = C.Crops[id] or C.Forage[id]
	return d and (town and math.floor(d.sell * C.MarketBonus * C.deal("sell_" .. id) + 0.5) or d.sell)
end

-- SLEEP, SCRAP AND THE WORKSHOP -----------------------------------------------------
-- Sleeping skips to nightfall. Every hour slept pays coins and adds weapon damage for that night.
C.Sleep = { coins = 5, perDay = 2, damage = 0.02, latest = 20 }
function C.sleepCoins(hours: number, day: number): number return math.floor(hours * (C.Sleep.coins + C.Sleep.perDay * day)) end
-- Scrap comes from wrecks (each can be stripped once a day) and now and then from zombies.
C.Scrap = { least = 2, most = 4, zombie = 0.096, coins = 12 }
-- Workshop projects are shared by the whole farm. step is the gain for each level.
C.ShedOrder = { "gates", "plating", "pipes", "press" }
C.Shed = {
	gates = { name = "Reinforced Gates", icon = "P_CRATE", step = 0.35, desc = "Gate planks take %d%% more punishment" },
	plating = { name = "Turret Tuning", icon = "T_CABBAGE", step = 0.12, desc = "Every turret hits %d%% harder" },
	pipes = { name = "Irrigation Pipes", icon = "C_LETTUCE", step = 0.25, max = 4, desc = "Each morning %d%% of your growing crops are already watered" },
	press = { name = "Ammo Press", icon = "P_AMMO", step = 0.3, desc = "Carry %d%% more spare ammo" },
}
C.ShedCosts = { { scrap = 10 }, { scrap = 23 }, { scrap = 40 }, { scrap = 63 }, { scrap = 94 } } -- scrap only, never coins
function C.shedCost(id: string, level: number): any
	if level >= (C.Shed[id].max or #C.ShedCosts) then return nil end
	return { scrap = math.ceil(C.ShedCosts[level + 1].scrap * C.deal("shed") - 0.001) }
end
function C.scrapPrice(): number return math.floor(C.Scrap.coins * C.deal("scrap") + 0.5) end
function C.shed(id: string): number return (game:GetService("ReplicatedStorage").State:GetAttribute("Shed_" .. id) or 0) * C.Shed[id].step end
function C.reserve(id: string): number return math.floor(C.Weapons[id].reserve * (1 + C.shed("press"))) end

-- PLACES -------------------------------------------------------------------------
-- Two separate areas. The ARENA is everything inside the hedge, around the Heart Tree: turrets, zombies and the mystery box.
-- The FARM is the yard beside the road outside the east gate: fields, house, shed, cauldron. Players are moved between them at dawn and dusk.
C.Yard = { x0 = 315, x1 = 570, z0 = -335, z1 = -50, home = Vector3.new(425, 2, -186), gate = Vector3.new(425, 2, -46) }
function C.inYard(pos: Vector3, margin: number?): boolean
	local y, m = C.Yard, margin or 0
	return pos.X > y.x0 - m and pos.X < y.x1 + m and pos.Z > y.z0 - m and pos.Z < y.z1 + m
end
function C.inArena(pos: Vector3): boolean return pos.X * pos.X + pos.Z * pos.Z < C.WallRadius * C.WallRadius end
-- Four fields. A new farm starts with the first and buys the others in any order.
-- key and from give each plot the name it had when there were two big fields, so old saves still find their crops.
C.Fields = {
	{ key = "west", from = 6, x = 370, z = -132, cols = 6, rows = 6, cost = 0 },
	{ key = "west", from = 0, x = 318, z = -132, cols = 6, rows = 6, cost = 1050 },
	{ key = "east", from = 0, x = 433, z = -132, cols = 6, rows = 6, cost = 2500 },
	{ key = "east", from = 6, x = 487, z = -132, cols = 6, rows = 6, cost = 5200 },
}
C.OldRows = 9 -- farms from before the four fields keep their longer rows
function C.fieldRows(): number return game:GetService("ReplicatedStorage").State:GetAttribute("FieldRows") or C.Fields[1].rows end
C.TileSize = 8
function C.tilePos(field: number, col: number, row: number): Vector3
	local f = C.Fields[field]
	return Vector3.new(f.x + (col - 0.5) * C.TileSize, C.Ground, f.z + (row - 0.5) * C.TileSize)
end
-- Circles in the arena that zombies steer around and turrets can't stand on: x, z, radius
C.Obstacles = {
	{ 0, 0, C.PlanterRadius - 1 }, -- the tree in its planter
	{ -80, -80, 8 }, -- mystery box
	{ 172, 172, 10 }, { -172, 172, 10 }, { 172, -172, 10 }, { -172, -172, 10 }, -- wrecks between the four roads
}
-- Circles on the farm that decorations can't stand on
C.YardObstacles = {
	{ 425, -190, 24 }, { 345, -165, 9 }, -- the plaza, the mixing cauldron
	{ 466, -290, 40 }, { 420, -290, 28 }, { 512, -290, 28 }, -- the house and room for its wings
	{ 350, -275, 38 }, { 350, -309, 38 }, { 433, -200, 6 }, -- barn, Juniper
	{ 403, -144, 9 }, { 466, -160, 13 }, -- bin, notice board
	{ 552, -78, 11 }, { 552, -100, 11 }, { 552, -124, 11 }, -- camp
	{ 397, -204, 5 }, { 405, -215, 5 }, { 417, -221, 5 }, { 442, -213, 3 }, -- prize stands, signpost
}
C.Gates = {
	{ name = "East", dir = Vector3.new(1, 0, 0) },
	{ name = "West", dir = Vector3.new(-1, 0, 0) },
	{ name = "North", dir = Vector3.new(0, 0, -1) },
	{ name = "South", dir = Vector3.new(0, 0, 1) },
}

-- Turrets stand in the arena.
function C.canPlace(pos: Vector3): (boolean, string?)
	local flat = Vector3.new(pos.X, 0, pos.Z)
	if flat.Magnitude > C.WallRadius + 20 then return false, "Turrets go in the arena, around the Heart Tree" end
	if flat.Magnitude > C.WallRadius - 8 then return false, "Too close to the hedge" end
	if flat.Magnitude < 85 then return false, "Too close to the Heart Tree" end
	for _, o in C.Obstacles do
		if (flat - Vector3.new(o[1], 0, o[2])).Magnitude < o[3] + 1 then return false, "Something is in the way" end
	end
	return true
end
-- Outdoor decorations stand on the farm.
function C.canPlaceYard(pos: Vector3): (boolean, string?)
	if not C.inYard(pos, -4) then return false, "Decorations go on the farm" end
	local flat = Vector3.new(pos.X, 0, pos.Z)
	for _, o in C.YardObstacles do
		if (flat - Vector3.new(o[1], 0, o[2])).Magnitude < o[3] + 1 then return false, "Something is in the way" end
	end
	if math.abs(pos.X - 425) < 9 and pos.Z > -170 then return false, "Keep the road clear" end
	for _, f in C.Fields do
		if pos.X > f.x - 2 and pos.X < f.x + f.cols * C.TileSize + 2 and pos.Z > f.z - 2 and pos.Z < f.z + C.fieldRows() * C.TileSize + 2 then
			return false, "Keep the field clear"
		end
	end
	return true
end

-- THE PLAYER'S HOUSE ---------------------------------------------------------------
-- rooms are local to cf: x, z center, w, d size, y floor height. Local -Z is the front.
C.House = {
	cf = CFrame.new(466, C.Ground, -290) * CFrame.Angles(0, math.pi, 0),
	ceiling = 22, maxDecor = 200, styleCost = 150,
	costs = { 2500, 6000, 14000 }, -- to reach level 2, 3 and 4
	names = { "Main hall", "Garden wing", "Kitchen wing", "Upper floor" },
	rooms = {
		{ level = 1, x = 0, z = 0, w = 64, d = 52, y = 1, h = 22 },
		{ level = 2, x = -50.5, z = 0, w = 36, d = 44, y = 1, h = 16 },
		{ level = 3, x = 50.5, z = 0, w = 36, d = 44, y = 1, h = 16 },
		{ level = 4, x = 0, z = 0, w = 64, d = 52, y = 24, h = 18 },
	},
	-- the last wall and floor come with the Starlit Home pack
	stairs = { x0 = -16, x1 = 18, z0 = 17, z1 = 26 }, -- kept clear on both floors from level 4
	walls = {
		{ name = "Cream", color = rgb(238, 224, 196) }, { name = "Sage", color = rgb(168, 190, 152) }, { name = "Blossom", color = rgb(240, 196, 206) },
		{ name = "Sky", color = rgb(170, 200, 220) }, { name = "Plum", color = rgb(126, 92, 130) }, { name = "Pine", color = rgb(170, 122, 80), wood = true },
		{ name = "Starlit", color = rgb(44, 52, 104), shop = "house" },
	},
	floors = {
		{ name = "Oak", color = rgb(168, 118, 74), mat = Enum.Material.WoodPlanks }, { name = "Walnut", color = rgb(100, 66, 44), mat = Enum.Material.WoodPlanks }, { name = "Birch", color = rgb(216, 192, 152), mat = Enum.Material.WoodPlanks },
		{ name = "Marble", color = rgb(226, 222, 220), mat = Enum.Material.Marble }, { name = "Brick", color = rgb(160, 92, 74), mat = Enum.Material.Brick }, { name = "Slate", color = rgb(92, 98, 110), mat = Enum.Material.Slate },
		{ name = "Golden Glow", color = rgb(236, 178, 70), mat = Enum.Material.Marble, shop = "house" },
	},
}

-- Finds the room at a point. Returns the world height of its floor and the room.
function C.houseRoom(pos: Vector3, level: number): (number?, any)
	local p = C.House.cf:PointToObjectSpace(pos)
	for _, r in C.House.rooms do
		if level >= r.level and math.abs(p.X - r.x) <= r.w / 2 + 0.6 and math.abs(p.Z - r.z) <= r.d / 2 + 0.6 and p.Y > r.y - 1 and p.Y < r.y + r.h then
			return C.House.cf.Y + r.y, r
		end
	end
	return nil
end

-- Decorations go on the farm, on the house floor, or on a house wall.
function C.canDecorate(id: string, pos: Vector3, eastOpen: boolean, level: number): (boolean, string?)
	local d = C.Decor[id]
	local floor = C.houseRoom(pos, level)
	if not floor then
		if d.indoor then return false, "That belongs inside your house" end
		return C.canPlaceYard(pos)
	end
	if d.wall then
		if pos.Y < floor + 2 then return false, "Hang it on a wall" end
		return true
	end
	if math.abs(pos.Y - floor) > 0.5 then return false, "Place it on the floor" end
	local p, s = C.House.cf:PointToObjectSpace(pos), C.House.stairs
	if level >= 4 and p.X > s.x0 and p.X < s.x1 and p.Z > s.z0 then return false, "Keep the stairs clear" end
	if math.abs(p.X) < 6 and p.Z < -21 and p.Y < 10 then return false, "Keep the doorway clear" end
	return true
end

return C
