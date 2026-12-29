-- Searching the ruins and the wild: what can be searched, how long it takes, what is inside and when it fills up again.
-- Every number is here. Server.Scavenge rolls and pays, Client.Scavenge draws, ServerStorage.Tools.Scavenge puts the things in the world.
local S = {}

-- Loot tables. Each row is { weight, item, least, most }. An item is an id from Config, or coins, nothing, ammo or bandage.
-- nothing only counts in a table's first roll, so a second roll never comes up empty by itself.
S.Tables = {
	junk = { { 62, "scrap", 1, 3 }, { 24, "coins", 3, 8 }, { 14, "nothing" } },
	box = { { 40, "scrap", 1, 2 }, { 24, "coins", 4, 10 }, { 12, "seed_carrot", 2, 3 }, { 10, "seed_lettuce", 1, 3 }, { 14, "nothing" } },
	bush = { { 100, "berry", 1, 3 } },
	tools = { { 66, "scrap", 2, 4 }, { 14, "scrap", 4, 6 }, { 12, "coins", 5, 12 }, { 8, "nothing" } },
	industrial = { { 78, "scrap", 3, 6 }, { 14, "coins", 8, 16 }, { 8, "nothing" } },
	register = { { 86, "coins", 10, 26 }, { 14, "nothing" } },
	kitchen = { { 24, "carrot", 1, 2 }, { 20, "lettuce", 1, 1 }, { 16, "tomato", 1, 1 }, { 14, "corn", 1, 1 }, { 10, "berry", 1, 2 }, { 16, "nothing" } },
	farming = { { 34, "seed_carrot", 2, 4 }, { 26, "seed_lettuce", 2, 3 }, { 18, "seed_cabbage", 1, 2 }, { 10, "seed_tomato", 1, 1 }, { 12, "nothing" } },
	medical = { { 60, "bandage" }, { 16, "moonpetal", 1, 1 }, { 14, "coins", 5, 12 }, { 10, "nothing" } },
	army = { { 62, "ammo" }, { 20, "scrap", 3, 5 }, { 16, "coins", 8, 18 }, { 2, "crate_rusty", 1, 1 } },
	office = { { 42, "coins", 5, 14 }, { 34, "scrap", 1, 3 }, { 4, "decor_painting", 1, 1 }, { 20, "nothing" } },
	pack = { { 26, "coins", 6, 16 }, { 18, "berry", 1, 2 }, { 18, "bandage" }, { 16, "ammo" }, { 14, "seed_carrot", 2, 4 }, { 8, "nothing" } },
	home = { { 46, "coins", 5, 14 }, { 20, "scrap", 1, 2 }, { 8, "seed_lettuce", 2, 3 }, { 3, "decor_flowerpot", 1, 1 }, { 3, "decor_sconce", 1, 1 }, { 20, "nothing" } },
	lab = { { 78, "coins", 14, 30 }, { 8, "rare_carrot", 1, 1 }, { 6, "rare_lettuce", 1, 1 }, { 4, "rare_cabbage", 1, 1 }, { 4, "rare_tomato", 1, 1 } },
	-- behind the puzzles
	garage = { { 70, "scrap", 7, 11 }, { 30, "coins", 40, 70 } },
	armory = { { 50, "ammo" }, { 26, "scrap", 8, 12 }, { 22, "coins", 50, 90 }, { 2, "crate_rusty", 1, 1 } },
	pharmacy = { { 40, "bandage" }, { 30, "moonpetal", 1, 2 }, { 30, "coins", 30, 60 } },
	vault = { { 60, "coins", 70, 120 }, { 22, "scrap", 8, 12 }, { 8, "rare_tomato", 1, 1 }, { 5, "rare_corn", 1, 1 }, { 5, "crate_rusty", 1, 1 } },
}

