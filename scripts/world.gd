extends Node3D

const CAR_SCENE := preload("res://scenes/vehicle.tscn")
const CAR_NAMES := ["REDLINE GT", "NIGHTFALL", "VORTEX S", "RANGER X", "STREET RS", "ECLIPSE", "THUNDER", "NOVA GT", "APEX R", "PHANTOM"]
var _ui: Node
var _car: RigidBody3D
var _car_index := 0
var _weather_index := 0
var _day_index := 0
var _day_clock := 0.28
var _sun: DirectionalLight3D
var _environment: WorldEnvironment
var _podium: MeshInstance3D
var _menu_camera: Camera3D
var _world_root: Node3D
var _is_playing := false
var _world_built := false

func _ready() -> void:
	randomize()
	_car_index = randi_range(0, CAR_NAMES.size() - 1)
	_ui = Node.new()
	_ui.set_script(load("res://scripts/ui_controller.gd"))
	add_child(_ui)
	_ui.set("car_index", _car_index)
	_ui.connect("play_requested", Callable(self, "_start_game"))
	_ui.connect("car_change_requested", Callable(self, "_change_car"))
	_ui.connect("camera_requested", Callable(self, "_toggle_camera"))
	_ui.connect("weather_requested", Callable(self, "_cycle_weather"))
	_ui.connect("day_requested", Callable(self, "_cycle_day"))
	_ui.connect("pause_requested", Callable(self, "_pause_game"))
	_ui.connect("resume_requested", Callable(self, "_resume_game"))
	_ui.connect("restart_requested", Callable(self, "_restart_game"))
	_ui.connect("menu_requested", Callable(self, "_return_to_menu"))
	_spawn_car()
	_build_podium()
	_build_showroom()

func _process(delta: float) -> void:
	if not _is_playing and is_instance_valid(_car):
		_car.rotate_y(delta * 0.42)
	if _is_playing:
		_day_clock = fposmod(_day_clock + delta / 420.0, 1.0)
		if is_instance_valid(_sun):
			_sun.rotation_degrees.x = lerpf(-12.0, -348.0, _day_clock)
			_sun.light_energy = lerpf(0.18, 1.25, (sin(TAU * _day_clock - PI * 0.5) + 1.0) * 0.5)
		if is_instance_valid(_environment) and _environment.environment:
			_environment.environment.ambient_light_energy = lerpf(0.28, 0.82, (sin(TAU * _day_clock - PI * 0.5) + 1.0) * 0.5)
		if is_instance_valid(_car):
			_ui.call("update_speed", _car.linear_velocity.length() * 3.6)

func _build_showroom() -> void:
	_menu_camera = Camera3D.new()
	_menu_camera.add_to_group("redx_showroom")
	_menu_camera.name = "ShowroomCamera"
	_menu_camera.position = Vector3(8.8, 5.4, 11.5)
	_menu_camera.fov = 43.0
	_menu_camera.current = true
	add_child(_menu_camera)
	_menu_camera.look_at(Vector3(0, 0.9, 0), Vector3.UP)
	for data in [
		[Vector3(2.5, 7.0, 4.0), Color(0.72, 0.86, 1.0), 2.2, 18.0],
		[Vector3(-5.0, 4.5, -3.0), Color(0.08, 0.58, 1.0), 3.0, 15.0],
		[Vector3(5.0, 3.5, -4.0), Color(1.0, 0.22, 0.08), 2.0, 12.0]
	]:
		var light := OmniLight3D.new()
		light.position = data[0]
		light.light_color = data[1]
		light.light_energy = data[2]
		light.omni_range = data[3]
		light.add_to_group("redx_showroom")
		add_child(light)
	var floor := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(80, 80)
	floor.mesh = floor_mesh
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.018, 0.028, 0.042)
	floor_mat.metallic = 0.32
	floor_mat.roughness = 0.3
	floor.material_override = floor_mat
	floor.add_to_group("redx_showroom")
	floor.position.y = -0.31
	add_child(floor)
	var wall := MeshInstance3D.new()
	var wall_mesh := PlaneMesh.new()
	wall_mesh.size = Vector2(80, 28)
	wall.mesh = wall_mesh
	wall.add_to_group("redx_showroom")
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.012, 0.022, 0.036)
	wall.material_override = wall_mat
	wall.position = Vector3(0, 13.5, -8.0)
	add_child(wall)

