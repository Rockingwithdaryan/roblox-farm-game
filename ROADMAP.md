# Farm to Survive: roadmap

Written 2026-12-29, 13:16 UTC. Start here after a usage limit or in a new session.
"User" marks the user's decisions. "Pick" marks Claude's choice, which the user has heard and can change.

## The game now
A co-op roguelike for 1 to 4 players. One shared farm, one run, no farm saves (User).
Explore and farm by day, build turrets at any time but during a wave (User, 2026-12-31), survive the night. 25 nights in 5 chapters of 5, then endless mode. The formula is 99 Nights in the Forest (User).

## Rules
- One Claude edits the Studio place at a time. ChatGPT (Codex) makes models and stays out of the game file.
- Work in small steps. After each one: test, save to Roblox, push to GitHub, tick it here.
- Never save a half-finished change over a working version. Last version tested from start to end: 179 (commit `45b2b23`). Version 221 is newer, see the next section. Don't publish 167 to 171, 182 or 185.
- Publishing and creating Robux passes need the user's yes.
- Old farm data is ignored, not deleted (Pick).

## WHERE THE WORK STOPPED (update this line after every step)
**2027-01-02, a new playtest list (User): steps 1 to 3 and the first half of step 4 are done, version 304. Don't publish 292, 293, 295 to 297, 299 or 301 to 303: they may hold test scripts.**
- **304 (User, layout A of the approved pictures):** the new main screen. Day, coins and scrap in one plate, Map beside the compass, Radio beside the day, Bag after the seeds, a small Menu (U) with Quests, Crates, Turrets, Tutorial, Settings and Depot. Building is a tray along the bottom. Short hints when no quest is picked, with a switch in Settings (Pick). See "The new screens" in AGENTS.md. **Tested:** PC, iPhone 14, Galaxy A06, iPad, by day, building, in a wave, the start of the lesson on the first night, the depot. **Not tested:** a gamepad, real phones.
- **Next:** the second half of step 4: cauldron, workshop, new turret card and quest screens. Better slash, muzzle and legendary effects are made in another thread; don't polish the ones in the game.
- **300 (User):** decorating, house upgrades, Wren's shop and the pauses between nights are gone (298 is the way back). Leaving ends the run, after a warning. 10 minutes to rejoin after a lost connection stay. Kept things are saved within seconds, and a save no longer stays locked when someone quits while it loads. See "No decorating, no pausing" in AGENTS.md. **Tested:** the house and its bed, the inventory, placing a turret, both bus rides and that the run can't be joined again. **Not tested:** the real save system (needs a published game), a real lost connection.
- **298 (User):** five melee weapons (broadsword, battle axe, Hedgefang, katana, Backfire) with slashes (`Client.SlashFx`, `C.BladeOrder`, `L.Blades`), stronger gun effects for each kind of gun (`I.Guns` in `Client.Impact`), new gravestones (`GR_1` to `GR_7`) in the graveyard and at the Hollow Twin. A quarter more zombies than before the playtest instead of double, each a fifth weaker and paying a fifth less (`C.Horde`), at most 40 alive at once (`C.MaxAlive`), gate planks with half the health (`C.PlankHP`).
- **Tested for 298:** katana swings on zombies, swings of Hedgefang, Backfire and the battle axe, Harrow and Rattle firing from the hip and aimed, one west gate falling (3 seconds with a crowd at it). **Not tested:** the new melee weapons seen from outside, effects on a phone, the katana and Backfire coming out of a crate.
- The broadsword, battle axe and Hedgefang can't be bought yet: that comes with the new shops, although the inventory already says Bram sells them.
- **294 (User):** 15% more zombies and boss health for each extra player (`C.PartyMore`), prices about 15% and scrap upgrades 25% higher. Cabbages are lobbed (`C.lob`). The "Next step" box is gone: one short line shows the quest picked with "Show on screen" in Quests. A card for a mixed turret, a turret counter in the arena, a choice to take the tutorial.
- **Next, in this order (User):** (1, done) save a version to go back to, then take out decorating: house bonuses, house upgrades, Wren's furniture shop, decorations in ruins loot and between runs. The house stays as a plain building with a bed that can't be picked up, and so does the shed. The Starter Pack (lanterns, gnome) and Starlit Home stay off sale: suggest replacements, the user decides. (2, done) no saving of a run: the pauses after nights 5, 10, 15 and 20 and "Back to your run" go, leaving ends the run, 10 minutes to rejoin after a disconnect stay, a warning before leaving; what is kept between runs must save reliably, list the bugs found. (3) the approved new screens (`ui5_mockups.zip` in the project files, layout A). (4) red dots on finished quests, their tab and the menu button. (5) a crate (only a crate) for opening every chest of a place, with progress on the map. (6) shops with random stock every morning, friendship and gifts removed. (7) the mystery box removed: weapons from Bram, crates and chests, and a free common weapon picked at the start of a run.
- **Seed shop (User):** at least 4 of the 8 plants on sale every morning, carrot always (Pick), the others random with rarer ones less likely, amounts random. Pumpkins aren't hard to find, there are only fewer. Rarer plants get about 25% stronger gun and body bonuses than common ones (Pick).
- **With the arena overhaul (User):** turrets that face one way and can be turned, and a zone at the gates without turrets. Nothing changes about turret directions now.
- **Later (User):** an arena overhaul (too much open space, to be discussed), a use for Reedwater, the map overhaul.

