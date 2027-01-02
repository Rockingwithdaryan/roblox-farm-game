-- The story, the daily jobs and the notes hidden in the ruins.
-- what: the thing counted (see Data.note on the server). detail: a zombie, crop or place, or nil for any.
local Q = {}

-- who: the person to go back to. ask: why. done: what they say when it is finished.
Q.Story = {
	{ title = "The Last Tree", who = "sorrel", what = "note", detail = "fuel", n = 1, goal = "Find the driver's note at Last Stop Fuel",
		ask = "Every tree for a hundred miles died in a single night. This one didn't. A driver was at Last Stop Fuel when it happened.",
		done = "The ground screamed? I heard it too, child. Pell knows the roads. Ask what walks them now.", reward = { coins = 250, crate_rusty = 1 } },
	{ title = "Clear the Road", who = "pell", what = "kill", n = 20, goal = "Put down 20 zombies",
		ask = "Travelers stopped coming to the inn. Pell wants the roads thinned out before anyone goes further.",
		done = "Twenty! Free soup for you. A guest once swore the Radio Mast still talks at night. It says a name: Halden.", reward = { coins = 300, crate_rusty = 1 } },
	{ title = "Dead Air", who = "juniper", what = "note", detail = "radio", n = 1, goal = "Search the hut at the Radio Mast",
		ask = "The Radio Mast is still sending. Juniper wired that hut and wants to know who is using it.",
		done = "An evacuation order, sent BEFORE that night? Somebody knew. Bram served at Camp Halden. Go gently with him.", reward = { coins = 400, scrap = 15, crate_rusty = 1 } },
	{ title = "Bram's Old Post", who = "bram", what = "note", detail = "camp", n = 1, goal = "Find the order at Camp Halden",
		ask = "Bram left Camp Halden a week before the end and has never said why.",
		done = "Project Orchard. We guarded trucks. Nobody told us what was in them. It was wood. Living wood.", reward = { coins = 600, crate_army = 1 } },
	{ title = "Something Living", who = "osric", what = "mix", n = 1, goal = "Mix two crops at the cauldron",
		ask = "Doc Osric thinks the same living wood is in your cauldron. Mix two crops and he can prove it.",
		done = "It grew in seconds! This is no fertilizer. Somebody cut a piece from a tree like yours, and it remembered how to be angry.", reward = { coins = 500, rare_chili = 1 } },
	{ title = "Seat 14C", who = "marla", what = "note", detail = "crash", n = 1, goal = "Search the tail of Flight 209",
		ask = "Marla's sister was on Flight 209, carrying something for the army. Marla has never been able to look.",
		done = "She tried to bring the cutting home. She was taking it back to its tree. Thank you. I needed to know that.", reward = { coins = 700, crate_army = 1 } },
	{ title = "The King's Crown", who = "bram", what = "boss", n = 1, goal = "Defeat a boss (every fifth night)",
		ask = "The Harvest King wears a crown of roots. Bram wants to see one up close.",
		done = "Look at the grain. Same wood as the trucks. He isn't leading them. He is being worn.", reward = { coins = 1200, crate_king = 1 } },
	{ title = "Yard 7", who = "pell", what = "note", detail = "freight", n = 1, goal = "Read the manifest at Northline Freight Yard",
		ask = "The wood arrived by train. Pell remembers the engine that never left Yard 7.",
		done = "Forty crates in, and one went to the city. Skyline Tower, top floor. Take plenty of ammo.", reward = { coins = 900, crate_army = 1 } },
	{ title = "Top Floor", who = "osric", what = "note", detail = "city", n = 1, goal = "Climb Skyline Tower and find the lab log",
		ask = "Whatever they did to that wood, they did it at the top of Skyline Tower.",
		done = "They cut the roots to see what would happen. There were TWO trees, and they shared one root. One of them is still out there.", reward = { coins = 1500, crate_army = 2 } },
	{ title = "The Other Tree", who = "sorrel", what = "note", detail = "twin", n = 1, goal = "Find the Hollow Twin, past the graveyard road",
		ask = "Two trees and one root. One bloomed. The other was cut.",
		done = "So you found her. I worked in that tower. I was told to cut both, and I couldn't cut this one. The dead walk here every night because they are hers, and she misses her twin.", reward = { coins = 2500, crate_king = 1 } },
	{ title = "Keep the Light", who = "sorrel", what = "night", n = 5, goal = "Survive 5 more nights",
		ask = "The twin can't be healed in one night. The Heart Tree has to stay alive long enough to reach her.",
		done = "Do you feel it? The roots are touching again. It will take years. Good thing it chose a farmer.", reward = { coins = 4000, crate_king = 3 } },
}

