-- THE LIVING WORLD: everything the morning radio can talk about. Weather, market news and daytime events are listed here.
-- (Special nights are Config.Events.) Server.Events rolls and runs them, Client.Radio reads them out, Client.Weather and Client.Events draw them.
-- To add one: a row here, and for a daytime event also a function with its name in Server.Events.
local RS = game:GetService("ReplicatedStorage")
local rgb = Color3.fromRGB
local E = {}

-- HOW RARE a day's event is, as whole numbers out of 100. They must add up to 100.
E.Rarity = { "common", "uncommon", "rare", "epic", "legendary" }
E.Rarities = {
	common = { name = "Common", share = 50, color = rgb(214, 204, 186) },
	uncommon = { name = "Uncommon", share = 30, color = rgb(120, 214, 120) },
	rare = { name = "Rare", share = 15, color = rgb(96, 176, 255) },
	epic = { name = "Epic", share = 4, color = rgb(196, 122, 255) },
	legendary = { name = "Legendary", share = 1, color = rgb(255, 186, 60) },
}
E.From = 2 -- the first day with an event. Until OnlyCommon they are all common ones
E.OnlyCommon = 3

-- DAYTIME EVENTS, one each day. from: the first day it can come. hard: not together with hard weather or a hard night.
-- say: the radio line, with %s for the place. todo: what to do there.
E.Day = {
	merchant = { name = "Traveling Merchant", icon = "🛒", rarity = "common", say = "A traveling merchant has set up by the road near %s.", todo = "Trade with them before night. They are gone tomorrow" },
	convoy = { name = "Convoy Wreck", icon = "🚚", rarity = "common", say = "A supply convoy crashed on the road near %s.", todo = "Search the trucks for scrap and gear" },
	shipment = { name = "Lost Shipment", icon = "📦", rarity = "common", say = "Farm supplies fell off a truck near %s.", todo = "Open the crates for seeds" },
	distress = { name = "Distress Signal", icon = "🆘", rarity = "common", say = "Someone is calling for help near %s.", todo = "Beat the zombies and talk to the survivor" },
	airdrop = { name = "Military Supply Drop", icon = "🚁", rarity = "uncommon", from = 4, say = "A supply plane passes over %s this morning. Follow the smoke.", todo = "Open the supply crate. The noise draws zombies" },
	infest = { name = "Infestation", icon = "☣️", rarity = "uncommon", from = 4, hard = true, say = "Zombies have overrun %s.", todo = "Clear out the nest for a crate and coins" },
	crystal = { name = "Crystal Surge", icon = "💎", rarity = "uncommon", from = 4, say = "Glowing crystals broke through the ground near %s.", todo = "Chip the crystals. They can hold Essences" },
	radio = { name = "Radio Interference", icon = "📡", rarity = "uncommon", from = 4, say = "A broken transmitter near %s is jamming us.", todo = "Tune the transmitter to find a hidden cache" },
	elite = { name = "Wandering Elite", icon = "💀", rarity = "rare", from = 6, hard = true, say = "Something big is walking the land near %s.", todo = "Hunt it down. The mark on the map follows it" },
	black = { name = "Black Market", icon = "🎭", rarity = "epic", from = 6, say = "They say a masked trader was seen near %s. You didn't hear it from us.", todo = "Rare goods at high prices, today only" },
	research = { name = "Research Breakthrough", icon = "🧪", rarity = "legendary", from = 8, say = "The old lab at %s switched itself on last night.", todo = "Start the three consoles and take what they grew" },
}
-- What each player takes from an event. Once they have it all, its mark leaves their compass and map. "met": they have seen the trader's goods
E.Keys = {
	merchant = { "met" }, black = { "met" }, convoy = { "truck1", "truck2", "truck3" }, shipment = { "box1", "box2", "box3" }, distress = { "saved" }, airdrop = { "drop" },
	infest = { "nest" }, crystal = { "cr1", "cr2", "cr3", "cr4", "cr5" }, radio = { "cache" }, elite = { "elite" }, research = { "lab" },
}
E.DayOrder = { "merchant", "convoy", "shipment", "distress", "airdrop", "infest", "crystal", "radio", "elite", "black", "research" }