-- time: seconds to hold. days: mornings until it is full again. rolls: how many times its table is rolled.
-- loud: zombies this near come to look. secure: counted as a locked room's prize.
S.Kinds = {
	junk = { name = "Junk Heap", verb = "Dig through", time = 0.9, days = 1, loot = "junk", sound = "thud" },
	scrappile = { name = "Scrap Pile", verb = "Pick through", time = 0.8, days = 1, loot = "tools", sound = "click" },
	box = { name = "Old Crate", verb = "Pry open", time = 0.8, days = 1, loot = "box", sound = "thud" },
	bush = { name = "Berry Bush", verb = "Pick", time = 0.5, days = 1, loot = "bush", sound = "swing" },
	toolbox = { name = "Toolbox", verb = "Search", time = 0.8, days = 1, loot = "tools", sound = "click" },
	backpack = { name = "Backpack", verb = "Search", time = 0.8, days = 2, loot = "pack", sound = "swing" },
	cabinet = { name = "Filing Cabinet", verb = "Search", time = 0.9, days = 2, loot = "office", sound = "click" },
	desk = { name = "Desk", verb = "Search", time = 0.8, days = 2, loot = "office", sound = "click" },
	locker = { name = "Locker", verb = "Search", time = 1, days = 2, loot = "pack", sound = "thud" },
	fridge = { name = "Refrigerator", verb = "Search", time = 0.8, days = 2, loot = "kitchen", sound = "thud" },
	register = { name = "Cash Register", verb = "Pry open", time = 1.1, days = 2, loot = "register", sound = "coin" },
	vending = { name = "Vending Machine", verb = "Shake", time = 1.4, days = 2, loot = "kitchen", rolls = 2, sound = "thud", loud = 45 },
	shelf = { name = "Shelf", verb = "Search", time = 0.8, days = 2, loot = "home", sound = "click" },
	supplies = { name = "Supply Crate", verb = "Pry open", time = 1.2, days = 2, loot = "box", rolls = 2, sound = "thud" },
	medical = { name = "Medical Cabinet", verb = "Search", time = 0.9, days = 2, loot = "medical", sound = "click" },
	trunk = { name = "Car Trunk", verb = "Force open", time = 1.3, days = 2, loot = "home", rolls = 2, sound = "thud", loud = 35 },
	ammo = { name = "Ammo Box", verb = "Open", time = 0.8, days = 2, loot = "army", sound = "click" },
	machine = { name = "Old Machine", verb = "Take apart", time = 1.5, days = 2, loot = "industrial", sound = "thud", loud = 40 },
	farmbox = { name = "Seed Bin", verb = "Search", time = 0.8, days = 2, loot = "farming", sound = "swing" },
	lab = { name = "Sample Case", verb = "Open", time = 1.2, days = 3, loot = "lab", sound = "click" },
	garagechest = { name = "Mechanic's Locker", verb = "Open", time = 1.5, days = 4, loot = "garage", rolls = 2, sound = "thud", secure = true },
	pharmacy = { name = "Medicine Vault", verb = "Open", time = 1.5, days = 4, loot = "pharmacy", rolls = 2, sound = "thud", secure = true },
	armory = { name = "Weapons Locker", verb = "Open", time = 1.5, days = 4, loot = "armory", rolls = 2, sound = "thud", secure = true },
	safe = { name = "Office Safe", verb = "Crack", time = 2, days = 5, loot = "vault", rolls = 2, sound = "coin", secure = true },
}

S.Rich = { 1, 1.15, 1.35 } -- more coins and scrap where it is more dangerous
S.Bandage = 20 -- extra health until the next morning
S.Reach = 9 -- how close a player has to stand
S.Glint = 110 -- how far away the glint can be seen

