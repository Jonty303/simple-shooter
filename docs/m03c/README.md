# M03C · Player vehicle integration

The prepared hover tank now drives, aims and fires in the production arena. All three presets use the same artwork. The separate hull and turret instances sit on the existing movement and aiming pivots. A scripted mouse playthrough cleared the default 30-drone encounter at factory settings. Baseline for this work was the clean local `milestone-03` commit `72690dcd07eb59c6213aaa6e6444342db224fd05`.

![Imported armour and launchers under the production arena key light](armour.jpg)

## Visual attachments

| Node in the player scene | Local position in metres | Role |
| --- | --- | --- |
| `HullPivot/HullModel` | (0, 0.25, 0) | Existing hover offset |
| `HullPivot/HullModel/ImportedHull` | (+0.012600, 0, −0.169231) | Chassis, four pods and stationary socket |
| `TurretPivot` | (0, 0.85, 0) | Existing gameplay aiming pivot |
| `TurretPivot/TurretModel/ImportedTurret` | (0, −0.025800, 0) | Collar, gun, launcher pair and twelve missiles |
| `TurretPivot/Weapon/Muzzle` | (+0.0040, +0.2102, −1.0640) | Player flash and visible pulse origin |
| `HealthBarAnchor` | (0, 1.45, 0) | Billboard origin, with additional screen-up clearance on the two quads |

Both GLB instances use identity rotation and scale. The imported collar stays centred at actor height 0.8242 m. A 360-sample independent-heading check measured less than 0.00001 m of bearing drift and checked every missile's turret-relative transform. The two runtime files still contain the M03B geometry and embedded textures. Godot reimported both from their unchanged GLBs after removing their generated scene caches. Import, play and rendering used Godot 4.7.2 Compatibility. [Player scene](../../scenes/player/vehicle.tscn) · [M03B asset audit](../m03b/README.md)

The `Visuals` node owns the player-only reference switch and damage tint. **Dev panel → Debug → Show primitive reference vehicle** selects the two M02 reference scenes and the shared cannon's primitive barrel. Switching back restores the imported muzzle. The option is local to the running player and persists across encounter restarts. It preserves HP, cadence, presets and wave progress. The Assault Drone continues to use its original weapon scene and muzzle.

## Firing and hit coverage

The marker lies about 6 mm ahead of the foremost measured barrel vertex. Its height is 1.0602 m above the actor. The actual drone collider tops out at 0.955 m. The first playthrough using the raised marker for collision failed the drone hit and victory checks. The default pulse radius is 0.10 m and can be reduced to 0.02 m, so a level shot at the visual height can clear the drone.

The player cannon therefore sets `sweep_at_breech_height`. The visible pulse and flash originate together at the corrected marker. The physics sphere travels in parallel, 0.2102 m lower at the original 0.85 m firing height. Its initial sweep starts at the breech and covers the barrel path. The collision debug outline follows the sphere. Impact effects use the physical contact point, so a close-up can show a small vertical separation between the visible tracer and an impact. Enemy cannons use the default zero offset.

Tests hit moving and point-blank drones and a practice target at the minimum radius. Wall-facing shots stopped during the initial sweep at all four solid walls with relative hull offsets of 0°, 45° and 90°. The project retained its existing damage, speed, spread, lifetime, cadence and collision masks. The player scene hides only its own shared `WeaponModel` children. Both launcher housings and all twelve missiles remain decorative. [Shot at the cannon tip](firing.jpg) · [Same shot at default zoom](firing-gameplay.jpg)

## Damage and health

The existing arena impact burst still marks the hit. A player-only 0.12 s tint makes hits visible across the textured hull and turret. A single reusable overlay is assigned to visible mesh instances. The timer restores each previous overlay, including after repeated impacts. Full health, a visual switch or destruction clears it immediately. The imported surface materials and their textures are shared throughout the round. [Player visual script](../../scripts/player/player_visuals.gd)

