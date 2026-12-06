# Simple Shooter

M01 is a playable vehicle and pulse-cannon test range. Import `project.godot` in Godot 4.7.2 on Windows or Linux and press **F5**. The player starts at the centre of the M00 arena. Three orange practice targets count hits. Their counters and the white impact flash let you compare weapon settings between runs.

## Controls

| Action | Keyboard and mouse | Joypad |
| --- | --- | --- |
| Move | Physical WASD | Left stick |
| Aim | Move the cursor | Right stick |
| Fire | Hold left mouse | Deflect the right stick, or use the right trigger |
| Pause / resume | Escape | Start / Menu |
| Open / close dev panel | F1 or click **Dev panel** | Back / View |
| Restart arena | R | **Debug → Restart arena** |

Movement and aim are independent. Move the mouse or click to take over aiming from a controller. Releasing the right stick holds the turret heading. The trigger fires along that heading. Stick magnitudes are radial, with default movement and aim dead zones of 0.15 and 0.20. The camera projects the cursor onto a horizontal plane at turret height.

## Dev panel

Opening the panel pauses the simulation. Select **Player**, **Input**, **Weapon**, **Camera** or **Debug** from the selector. Use the mouse, or navigate with the D-pad and confirm with the primary controller button. Release held gameplay controls before re-engaging them after a pause.

| Section | Controls |
| --- | --- |
| Player | Maximum speed, acceleration, deceleration and independent hull and turret turn speeds |
| Input | Movement and aim dead zones, automatic right-stick fire |
| Weapon | Nominal damage, shots per second, pulse speed, lifetime, collision radius, visual scale, colour, spread and muzzle flash intensity |
| Camera | Elevation, orthographic view height, camera reset, 3D render scale and standalone window size |
| Debug | FPS, collision outlines, velocity, active aim device, projectile count, shots fired, total hits, statistics reset, projectile clearing, player repositioning and arena restart |

A smaller camera view height zooms in. Camera and resolution changes preview while paused. Standalone desktop runs offer window sizes that fit the current screen. The embedded editor controls its own window dimensions.

**Save** writes the current tuning to `user://m01-settings.json`. **Load** restores it, including camera, 3D render scale and debug flags. **Defaults** restores the project resource values. Window dimensions follow the host session. A missing or incompatible file restores defaults and displays a diagnostic. Each new game session starts from the project defaults. Restarting the arena within a session retains the current tuning and clears all shots, impacts and counters.

To compare weapons, hold the cursor on the nearest target and fire. In **Weapon**, change the rate from 4 to 10 shots/s and resume. Newly fired pulses use the edited values. Use **Debug → Reset target statistics** to start a new sample, or turn on **Show telemetry in arena** for live counts.

## Scenes and simulation

| Location | Responsibility |
| --- | --- |
| `scenes/arena/arena.tscn`, `scripts/arena/` | M00 geometry and fixed camera, spawn markers, player-only entrance gate, targets and world-space projectile/effect containers |
| `scenes/player/vehicle.tscn`, `scripts/player/` | Floating CharacterBody3D, input interpretation, acceleration and independently rotating sibling pivots |
| `scenes/combat/pulse_cannon.tscn` | Reusable weapon, barrel, muzzle marker, flash and elapsed-time fire cadence |
| `scenes/combat/pulse.tscn`, `scripts/combat/energy_pulse.gd` | Per-shot direction, speed, damage, lifetime, radius, appearance, source and faction |
| `scenes/combat/practice_target.tscn` | Indestructible target with per-instance flash, hit counter and nominal damage tally |
| `scripts/config/`, `resources/defaults/` | Typed defaults and runtime copies. The same exported field ranges drive the Inspector, panel and saved-file validation |
| `scenes/ui/dev_view.tscn`, `scripts/ui/dev_view.gd` | Section selector, live settings, pause handling and telemetry |

The 56 × 36 metre floor is on the X/Z plane. A player-only gate spans the four-metre north entrance. The camera starts at 65° with a 40-metre vertical view. The reference viewport and default game window are 1920 × 1080. Input is resolved relative to the camera. The vehicle accelerates toward its desired velocity in physics time, slides against obstacles, and turns each pivot along the shortest angular path.

Each shot uses the muzzle's actual world transform, then applies a uniform random yaw within the configured spread to either side. The cannon checks elapsed simulation time even between trigger presses. Each pulse sweeps a sphere along the barrel path and each subsequent movement segment, clipping the last segment to its remaining lifetime. This catches a nearby wall even when the barrel projects through it. Projectiles expire on their first impact or at the end of their lifetime.

| Collision layer | M01 use |
| --- | --- |
| 1 · Environment | Floor, apron and walls |
| 2 · Player | Vehicle body. Its mask includes Environment, target bodies and the entrance gate |
| 3 · Enemies | Stationary practice target bodies for projectile queries |
| 4 · Player projectiles | Reserved layer name. Pulses use swept queries against layers 1 and 3, exclude the shooter, and have no physical body |
| 7 · Triggers | Player-only entrance barrier. Projectiles can pass through the doorway |

## Replacing placeholder art

Import a GLB under `assets/models/`. Use metres, +Y up and −Z forward. Open `scenes/player/vehicle.tscn` and replace the mesh children under `HullPivot/HullModel` or `TurretPivot/TurretModel`. Align the hull to the hover offset and centre the turret on its rotation pivot. For the barrel, open `scenes/combat/pulse_cannon.tscn` and replace the children of `WeaponModel`. Align its attachment at the weapon origin and move the sibling `Muzzle` marker to its tip.

Keep the pivots, muzzle, simplified collision shape and reserved `HealthBarAnchor` as gameplay nodes. The vehicle root stays level. The hull and turret visuals can be swapped independently without changing input, movement or weapon code.

## Tests

From the repository root, use the Godot 4.7.2 editor binary on your PATH, or substitute its local path.

```text
godot --headless --editor --import --path .
godot --headless --fixed-fps 60 --path . --script res://tests/m01.gd
```

The regression suite covers work-package scenarios T01–T23 using physics ticks and synthetic input. It writes a temporary, separately named preset under `user://`. In the editor, also drive around a target while holding aim, try low turret speed while strafing, compare camera angles, and pause while holding fire. For a hardware controller check, exercise both sticks near centre and at full deflection and navigate the panel with View and the D-pad.

On Windows, Godot `4.7.2.stable.official.ed1daf0bf` passed 49 automated checks. The default cannon fired 40 shots in ten simulated seconds. At 20 shots/s it fired 1,200 shots in 60 simulated seconds with a two-second lifetime, peaking at 40 live shots in once-per-second samples. A 100 m/s pulse hit a two-centimetre obstacle offset from its centreline. The rendered Compatibility run on an RTX 2070 showed the arena, muzzle, pulses, hit counters and panel. An independent-flash check caught a shared target material during development and passed after the fix. Linux and physical joypad feel remain manual validation items.

## Roadmap

M00 established the arena, input map, typed resources and Compatibility renderer. Its previous Windows and desktop Web export checks are historical. Development and testing now take place directly within Godot on Windows and Linux. Executable exports, Web exports and iPad validation are deferred.

M01 covers player, weapon and test-range tools. M02 is reserved for enemy AI, spawning, health and damage. M03 is reserved for Tripo3D integration.
