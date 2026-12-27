# Working on this game together

Farm by day, fight zombies in first person by night, protect the Heart Tree. The game is `farm to survive.rbxl`.

## Who does what

| Area | Owner |
| --- | --- |
| Code, game systems, map layout | Claude |
| Look and design of turrets and weapons, other assets, the town | ChatGPT / Codex |
| Playtesting and bug fixes | ChatGPT / Codex |

The project owner's word beats this table.

The setting is post-apocalyptic by day, not fantasy: dust, wrecks, ruins, dead trees. The glowing Heart Tree is the one bright thing in it. A story in chapters leads players through the ruins.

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

**`BuildMap` deletes and rebuilds the map, and `BuildTerrain` resculpts the land.** Anything placed by hand in the generated map is lost when they run again, except `Map.MeadowArt` and `Map.Orchard` (the town art), which `BuildMap` puts back. `BuildMap` was last run on a spare copy on 2026-12-27 and brought back all the Ashfall models and chests. `BuildTerrain` was changed for the post-apocalyptic look but has not been run since. Save a copy of the place before running either.

`Sites` builds the ruined places outside the farm and town (see below). `Ruins` makes the cracked roads, wrecks, ruined houses, towers, the workshop's furniture and the faded colors. `Ruins.build()` can be run alone: it only replaces `Farm.Roads` and `Map.Wasteland`, then runs `Sites`.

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

Reloads move the gun's own pieces. The models are one mesh each, so `ReplicatedStorage.Shared.GunParts` cuts out the magazine, slide, pump or drum when the game starts (cut meshes can't be saved in the place file). If you replace a `W_` model, either:

- supply it as separate parts named `body`, `mag`, `slide`, `pump`, `drum` and `round1` to `round6` (whichever that gun has), and add `At` (the piece's middle, from the grip) and `Box` (its size) as Vector3 attributes, then remove its rule from `GunParts`, or
- keep its pieces unjoined in the one mesh, and check that the gun's rule in `GunParts` still finds them.

If a gun can't be cut, it stays in one piece and the game still works.

The arms are copies of the player's own character (`ownArms` in `Client.Night`), with its skin and shirt, so there is no separate hand model. The axe is held upright by its handle. Its three blows go right to left, left to right, then overhead.

## Ashfall models

- All 38 models are in `Assets`, facing -Z with their pivot at the base (`KeepPivot`). Those with the `Ashfall` attribute keep their own colors: `Ruins.age` skips them.
- `Ruins.asset` places one. `Ruins.car` picks the wreck model from the wreck's name and keeps the `Wreck` attribute, which makes it strippable. `Ruins.road` and `Ruins.town` lay the roads, sidewalks and town paving over a smooth unseen bed.
- `Builder.front` puts an `MT_` storefront on a building and boards up windows it half covers.
- The old townsfolk and the earlier town paving are kept in `ServerStorage.ReplacedArt`. The game doesn't use them.

## Ruined places

`ServerStorage.Tools.Sites` builds Ashfall City (with Skyline Tower, which can be climbed), Flight 209, Camp Halden, Sunny Acres Funfair, Last Stop Fuel, Northline Freight Yard, the Radio Mast, the Starlite Drive-In, Mercy Field Hospital, the Hollow Twin and more broken skyscrapers. `Sites.build()` can be run alone: it only replaces `Map.Sites` and the chests named `Site...`, and clears trees inside the places. Names, positions and sizes are in `Places.Points`, and the chest rewards are in the `loot` list in `Server.Farm`. The game shows a place's name the first time a player walks in.

## Crates, looks, quests and the shop

- `Shared.Loot` holds the three crates, their odds, what is inside, the looks, the daily gifts and the shop packs. **The odds on screen and the server's roll read the same table.** Keep it that way: never show one number and roll another, and if anything ever changes a player's odds, show the changed odds. Each crate's odds are whole numbers out of 100,000 and must add up to it. 5 million simulated openings per crate matched on 2026-12-27.
- Crates are earned by playing (nights, bosses, jobs, story, clearing ruins). Don't sell crates, coins or luck for Robux, and add no betting, fake countdowns or penalties for missed days.
- `Client.Rewards` has the opening animation and the Quests (J), Crates (K), Looks and Shop (L) menus. `Server.Rewards` rolls, pays and saves. `Shared.Flair` paints weapon wraps and builds auras and crates.
- Shop packs are game passes that give looks only, plus a few items in the starter pack. Every `pass` in `Loot.Shop` is 0 until the game is published and the passes exist. While it is 0, players see "Coming soon", and Studio shows "Try (Studio)", which doesn't save.
- `Shared.Quests` holds the story chapters, the daily jobs and the notes found in the ruins. `Server.Data.note` is how the game reports progress to them.
- `Server.Roam` puts zombies in the ruined places by day. `Config.Ruins` sets how many for danger 1 to 3, and `Places.Points` gives each place its danger.
- `Config.Events` are the special nights (blood moon, fog, stampede, gilded), picked at dawn from day 3. Boss nights are every fifth.
- Any part with the tag `Rainbow` cycles through every color.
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
| `AC_`, `LS_`, `WR_`, `RD_`, `PR_` | Ashfall towers, fuel stop, wrecks, road and paving tiles, wasteland props | one part named `Look`; run `Ruins.build()` to see changes |
| `MT_` | Ashfall storefronts for the six Mossbrook buildings | one part named `Look`, with an open doorway; `Builder.front` fits it |
| `CR_` | Loot crates: COMMON, UNCOMMON, RARE, EPIC, LEGENDARY (and KEY, not used yet) | child model `lid` with its pivot on the hinge; glowing parts have `glow` in their name |
| `N_`, `P_`, `HT_` | Nature, props, Heart Tree pieces | none; run `BuildMap` to see changes |

A brand new turret, weapon or decoration also needs an entry in `Config`.

The turrets, weapons, trees and house pieces came from Blender GLB files. Studio's importer turns those to face +Z and drops their pivots, so each one was turned to face -Z and given its pivot back: turrets at the stem, weapons at the grip, house pieces where they touch the wall. The attribute `KeepPivot` tells the code to trust that pivot. A replacement needs the same.

Interface pictures are listed by id in `Kit.images`. Remove one and the drawn version comes back.

## Testing notes

- An invisible wall in the planter (`Keepout`) keeps players off the Heart Tree. Zombies ignore it.
- Studio sometimes shows a black 3D view while the game runs fine. Saving, closing and reopening the place usually fixes it.
- Sleep in a bed or the shed's cot to skip to night. The Hacks button (Studio only) gives coins, every weapon, 50 of each crate and 20,000 petals. The same panel has Fly (`Z`) and Speed (`C`), also Studio only, in `OrchardStudioTest`.
- `G` draws or puts away a weapon in the day. It is always out at night.
- Lines starting with `ContentId` in the Studio console are harmless.
- Simulated mouse clicks in Studio ignore the 58 pixel top bar, so subtract 58 from a screenshot's y.
- Not tested yet: multiplayer, phones and gamepads, saved progress and real purchases (both need a published game), running `BuildTerrain` again.
