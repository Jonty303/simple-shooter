# M04 · Combat presentation and enemy development

Flying Sharks are the default enemy in the production arena. A dashed amber outline means the shark is charging. A filled fan with flickering arcs means the attack is active. Dodge across either edge when the shark stops. [Five-second gameplay recording](views/attack-cycle.avi)

## Asset preparation

| Property | Original | Editable master | Runtime GLB |
| --- | ---: | ---: | ---: |
| Meshes / assigned materials | 1 / 1 | 1 / 1 | 1 / 1 |
| Vertices | 2,638 | 2,637 | 5,338 after UV and normal splits |
| Evaluated triangles | 4,969 | 4,969 | 3,826 |
| Base colour | 4096² packed | 4096² packed | 1024² embedded |
| Emission | — | 512² packed | 512² embedded |
| Bytes | 2,312,612 | 2,330,961 | 319,100 |

The source contained a single textured mesh, camera and light. It had one UV map, custom normals, 20 mesh islands, four inconsistently wound edges and zero degenerate faces. The material supplied base colour and an untextured normal-map node. The working master removes the camera and light, welds one coincident vertex and repairs winding locally. It preserves custom normals, painted armour, paired underside propulsion units and their UVs. The cleaned mesh has zero inconsistently wound edges or degenerate faces. Its 397 open boundary edges and 513 non-manifold edges include the source's joined and overlapping panels. They remain visible in the topology audit. Filling them globally would alter the wing and pod silhouettes. [Source inventory](Tripo_FlyingShark-audit.json) · [Master inventory](flying_shark_v01-audit.json)

The portable material uses roughness 0.57, metallic 0.22 and an emission mask derived from the source’s yellow-orange indicators. The red plating stays dark. A separate lens at the nose gives each shark independent charge and discharge intensity. The runtime mesh has one surface, no rig and no clips. The master keeps full-detail geometry and packed images. The shared GLB stores 99,777 bytes of base colour and 23,714 bytes of emission. Disk compression and runtime texture memory are different measurements. [GLB and embedded-image audit](export-audit.json)

The comparison shows 2,484, 3,826 and 4,969 triangles from left to right. All three retain the broad silhouette at gameplay zoom. The middle candidate keeps more of the narrow swept tips and panel contours in the closer developer-camera view, while reducing triangle count by 23% against the master. [Gameplay comparison](views/candidates-gameplay.png) · [Close comparison](views/candidates-detail.png) · [Candidate measurements](candidates.json)

| Source inspection | Cleaned master |
| --- | --- |
| [Top](views/Tripo_FlyingShark-top.png) · [Bottom](views/Tripo_FlyingShark-bottom.png) | [Top](views/flying_shark_v01-top.png) · [Bottom](views/flying_shark_v01-bottom.png) |
| [Front](views/Tripo_FlyingShark-front.png) · [Rear](views/Tripo_FlyingShark-rear.png) | [Front](views/flying_shark_v01-front.png) · [Rear](views/flying_shark_v01-rear.png) |
| [Side](views/Tripo_FlyingShark-side.png) · [Three-quarter](views/Tripo_FlyingShark-three-quarter.png) | [Side](views/flying_shark_v01-side.png) · [Three-quarter](views/flying_shark_v01-three-quarter.png) |

### Reproducing the artwork

Run these from the repository root with Blender 5.2.3 and Python on the command path. The commands open the source read-only and write the master, GLBs, reports and views to their own directories. The comparison GLBs go under ignored `build/m04-candidates`. The project uses `.gdignore` around source art and evidence.

```sh
blender -b --factory-startup assets/models/Tripo_FlyingShark.blend --python-exit-code 1 -P source_art/flying_shark/audit.py -P source_art/flying_shark/views.py
blender -b --factory-startup assets/models/Tripo_FlyingShark.blend --python-exit-code 1 -P source_art/flying_shark/prepare.py
blender -b --factory-startup source_art/flying_shark/flying_shark_v01.blend --python-exit-code 1 -P source_art/flying_shark/audit.py -P source_art/flying_shark/views.py
blender -b --factory-startup --python-exit-code 1 -P source_art/flying_shark/compare.py
python source_art/flying_shark/check_exports.py
```

## Runtime assembly and combat

