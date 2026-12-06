"""Inspect exported GLBs side by side at the projected size of a drone in the arena."""
from pathlib import Path
import bpy
import sys
root=Path(__file__).resolve().parents[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
for index, path in enumerate([root/"build/m04-candidates/shark-0.5.glb",root/"assets/flying_shark/flying_shark_v01.glb",root/"build/m04-candidates/shark-1.0.glb"]):
    bpy.ops.import_scene.gltf(filepath=str(path))
    for obj in bpy.context.selected_objects:
        if obj.parent is None:
            obj.location.x += (index-1)*1.55
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.world=bpy.data.worlds.new("Neutral")
scene.world.color=(.32,.32,.32)
bpy.ops.object.light_add(type="AREA",location=(0,1,4))
bpy.context.object.data.energy=240
bpy.context.object.data.size=5
from mathutils import Vector
bpy.ops.object.camera_add(location=(0,-2.25,5))
cam=scene.camera=bpy.context.object
cam.rotation_euler=(Vector((0,0,.45))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=4.8
scene.render.resolution_percentage=100
for w,h,name in [(640,230,"detail"),(130,50,"gameplay")]:
    scene.render.resolution_x,scene.render.resolution_y=w,h
    scene.render.filepath=str(root/f"docs/m04/views/candidates-{name}.png")
    bpy.ops.render.render(write_still=True)
