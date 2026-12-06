# M05B · Industrial arena

Open the repository’s `project.godot` in Godot 4.7.2 and press **F5**. The project starts in [Industrial Arena](../../scenes/arena/industrial_arena.tscn). Drive with WASD, aim with the mouse, and hold the left button to fire. Press **F1 → Hazards** for tuning or **R** to restart.

The single-file local releases are `build/m05b/SimpleShooter-M05B.exe` and `build/m05b/SimpleShooter-M05B.x86_64`. The **Industrial Arena Windows** and **Industrial Arena Linux** presets rebuild them. On Linux, give the binary execute permission after copying it. The [practice arena](../../scenes/arena/arena.tscn) and [M05A showroom](../../scenes/environment/asset_showroom.tscn) remain directly playable with **F6**.

## Arena and hazards

The central deck and north entrance are open. On the west side, a straight barricade screens the player from a fixed sentry. The three red-ringed mines south of it can catch pursuing Sharks. Across the room, an angled return protects the approach to a retractable sentry. Two isolated mines discourage cutting the east corners. Cargo, drums and a cistern mark the service bays. Four M05A deck variants are batched by imported mesh. The perimeter alternates plain, vented and access-panel bulkheads.

| Installation | Default behaviour | Gameplay implementation |
| --- | --- | --- |
| Static turret | 40 HP, 10 m detection and attack, 8 damage every 1.2 s | Tracks through a full yaw arc. Checks the environment for clear sight and waits for alignment. Fires the existing swept pulse with hazard attribution. |
| Pop-up turret | 30 HP, wakes at 8 m, attacks to 9 m for 6 damage every 1 s | Two hatch leaves slide open as the head rises for 0.5 s. Only the active state fires. After 2 s outside attack range, the head lowers over 0.5 s. The retracted housing is traversable. |
| Proximity mine | Arms in 0.5 s, trips within 1 m, fuses for 0.1 s, deals 20 damage within 2 m | Player and living enemies can trip a mine. A spent mine disappears before it applies damage or signals armed neighbours within 2.5 m. Each neighbour runs its own fuse. |
| Blast | One-shot flash, sparks and expanding ring | The ring reaches the configured blast radius. Damage happens once on detonation. The visual cleans itself up independently. |

Player pulses can destroy either deployed turret. A turret hit contributes to player accuracy and damage. Destroying a turret leaves the enemy quota alone. Mine-killed Sharks count toward clearing the wave. Environmental damage to enemies adds no player hits or DPS. Hazard damage to the tank contributes to damage received. Turret shots have their own faction and pass through enemies at the default friendly-fire setting.

The Hazards page exposes the enable switches, friendly fire, static burst count, targeting ranges, turn rates, cadence, projectile speed and damage, turret HP, pop-up timing, mine delays and radii, and player/enemy damage filters. Health and arming delay are applied when the installation resets. Version 6 settings save hazard tuning. Older saves take factory hazard values.

## Navigation and replacement models

A one-metre A* grid is built from the placed cover, props and turret collision shapes with clearance for the Shark hull. An enemy pursues directly across clear cells and otherwise steers toward a visible waypoint, periodically updating for the moving player. The existing entrance sequence, separation steering and locked field discharge still control their respective phases.

The straight barricade has one box collider. The corner reuses two straight sections. The turret uses a cylinder and a separate rotating head. Future Tripo meshes can replace the barricade or mine’s `VisualModel`, turret `Head/VisualModel` and housing meshes. Preserve the turret pivot, hatch leaves and mine indicator transforms for the current animations.

## Verification

Godot 4.7.2 Compatibility on Windows passed **30 M05B gameplay and configuration checks**. A second, rendered run passed the same checks and wrote all ten 1920 × 1080 review frames. The earlier suites passed 374 checks combined (M01 49, M02 63, M03C 46, M04 47, M05A 169).

