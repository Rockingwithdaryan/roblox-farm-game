-- All tunable game data lives here. Change numbers here to rebalance the game.
local C = {}
local rgb = Color3.fromRGB

C.Ground = 2 -- height of the flat farm ground
C.WallRadius = 150 -- hedge ring and barrier radius
C.TreeRadius = 15 -- how close zombies stand to hit the tree

-- TIME ---------------------------------------------------------------
C.HourSeconds = 30 -- real seconds per in-game hour in the day
C.DawnHour = 6
C.DuskHour = 20
C.WarnHour = 18.5

-- ECONOMY ------------------------------------------------------------
C.StartCoins = 150
C.StartItems = { seed_carrot = 10, seed_lettuce = 6, carrot = 6 }
C.DownPenalty = 0.1 -- share of coins lost when knocked out
C.DownPenaltyMax = 500
C.EastFieldCost = 1200

-- CROPS: hours = daylight hours to ripen. Each needs water once per growth stage.
C.CropOrder = { "carrot", "lettuce", "cabbage", "tomato", "corn", "chili", "sunflower", "pumpkin" }
C.Crops = {
	carrot = { name = "Carrot", hours = 3, seed = 8, sell = 18, yield = 2, color = rgb(240, 130, 40), hearts = 0 },
	lettuce = { name = "Lettuce", hours = 4, seed = 12, sell = 27, yield = 2, color = rgb(130, 200, 70), hearts = 0 },
	cabbage = { name = "Cabbage", hours = 6, seed = 20, sell = 46, yield = 2, color = rgb(90, 170, 110), hearts = 0 },
	tomato = { name = "Tomato", hours = 7, seed = 26, sell = 38, yield = 3, color = rgb(220, 60, 45), hearts = 1 },
	corn = { name = "Corn", hours = 8, seed = 34, sell = 50, yield = 3, color = rgb(245, 205, 70), hearts = 2 },
	chili = { name = "Chili", hours = 9, seed = 42, sell = 62, yield = 3, color = rgb(215, 35, 35), hearts = 3 },
	sunflower = { name = "Sunflower", hours = 11, seed = 60, sell = 150, yield = 2, color = rgb(255, 200, 40), hearts = 4 },
	pumpkin = { name = "Pumpkin", hours = 14, seed = 85, sell = 320, yield = 1, color = rgb(235, 120, 30), hearts = 5 },
}

-- TURRETS: built from crops plus coins ---------------------------------
C.Turrets = {
	carrot = { name = "Carrot Turret", need = 4, coins = 40, hp = 120, range = 48, rate = 0.55, damage = 14, mode = "dart", desc = "Fast, accurate carrot darts." },
	lettuce = { name = "Lettuce Turret", need = 5, coins = 50, hp = 130, range = 38, rate = 0.8, damage = 7, mode = "slow", splash = 9, slow = 0.5, desc = "Leaf bursts that slow groups." },
	cabbage = { name = "Cabbage Turret", need = 5, coins = 90, hp = 170, range = 62, rate = 2.2, damage = 48, mode = "lob", splash = 12, desc = "Lobs heavy exploding cabbages." },
	tomato = { name = "Tomato Turret", need = 6, coins = 110, hp = 140, range = 44, rate = 1.4, damage = 16, mode = "burn", splash = 8, dot = 12, desc = "Acid splats that keep burning." },
	corn = { name = "Corn Turret", need = 7, coins = 160, hp = 150, range = 52, rate = 0.14, damage = 7, mode = "dart", desc = "A kernel gatling gun." },
	chili = { name = "Chili Turret", need = 7, coins = 200, hp = 170, range = 24, rate = 0.25, damage = 13, mode = "cone", desc = "Breathes fire at close range." },
	sunflower = { name = "Sunflower Turret", need = 4, coins = 260, hp = 140, range = 70, rate = 1.6, damage = 60, mode = "beam", heal = 3, desc = "Sunbeams that pierce, and it heals nearby turrets." },
	pumpkin = { name = "Pumpkin Turret", need = 3, coins = 300, hp = 600, range = 20, rate = 2.6, damage = 70, mode = "slam", splash = 20, desc = "A tough wall that slams the ground." },
}
C.TurretMaxLevel = 3
C.TurretLevelScale = { 1, 1.6, 2.5 }
C.TurretSpacing = 6

