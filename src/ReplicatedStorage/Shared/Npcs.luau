-- The people of Mossbrook. They stay inside their own buildings, moving between home and stroll. Lines unlock with hearts.
-- Juniper is the guide on the farm: guide = true means no hearts, gifts or shop, only tips (N.Tips).
local P = require(script.Parent.Places)
local T = P.Town
local N = {}

N.TownCenter = T
N.Order = { "marla", "bram", "wren", "osric", "pell", "sorrel" }
N.List = {
	marla = {
		name = "Marla Fennick", role = "Seed seller", asset = "NPC_MARLA", shop = "seeds", sells = "seeds",
		hello = "So you're the new farmer! I'm Marla, and I sell seeds. Get to know me and I'll bring out the rare packets.",
		at = "seedshop", home = P.inside("seedshop", 0, 13), stroll = P.inside("seedshop", 12, 15),
		love = { "sunflower", "moonpetal" }, like = { "carrot", "lettuce", "tomato", "berry" }, dislike = { "chili" },
		reward = { [3] = { "seed_corn", 6 }, [6] = { "seed_sunflower", 6 }, [9] = { "seed_pumpkin", 8 } },
		lines = {
			[0] = { "New hands on the old farm! Water every sprout once a day and it will do right by you.", "Carrots first. Quick to grow, and the turret they make is no joke.", "I only sell the fancy seeds to people I trust. Come say hello more often." },
			[3] = { "I saw your field from the ridge. Neat rows! My gran would have liked you.", "Between us, corn turrets saved this town one winter." },
			[6] = { "I named a seedling after you. It is stubborn and it will not stop growing.", "When the barrier drops I leave a candle in the window for you." },
			[9] = { "Whatever grows here from now on, half of it is thanks to you." },
		},
	},
	bram = {
		name = "Bram Ironwood", role = "Upgrades weapons", asset = "NPC_BRAM", shop = "weapons", sells = "weapon upgrades",
		hello = "Bram. I don't sell guns. Bring me the ones you find and I'll make them hit harder.",
		at = "smithy", home = P.inside("smithy", -10, 12), stroll = P.inside("smithy", 13, 12),
		love = { "chili", "sunstone" }, like = { "corn", "pumpkin", "cabbage" }, dislike = { "moonpetal", "lettuce" },
		reward = { [3] = { "chili", 6 }, [6] = { "sunstone", 4 }, [9] = { "sunstone", 10 } },
		lines = {
			[0] = { "Hm. You the one sleeping under that tree? Aim for the head.", "Found a gun in a crate? Bring it here. I'll make it bite.", "Shotgun for the gates. Rifle for the lanes. Pitchfork for when you forgot both.", "I hammer. You shoot. Good arrangement." },
			[3] = { "You came back alive again. I am starting to expect it.", "Brutes are slow. Do not let that comfort you." },
			[6] = { "I used to hold the south gate, you know. Before my knee.", "Bring me sunstone sometime. It rings like a bell on the anvil." },
			[9] = { "I have made blades for soldiers. I would rather make them for you." },
		},
	},
	juniper = {
		name = "Juniper Vale", role = "Your guide", asset = "NPC_JUNIPER", guide = true,
		home = Vector3.new(433, 2.2, -200), stroll = Vector3.new(433, 2.2, -200), face = Vector3.new(-0.5, 0, 0.87).Unit,
	},
	wren = {
		name = "Wren Vale", role = "Carpenter", asset = "NPC_WREN", shop = "decor", sells = "furniture",
		hello = "You must be the one with the farm! I'm Wren, the carpenter. Furniture, decorations, a bigger house: that's me.",
		at = "workshop", home = P.inside("workshop", 0, 14.5), stroll = P.inside("workshop", 15, 16),
		love = { "pumpkin", "glowcap" }, like = { "tomato", "sunflower", "berry" }, dislike = { "cabbage" },
		reward = { [3] = { "decor_lantern", 2 }, [6] = { "decor_gnome", 1 }, [9] = { "decor_fountain", 1 } },
		lines = {
			[0] = { "Zombies are no excuse for an ugly house. I sell furniture, and friends of mine pay less to build.", "My cousin Juniper talks more than I do. You have met.", "Those gate planks? Mine. Hold the prompt at a gate to nail them back up.", "Buy a bench. Sit on it. Radical idea, I know." },
			[3] = { "I sketched your farm yesterday. I left the zombies out.", "Measure twice, cut once, run if it groans." },
			[6] = { "I am building something for the plaza. You will be on it. Do not argue." },
			[9] = { "You make this place feel worth repairing." },
		},
	},
	osric = {
		name = "Doc Osric", role = "Apothecary", asset = "NPC_OSRIC", shop = "tonics", sells = "tonics",
		hello = "A new face, and a healthy one! I'm Doc Osric. I brew tonics. Drink one and it helps you to the end.",
		at = "tonics", home = P.inside("tonics", 0, 13), stroll = P.inside("tonics", 11, 14),
		love = { "glowcap", "lettuce" }, like = { "moonpetal", "cabbage", "carrot" }, dislike = { "pumpkin" },
		reward = { [3] = { "glowcap", 6 }, [6] = { "moonpetal", 6 }, [9] = { "seed_sunflower", 10 } },
		lines = {
			[0] = { "My tonics never wear off and are only slightly alarming.", "The risen avoid sunlight. The tree stores it. Draw your own conclusions.", "Glowcaps grow in the crystal hollow, far north of your farm. Bring gloves." },
			[3] = { "Your pulse is excellent for someone chased nightly.", "I have a theory the blight began in the south graves." },
			[6] = { "I tested a cure on a turnip. The turnip is thriving. Progress!" },
			[9] = { "If I ever do cure this, your name goes in the book beside mine." },
		},
	},
	pell = {
		name = "Pell Harrow", role = "Innkeeper", asset = "NPC_PELL", shop = "orders", sells = "buys crops",
		hello = "Welcome to the Lantern! I'm Pell. Every day I need one kind of crop for the kitchen, and I pay double for it.",
		at = "inn", home = P.inside("inn", -18, 9), stroll = P.inside("inn", -28, 9),
		love = { "corn", "berry" }, like = { "tomato", "pumpkin", "lettuce", "carrot" }, dislike = { "sunstone" },
		reward = { [3] = { "seed_tomato", 8 }, [6] = { "seed_chili", 8 }, [9] = { "seed_pumpkin", 6 } },
		lines = {
			[0] = { "Welcome to the Lantern! I pay double for whatever is on today's menu.", "Bring me my order and I will put in a good word around town.", "Soup solves most things. Not zombies. Most things." },
			[3] = { "Your usual table is ready. Yes, you have a usual table now.", "Everyone feels safer on the nights they hear your turrets." },
			[6] = { "I wrote a song about you. It has eleven verses. Sit down." },
			[9] = { "Family eats free. That means you." },
		},
	},
	sorrel = {
		name = "Elder Sorrel", role = "Keeper of the Heart Tree", asset = "NPC_SORREL", shop = "tree", sells = "tree growth",
		hello = "So the tree has a new keeper. I am Sorrel. I can help it grow, and a bigger tree makes room for more turrets.",
		at = "hall", home = P.inside("hall", 5, 23) + Vector3.new(0, 1.1, 0), stroll = P.inside("hall", -6, 23) + Vector3.new(0, 1.1, 0),
		love = { "moonpetal", "sunstone" }, like = { "sunflower", "glowcap", "cabbage" }, dislike = { "corn" },
		reward = { [3] = { "moonpetal", 5 }, [6] = { "sunstone", 5 }, [9] = { "seed_sunflower", 12 } },
		lines = {
			[0] = { "The Heart Tree drinks sunlight and breathes it out as the barrier. At night, it must rest.", "Each night it survives, it mends a quarter of its bark. By day it stores light for the Sunburst.", "When its light is full, touch the tree at night. The dead will not enjoy it." },
			[3] = { "It leans toward you when you pass. You had not noticed?", "Every fifth night the Harvest King walks. Save the Sunburst for him." },
			[6] = { "I planted nothing here. The tree chose this place, and then it chose you." },
			[9] = { "I can rest now. The tree has a better keeper." },
		},
	},
}

