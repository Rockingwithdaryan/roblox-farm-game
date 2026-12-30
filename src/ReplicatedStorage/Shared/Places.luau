-- Where every building stands. The map builder and the townsfolk both read this.
-- x, z: position. y: ground height. fx, fz: the point the front door faces.
-- w, d, h: inside width, depth and ceiling height in studs. A player is about 5 studs tall.
local P = {}
P.Town = Vector3.new(1250, 8, 0)
local X = P.Town.X

local function town(id, kind, dx, dz, w, d, h, extra)
	local b = { id = id, kind = kind, x = X + dx, z = dz, y = 8, fx = X, fz = 0, w = w, d = d, h = h }
	for k, v in extra or {} do b[k] = v end
	return b
end

P.Buildings = {
	town("seedshop", "seeds", 0, -165, 68, 52, 22, { sign = "Fennick Seeds", roof = "green" }),
	town("smithy", "smithy", 150, -130, 68, 56, 24, { sign = "Ironwood Forge", roof = "slate", wall = "stone" }),
	town("inn", "inn", 205, 15, 92, 68, 22, { sign = "The Lantern Inn", roof = "red", upper = 18 }),
	town("tonics", "tonics", 150, 150, 56, 50, 24, { sign = "Osric's Tonics", roof = "purple" }),
	town("workshop", "workshop", 0, 172, 78, 56, 24, { sign = "Vale Carpentry", roof = "brown" }),
	town("hall", "hall", -150, -145, 80, 62, 28, { sign = "Mossbrook Hall", roof = "blue", wall = "stone" }),
	town("cottage1", "cottage", -150, 140, 46, 38, 18, { roof = "red" }),
	town("cottage2", "cottage", -262, -95, 44, 38, 18, { roof = "brown" }),
	town("cottage3", "cottage", -262, 95, 46, 40, 18, { roof = "green" }),
	town("cottage4", "cottage", -75, -285, 46, 38, 18, { roof = "blue" }),
	town("cottage5", "cottage", 90, -285, 44, 38, 18, { roof = "red" }),
	town("cottage6", "cottage", -80, 290, 44, 38, 18, { roof = "purple" }),
	town("cottage7", "cottage", 90, 290, 46, 38, 18, { roof = "brown" }),
	town("cottage8", "cottage", 285, -150, 46, 38, 18, { roof = "green" }),
	-- on the farm
	{ id = "barn", kind = "barn", x = 350, z = -292, y = 2, fx = 350, fz = 0, w = 62, d = 74, h = 26, roof = "slate", wall = "red", doorW = 20, doorH = 20 },
	-- Reedwater, the lakeside hamlet
	{ id = "reed1", kind = "cottage", x = 345, z = 900, y = 8, fx = 410, fz = 960, w = 44, d = 38, h = 18, roof = "blue" },
	{ id = "reed2", kind = "cottage", x = 335, z = 1010, y = 8, fx = 410, fz = 960, w = 46, d = 38, h = 18, roof = "brown" },
	{ id = "reed3", kind = "cottage", x = 420, z = 1050, y = 8, fx = 410, fz = 960, w = 44, d = 38, h = 18, roof = "red" },
	-- landmarks
	{ id = "windmill", kind = "mill", x = 430, z = -760, y = 16, fx = 0, fz = 0, w = 38, d = 38, h = 58, roof = "brown", wall = "stone" },
	{ id = "crypt", kind = "crypt", x = 0, z = 1320, y = 5, fx = 0, fz = 0, w = 52, d = 66, h = 24, roof = "slate", wall = "dark", doorW = 14, doorH = 16 },
}
P.byId = {}
for _, b in P.Buildings do P.byId[b.id] = b end

function P.cf(b): CFrame
	return CFrame.lookAt(Vector3.new(b.x, b.y, b.z), Vector3.new(b.fx, b.y, b.fz))
end
-- A spot inside a building. Local -Z is the front door, and the floor is 1 stud up.
function P.inside(id: string, x: number, z: number): Vector3
	return (P.cf(P.byId[id]) * CFrame.new(x, 1, z)).Position
end

-- The shop stands on Mossbrook's square, all facing its middle. Built by ServerStorage.Tools.Stands
P.Stands = { marla = 270, bram = 327, osric = 29, wren = 90, pell = 149, sorrel = 211 } -- degrees round the square
function P.stand(id: string): CFrame
	local a, y = math.rad(P.Stands[id]), 8.5
	local mid = Vector3.new(P.Town.X, y, P.Town.Z)
	return CFrame.lookAt(mid + Vector3.new(math.cos(a), 0, math.sin(a)) * 62, mid)
end