-- WEAPONS --------------------------------------------------------------
C.WeaponOrder = { "pitchfork", "popper", "harrow", "husker", "longstalk", "gourd", "sunlance" }
C.Weapons = {
	pitchfork = { name = "Pitchfork", slot = "melee", price = 0, damage = 45, rate = 0.6, range = 9, melee = true, desc = "Never runs dry." },
	popper = { name = "Pea Popper", price = 0, damage = 22, head = 2, rate = 0.17, mag = 12, reserve = 96, reload = 1.3, range = 220, spread = 0.8, recoil = 1, color = rgb(150, 230, 90), desc = "A trusty sidearm." },
	harrow = { name = "Harrow Shotgun", price = 450, damage = 17, head = 1.5, rate = 0.8, mag = 6, reserve = 42, reload = 2, range = 80, spread = 4.5, pellets = 8, recoil = 3.5, color = rgb(255, 190, 90), hearts = 0, desc = "Clears a gate in one blast." },
	husker = { name = "Husker SMG", price = 900, damage = 17, head = 1.7, rate = 0.075, mag = 36, reserve = 252, reload = 1.8, range = 160, spread = 2, auto = true, recoil = 0.7, color = rgb(250, 220, 90), hearts = 2, desc = "Sprays corn kernels." },
	longstalk = { name = "Longstalk Rifle", price = 1400, damage = 130, head = 3, rate = 0.9, mag = 6, reserve = 48, reload = 2.2, range = 400, spread = 0.1, pierce = 3, recoil = 4, color = rgb(160, 255, 190), hearts = 3, desc = "One shot pierces three zombies." },
	gourd = { name = "Gourd Launcher", price = 2600, damage = 190, rate = 1.1, mag = 2, reserve = 16, reload = 2.6, range = 200, spread = 0.4, splash = 15, recoil = 5, color = rgb(255, 140, 40), hearts = 5, desc = "Explosive pumpkins." },
	sunlance = { name = "Sunlance", price = 6000, damage = 34, head = 1.5, rate = 0.06, mag = 90, reserve = 360, reload = 2.8, range = 250, spread = 0.3, auto = true, pierce = 4, recoil = 0.3, color = rgb(255, 235, 130), hearts = 8, desc = "Bottled sunlight. The seed crate can drop it early." },
}
C.WeaponUpgradeCost = { 400, 1200, 3000 }
C.WeaponUpgradeScale = { [0] = 1, 1.5, 2.2, 3.2 }
C.AmmoCost = 120
C.CrateCost = 600
C.CrateOdds = { harrow = 30, husker = 26, longstalk = 22, gourd = 15, sunlance = 7 }

-- TONICS (permanent perks) ---------------------------------------------
C.PerkOrder = { "ironroot", "quickpick", "swiftsap", "greenthumb" }
C.Perks = {
	ironroot = { name = "Ironroot Tonic", price = 800, desc = "+75 health." },
	quickpick = { name = "Quickpick Tonic", price = 700, desc = "Reload 40% faster." },
	swiftsap = { name = "Swift Sap", price = 600, desc = "Run 20% faster." },
	greenthumb = { name = "Greenthumb Brew", price = 900, desc = "+1 crop from every harvest." },
}

-- DECORATIONS ------------------------------------------------------------
C.DecorOrder = { "flowerpot", "bench", "lantern", "scarecrow", "gnome", "fountain" }
C.Decor = {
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
	baseHP = 1000, hpPerLevel = 500, maxLevel = 5,
	upgradeCost = { 500, 1200, 2600, 5000 },
	turretCap = 8, capPerLevel = 4,
	pulseNeed = 100, pulseDamage = 150, pulsePerLevel = 120,
	sunPerHour = 5, -- sunlight stored per daylight hour
	feedHeal = 1.2, feedSun = 0.35, -- per coin of crop value
}

