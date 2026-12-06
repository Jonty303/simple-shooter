# M05A · Procedural industrial asset laboratory

The collection contains 23 portable models across ENV-001–010, with an editable Blender master for each. Four low-rust floor modules share a dark steel finish and a 4 m footprint. They include continuous trench grating, staggered armour plates, a ribbed service hatch with recessed pulls, and a short cross-drain. Three double-sided wall modules share the same charcoal finish and 4 m pitch. The ventilation module has seven angled louvres. The maintenance module has a hinged cover, quarter-turn latch and a separate junction box with twin conduits. Select **Industrial floor** to inspect the original heavily oxidised tile separately. The production arena continues to use its M04 assets.

![Complete Blender studio contact sheet](contact-sheet.png)

## Inspect in Godot

Open `scenes/environment/asset_showroom.tscn` in Godot 4.7.2 and run the current scene with **F6**. **Gameplay** uses the production camera resource at 65° elevation and 40 m orthographic size. **Overview** frames the display floor. Select a model from the list for a close view, dimensions, exported triangle count, material count and texture resolution. The wheel zooms, A/D orbit, W/S tilt, H hides the panel and L switches lighting. O and G recall the overview and gameplay views. GravTank and Flying Shark use static copies of their M04 visuals at production scale.

![Showroom in industrial lighting](godot/showroom-industrial.png)

| Inspection | Evidence |
| --- | --- |
| Whole showroom | [Neutral lighting](godot/showroom-neutral.png) · [Industrial lighting](godot/showroom-industrial.png) · [Actual gameplay distance](godot/gameplay-distance.png) |
| Scale and silhouette | [GravTank beside logistics props](godot/gravtank-logistics.png) · [Flying Shark beside storage tank](godot/shark-storage.png) |
| Connections and surfaces | [Transfer manifold](godot/transfer-manifold.png) · [Wall and deck repetition](godot/wall-deck-repeat.png) · [Dark riveted steel and grating](godot/riveted-steel-deck.png) |
| Wall and prop finishes | [Vent and maintenance panel in Godot](godot/wall-variants.png) · [Before and after under matched studio lighting](prop-weathering.png) |
| Density | [Fully framed stress yard](godot/dense-yard.png) |

## Exported inventory

Dimensions are metres in Godot X × Y × Z, with Y up. Each Views directory contains front and rear three-quarter, top and close material studies rendered from its generated mesh. Each solid has one primitive collision shape on Environment layer 1 with the dimensions shown. Pipe pieces use visual-only wrappers. The figures below come from the glTF accessors and embedded PNG headers. [Machine-readable GLB audit](asset-statistics.json) · [Editable part counts and per-GLB SHA-256](source-audit.json)

