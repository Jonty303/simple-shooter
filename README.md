# Simple Shooter

Simple Shooter is a single-room Godot arena shooter. The M03C player hover tank starts in the centre of a 56 × 36 m arena. Flying Sharks enter through the north doorway. Destroy the scheduled wave and any additional debug drones to win. Losing all hull health ends the encounter.

Import `project.godot` in **Godot 4.7.2** on Windows or Linux and press **F5**. The project uses GDScript and the Compatibility renderer.

M05B opens in the industrial arena. The west sentry overlooks straight cover, the east sentry rises from its hatch, and three linked mines guard the west service lane. Open **F1 → Hazards** to tune them. The original practice arena and the M05A asset showroom can each be run with **F6**. [Milestone report and screenshots](docs/m05b/README.md)

## Play

| Action | Keyboard and mouse | Joypad |
| --- | --- | --- |
| Move | Physical WASD | Left stick |
| Aim | Cursor | Right stick |
| Fire | Hold left mouse | Deflect right stick or use right trigger |
| Pause / resume | Esc | Start / Menu |
| Developer settings | F1 or Dev panel | Back / View |
| Restart | R, results or Debug → Restart arena | Focus Restart on results, or use Debug |

The hull follows movement and the turret tracks aim independently. Releasing the right stick holds its heading. Deliberate mouse movement takes over aiming. Player pulses are cyan. The Flying Shark’s dashed amber fan warns of a charge. When the fan fills with electricity, dodge sideways or behind the shark. It holds its heading until discharge ends. The optional Assault Drone fires orange pulses after a yellow-ring warning. Damaged vehicles show a camera-facing health bar. The HUD tracks player HP, remaining enemies, active enemies and elapsed simulation time.

## Tuning an encounter

Opening **Dev panel** pauses movement, attacks, spawning and the encounter clock. Use the section selector to switch pages. The mouse, keyboard and controller D-pad navigate the panel. Scroll long pages or move focus to their lower controls. Close the panel with F1, View or the Dev panel button. Release held gameplay controls before re-engaging them.

| Section | What you can change or inspect | When it takes effect |
| --- | --- | --- |
| Vehicle presets | Arcade Shooter, Heavy Gunship, Agile Interceptor or Custom | Loads eight values into the running configuration |
| Player | Hull movement and turn rates, turret turn rate, maximum HP | Movement on resume, maximum HP at restart |
| Player weapon | Damage, cadence, speed, lifetime, radius, scale, spread, colour, muzzle flash and projectile light (enable, brightness, range, falloff) | Light controls update active shots. Colour and weapon tuning apply to subsequent shots |
| Input | Movement and aim dead zones, right-stick automatic fire | On resume |
| Enemy | Health, movement, turn rate, separation, attack range, wind-up and minimum shot interval | New HP on spawn, other changes on subsequent movement or attack decisions |
| Enemy weapon | Pulse damage, speed, lifetime, radius, scale, spread, colour, muzzle flash and projectile light (enable, brightness, range, falloff) | Light controls update active shots. Colour and weapon tuning apply to subsequent shots |
| Flying Shark field | Charge, discharge and recovery timing, movement, tracking, sector size, damage and electrical effects | On the next applicable physics step or phase. Visual tuning previews while paused |
| Spawning | Enemy archetype, scheduled total, initial delay, time between waves, base wave size, maximum extra drones, active limit and entry speed | Archetype, total and initial delay at restart, other settings during subsequent activity |
| Arena lighting | Sun brightness and colour, elevation, azimuth, cast shadows, shadow strength and ambient fill | Immediate preview across the arena |
| Camera | Elevation, orthographic view height, render scale, supported standalone window sizes and reset | Immediate preview |
| Combat statistics | Progress, telemetry, effective DPS and theoretical weapon estimates | Live, including while inspecting a paused encounter |
| Debug | Combat overrides, manual actions, stationary targets, FPS, collision outlines, primitive player reference and extra HUD telemetry | On selection or the next physics tick |

### Experimental presets

