# M02 implementation and validation

**Milestone implemented on Windows.** The production arena supports a complete round, selectable vehicle tuning, damage in both directions, results and restart. Gameplay tuning is experimental. The Linux laptop and physical controller checks below remain open.

## Implementation and repository

Branch `milestone-02` starts at `e08e185`, the M01 build with the larger arena. The M00 entrance and M01 player-only gate, camera, controller mappings, test targets, cannon, projectile sweep and settings panel remain the foundation.

| Change | Files or directories |
| --- | --- |
| Assault Drone actor and state machine | `scenes/enemies/assault_drone.tscn`, `scripts/enemies/assault_drone.gd` |
| Reusable combat components | `scripts/combat/health_component.gd`, `health_bar.gd`, `combat_flash.gd`. Player and enemy shots share the extended cannon and energy pulse |
| Scheduling and accounting | `scripts/arena/drone_spawner.gd`, `combat_statistics.gd`. The existing arena script owns the encounter lifecycle |
| Configuration | New typed `vehicle_preset.gd`, three preset resources and an independent enemy weapon resource. Extended M00/M01 config resources and versioned settings reader |
| Integration and presentation | Arena and vehicle scenes, player script, existing developer panel, permanent HUD and keyboard/controller-focusable results |
| Verification | M01 range regression fixture, `tests/m02.gd`, README and this report |

The original M02 benchmark below used three entrance lanes in a four-metre doorway. The subsequent wave update uses an eight-metre doorway and five lanes. A wide requested batch can take several physics ticks to enter safely. AI uses direct pursuit, nearby physics queries and collision steering. The shared health component emits one death event. End-of-tick terminal resolution handles simultaneous deaths. M01 settings keep their filename and original values during migration. See the [developer guide](../README.md) for control mappings, preset values, live settings, save/load, model replacement and restart instructions.

## Reproduce in Godot

Run these commands from the project root with the Godot 4.7.2 editor binary. The automated suites use separate temporary configuration files. The final command runs a rendered benchmark with a real-time game clock.

```text
godot --headless --editor --import --path .
godot --headless --fixed-fps 60 --path . --script res://tests/m01.gd
godot --headless --fixed-fps 60 --path . --script res://tests/m02.gd
godot --resolution 1920x1080 --path . --script res://tests/m02.gd -- --stress-only
```

## Windows evidence

Windows build 26300, Godot `4.7.2.stable.official.ed1daf0bf`, AMD Ryzen 7 2700X, NVIDIA GeForce RTX 2070, OpenGL 3.3 Compatibility, NVIDIA driver 621.01.

| Work-package scenarios | Verification |
| --- | --- |
| T01–T06, T36 | Synthetic WASD, mouse and controller input, all eight values of each preset, independent resources, Custom detection, legacy-file migration and M02 save/load |
| T07–T12, T35, T43 | Player and enemy projectile impacts, faction rejection, overkill, one death, God Mode collisions, partial/full HP bars, existing projectile snapshots and health-change timing |
| T13–T18, T30–T31, T41 | Entry and pursuit, telegraph, shot-to-shot interval, moving out of range, retained pulse direction, death during charge, freeze, disabled attacks, separation and visual mesh replacement |
| T19–T25, T32–T34, T42 | Blocked entrance, batches, quota, active limit, pause/resume, safe debug queue, progress through telemetry resets, debug attribution and independent practice hits |
| T26–T29, T37–T38, T44–T45 | Defeat precedence, pause excludes elapsed time, repeated restart, terminal cleanup, preserved results, settings access and developer-assisted status |
| T39–T40 | 150 m/s vehicle against the arena wall, high-density spawning and sustained fire, followed by cleanup |
| End-to-end rounds | An unassisted mouse-fired victory and an unassisted defeat from an enemy pulse, both through the production arena |
| Rendered inspection | Windows Compatibility arena, enemy silhouettes, HUD, developer controls, scrolling and results layout |

The M01 suite passed **49/49** checks and the M02 suite passed **54/54**. The final runs reported zero failures or script errors. A configuration-load failure found during implementation was traced to the numeric version type returned by the JSON parser and fixed. The M02 headless stress segment finished with 96 drones active, 1,800 player shots, 6,882 enemy shots and a peak of 282 live projectiles.

### Wider entrance and wave update

On the Windows Godot 4.7.2 editor binary, 49/49 M01 and 61/61 M02 checks passed after widening the doorway. One 30-drone encounter entered in seven groups of 4, 4, 4, 5, 4, 4 and 5. Checks covered spacing between waves, every lane crossing the threshold, one obstructed lane holding a whole wave, waiting for enough active slots, and loading a version 2 fixed-batch save. A Compatibility render showed five drones entering abreast. Linux hardware remains an outstanding check.

### Original M02 rendered stress test

A 30-second run at 1920 × 1080 scheduled 240 drones, limited the active population to 96, requested batches of eight and held the player's fire at 60 shots/s. Enemy attack interval was 0.25 s and wind-up was 0.12 s. God Mode kept the round running for the full measurement.

| Measurement | Result |
| --- | ---: |
| Successfully spawned / active at finish | 118 / 96 |
| Player shots / enemy shots | 1,800 / 6,772 |
| Peak sampled live projectiles | 284 |
| Wall-clock duration | 29.90 s |
| FPS while 90 or more drones were active | 138.8 mean, 106 minimum, 144 maximum |
| One-second FPS samples at that density | 20 |
| Closest drone centres at finish | 1.046 m, with 1.02 m collision diameter |

The FPS figures are engine samples, not per-frame percentiles. The stress run also exposed crowd compression in an earlier implementation. A collision margin and separation while waiting to fire improved spacing. The entrance and available firing positions constrain throughput. The measurements establish a tested population of 96 on this machine. The 128-drone and 1,024-pulse caps are technical guards. Their simultaneous worst case has not been benchmarked. Object pooling has not been introduced.

## Outstanding manual validation

- **Linux laptop** — Import in Godot 4.7.2, run both suites, play a round in Compatibility and check appearance, input and restart on that hardware.
- **Physical joypad** — Verify stick drift and response, trigger fire, Back/View, D-pad scrolling and focus on both results actions. Windows automated input covered synthetic stick and trigger events.
- **Windows playtest** — Compare Arcade, Heavy and Agile in full rounds, especially a slow turret against charging drones. Judge telegraph readability, projectile contrast, crowded-doorway behaviour and difficulty at the preferred zoom.
- **Settings from an existing installation** — The suite migrates a representative version 1 file. A player's private settings file was not used.

M03 asset integration and final gameplay balance remain open.