| Asset | X × Y × Z (m) | Triangles | Meshes / materials | Maps | GLB bytes | Collision | Files |
| --- | --- | ---: | ---: | --- | ---: | --- | --- |
| ENV-001 · Military supply crate | 1.2 × 0.8 × 0.8 | 1,408 | 1 / 1 | 2 × 1024² | 1,744,792 | box | [Blend](../../source_art/environment/masters/supply.blend) · [GLB](../../assets/environment/supply.glb) · [Views](views/supply/) |
| ENV-002 · Heavy cargo crate | 2 × 1.2 × 1.2 | 1,996 | 1 / 1 | 2 × 1024² | 1,776,444 | box | [Blend](../../source_art/environment/masters/cargo.blend) · [GLB](../../assets/environment/cargo.glb) · [Views](views/cargo/) |
| ENV-003 · Equipment case | 0.8 × 0.5 × 0.6 | 1,488 | 1 / 1 | 2 × 1024² | 1,749,348 | box | [Blend](../../source_art/environment/masters/equipment.blend) · [GLB](../../assets/environment/equipment.glb) · [Views](views/equipment/) |
| ENV-004 · Fuel drum | 0.6 × 0.9 × 0.6 | 1,072 | 1 / 1 | 2 × 1024² | 1,700,208 | cylinder | [Blend](../../source_art/environment/masters/fuel.blend) · [GLB](../../assets/environment/fuel.glb) · [Views](views/fuel/) |
| ENV-005 · Chemical drum | 0.6 × 0.9 × 0.6 | 1,312 | 1 / 1 | 2 × 1024² | 1,707,000 | cylinder | [Blend](../../source_art/environment/masters/chemical.blend) · [GLB](../../assets/environment/chemical.glb) · [Views](views/chemical/) |
| ENV-006 · Utility drum | 0.6 × 0.9 × 0.6 | 1,284 | 1 / 1 | 2 × 1024² | 1,701,612 | cylinder | [Blend](../../source_art/environment/masters/utility.blend) · [GLB](../../assets/environment/utility.glb) · [Views](views/utility/) |
| ENV-007 · Fuel storage tank | 3.5 × 1.8 × 1.5 | 3,964 | 1 / 2 | 2 × 1024² | 1,823,268 | box | [Blend](../../source_art/environment/masters/cistern.blend) · [GLB](../../assets/environment/cistern.glb) · [Views](views/cistern/) |
| ENV-008 · Straight | 1 × 0.417 × 0.417 | 912 | 1 / 1 | 2 × 1024² | 1,702,044 | Decorative | [Blend](../../source_art/environment/masters/straight.blend) · [GLB](../../assets/environment/straight.glb) · [Views](views/straight/) |
| ENV-008 · Elbow | 0.7085 × 0.417 × 0.7085 | 920 | 1 / 1 | 2 × 1024² | 1,699,504 | Decorative | [Blend](../../source_art/environment/masters/elbow.blend) · [GLB](../../assets/environment/elbow.glb) · [Views](views/elbow/) |
| ENV-008 · Tee | 1 × 0.417 × 0.7085 | 1,076 | 1 / 1 | 2 × 1024² | 1,712,676 | Decorative | [Blend](../../source_art/environment/masters/tee.blend) · [GLB](../../assets/environment/tee.glb) · [Views](views/tee/) |
| ENV-008 · Flange | 0.12 × 0.417 × 0.417 | 720 | 1 / 1 | 2 × 1024² | 1,697,020 | Decorative | [Blend](../../source_art/environment/masters/flange.blend) · [GLB](../../assets/environment/flange.glb) · [Views](views/flange/) |
| ENV-008 · Valve | 1 × 0.6141 × 0.417 | 1,304 | 1 / 1 | 2 × 1024² | 1,719,852 | Decorative | [Blend](../../source_art/environment/masters/valve.blend) · [GLB](../../assets/environment/valve.glb) · [Views](views/valve/) |
| ENV-008 · Gauge | 1 × 0.6773 × 0.417 | 972 | 1 / 1 | 2 × 1024² | 1,705,220 | Decorative | [Blend](../../source_art/environment/masters/gauge.blend) · [GLB](../../assets/environment/gauge.glb) · [Views](views/gauge/) |
| ENV-008 · Support | 0.27 × 0.348 × 0.5 | 332 | 1 / 1 | 2 × 1024² | 1,676,384 | Decorative | [Blend](../../source_art/environment/masters/support.blend) · [GLB](../../assets/environment/support.glb) · [Views](views/support/) |
| ENV-008 · Cap | 0.111 × 0.417 × 0.417 | 472 | 1 / 1 | 2 × 1024² | 1,683,780 | Decorative | [Blend](../../source_art/environment/masters/cap.blend) · [GLB](../../assets/environment/cap.glb) · [Views](views/cap/) |
| ENV-009 · Reinforced wall | 4 × 2.5 × 0.4 | 1,060 | 1 / 1 | 2 × 1024² | 1,333,348 | box | [Blend](../../source_art/environment/masters/bulkhead.blend) · [GLB](../../assets/environment/bulkhead.glb) · [Views](views/bulkhead/) |
| ENV-009 · Louvred ventilation wall | 4 × 2.5 × 0.4 | 1,860 | 1 / 1 | 2 × 1024² | 1,383,728 | box | [Blend](../../source_art/environment/masters/bulkhead_vent.blend) · [GLB](../../assets/environment/bulkhead_vent.glb) · [Views](views/bulkhead_vent/) |
| ENV-009 · Maintenance access wall | 4 × 2.5 × 0.4 | 1,460 | 1 / 1 | 2 × 1024² | 1,347,788 | box | [Blend](../../source_art/environment/masters/bulkhead_access.blend) · [GLB](../../assets/environment/bulkhead_access.glb) · [Views](views/bulkhead_access/) |
| ENV-010 · Industrial floor | 4 × 0.08 × 4 | 522 | 1 / 1 | 3 × 1024² | 1,521,772 | box | [Blend](../../source_art/environment/masters/deck.blend) · [GLB](../../assets/environment/deck.glb) · [Views](views/deck/) |
| ENV-010 · Clean floor | 4 × 0.08 × 4 | 522 | 1 / 1 | 3 × 1024² | 1,318,144 | box | [Blend](../../source_art/environment/masters/deck_clean.blend) · [GLB](../../assets/environment/deck_clean.glb) · [Views](views/deck_clean/) |
| ENV-010 · Staggered armour plates | 4 × 0.08 × 4 | 180 | 1 / 1 | 3 × 1024² | 1,328,316 | box | [Blend](../../source_art/environment/masters/deck_plate.blend) · [GLB](../../assets/environment/deck_plate.glb) · [Views](views/deck_plate/) |
| ENV-010 · Service hatch | 4 × 0.08 × 4 | 152 | 1 / 1 | 3 × 1024² | 1,332,152 | box | [Blend](../../source_art/environment/masters/deck_hatch.blend) · [GLB](../../assets/environment/deck_hatch.glb) · [Views](views/deck_hatch/) |
| ENV-010 · Cross-drain grate | 4 × 0.08 × 4 | 400 | 1 / 1 | 3 × 1024² | 1,236,520 | box | [Blend](../../source_art/environment/masters/deck_sump.blend) · [GLB](../../assets/environment/deck_sump.glb) · [Views](views/deck_sump/) |

