extends Node3D

const CATALOG = preload("res://scenes/environment/catalog.gd").ASSETS
const GAME_CAMERA = preload("res://resources/defaults/camera.tres")
const MANIFOLD = preload("res://scenes/environment/transfer_manifold.tscn")
const HULL = preload("res://assets/player_tank/player_tank_hull_v01.glb")
const TURRET = preload("res://assets/player_tank/player_tank_turret_v01.glb")
const SHARK = preload("res://assets/flying_shark/flying_shark_v01.glb")
# Rows run from the bulkhead toward the camera. The serviced trench forms one continuous run.
const FLOOR_ROWS := [
    ["deck_sump", "deck_plate", "deck_hatch", "deck_clean"],
    ["deck_hatch", "deck_sump", "deck_plate", "deck_clean"],
    ["deck_plate", "deck_hatch", "deck_sump", "deck_clean"]
]
const PLACEMENTS := {
	"supply": Vector3(-7.1,0,-1.60), "cargo": Vector3(-5.15,0,-1.60),
	"equipment": Vector3(-7.1,0,.30), "fuel": Vector3(-2.90,0,-1.36),
	"chemical": Vector3(-1.92,0,-1.36), "utility": Vector3(-.94,0,-1.36),
	"cistern": Vector3(3.15,0,-1.4), "straight": Vector3(-7.2,.23,2.65),
	"elbow": Vector3(-5.48,.23,2.65), "tee": Vector3(-3.76,.23,2.65),
	"flange": Vector3(-2.10,.23,2.65), "valve": Vector3(-7.2,.23,4.25),
	"gauge": Vector3(-5.48,.23,4.25), "support": Vector3(-3.76,.345,4.25),
	"cap": Vector3(-2.1,.23,4.25),
	# Keep the heavily oxidised sample available through the inspection selector.
	"deck": Vector3(96,-.08,0)
}
var items := {}
var camera: Camera3D
var target := Vector3.ZERO
var yaw := 0.0
var elevation := 65.0
var industrial := false
var selection: OptionButton
var info: Label
var light_button: Button
var tray: PanelContainer
var labels: Node3D

func _ready() -> void:
	camera = $Camera
	$Environment.environment = Environment.new()
	labels = Node3D.new()
	add_child(labels)
	for iz in FLOOR_ROWS.size():
		for ix in FLOOR_ROWS[iz].size():
			var floor_key: String = FLOOR_ROWS[iz][ix]
			var tile := place(floor_key,Vector3(ix*4-6,-.08,iz*4-4))
			items[floor_key] = tile
	var wall_row := ["bulkhead","bulkhead_vent","bulkhead_access","bulkhead"]
	for i in wall_row.size():
		var key: String = wall_row[i]
		var wall := place(key,Vector3(4*i-6,0,-4.55))
		if not items.has(key):
			items[key] = wall
	for key in PLACEMENTS:
		if not items.has(key):
			items[key] = place(key,PLACEMENTS[key])
	place("supply",Vector3(-7.1,.80,-1.6))
	place("equipment",Vector3(-6.12,0,.30),.35)
	var tank := Node3D.new()
	add_child(tank)
	tank.position = Vector3(-4,0,.58)
	tank.rotation.y = -.42
	visual(HULL,tank,Vector3(.0126,.25,-.169231))
	visual(TURRET,tank,Vector3(0,.8242,0))
	var shark := visual(SHARK,self,Vector3(6.38,0,-1.35))
	shark.rotation.y = -.48
	var assembly := visual(MANIFOLD,self,Vector3(3.7,0,4.23))
	items.manifold = assembly
	for row in [["01—03   LOGISTICS",-6.4,1.45],["04—06   DRUMS",-1.46,-.38],
			["07   STORAGE",3.1,.03],["FLYING SHARK",6.4,-.54],
			["GRAVTANK",-3.85,1.77],["08   TRANSFER MANIFOLD",3.65,5.0]]:
		floor_label(row[0],Vector3(row[1],.018,row[2]),.009)
	for key in ["straight","elbow","tee","flange","valve","gauge","support","cap"]:
		var point: Vector3 = PLACEMENTS[key]
		floor_label(key.to_upper(),Vector3(point.x,.018,point.z+.53),.0065)
	build_panel()
	set_lighting(false)
	game_view()

func visual(asset: PackedScene, parent: Node3D, pos: Vector3) -> Node3D:
	var node := asset.instantiate() as Node3D
	parent.add_child(node)
	node.position = pos
	return node

func place(key: String, pos: Vector3, angle := 0.0) -> Node3D:
	var node := visual(load("res://scenes/environment/%s.tscn" % key),self,pos)
	node.rotation.y = angle
	return node

