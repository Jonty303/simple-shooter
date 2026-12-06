# M03B · Player hover tank

The prepared tank has a stationary chassis and bearing socket, and a separately usable turret carrying the main cannon, both launcher housings and twelve individually editable missiles. The three GLBs contain their textures. Godot 4.7.2 reproduced the Blender assembly from the two runtime pieces and rendered it under the M02 arena lighting.

![Source and master at the same scale, lighting and camera angles](views/comparison.png)

## Deliverables and environment

| File | Use | Bytes |
| --- | --- | ---: |
| [player_tank_v01.blend](../../source_art/player_tank/player_tank_v01.blend) | Editable, full-resolution master in neutral pose | 5,971,942 |
| [player_tank_hull_v01.glb](../../assets/player_tank/player_tank_hull_v01.glb) | Stationary visual | 1,493,936 |
| [player_tank_turret_v01.glb](../../assets/player_tank/player_tank_turret_v01.glb) | Rotating visual, origin at bearing | 2,044,608 |
| [player_tank_assembled_v01.glb](../../source_art/player_tank/player_tank_assembled_v01.glb) | Complete reference, origin at hull underside | 3,538,428 |

Prepared on Windows build 26300 using Blender 5.2.3 LTS at `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe`. The source opened in background mode with factory settings and embedded Python. Godot `4.7.2.stable.official.ed1daf0bf` ran OpenGL 3.3 Compatibility on a GeForce RTX 2070, driver 621.01. All tools were already installed.

The local `milestone-03` worktree starts at `milestone-02` commit `d7abd7ee9c49218f9680b123abf14020edf8b134` in `Jonty303/simple-shooter`. New files comprise the four assets above, the two runtime import settings, the scripts in `source_art/player_tank`, this report, the four JSON audits and the PNG evidence in `views`. Three new `.gdignore` files exclude the editable art, evidence and the legacy Blender-source directory from Godot scanning. Future runtime assets belong in a scanned directory such as `assets/player_tank`. All baseline tracked files retain their original bytes. The original blend's Git blob is `b1155c468a105a374648581ce5eb637ddf6cfb9c`, verified against both the baseline and the working file.

## Measurements

| Metric | Committed source | Editable master | Runtime, hull + turret |
| --- | ---: | ---: | ---: |
| Mesh objects | 17 | 17 | 2 + 15 |
| Vertices | 22,763 | 22,750 | 20,877 + 10,080 |
| Faces / evaluated triangles | 33,404 | 33,395 | 24,111 + 9,284 |
| Assigned materials | 17 | 17 | 2 + 4 |
| Base colour dimensions | 128²–4096² | 128²–4096² | 640²–2048² |
| Emission dimensions | None | 128² and 1024² | 640² and 1024² |
| File size, bytes | 5,654,499 | 5,971,942 | 3,538,544 |

The GLB vertex count includes vertices split for UVs and hard normals. All three assets preserve the same triangles at base detail. The measured source exceeds both the Tripo estimate and the provisional 25,000-triangle ceiling. Removing about a quarter of the mesh would put the thin connectors, muzzle rim and launcher openings at risk. The runtime reduction comes from texture size and material sharing. Frame time and VRAM for this asset in a live round remain unmeasured.

## Source inspection and repairs

The source scene contained a camera, a light, an empty named `ROOT`, and 17 visible mesh children. All mesh origins were at world zero with identity transforms, one UV layer, one material each and no modifiers. All faces were smooth with custom normals. The scene also contained one unused material. The complete per-object inventory includes transforms, bounds, image bindings, hidden flags, topology and signed shell volumes. [Source audit](source-audit.json) · [Master audit](master-audit.json)

The raw meshes contained 554 islands and 6,036 coincident vertices. Matching points within each mesh at 0.0000001 source units in a diagnostic copy reduced the count to 21 geometric islands. Most splits follow imported seams. The probe found six boundary edges, two inconsistent edges and zero degenerate faces or loose vertices. The two small negative-volume shells in the bearing socket and turret are enclosed cavities. All 23 and 139 of their respective vertices tested inside their surrounding shells, with zero surface crossings.

The working scene discards the source camera and light. Two small reconstruction fragments were removed by selecting complete isolated islands within measured bounds. One was an eight-triangle speck beside the chassis connector. The other was a single face inside missile 225. These changes removed nine triangles and thirteen stored vertices. The remaining geometric islands include the original mechanical bodies and inner cavities. The master keeps the UV splits and the fused pod connectors. A tiny folded patch on the source front pod retains three boundary edges and two winding inconsistencies in the welded diagnostic copy. At the intended camera distance its repair would have little visible benefit.