The GLBs total **36,600,920 bytes (34.91 MiB)**. The compressed, packed masters total 37,809,301 bytes. The two-map assets use base colour and packed roughness/metallic. The decks add tangent-space normals. The tank uses a second material for its amber status lamp.

## Construction and regeneration

Blender 5.2.3 LTS generated the collection from Python using its bundled NumPy. The generator calls the shared box, ring-profile, tube, bolt and valve-wheel builders. These construct dimensioned meshes, assign UV coordinates and name the editable parts. The crate family builds gasketed recessed faces, corner hardware and latches. Profiled drums vary the reinforcing hoops and lid assemblies. The storage vessel combines dished heads, saddles, manway, shutoff and external piping. The floor uses actual crossbars above longitudinal bearers, with baked normal relief for rivets and traction marks.

The palette baker evaluates seeded noise, paint loss, oxide, scratches, markings and roughness in UV space. Finish cells occupy a common 1024² sheet shared by the logistics, plant and pipe families. The wall family shares its own charcoal base colour and roughness/metallic maps. Prop-specific deposits build up in lower seams and around fittings. Dry grime raises roughness, while thin oil runs lower roughness and metallic response. The drum’s vent bung and the storage tank’s manway, fill and band seats have shaped residue masks. The atlas preset’s `prop_grime` value scales the deposits. Colour, packed data and normals use separate colour-space settings. The deck baker dedicates a complete 1024² map set to each floor variant. It places rust relative to plate boundaries and fasteners, controls oil independently, and derives normals from a height field. Every master packs the maps. Each runtime export embeds its own images.

The preset supplies the palette seed, deck seed, floor weathering, pipe pitch/diameter, prop dimensions, finishes and collision type. To make a crate variant, duplicate a preset row, give it a new key and display name, set `"prototype": "supply"`, and change its finish or dimensions. Finish names include `olive`, `grey`, `red`, `yellow` and `graphite`. Override a shared colour through `atlas.colors`, for example `{"olive":[78,86,64]}`. Family construction, rib counts and panel arrangements live in the corresponding generator. Add a placement when displaying a new key in the showroom. [Preset](../../source_art/environment/presets/collection.json) · [Generator entry point](../../source_art/environment/generate.py) · [Mesh and material generators](../../source_art/environment/generators/)

