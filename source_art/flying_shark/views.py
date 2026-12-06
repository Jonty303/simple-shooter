"""Render a consistent inspection turntable. Blender +Y is gameplay forward after preparation."""
from pathlib import Path
import bpy
from mathutils import Vector

scene = bpy.context.scene
root = Path(__file__).resolve().parents[2]
prefix = Path(bpy.data.filepath).stem
objects = [o for o in scene.objects if o.type == "MESH"]
points = [o.matrix_world @ Vector(p) for o in objects for p in o.bound_box]
center = Vector([(min(p[k] for p in points)+max(p[k] for p in points))/2 for k in range(3)])
width = max(max(p[k] for p in points)-min(p[k] for p in points) for k in range(3))
for obj in list(scene.objects):
    if obj.type in {"LIGHT","CAMERA"}:
        bpy.data.objects.remove(obj,do_unlink=True)
def aim(obj):
    obj.rotation_euler = (center-obj.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine = 'CYCLES'
scene.cycles.samples = 4
scene.cycles.use_denoising = True
scene.view_settings.view_transform = 'AgX'
scene.render.resolution_x, scene.render.resolution_y = 384, 320
scene.render.resolution_percentage = 100
scene.world = bpy.data.worlds.new("Studio")
scene.world.use_nodes = True
scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (.23,.26,.31,1)
for direction, power in [((2,3,4),430),((-3,-2,3),330),((0,1,-3),130)]:
    bpy.ops.object.light_add(type="AREA", location=center+Vector(direction))
    lamp = bpy.context.object
    lamp.data.energy, lamp.data.size = power, 4
    aim(lamp)
bpy.ops.object.camera_add()
cam=scene.camera=bpy.context.object
cam.data.type="ORTHO"
cam.data.ortho_scale=width*1.35
out=root/"docs/m04/views"
out.mkdir(parents=True,exist_ok=True)
for name,d in {"top":(0,0.0001,4),"bottom":(0,0.0001,-4),"front":(0,4,0),"rear":(0,-4,0),"side":(4,0,0),"three-quarter":(2,3,2)}.items():
    direction=Vector(d)
    if prefix == 'Tripo_FlyingShark':
        direction.x *= -1
        direction.y *= -1
    cam.location=center+direction
    aim(cam)
    scene.render.filepath=str(out/(prefix+"-"+name+".png"))
    bpy.ops.render.render(write_still=True)