The flat clay render exposes triangulation across broad surfaces. The original smoothed clay render softens the cannon housing, pod shoulders and panel transitions. The master uses a 38° crease threshold on the main body, gun and launcher, and 45° on smaller parts. Corner normals are averaged across consistently oriented adjacent faces, including coincident UV seam edges, weighted by corner angle and face area to the power 0.35. The topology stays editable. Dents on the teal front panels, the irregular dark muzzle recess and slightly uneven pod outlets are visible close up. The cleaned shading retains the muzzle lip and the original silhouette. [Source clay](views/source-clay.png) · [Flat diagnostic](views/source-clay-flat.png) · [Master clay](views/master-clay.png) · [Source underside](views/source-underside.png) · [Master underside](views/master-underside.png) · [Source rear](views/source-rear.png) · [Master rear](views/master-rear.png)

## Materials and textures

The source supplied 17 packed sRGB JPEG albedos and scalar Principled materials. Painted lights and shadows were baked into these images. There were no normal, metallic, roughness or emissive maps, linked libraries or missing external image dependencies. Alpha was 1, metallic 0 and roughness 0.90. The master retains every original-resolution albedo and adds 14 packed emission maps. Roughness is 0.62 on armour, gun and launcher and 0.70 on the bearing and missiles. A neutral 0.68 linear base-colour multiplier on the three painted bodies leaves room for highlights under the arena key light. The GLB stores this as a standard material factor.

Cyan emission uses a brightness and colour mask on the gun. The hull mask also uses the UV triangles belonging to the nose and low propulsion outlets to protect painted teal panels. Orange emission is confined to the twelve missile textures. The emission strength is 0.8. All materials export opaque and use standard glTF colour textures and scalar factors. [Source material appearance](views/source-front.png) · [Finished material appearance](views/master-front.png) · [Godot Compatibility](views/godot-neutral.png)

The master keeps a 4096² chassis, a 2048² gun, three 1024² maps and twelve 128² missile albedos. The runtime chassis uses 2048². The runtime missile albedos and emission masks each occupy one 640² atlas with 128² tiles and 16-pixel edge padding. All twelve meshes keep their pivots. This reduces 17 assigned materials to six across the complete vehicle. The assembled GLB contains nine embedded images. The hull contains three and the turret six. Godot's import settings keep images embedded in imported scenes. [GLB measurements and image dimensions](glb-audit.json)

## Hierarchy, orientation and mount

| Source segment | Master group and function |
| --- | --- |
| 10, 7 | `Player_Tank/Hull` holds the chassis with all four pods and the stationary socket |
| 9, 33, 8 | `Player_Tank/Turret_Pivot` holds the collar, fused main cannon and turret body, and combined twin launcher |
| 77, 78, 88, 90, 94, 95, 98, 99, 101, 102, 103, 225 | Twelve individually named missile children under the turret pivot |

The master uses metres, +Z up and +Y forward. The source faced −Y. A uniform 1.8× scale and a half-turn were baked into the geometry. The exported frame is +Y up and −Z forward, with unit node scales and translation-only local transforms. The hull origin lies on the underside, horizontally centred on the chassis footprint. The turret origin lies on the bearing axis. [Hull](views/master-hull.png) · [Turret](views/master-turret.png)

| Neutral bounds in metres | Width | Length | Height |
| --- | ---: | ---: | ---: |
| Hull, pods and stationary socket | 1.705 | 1.765 | 0.625 |
| Turret, gun, launchers and missiles | 0.601 | 1.699 | 0.525 |
| Complete vehicle | 1.705 | 1.772 | 1.040 |

### M03C attachment instructions

For a standalone visual assembly, instance the hull at identity. Place the turret at **(−0.012600, 0.574200, +0.169231) m** relative to that hull origin, with zero rotation and unit scale. Positive Z is aft. Godot matched every mesh's world bounds to the assembled reference with a maximum corner difference of 0.0000000 m.

For the existing M02 actor, use the following **instance-local offsets**. They centre the bearing on the actor's yaw axis so the hull can turn beneath the independently aimed turret.

| Parent | Visual child | Local position in Godot metres |
| --- | --- | --- |
| `HullPivot/HullModel` | Hull GLB | (+0.012600, 0, −0.169231) |
| `TurretPivot/TurretModel` | Turret GLB | (0, −0.025800, 0) |

Both instances use identity rotation and unit scale. M02 already raises `HullModel` by 0.25 m and `TurretPivot` by 0.85 m. These offsets place the bearing at actor height 0.8242 m. Four independent hull headings with a 75° aim offset kept the bearing and turret origins aligned to within 0.00001 m in Godot.

