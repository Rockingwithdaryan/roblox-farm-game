## Checkpoint, 2027-01-02 (Claude)

**Read `ROADMAP.md` first: it says where the work stopped and what comes next.** The place saved on Roblox is version 304 or later, and `src/` matches it. `ROADMAP.md` says what in it is tested. **Do not publish versions 167 to 171 (the depot does not start in them), 182, 185, 283 285 to 287, 289, 290, 292, 293, 295 to 297, 299 or 301 to 303 (test scripts in them).** `farm to survive.rbxl` in this repo is older until the owner downloads a copy.

# Working on this game together

**Unfinished work and the next steps are in `CODEX-GUIDE.md`.**

Farm by day, fight zombies in first person by night, protect the Heart Tree. The game is `farm to survive.rbxl`.

## Who does what

| Area | Owner |
| --- | --- |
| Code, game systems, map layout | Claude |
| Look of the town, playtesting and bug fixes | Claude, since 2026-12-27 |
| Models for turrets, weapons and other assets | ChatGPT / Codex |

The project owner's word beats this table.

The setting is post-apocalyptic by day, not fantasy: dust, wrecks, ruins, dead trees. The glowing Heart Tree is the one bright thing in it. A story in chapters leads players through the ruins.

## The one rule that prevents lost work

A `.rbxl` file cannot be merged. If two copies are edited at once, one of them is lost. So only one of us edits at a time:

1. Open the place from Roblox (`farm to survive`, Team Create). Since the crate weapons were imported, the copy on Roblox is the newest one and `farm to survive.rbxl` is a downloaded copy of it. Check that nobody else has unsaved changes.
2. Make the change in Edit mode. Changes made during a playtest disappear when it stops.
3. Playtest, then save in Studio. Saving does not publish. Don't publish the game. Then use File > Download a Copy over `farm to survive.rbxl`.
4. Run `python tools/export_scripts.py` (Windows 11). It copies every script out of the saved place into `src/`.
5. Commit the `.rbxl` and `src/` together, say what changed, and push before the other one starts.

`src/` is a readable copy only. Editing a file there does **not** change the game; edit the script in Studio.

## Where things are

- `ReplicatedStorage.Shared.Config`: every number (prices, damage, ranges, crop times). Balance changes go here.
- `ReplicatedStorage.Shared.Places`: position and size of every building. `Npcs`: townsfolk and their lines.
- `ReplicatedStorage.Shared.TurretLook`: builds the model for a turret id, and adds the glow for rare ones.
- `ReplicatedStorage.Assets`: every model, found by name.
- `ServerScriptService.Server`: `Main` (day and night), `Farm` (crops, the house), `Town` (shops, friendship), `Zombies`, `Turrets`, `Combat`.
- `StarterPlayerScripts.Client`: `Day`, `Night` (first person weapon), `Puppets` (animates zombies and townsfolk), `Hud`, `Menus`, `Fx`, `Kit` (shared helpers, and the wood and parchment interface pieces: `board`, `button`, `key`, `coin`).
- `ServerStorage.Tools`: editor scripts that generate the world. They never run in the game.

**`BuildMap` deletes and rebuilds the map, and `BuildTerrain` resculpts the land.** Anything placed by hand in the generated map is lost when they run again, except `Map.MeadowArt` and `Map.Orchard` (the town art), which `BuildMap` puts back. `BuildMap` was last run on a spare copy on 2026-12-27 and brought back all the Ashfall models and chests. `BuildTerrain` was changed for the post-apocalyptic look but has not been run since. Save a copy of the place before running either.

`Sites` builds the ruined places outside the farm and town (see below). `Ruins` makes the cracked roads, wrecks, ruined houses, towers, the workshop's furniture and the faded colors. `Ruins.build()` can be run alone: it only replaces `Farm.Roads` and `Map.Wasteland`, then runs `Sites`.

## Turrets come first (2026-12-28, on the owner's wish)

- Nothing is placed with one click. `Client.Day` keeps a see-through copy at `placing.spot` until "Place it" (or E) is pressed. On a phone the copy can be dragged. The bar under it says why a spot doesn't fit. Moving a turret and placing decorations work the same way.
- `C.TurretSize` makes every turret model bigger (`TurretLook.make`), and `C.TurretSpacing` keeps them apart.
- Every turret marks its own damage (`t.by`) and keeps tonight's work in `t.work`, which the morning report reads. New turret attacks must pass `t.by` to `Z.damage`, use `slowed(t, z)` after slowing and `mend(t, n)` for healing.
- Turret kills pay everyone `C.TurretPay` of a zombie's coins and count in the night report. `turret`, `turretup` and `turretkill` are daily jobs. New jobs go at the end of `Q.Jobs`, because saves remember a job by its place.
- Bram only upgrades weapons. New ones come from the mystery box and crates. Don't sell weapons in a shop again.
- In `Npcs`, `hello` is what someone says the first time they meet a player, and `sells` is their line in the tutorial's "Meet the town" list.

## Changes from a casual player's playtest (2026-12-30, on the owner's wish)

**Where an older section below says something else, this one is right.**

- **Days:** a day lasts 8 minutes. Only sleeping skips it: there is no skip button. Building time is `C.buildTime(day)` (4 minutes on night 1, 2 minutes after that) and `C.BreakTime` is 120 seconds. Everybody goes back to the farm after every night.
- **Tree:** no crops are offered to it. It heals 25% for each night survived, and its upgrades cost more.
- **Turrets:** they can't be moved or turned. "Remove turret" gives back half the cost. The build panel has the tabs Regular and Mixed.
- **Mystery box:** the first spin is free and always Common (`Loot.firstBox`). Players aren't told, on the owner's wish, and no odds are shown for that one spin. Every other spin shows the exact odds.
- **Town:** `ServerStorage.Tools.Stands` builds five shop stands on the square (`Map.Stands`, places in `Places.Stands`). The shopkeepers stand behind them and never move. `Server.Folk` and the five extra townsfolk are gone, and so is the escort event (`evac`). The old buildings are scenery. Pell buys crops (`Farm.Spots.Market` only says who is near enough). Run `Stands.build()` after `BuildMap` or `Settlement`. A model `ST_MARLA`, `ST_BRAM`, `ST_WREN`, `ST_OSRIC`, `ST_PELL` or `ST_SORREL` in `Assets` replaces a stand built from parts. The approved models are in the game.
- **Inventory:** seven tabs (Weapons, Skins, Looks, Crates, Turrets, Seeds, Goods). Skins, auras, finishers and trims are worn here, and the four slots beside the loadout show them. What the player owns comes first.
- **Cauldron:** Crops and Essences are two tabs. `counted()` in `Client.Menus` writes how many a player has in gold.
- **Tutorial:** pages are given to `say` as a list: "Next" on every page, "Got it" on the last. New steps: the walk to the arena, the mystery box, regular turrets and the workshop (`C.Tutorial.Shed`).
- **Screen:** the wave clock with Ready is in the top right corner (`plan` in `Client.Hud`). The compass pushes its marks apart (`spread`) and shows the coming gates in amber. Check PC, iPad and a small phone after any change here.
- Labels that are always on top (`AlwaysOnTop`) and Roblox's prompts don't show in screenshots.

