# Farm to Survive: roadmap

Written 2026-12-29, 13:16 UTC. Start here after a usage limit or in a new session.
"User" marks the user's decisions. "Pick" marks Claude's choice, which the user has heard and can change.

## The game now
A co-op roguelike for 1 to 4 players. One shared farm, one run, no farm saves (User).
Explore and farm by day, build turrets at 9 PM, survive the night. 25 nights in 5 chapters of 5, then endless mode. The formula is 99 Nights in the Forest (User).

## Rules
- One Claude edits the Studio place at a time. ChatGPT (Codex) makes models and stays out of the game file.
- Work in small steps. After each one: test, save to Roblox, push to GitHub, tick it here.
- Never save a half-finished change over a working version. Last version tested from start to end: 179 (commit `45b2b23`). Version 221 is newer, see the next section. Don't publish 167 to 171, 182 or 185.
- Publishing and creating Robux passes need the user's yes.
- Old farm data is ignored, not deleted (Pick).

## WHERE THE WORK STOPPED (update this line after every step)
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

## NEXT: right click abilities for the crate weapons (list approved by the user, 2026-12-30)
**Written as drafts in `drafts/powers`, never run. Nothing of it is in the game yet. Wait until the user says they are done playtesting version 221 before changing anything in Studio.**

The user also asked for stronger particles and effects ("we need to feel the IMPACT", 2026-12-30): flying tracers, chips, dust and holes in walls, bodies thrown by the shot that killed them, a flash on the zombie that is hit, scorched ground, and more weight under every crate weapon's own attack. That is in the same drafts.

How to put the drafts in:
1. Run `python -I drafts/powers/make_edits.py` from the repo root. It checks that every edit still fits `src/` and writes `edits.luau`.
2. New ModuleScripts: `Server.Powers` (ServerPowers.luau), and `Impact`, `PowersFx` and `AltBadge` in Client. Then run `edits.luau` in Edit mode (it needs the edit helper `_G.E(script, { { old, new } })`).
3. Test each ability on normal zombies and a boss, the Dark Step at walls, the gates and the tree, a phone, and two players. The number of scripts grows by four.

**New weapon models:** all 34 are approved by the user (2026-12-30). They are in `assets and models/Weapons-Overhaul` (not in git) and in the project's files under `assets/overhaul/weapons`, with pivots and sight points in `weapons.json`. They need importing in Studio, the attributes in AGENTS.md ("Weapons in hand"), the `sight` points in place of the `sights` table in `Client.Night`, and a check of every reload. The mystery box stretches pistols too much: cap the factor in `put` in `Client.Box` at 1.6.

Right click does an ability instead of zooming. It uses no ammo, and left click stays as it is. Whiteout keeps its scope; Bloodmoon (3 s) and Stormbell (4 s) keep the ability they have.
- [ ] Basilisk, Stone Gaze, 12 s: zombies in front turn to stone for 3 seconds, bosses only slow down
- [ ] Ripsaw, Saw Ring, 14 s: three blades circle the player for 5 seconds
- [ ] Leviathan, Tidal Wave, 12 s: a wave rolls forward and washes zombies back
- [ ] Requiem, Grand Chord, 14 s: six exploding notes hit the nearest zombies at once, no marking
- [ ] Cindermaw, Fireball, 10 s: one big blast that leaves the ground burning
- [ ] Eventide, Dark Step, 12 s: blink forward, leaving a small black hole behind
- [ ] Sunfall, Phoenix, 14 s: a fire bird flies straight through the horde
- [ ] Encore, Bass Drop, 12 s: a shockwave around the player knocks back and stuns
- [ ] Hivequeen, Swarm, 14 s: all hives burst and the bees hunt at once; with no hives out, a swarm flies from the gun
- [ ] Phones: the aim button becomes the ability button on these weapons, with an icon and a cooldown ring. Today it only sets `Night.aimTap`, which `Arcana.step` never reads, so by the code Bloodmoon and Stormbell have no ability on phones (not tested)

Where: `on` and `special` in `Client.Arcana`, `act` in `Server.Arcana`, the special branch of the shot in `Server.Combat` (only melee weapons reach it now), `cool` in `Config`.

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
| House upgrades | 2,500, 6,000 and 14,000 coins, lost with the run | Simplify: keep the house level for good, like looks, or hide the upgrades. Turrets always win against them in a run |
| Decorations | Kept between runs | Keep |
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