Before that. **2026-12-31, R6 characters: done, version 288. Version 270 (commit `2e3d53f`) is the last one from before R6 and the way back. The user isn't publishing yet.**
- **273, first step (User):** everybody has the same plain R6 body and outfit (`StarterPlayer.StarterCharacter`), moves by `Client.Body` (idle, walk, run, sprint, jump, fall, landing) and holds weapons by `Client.Allies`. See "R6 characters" in AGENTS.md. Speeds (Pick): walking 16, sprint 34, sprint with a weapon 26, aiming 10.
- **Tested for 273:** all movements, a pistol, the AK and the axe seen from outside, firing and reloading, the depot. **Not tested:** two players, climbing, sitting.
- **276, second step (User):** the AK-47 in first person moves like the approved animation: `Client.Hands` plays the numbers in `Client.Motions`. Its reload takes 2.3 seconds instead of 1.8 (Pick). Watched in Studio: holding, walking, sprinting, aiming, firing, both reloads.
- **279, third step:** the 20 other normal guns move the new way too. Reloads are a little longer so the motion can be seen (Pick), and guns fed shell by shell (`single` in `Config`) take as long as the shells that go in (`C.reloadTime`). The owner has only approved the AK-47's motion so far.
- **282, fourth step:** the 10 crate guns move the new way, with their own pieces (`EXTRA` in `Client.Hands`: saw, harpoon and reel, claws, queen bee, bow string and arrow). Basilisk, Encore and Cutdown were cut into more parts so a magazine or barrel can move (`tools/motion/split_glb.py`; the whole ones are in `ServerStorage.ReplacedArt.WholeWeapons`). Reloads: Basilisk 2.1, Encore 2, Sunfall 2.2 seconds (Pick). All ten reloads were watched. Real shots were watched for Ripsaw, Leviathan, Whiteout, Eventide and Sunfall. The right click abilities work with the new motion.
- **284, fifth step:** field axe, Bloodmoon and Stormbell move the new way (`swung` and `Hands.swing` in `Client.Hands`, made from `melee.py`). A blow lands when the motion does: 0.27, 0.32 and 0.40 seconds after the click (it was 0.23 for all). Bloodmoon leaves the hand on the throw and is caught again; Stormbell is raised in the leap and comes down on landing. **Don't publish 283: it holds test scripts.** Every weapon uses `Client.Hands` now, so the older poses, `makeReload` and `chops` in `Client.Night` are unused and can be cleaned out.
- **288, last step:** seen from outside, Bloodmoon and Stormbell are held upright and swung the right way round (`tall` in `Client.Allies`). Watched from outside: all three melee weapons swinging, strafing, walking backward, sprinting. On a simulated iPhone 14: firing, aiming, reloading, switching and an axe blow. **Don't publish 285 to 287: they may hold test scripts.** **Not tested:** two real players (the PC runs out of memory with two test windows), a real phone, climbing.
- **291, scarcer ammo and prices (User asked, numbers are Picks):** guns carry about half the spare rounds, the refill box is gone from the arena, zombies drop ammo (`C.Ammo`). Kills pay less in late nights (`C.payScale` 3% a night instead of 5%, glowing zombies 1.6 times instead of 2). Every turret upgrade costs a little more (`C.UpgradeBase`), which counts most for the cheap ones. By calculation, kills pay about 15,000 coins on night 25 (it was about 21,600) and about the same as before in the first week.
- **Tested for 291:** night 7: 60 zombies left 8 boxes, picking up, an empty gun loading by itself, the red "Out of ammo". **Not tested:** a whole run with real shooting, so the numbers need the user's playtest; two players; the drops on a phone. Don't publish 289 or 290: they may hold test scripts.
- **Next:** waits for the user: which item of the release checklist comes first. Katana, broadsword, battle axe, Hedgefang and Backfire stay out.