P.Signs = {
	{ x = 330, z = 24, text = "Mossbrook", to = Vector3.new(1, 0, 0) },
	{ x = -330, z = 24, text = "Old Ruins", to = Vector3.new(-1, 0, 0) },
	{ x = 24, z = -330, text = "Crystal Hollow", to = Vector3.new(0, 0, -1) },
	{ x = 24, z = 330, text = "Graveyard and Reedwater", to = Vector3.new(0, 0, 1) },
}
-- Ruined places to explore, built by ServerStorage.Tools.Sites. r: how close counts as arriving. clear: half the width and depth kept free of trees.
-- id: its note in Shared.Quests. danger: 1 to 3, how many zombies wait there by day and how good the crate is (Config.Ruins). chest: the note floats above it.
P.Points = {
	{ id = "city", danger = 3, chest = "SiteCity", name = "Ashfall City", sub = "Climb Skyline Tower for the view", x = -915, z = -325, r = 270, clear = { 290, 150 } },
	{ id = "crash", danger = 2, chest = "SiteCrash", name = "Flight 209", sub = "Something is still inside the tail", x = 500, z = -1095, r = 100, clear = { 80, 85 } },
	{ id = "camp", danger = 3, chest = "SiteCamp", name = "Camp Halden", sub = "The army left in a hurry", x = 1470, z = -1290, r = 95, clear = { 72, 78 } },
	{ id = "fair", danger = 2, chest = "SiteFair", name = "Sunny Acres Funfair", sub = "Closed until further notice", x = -1140, z = 1325, r = 115, clear = { 110, 100 } },
	{ id = "fuel", danger = 1, chest = "SiteFuel", name = "Last Stop Fuel", sub = "Out of fuel, not out of loot", x = 660, z = 340, r = 70, clear = { 48, 48 } },
	{ id = "freight", danger = 2, chest = "SiteFreight", name = "Northline Freight Yard", sub = "Check the open boxcar", x = 1090, z = 1375, r = 130, clear = { 125, 60 } },
	{ id = "radio", danger = 1, chest = "SiteRadio", name = "Radio Mast", sub = "Still broadcasting to no one", x = -445, z = 690, r = 60, clear = { 42, 28 } },
	{ id = "drivein", danger = 1, chest = "SiteDrive", name = "Starlite Drive-In", sub = "The last film is still in the projector", x = -1075, z = -1250, r = 85, clear = { 70, 70 } },
	{ id = "hospital", danger = 2, chest = "SiteHospital", name = "Mercy Field Hospital", sub = "They came here to be cured", x = 1525, z = -455, r = 85, clear = { 66, 60 } },
	{ id = "twin", danger = 3, chest = "SiteTwin", name = "The Hollow Twin", sub = "Something here remembers being loved", x = -500, z = 1500, r = 110, clear = { 90, 60 } },
	-- the second set (Tools.Outskirts). Every building in these can be walked into
	{ id = "suburb", danger = 2, chest = "SiteSuburb", name = "Maple Court", sub = "Somebody left the porch light on", x = -860, z = 840, r = 105, clear = { 100, 84 } },
	{ id = "motel", danger = 1, chest = "SiteMotel", name = "Sundown Motel", sub = "Room 5 is taken", x = -1405, z = 305, r = 90, clear = { 78, 64 } },
	{ id = "store", danger = 2, chest = "SiteStore", name = "SaveMore", sub = "Everything must go, and most of it did", x = 650, z = -925, r = 95, clear = { 72, 84 } },
	{ id = "heights", danger = 3, chest = "SiteHeights", name = "Crane Heights", sub = "Seven floors up, nobody has looked", x = 1065, z = -1095, r = 90, clear = { 68, 66 } },
	{ id = "ship", danger = 2, chest = "SiteShip", name = "The Marigold", sub = "She is a long way from any sea", x = 1385, z = 1405, r = 110, clear = { 72, 92 } },
	{ id = "convoy", danger = 3, chest = "SiteConvoy", name = "Checkpoint Nine", sub = "They stopped everyone, then everything stopped", x = 900, z = 550, r = 90, clear = { 70, 70 } },
	{ id = "school", danger = 2, chest = "SiteSchool", name = "Vale Elementary", sub = "Class was never dismissed", x = -300, z = -1075, r = 95, clear = { 76, 78 } },
	{ id = "station", danger = 3, chest = "SiteStation", name = "Orchard Station", sub = "They tried to grow a tree of their own", x = 1262, z = -1455, r = 105, clear = { 92, 72 } },
}
-- THE MAP (Client.Atlas). The picture is four tiles looking straight down, north at the top: size is how many studs it reaches each way from the middle.
-- Take the picture again when a lot of the land has changed. CODEX-GUIDE says how.
P.Map = {
	size = 1750,
	tiles = { "rbxassetid://134352785752715", "rbxassetid://140383603772346", "rbxassetid://90814749283929", "rbxassetid://93424590345074" }, -- top left, top right, bottom left, bottom right
	marks = {
		{ id = "arena", name = "The Arena", sub = "The Heart Tree. Turrets stand here, and zombies come here at night", icon = "icon_tree", x = 0, z = 0 },
		{ id = "farm", name = "Your Farm", sub = "Fields, your house, the workshop and the cauldron", icon = "icon_house", x = 425, z = -186 },
		{ id = "town", name = "Mossbrook", sub = "Shops, the market, and people to befriend", icon = "icon_town", x = 1250, z = 0 },
		{ id = "reed", name = "Reedwater", sub = "A quiet hamlet beside the lake", icon = "icon_water", x = 400, z = 960 },
		{ id = "hollow", name = "Crystal Hollow", sub = "Glowing mushrooms and crystals", icon = "icon_petal", x = 0, z = -1225 },
		{ id = "graves", name = "Graveyard", sub = "The old crypt still stands", icon = "icon_moon", x = 0, z = 1250 },
		{ id = "ruins", name = "Old Ruins", sub = "A broken ring of stone", icon = "icon_star", x = -1210, z = 15 },
		{ id = "mill", name = "Old Windmill", sub = "It still turns, for nobody", icon = "icon_gear", x = 430, z = -760 },
	},
}
return P