## Second playtest (2026-12-30, on the owner's wish)

- **Practice night 0:** while someone on day 1 has not finished the first lessons, `State.Practice` is true. The day shows as 0, night 0 is one small wave, the tree can't fall below 30%, nothing is lost and the night doesn't count. Then day 1 starts from the morning. `practicing()` in `Server.Main` decides, and `w.zero` in the save says it is over. Veterans never see it.
- **Tutorial arrows:** `Client.Pointer` points at a button, or at a place in the world. (Places are marked by `Pointer.ground` now, see the third playtest.) A button gets a name with `Kit.guide(button, "name")` (tag `Guide_name`), menu rows with `guide = "name"`. Each step in `Client.Intro` says what to point at: the third argument of `untilDone`. New tutorial steps need one.
- **Turret stats:** `Client.TurretCard` shows them when the mouse is on a turret, in the build list or in the arena, and on touch while placing or after a tap. The numbers come from `C.turretStats`.
- **Special turrets:** `Menus.special()` is the page that says how to get each one. It opens from the build panel and the cauldron, and its odds come from the tables that are rolled.
- **Compass:** an event's mark goes when it is finished (`E.Keys`, `finished`). A gate that zombies come through pulses.

## Third playtest (2026-12-31, on the owner's wish)

- `Pointer.ground` marks places in the world, `Pointer.to` only buttons. The lesson's four squares are always the bottom right corner of the first field (`CORNER` in `Client.Intro`), each with an arrow that stands still until the square is done. A green circle shows where a turret goes. The fourth argument of `untilDone` says what to mark.
- Juniper's own Next and "Got it" buttons have no arrow. The line "Press 1, 2, 3 or Q to switch" over the weapons is gone. Don't bring either back.
- A learner's first crops ripen in about 10 seconds (`C.FirstDay.quick`).

## Fourth playtest (2027-01-02, on the owner's wish)

- `C.Horde` and `C.PartyMore` in `Config` set how many zombies come and how weak each one is. Drops (`C.Ammo`, `C.Scrap.zombie`, `C.GildedChance`, `C.PowerDrop`) are per zombie: halve them when the count doubles.
- There is no "Next step" box. Don't bring it back. `goalBox` in `Client.Hud` is only for lists (Juniper's lesson, a ruined place). `Hud.story` gives the one quest line, `R.shown` in `Client.Rewards` is the picked quest.
- `C.lob` is the flight of a thrown cabbage. The server and the screen both read it.
- Players far away are streamed out. The attribute `At` (x, heading, z) on each player says where they are.
- Every `ScrollingFrame` made with `Kit.make` gets its golden bar from `Kit.scroll`.
- A screen shown during a teleport must not use a `UIScale` (`B.travel` in `Client.Lobby`).

## The new screens (2027-01-02, on the owner's wish)

**Where another section speaks of the side buttons, the build panel with tabs, the buttons' places or the quest box, this one is right.**

