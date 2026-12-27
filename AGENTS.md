# Working on this game together

Farm by day, fight zombies in first person by night, protect the Heart Tree. The game is `farm to survive.rbxl`.

## Who does what

| Area | Owner |
| --- | --- |
| Code, game systems, map layout | Claude |
| Look and design of turrets and weapons, other assets | ChatGPT / Codex |
| Playtesting and bug fixes | ChatGPT / Codex |

The project owner's word beats this table.

The setting is post-apocalyptic by day, not fantasy: dust, wrecks, ruins, dead trees. The glowing Heart Tree is the one bright thing in it. Open-world quests and tasks are planned for later.

## The one rule that prevents lost work

A `.rbxl` file cannot be merged. If two copies are edited at once, one of them is lost. So only one of us edits at a time:

1. Pull the branch, then open `farm to survive.rbxl`. If it is already open in Studio, check that nobody else has unsaved changes there.
2. Make the change in Edit mode. Changes made during a playtest disappear when it stops.
3. Playtest, then save in Studio.
4. Run `python tools/export_scripts.py` (Windows 11). It copies every script out of the saved place into `src/`.
5. Commit the `.rbxl` and `src/` together, say what changed, and push before the other one starts.

`src/` is a readable copy only. Editing a file there does **not** change the game; edit the script in Studio.

## Where things are

- `ReplicatedStorage.Shared.Config`: every number (prices, damage, ranges, crop times, house costs). Balance changes go here.
- `ReplicatedStorage.Shared.Places`: position and size of every building. `Npcs`: townsfolk and their lines.
- `ReplicatedStorage.Shared.TurretLook`: builds the model for a turret id, and adds the glow for rare ones.
- `ReplicatedStorage.Assets`: every model, found by name.
- `ServerScriptService.Server`: `Main` (day and night), `Farm` (crops, decorations, house), `Town` (shops, friendship), `Zombies`, `Turrets`, `Combat`.
- `StarterPlayerScripts.Client`: `Day`, `Night` (first person weapon), `Puppets` (animates zombies and townsfolk), `Hud`, `Menus`, `Fx`, `Kit` (shared helpers, and the wood and parchment interface pieces: `board`, `button`, `key`, `coin`).
- `ServerStorage.Tools`: editor scripts that generate the world. They never run in the game.

**`BuildMap` deletes and rebuilds the map, and `BuildTerrain` resculpts the land.** Anything placed by hand in the generated map is lost when they run again, except `Map.MeadowArt` and `Map.Orchard` (the town art), which `BuildMap` puts back. Both scripts were changed for the post-apocalyptic look but have not been run since, so save a copy of the place first.

`Ruins` makes the cracked roads, wrecks, ruined houses, towers, the workshop's furniture and the faded colors. `Ruins.build()` can be run alone: it only replaces `Farm.Roads` and `Map.Wasteland`.

## Rare seeds and mixing

- Any harvest can also drop that crop's rare seed. The chance goes from 1% (carrot) to 7% (pumpkin), by crop price.
- Rare seeds are not planted. By day the player mixes two at the cauldron near the farm. The first seed picks the turret's body, the second picks its power, and a wheel picks one of five tiers. The server decides the result before the wheel spins.
- Numbers are in `Config`: `RareDrop`, `RareSeeds`, `Tiers` (odds and strength), `Powers`. A mixed turret's id is `mix_<body>_<power>_<tier>`, such as `mix_corn_chili_5`.

### Rare turret looks

- `TR_` models are used for rare turrets when one exists for that crop. The tier and power rings are added by the code.
- Five seed pairs bloom into a special turret on the top tier, in either order. They are listed in `Config.Blooms`: Dragonfruit (chili + tomato), Frost Lotus (cabbage + lettuce), Thunder Orchid (corn + chili), Solar Bloom (corn + sunflower) and Void Rose (pumpkin + sunflower).
- Upgraded turrets get armor, side guns and lights bolted on by `TurretLook.gear` (Mk II and Mk III). It measures `head` and `base`, so new models get it too.

## Weapons in hand

`Client.Night` moves the gun and both hands with short key tracks. `style` holds each weapon's poses, `makeReload` builds its reload, and `chops` is the axe's three blows. Nobody can fire while running. Right mouse, left trigger or the Aim pad aims.

## Sleeping, scrap and the workshop

- There is no Dusk Bell. A bed, or the cot in the shed, skips to nightfall once every player is in bed. Earlier sleep pays more coins and more weapon damage that night (`Config.Sleep`).
- Wrecks along the roads can be stripped for scrap once a day, and zombies sometimes drop it (`Config.Scrap`).
- The shed is the Salvage Workshop, where scrap and coins buy farm-wide upgrades (`Config.Shed`).

## Replacing or adding a model

Put a Model in `ReplicatedStorage.Assets` with the right name and the game uses it. Keep the size close to the old one, because the code reads it. Fronts face -Z. No scripts inside models.

| Prefix | What | Parts the code looks for |
| --- | --- | --- |
| `T_` | Turrets, such as `T_CARROT` | child models `head` (turns to aim) and `base` |
| `TR_` | Rare turrets, such as `TR_CARROT` | same as `T_` |
| `W_` | Weapons, such as `W_POPPER` | none; barrel points to -Z |
| `Z_`, `NPC_` | Zombies, townsfolk | child models `head`, `torso`, `left arm`, `right arm`, `left leg`, `right leg` |
| `C_`, `F_` | Crops, wild plants | none |
| `D_` | Decorations and furniture | none; wall pieces have their back to +Z |
| `H_` | House pieces: door, window, chimney, dormer, porch post, ivy, lantern | none; `Builder` puts them on every building, so run `BuildMap` to see changes |
| `N_`, `P_`, `HT_` | Nature, props, Heart Tree pieces | none; run `BuildMap` to see changes |

A brand new turret, weapon or decoration also needs an entry in `Config`.

The turrets, weapons, trees and house pieces came from Blender GLB files. Studio's importer turns those to face +Z and drops their pivots, so each one was turned to face -Z and given its pivot back: turrets at the stem, weapons at the grip, house pieces where they touch the wall. The attribute `KeepPivot` tells the code to trust that pivot. A replacement needs the same.

Interface pictures are listed by id in `Kit.images`. Remove one and the drawn version comes back.

## Testing notes

- An invisible wall in the planter (`Keepout`) keeps players off the Heart Tree. Zombies ignore it.
- Studio sometimes shows a black 3D view while the game runs fine. Saving, closing and reopening the place usually fixes it.
- Sleep in a bed or the shed's cot to skip to night. The Hacks button (Studio only) gives coins and every weapon.
- `G` draws or puts away a weapon in the day. It is always out at night.
- Lines starting with `ContentId` in the Studio console are harmless.
- Simulated mouse clicks in Studio ignore the 58 pixel top bar, so subtract 58 from a screenshot's y.
- Not tested yet: multiplayer, phones and gamepads, saved progress (needs a published game), running `BuildMap` or `BuildTerrain` again.