Inspection at 65° showed the original health bar crossing the turret. The anchor stays at 1.45 m, independent of either pivot. In the camera-facing frame, the two player quads move up by `1.4 × sin(camera elevation)` metres, about 1.27 m at the default elevation. Enemy bars use zero additional clearance. The player bar appears on damage and hides on healing or death. Repeated restarts restored the full assembly and one set of missiles. [Damage at gameplay scale](damage-gameplay.jpg) · [Health bar after the tint clears](damage.jpg)

## Wall and actor contact

The gameplay cylinder remains 0.83 m in radius and 0.60 m tall, centred at actor height 0.55 m. The player stopped against all four walls, all four corners, the entrance barrier, a practice target and an active drone. With the hull angled against a wall, the maximum measured chassis penetration among the sampled headings was **0.415 m**. That is clearly visible on an outer pod in close-up. At a corner, the wall can obscure parts of two pods. The barrier blocks the actor while decorative geometry can cross the painted threshold. The barrel can also overhang a target at point-blank range. [Wall](wall.jpg) · [Corner](corner.jpg) · [Entrance barrier](entrance.jpg) · [Practice target](target-contact.jpg) · [Drone](drone-contact.jpg)

A small uniform visual reduction would improve clearance but also reduce the silhouette and require new muzzle and mounting measurements. Increasing the collision radius would make the player stop earlier and change enemy spacing. A hull-shaped collider could fit the pods more closely but would make rotation and clearance heading-dependent. Moving the chassis relative to its mount would require revisiting bearing alignment. These remain design decisions for a playtest.

## Runtime performance

Measurements used the production arena on Windows, GeForce RTX 2070, driver 621.01, Godot 4.7.2 OpenGL Compatibility, 1920 × 1080, 100% render scale, 65° elevation and 40 m orthographic view height. The benchmark ran first in the M03B primitive scene and then in the integrated scene, each in its own process with VSync disabled. It measured wall time between rendered frames with a fixed 1/60 s simulation step per frame. Thus FPS here is uncapped throughput. The reference switch leaves imported resources resident, so it would be unsuitable for measuring the memory difference.

Each workload ran three times. Each pass sampled 240 frames following 90 warm-up frames, or 360 warm-up frames for the default encounter. Table entries are medians of pass means, except p95, which is the median of the three within-pass 95th percentiles. Pairs are **primitive → imported**. Primitive and draw counts are Godot's full-frame counters and include scene geometry and render passes.

| Workload | Mean drones / pulses, imported | FPS | Mean ms | p95 ms | Rendered primitives | Draw calls |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Empty arena | 0 / 0 | 691 → 797 | 1.448 → 1.254 | 1.911 → 1.625 | 1,364 → 27,558 | 82 → 102 |
| Strafe and rotating aim | 0 / 0 | 729 → 725 | 1.371 → 1.379 | 2.025 → 1.825 | 1,364 → 26,467 | 82 → 102 |
| Default 30-drone schedule | 9.21 / 0.49 | 628 → 581 | 1.593 → 1.722 | 1.985 → 2.131 | 5,038 → 31,232 | 141 → 161 |
| Dense, live AI | 50 / 3.00 | 215 → 214 | 4.648 → 4.673 | 5.346 → 5.230 | 27,931 → 54,125 | 412 → 432 |
| Stress, live AI | 96 / 3.07 | 109 → 104 | 9.191 → 9.626 | 10.310 → 10.382 | 36,332 → 62,526 | 687 → 707 |
| Player firing 60/s | 0 / 119.06 | 400 → 419 | 2.498 → 2.388 | 3.283 → 2.805 | 34,137 → 60,198 | 229 → 248 |

The default encounter cost 0.129 ms more per frame and the 96-drone workload cost 0.435 ms more. The latter's three imported pass means ranged from 9.070 to 9.666 ms. Short samples varied in both directions. The clearest consistent costs are about 20 extra draw calls and **56.7 MiB more engine-reported video memory** (idle median 25.92 → 82.65 MiB). The idle row includes 26,194 more rendered primitives. GPU memory residency on lower-memory hardware and longer frame-time tails remain unmeasured. These results support keeping the current meshes for this Windows target. [Per-pass measurements](benchmark.txt) · [Benchmark script](../../tests/m03c_benchmark.gd)