- Pieces in `Client.Kit`: `Kit.pill` (dark plate), `Kit.line` (thin bar, returns its fill), `Kit.turret` (a mixed turret's real model as a picture), `Kit.zoom()` (how much bigger things are on touch; places on a phone are given in pixels of a 390 high phone times this).
- `fit()` in `Client.Hud` places everything on the screen. `Hud.mid` is the room for the compass, `Hud.low` the height above the seeds.
- `Menus.start` makes the buttons Bag, Map, Radio, Build, Weapon, Shop (depot) and Menu, and `lay()` places them. The small Menu (`Menus.small`, key U, `Inputs.Common.Menu`) holds the rest. `Menus.waiting(name, n)` puts the red count on a tile and on the Menu button.
- `Client.Build` is a tray at the bottom: mixed turrets first, then the eight regular ones. Tapping a standing turret shows Upgrade and Remove.
- Roblox's thumbstick is drawn under the game's screen (`pads` in `Client.Start`), so the tray covers it.

## No decorating, no pausing (2027-01-02, on the owner's wish)

**Where a section below speaks of decorations, house upgrades, Wren's shop or a paused run, this one is right.**

- Decorating, the house upgrades and Wren are gone. Version 298 (commit `c605866`) is the last one with them. The house is a plain building: `Farm.furnish` puts the same few pieces in it at every start, and `Farm.bed` is the bed that skips the day. What a player owned is put aside in `profile.oldDecor`. Nothing reads it.
- A run can't be saved for later. Riding to the depot ends it (`p.run.left`), after a warning. Someone who loses the connection has `C.Rejoin` (10 minutes) to go back.
- Things kept for good are saved within seconds: `Data.soon(plr)`. Call it wherever such a thing changes, or add the request's name to `Data.Keep`.
- The Starter Pack has no decorations any more and Starlit Home is out of the shop list. The owner decides what replaces them.

## Trees and rocks (2026-12-30, on the owner's wish)

- `N_OAK`, `N_ROCK` and the willows are gone for good. Don't bring them back. The old pines (`N_PINE`), dead trees (`N_DEADTREE`) and dry bushes (`N_BUSH`) stay.
- `NA_DEAD_1` to `5`, `NA_PINE_1` to `5`, `NA_ROCK_1` to `7`, `NA_LOG`, `NA_STUMP`, `NA_RUBBLE_1` and `2` are in `Assets`: one part `Look`, pivot on the ground, all sharing one texture. Trees also have an unseen `Trunk`, the only part that blocks players.
- `ServerStorage.Tools.Woods` plants them. `Woods.free` keeps them off roads, water, fields, the arena, the town and the ruined places. `BuildMap` runs `Woods.scatter` last. `Woods.more(workspace.Map.Nature, seed)` adds more to the finished map: use a new seed.

## Ruined buildings, wrecks and army models (2026-12-31)

- `CT_` (buildings), `VW_` (vehicle wrecks), `MO_` and `MV_` (army) in `Assets` are only the look and block nothing. `ServerStorage.Tools.Relics` puts them into `Map.Relics` with unseen boxes that block players, zombies and bullets (`L.Boxes`). Always place them with `L.put` or `L.place`.
- Run `Relics.build()` again after `Sites`, `Outskirts`, `Ruins` or `BuildMap`. It takes away the older towers its own stand in for.
- The world has no electricity (the owner's rule): parts named `lamps_off` stay dark.
- Nothing solid goes within 418 studs of the tree or on the main roads. Zombies come in there.
- **Studio publishes whatever is open.** After telling the owner a version is ready to publish, don't edit the place until they have published.

## Turret kit (2026-12-30, the owner's picks)

**Where the sections below speak of shots, tiers' strengths or turret healing, this one is right.**

- A mix is a **body** (first crop, a passive bonus), a **gun** (second crop, the attack) and an optional **Essence** (one effect). A plain turret has its own crop's gun and half of the body's bonus.
- Numbers: `C.Turrets` (guns, by `mode`), `C.Pass` (bodies), `C.Powers` (Essences), `C.AcidHurt`. Words: `C.Shots`, `C.Bodies`, `C.RareSeeds`. In a turret's row `base` is the body's crop, `pass` how much of its bonus counts, `powers` the Essence.
- Code: `guns` and `strike` in `Server.Turrets`, `shots` and `extras` in `Client.Fx`. Every gun damages through `strike`, so bodies and Essences work with all of them. Essence effects have their own waiting time (`ready`), so fast guns don't get more out of them.
- Turrets never heal or strengthen players or the tree. Slows, acid pools and sunflower bodies don't add up. Bosses and Giants are never pushed far or frozen, only held for a moment by Ironrind.
- Models in `Assets`: `TB_<CROP>` (body: `base`, `head`), `TG_<CROP>` and `TG_PLAIN` (guns), `TE_ESSENCE`, `TU_2` to `TU_5` (upgrades, they add up). All have their pivot on the ground in the middle. `TurretLook` puts them together and sets the attribute `Muzzle`. Their `SurfaceAppearance` color darkens them a little, or the arena's lamps wash them out.
- Special pairs with an Essence, old tiers and Wildbloom keep their own models. The icon pictures still show the older turrets.

## Mixing and building at night (2026-12-29, on the owner's wish)

- Two **different** crops go in the cauldron: the first is the body, the second the shot. The same pair always gives the same turret, shown before paying. There are 56. The server refuses the same crop twice.
- An **Essence** (`rare_<crop>` in the code, never "rare seed" for players) is an optional third ingredient for one more ability. They come from crates, chests, events and seldom a harvest (`C.RareDrop`).
- Ids: `mix_<body>_<shot>_x` and `mix_<body>_<shot>_x<essence>`. Numbers are in `C.Bodies`, `C.Shots`, `C.PumpkinShot`, `C.Mix` and `C.mixCost`; `cross` in `Config` puts them together. In `d.powers` a number is that ability's strength, `true` means the old tier's strength (`has` in `Server.Turrets`).
- Old tiered ids (`mix_corn_chili_4`) are not made at the cauldron any more. They still come from crates, the trader and the lab, so keep them working. There is no wheel.
- A mix with an Essence also has a small shown chance of a Wildbloom plant (`C.wildBonus`, `C.wildLabel`). Show the same odds as are rolled.
- A mixed turret looks like its body and carries two of the crop it shoots (`TurretLook`).
- **Building time:** `State.Building` is true for `C.buildTime(day)` before the first wave and `C.BreakTime` (20 s) between waves. `Z.rest` in `Server.Main` runs it: all `Ready` (button or H) starts the wave, more than half leaves `C.ReadyTime` (15 s). Turrets can be placed, upgraded and removed **at any time but during a wave, by day too** (the owner's wish, 2026-12-31): `C.canBuild` is the same function as `C.calm` (day or building). To ask for the building time at night, use `Kit.night() and not Kit.fighting()`. The build panel opens anywhere, but turrets only stand in the arena. A mixed turret waits in the inventory (`p.items`) until it is placed. It survives a pause or a rejoin and is gone when the run ends.
- On the client `Kit.night()` is the whole night, `Kit.fighting()` only a wave. First person and weapons follow `Kit.armed()`.
- Holding Ctrl in first person frees the mouse and stops firing (`Night.free`).

### Rare turret looks

- `TR_` models are used for rare turrets when one exists for that crop. The tier and power rings are added by the code.
- Five seed pairs bloom into a special turret with any Essence, in either order. They are listed in `Config.Blooms`: Dragonfruit (chili + tomato), Frost Lotus (cabbage + lettuce), Thunder Orchid (corn + chili), Solar Bloom (corn + sunflower) and Void Rose (pumpkin + sunflower).
- Upgraded turrets get armor, side guns and lights bolted on by `TurretLook.gear` (Mk II and Mk III). It measures `head` and `base`, so new models get it too.

## R6 characters (2026-12-31, on the owner's wish)

- Everybody plays the same plain R6 body, `StarterPlayer.StarterCharacter`, never their own avatar. A character designer comes later. Its empty `Animate` script keeps Roblox's own animations out.
- `Client.Body` moves every player's joints on each screen (`Body.pose` works for any R6 rig, so townsfolk can use it later). The feet follow the real speed. There are no animation assets.
- `Client.Allies` lays the arms on a weapon and moves it for aiming, shots, reloads, swings and running, seen from outside. `W.hold` in `Server.Combat` welds the weapon to `Right Arm`.
- Speeds: walking 16, sprint 34, sprint with a weapon 26, aiming 10 (in `Client.Start`).
- First person: `Client.Hands` plays `Client.Motions` for the weapons listed in its `ON`, which is all of them now. `Client.Motions` is generated: change `tools/motion/*.py` (the animation files), run `python tools/motion/export.py tools/motion/zero.txt out.luau` and put the result in the module. `zero.txt` holds where each model's pivot is. Things carried in a reload (shells, cases) are drawn by `showProps` in `Client.Night` from `CARRIED`.
- The look with the face and beanie stays as the temporary one (the owner's wish). Classes with their own looks are only an idea.
- Zombies and bosses keep their own rigs and `Client.Puppets`.

## Ammo (2026-12-31, on the owner's wish)

- Ammo is scarce and there is no refill box. Don't bring it back. Guns are filled at nightfall (and between waves on nights 1 and 2, `C.TopUp`). After that zombies drop it.
- `C.Ammo` has the numbers, `dropAmmo` in `Server.Zombies` leaves the box (`AmmoDrop`), and `W.scavenge` in `Server.Combat` gives a quarter of the gun's spare rounds to the gun in hand, or else the other one. Turret kills drop ammo too. What falls outside the hedge lands inside it.

## Weapons in hand

`Client.Night` moves the gun and both hands with short key tracks. `style` holds each weapon's poses, `makeReload` builds its reload, and `chops` is the axe's three blows. Nobody can fire while running. Right mouse, left trigger or the Aim pad aims.

All 34 weapons have models made for the first person view (2026-12-30). The pivot is the right hand (`KeepPivot`). Attributes, measured from it: `Left` (left hand), `Eye` (where the eye is when aiming through the gun's own sight), `Nose` (end of the barrel). Moving pieces are parts named `mag`, `slide`, `pump`, `drum`, `round1` to `round6`, `bolt`, `lever`, `barrel`, `arrow`, `string1`, `string2`, `blade` or `harpoon`, each with `At` (its middle) and `Box` (its size). `makeReload` moves whichever ones a gun has. `Shared.GunParts` is gone. The 12 crate weapons have the attribute `Ashfall`, so skins don't paint them.

Right click aims, except on crate weapons, where it is an ability with its own waiting time (`Server.Powers`, `Client.PowersFx`, `Client.AltBadge`). Whiteout keeps its scope.

The arms are copies of the player's own character (`ownArms` in `Client.Night`), with its skin and shirt, so there is no separate hand model. The axe is held upright by its handle. Its three blows go right to left, left to right, then overhead.

## Forge GUI models (taken out)

On 2026-12-28 the owner had 68 Forge GUI models put in, then asked for the old models back. The old ones are in `Assets` again and the code is as it was before. The Forge GUI ones are kept in `ServerStorage.ReplacedArt.ForgeGUI` and the game doesn't use them. Don't put any back unless the owner asks. They need code that was removed: commit `231e675` has it, and version 98 of the place has them working.

## Ashfall models

- All 38 models are in `Assets`, facing -Z with their pivot at the base (`KeepPivot`). Those with the `Ashfall` attribute keep their own colors: `Ruins.age` skips them.
- `Ruins.asset` places one. `Ruins.car` picks the wreck model from the wreck's name and keeps the `Wreck` attribute, which makes it strippable. `Ruins.road` and `Ruins.town` lay the roads, sidewalks and town paving over a smooth unseen bed.
- `Builder.front` puts an `MT_` storefront on a building and boards up windows it half covers.
- The old townsfolk and the earlier town paving are kept in `ServerStorage.ReplacedArt`. The game doesn't use them.

## Ruined places

`ServerStorage.Tools.Sites` builds Ashfall City (with Skyline Tower, which can be climbed), Flight 209, Camp Halden, Sunny Acres Funfair, Last Stop Fuel, Northline Freight Yard, the Radio Mast, the Starlite Drive-In, Mercy Field Hospital, the Hollow Twin and more broken skyscrapers. `Sites.build()` can be run alone: it only replaces `Map.Sites` and the chests named `Site...`, and clears trees inside the places. Names, positions and sizes are in `Places.Points`, and the chest rewards are in the `loot` list in `Server.Farm`. The game shows a place's name the first time a player walks in.

`ServerStorage.Tools.Outskirts` builds eight more, all with buildings to walk into: Maple Court, Sundown Motel, SaveMore, Crane Heights, the Marigold (a cargo ship), Checkpoint Nine, Vale Elementary and Orchard Station. `Sites.build()` runs it. To add a place: a function in `Outskirts` or `Sites`, a row in `Places.Points`, a row in `loot` in `Server.Farm` (its number is the chest's `Loot`), and a note in `Shared.Quests`. The tutorial says how many places there are (`Client.Intro`).

## Economy and the first nights (phase 1 of the owner's design guide, 2026-12-28)

- The owner's guide has eight phases. Phase 1 (economy, first nights) is in as numbers only. Phases 2 to 8 wait for playtests: renewable loot in the ruins, morning radio, Heart Tree stages, turret upgrade paths, mixing journal, classes, endgame.
- Crops: carrots take 2 nights, pumpkins 7. Profit for each tile and day is 24 to 36 coins. It was 64 to 139, so a full field of 108 made up to 15,000 coins a day. The mystery box costs 800 and pays 320 for a duplicate.
- `w.byDay = 2` in saves marks the growing times in use. If `days` changes again, raise that number in `Farm.export` and `Farm.import`, so crops in the ground keep how grown they look.
- Night sizes: `C.FirstNights`, `C.FirstWaves`, `C.lanes`, `C.Party` (players). Giants come from night 6, Husks 7, Screamers 8, mini bosses and special nights 4. The full curve is reached on night 14.
- `Server.Ledger` prints `[Playtest]` lines to the server log after each night (F9, Server, for the owner): coins in and out by source, share of damage by turrets and players, damage to the tree, and when things first happen. Pass a source to `Data.coins` and `Data.spend`. Set `C.Track = false` before the game opens to everyone.
- Known and left alone for now: from about night 8, coins from kills outgrow farming.

## One run at a time (2026-12-29, on the owner's wish)

- The game is a roguelike: every bus ride starts a new run and there are no farm saves. `Server.Run` decides what is kept. Older sections below that speak of saved farms, field prices (1,200, 3,000 and 6,000) or growing times are out of date where they differ from `ROADMAP.md` and `Config`.
- Kept: looks, crates, petals, friendships, story, tutorial, best night, legendary and mythic weapons, rare turrets (`C.keptWeapon`, `C.keptTurret`, `C.keptItem`). One weapon and one rare turret are picked in the depot (`Menus.nextRun`). They are not handed over: the weapon is bought from Bram and the turret built at the cauldron during the run (`C.Unlock`, `C.unlockWeapon`, `C.unlockTurret`, `p.run.weapon`, `p.run.turret`).
- Never delete `profile.old`, and never show players how much stronger the zombies are.

## Fields, the tree and game over (2026-12-29, on the owner's wish)

- Four fields of 36 plots, `C.Fields`. A new farm has the first, the others are bought at their signs (1,200, 3,000 and 6,000 coins). Farms saved before this keep all their old plots: `w.rows` is 9 for them and `C.fieldRows()` reads it.
- The tree has `C.Tree.baseHP` 2,500. If it dies the game is over: `Data.fallen` starts the host's farm over (land, crops, turrets, tree, workshop, day, coins, materials) and everyone goes to the depot. Weapons and their levels, looks, crates, decorations, friendships, story and stashes stay. Friends on the farm lose nothing of their own.
- Going down costs 2% of a player's coins, at most 50 (`C.DownPenalty`, `C.DownPenaltyMax`).

## Searching (phase 2 of the owner's design guide, 2026-12-29)

- `Shared.Scav` holds every kind of thing to search, its loot, time and how many mornings until it refills. `Server.Scavenge` rolls and pays, `Client.Scavenge` draws the sparkle, the shake and the open lid. Loot is personal and saved (`profile.hunt`). Puzzles belong to the farm (`world.solved`).
- `ServerStorage.Tools.Scavenge` places everything into `Map.Scav`. `build()` replaces only that folder. **Run it again after `Sites`, `Outskirts` or `BuildMap`.** To change what a place holds, edit its row in `FILL`. `room(...)` makes a locked room, and things put after it can't be searched until its puzzle is solved.
- All 18 ruined places have things to search. Last Stop Fuel, Mercy Field Hospital and Ashfall City were placed by hand; for the other 15 the tool finds the spots itself (`FILL` lists what goes where, `find` needs a wall behind, room in front, a walkable path from outside, and distance from wrecks and chests). Six have a locked room, set in `S.Puzzles` by `how`: repair (fuel, ship), switches (hospital, camp) or key (city, school).
- All places together pay about 520 coins a day, so farming (900 to 1,300 from one field) stays ahead.
- A model named `SC_<KIND>` in `Assets` replaces the stand-in of that kind on the next `build()`. The list is in `CODEX-GUIDE.md`.
- There is no healing item, so medical cabinets give Bandages: full health and 20 more until morning.
- `Server.Ledger` also counts searches, puzzles, time in each place and daytime knockouts.
- Roblox's prompts don't show in screenshots. With Studio minimized, prompts stop reacting to test scripts.

## The living world: radio, events, weather (phase 3 of the owner's design guide, 2026-12-29)

- `Shared.Events` lists everything the morning radio can say: rarities (whole numbers that add up to 100), the 12 daytime events, the weather and the market news. `Server.Events` rolls and runs them. Special nights are still `Config.Events`. **The radio must warn of a hard night that same morning.**
- To add a daytime event: a row in `E.Day`, its name in `E.DayOrder`, and `kinds.<name>` in `Server.Events` with `where` and `begin`. Pay through `claim`, so nobody is paid twice, also after visiting another farm (`profile.evt`, `profile.evtOld`). Keep its state in `live.today`, which is saved with the day.
- Rules in the roll: nothing on day 1, no event twice in a row, one event a day, and never two `hard` things together or on a boss night.
- `Client.Radio` is the notice, the radio page (Y, or the radio on the farmhouse porch), the trader page and the pack-up question. `Client.EventFx` draws the plane, the smoke and glints. `Client.Weather` draws the weather. `Client.Life` is the wildlife, tumbleweeds and the sound of each place. `Roam` sets the scenes of zombies in the ruins.
- Models named `EV_` (events) and `LF_` (wildlife) in `Assets` replace the stand-ins. Blender versions are made but the owner has not approved or imported them yet. Until then the code uses simple shapes.
- The Hacks panel has "Events and weather", which starts any of them (Studio only).

- **Test the depot too, not only the farm.** `Client.Start` runs in both. Anything it starts that waits for a farm-only object (`workspace.Event`, `workspace.Radio`) must do so in its own thread, or the title screen, the inventory and the bus never start.
- A controller used in another game on the same PC reaches Studio and opens menus or presses the Hacks buttons during a test. D-pad up is the inventory, so "I was pressed" in the log can also be a controller.

## Saving

- A farm is saved in the middle of the day with its hour, event, order, wrecks and cleared ruins, and goes on from there. Leaving during a night saves it as that night: it starts again at wave one with the tree as hurt as it was, and a boss already beaten pays nothing the second time (`Z.paid`, `Z.repeated`).
- `Data.held` and `Data.frozen` stop a player from buying or earning while they travel, while they wait for the host, and after the host has left. `world()` in `Main` returns nothing until `started`, so the old save stays as it was. Keep these checks when you change joining or leaving.
- Turrets remember who placed them and go back to that player. Daily jobs belong to the player's own mornings (`profile.dawns`), not to the farm's day number.

## Chests in the ruins (2026-12-28)

- All 32 are the Field Caches models, `CC_` in `Assets` (`CC_ORCHARD`, `CC_LASTSTOP`, `CC_HALDEN`, `CC_NORTHLINE`, `CC_FOUNDERS`). `Shared.Caches` says which chest gets which look, holds the lid and latch timing, and `Caches.make` builds one. `Client.Caches` opens them on each player's own screen, with the dust and the sound.
- Missing: `CC_SWITCHYARD` was never imported, so its three chests (SiteRadio, SiteCity, SiteWestTower) use the Halden look. The six WAV files are not uploaded, so built-in sounds stand in. Put the sound ids in `Caches.Sounds`.
- Several chests were moved by hand so the lid has room (SiteCrash, SiteSuburb, SiteWestClinic, SiteFuel, SiteRadio, Chest4). Running `Sites`, `Outskirts` or `BuildMap` puts them back in the old spots.
- Letters lean on a small box beside the chest (`letterStand` in `Server.Rewards`).
- There is no turret workbench. Players press B. The arrival plaza has muted colors and mostly dead bulbs, on the owner's wish.
- Pistols are held at the grip (`buildView` in `Client.Night`). Very light skin is drawn a little darker on the first person arms (`soft`), because it glowed at night.

## The town, and the owner's building models

- `ServerStorage.Tools.Settlement` gives Mossbrook, Reedwater and the farm buildings their look: brick and concrete shops with things on the roof, homes, the rain tower square, paving, and the container gate. `Settlement.build()` redoes all of it, including `Farm.House` and `ServerStorage.HouseLevels`. `BuildMap` runs it last, and `Ruins.build()` takes the paving from it. Those two have not been run since that was added.
- The owner's buildings (`ServerStorage.Imports`) are solid shells. `ServerStorage.Tools.Shells` cut them into plain parts (`ServerStorage.Shells`) so they have doorways, windows and rooms. `Shells.place` puts one down furnished and `Shells.tower` builds the high-rise with stairs to every floor.
- `Builder` walls take `modern` for brick, concrete, render and siding.

## Blood

`Glow.blood` and `Glow.pool` in `Client.Glow`. `Client.Puppets` calls them when a zombie loses health, so every weapon and turret draws it. Players can turn it off in Quests, Settings. Roblox's content questionnaire asks about blood, so answer it to match before publishing.

## Wildbloom plants

Eight turrets, `Config.Wild`, ids `mix_wild_<name>_1`. Mixing two Essences can also give one: 0.4% for each legendary and 0.1% for each mythic, shown at the cauldron and rolled from the same table. Their attacks are `wildAttack` in `Server.Turrets` and `on.Wild` in `Client.Fx`.

## Crates, looks, quests and the shop

- `Shared.Loot` holds the three crates, their odds, what is inside, the looks, the daily gifts and the shop packs. **The odds on screen and the server's roll read the same table.** Keep it that way: never show one number and roll another, and if anything ever changes a player's odds, show the changed odds. Each crate's odds are whole numbers out of 100,000 and must add up to it. 5 million simulated openings per crate matched on 2026-12-27.
- Crates are earned by playing (nights, bosses, jobs, story, clearing ruins). Don't sell crates, coins or luck for Robux, and add no betting, fake countdowns or penalties for missed days.
- `Client.Rewards` has the opening animation and the Quests (J), Crates (K), Looks and Shop (L) menus. `Server.Rewards` rolls, pays and saves. `Shared.Flair` paints weapon wraps and builds auras and crates.
- Shop packs are game passes that give looks only, plus a few items in the starter pack. Every `pass` in `Loot.Shop` is 0 until the game is published and the passes exist. While it is 0, players see "Coming soon", and Studio shows "Try (Studio)", which doesn't save.
- `Shared.Quests` holds the story chapters, the daily jobs and the notes found in the ruins. `Server.Data.note` is how the game reports progress to them.
- `Server.Roam` puts zombies in the ruined places by day. `Config.Ruins` sets how many for danger 1 to 3, and `Places.Points` gives each place its danger.
- `Config.Events` are the special nights (blood moon, fog, stampede, gilded), picked at dawn from day 4 (`C.EventFrom`). Boss nights are every fifth.
- Any part with the tag `Rainbow` cycles through every color.

## Days, watering and signs (from a playtest, 2026-12-28)

- Night starts at `C.DuskHour` (9 PM), with warnings at `C.WarnHour` and `C.LastWarnHour`. Sleeping asks first, and is off during the tutorial.
- Crops grow overnight: `days` in `C.Crops` is how many watered nights each needs. While a player is learning on day 1 they ripen in about a minute.
- There is no watering can (removed on the owner's wish). A blue drop shows over a thirsty crop: one press on the drop or the crop waters it for the day, and holding and sweeping does a row (`thirstyPlot` and `plotAt` in `Client.Day`).
- `Client.Spots` puts the floating labels over places, gates and power-ups. The map streams, so it must never wait for a part.
- `Hud.got` is the big card for new things (crates, stashes, Essences, weapons, quests). `Hud.nextWave` lists the coming zombies, `Hud.treeAlarm` warns of attacks on the tree, `Hud.chores` is the to-do list inside a ruined place.
- `ServerStorage.Tools.Guideposts` builds the town, selling and farmland signs. Run it again after `BuildMap`, `Homestead` or `Settlement`.
- The first build's zombies (runner, spitter, king) are in `ServerStorage.ReplacedArt.FirstBuildZombies`. The Harvest King and the Rootbound Warden are now `Z_HARVEST` and `Z_ROOTBOUND`, made from `Z_GIANT` and other game models.

## Multiplayer, crates and the ruins (from a PC and iPad playtest, 2026-12-29)

- Other players' weapons: `W.hold` in `Server.Combat` welds the gun to the hand (a `Weld`, not a `WeldConstraint`, which drifts apart on other screens), and `Client.Allies` poses both arms: aim, recoil, reload, melee swing, running (see "R6 characters"). The look angle travels over `Net.Aim` as the attribute `Aim`; reloads are `ReloadFor` and `ReloadAt`.
- To test two players in Studio: `StudioTestService:ExecuteMultiplayerTestAsync(2, "x")` from the command bar, `EndTest("done")` on the server.
- A dropped crate goes to every player when one touches it, and after 20 seconds (`WAITS` in `Server.Rewards`) if nobody does. Survivor stashes are still opened by each player.
- `calls.openAll` opens crates with the same roll as one crate.
- Ruins: `C.Ruins` has the counts, health and damage. A zombie that is shot hunts the player (`Z.hunt`), and so do those near it. The root attribute `Ruin` gives the red outline in `Client.Puppets`.
- Bosses have projectile attacks: `sig.Volley`, `sig.Salvo` and `sig.Spiral` in `Server.Titans`. `C.Rage` is how much faster an angry boss is, `C.LairHP` how much tougher in its lair.
- Gates: hold E, one plank every `C.PlankTime`. The prompt is at chest height inside the gate. Bullets ignore the night barrier and the gate blockers (`ghosts` in `Client.Night`).
- The workshop costs scrap only. Ability words are colored by `C.tone`, `C.toned` and `C.bonuses`.
- Tablets: `Kit.tall()` makes the screen pieces bigger on nearly square touch screens, and menus grow with `Menus.room`. Roblox's thumbstick and jump button are hidden while a menu is open.

## Keys, the quest box and the bow (2026-12-28)

- The I key reaches the game by more than one route (`Menus.start`), so one press arrives twice. `bagAt` is set again **after** the page is drawn. Before that, a slow draw outlasted the wait and the second arrival closed the inventory at once. In Studio each arrival prints "I was pressed" with what was open. `Client.Bag` draws the first eight cards at once and the rest over the next frames.
- The quest box folds into a square (`squeeze` in `Client.Hud`). A red dot shows when the quest changed while it was folded. On touch screens it folds by itself.
- `W_SUNFALL` is made of the parts `body`, `arrow`, `string1` (upper) and `string2` (lower). `bowstring` in `Client.Night` draws the string, takes the next arrow from behind the shoulder and puts it on the string. Keep those names if the bow is replaced. The one-piece bow is in `ServerStorage.ReplacedArt`.
- The Studio hacks panel stands left of the side buttons, so it no longer covers them.

## The start of the game

- First-time players can't skip the tutorial. Skip shows only in Studio and on a replay.

- Players spawn on the arrival plaza on the farm, between the house and the shed. `ServerStorage.Tools.Arrival` builds it (`Map.Arrival`, the spawn, the signs, the prize stands and the town's crop market). Running it alone replaces only those.
- `Client.Intro` is the title screen (in the depot) and Juniper's tutorial: plant, water, harvest and keep the crops on day 1, then at 9 PM mix and place the first turret and fight a scripted first wave from the east gate, then sell and look around on day 2. Players who finished it get the same first wave without the lesson. "How to play" in the Quests menu replays it. The step reached is saved in the profile as `tutorial` (99 is finished) and the gifts for each step are in `Config.Tutorial`; the server gives each once.
- Day 1 waits for the first player to press Play, starts at `Config.FirstDay.hour`, grows crops faster, and waits (ten minutes at most) until each learner has pressed "I'm ready".
- `Config.StartCoins`, `Config.FirstNights` (zombie strength) and `Config.FirstNightsTree` (damage to the tree) keep the start gentle. Ammo is topped up between waves on those nights.
- The town market pays `Config.MarketBonus` more than the bin on the farm.

## The depot (lobby), groups and the night barrier

- Everyone arrives in the Last Light Depot, not on the farm. It is the same place file: public servers run the depot (`Server.Lobby`), reserved servers run a farm (`Server.Travel` decides and teleports). Step on a bay, or press Play Now, to form a group of 1 to 4. "Back to the depot" is in Quests on the farm.
- `ServerStorage.Tools.Depot` builds the hall into `ServerStorage.Depot`; `LB_` models are its furniture. The Robux shop only opens there. `Client.Lobby` is the group panel and travel screen.
- `Config.Lobby.studio` is where a Studio test starts: `"Lobby"`, or `"Farm"` to skip the depot while testing. **Leave it on `"Lobby"` when saving.**
- In Studio the ride really teleports: the test restarts as a farm server after about 15 seconds, from the last version **saved** to Roblox. Save before testing the ride.
- `Server.Barrier` and `Client.Barrier` shut players inside the arena from dusk to dawn. Zombies pass. Everyone is taken there at nightfall. `ServerStorage.Tools.Posts` places the posts (`Farm.BarrierPosts`).
- Not tested yet: more than one player in a group, friends only with real friends, and saves carried between published servers.

## Crate weapons

- Twelve weapons come from crates (and, very rarely, the mystery box). They are the relic entries in `Config`, with their odds in `Shared.Loot`. They go in the same loadout slots as every other weapon.
- Their special attacks are in `Server.Combat`, drawn by `Client.Fx`.
- The crate on screen stays the one that was opened, whatever rarity comes out.
- `Shared.EffectArt` lists the effect pictures, `Client.Glow` draws with them (blasts, shocks, rays, cards), and `Client.ArcanaFx` is each crate weapon's own show. `FX_` models are the harpoon, phoenix, bees, crescent and sawblade.

## The farm and the arena

- Two areas. The **arena** is the ring around the Heart Tree (`C.inArena`), with the four gates, the planter, the ammo and the mystery box. The **farm** (`C.Yard`, `C.inYard`) lies northeast of it, through the arch: fields, house, shed, cauldron and spawn plaza. `ServerStorage.Tools.Homestead` builds the farm.
- `Server.Main` moves everyone: to the arena at nightfall (`gather(false)`), back to the farm at dawn (`gather(true)`). Players can walk between them all day.
- Turrets can only stand in the arena (`C.canPlace`).
- There is no altar. Crops and the Sunburst are given at the tree's planter (`Farm.Spots.Tree` to `Tree4`).

## Loadout, inventory and guns

- A player carries one melee weapon and two primary weapons (`profile.kit = { melee, one, two }`). The rules are `C.Slots`, `C.fits`, `C.arsenal` and `C.firstKit` in `Config`; the server checks every change. The loadout changes by day only, except for a weapon just taken from the mystery box (E takes it in hand, F sends it to the inventory). Older saves get their first loadout from the best guns they own, and nothing owned is lost.
- `Client.Bag` is the inventory (I): tabs, filters, sorting (and its direction), search, a detail panel that compares a gun with the one carried, "New" marks, a "Not found" list that says where each weapon comes from, and the loadout strip. A double click equips, plants or builds. The CLASS slot is a placeholder. Classes are not built yet, on the owner's wish.
- To add a gun: a `W_` model, an entry in `Config` (with `class` and rarity), a row in `Loot.Box` and a style in `Client.Night` (pistol, rifle, bolt, cylinder, lever, break and so on).
- `SCOPED` in `Client.Night` lists the rifles that aim through a scope picture. T (or the right pad button) looks the weapon over.
- Weapon skins are material variants named `Wrap_...` in `MaterialService`, listed in `Shared.Loot` and put on by `Shared.Flair`.

## Map, compass and build mode

- `Client.Atlas` is the map (M). It is a picture of the world in four tiles, `Places.Map`, with marks drawn over it from `Places.Points` and `Places.Map.marks`, so a new place shows up by itself. If the land changes, the picture has to be taken again: from straight above, `Places.Map.size` studs across, centered on the tree. A tracked place is `Atlas.pin`.
- `Client.Compass` is the strip under the tree's bar. By day it shows the tracked place and the story's next stop, by night the four gates, with those under attack in red.
- `Client.Build` is build mode (B, by day): the panel on the left, placing, moving, upgrading and packing up, and the view from above. The server side is `T.manage` in `Server.Turrets`. In build mode the number keys pick turrets.
- Keys are InputActions in `ReplicatedStorage.Inputs`.

## How the nights get harder

- `C.hpScale`, `C.hurtScale` and `C.payScale` grow with the day, and from some nights on part of the zombies are hardened (`C.hardChance`, `C.Hardened`): tougher, glowing red, better paid. `C.threat(day)` words it for the banner at dusk.
- Zombies and bosses never attack turrets or crops, on the owner's wish. They go for players and the tree, and Giants only for the tree. Turrets have no health and need no repair. Only the gates are repaired.
- To keep up, turrets go to Mk V, weapons to +6, the tree to level 7, and there are two more health tonics and more workshop levels.

## Mini bosses

- Jackknuckle, Belladonna, the Wreckmaster, Dead Air and Kiln. Numbers are in `C.Zombies`, `C.MiniOrder`, `C.mini` (which night and wave) and `C.Lairs` (where each one walks by day).
- Each boss, the two night bosses included, lists its attacks as `moves = { { name, reach, onlyWhenAngry } }` in `C.Zombies` and uses them in turn. An attack is a function in `Server.Titans` (`sig`), drawn by `Client.TitanFx`. At half health a boss gets angry: faster, and with one attack more.
- `Client.BossMoves` poses any model with a head, torso, two arms and two legs by math, so a replaced boss model keeps its newer attacks. The baked clips below fit only the first models.
- `Server.Titans` runs their attacks and their homes. Every attack is drawn on the ground first and leaves a way out, gets worse at half health, and is followed by a moment when the boss takes more damage and can be staggered. `Client.TitanFx` draws it.
- Their animations are `Shared.BossTracks`, baked from the clips in `ServerStorage.RBX_ANIMSAVES` (keep those), and played by `titanPose` in `Client.Puppets`.
- Beaten, one gives everyone near it 2 Sunstones and drops a crate. By day it is back the next morning.
- Hacks panel: "Next mini boss" (N) brings them one after another, by day.

## The guide and the carpenter

- Juniper stands on the spawn plaza, gives random tips (`Shared.Npcs`) and can't be befriended. Sorrel is in Mossbrook Hall.

## Mystery box

- `Shared.Loot.Box` holds the price, the weapons and their odds (whole numbers out of 100,000 that must add up to it). To add a weapon, add a row there and take its share from another. The sign, the menu and the roll all read this table.
- `Server.Box` builds the box from `Assets.MB_BOX` (parts `base`, `lid`, `glow`, `lid_glow`), rolls before the spin starts and hands out the weapon. `Client.Box` draws the spin and the card. It costs coins only, never Robux.

## Effects and interface

- ChatGPT's Ashfall effects are the `fx_` rows in `Shared.EffectArt`. In `Glow.emit` they are `box`, `cinder`, `swirl`, `storm`, `goo`, `bloom`, `flare` and `shard`. Give a picture that already has its own colors a white `color`.
- `Client.Hud` puts every part of the screen in a `group`, which `fit()` makes bigger and moves on touch screens. `Menus.show` can open a free `canvas` page, used by Quests and Crates.

## Phones

- The game is locked to landscape (`StarterGui.ScreenOrientation`). `Client.Start` makes the round touch buttons. Dragging the fire button also turns the view, and guns fire by themselves at a zombie in the crosshair (`Night.autofire`, a switch in Quests, Settings). Running is a tap on, tap off button (`Kit.sprinting`).
- `Kit.say` rewords "Press K" and the like for touch. Pass any text that names a key through it.
- By day a drag over the field waters and holds the view still (`Client.Day`). The build panel stands on the right on touch.
- To test: `game:GetService("StudioDeviceSimulatorService")` from the command bar (`SetDeviceAsync("iphone_14")`, `StopSimulationAsync()` when done). The smallest one checked is `samsung_galaxy_a06`. Screenshots leave out Roblox's own prompts, but taps on them work.
- Only a published version opens on a phone. Don't publish without the owner's yes.

## Interface art

- The owner's farm icons are in four sheets at the top of `Shared.UIArt`: `S_` seed packets, `C_` crops, `E_` Essences, `T_`/`TR_` turrets, `B_` Wildbloom, `TIER_1` to `TIER_5`. `Kit.icon` uses a picture when there is one and draws the model when there isn't. `Kit.badge` is the tier badge.

- `Shared.UIArt` lists every picture piece: its sheet, place and stretch margins. `Kit.picture`, `Kit.board`, `Kit.button` and `Kit.bar` use it. To replace the art, upload new sheets with the same layout and change the ids in `UIArt.SHEETS`.

## Sleeping, scrap and the workshop

- There is no Dusk Bell and no cot in the shed. The bed in the house skips to nightfall once every player is in bed. Earlier sleep pays more coins and more weapon damage that night (`Config.Sleep`).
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
| `D_` | Furniture | none; wall pieces have their back to +Z |
| `H_` | House pieces: door, window, chimney, dormer, porch post, ivy, lantern | none; `Builder` puts them on every building, so run `BuildMap` to see changes |
| `AC_`, `LS_`, `WR_`, `RD_`, `PR_` | Ashfall towers, fuel stop, wrecks, road and paving tiles, wasteland props | one part named `Look`; run `Ruins.build()` to see changes |
| `MT_` | Ashfall storefronts for the six Mossbrook buildings | one part named `Look`, with an open doorway; `Builder.front` fits it |
| `CR_` | Loot crates: COMMON, UNCOMMON, RARE, EPIC, LEGENDARY (and KEY, not used yet) | child model `lid` with its pivot on the hinge; glowing parts have `glow` in their name |
| `CC_` | Chests in the ruins | `base`, and a model `lid` holding `lid` and `latch` |
| `N_`, `P_`, `HT_` | Nature, props, Heart Tree pieces | none; run `BuildMap` to see changes |

A brand new turret or weapon also needs an entry in `Config`.

The turrets, weapons, trees and house pieces came from Blender GLB files. Studio's importer turns those to face +Z and drops their pivots, so each one was turned to face -Z and given its pivot back: turrets at the stem, weapons at the grip, house pieces where they touch the wall. The attribute `KeepPivot` tells the code to trust that pivot. A replacement needs the same.

Interface pictures are listed by id in `Kit.images`. Remove one and the drawn version comes back.

## Testing notes

- An invisible wall in the planter (`Keepout`) keeps players off the Heart Tree. Zombies ignore it.
- A screenshot of Studio shows a black 3D view when its window is minimized. The game still runs.
- Sleep in the house's bed to skip to night (put the weapon away first, prompts are hidden while it is drawn). The Hacks button (Studio only) gives coins, every weapon, five of each Wildbloom plant, 50 of each crate and 20,000 petals. "Go to arena" takes you where turrets can stand, and `V` brings 12 test zombies that turrets shoot at, also by day. The same panel has Fly (`Z`) and Speed (`C`), also Studio only, in `OrchardStudioTest`.
- `G` draws or puts away a weapon in the day. It is always out at night.
- Lines starting with `ContentId` in the Studio console are harmless.
- Simulated mouse clicks in Studio ignore the 58 pixel top bar, so subtract 58 from a screenshot's y.
- Not tested yet: more than two players, real phones and tablets (only simulated), gamepads, saved progress and real purchases (both need a published game), running `BuildTerrain` again.
