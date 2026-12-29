# What is left to do

Written by Claude on 2026-12-29. Read `AGENTS.md` first: it explains the whole game. Work from the place saved on Roblox (`farm to survive`, Team Create), one editor at a time.

## Standing rules from the owner

- Do not publish the game.
- Odds shown to players are the real odds, read from the same table the server rolls. No tricks: players are kids.
- Crates, coins and luck are never sold for Robux. The mystery box costs coins only.
- The world is post-apocalyptic, never medieval or fantasy. The pink Heart Tree stays. Weapons stay to the side while reloading.
- Building models should be buildings you can walk into.

## Checked in play on 2026-12-27

- A walk into every shop and home by path, and on foot through Maple Court, the motel, SaveMore, the ship up to the bridge, the school, Checkpoint Nine and its watchtower, and up all floors of both high-rises.
- All eight Wildbloom plants placed, attacking and hitting. 1,000,000 simulated bonus rolls matched the odds on screen.
- Night one from start to finish with the plants defending. No script errors. About 55 to 60 frames a second on the owner's PC.
- Bloaters: a warning ring, then one 45 damage burst about 1.3 seconds later.
- House upgrades to the last level, a chest in a new place, the depot's title screen.
- Loadout rules, inventory tabs, mystery box (new gun, F to inventory, duplicate), 2,000,000 simulated box spins against the sign, sniper scope, Juniper's tips, Wren, sleeping in the house.
- All five mini bosses: every attack, the half-health versions, all five homes, and Belladonna on night 4. About 41 to 49 frames a second with one fighting.

- Map: opening, picking a place, tracking it, zoom. Compass by day and by night. Build mode: placing several in a row, moving, upgrading to the top, the view from above. All ten new mini boss attacks and the angry half.

- After the old models were put back: all 31 guns get their moving pieces, reloads of the AK and the Deputy, all five mini bosses attacking, a test horde, ten turrets and wild plants, the crate menu, Marla's wave and the shop displays.
- Night 5 through to dawn with the Harvest King, and night 10 until the Rootbound Warden was beaten, both shortened to two waves for the test. About 41 frames a second with 42 zombies, 54 with 27.

- 2026-12-28, after the playtest fixes: the whole tutorial, night one to dawn, overnight growth, both dusk warnings, the sleep question, the cards, the Harvest King (night 5) and the Rootbound Warden (night 10) appearing and attacking in their new bodies, and the ride from the depot to the farm.

## Art wanted: things to search (2026-12-29)

Simple stand-ins are in the game now. Put a model named `SC_<NAME>` in `ReplicatedStorage.Assets` and `Tools.Scavenge` uses it. Show new models to the owner first. Each one: front to -Z, pivot at the middle of the base, no scripts, worn and dusty, not medieval. A piece called `door` must be its own Model with its pivot on the hinge, and may have a Vector3 attribute `Swing` (degrees it turns when opened). Parts called `loot` disappear once it is emptied. Keep them light: the first four appear many times. Sizes are width x height x depth in studs.

Most seen first: `SC_BUSH`, `SC_JUNK`, `SC_BOX`, `SC_SCRAPPILE`.

