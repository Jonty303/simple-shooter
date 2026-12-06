# Simple Shooter

M00 is a runnable 3D blockout for a twin-stick arena shooter. Open `project.godot` in Godot 4.7.2 and press **F6** with `scenes/arena/arena.tscn` open, or **F5** from anywhere in the project.

## Arena review

The playable floor measures 28 × 18 metres on the X/Z plane. One Godot unit represents one metre. The cyan marks surround `PlayerSpawn` at the origin. The four-metre opening in the north wall leads to `EnemySpawn` at (0, 0, −10.5), facing into the room. The floor, entry apron and walls use simple box collisions on the Environment layer.

The fixed orthographic camera looks down at 65° with a 22-metre vertical view. Edit `resources/defaults/camera.tres` in the Inspector and rerun to review a different angle or scale. A directional light and ambient fill illuminate the room. The 1920 × 1080 reference frame keeps its aspect ratio when resized.

## Project layout

| Location | Contents |
| --- | --- |
| `scenes/arena/` | Main scene, primitive meshes, lighting, collisions and spawn markers |
| `scripts/arena/` | Fixed camera setup |
| `scripts/config/` | Typed player, weapon, enemy, encounter, camera and debug resources |
| `resources/defaults/` | Inspector-editable defaults for all six resource types |
| `assets/models/`, `assets/materials/`, `assets/textures/` | Reserved for imported art |
| `build/` | Local exports, excluded from Godot import and Git |

## Input map

Open **Dev panel** in the running arena with the on-screen button, **F1**, or controller **View/Back**. Adjust elevation and view height while watching the arena. A smaller view height zooms in. **Reset camera** restores the angle and size from the camera resource. These adjustments last for the current run.

**3D render scale** adjusts the arena's rendering resolution from 50% to 100% and keeps the panel text at the display resolution. Standalone windowed Windows runs also offer window-size presets from 960 × 540 through 1920 × 1080 that fit the current screen. In Web and embedded editor runs the window readout follows the host size.

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move | Physical WASD | Left stick |
| Aim | Cursor position, to be consumed by the player controller | Right stick |
| Fire | Left mouse button | Right trigger |
| Pause | Escape | Start/Menu |
| Developer panel | F1 | Back/View |
| Restart | R | — |

Stick actions use a 0.2 dead zone. M00 defines these bindings for later gameplay. Cursor aiming and automatic fire on right-stick deflection belong to player and weapon implementation.

## Export and run

Run these PowerShell commands from the repository root. The Windows preset embeds the game data in one x86-64 executable. The Web preset uses single-threaded WebAssembly and WebGL 2.

```powershell
$godot = 'S:\_DEV\_binaries\Godot 4.7.2\Godot_v4.7.2-stable_win64_console.exe'
New-Item -Force -ItemType Directory -Path build/windows, build/web | Out-Null
& $godot --headless --editor --import --path .
& $godot --headless --path . --export-release 'Windows Desktop'
& $godot --headless --path . --export-release Web
```

Launch `build/windows/SimpleShooter.exe` for native review. To review the Web build locally, run `python -m http.server 8000 --bind 127.0.0.1 --directory build/web` and open `http://127.0.0.1:8000/index.html`.

## M00 validation

- Godot reported `4.7.2.stable.official.ed1daf0bf`. Both release exports succeeded with the installed 4.7.2 templates.
- The Windows executable rendered four 1280 × 720 frames using OpenGL Compatibility on a GeForce RTX 2070 and exited successfully.
- Desktop Chrome loaded the Web export over localhost, started a single-threaded WebGL 2 canvas and rendered the arena. The browser recorded no runtime errors.
- Headless scene checks confirmed the active orthographic camera, visibility of all four wall corners and the apron, a clear path through the entrance, collision on either side, and floor support at both spawn markers. All six typed defaults loaded. Godot matched the configured key, mouse, stick, trigger and controller-button events.
- Physical iPad/Safari and hands-on controller tests remain pending. The milestone ends at the empty arena.