The mesh occupies **1.160 m wide × 0.552 m high × 0.984 m long**. Its underside is 0.270 m above the arena floor. Preparation rotates the Blender source 180° about Z and scales uniformly by 1.16. Imported forward is Godot −Z and up is +Y. Each wing tip overhangs the original 0.51 m radius collider by about 7 cm laterally. The cylinder remains 0.85 m high at Y 0.53 and the health bar remains at Y 1.18. The hull-relative `FieldEmitter` is at **(0, 0.51, −0.49) m**, 2 cm inside the front collision radius. The imported model is replaceable under `HullPivot/HullModel`; the emitter and its effects are siblings of the model under the same pivot.

`EnemyActor` owns lane entry, health, motion, heading, neighbour separation, collision overlays and death. Two subclasses supply their own attack steps. The spawner snapshots one scene at encounter start, including for manual spawns. A new game schedules 30 sharks in waves of four or five, with 15 concurrent by default. The legacy Assault Drone retains its cannon, wind-up and projectile statistics.

| Phase | Default motion and attack |
| --- | --- |
| Entering | Follow the assigned entrance lane. Charging starts only after crossing its waypoint. |
| Pursuing | Approach at up to 3.5 m/s and turn toward the player. Start charging within 4 m between actors. |
| Charging | Continue pursuit at full speed for 0.5 s. Brighten the emitter and show the warning. |
| Charged | Hold the charge and pursue until the player’s footprint intersects a clear forward sector. |
| Discharging | Stop, lock the current hull heading and emit a 2 m, 100° field from the nose for 0.6 s. |
| Recovering | Extinguish the field and resume pursuit on the next physics tick. Recharge becomes available after 1 s. |
| Dead | Stop movement and damage, clear the active field and count the elimination once. |

For intersection, the horizontal player cylinder projects to a disc of radius 0.83 m. The attack finds the nearest point in the finite sector by clamping angle and radial projection. Contact occurs if that point is within the disc radius. Ray queries check solid environment collision from the hull to the emitter and from the emitter to the contact point. Friendly enemies do not obstruct these rays. The shader uses the same origin, axis, angle and range. Its decorative fan can remain visible beyond a thin obstacle, while the obstruction test gates damage.

Each attacker integrates exposed physics time independently. Default damage is 20 HP/s in 0.1 s ticks. Exit or discharge end settles a partial interval for exposure already earned. Fractional HP carries between completed attacks. God Mode prevents HP loss, and telemetry counts actual loss through the existing health signal. Freeze holds the attack clock, damage and movement. Disable Attacks cancels a pending or active attack and clears its credit. Restart resets the encounter and all effects.

Each shark reuses one shader fan and one lens, with small per-instance materials and shared meshes and textures. Charging draws a broken outline. Discharge adds a filled sector and time-varying angular arcs. The shader runs in Compatibility without glow or extra lights. A brief, rate-limited amber impact, the existing hull tint and the player health bar show field damage. Destruction adds ten short-lived sparks. The player cannon retains its M03 muzzle, pulse, impact and lighting controls.

## Developer settings and evidence

Press **F1**. **Spawning** shows the current archetype and offers the next encounter’s selection. **Enemy** controls shared health, movement and separation. **Flying Shark field** controls timing, speed multipliers, tracking, charge retention, damage and visuals. **Debug → Show Field Sector** outlines the active damage boundary independently of the decorative fan. **Combat statistics** reports starts, completions, interrupted discharges, active fields, damage events and actual field HP. Starts and interruptions refer to discharges. Enemy shots count only the projectile cannon.

Save writes version 5. Loading versions 1–4 supplies the new defaults while preserving compatible player, projectile and encounter tuning. Changing archetype keeps the two attack configurations independent. Saving remains explicit.

| Encounter | Attack | Feedback |
| --- | --- | --- |
| [First wave](views/entry-wave.jpg) | [Charging](views/charging.jpg) | [Player evasion](views/evasion.jpg) |
| [Arena at gameplay zoom](views/arena.jpg) | [Held charge](views/charged.jpg) | [Overlapping fields](views/overlap.jpg) |
| [Pursuit](views/pursuit.jpg) | [Discharge](views/discharge.jpg) | [Player hit](views/player-hit.jpg) · [Destruction](views/destruction.jpg) |

## Validation

