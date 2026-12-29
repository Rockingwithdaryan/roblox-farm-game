# What is left to do

Written by Claude on 2026-12-28. Read `AGENTS.md` first: it explains the whole game. Work from the place saved on Roblox (`farm to survive`, Team Create), one editor at a time.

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