| Parameter | Arcade Shooter | Heavy Gunship | Agile Interceptor |
| --- | ---: | ---: | ---: |
| Speed (m/s) | 6 | 4 | 9 |
| Acceleration (m/s²) | 25 | 10 | 45 |
| Deceleration (m/s²) | 30 | 12 | 50 |
| Hull turn (°/s) | 540 | 270 | 900 |
| Turret turn (°/s) | 1,080 | 360 | 1,800 |
| Damage (HP) | 10 | 25 | 5 |
| Rate (shots/s) | 4 | 2 | 10 |
| Pulse speed (m/s) | 18 | 25 | 15 |
| Theoretical DPS | 40 | 50 | 50 |

These are starting points for playtesting. Editing one of the eight fields switches the label to **Custom**. A preset preserves unrelated settings such as health, projectile lifetime and camera. The selector operates on runtime copies. Selecting Custom keeps the current values. **Load** explicitly recalls the saved tuning.

Use a slider for broad changes or type into the adjacent number box for precision. The presets illustrate the suggested gameplay range. Extended ranges include player speeds up to 150 m/s, hull rotation up to 18,000°/s, turret rotation up to 36,000°/s and pulse speed up to 500 m/s. Technical ceilings include 60 player shots/s (one per default physics tick), 128 active drones, 128 outstanding manual spawn requests, 10,000 scheduled enemies and 1,024 simultaneous pulses. At the pulse cap, weapons skip new emissions until capacity returns. Extremely slow entry, long wind-ups or a frozen occupied entrance can intentionally stall a round.

### Saved settings

**Save** writes version 6 JSON to the M01 path, `user://m01-settings.json`. **Load** validates and applies it. Versions 1–5 receive factory hazard tuning. Versions 1–4 receive the default Flying Shark and field configuration. Versions 1–3 acquire the default arena and projectile lights. Version 2 files retain their saved interval and fixed batch size. Version 1 files keep their player, weapon, input, camera and display tuning. New fields take project defaults and the migrated vehicle is labelled Custom. Loading an older file leaves the file intact until an explicit Save. An invalid file restores runtime defaults with a status message. **Defaults** restores the factory resources. New sessions start with factory tuning. Restarting an encounter retains current tuning and overrides.

God Mode, Freeze Enemies, Disable Attacks, Pause Spawning and Practice Targets are session controls. Loading a preset file keeps their current values. Launching a new session starts with them off.

### Debug controls and results

- **God Mode** allows enemy pulses to collide while preventing loss of HP. **Freeze Enemies** holds movement and charge/cooldown progression. Pulses already in flight continue. **Disable Attacks** cancels a pending charge or active discharge. **Show Field Sector** draws the active damage boundary even with decorative effects disabled.
- **Pause Spawning** suspends scheduled spawning. **Spawn one/ten** queues additional drones at the same entrance. Debug drones use available lanes, may exceed the scheduled concurrency limit and must also be cleared to win.
- **Eliminate active enemies** uses the normal death path. It records debug kills. **Restore player health**, **Clear active projectiles** and **Reset player position** operate on the running round.
- **Practice Targets** enables the three M01 targets. Their hit counters and reset action are independent of combat progress. Leave them off for a normal encounter.
- **Reset combat statistics** starts a new telemetry sample for shots, hits, damage and effective DPS. Encounter duration, quota, eliminations, live population and developer-assisted status span the whole round. Impacts from earlier player shots can still deal damage but do not enter the new accuracy sample.
- Using combat overrides, manual actions or mid-round gameplay tuning marks the results **developer-assisted**. Restart takes the current settings as the new starting point. The results screen freezes the completed round's statistics and offers Restart and Developer settings.

## Simulation and assets

| Location | Responsibility |
| --- | --- |
| `scripts/arena/practice_arena.gd` | Encounter lifecycle, actor wiring, terminal results and restart |
| `scripts/arena/drone_spawner.gd` | Timed scheduling, safe entrance lanes, quotas and pending debug requests |
| `scripts/arena/combat_statistics.gd` | Actual damage, shot telemetry and persistent encounter counts |
| `scripts/config/`, `resources/defaults/`, `resources/presets/` | Typed runtime resources, immutable presets, validation and migration |
| `scenes/player/vehicle.tscn`, `scripts/player/` | Input, velocity and independent hull/turret rotation |
| `scenes/enemies/`, `scripts/enemies/` | Shared enemy movement and health, projectile drone, Flying Shark and field visuals |
| `scripts/combat/`, `scenes/combat/` | Shared health, floating bars, cannon, swept pulses, impacts and destruction feedback |
| `scenes/ui/dev_view.tscn`, `scripts/ui/dev_view.gd` | Paused developer panel, HUD and results |

