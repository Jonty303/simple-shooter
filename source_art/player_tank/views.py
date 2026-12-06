"""Orthographic inspection rig. Works on the committed source or the prepared master."""
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/m03b/views"
OUT.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
source = Path(bpy.data.filepath).stem == "Tripo_GravTank"
prefix = "source" if source else "master"
if source:
    root = bpy.data.objects["ROOT"]
    # Present source in the same physical frame as the working asset.
    root.matrix_world = Matrix.Diagonal(Vector((-1.8,-1.8,1.8,1))) @ Matrix.Translation((0,-0.001783,0))
for o in list(scene.objects):
    if o.type in {"CAMERA","LIGHT"}:
        bpy.data.objects.remove(o, do_unlink=True)
scene.render.engine = 'CYCLES'
scene.cycles.samples = 6
scene.cycles.use_denoising = True
scene.render.resolution_x = 640
scene.render.resolution_y = 512
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.film_transparent = False
scene.view_settings.view_transform = 'AgX'
scene.world = bpy.data.worlds.new("Inspection studio")
scene.world.use_nodes = True
scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (.18,.21,.25,1)
scene.world.node_tree.nodes.get("Background").inputs[1].default_value = .65
target = Vector((0,0,.49))
def aim(o):
    o.rotation_euler = (target-o.location).to_track_quat('-Z','Y').to_euler()
for pos, watts, size in [((3,4,5),370,4),((-4,0,3),240,3),((0,-4,3),280,3),((0,0,-4),80,3)]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    light = bpy.context.object
    light.data.energy, light.data.shape, light.data.size = watts,'DISK',size
    aim(light)
bpy.ops.object.camera_add()
camera = bpy.context.object
scene.camera = camera
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 2.9
views = dict(front=(3,4,2.8),rear=(-3,-4,2.8),top=(0,.00001,5),side=(5,0,0),underside=(1.4,1,-5))
def capture(label, direction):
    camera.location = target + Vector(direction).normalized()*5
    aim(camera)
    scene.render.filepath = str(OUT / f"{prefix}-{label}.png")
    bpy.ops.render.render(write_still=True)
for label, direction in views.items():
    capture(label,direction)
clay = bpy.data.materials.new("Diagnostic clay")
clay.diffuse_color = (.42,.42,.42,1)
scene.view_layers[0].material_override = clay
capture("clay", views["front"])
if source:
    for o in scene.objects:
        if o.type=='MESH':
            for f in o.data.polygons:
                f.use_smooth=False
    capture("clay-flat",views["front"])
else:
    scene.view_layers[0].material_override = None
    turret = bpy.data.objects["Turret_Pivot"]
    for angle in range(0,360,45):
        turret.rotation_euler.z = math.radians(angle)
        capture(f"yaw-{angle:03}",views["front"])
    turret.rotation_euler.z = 0
    hull = bpy.data.objects["Hull"]
    for hidden, label in [(turret,"hull"),(hull,"turret")]:
        for child in hidden.children_recursive:
            child.hide_render=True
        capture(label,views["front"])
        for child in hidden.children_recursive:
            child.hide_render=False