Godot 4.7.2 passed **205 headless checks**. M01 passed 49, M02 passed 63, M03C passed 46 and M04 passed 47. The same M04 fixture passed all 47 checks in the Compatibility renderer. The scripted default encounter won by aiming and firing actual player pulses at all 30 scheduled sharks. Fixed-step trials at 30, 60 and 120 steps/s each removed 12 HP during full exposure. Half exposure removed 6 HP. The tests also exercise evasion, re-entry, obstruction, independent overlapping hits, zero-speed charge, tracking, invalidation on death or disable, freeze, fractional intervals, settings migration, defeat and cleanup. The legacy fixtures explicitly select their projectile enemy. [Godot results](validation.txt)

The latest developer GravTank source and the original M03B inventory both report 17 meshes, 33,404 triangles, 22,763 vertices, 17 packed images and zero external libraries. Object geometry and transform measurements match. The source and backup from the baseline commit were preserved. The player regression exercised hull and turret rotation, secondary launcher attachments, textured and emissive materials, muzzle alignment, collisions and projectiles. [Player source comparison](player-source-review.json) · [Runtime asset measurements](export-audit.json)

Run the following with the Godot 4.7.2 executable on the command path. Replace `m04.gd` with `m01.gd`, `m02.gd` or `m03c.gd` for the earlier milestones.

```sh
godot --headless --editor --import --path .
godot --headless --fixed-fps 60 --path . --script res://tests/m04.gd
godot --resolution 1280x720 --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/m04.gd -- --capture
godot --resolution 1280x720 --rendering-method gl_compatibility --disable-vsync --fixed-fps 60 --path . --script res://tests/m04_benchmark.gd
godot --path . --rendering-method gl_compatibility --write-movie docs/m04/views/attack-cycle.avi --fixed-fps 30 --script res://tests/m04_recording.gd
```

## Measured performance

Windows 11 build 26300, Ryzen 7 2700X, 32 GiB RAM, NVIDIA RTX 2070, driver 621.01, OpenGL 3.3 Compatibility at 1280×720 with VSync disabled. Each row samples 120 drawn frames after warm-up. FPS is derived from measured wall-clock frame intervals while simulation advances at a fixed 60 Hz. The default-density case uses normal wave AI and an immune stationary player. The stress cases place actors in the same radial formations, extend both engagement ranges to 18 m and keep all shark fields discharging for the measurement. The projectile comparison includes its actual shot simulation and local lights.

| Active enemies | Active fields with effects | Shark FPS with effects | Shark FPS without effects | Assault Drone FPS | Shark mean / p95 with effects (ms) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 15, normal waves | 4.2 mean | 381.9 | — | — | 2.62 / 3.19 |
| 15 | 15 | 557.8 | 701.6 | 505.2 | 1.79 / 2.33 |
| 30 | 30 | 462.8 | 538.6 | 349.1 | 2.16 / 2.63 |
| 50 | 50 | 370.0 | 457.5 | 259.4 | 2.70 / 3.15 |
| 96 | 96 | 247.9 | 281.2 | 150.3 | 4.03 / 4.61 |
| 128 | 128 | 200.0 | 225.5 | 111.0 | 5.00 / 5.57 |

At 128 active fields the renderer reported 614 draw calls and 683,894 primitives. Disabling the fan and lens reduced these to 358 calls and 670,838 primitives. Static memory was 60.7 MiB and reported video memory was 77.0 MiB in both cases. These are engine-wide monitors. The stress scenes use stationary discharge, while the ordinary round includes pursuit, collisions and separation. Results cover one local GPU and one sample window per scenario. [All 16 measurements, including draw calls, primitives and memory](benchmark.csv)

## Repository and outstanding checks

Branch `milestone-04` starts at `7f72944cd82311cee0a523d68d72d0d900a388db`. Asset preparation is commit `7a2ad03` and gameplay, effects, settings and tests are in `b919664`. The evidence commit adds this report, the README update, raw results, recording and encounter screenshots. The file manifest lists every added and modified path against that baseline. [Repository file manifest](manifest.txt)

Close-up source shading still shows soft reconstructed panel edges, and the wing tips can visually overlap a collider at contact. The default wave and scripted stress scenes completed on Windows. Linux rendering, physical controller feel, and player judgement of the warning under crowded live combat still need manual playtesting. Optional audio and hover bobbing were omitted. Gameplay balance remains experimental.
