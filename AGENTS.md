# Working on this game together

Farm by day, fight zombies in first person by night, protect the Heart Tree. The game is `farm to survive.rbxl`.

## Who does what

| Area | Owner |
| --- | --- |
| Code, game systems, map layout | Claude |
| Look and design of turrets and weapons, other assets | ChatGPT / Codex |
| Playtesting and bug fixes | ChatGPT / Codex |

The project owner's word beats this table.

For now (from 2026-12-26) the owner has asked Claude to improve all assets first, turrets and weapons included, using ForgeGUI. ChatGPT / Codex start after that.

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
- `ReplicatedStorage.Assets`: every model, found by name.
- `ServerScriptService.Server`: `Main` (day and night), `Farm` (crops, decorations, house), `Town` (shops, friendship), `Zombies`, `Turrets`, `Combat`.
- `StarterPlayerScripts.Client`: `Day`, `Night` (first person weapon), `Puppets` (animates zombies and townsfolk), `Hud`, `Menus`, `Fx`, `Kit` (shared helpers, and the wood and parchment interface pieces: `board`, `button`, `key`, `coin`).
- `ServerStorage.Tools`: editor scripts that generate the world. They never run in the game.

**`BuildMap` deletes and rebuilds the map, and `BuildTerrain` resculpts the land.** Anything placed by hand in the generated map is lost when they run again, so add permanent map pieces to those scripts.

## Replacing or adding a model

Put a Model in `ReplicatedStorage.Assets` with the right name and the game uses it. Keep the size close to the old one, because the code reads it. Fronts face -Z. No scripts inside models.

| Prefix | What | Parts the code looks for |
| --- | --- | --- |
| `T_` | Turrets, such as `T_CARROT` | child models `head` (turns to aim) and `base` |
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

- The Dusk Bell near the player's house skips to night.
- `G` draws or puts away a weapon in the day. It is always out at night.
- Lines starting with `ContentId` in the Studio console are harmless.
- Simulated mouse clicks in Studio ignore the 58 pixel top bar, so subtract 58 from a screenshot's y.
- Not tested yet: multiplayer, phones and gamepads, saved progress (needs a published game), most of the bigger guns.