**Damage.** Health records requested and actual damage, attacker faction, source, target and impact point. Per-hit and death signals drive telemetry and feedback. Health clamps at zero and each actor dies once. Player pulses query Environment (1) and Enemies (3). Enemy pulses query Environment (1) and Player (2). Each pulse excludes its shooter, snapshots its settings and sweeps its collision sphere from breech to muzzle and along every subsequent movement segment. The layer 7 entrance gate blocks the player. The layer 4 and 5 projectile names remain reserved for future physical bodies.

**Flying Shark.** The default enemy charges while pursuing. Once the player’s footprint enters its forward sector, the shark stops and locks its heading. A full 0.6-second discharge deals 12 HP. Recovery lasts one second and the shark starts moving again immediately. Select **Spawning → Enemy on next encounter restart** to switch archetypes. Use **Flying Shark field** for attack tuning and **Enemy** for shared movement and health.

**Assault Drone.** Entering follows a lane from EnemySpawn to EntryWaypoint. Pursuing steers towards the player with acceleration-limited movement, a local bounded neighbour query and physical collision. Charging brakes, tracks the player and shows a ring. Firing captures a horizontal direction and uses the shared cannon. Cooldown counts from the shot and overlaps the next wind-up where possible. Drones can pursue during cooldown. Death cancels the state machine. This projectile archetype has 30 HP, moves at 3.5 m/s and fires an 8 HP pulse at 9 m/s from within 4 m. Wind-up is 0.35 s and the minimum shot interval is 1.5 s.

**Encounter.** Ready initialises the arena and transitions to Running. By default, 30 drones enter the eight-metre north doorway in waves of four or five. The first arrives after 2 s and subsequent waves are at least 3.5 s apart, with up to 15 active drones. Each wave spawns abreast on a single physics tick once its lanes and population slots are clear. The scheduler chooses sizes that can finish the quota in full waves where possible. In **Spawning**, base wave size plus a random extra controls the headcount. Set the maximum extra to zero for fixed waves. Experimental waves larger than five enter in successive ranks. A reduced active limit holds new scheduled spawns. Victory requires the full quota, zero living enemies and a living player. End-of-tick resolution gives Defeat priority over a simultaneous final kill. Both outcomes stop combat and clear pulses. Restart resets positions, orientations, HP, cooldowns, counters, pending spawns, projectiles and effects.

**Statistics.** Remaining enemies equals unspawned scheduled enemies plus living enemies. Actual damage counts HP removed. Accuracy is player pulses that hit enemies divided by player shots. Effective DPS divides actual damage by unpaused sample duration. Theoretical DPS is damage × rate. Shots to kill is enemy maximum HP divided by damage, rounded up. Time to kill is (shots − 1) / rate, with the first shot immediate and travel time excluded.

**Player artwork.** All three presets use the imported tank. Open **Dev panel → Debug → Show primitive reference vehicle** to compare it with the M02 model in the current encounter. The hull and turret instances live in `scenes/player/vehicle.tscn`. Runtime GLBs belong in a scanned directory such as `assets/player_tank/`. The player-specific cannon override and muzzle marker are in the same scene. For drones, the visual attachments are `HullPivot/HullModel` and `HullPivot/Weapon/WeaponModel`. [Player attachment coordinates and replacement procedure](docs/m03c/README.md#replacing-the-artwork)

## Validation and roadmap

See [M02 validation](docs/M02-validation.md) for commands, measured results and remaining hardware checks. M00 established the arena and M01 added the vehicle and test range. M02 implements the single-room combat loop and experimental presets. Gameplay balance remains open. M03B prepared the player vehicle and M03C integrated it into the encounter. M04 prepares and integrates the Flying Shark, adds directional field combat and measures high-density rendering. M05A adds a separate procedural industrial asset showroom. Production arena construction remains future work. [M04 implementation, tests, performance and gameplay recording](docs/m04/README.md)

Open `scenes/environment/asset_showroom.tscn` and press **F6** to inspect the crates, drums, storage tank, modular pipe kit, reinforced walls and riveted steel decks. [M05A contact sheet, showroom images, regeneration and performance](docs/m05a/README.md)