Before that. **2026-12-31, army models: version 270.**
- **New since 268 (User):** the army models (`MO_`, `MV_`) at Camp Halden, Checkpoint Nine, a roadblock west of the farm and along the roads. `Relics.army` in `ServerStorage.Tools` places them.
- **Tested in Studio:** walking paths at the camp, the checkpoint and the west, north and south roads, one night 8 wave that reached the tree, the start to the title screen. **Not tested:** real phones, getting stuck on the models by walking around them, mixing a turret by day from the build panel in the arena, upgrading and removing by day with clicks.

Before that. **2026-12-31, tutorial notes: version 268.** Don't use 263 to 267 or 269, they were not finished steps.
- **New since 262 (User):** steady arrows on four squares, no arrow on Juniper's button, a green circle for the turret, tutorial crops in about 10 seconds, building and inspecting turrets by day, no "Press 1, 2, 3 or Q" line.
- **Tested in Studio:** the field lesson with clicks, placing and looking at a turret by day, the first turret of night 0, building refused in a wave and allowed again the next morning. On a simulated iPhone 14: the build panel at night and the buttons by day.

Before that. **2026-12-31, new buildings and wrecks: version 262 was saved on Roblox and is the one to publish. `src/` matches it.**
- **New since 256 (User):** 7 ruined buildings (`CT_`) in Ashfall City and on the skyline, and 19 of the 8 kinds of vehicle wreck (`VW_`) beside the roads. `ServerStorage.Tools.Relics` places them into `Map.Relics`.
- **Tested in Studio for 260:** a night 8 wave through all four gates to the tree, walking paths through the city, game speed on the PC. For 262: the game starts to the title screen. **Not tested:** real phones, getting stuck on the wrecks, the start of the tutorial.
- 262 is 260 with some trees, bushes and rocks missing around Camp Halden, Checkpoint Nine and the roads. They were cleared for the army models, which were then taken out so the user could publish.

Before that. **2026-12-30, second playtest: version 256 is saved on Roblox and `src/` matches it (apart from what a newer commit says).** New since 239 (User, 2026-12-30): tutorial arrows, practice night 0, turret stats on hover and tap, the special turrets page, compass changes, bigger weapon display, no headshot text, nothing that gives away the first mystery box. See "Second playtest" in AGENTS.md. Played through as a new player on PC and a simulated iPhone 14, as a returning player, and the depot.
- **New in 255 (User, 2026-12-30):** the old round-leaf trees, the pond willows and the pale mossy boulders are gone everywhere (map, `Assets`, storage and the tool scripts). `NA_` models from `assets and models/Nature-Overhaul` stand in their place, with 300 more dead trees and pines. See "Trees and rocks" in AGENTS.md. Version 253 is the last one with the old trees. The map picture (M) was taken again (256).
- **Tested in Studio for 256:** the map, a wave of 41 zombies from all four gates on night 12, and ways clear from every gate. On the PC it ran at 60 frames a second with the small phone screen, which says little about a real phone. Triangles went up by about 2 to 8 percent, depending on the view.
- **Not tested for 256:** real phones, and clearing a field that is for sale with the new rocks and stumps on it.
- **Next:** wait for the user's playtest of 256. On hold: the story, the day 25 boss, the arena's look, which rarity a mix has.
- Weapons made after this (five melee weapons) stay in Blender until the user says so.

Before that, version 239. New since 221, all approved or picked by the user:
- Right click abilities for the crate weapons and stronger weapon effects (227).
- All 34 new weapon models (231). See "Weapons in hand" in AGENTS.md. Old ones are in `ServerStorage.ReplacedArt.WeaponsBeforeOverhaul`.
- New turrets (237): the first crop is the body and gives a bonus, the second crop's gun is the attack, an Essence adds one effect. See "Turret kit" in AGENTS.md.
- The six shop stand models in town (239).
- **Tested in Studio:** every gun, body and Essence on real zombies, Wildbloom, special pairs, old tiers and upgrades up to Mk V, a full night, the mixing screen and a big wave on a simulated iPhone 14, the depot and the bus ride.
- Two players, checked briefly on one night: both see each other holding the new pistol and one crate weapon, and turrets fight for both. Abilities and reloads were not watched from the second screen.
- **Not tested:** real phones, Bloodmoon thrown at a second player's view, scopes and bolt rifles after the new models, how strong the new turrets are over a whole run.
- **Not settled by the user:** which rarity a mix has. The arena and map look wait for a later phase, on the user's wish.

Older notes for version 221:

2026-12-30: version 221 is saved on Roblox and `src/` matches it. **This is the version for the next playtest (2h).**
- **New in 211 to 221:** everything from a casual player's playtest: guns reload once, zombies find their way round walls, longer days and breaks, a tutorial that shows the arena, mystery box, regular turrets and workshop, skins and crates in the inventory, an Essence tab at the cauldron, nothing overlapping on PC, iPad and phone, shop stands in town, no roaming townsfolk and no escort event. AGENTS.md has the list. Picks: the first box spin is free, and night 1 has 4 minutes to build.
- **Tested in Studio for 221:** the tutorial on both days, all six stands, selling, wearing a skin, harvesting by the tick, two players through a night, inventory and stands on a simulated iPhone 14, the bus ride from the depot.
- **Not tested for 221:** real phones, one of two players sleeping while the other stays up, mini bosses finding their way.
- **Waiting for the user:** importing the approved shop stand models (`assets and models/Shop-Stands`). Until then the stands are built from parts.
- **In it:** the whole run structure with the user's four answers, the playtest log and the new morning report (section 2, up to 2j without 2h and 2i).
- **Tested in Studio:** the first day and first turret, day 2, buying and building the unlocks, "Back to your run", a pause and the way back by the real bus, losing a run, the ready vote, day skip and the leader leaving with two players, the depot page and the building and report screens on a small phone.
- **New in 198:** grown crops to find at 11 ruined places (`S.Crops` in `Shared.Scav`), a red mark and sound for your own kills, flashes on turrets, frost, poison and roots shown on zombies (attribute `Mood`), dust when a turret lands, and a fix for a Ready press right at nightfall that was lost.
- **New in 207:** the cauldron mixes by day too, and the run's rare turret can be made there. The turret waits in the inventory and is placed from 9 PM (User, 2026-12-30). Checked: mixing by day with clicks, placing refused by day and allowed at night, mixing refused in a wave, the lesson for a new player who mixed early, a stored turret after leaving and coming back to a run, and none left after a run ends.
- **New in 201:** real shots for pistols, SMGs, rifles, snipers, shotguns and the machine gun (`Kit.shot`), and zombies that moan (the old groan was too quiet to hear). All sounds are Pro Sound Effects from Roblox's own library. Don't use Creator Store sounds taken from other games.
- **Cheating check:** about 36,000 wrong requests to the server gave no free coins or items and no errors.
- **Also checked:** night 25, its banner, night 26, and night 35 through to the next morning (zombies removed by a test script, so its difficulty is not judged). The ready vote for 3 and 4 players ran only with stand-in players. On a simulated Galaxy A06 a wave of 41 zombies draws about 455,000 triangles in 330 calls (PC: 1.4 million in 860). Hiding far places at night on phones made no difference, so it was taken out.
- **Not tested:** saves on published servers, three or four real players, a whole run by a real person.
- **Next:** the playtest. Its numbers are in the server log (F9, Server), lines starting with `[Playtest]`. Then 2i and 2k.

How it works: `Server.Run` holds the rules. `profile.vault` is what a player owns for good, `profile.bring` the two picks, `profile.pack` what was won in the depot and waits for the next run, `profile.run` the run they are in, `profile.old` their farm from before (never read, never deleted). Everybody saves a copy of the farm they are on, so any of them can bring the run back for `C.Rejoin` seconds. If the leader leaves, the next player takes over the farm.

## Right click abilities and weapon models (done, 2026-12-30)
In the game since 227 and 231. Code: `Server.Powers`, `Impact`, `PowersFx` and `AltBadge` in Client.

## 1. Turret and night overhaul (done, one test left)
- [x] Cauldron: two different crops make one turret (User). The first is the body, the second the shot, and turning them around gives another turret, so there are 56 mixes. Same crop twice is refused by the server
- [x] Plain turrets are still built from one crop, without the cauldron (Pick)
- [x] Essence: optional, rare third ingredient with a bonus ability, from crates, chests and rare harvests (User). Harvest odds are now 1% to 4%
- [x] 2 minutes to build from 9 PM, 20 seconds after each wave, turrets locked during waves (User)
- [x] Ready button, also H (User)
- [x] First person only during waves. Hold Ctrl to free the mouse (User)
- [x] Tested on desktop: mixing by day and night, refusals, a full night with a Ready start and a break that ran out by itself
- [x] Tested the tutorial, phone size and the depot
- [x] Saved, exported, pushed, AGENTS.md up to date
- [x] Test the Ready button with two players

