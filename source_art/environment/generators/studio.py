"""Render front, reverse, plan and cropped finish studies from the source geometry."""
import bpy
from mathutils import Vector

def render(key, folder, extent):
    scene=bpy.context.scene
    low,high=(Vector(p) for p in extent)
    center=(low+high)/2
    span=max(high-low)
    scene.render.engine="CYCLES"
    scene.cycles.samples=5
    scene.cycles.use_denoising=True
    scene.render.resolution_x,scene.render.resolution_y=480,384
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform="AgX"
    scene.world=bpy.data.worlds.new("Softbox room")
    scene.world.use_nodes=True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.30,.34,.39,1)
    for xyz,power in [((-2,-3,5),510),((4,1,3),360),((-2,3,1.8),240)]:
        bpy.ops.object.light_add(type="AREA",location=center+Vector(xyz)*span)
        lamp=bpy.context.object
        lamp.data.energy=power*span**2
        lamp.data.shape="DISK"
        lamp.data.size=3*span
        lamp.rotation_euler=(center-lamp.location).to_track_quat("-Z","Y").to_euler()
    bpy.ops.mesh.primitive_plane_add(size=200*span,location=(0,0,low.z-.002))
    ground=bpy.data.materials.new("Studio sweep")
    ground.diffuse_color=(.085,.10,.105,1)
    bpy.context.object.data.materials.append(ground)
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.data.type="ORTHO"
    cam.data.clip_start=.001
    target=folder/key
    target.mkdir(parents=True,exist_ok=True)
    for name,vec in [("front",(1.3,-2,1.43)),("rear",(-1.5,2,1.14)),("top",(0,-.0001,3)),("detail",(.64,-1.1,1.5))]:
        direction=Vector(vec).normalized()
        focus=center.copy()
        if name=="detail":
            focus.z+=.22*(high.z-low.z)
        cam.location=focus+direction*(span*4)
        cam.rotation_euler=(-direction).to_track_quat("-Z","Y").to_euler()
        cam.data.ortho_scale=span*(.72 if name=="detail" else 1.62)
        scene.render.filepath=str(target/(name+".png"))
        bpy.ops.render.render(write_still=True)