for _, d in N.List do if d.at then d.face = P.cf(P.byId[d.at]).LookVector end end

-- What Juniper says on the farm, one at a time in a random order.
N.Tips = {
	"Done for today? Sleep in the bed in your house and the day skips to nightfall. The earlier you sleep, the more coins and damage you get.",
	"Only the bed in your house skips the day. In a group, everyone has to be in bed.",
	"You carry the axe and two weapons. Press I for your inventory and pick them there.",
	"Press M for the map. Track any place on it and the compass at the top shows you the way.",
	"At night the compass shows the four gates. Red means zombies are at that one.",
	"Turrets are placed from 9 PM and between waves. The card on the screen says which gate they come from, so build there.",
	"Mix your crops at the cauldron while the sun is up. The turrets wait in your inventory, and you save time at night.",
	"Turrets are your best friends at night. Every zombie they stop pays you coins too.",
	"Four gates, four roads in. Try to have a few turrets behind every one of them.",
	"Bram doesn't sell weapons, he upgrades them. New ones come from crates and the mystery box in the arena.",
	"Every night is harder than the last. Weapons go up to +6 and turrets to Mark Five, so keep upgrading.",
	"A zombie that glows red is hardened. It has twice the health and pays double.",
	"A shotgun for the gates and a rifle for the lanes. Two weapons that do different jobs beat two that do the same.",
	"Headshots do far more damage. Aim high.",
	"Crops grow overnight, but only if you watered them that day. A blue drop means a crop is thirsty: click it once.",
	"Zombies never touch your crops or turrets. They want you and the tree.",
	"Every ruined place has a stash and a letter. The letter sparkles on a small box beside the stash.",
	"Furniture and decorations are in your inventory, under Decor. Wren in Mossbrook sells more.",
	"The market in Mossbrook pays a quarter more than the bin by the field.",
	"A green tick over a crop means it is ripe. Once in a while a harvest hides a jar of Essence. Add it to a mix at the cauldron for a bonus ability. You can't plant it.",
	"Turrets only stand in the arena. Put them between a gate and the tree.",
	"Strip the wrecks along the roads each morning. Scrap pays for the workshop in the shed.",
	"Something big walks in Crystal Hollow, among the mushrooms. Bring a full magazine.",
	"The graveyard has a keeper now. When the ground lights up, move out of the light.",
	"Mini bosses drop a crate every time you beat one. They come back the next morning.",
	"Zombies in the ruins sometimes carry spare rounds. Your ammo fills up every nightfall.",
	"Nail the planks back on between waves. A shut gate buys you time to reload.",
	"A day of sun fills the tree with light. During a wave, hold E at the tree to release the Sunburst. It burns every zombie in the arena.",
	"Weapon skins never change damage. They only make you look good doing it.",
	"Friends in town give you better prices. Say hello once a day, and bring a gift they like.",
	"Elder Sorrel moved into Mossbrook Hall. Visit to grow the Heart Tree.",
	"Every fifth night a boss comes. Plant a few more turrets the day before.",
	"Bloaters burst when they get close. Shoot them first, from far away.",
}

function N.lineFor(id: string, hearts: number, day: number): string
	local best = 0
	for tier in N.List[id].lines do
		if tier <= hearts and tier > best then best = tier end
	end
	local pool = N.List[id].lines[best]
	return pool[(day - 1) % #pool + 1]
end

function N.taste(id: string, item: string): string
	local d = N.List[id]
	if table.find(d.love, item) then return "love" end
	if table.find(d.like, item) then return "like" end
	if table.find(d.dislike, item) then return "dislike" end
	return "neutral"
end

return N