Run from the project root with Blender, Godot and Python available on the command path. The Windows installation used `C:\Program Files\Blender Foundation\Blender 5.2\blender.exe` and `S:\_DEV\_binaries\Godot 4.7.2\Godot_v4.7.2-stable_win64_console.exe`. Blender is required for authoring. Godot can run the committed showroom directly after importing the GLBs.

```sh
blender -b --factory-startup --python-exit-code 1 -P source_art/environment/generate.py -- --views
python source_art/environment/prepare_runtime.py
blender -b --factory-startup --python-exit-code 1 -P source_art/environment/check_masters.py
godot --headless --editor --path . --import
godot --path . res://scenes/environment/asset_showroom.tscn
```

Pass keys after the Blender argument separator to rebuild a subset, for example `-- deck deck_clean --views`. Omit `--views` for models and masters only. Rebuild all consumers after changing a shared palette. The runtime preparation step reads all completed GLBs, validates their bounds and materials, and updates the wrapper scenes, pipe assembly and catalogue. The Windows studio sheet can be recomposed with `source_art/environment/contact_sheet.ps1`. Source art and evidence inherit or contain `.gdignore`.

An independent generation in a second project tree under `build/` reproduced all 23 final GLBs byte-for-byte on Blender 5.2.3. To repeat this check, copy the generator, generators directory and presets into a second tree with the same `source_art/environment/` layout, run the Blender generator in that tree, then pass the second project root after `--` to `check_masters.py` in the original tree. Other Blender versions can change mesh ordering, compression and glTF serialization.

## Placement and interaction

Ordinary props have identity transforms and a centred ground-contact origin. Position a crate on another by adding the lower crate's height. Wall and deck pitch are both 4 m. Place a deck at Y = −0.08 m to put its walking surface at Y = 0. Nominal solid volumes cover crates, drums, the tank, walls and floors. The tank uses its overall box footprint, including the outlets. The deck has continuous walking collision across the visual grates. Crates and walls can serve as cover. Fuel, chemical and storage equipment carry visual identities for future interactions.

The pipe kit ships in the **0.30 m diameter** class. Its general modules are centred on the pipe axis with mating faces 0.5 m from the origin. The separate collar is 0.12 m long. The cap extends 0.111 m from its single mating plane. The support sits beneath the axis. The sample manifold places its pipe centreline at Y = 0.345 m, aligning the support feet with the floor. Each connector is a named Marker3D in the wrapper.

| Component | Mating offsets in Godot metres |
| --- | --- |
| Straight, valve, gauge | Inlet (−0.5,0,0), outlet (+0.5,0,0) |
| Elbow | Inlet (−0.5,0,0), branch (0,0,−0.5) |
| Tee | Both straight faces and branch (0,0,−0.5) |
| Flange | (0,0,0) and (+0.12,0,0) |
| End cap | (0,0,0), cover extends along +X |
| Support | Origin on pipe centreline, bracket straddles the pipe |

The assembled transfer manifold demonstrates straight runs, an elbow, branch, isolating valve, gauge, collars, three capped ends and three supports. Its `LeakReference` marker identifies the branch end for future use. Every mating point in this assembly has exactly one coincident partner. [Reusable example](../../scenes/environment/transfer_manifold.tscn)

## Windows rendering benchmark

Godot **4.7.2.stable.official.ed1daf0bf**, Compatibility / OpenGL 3.3, Windows 11 Home build 26300, AMD Ryzen 7 2700X, 32 GiB-class system RAM, NVIDIA GeForce RTX 2070, driver 621.01. The standalone 1920 × 1080 window used a fixed orthographic camera, directional shadows, uncapped rendering and disabled vertical sync. The yard held **50 crates, 50 barrels, 10 tanks, six assembled manifolds, 10 walls (four armoured, three vented and three maintenance) and 60 steel floor tiles (15 of each serviced layout)**. Repeated props instantiate shared PackedScenes.