## Validation and visual evidence

| Coverage | Observed result |
| --- | --- |
| T01–T08, T21, T29 | Launch, WASD, synthetic analogue movement and aim, mouse aim, stationary heading retention, independent pivots, live turn-rate change and full yaw sweep passed |
| T09–T12, T22 | Muzzle origin and direction, circle-strafing hits, adjustable cadence, minimum-radius hits, high-speed sweeps and solid-wall obstruction passed |
| T13–T15 | All cardinal walls, four corners, the player-only entrance gate, practice target and active drone retained physical contact |
| T16–T20, T23–T25 | God Mode, impact feedback, healing, defeat, restart, presets, camera settings, repeated restart and default 30-drone mouse-driven victory passed |
| T26–T30 | Rendered benchmark, M01 49/49, M02 61/61, reload of both GLBs and M03C 42/42 headless checks passed. The rendered M03C run passed those checks plus 15 image saves, 57/57 total |

The screenshots use the actual arena environment and directional light. The 17 visible meshes have six opaque textured materials, three with emission bindings. Ivory armour, teal pod panels, graphite housings, cyan gun details and orange launcher tips are distinguishable in the close view. The default zoom resolves the outline and barrel direction. Individual missile tips are tiny and can be occluded by their launchers from the rear. The slight pod dents and irregular muzzle recess documented in M03B remain visible close up. Linux rendering, a physical controller and subjective hands-on playtesting remain unverified.

| Inspection | Captures |
| --- | --- |
| Default camera, native 1920 × 1080 | [Centre of the arena](arena.jpg) · [Populated combat encounter](encounter.jpg) |
| Hull, turret and materials, closer camera | [Forward](forward.jpg) · [Sideways](sideways.jpg) · [Independent headings](independent.jpg) · [Launcher faces and armour](armour.jpg) |

## Replacing the artwork

1. Put replacement GLBs in a scanned directory. The current files are `assets/player_tank/player_tank_hull_v01.glb` and `assets/player_tank/player_tank_turret_v01.glb`. Source Blender files, the assembled reference and evidence stay in their existing Godot-excluded directories.
2. In `scenes/player/vehicle.tscn`, replace the two PackedScene references. Keep the `ImportedHull` and `ImportedTurret` instance names, their separate pivot parents, metres, +Y up and −Z forward. Set the two local mounts so their bearing centres coincide at different headings.
3. Measure the barrel tip in weapon space and set the player-local `Weapon/Muzzle` override. Verify the player sweep height, flash and health-bar clearance at default zoom. The visual script and combat code use the attachment roots, so mesh names inside new GLBs can change. Update the asset-specific validation expectations for the new segmentation.
4. Run the suites and inspect the rendered results. A variant should retain both a near-wall sweep and a hit on the smallest supported projectile radius.

### Reproduction

Run from the project root with the Godot editor executable on PATH.

```text
godot --headless --editor --import --path .
godot --headless --fixed-fps 60 --path . --script res://tests/m01.gd
godot --headless --fixed-fps 60 --path . --script res://tests/m02.gd
godot --headless --fixed-fps 60 --path . --script res://tests/m03c.gd
godot --rendering-method gl_compatibility --resolution 1920x1080 --fixed-fps 60 --path . --script res://tests/m03c.gd -- --capture
godot --rendering-method gl_compatibility --resolution 1920x1080 --disable-vsync --fixed-fps 60 --path . --script res://tests/m03c_benchmark.gd
```

To reproduce the primitive benchmark, use the same benchmark script in a checkout of baseline `72690dc`. The test harness adds the 50- and 96-drone populations in a grid and then runs their normal pursuit and attacks. The normal encounter uses the production wave schedule. Synthetic input and a deterministic seed keep the runs comparable. The full-round victory test uses the regular encounter, wave timing, player health and weapon cadence.