func _build_podium() -> void:
	_podium = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 3.2
	mesh.bottom_radius = 3.5
	mesh.height = 0.42
	mesh.radial_segments = 64
	_podium.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.035, 0.055, 0.075)
	mat.metallic = 0.68
	mat.roughness = 0.25
	_podium.material_override = mat
	_podium.position = Vector3(0, -0.05, 0)
	_podium.add_to_group("redx_showroom")
	add_child(_podium)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 3.36
	ring_mesh.outer_radius = 3.43
	ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.98, 0.24, 0.1)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.8, 0.12, 0.035)
	ring_mat.emission_energy_multiplier = 1.2
	ring.material_override = ring_mat
	ring.position.y = 0.18
	ring.add_to_group("redx_showroom")
	add_child(ring)

func _spawn_car() -> void:
	if is_instance_valid(_car):
		_car.queue_free()
	_car = CAR_SCENE.instantiate()
	_car.set("car_index", _car_index)
	add_child(_car)
	_car.global_position = Vector3(0, 0.55 if not _is_playing else 0.1, 0)
	_car.freeze = not _is_playing
	_car.linear_velocity = Vector3.ZERO
	_car.angular_velocity = Vector3.ZERO
	_car.call_deferred("set_menu_camera", not _is_playing)

func _change_car(direction: int) -> void:
	_car_index = posmod(_car_index + direction, CAR_NAMES.size())
	_spawn_car()
	if _ui:
		_ui.car_index = _car_index

func _toggle_camera() -> void:
	if is_instance_valid(_car):
		_car.call("toggle_camera")

func _cycle_weather() -> void:
	_weather_index = (_weather_index + 1) % 3
	var weather := get_node_or_null("WeatherController")
	if weather:
		weather.call("set_weather", _weather_index)

func _cycle_day() -> void:
	_day_index = (_day_index + 1) % 3
	_day_clock = [0.28, 0.52, 0.78][_day_index]
	if is_instance_valid(_sun):
		_sun.rotation_degrees.x = [-48.0, -5.0, -155.0][_day_index]

func _start_game() -> void:
	if not _world_built:
		_build_test_world()
		_sun = get_node_or_null("Sun")
		_environment = get_node_or_null("WorldEnvironment")
		_world_built = true
		if is_instance_valid(_podium):
			_podium.visible = false
	_is_playing = true
	if is_instance_valid(_menu_camera):
		_menu_camera.current = false
	_world_root.visible = true
	for node in get_tree().get_nodes_in_group("redx_showroom"):
		if node is VisualInstance3D:
			node.visible = false
	if is_instance_valid(_car):
		_car.freeze = false
		_car.global_position = Vector3(0, 0.6, 0)
		_car.rotation = Vector3.ZERO
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
		_car.call_deferred("set_menu_camera", false)
	_ui.call("show_hud")

func _pause_game() -> void:
	_is_playing = false
	if is_instance_valid(_car):
		_car.freeze = true

func _resume_game() -> void:
	_is_playing = true
	if is_instance_valid(_car):
		_car.freeze = false
		_car.call_deferred("set_menu_camera", false)

func _restart_game() -> void:
	if is_instance_valid(_car):
		_car.freeze = false
		_car.global_position = Vector3(0, 0.6, 0)
		_car.rotation = Vector3.ZERO
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
	_is_playing = true

func _return_to_menu() -> void:
	_is_playing = false
	if is_instance_valid(_car):
		_car.freeze = true
		_car.global_position = Vector3(0, 0.55, 0)
		_car.rotation = Vector3.ZERO
		_car.call_deferred("set_menu_camera", true)
	if is_instance_valid(_podium):
		_podium.visible = true
	if is_instance_valid(_menu_camera):
		_menu_camera.current = true
	if is_instance_valid(_world_root):
		_world_root.visible = false
	for node in get_tree().get_nodes_in_group("redx_showroom"):
		if node is VisualInstance3D:
			node.visible = true