| Name | Size | Pieces | What | Placed |
| --- | --- | --- | --- | --- |
| `SC_JUNK` | 7 x 4.3 x 5.8 | loot | junk pile in the open: tires, pipes, sheet metal | 60 |
| `SC_SCRAPPILE` | 4.7 x 2.8 x 4.4 | loot | smaller heap of metal scrap | 39 |
| `SC_BOX` | 3.3 x 2.7 x 3 | door | wooden crate, the lid is the door | 41 |
| `SC_BUSH` | 6.9 x 4.2 x 4.7 | loot | berry bush, the berries are the loot | 72 |
| `SC_FARMBOX` | 3.4 x 3 x 2.4 | loot | seed bin with seed packets | 8 |
| `SC_REGISTER` | 6.3 x 4.7 x 2.9 | door | shop counter with a cash register, drawer opens | 7 |
| `SC_FRIDGE` | 3 x 6.8 x 3 | door | old shop fridge | 5 |
| `SC_SHELF` | 5.1 x 5.8 x 1.8 | loot | store shelf with goods | 9 |
| `SC_VENDING` | 3.8 x 7.4 x 3 | loot | broken vending machine | 11 |
| `SC_BACKPACK` | 2 x 3.1 x 1.7 | door | dropped backpack, the flap is the door | 24 |
| `SC_TOOLBOX` | 2.6 x 1.8 x 1.5 | door | metal toolbox | 14 |
| `SC_TRUNK` | 4.4 x 2.4 x 2.9 | door | steamer trunk or car trunk box | 15 |
| `SC_MACHINE` | 4.4 x 6.1 x 3.4 | loot | broken industrial machine | 12 |
| `SC_GARAGECHEST` | 2.5 x 6.5 x 2.5 | door | mechanic's locker | 2 |
| `SC_LOCKER` | 2.5 x 6.5 x 2.5 | door | metal locker | 16 |
| `SC_CABINET` | 2.4 x 5 x 2.8 | door | filing cabinet | 6 |
| `SC_DESK` | 6 x 4.7 x 3.2 | loot | office desk with papers | 13 |
| `SC_MEDICAL` | 3 x 4.8 x 1.9 | door | medicine cabinet | 10 |
| `SC_PHARMACY` | 3 x 4.8 x 1.9 | door | locked medicine cabinet, looks better than the normal one | 1 |
| `SC_LAB` | 2.9 x 3.4 x 2.2 | door, loot | lab cooler | 3 |
| `SC_SUPPLIES` | 4.1 x 2.7 x 3.1 | door | army supply case | 15 |
| `SC_AMMO` | 2.7 x 1.7 x 2 | door | ammo box | 13 |
| `SC_ARMORY` | 2.5 x 6.5 x 2.5 | door | weapons locker | 1 |
| `SC_SAFE` | 3.4 x 4 x 3.5 | door | office safe | 2 |

Also useful: a yellow generator (5 x 3 x 2.8), a breaker switch board (5 x 7 x 1), a small metal shed with a sliding door (14 x 9 x 12) and a key card reader.

## Checked in play on 2026-12-29

- About 150 searches in the other 15 places, and the armory, harbor store and science store opened.
- Everything in the first three places searched and emptied, all three puzzles, refilling after 1 to 4 mornings, buying a field, the map panel, a full game over and the ride back to the depot, an old save keeping its plots, a touch search on a simulated iPhone 14, and two players (own loot, shared puzzle).
- Not checked: gamepads, real phones, saves in a published game, frame rate on weak devices.

## Checked in play on 2026-12-29, phase 3

- All 12 daytime events and 7 market stories start, all 11 special nights run to dawn (zombies were beaten by a script, so how hard they are for one player is not measured), most kinds of weather, the trader, the evening in Mossbrook, the wildlife.
- An old save, a day continued, a night restarted, a boss that pays only once, two players, a simulated iPhone 14, title screen to bus ride to farm.
- Not checked: real phones, an iPad with phase 3, saves in a published game, balance of the hard nights for one person, the controller picks in the tutorial.
- Known and left alone: gifts and talks with townsfolk count by the farm's day number, so visiting a farm on another day allows another gift. Fixing it needs a rule from the owner.
- Waiting for the owner: approval and import of the Blender event and wildlife models (`EV_`, `LF_`).

## Not checked yet

- Beating the two night bosses in their new bodies. The mystery box card after a real spin (it was shown by a test message). Mini bosses walking past turrets.


1. Taking a box weapon in hand with E when both primary slots are full. Loading a real older save. Mini bosses against placed turrets, and with several players. Balance of the mini bosses and new guns for a normal player.
1. Snapjaw swallowing a weakened normal zombie. It bites, but no swallow was seen. Shooting a bloater at its new 90 health (it was 45): it should not burst at once.
2. Wildbloom plants after upgrades, and after saving and reloading.
3. `BuildMap` and `Ruins.build()` since they were made to use `Settlement`. Save a copy first.
4. Late nights and bosses with this version, more than one player, real phones and gamepads, saved progress and purchases (both need a published game), the end of the tutorial, and how the Whiteout's shake looks.

Optional: the five `CC_` field caches in `Assets` are the chests in the ruins since 2026-12-28 (`Shared.Caches`). Still needed: `CC_SWITCHYARD` and the six opening sounds, imported into Roblox.

The owner took the Forge GUI models out again (see `AGENTS.md`). Use new models only after the owner has approved them.

## After each finished step

Set `Config.Lobby.studio` to `"Lobby"`, save in Studio, ask the owner to use File > Download a Copy over `farm to survive.rbxl`, run `python tools/export_scripts.py`, then commit and push.
