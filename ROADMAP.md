# Farm to Survive: roadmap

Written 2026-12-29, 13:16 UTC. Start here after a usage limit or in a new session.
"User" marks the user's decisions. "Pick" marks Claude's choice, which the user has heard and can change.

## The game now
A co-op roguelike for 1 to 4 players. One shared farm, one run, no farm saves (User).
Explore and farm by day, build turrets at 9 PM, survive the night. 25 nights in 5 chapters of 5, then endless mode. The formula is 99 Nights in the Forest (User).

## Rules
- One Claude edits the Studio place at a time. ChatGPT (Codex) makes models and stays out of the game file.
- Work in small steps. After each one: test, save to Roblox, push to GitHub, tick it here.
- Never save a half-finished change over a working version. Last known good: version 175. Don't publish 167 to 171.
- Publishing and creating Robux passes need the user's yes.
- Old farm data is ignored, not deleted (Pick).

## WHERE THE WORK STOPPED (update this line after every step)
2026-12-29, 13:20 UTC: section 1 is written in the open Studio place and a full night was tested on desktop. It is NOT saved to Roblox yet. Next: small layout fixes, tutorial, phone size, depot, then save, export and push.
If the Studio place was closed without saving, section 1 has to be written again from version 175.

## 1. Turret and night overhaul (in progress)
- [x] Cauldron: two different crops make one turret (User). The first is the body, the second the shot, and turning them around gives another turret, so there are 56 mixes. Same crop twice is refused by the server
- [x] Plain turrets are still built from one crop, without the cauldron (Pick)
- [x] Essence: optional, rare third ingredient with a bonus ability, from crates, chests and rare harvests (User). Harvest odds are now 1% to 4%
- [x] 2 minutes to build from 9 PM, 30 seconds after each wave, turrets locked during waves (User)
- [x] Ready button, also H (User)
- [x] First person only during waves. Hold Ctrl to free the mouse (User)
- [x] Tested on desktop: mixing by day and night, refusals, a full night with a Ready start and a break that ran out by itself
- [ ] Test: tutorial, phone size, depot, two players
- [ ] Save, export, push, and bring AGENTS.md up to date

## 2. One long run
- [ ] Every run starts fresh: farm, coins, crops, ordinary turrets, essences
- [ ] Kept (User): skins, auras, everything cosmetic from crates, rare turrets (such as Pyrodrake), legendary and mythical weapons only. Epic and below are lost (epic is a reading of "only")
- [ ] Also kept (Pick): recipes, unopened crates, best night, Robux purchases
- [ ] Kept gear enters a run only through the loadout, not the inventory (User). One weapon and one rare turret (Pick)
- [x] Where rare turrets come from: Wildbloom plants (such as the Pyrodrake) still come from crates, and every mix with an Essence has a small shown chance of one. Nothing new is needed
- [ ] Lobby loadout: pick one kept weapon and one rare turret. Keep in mind: `Data` holds profile and farm (`world`) together, `Data.fallen` already knows how to start a farm over, and `Server.Travel` moves the group
- [ ] Days of about 4 minutes, a group vote to skip to nightfall, 10 minutes to rejoin (Pick)
- [ ] Retune crops, fields, prices and nights 1 to 25 for a 3 to 4 hour run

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