func _build_test_world() -> void:
	_world_root = Node3D.new()
	_world_root.name = "PlayableWorld"
	_world_root.visible = false
	add_child(_world_root)
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	_world_root.add_child(ground)
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(480, 480)
	ground_mesh.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.105, 0.19, 0.12)
	grass.roughness = 1.0
	ground_mesh.material_override = grass
	ground.add_child(ground_mesh)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(480, 1, 480)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.5
	ground.add_child(floor_shape)
	_build_road()
	_build_road_network()
	_build_lamps()
	_build_trees()
	_build_city_edge()
	_build_mountains()
	_build_city_details()
	_build_roadside_props()
	_build_coast_and_hills()
	_build_intersection()

func _build_road() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.055, 0.062, 0.072)
	asphalt.roughness = 0.92
	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(13, 0.12, 420)
	road.mesh = road_mesh
	road.material_override = asphalt
	road.position.y = 0.03
	_world_root.add_child(road)
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.94, 0.82)
	for z in range(-205, 206, 10):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.16, 0.025, 4.5)
		stripe.mesh = stripe_mesh
		stripe.material_override = line_mat
		stripe.position = Vector3(0, 0.105, z)
		_world_root.add_child(stripe)
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.82, 0.82, 0.78)
	for x in [-6.25, 6.25]:
		var edge := MeshInstance3D.new()
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.12, 0.035, 420)
		edge.mesh = edge_mesh
		edge.material_override = edge_mat
		edge.position = Vector3(x, 0.11, 0)
		_world_root.add_child(edge)

func _build_road_network() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.052, 0.06, 0.07)
	asphalt.roughness = 0.94
	var marking := StandardMaterial3D.new()
	marking.albedo_color = Color(0.88, 0.86, 0.72)
	for z in [-138.0, -48.0, 58.0, 148.0]:
		var road := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(300, 0.13, 10)
		road.mesh = mesh
		road.material_override = asphalt
		road.position = Vector3(36, 0.035, z)
		_world_root.add_child(road)
		for x in range(-90, 181, 12):
			var dash := MeshInstance3D.new()
			var dm := BoxMesh.new()
			dm.size = Vector3(5.0, 0.025, 0.14)
			dash.mesh = dm
			dash.material_override = marking
			dash.position = Vector3(float(x), 0.12, z)
			_world_root.add_child(dash)
	for i in range(12):
		var segment := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(11.0, 0.13, 18.0)
		segment.mesh = mesh
		segment.material_override = asphalt
		segment.position = Vector3(90.0 + float(i) * 4.0, 0.04, -105.0 + float(i) * 16.0)
		segment.rotation.y = deg_to_rad(-12.0)
		_world_root.add_child(segment)

func _build_lamps() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.12, 0.14, 0.17)
	pole_mat.metallic = 0.7
	for z in range(-200, 201, 20):
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.07
			pole_mesh.bottom_radius = 0.1
			pole_mesh.height = 6.0
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(side * 8.8, 3.0, z)
			_world_root.add_child(pole)
			var arm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(1.5, 0.08, 0.08)
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = Vector3(side * 8.1, 5.8, z)
			_world_root.add_child(arm)
			var bulb := MeshInstance3D.new()
			var bulb_mesh := BoxMesh.new()
			bulb_mesh.size = Vector3(0.42, 0.09, 0.25)
			bulb.mesh = bulb_mesh
			var glow := StandardMaterial3D.new()
			glow.albedo_color = Color(1.0, 0.82, 0.55)
			glow.emission_enabled = true
			glow.emission = Color(1.0, 0.68, 0.32)
			glow.emission_energy_multiplier = 1.3
			bulb.material_override = glow
			bulb.position = Vector3(side * 7.45, 5.72, z)
			_world_root.add_child(bulb)

func _build_trees() -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.19, 0.105, 0.055)
	var leaf_colors := [Color(0.055, 0.22, 0.105), Color(0.09, 0.28, 0.12), Color(0.16, 0.3, 0.09)]
	for i in range(100):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -96.0 + float(i) * 4.0
		var x := side * (17.0 + float(i % 5) * 4.0)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.18
		trunk_mesh.bottom_radius = 0.28
		trunk_mesh.height = 2.6
		trunk.mesh = trunk_mesh
		trunk.material_override = trunk_mat
		trunk.position = Vector3(x, 1.3, z)
		_world_root.add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.65
		crown_mesh.height = 3.3
		crown.mesh = crown_mesh
		var leaf_mat := StandardMaterial3D.new()
		leaf_mat.albedo_color = leaf_colors[i % leaf_colors.size()]
		crown.material_override = leaf_mat
		crown.position = Vector3(x, 3.35, z)
		crown.scale = Vector3(1.0, 1.15, 1.0)
		_world_root.add_child(crown)

