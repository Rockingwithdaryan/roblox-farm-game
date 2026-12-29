# Farm to Survive: roadmap

Written 2026-12-29, 13:16 UTC. Start here after a usage limit or in a new session.
"User" marks the user's decisions. "Pick" marks Claude's choice, which the user has heard and can change.

## The game now
A co-op roguelike for 1 to 4 players. One shared farm, one run, no farm saves (User).
Explore and farm by day, build turrets at 9 PM, survive the night. 25 nights in 5 chapters of 5, then endless mode. The formula is 99 Nights in the Forest (User).

## Rules
- One Claude edits the Studio place at a time. ChatGPT (Codex) makes models and stays out of the game file.
- Work in small steps. After each one: test, save to Roblox, push to GitHub, tick it here.
- Never save a half-finished change over a working version. Last fully tested: version 179 (commit `45b2b23`). Version 182 holds the new run system and is what opens now: see the next section. Don't publish 167 to 171.
- Publishing and creating Robux passes need the user's yes.
- Old farm data is ignored, not deleted (Pick).

## WHERE THE WORK STOPPED (update this line after every step)
2026-12-29, 13:40 UTC: stopped on the user's wish, because of the usage limit.
- **Saved on Roblox: version 182, with most of section 2 in it.** It was saved before the stop, because the bus can only be tested from a saved version. `src/` matches it. To go back, restore version 179 in the place's version history and use `src/` from commit `45b2b23`.
- **Tested alone in Studio:** the loadout page in the depot, the bus ride, a fresh run with the picked weapon and turret, carrots ripe after one night, skipping to nightfall, losing the tree and what is kept, the ride back, and "Back to your run" showing up.
- **Not tested:** pressing "Back to your run" and finding the farm as it was (start here), two players (a vote to skip, the leader leaving while others play on, Ready), saves on published servers, phone size of the new buttons, night 25 and after.
- **Next:** those tests, then the balance of a whole run, then section 6. ChatGPT's newer list waits until the coordinator has sorted it out with the user.

How it works: `Server.Run` holds the rules. `profile.vault` is what a player owns for good, `profile.bring` the two picks, `profile.pack` what was won in the depot and waits for the next run, `profile.run` the run they are in, `profile.old` their farm from before (never read, never deleted). Everybody saves a copy of the farm they are on, so any of them can bring the run back for `C.Rejoin` seconds. If the leader leaves, the next player takes over the farm.

## 1. Turret and night overhaul (done, one test left)
- [x] Cauldron: two different crops make one turret (User). The first is the body, the second the shot, and turning them around gives another turret, so there are 56 mixes. Same crop twice is refused by the server
- [x] Plain turrets are still built from one crop, without the cauldron (Pick)
- [x] Essence: optional, rare third ingredient with a bonus ability, from crates, chests and rare harvests (User). Harvest odds are now 1% to 4%
- [x] 2 minutes to build from 9 PM, 30 seconds after each wave, turrets locked during waves (User)
- [x] Ready button, also H (User)
- [x] First person only during waves. Hold Ctrl to free the mouse (User)
- [x] Tested on desktop: mixing by day and night, refusals, a full night with a Ready start and a break that ran out by itself
- [x] Tested the tutorial, phone size and the depot
- [x] Saved, exported, pushed, AGENTS.md up to date
- [ ] Test the Ready button with two players

## 2. One long run
- [x] Every run starts fresh: farm, coins, crops, ordinary turrets, essences
- [x] Kept (User): skins, auras, everything cosmetic from crates, rare turrets (such as Pyrodrake), legendary and mythical weapons only. Epic and below are lost (epic is a reading of "only")
- [x] Also kept (Pick): recipes, unopened crates, best night, Robux purchases
- [x] Kept gear enters a run only through the loadout, not the inventory (User). One weapon and one rare turret (Pick)
- [x] Where rare turrets come from: Wildbloom plants (such as the Pyrodrake) still come from crates, and every mix with an Essence has a small shown chance of one. Nothing new is needed
- [x] Lobby loadout: pick one kept weapon and one rare turret. Keep in mind: `Data` holds profile and farm (`world`) together, `Data.fallen` already knows how to start a farm over, and `Server.Travel` moves the group
- [x] Days of 4 minutes (`C.HourSeconds`), a vote to skip to nightfall (the moon by the clock) (Pick)
- [ ] 10 minutes to rejoin (Pick): built, the last step is not tested
- [x] Players are no longer told how much stronger zombies got: `C.threat` has no numbers (User)
- [x] First retune: crops take 1 to 5 nights, fields cost 900, 2,200 and 4,500, endless nights grow slower after 25
- [ ] Check that balance in real play, and weapon, tonic and workshop prices with it
- [ ] Two player tests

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