| Measurement | Observed |
| --- | ---: |
| Warm-up | 2 s / 1,374 frames |
| Measured window | 10.006 s / 8,893 frames |
| Render-loop throughput | 888.7 frames/s |
| Mean wall-clock frame time | 1.125 ms |
| 95th percentile frame-post-draw interval | 1.544 ms |
| Mean draw calls / rendered primitives per frame | 548 / 313,884 |
| Engine-reported video memory | 215.2 MiB |

The timer spans completed viewport readbacks at the sample boundaries. The percentile uses individual post-draw intervals. These results describe one stationary, fully framed prop yard. Combat, streaming, player input, effects and display presentation latency fall outside the measurement. Instancing already shares mesh resources within each prop type. Embedding the common atlas in each distinct GLB duplicates disk payload. An external shared runtime material and grouped instances are options if a production arena exceeds its memory or draw budget. [Raw measurements](performance.json) · [Benchmark script](../../tests/m05a_benchmark.gd)

## Validation and review

| Suite | Passed |
| --- | ---: |
| M01 | 49 / 49 |
| M02 | 63 / 63 |
| M03C | 46 / 46 |
| M04 | 47 / 47 |
| M05A headless | 169 / 169 |
| M05A rendered with nine showroom captures | 178 / 178 |

The rendered suite checks mesh surfaces, albedo and roughness maps, deck normals, tank emission, module sizes, paired pipe connections, per-asset focus and Environment-layer ray hits. The tenth Godot image comes from the benchmark. The source audit reopened every master and checked its part meshes, UVs, packed images and external library references.

```sh
godot --headless --fixed-fps 60 --path . --script res://tests/m05a.gd
godot --resolution 1920x1080 --rendering-method gl_compatibility --path . --script res://tests/m05a.gd -- --capture
godot --resolution 1920x1080 --rendering-method gl_compatibility --disable-vsync --max-fps 0 --path . --script res://tests/m05a_benchmark.gd
```

For the earlier suites use the headless command with `m01.gd`, `m02.gd`, `m03c.gd` and `m04.gd`. All four run through their existing gameplay entry points.

### Artistic review and limits

- Studio inspection led to external braces on the cargo crate, a ribbed equipment lid, continuous weathering over the tank ends, machined pipe faces, and a darker riveted deck with real grating. The strongest visual distinction at gameplay distance comes from crate size, drum colour, the horizontal tank silhouette and the deck channels.
- The right-hand trench grates line up through the showroom. The other three layouts interrupt the repeating seam pattern while maintaining a common steel finish. At close range the shared paint atlas stretches on narrow rails, and the baked serials and gauge dial have limited resolution. At the 40 m gameplay zoom these markings and small pipe fittings need the inspection camera to read individually.
- The full-length trench decks use 522 triangles against the provisional 300 target. The open grate accounts for the extra geometry. The equipment case, drums and several pipe pieces also exceed their provisional targets. Their latches, formed rings, curved housings and bolted connections account for the difference. The table gives actual exported counts.
- Blender logged a sampler-selection warning for the packed roughness/metallic texture. Both source channels use the same image and sampler. The binary audit and Godot material checks passed. Windows Compatibility rendering and source regeneration were exercised. Linux hardware, other GPUs and other Blender versions remain untested.
- The measured collection is ready for the developer’s artistic review. Production arena construction and active environmental hazards await a later milestone.

### Repository scope

The clean baseline was `milestone-04` at `fcf7a010578f917e35347eb7495b89daaa7b8e7e`. The implementation lives on `milestone-05` in a separate linked worktree. Additions are under `source_art/environment/`, `assets/environment/`, `scenes/environment/`, `docs/m05a/` and the two M05A scripts in `tests/`. The root README links this report. The branch diff against the M04 baseline lists every file. Production scene, settings, actor code and input configuration retain their baseline versions.