func floor_label(caption: String, pos: Vector3, pixel: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 32
	label.pixel_size = pixel
	label.outline_size = 2
	label.modulate = Color("#e0d5ad")
	label.rotation.x = -PI/2
	labels.add_child(label)
	label.position = pos

func button(row: HBoxContainer, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.pressed.connect(action)
	row.add_child(b)
	return b

func build_panel() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	tray = PanelContainer.new()
	layer.add_child(tray)
	tray.position = Vector2(24,24)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,12)
	tray.add_child(margin)
	var col := VBoxContainer.new()
	margin.add_child(col)
	var title := Label.new()
	title.text = "M05A   /   INDUSTRIAL ASSET LAB"
	col.add_child(title)
	selection = OptionButton.new()
	selection.add_item("Select an asset to inspect")
	for a in CATALOG:
		selection.add_item("%s   %s" % [a.id,a.name])
	selection.add_item("ENV-008   Assembled transfer manifold")
	selection.item_selected.connect(inspect)
	col.add_child(selection)
	info = Label.new()
	info.add_theme_font_size_override("font_size",15)
	col.add_child(info)
	var row := HBoxContainer.new()
	col.add_child(row)
	button(row,"Overview",overview)
	button(row,"Gameplay",game_view)
	light_button = button(row,"Industrial light",func(): set_lighting(not industrial))
	var hint := Label.new()
	hint.text = "Wheel  zoom     A/D  orbit     W/S  tilt     H  panel"
	hint.add_theme_font_size_override("font_size",14)
	col.add_child(hint)

func set_lighting(dark: bool) -> void:
	industrial = dark
	var env: Environment = $Environment.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#222a2c") if dark else Color("#444d50")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#849ba8") if dark else Color("#e2e5e6")
	env.ambient_light_energy = .65 if dark else .88
	$Key.light_color = Color("#e9bc8b") if dark else Color("#fff5e9")
	$Key.light_energy = 1.20 if dark else 1.05
	$Fill.light_color = Color("#84a6a9") if dark else Color("#dbe4ed")
	$Fill.light_energy = .35 if dark else .32
	light_button.text = "Neutral light" if dark else "Industrial light"

func frame(point: Vector3, height: float, pitch: float, bearing: float) -> void:
	target = point
	elevation = clampf(pitch,12,89)
	yaw = bearing
	camera.size = clampf(height,.65,65)
	var e := deg_to_rad(elevation)
	camera.position = target+32*Vector3(sin(yaw)*cos(e),sin(e),cos(yaw)*cos(e))
	camera.look_at(target)

func game_view() -> void:
	frame(Vector3(0,0,-.8),GAME_CAMERA.orthographic_size,GAME_CAMERA.elevation_degrees,0)
	selection.select(0)
	info.text = "Gameplay camera   ·   %.0f m   /   %.0f°" % [camera.size,elevation]

func overview() -> void:
	frame(Vector3(0,.4,.15),14.0,52,.075)
	selection.select(0)
	info.text = "Collection overview"

func inspect(index: int) -> void:
	if index==0:
		overview()
		return
	if index>CATALOG.size():
		frame(items.manifold.position+Vector3(-.12,.40,-.68),4,39,.28)
		info.text = "0.30 m pipe diameter   ·   1 m module pitch"
		return
	var a: Dictionary = CATALOG[index-1]
	var dims: Array = a.size
	var pos: Vector3 = items[a.key].position
	if a.id=="ENV-010":
		pos.y += .08
	elif a.key=="supply":
		pos.y += .40
	elif a.key not in ["straight","elbow","tee","flange","valve","gauge","support","cap"]:
		pos.y += float(dims[1])*.5
	frame(pos,maxf(float(dims.max())*1.62,1.18),38,.49)
	info.text = "%.2f × %.2f × %.2f m  (X/Y/Z)\n%d tris   ·   %d material(s)   ·   1024² maps" % [
		dims[0],dims[1],dims[2],a.triangles,a.materials]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			frame(target,camera.size*.83,elevation,yaw)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			frame(target,camera.size/ .83,elevation,yaw)
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_A: frame(target,camera.size,elevation,yaw-.15)
			KEY_D: frame(target,camera.size,elevation,yaw+.15)
			KEY_W: frame(target,camera.size,elevation+5,yaw)
			KEY_S: frame(target,camera.size,elevation-5,yaw)
			KEY_H: tray.visible = not tray.visible
			KEY_O: overview()
			KEY_G: game_view()
			KEY_L: set_lighting(not industrial)