| Work-package scenarios | Evidence |
| --- | --- |
| T01–T03 | Loaded the production scene and controls. Drove the tank collider into the west barricade and fired a player pulse through its line toward the turret. The tank stopped and the turret took no damage. |
| T04–T05 | An actual spawned Shark cleared the entrance, routed around the west barricade, reached the player and discharged beside cover. |
| T06–T09 | The static turret acquired and hit the tank for 8, then held fire behind cover. The pop-up showed its rising state before firing, fired while active, and retracted after the tank left. Player pulses destroyed a turret with zero encounter eliminations. |
| T10–T16 | Verified exact player and enemy mine damage, a three-mine chain, effect cleanup, chain disable, God Mode and a frozen Shark triggering a mine. Also checked trigger and damage filters separately. |
| T17–T19 | Restart restored the hazards. A 30-Shark default wave ended in unassisted victory using simulated aim and fire. A fatal mine blast ended another encounter in defeat. |
| T20 | Reviewed the overall gameplay camera and detail frames. The yellow cover markings, red mine indicators and amber sentry shots are visible on the dark deck. The closed east housing is deliberately quieter than its deployed head. |

Reproduce the gameplay checks with `godot --headless --fixed-fps 60 --path . --script res://tests/m05b.gd`. For screenshots use `godot --resolution 1920x1080 --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/m05b.gd -- --capture`. The detail views use a closer camera to show the events.

The Windows release ran for 600 fixed ticks headlessly and 360 ticks with the Compatibility renderer from the build directory. Both smoke tests exited cleanly. The Linux export passed an x86-64 ELF and embedded Godot pack check. A native Linux gameplay run remains unverified.

## Visual evidence

| Overall and player | Enemies and cover |
| --- | --- |
| [01 · Arena overview](views/01-arena.jpg) | [03 · Flying Shark rounding cover](views/03-flying-shark.jpg) |
| [02 · GravTank on the serviced deck](views/02-gravtank.jpg) | [04 · Barricade shielding the tank](views/04-cover.jpg) |
| [05 · Static sentry firing](views/05-static-fire.jpg) | [06 · Deployed pop-up](views/06-popup.jpg) |
| [07 · Linked mine placement](views/07-mine-lane.jpg) | [08 · First mine blast](views/08-explosion.jpg) |
| [09 · Chain reaction](views/09-chain.jpg) | [10 · Combat in the west service lane](views/10-combat.jpg) |

## Repository

Local branch `milestone-05b` starts from the accepted M05A commit `c59bcb8`. Gameplay, tests and export presets are in `0789dc1`. The following documentation commit contains this report and the ten screenshots. Release binaries and smoke logs are local build products under the ignored `build/m05b` directory.

| Change | Locations |
| --- | --- |
| Added | Industrial arena scene and script, two barricade scenes, three hazard scenes and the explosion scene. See `scenes/arena`, `scenes/environment/props`, `scenes/environment/hazards` and `scenes/effects`. |
| Added | `scripts/environment` contains deck batching, grid routing, sentries, mines and explosion animation. `scripts/config/hazard_config.gd`, `resources/defaults/hazards.tres` and `resources/effects/worn_steel.tres` supply tuning and material wear. |
| Added | `tests/m05b.gd`, Godot script UIDs and the review images in this directory. |
| Modified | Project launch scene, root README, desktop export presets, combat statistics, pulse masks, runtime settings, enemy pursuit, developer panel and the M02 settings-version assertion. |

The checkout retains the pre-existing unstaged blank-line edit in `project.godot`.

## Remaining limits

- The first-pass turrets, sliding hatch leaves, mines and barricades are procedural models. The turret head and hatch would benefit most from a final model pass.
- The grid reserves both turret footprints for routing throughout the round, including while a turret is retracted or destroyed. Dynamic crowds use local separation. Dense waves at the maximum developer settings have not been stress-tested here.
- Barricades use simple box silhouettes and mine distance uses actor centres on the play plane. A blast can reach around or through cover inside its short radius.
- The default victory run used the open centre. Coverage includes deterministic side-lane fights, but human playtesting of turret pressure, mine placement and high-difficulty balance remains open.
- Generators, tankers, oil or gas simulation, flame propagation, environmental objectives, Tripo replacements and multi-room progression remain outside M05B.
