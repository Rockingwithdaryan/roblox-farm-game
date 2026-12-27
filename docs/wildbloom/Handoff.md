# Wildbloom • Farm to Survive

Review these eight original living defenses with Daryan. No gameplay scripts, asset uploads, rarity changes or edits to the place are included. Stage approved models one at a time. Check the current AGENTS.md and coordinate with the active Studio editor.

The inspected claude/project-thread-4b18kh export lists Sturdy, Blooming, Grand, Mythic and Worldroot. Legendary here is a proposed collection label. Confirm how it should be acquired before changing tiers. Do not overwrite T_ or TR_ assets or repurpose existing seed IDs. B_ names are proposed new IDs. Check TurretLook's extra armor and guns at each upgrade for clipping.

## Attack concepts

| Plant | Suggested behavior | Where the effect belongs |
| --- | --- | --- |
| Brassbloom | Spin six barrels and fire a short burst of seeds. Start with the corn dart behavior. | Flash near the forward end of Rotor. Cue times are visual pulses, independent of damage rate. |
| Haymaker | Alternate two short punches. Let the second push one enemy back. | LeftHook then RightHook at maximum extension. |
| Snapjaw | Bite and swallow a weakened regular zombie. Brief digestion cooldown. Larger targets take a bite hit. | Between Upper and Lower on closure. |
| Briarlock | Pin a small group in place while nearby turrets fire. | Place the separate RootCage_Trap at the victim's feet. Hold its extended pose as needed and release on escape or death. |
| Pyrodrake | Open the jaw and breathe a short burning cone using the chili attack as a starting point. | Flame at mouth between Jaw and Drake. Breath mesh rests at 0.002 scale. If tiny geometry is dropped, use the fire sprite instead. |
| Tempest | Chain a bolt to nearby distinct enemies. | Pulse Coils and show a strike on each confirmed target. Connect them with beams in Studio. |
| Rimebell | Release a radial frost pulse. Slow a crowd approaching the tree. | Emit a snowflake at the center and expand its size. |
| Eclipse | Pull ordinary enemies together for a brief area attack. | Spawn the dark star at the intended gathering point. |

Keep Giant tree targeting intact. Suggested first balance pass makes Giants immune to swallowing, displacement and hard roots. Avoid indefinite looping stuns. Damage, targeting and control duration belong on the server. No balance numbers are final.

## Integration and testing

1. Models contains eight rest GLBs. Preserve head and base as two direct Model children, including case. Restore empty parents if the importer flattens them. The palette is embedded and provided as Palette.png. The ground origin is centered between roots. The whole asset faces -Z, Y up. Compare scale with the current 6-stud placement spacing. Keep effects noncolliding. Test full aim rotation, especially fists and roots.
2. Wildbloom.blend contains the editable attack lineup. Animations contains 16 separate one-second idle and attack GLBs and the extra snare. Import the individual files in Blender to edit those clips. These animate rigid nodes, with no skeleton or Roblox animation IDs. Switch from idle to attack and blend back. Keep target yaw above the head animation. Use short rotation blending around the loop seam.
3. Placement.json has the rest node hierarchy and proposed visual cues in seconds. Tracks.json in Animations stores local absolute glTF channels by clip and node. Each key starts with time in seconds, then XYZ translation, XYZW quaternion rotation or XYZ scale. Use rest values for absent properties. Preserve the two root groups' half-turns. Compose local transforms through the hierarchy, compensating for any importer recentering. Clips are references for adapting the game's procedural animation system.
4. Effects contains one Aura loop and one Strike burst per plant. Each is a padded 512-square RGBA sheet with 16 frames. Set ParticleEmitter to Grid4x4. For Aura try Loop at 16 fps on the base with 4.5-stud size and high transparency. For Strike try OneShot with random start disabled, Rate 0, lifetime 0.25 to 0.5 seconds and one particle per event. Use a ground-aligned visual for a horizontal ring. The separate Spark textures are for drifting particles. Try 2 per second, lifetime 0.8 seconds and size 0.12 studs. Mote and Flash are still versions of each aura and attack for phones. Avoid stacking all effects on crowded farms.
5. Wildbloom.gif is a slowed, composited art preview. The GLBs include the orbiting diamonds and segmented base ring. The sprite effects need separate integration. Test at night and during daylight, verify impact timing, and compare mobile performance with particles off. No Studio testing or publishing has been done.

## Blender reimport checks

Each number below is a triangle count.
PASS Bloom/Animations/B_Haymaker_Attack.glb 7464
PASS Bloom/Animations/B_Briarlock_Attack.glb 7404
PASS Bloom/Animations/B_Snapjaw_Attack.glb 7180
PASS Bloom/Animations/B_Tempest_Idle.glb 6268
PASS Bloom/Animations/B_Briarlock_Idle.glb 7404
PASS Bloom/Animations/B_Brassbloom_Attack.glb 6332
PASS Bloom/Animations/B_Eclipse_Idle.glb 6556
PASS Bloom/Animations/B_Pyrodrake_Attack.glb 7428
PASS Bloom/Animations/B_Tempest_Attack.glb 6268
PASS Bloom/Animations/B_Brassbloom_Idle.glb 6332
PASS Bloom/Animations/B_Rimebell_Idle.glb 5244
PASS Bloom/Animations/B_Rimebell_Attack.glb 5244
PASS Bloom/Animations/B_Pyrodrake_Idle.glb 7428
PASS Bloom/Animations/RootCage_Trap.glb 5152
PASS Bloom/Animations/B_Snapjaw_Idle.glb 7180
PASS Bloom/Animations/B_Eclipse_Attack.glb 6556
PASS Bloom/Animations/B_Haymaker_Idle.glb 7464
PASS Bloom/Models/B_Eclipse.glb 6556
PASS Bloom/Models/B_Briarlock.glb 7404
PASS Bloom/Models/B_Pyrodrake.glb 7428
PASS Bloom/Models/B_Snapjaw.glb 7180
PASS Bloom/Models/B_Haymaker.glb 7464
PASS Bloom/Models/B_Brassbloom.glb 6332
PASS Bloom/Models/B_Tempest.glb 6268
PASS Bloom/Models/B_Rimebell.glb 5244