-- WEATHER, known a day ahead. weight: how often. wet: waters every crop. hard: see above.
E.Weather = {
	clear = { name = "Clear", icon = "☀️", weight = 42, say = "Clear skies all day." },
	rain = { name = "Rain", icon = "🌧️", weight = 17, wet = true, say = "Rain today. It waters every crop for you.", color = rgb(150, 190, 230) },
	heavy = { name = "Heavy Rain", icon = "⛈️", weight = 7, from = 3, wet = true, say = "Heavy rain. Crops are watered, but you can't see far.", color = rgb(130, 165, 210) },
	fog = { name = "Fog", icon = "🌫️", weight = 8, from = 3, say = "Thick fog. Use the compass and keep your ears open.", color = rgb(190, 200, 200) },
	heat = { name = "Heatwave", icon = "🔥", weight = 8, from = 3, say = "A heatwave. Fields dry out at 2 PM. Water them again after that and they grow twice tonight.", color = rgb(255, 170, 90) },
	dust = { name = "Dust Storm", icon = "🌪️", weight = 7, from = 4, say = "A dust storm over the wasteland. The farm and the town are sheltered.", color = rgb(222, 178, 120) },
	thunder = { name = "Thunderstorm", icon = "⚡", weight = 6, from = 4, wet = true, hard = true, say = "Thunderstorm. Out in the open, run when the ground sparks. Crops are watered.", color = rgb(190, 200, 255) },
	toxic = { name = "Toxic Rain", icon = "☢️", weight = 3, from = 6, hard = true, say = "Toxic rain in the wasteland. Stand under a roof when it burns. The farm and the town are safe.", color = rgb(170, 230, 90) },
	aurora = { name = "Aurora", icon = "🌌", weight = 2, from = 4, essence = 2, say = "An aurora in broad daylight! Harvests drop Essences twice as often today.", color = rgb(150, 255, 210) },
}
E.WeatherOrder = { "clear", "rain", "heavy", "fog", "heat", "dust", "thunder", "toxic", "aurora" }
E.HeatHour = 14
E.Toxic = { hurt = 5, every = 2, floor = 35 } -- it never takes anyone below floor health

-- MARKET NEWS. ahead: announced this many days early ("grow": long enough to grow the crop). long: how many days it lasts.
E.Market = {
	shortage = { icon = "📈", weight = 30, crop = true, ahead = "grow", long = 2, up = 1.4, soon = "{crop} will run short in Mossbrook {when}. The market will pay 40% more.", now = "{crop} shortage: the Mossbrook market pays 40% more." },
	medical = { icon = "⚕️", weight = 12, ahead = 1, long = 2, sells = { "glowcap", "moonpetal", "lettuce" }, up = 1.4, soon = "The clinic needs medicine {when}: Glowcaps, Moonpetals and lettuce will sell for 40% more.", now = "Medical emergency: Glowcaps, Moonpetals and lettuce sell for 40% more in Mossbrook." },
	build = { icon = "🏗️", weight = 12, ahead = 1, long = 2, scrap = 1.3, soon = "Mossbrook starts building {when}. Scrap will sell for about 30% more.", now = "Construction in Mossbrook: scrap sells for about 30% more at your workshop." },
	surplus = { icon = "🌱", weight = 16, crop = true, ahead = 0, long = 2, seeds = 0.7, now = "Harvest surplus: Marla sells {crop} seeds 30% cheaper." },
	festival = { icon = "🎪", weight = 10, ahead = 2, long = 1, shops = 0.85, soon = "The Merchant Festival comes to Mossbrook {when}. Every shop will be 15% cheaper.", now = "Merchant Festival: everything in Mossbrook's shops is 15% cheaper today." },
	food = { icon = "🍲", weight = 12, crop = true, ahead = "grow", long = 2, order = true, soon = "Mossbrook is running out of food. Pell will pay two and a half times the price {when} for a big load: {crop}.", now = "Food shortage: Pell pays two and a half times the price for a big load of {crop}." },
	workshop = { icon = "🔧", weight = 8, ahead = 1, long = 2, shed = 0.75, soon = "Spare parts arrive {when}. Workshop projects will need 25% less scrap.", now = "Spare parts: workshop projects need 25% less scrap." },
}
E.MarketOrder = { "shortage", "medical", "build", "surplus", "festival", "food", "workshop" }
E.MarketChance = 0.65 -- each quiet morning
E.OrderPay = 2.5

function E.weather() return E.Weather[RS.State:GetAttribute("Weather") or "clear"] or E.Weather.clear end
function E.wet(): boolean return E.weather().wet == true end

-- the first model that is there, for things ChatGPT's or Blender's art may replace later
function E.model(...): Model?
	for _, name in { ... } do
		local m = RS.Assets:FindFirstChild(name)
		if m then return m end
	end
	return nil
end
return E
