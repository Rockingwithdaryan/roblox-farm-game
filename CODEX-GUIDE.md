## Codex checkpoint • 2026-12-27

The owner assigned Codex full development responsibility. The cloud place remains authoritative. The canonical farm to survive.rbxl and src/ now reflect the owner's codex build download from 8d31c3f. All 55 exported scripts matched Studio checksums. Keep using the cloud session for edits.

Day four passed three waves and reached day five with shortened daylight, profile storage disabled and automated enemy cleanup. All five archetypes appeared. Five live crawler head raycasts hit. Giant shove resistance and tree approach passed. Bloater now has 45 base HP and ruptures on flagged shots. A double damage probe gave one 45 damage blast and escaping a separate fuse prevented damage. NPC nighttime hiding was corrected after the test started and needs a restart check. Test overrides removed. Lobby restored. Saved without publishing.

Next check full weapon coverage, Giant targeting around turrets, combat effects and accessibility settings, NPC interactions, buildings, Wildbloom, UI and performance. Earlier instructions below are historical where superseded.

# Guide for Codex: continue from here

Written by Claude on 2026-12-27, when its usage limit was reached partway through this round. Read `AGENTS.md` too: it explains the whole game. This file says what is left.

## Start here

1. **Work from the place saved on Roblox** ("farm to survive", Team Create), not from the file in this repo. Commit 346d100 holds the game up to the end of the previous round. The zombie and townsfolk work below is only in the Roblox copy until someone downloads it.
2. Version 41 on Roblox is the restore point from before this round. The version saved after it has steps 1 and 2 below.
3. After each finished step: set `Config.Lobby.studio` back to `"Lobby"`, save in Studio, ask the owner to use File > Download a Copy over `farm to survive.rbxl`, run `python tools/export_scripts.py`, then commit and push. Update this file as you go.

## Standing rules from the owner

- Do not publish the game.
- Odds shown to players are the real odds, read from the same table the server rolls. No tricks: players are kids.
- Crates, coins and luck are never sold for Robux. The mystery box costs coins only.
- One editor of the place at a time.
- Daytime is post-apocalyptic. The pink Heart Tree stays. Weapons stay to the side while reloading.

## What the owner asked for this round

New models for the zombies, townsfolk, town buildings and legendary plants were imported and should be put in the game. The zombie types, in the owner's words:

- Normal: normal damage and speed, attacks the player and the tree.
- Giant: only attacks the tree.
- Shadow: really fast, a lot of damage, not much health.
- Crawler: a little fast, less health and less damage, "but not less than the shadow zombie". Claude read this as more health than the shadow.
- Bloater: explodes and hurts the player if they are too close.

## Where the imports are

All of them were moved from `Workspace` to `ServerStorage.Imports` and named after their meshes. Names ending in `_Anim` are flat rigs with a `RootPart` and Motor6Ds; their key frames are in `ServerStorage.RBX_ANIMSAVES`. The game does not use those key frames: its motion is made in code. All imports face +Z, and the game needs -Z, so turn them half a turn.