During M03C, replace the placeholder visual children and suppress the duplicate geometry under `Weapon/WeaponModel`. Keep the gameplay cannon, muzzle marker, flash, health bar and independent pivots. The artwork already includes the full barrel. The visual muzzle is approximately (+0.011, +0.235, −1.05) m in turret-GLB space. This places it about 0.21 m above the existing gameplay marker's height. Use that difference to review flash alignment during integration. The M02 marker remains authoritative for firing.

| Other visual references | Approximate Godot coordinates in metres |
| --- | --- |
| Left / right launcher face centres, hull-local, neutral | (−0.163, 0.946, +0.457) / (+0.125, 0.943, +0.458) |
| Front left / right pod centres, hull-local | (−0.721, 0.226, −0.509) / (+0.715, 0.221, −0.522) |
| Rear left / right pod centres, hull-local | (−0.723, 0.303, +0.487) / (+0.724, 0.289, +0.481) |
| Top of launcher above actor / existing health-bar anchor height | 1.290 / 1.450, giving 0.160 m vertical clearance |

The collision cylinder has radius 0.83 m. The artwork is close to the placeholder's 1.8 m length but wider than its 1.4 m span. Its outermost pod corner is 1.140 m from the footprint centre, or 1.265 m from the actor after bearing alignment. The visual corners therefore overhang collision, especially on the forward pods. Preserve the uniform proportions and check wall contact during M03C. A requirement for *every* corner to fit the cylinder would need a scale of about 0.656× about the bearing and a corresponding mount-height adjustment. M03B retains the measured full-size model and the existing gameplay collider.

## Rotation and Godot evidence

![Turret sampled every 45 degrees with fixed chassis and camera](views/rotation.png)

All eight inspected headings retain both launchers and their missiles. The cannon clears the armour and propulsion pods. The closed bearing remains visible when the turret exposes the rear deck. A separate triangle-intersection sweep tested 360 individual degree positions. Crossings occur between the socket and collar, chassis and collar, and socket and lower turret body. All are at the mount, within 0.279 m of its axis as measured to the furthest vertex of an intersecting moving face. No other moving and stationary mesh pair crossed. The master and reference are saved at zero yaw. [Intersection measurements](rotation-audit.json) · [Godot 90° yaw](views/godot-yaw-090.png)

The Godot inspection used the actual M02 environment and directional light in an isolated scene. At 65° elevation and 40 m orthographic height in a 1920 × 1080 viewport, the tank occupies about 50 pixels across. A crosswise barrel, the four pods and the hull's front-to-rear colour blocks remain readable. The orange tips are clear in close-up and merge into small accents at gameplay distance. The sample below is a native-pixel crop. Linux hardware, in-round movement readability, flash placement and visual wall contact still need M03C playtesting. [Gameplay-distance capture](views/godot-gameplay-1to1.png)

Both regression suites completed with zero failures, M01 **49/49** and M02 **61/61**. The final Godot inspection passed resource loading, base colour and emission bindings, muzzle direction, split/reference assembly, yaw and visual mount checks. It exited without resource errors. No build or Web export was produced.

## Reproduce from the repository root

Use Blender 5.2.3 LTS, Godot 4.7.2 and Python 3. The following PowerShell commands assume the executables are on PATH. All Blender writes target the prepared files or inspection output. The checked-in Tripo blend is the pre-cleanup checkpoint. The saved master is the checkpoint preceding runtime atlas packing and downsampling.

```powershell
$art = 'source_art/player_tank'
$source = 'assets/models/Tripo_GravTank.blend'
$master = "$art/player_tank_v01.blend"
blender -b --factory-startup --disable-autoexec $source --python-exit-code 2 --python "$art/audit.py"
blender -b --factory-startup --disable-autoexec $source --python-exit-code 2 --python "$art/views.py"
blender -b --factory-startup --disable-autoexec $source --python-exit-code 2 --python "$art/prepare.py"
blender -b --factory-startup --disable-autoexec $master --python-exit-code 2 --python "$art/audit.py"
blender -b --factory-startup --disable-autoexec $master --python-exit-code 2 --python "$art/views.py"
blender -b --factory-startup --disable-autoexec $master --python-exit-code 2 --python "$art/sweep.py"
python "$art/check_glb.py"
& "./$art/review_sheets.ps1"
godot --headless --editor --import --path .
godot --rendering-method gl_compatibility --windowed --resolution 640x480 --path . --script "res://$art/inspect_godot.gd"
godot --headless --fixed-fps 60 --path . --script res://tests/m01.gd
godot --headless --fixed-fps 60 --path . --script res://tests/m02.gd
```

For a variant, start with its own read-only inventory and matched inspection views. Identify the actual bearing, pod and weapon segments before adapting the source-specific IDs, fragment bounds, scale or emissive regions in `prepare.py`. Repeat the exported-bounds comparison and yaw sweep after changing any of these.