-- ZOMBIES ------------------------------------------------------------------
C.Zombies = {
	shambler = { name = "Shambler", hp = 70, speed = 7, damage = 12, rate = 1.2, coins = 10, scale = 1, reach = 5, height = 6 },
	runner = { name = "Weedrunner", hp = 50, speed = 15, damage = 9, rate = 0.8, coins = 14, scale = 0.9, reach = 5, height = 5.4, from = 2 },
	spitter = { name = "Rot Spitter", hp = 90, speed = 7, damage = 14, rate = 2.4, coins = 20, scale = 1, reach = 42, ranged = true, height = 6, from = 4 },
	brute = { name = "Stump Brute", hp = 480, speed = 5.5, damage = 40, rate = 1.9, coins = 60, scale = 1, reach = 8, height = 10, from = 3 },
	king = { name = "The Harvest King", hp = 3200, speed = 5, damage = 70, rate = 2, coins = 600, scale = 1, reach = 12, height = 16, boss = true },
}
C.MaxAlive = 40
C.PlanksPerGate = 6
C.PlankHP = 45
C.RepairCoins = 8
C.BossEvery = 5

function C.waves(day: number): number
	return math.min(2 + math.floor((day - 1) / 2), 7)
end
function C.waveSize(day: number, wave: number, players: number): number
	return math.floor((5 + day * 1.6 + wave * 2) * (1 + (players - 1) * 0.5))
end
function C.hpScale(day: number): number
	return 1 + (day - 1) * 0.14
end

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
	return math.max(1, math.floor(base * (1 - hearts * C.DiscountPerHeart) + 0.5))
end

-- ITEMS -------------------------------------------------------------------------
function C.itemName(id: string): string
	local seed = id:match("^seed_(.+)")
	if seed then return C.Crops[seed].name .. " Seeds" end
	local decor = id:match("^decor_(.+)")
	if decor then return C.Decor[decor].name end
	local d = C.Crops[id] or C.Forage[id]
	return d and d.name or id
end
function C.sellPrice(id: string): number?
	local d = C.Crops[id] or C.Forage[id]
	return d and d.sell
end

-- PLACES -------------------------------------------------------------------------
C.Fields = {
	west = { x = -103, z = 44, cols = 9, rows = 7 },
	east = { x = 52, z = 44, cols = 9, rows = 7, locked = true },
}
C.TileSize = 6
function C.tilePos(field: string, col: number, row: number): Vector3
	local f = C.Fields[field]
	return Vector3.new(f.x + (col - 1) * C.TileSize + 3, C.Ground, f.z + (row - 1) * C.TileSize + 3)
end
-- circles zombies steer around and nothing can be placed on: x, z, radius
C.Obstacles = {
	{ 0, 0, 12 }, { 82, -82, 25 }, { -82, -82, 25 }, { -40, -98, 9 }, { 40, -98, 9 }, { 24, 24, 4 }, { -26, -26, 5 }, { -26, 26, 4 }, { 26, -26, 4 },
}
C.Gates = {
	{ name = "East", dir = Vector3.new(1, 0, 0) },
	{ name = "West", dir = Vector3.new(-1, 0, 0) },
	{ name = "North", dir = Vector3.new(0, 0, -1) },
	{ name = "South", dir = Vector3.new(0, 0, 1) },
}

function C.canPlace(pos: Vector3, eastOpen: boolean): (boolean, string?)
	local flat = Vector3.new(pos.X, 0, pos.Z)
	if flat.Magnitude > C.WallRadius - 8 then return false, "Too close to the hedge" end
	if flat.Magnitude < 20 then return false, "Too close to the Heart Tree" end
	for _, o in C.Obstacles do
		if (flat - Vector3.new(o[1], 0, o[2])).Magnitude < o[3] + 1 then return false, "Something is in the way" end
	end
	for _, f in C.Fields do
		if pos.X > f.x - 2 and pos.X < f.x + f.cols * 6 + 2 and pos.Z > f.z - 2 and pos.Z < f.z + f.rows * 6 + 2 then
			return false, "Keep the field clear"
		end
	end
	return true
end

return C