-- Three of these are picked for each day on the farm.
Q.Jobs = {
	{ what = "kill", n = 25, text = "Put down 25 zombies" }, { what = "kill", detail = "shadow", n = 10, from = 4, text = "Put down 10 Shadows" },
	{ what = "head", n = 15, text = "Land 15 headshot kills" }, { what = "harvest", n = 12, from = 3, text = "Harvest 12 crops" },
	{ what = "water", n = 15, text = "Water 15 crops" }, { what = "scrap", n = 3, text = "Strip 3 wrecks" },
	{ what = "forage", n = 5, text = "Gather 5 wild plants" }, { what = "clear", n = 1, text = "Clear a ruin of zombies" },
	{ what = "plank", n = 6, text = "Nail 6 planks on the gates" }, { what = "gift", n = 2, text = "Give 2 gifts in town" },
	{ what = "order", n = 1, text = "Deliver Pell's order" }, { what = "sell", n = 200, text = "Earn 200 coins at the shipping bin" },
	-- new jobs go at the end: saves remember a job by its place in this list
	{ what = "turret", n = 2, text = "Plant 2 turrets" }, { what = "turretup", n = 1, text = "Upgrade a turret" },
	{ what = "turretkill", n = 35, text = "Let your turrets stop 35 zombies" },
	{ what = "search", n = 8, text = "Search 8 things in the wild" },
}
Q.JobCoins = 90
function Q.jobPay(day: number): number return Q.JobCoins + math.min(day, 20) * 10 end

Q.Notes = {
	fuel = { "A receipt with writing on the back", "Pumps died at 9:14. Then every tree on the ridge dropped its leaves at once, like someone let go of a rope. The ground made a sound. I'm not proud, I hid in the cooler. If anyone reads this: the tree on the hill is STILL PINK. Go there." },
	radio = { "Taped to the transmitter", "To all Halden units. Leave the valley by 21:00. Do not explain. Do not take on passengers. Orchard is going ahead tonight with or without the keeper's signature. This message repeats." },
	camp = { "Order 7, Camp Halden", "Escort the timber from Yard 7. Do not touch it with bare hands. If it hums, stop the truck and wait. Pvt. Ironwood has asked to be relieved and I have let him go. I wish I could go too." },
	crash = { "A letter in seat 14C", "Marla, I'm coming home and I'm bringing someone. She is about as long as my arm and she has one green leaf. They cut her off her tree and she cries, and nobody else hears it. I'm going to put her back. Save me some soup." },
	freight = { "Manifest, Yard 7", "40 crates, LIVE TIMBER, origin: the Twin. 39 to Camp Halden. 1 to Ashfall, Skyline Tower, roof lab. Handler's note: crate 40 has grown roots through the floor of the car. Please hurry." },
	city = { "Lab log, last page", "Test 31. Severed the main root at 9:14pm. The sample died. So did the ferns in the lobby, the park, and everything out to the horizon. We thought it was one tree. The scan shows TWO crowns on one root. S. refused to cut the second. I hope S. got away." },
	twin = { "Carved into the bark, very old", "TWO SISTERS. ONE ROOT. Below it, in fresh pencil: I'm sorry. I'll look after the other one. S." },
	fair = { "Inside a prize bear", "My brother won me this before the lights went out. He says the ground is singing. He wants to go and see where it's coming from. I told him to wait for Mom." },
	drivein = { "On the back of a ticket", "They kept the film running so the kids wouldn't look outside. It was a comedy. I still remember them laughing." },
	hospital = { "Nurse's chart, bed 9", "Patient has no pulse and keeps asking for the tree. All of them do. They aren't angry. They are homesick." },
	suburb = { "Stuck to a fridge", "Kids, if you get home before me: lock the door, fill the bath with water, and stay together. Do NOT go to the hill, even if it sounds like me calling. I love you. The soup is in the blue pot." },
	motel = { "Room 5, on the back of a menu", "Eleven of us now. The old man in room 2 says the dead only walk toward the tree, never away from it. So we sleep on the far side of the building. It has worked for nine nights." },
	store = { "Night manager's log", "Shelves empty by noon. By four they were fighting over batteries. At six a girl came in, paid for one packet of seeds, and said thank you. I have thought about her every day since." },
	heights = { "Foreman's radio, last entry", "From up here you can see all of it. The brown runs out from Ashfall in straight lines, like roots. Every line goes to the same two places. I'm not coming down until somebody explains that to me." },
	ship = { "Captain's log, the Marigold", "The sea left at 9:14. It did not go out, it LEFT. We carry timber for Halden, forty crates, no questions. Tonight something in the hold is singing, and my crew are singing with it." },
	convoy = { "Dropped in the mud", "They ordered us to stop anyone going to the hill. Then my own sister walked up to the barrier. She had flowers. I painted one on the tank after, so there'd be something here that wasn't a gun." },
	school = { "Room 3, in crayon", "Mrs. Pell says the bus is coming. We made a map so the bus can find us. I drew the pink tree because it is the only one that still has leaves." },
	station = { "Dr. S., research diary", "Graft 31 took. One branch, eleven blossoms. It lives only while the real tree lives. We never made a second tree. We only made a second wound. I am taking a cutting and I am going home to look after the first." },
}
return Q