func _build_city_edge() -> void:
	var building_colors := [Color(0.22, 0.25, 0.29), Color(0.32, 0.29, 0.25), Color(0.24, 0.3, 0.34), Color(0.38, 0.34, 0.29)]
	for i in range(12):
		var building := MeshInstance3D.new()
		var building_mesh := BoxMesh.new()
		building_mesh.size = Vector3(7.0 + float(i % 3), 8.0 + float(i % 4) * 2.5, 7.0)
		building.mesh = building_mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = building_colors[i % building_colors.size()]
		material.roughness = 0.82
		building.material_override = material
		building.position = Vector3(-30.0 - float(i % 2) * 9.0, building_mesh.size.y * 0.5, -65.0 + float(i) * 14.0)
		_world_root.add_child(building)

func _build_mountains() -> void:
	var rock_colors := [Color(0.31, 0.36, 0.39), Color(0.39, 0.43, 0.44), Color(0.27, 0.32, 0.35)]
	for i in range(15):
		var mountain := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 12.0 + float(i % 4) * 3.0
		mesh.height = 24.0 + float(i % 5) * 5.0
		mesh.radial_segments = 7
		mountain.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = rock_colors[i % rock_colors.size()]
		mat.roughness = 1.0
		mountain.material_override = mat
		mountain.position = Vector3(-100.0 + float(i) * 14.0, mesh.height * 0.42, -125.0 - float(i % 3) * 9.0)
		_world_root.add_child(mountain)
		var snow := MeshInstance3D.new()
		var cap := CylinderMesh.new()
		cap.top_radius = 0.0
		cap.bottom_radius = mesh.bottom_radius * 0.31
		cap.height = mesh.height * 0.29
		cap.radial_segments = 7
		snow.mesh = cap
		var snow_mat := StandardMaterial3D.new()
		snow_mat.albedo_color = Color(0.78, 0.84, 0.88)
		snow_mat.roughness = 0.95
		snow.material_override = snow_mat
		snow.position = mountain.position + Vector3(0, mesh.height * 0.34, 0)
		_world_root.add_child(snow)

func _build_city_details() -> void:
	var window_mat := StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.13, 0.29, 0.38)
	window_mat.metallic = 0.18
	window_mat.roughness = 0.24
	var lit_window := StandardMaterial3D.new()
	lit_window.albedo_color = Color(0.92, 0.68, 0.34)
	lit_window.emission_enabled = true
	lit_window.emission = Color(0.8, 0.38, 0.12)
	lit_window.emission_energy_multiplier = 0.35
	for i in range(12):
		var x := -30.0 - float(i % 2) * 9.0
		var z := -65.0 + float(i) * 14.0
		var height := 8.0 + float(i % 4) * 2.5
		for floor_index in range(2, int(height / 2.0)):
			for column in range(2):
				var window := MeshInstance3D.new()
				var pane := BoxMesh.new()
				pane.size = Vector3(0.72, 0.9, 0.07)
				window.mesh = pane
				window.material_override = lit_window if (i + floor_index + column) % 7 == 0 else window_mat
				window.position = Vector3(x + (float(column) - 0.5) * 2.5, float(floor_index) * 2.0, z - 3.56)
				_world_root.add_child(window)
		var roof := MeshInstance3D.new()
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(7.8 + float(i % 3), 0.28, 7.8)
		roof.mesh = roof_mesh
		var roof_mat := StandardMaterial3D.new()
		roof_mat.albedo_color = Color(0.12, 0.16, 0.2) if i % 2 == 0 else Color(0.28, 0.12, 0.1)
		roof.material_override = roof_mat
		roof.position = Vector3(x, height + 0.12, z)
		_world_root.add_child(roof)