- Zombies: `Z_WALKER`, `Z_GIANT`, `Z_SHADOW`, `Z_BLOATER`, `Z_CRAWLER_Anim` (the crawler only came as an `_Anim`)
- Townsfolk: `NPC_PELL`, `NPC_BRAM`, `NPC_JUNIPER`, `NPC_OSRIC`, `NPC_MARLA`, `NPC_SORREL`, and a spare, `BASE_SURVIVOR`
- Buildings: `Highrise` (35 x 69 x 30 studs), `Clinic` (36 x 22 x 32), `RedHouse` (30 x 17 x 25), `BlueHouse` (30 x 17 x 25), `FuelStop` (36 x 14 x 32). Each is one mesh called `shell`.
- Plants: `B_Brassbloom`, `B_Haymaker`, `B_Snapjaw`, `B_Briarlock`, `B_Pyrodrake`, `B_Tempest`, `B_Rimebell`, `B_Eclipse`, each with `head` and `base`, plus `RootCage_Anim` (Briarlock's snare)

The effect sheets that `docs/wildbloom/Handoff.md` mentions (Aura, Strike, Spark) were not looked for. If they are not in the owner's Roblox inventory, ask for them.

## Step 1. Zombies: built, needs a real night test

Done:
- `Assets.Z_WALKER`, `Z_GIANT`, `Z_SHADOW`, `Z_BLOATER`, `Z_CRAWLER`. The old `Z_SHAMBLER` and `Z_BRUTE` are in `ServerStorage.ReplacedArt`.
- `Config.Zombies` ids: normal is `shambler`, giant is `brute` (`treeOnly`), then `shadow`, `crawler` and `bloater` (`fuse`, `fuseTime`, `burst`, `blast`). `look` picks the body. The older special zombies and both bosses are kept, and the husk and gilded zombies wear the walker body.
- `Server.Zombies`: `Z.fuse` (bloater), `treeOnly` in `think`, wave weights in `pick`. `Server.Roam` uses `Z.fuse` in the ruins too.
- `Client.Puppets`: `crawlAngles`, poses for each body, and the bloater's swelling. `Client.Fx`: `on.Fuse` draws the warning ring.
- The daily job for 6 Weedrunners now asks for 6 Shadows.

Seen in a playtest: all five models drawn, walking and swinging, and the bloater glowing. These were stand-ins with no brain.

Still to check, in this order:
1. Play a night on day 4 or later, when all five types can appear.
2. A bloater stops when a player is within 9 studs, swells for 1.1 seconds, then hurts players inside the ring (about 13 studs, 45 damage). Backing out of the ring is safe. Shooting it also sets it off, with almost no delay.
3. A giant ignores players and turrets, and goes to the tree.
4. Shadows are almost black. If they are too hard to see at night, give them a thin red outline.
5. Headshots work on the crawler, which is only 2.3 studs tall.
6. `Map.Arrival` still has a sign with the old shambler. The tool `Arrival` was changed to use `Z_WALKER`; running it alone rebuilds that sign.

## Step 2. Townsfolk: models swapped, not looked at yet

All six `NPC_` models in `Assets` are the new ones, turned to -Z with the pivot at the feet. The old ones are in `ServerStorage.ReplacedArt`. Names and limbs match, so dialogue, shops and friendship code was not touched.

Check: walk up to each of the six in town and at the Keeper's Cottage. They should face you, wave, walk, and open their shop.

## Step 3. Town buildings: not started

- `Shared.Places` has every building's place and size. `ServerStorage.Tools.Builder` builds them, and `Builder.front` fits the `MT_` storefronts.
- The imports are single shells. First check whether they are hollow with an open doorway. If not, use them as buildings nobody enters.
- Claude's plan: `Clinic` for Osric's Tonics if it can be entered, `RedHouse` and `BlueHouse` for the eight cottages, `FuelStop` at Last Stop Fuel or the edge of town, and `Highrise` as skyline.
- Keep the shops' interiors, doors and prompts usable. Save before running `BuildMap`, which rebuilds the whole map.
- Check: enter every shop, buy something, and walk round each new building looking for gaps and invisible walls.

## Step 4. The eight plants: not started

Read `docs/wildbloom/Handoff.md` (attack ideas) and `docs/wildbloom/Placement.json` (rest poses, colors and hit times).

- They are new turrets: Brassbloom, Haymaker, Snapjaw and Briarlock are legendary; Pyrodrake, Tempest, Rimebell and Eclipse are mythic.
- Suggested way to get them, which the owner has been told about and has not answered: a very rare result of mixing two rare seeds at the cauldron, with the exact chance shown there. Do not change existing seed ids or tiers.
- Turrets live in `Config`, `Shared.TurretLook` (models), `Server.Turrets` (targets and attacks) and `Client.Fx`. The existing blooms (`Config.Blooms`) are the closest example.
- `TurretLook.gear` bolts armor and side guns on upgraded turrets. Check it against these models, or skip it for them.
- Giants should not be swallowed, pushed or rooted. Avoid stuns that never end.
- Pyrodrake's `Breath` mesh is meant to rest at almost no size.
- Check: place each one in the arena, see it hit, upgrade it twice, save and reload, and compare 1,000,000 simulated mixes with the odds on screen.

## Finish

The round is finished when steps 1 to 4 pass their checks, a full day and night runs without red errors in the console, `Config.Lobby.studio` is `"Lobby"`, the place is saved but not published, and the downloaded copy, `src/`, `AGENTS.md` and this file are pushed.

Also untested from earlier rounds: real phones, more than one player, the end of the tutorial, and how the Whiteout's shake looks.