-- One small puzzle for each place. A solved one stays solved on that farm.
S.Puzzles = {
	-- how: repair (scrap for the generator), switches (the order is on the clue) or key (in one of three desks)
	fuel = { name = "Workshop", how = "repair", scrap = 10, solved = "The generator coughs and starts. The workshop door is open!" },
	hospital = { name = "Cold Store", how = "switches", clue = "RESTART THE COLD STORE", where = "A chart in one of the tents may show the order", solved = "The power is back. The cold store is open!" },
	city = { name = "Records Room", how = "key", desk = "Guard's Desk", look = "Look for a key card", use = "Use the key card", none = "No key card here. Try the guard's desk on another floor",
		found = "Key card found! It opens the records room on the 6th floor of Skyline Tower", locked = "Locked. The guards kept the card in a desk on floor 2, 3 or 4", solved = "The key card fits. The records room is open!" },
	camp = { name = "Armory", how = "switches", clue = "ARMORY POWER", where = "The duty board in the camp may show the order", solved = "The lock drops. The armory is open!" },
	ship = { name = "Harbor Store", how = "repair", scrap = 14, solved = "The harbor generator starts. The store is open!" },
	school = { name = "Science Store", how = "key", desk = "Teacher's Desk", look = "Look for the key", use = "Use the key", none = "No key here. Try another teacher's desk",
		found = "Key found! It opens the science store outside the school", locked = "Locked. One of the teachers kept the key in a desk", solved = "The key fits. The science store is open!" },
}
-- what each table is mostly good for, in a word, for the map
S.Goods = { tools = "scrap", industrial = "scrap", register = "coins", office = "coins", kitchen = "food", farming = "seeds", medical = "bandages", army = "ammo", lab = "Essence", home = "household things", box = "supplies", pack = "supplies" }
S.Colors = { Red = Color3.fromRGB(226, 74, 58), Green = Color3.fromRGB(96, 190, 92), Blue = Color3.fromRGB(74, 146, 226) }

-- GROWN CROPS left in some places, for tonight's turrets: { crop, chance with each thing searched, least, most }.
-- Keep them small. A place gives about 50 to 100 coins' worth in a day, so a field stays the better way to grow.
S.Crops = {
	store = { "pumpkin", 0.13, 1, 1 }, station = { "sunflower", 0.2, 1, 1 }, ship = { "chili", 0.25, 1, 2 }, camp = { "cabbage", 0.3, 1, 2 },
	suburb = { "tomato", 0.3, 1, 3 }, fuel = { "corn", 0.25, 1, 2 }, fair = { "corn", 0.25, 1, 2 }, drivein = { "corn", 0.35, 1, 2 },
	school = { "carrot", 0.35, 2, 3 }, motel = { "lettuce", 0.35, 1, 2 }, hospital = { "lettuce", 0.3, 1, 2 },
}
function S.roll(kind: string, danger: number?, rng: Random, place: string?): { { any } }
	local k = S.Kinds[kind]
	local rows = S.Tables[k.loot]
	local out, at = {}, {}
	for turn = 1, k.rolls or 1 do
		local sum = 0
		for _, r in rows do if turn == 1 or r[2] ~= "nothing" then sum += r[1] end end
		local x = rng:NextNumber() * sum
		for _, r in rows do
			if turn == 1 or r[2] ~= "nothing" then
				x -= r[1]
				if x <= 0 then
					if r[2] ~= "nothing" then
						local n = r[3] and rng:NextInteger(r[3], r[4]) or 1
						if r[2] == "coins" or r[2] == "scrap" then n = math.floor(n * (S.Rich[danger or 1] or 1) + 0.5) end
						if at[r[2]] then at[r[2]][2] += n else at[r[2]] = { r[2], n } table.insert(out, at[r[2]]) end
					end
					break
				end
			end
		end
	end
	local crop = place and S.Crops[place]
	if crop and rng:NextNumber() < crop[2] then
		local n = rng:NextInteger(crop[3], crop[4])
		if at[crop[1]] then at[crop[1]][2] += n else table.insert(out, { crop[1], n }) end
	end
	return out
end

-- The list of things to search in one place, written on the folder by the tool, so the map knows them before they stream in.
function S.list(place: string): { { key: string, kind: string } }
	local holder = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Scav")
	local all = {}
	for key, kind in ((holder and holder:GetAttribute(place)) or ""):gmatch("([%w_]+):(%w+)") do table.insert(all, { key = key, kind = kind }) end
	return all
end
-- Mornings until this player can search it again. 0 is now.
function S.wait(profile, key: string): number
	local at = profile and profile.hunt and profile.hunt[key]
	return at and math.max(0, at - (profile.dawns or 0)) or 0
end
return S