func _build_roadside_props() -> void:
	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color(0.48, 0.5, 0.49)
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.34, 0.38, 0.4)
	rail_mat.metallic = 0.62
	for side in [-1.0, 1.0]:
		var curb := MeshInstance3D.new()
		var curb_mesh := BoxMesh.new()
		curb_mesh.size = Vector3(0.75, 0.18, 420.0)
		curb.mesh = curb_mesh
		curb.material_override = curb_mat
		curb.position = Vector3(side * 7.0, 0.02, 0)
		_world_root.add_child(curb)
		for z in range(-200, 201, 10):
			var post := MeshInstance3D.new()
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.12, 0.62, 0.12)
			post.mesh = post_mesh
			post.material_override = rail_mat
			post.position = Vector3(side * 9.2, 0.34, z)
			_world_root.add_child(post)
		var rail := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.12, 0.14, 420.0)
		rail.mesh = rail_mesh
		rail.material_override = rail_mat
		rail.position = Vector3(side * 9.2, 0.65, 0)
		_world_root.add_child(rail)

func _build_coast_and_hills() -> void:
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.72, 0.62, 0.42)
	sand.roughness = 0.95
	var beach := MeshInstance3D.new()
	var beach_mesh := PlaneMesh.new()
	beach_mesh.size = Vector2(58, 420)
	beach.mesh = beach_mesh
	beach.material_override = sand
	beach.position = Vector3(78, 0.015, 0)
	_world_root.add_child(beach)
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(70, 420)
	water.mesh = water_mesh
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.035, 0.29, 0.43)
	water_mat.metallic = 0.18
	water_mat.roughness = 0.19
	water.material_override = water_mat
	water.position = Vector3(142, -0.12, 0)
	_world_root.add_child(water)
	var hill_mat := StandardMaterial3D.new()
	hill_mat.albedo_color = Color(0.18, 0.31, 0.16)
	hill_mat.roughness = 1.0
	for i in range(12):
		var hill := MeshInstance3D.new()
		var hill_mesh := SphereMesh.new()
		hill_mesh.radius = 10.0 + float(i % 4) * 3.0
		hill_mesh.height = hill_mesh.radius * 1.1
		hill.mesh = hill_mesh
		hill.material_override = hill_mat
		hill.scale = Vector3(1.5, 0.7, 1.2)
		hill.position = Vector3(-62.0 - float(i % 3) * 8.0, 0.0, -100.0 + float(i) * 18.0)
		_world_root.add_child(hill)
	var palm_trunk := StandardMaterial3D.new()
	palm_trunk.albedo_color = Color(0.38, 0.23, 0.11)
	var palm_leaf := StandardMaterial3D.new()
	palm_leaf.albedo_color = Color(0.08, 0.32, 0.16)
	for i in range(21):
		var z := -78.0 + float(i) * 19.0
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.13
		trunk_mesh.bottom_radius = 0.22
		trunk_mesh.height = 5.0
		trunk.mesh = trunk_mesh
		trunk.material_override = palm_trunk
		trunk.position = Vector3(55.0 + float(i % 2) * 5.0, 2.5, z)
		_world_root.add_child(trunk)
		for frond in range(5):
			var leaf := MeshInstance3D.new()
			var leaf_mesh := BoxMesh.new()
			leaf_mesh.size = Vector3(0.18, 0.08, 2.7)
			leaf.mesh = leaf_mesh
			leaf.material_override = palm_leaf
			leaf.position = Vector3(trunk.position.x, 5.0, z)
			leaf.rotation.y = TAU * float(frond) / 5.0
			leaf.rotation.x = -0.28
			_world_root.add_child(leaf)

func _build_intersection() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.055, 0.062, 0.072)
	asphalt.roughness = 0.92
	var branch := MeshInstance3D.new()
	var branch_mesh := BoxMesh.new()
	branch_mesh.size = Vector3(45, 0.12, 9)
	branch.mesh = branch_mesh
	branch.material_override = asphalt
	branch.position = Vector3(-20, 0.04, -38)
	_world_root.add_child(branch)
	var marking := StandardMaterial3D.new()
	marking.albedo_color = Color(0.93, 0.91, 0.8)
	for i in range(5):
		var dash := MeshInstance3D.new()
		var dash_mesh := BoxMesh.new()
		dash_mesh.size = Vector3(3.4, 0.025, 0.14)
		dash.mesh = dash_mesh
		dash.material_override = marking
		dash.position = Vector3(-38.0 + float(i) * 8.0, 0.115, -38)
		_world_root.add_child(dash)