## 2. One long run
The user's four answers (2026-12-29 13:41 UTC): turrets stay all run and are never attacked; a group can pause after nights 5, 10, 15 and 20; legendary and mythic weapons and rare turrets stay unlocked for good but are bought or built in each run; veterans play the first wave without instructions. Turrets are built only at 9 PM and between waves.
- [x] 2a. Build those four. Prices are in `C.Unlock`, the pause is `calls.pause` in `Server.Main` (`C.canPause`)
- [x] 2b. Test losing a run, rejoining and two players
- [x] 2c. Building only at 9 PM and between waves. When more than half are ready, 15 seconds are left; when all are ready it starts at once
- [ ] 2d. Crops grow in 1 to 4 days (done). Check the prices in real play
- [x] 2e. Fewer but bigger waves and breaks, now 2 minutes (`C.FirstWaves`, `C.WaveBoost`, `C.BreakTime`). Fighting time without building, measured with turrets and a simulated shooter, one player: night 2 1:44, night 4 2:35, night 8 4:11, night 13 4:07, night 18 4:23. With a 4 minute day and 2 to 3 minutes of building a late day takes about 11 minutes. A tree at level 1 is not enough from night 13
- [x] 2f. New first day: plant, harvest, "don't sell these", first turret at 9 PM, a scripted first wave from the east gate
- [x] 2g. Track first turret, first turret kill, night length, cause of defeat, mixes built and when players leave (`Server.Ledger`)
- [ ] 2h. **Playtest with 5 new people, no help given. Nothing bigger gets built before this**
- [ ] 2i. Balance the mixes by shared rules, using what the playtest shows
- [x] 2j. Better morning report: best turret, damage share, slowing and healing (`T.report` in `Server.Turrets`, `R.report` in `Client.Rewards`)
- [x] 2k. List systems made for a lasting farm (below). Suggestions only: nothing is changed or deleted without the user's yes

| System | Now | Suggestion |
| --- | --- | --- |
| House upgrades | Taken out in version 300 | Done |
| Decorations | Taken out in version 300 | Done |
| Friendships | Kept, cheaper prices | Keep |
| Tonics (perks) | 600 to 9,000 coins, lost with the run | Keep, look at the prices after the playtest |
| Workshop | Scrap only, 5 levels each, lost with the run | Speed up: about half the scrap if testers reach only level 1 or 2 by day 10 |
| Fields 2 to 4 | 900, 2,200 and 4,500 coins | Keep, check after the playtest |
| Story quests | 11 chapters, kept between runs | Keep as they are until the user sends the story |
| Daily jobs | Three each morning | Keep |


## 3. The Hollow Tree
**ON HOLD (User, 2026-12-29 13:17 UTC): a rough idea only. Players can't do anything to the Hollow Tree yet. Don't build this until the user sends the lore, which comes much later.**

The evil twin of the Heart Tree. A place called the Hollow Twin already exists at (-500, 1500), with a quest and a letter: check whether to build on it.
- [ ] It grows bigger and stronger as the run goes on. The bigger it is, the more and stronger the zombies (User)
- [ ] A special hollow zombie lives around it and attacks the Heart Tree every night (User)
- [ ] Never show players how much stronger zombies got: no percentages or numbers (User). Check the radio, wave preview and tips
- [ ] Growth in five visible stages, one per chapter (Pick)

## 4. Day 25 and the end
**ON HOLD (User, 2026-12-29 13:17 UTC): a rough idea only. Players can't do anything to the Hollow Tree yet. Don't build this until the user sends the lore, which comes much later.**

- [ ] A gigantic, scary hollow boss grows out of the Hollow Tree, grabs the tree as a weapon and screams, causing a solar eclipse (User)
- [ ] Night starts at once, with 3 to 4 minutes to prepare (User)
- [ ] Killing the boss ends the story. Then endless mode, harder over time but not extremely hard (User)
- [ ] Boss model, attacks and scene. Show the user the model first

## 5. Story mode
**ON HOLD (User, 2026-12-29 13:17 UTC): a rough idea only. Players can't do anything to the Hollow Tree yet. Don't build this until the user sends the lore, which comes much later.**

The mystery behind both trees, separate from the quests. **The user writes the story. Don't write it for them.** Only build what holds it: chapter starts, scenes, notes.

## 6. Later
- New turret designs for the mixes, and more monster variants (User)
- Polish: turret feedback, hit feel, sound, phone speed
- Playtest with 5 new people, no help given
- Import of the Phase 3 models, once the user approves them

## Waiting on the user
- The full story
- Whether an early loss should pay a crate or petals per chapter reached
- OK on the 17 Phase 3 Blender models, and importing them
- `Cache_Switchyard.glb` and six `Cache_` sounds
