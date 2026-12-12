extends Node3D

const CAR_SCENE := preload("res://scenes/vehicle.tscn")
const CAR_NAMES := ["REDLINE GT", "NIGHTFALL R", "VORTEX X", "APEX SEDAN", "STREET SEDAN", "ECLIPSE SUV", "THUNDER SUV", "NOVA VAN", "CARGO SPORT", "TITAN TRUCK"]
var _ui: Node
var _car: RigidBody3D
var _car_index := 0
var _weather_index := 0
var _day_index := 0
var _day_clock := 0.28
var _sun: DirectionalLight3D
var _environment: WorldEnvironment
var _reflection_probe: ReflectionProbe
var _podium: MeshInstance3D
var _menu_camera: Camera3D
var _world_root: Node3D
var _is_playing := false
var _world_built := false

func _ready() -> void:
	get_tree().create_timer(0.5).timeout.connect(_initialize_game, CONNECT_ONE_SHOT)

func _initialize_game() -> void:
	randomize()
	# Start with the dedicated sports coupe instead of a random van/truck/SUV.
	_car_index = 0
	_ui = Node.new()
	_ui.name = "RedXUI"
	_ui.set_script(load("res://scripts/ui_controller.gd"))
	add_child(_ui)
	_ui.set("car_index", _car_index)
	_ui.connect("play_requested", Callable(self, "_start_game"))
	_ui.connect("car_change_requested", Callable(self, "_change_car"))
	_ui.connect("car_selected", Callable(self, "_select_car"))
	_ui.connect("garage_requested", Callable(self, "_open_garage"))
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
			if is_instance_valid(_reflection_probe):
				_reflection_probe.global_position = _car.global_position + Vector3(0, 4.0, 0)

func _build_showroom() -> void:
	_menu_camera = Camera3D.new()
	_menu_camera.add_to_group("redx_showroom")
	_menu_camera.name = "ShowroomCamera"
	_menu_camera.position = Vector3(8.8, 5.4, 11.5)
	_menu_camera.fov = 43.0
	# Activated after the camera is attached to the scene tree.
	_menu_camera.rotation = Vector3(-0.30, 0.65, 0)
	add_child(_menu_camera)
	_menu_camera.make_current()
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

func _activate_showroom_camera() -> void:
	if is_instance_valid(_menu_camera) and _menu_camera.is_inside_tree():
		_menu_camera.make_current()

func _build_podium() -> void:
	_podium = MeshInstance3D.new()
	_podium.name = "CarPodium"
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
		remove_child(_car)
		_car.queue_free()
	_car = CAR_SCENE.instantiate()
	_car.set("car_index", _car_index)
	_car.set("menu_mode", not _is_playing)
	_car.position = Vector3(0, 0.18 if not _is_playing else 0.65, 0)
	add_child(_car)
	_car.freeze = not _is_playing
	_car.linear_velocity = Vector3.ZERO
	_car.angular_velocity = Vector3.ZERO

func _open_garage() -> void:
	_is_playing = false
	if is_instance_valid(_car):
		_car.freeze = true
		_car.call_deferred("set_menu_camera", true)
	if is_instance_valid(_world_root):
		_world_root.visible = false
	for node in get_tree().get_nodes_in_group("redx_showroom"):
		if node is VisualInstance3D:
			node.visible = true
	if is_instance_valid(_menu_camera):
		_menu_camera.make_current()
	if _ui:
		_ui.call("show_garage")

func _select_car(index: int) -> void:
	_car_index = clampi(index, 0, CAR_NAMES.size() - 1)
	_spawn_car()
	if _ui:
		_ui.set("car_index", _car_index)
	if is_instance_valid(_menu_camera):
		_menu_camera.make_current()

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
		_car.global_position = Vector3(0, 0.18, 0)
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



func _world_material(color: Color, metallic := 0.0, roughness := 0.65) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _world_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _world_cylinder(parent: Node3D, top_radius: float, bottom_radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = 10
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _world_cone(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, segments := 12) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _world_sphere(parent: Node3D, radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_road_segment(a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var direction := b - a
	var segment := _world_box(_world_root, Vector3(width, 0.16, direction.length()), (a + b) * 0.5, material)
	segment.rotation.y = atan2(direction.x, direction.z)

func _terrain_height(x: float, z: float) -> float:
	# Explicit shoreline: beach is level, sea floor drops below the water plane.
	if absf(x - 3650.0) < 14.0:
		return 0.0
	if x >= 3900.0 and x <= 4400.0:
		return -0.08
	if x > 4400.0:
		return -8.0
	# Keep all designed road corridors level and continuous.
	var road_flat := absf(x) < 10.0
	for road_x in [-3000.0, -1000.0, 1000.0, 3000.0]:
		road_flat = road_flat or absf(x - road_x) < 13.0
	for road_z in [-3000.0, -1000.0, 1000.0, 3000.0, -220.0, -80.0, 80.0, 220.0]:
		road_flat = road_flat or absf(z - road_z) < 13.0
	if road_flat:
		return 0.0
	var hills := sin(x * 0.010 + z * 0.006) * 2.6 + cos(z * 0.014 - x * 0.008) * 1.8
	var west_hills := clampf((-x - 95.0) / 185.0, 0.0, 1.0)
	var west_ridges := west_hills * (sin(z * 0.012) * 11.0 + cos(z * 0.021) * 4.0)
	var south_rise := clampf((z - 175.0) / 180.0, 0.0, 1.0) * (sin(x * 0.014) * 5.0 + 3.5)
	return hills + west_ridges + south_rise

func _near_road(x: float, z: float, margin: float) -> bool:
	if absf(x) < 7.0 + margin:
		return true
	for road_x in [-3000.0, -1000.0, 1000.0, 3000.0, 3650.0]:
		if absf(x - road_x) < 11.0 + margin:
			return true
	for road_z in [-3000.0, -1000.0, 1000.0, 3000.0]:
		if absf(z - road_z) < 11.0 + margin:
			return true
	for road_z in [-220.0, -80.0, 80.0, 220.0]:
		if absf(z - road_z) < 5.5 + margin:
			return true
	# Scenic links are checked by point-to-segment distance, not by a loose rectangle.
	for segment in [
		[Vector2(-245, -330), Vector2(-155, -220)],
		[Vector2(150, -220), Vector2(285, -115)],
		[Vector2(-265, 220), Vector2(-175, 330)],
		[Vector2(155, 220), Vector2(285, 320)]
	]:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		var p := Vector2(x, z)
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if p.distance_to(a + ab * t) < 5.0 + margin:
			return true
	return false

func _inside_city_clearance(x: float, z: float, margin: float) -> bool:
	return x > -222.0 - margin and x < -65.0 + margin and z > -205.0 - margin and z < 180.0 + margin

func _valid_landmark_site(x: float, z: float, clearance: float) -> bool:
	if absf(x) > 4900.0 or absf(z) > 4900.0:
		return false
	if x > 220.0 or _near_road(x, z, clearance):
		return false
	if _inside_city_clearance(x, z, clearance):
		return false
	return true

func _build_lighting_environment() -> void:
	# A real directional sun drives lighting and the procedural sky.
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	_sun.light_color = Color(1.0, 0.91, 0.78)
	_sun.light_energy = 1.25
	var mobile := OS.has_feature("mobile")
	_sun.shadow_enabled = true
	if mobile:
		# One compact shadow range avoids the four-cascade cost on phones.
		_sun.directional_shadow_max_distance = 65.0
	else:
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_sun.directional_shadow_max_distance = 180.0
		_sun.directional_shadow_split_1 = 0.08
		_sun.directional_shadow_split_2 = 0.22
		_sun.directional_shadow_split_3 = 0.52
	add_child(_sun)

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.10, 0.28, 0.52)
	sky_material.sky_horizon_color = Color(0.62, 0.78, 0.92)
	sky_material.ground_bottom_color = Color(0.045, 0.055, 0.065)
	sky_material.ground_horizon_color = Color(0.32, 0.39, 0.43)
	sky_material.sun_angle_max = 12.0
	sky_material.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_material
	_environment = WorldEnvironment.new()
	_environment.name = "WorldEnvironment"
	_environment.environment = Environment.new()
	_environment.environment.background_mode = Environment.BG_SKY
	_environment.environment.sky = sky
	_environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.environment.ambient_light_energy = 0.72
	# Forward+ screen-space reflections provide view-dependent road/body reflections.
	# Screen-space reflections and SDFGI are desktop-only: both are too costly
	# for mid-range mobile GPUs and are not supported by the mobile renderer.
	if not OS.has_feature("mobile"):
		_environment.environment.ssr_enabled = true
		_environment.environment.ssr_max_steps = 64
		_environment.environment.ssr_fade_in = 0.12
		_environment.environment.ssr_fade_out = 2.0
		_environment.environment.ssr_depth_tolerance = 0.2
		_environment.environment.sdfgi_enabled = true
		_environment.environment.sdfgi_use_occlusion = true
		_environment.environment.sdfgi_bounce_feedback = 0.55
	_environment.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_environment.environment.tonemap_exposure = 1.0
	add_child(_environment)

func _build_test_world() -> void:
	_build_lighting_environment()
	_world_root = Node3D.new()
	_world_root.name = "PlayableWorld"
	_world_root.visible = false
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Full-resolution terrain on desktop; a smaller matching heightmap on Android.
	var terrain_res := 180 if OS.has_feature("mobile") else 400
	const HALF := 5000.0
	var step := HALF * 2.0 / float(terrain_res)
	for zi in range(terrain_res):
		for xi in range(terrain_res):
			var x0 := -HALF + float(xi) * step
			var x1 := x0 + step
			var z0 := -HALF + float(zi) * step
			var z1 := z0 + step
			var p00 := Vector3(x0, _terrain_height(x0, z0), z0)
			var p10 := Vector3(x1, _terrain_height(x1, z0), z0)
			var p01 := Vector3(x0, _terrain_height(x0, z1), z1)
			var p11 := Vector3(x1, _terrain_height(x1, z1), z1)
			surface.add_vertex(p00); surface.add_vertex(p01); surface.add_vertex(p10)
			surface.add_vertex(p10); surface.add_vertex(p01); surface.add_vertex(p11)
	surface.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.mesh = surface.commit()
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.16, 0.25, 0.14)
	grass.roughness = 1.0
	terrain.material_override = grass
	ground.add_child(terrain)
	var heights := PackedFloat32Array()
	for zi in range(terrain_res + 1):
		for xi in range(terrain_res + 1):
			heights.append(_terrain_height(-HALF + float(xi) * step, -HALF + float(zi) * step))
	var collision := CollisionShape3D.new()
	var heightmap := HeightMapShape3D.new()
	heightmap.map_width = terrain_res + 1
	heightmap.map_depth = terrain_res + 1
	heightmap.map_data = heights
	collision.name = "TerrainCollision"
	collision.shape = heightmap
	collision.scale = Vector3(step, 1.0, step)
	ground.add_child(collision)
	_world_root.add_child(ground)
	_build_road()
	_build_road_network()
	_build_lamps()
	_build_trees()
	_build_city_edge()
	_build_city_details()
	_build_mountains()
	_build_roadside_props()
	_build_coast_and_hills()
	_build_intersection()
	_build_environment_detail()
	_build_large_region_network()
	_build_remote_forests()
	_build_satellite_locations()
	add_child(_world_root)
	# Realtime reflection probes are expensive on phones; keep them desktop-only.
	if not OS.has_feature("mobile"):
		_reflection_probe = ReflectionProbe.new()
		_reflection_probe.name = "VehicleReflectionProbe"
		_reflection_probe.position = Vector3(0, 4.0, 0)
		_reflection_probe.size = Vector3(48.0, 24.0, 48.0)
		_reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE
		_world_root.add_child(_reflection_probe)

func _build_road() -> void:
	var asphalt := _world_material(Color(0.045, 0.052, 0.061), 0.0, 0.94)
	var road := _world_box(_world_root, Vector3(14.0, 0.16, 10000.0), Vector3(0, 0.02, 0), asphalt)
	road.name = "CoastalHighway"
	var edge_mat := _world_material(Color(0.82, 0.81, 0.74))
	var line_mat := _world_material(Color(0.96, 0.78, 0.22))
	for x in [-6.75, 6.75]:
		_world_box(_world_root, Vector3(0.16, 0.035, 10000.0), Vector3(x, 0.12, 0), edge_mat)
	for z in range(-4950, 4951, 120 if OS.has_feature("mobile") else 60):
		_world_box(_world_root, Vector3(0.18, 0.035, 5.2), Vector3(0, 0.13, float(z)), line_mat)

func _build_road_network() -> void:
	var asphalt := _world_material(Color(0.052, 0.059, 0.067), 0.0, 0.95)
	var marking := _world_material(Color(0.91, 0.88, 0.77))
	for z in [-3000.0, -1000.0, 1000.0, 3000.0, -220.0, -80.0, 80.0, 220.0]:
		_add_road_segment(Vector3(-4900, 0.02, z), Vector3(3850, 0.02, z), 18.0 if absf(z) > 300.0 else 11.0, asphalt)
		for x in range(-4880, 3850, 180 if OS.has_feature("mobile") else 90):
			_world_box(_world_root, Vector3(5.0, 0.035, 0.16), Vector3(float(x), 0.13, z), marking)
	# Two diagonal scenic links make the map feel like a connected road network, not four dead-end strips.
	var scenic := [
		[Vector3(-245, 0.02, -330), Vector3(-155, 0.02, -220)],
		[Vector3(150, 0.02, -220), Vector3(285, 0.02, -115)],
		[Vector3(-265, 0.02, 220), Vector3(-175, 0.02, 330)],
		[Vector3(155, 0.02, 220), Vector3(285, 0.02, 320)]
	]
	for pair in scenic:
		_add_road_segment(pair[0], pair[1], 9.0, asphalt)
func _build_lamps() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.12, 0.14, 0.17)
	pole_mat.metallic = 0.7
	for z in range(-3000, 3001, 220 if OS.has_feature("mobile") else 100):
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
	var trunk_mat := _world_material(Color(0.22, 0.12, 0.065), 0.0, 0.92)
	var leaf_mats := [
		_world_material(Color(0.075, 0.22, 0.105), 0.0, 1.0),
		_world_material(Color(0.12, 0.29, 0.12), 0.0, 1.0),
		_world_material(Color(0.19, 0.31, 0.13), 0.0, 1.0)
	]
	var pine_mat := _world_material(Color(0.045, 0.16, 0.13), 0.0, 1.0)
	# Dense original forest in the western highlands, with clearings around the roads.
	var placed := 0
	var tree_target := 70 if OS.has_feature("mobile") else 190
	var rng := RandomNumberGenerator.new()
	rng.seed = 41721
	var attempts := 0
	while placed < tree_target and attempts < 2400:
		attempts += 1
		var x := rng.randf_range(-270.0, -125.0)
		var z := rng.randf_range(-338.0, 338.0)
		# Trees are only accepted on land, outside every road, the city and the beach.
		if not _valid_landmark_site(x, z, 7.0):
			continue
		var y := _terrain_height(x, z)
		placed += 1
		var tree := Node3D.new()
		tree.add_to_group("map_trees")
		tree.position = Vector3(x, y, z)
		tree.rotation.y = float(placed - 1) * 1.71
		var scale_v := 0.82 + float((placed - 1) % 5) * 0.13
		tree.scale = Vector3.ONE * scale_v
		var trunk := _world_cylinder(tree, 0.20, 0.31, 3.0, Vector3(0, 1.5, 0), trunk_mat)
		trunk.name = "Trunk"
		if (placed - 1) % 4 == 0:
			for tier in range(3):
				var crown := _world_cone(tree, 2.15 - float(tier) * 0.42, 2.5, Vector3(0, 3.0 + float(tier) * 1.25, 0), pine_mat)
				crown.name = "PineCrown"
		else:
			_world_sphere(tree, 2.0, Vector3(0, 3.55, 0), leaf_mats[(placed - 1) % leaf_mats.size()])
			_world_sphere(tree, 1.45, Vector3(-0.85, 3.0, 0.1), leaf_mats[((placed - 1) + 1) % leaf_mats.size()])
			_world_sphere(tree, 1.5, Vector3(0.8, 3.05, -0.15), leaf_mats[((placed - 1) + 2) % leaf_mats.size()])
		_world_root.add_child(tree)

func _build_city_edge() -> void:
	# Original procedural downtown and suburbs: varied silhouettes, facade bands, windows and rooftop details.
	var palettes := [
		Color(0.19, 0.23, 0.27), Color(0.30, 0.32, 0.33),
		Color(0.34, 0.25, 0.19), Color(0.15, 0.22, 0.28)
	]
	var glass := _world_material(Color(0.055, 0.19, 0.25), 0.48, 0.22)
	var lit := _world_material(Color(0.95, 0.64, 0.29), 0.12, 0.3)
	var trim := _world_material(Color(0.42, 0.46, 0.48), 0.65, 0.34)
	for i in range(18 if OS.has_feature("mobile") else 34):
		var row := float(i / 6)
		var col := float(i % 6)
		var x := -205.0 + col * 24.0
		var z := -170.0 + row * 58.0
		if absf(z + 220.0) < 24.0:
			z += 30.0
		var h := 9.0 + float((i * 7) % 6) * 3.2
		var w := 12.0 + float(i % 3) * 2.0
		var d := 13.0 + float((i + 1) % 3) * 2.0
		var building := Node3D.new()
		building.position = Vector3(x, _terrain_height(x, z), z)
		building.rotation.y = float(i % 4) * PI * 0.5
		_world_box(building, Vector3(w, h, d), Vector3(0, h * 0.5, 0), _world_material(palettes[i % palettes.size()], 0.18, 0.72))
		_world_box(building, Vector3(w + 0.35, 0.32, d + 0.35), Vector3(0, h + 0.16, 0), trim)
		_world_box(building, Vector3(w * 0.72, 0.22, d * 0.72), Vector3(0, h + 0.42, 0), _world_material(Color(0.10, 0.13, 0.16), 0.55, 0.35))
		for floor_i in range(1, int(h / 2.5)):
			for side in [-1.0, 1.0]:
				var window_mat: Material = lit if (i + floor_i + int(side)) % 6 == 0 else glass
				_world_box(building, Vector3(0.12, 1.0, 1.5), Vector3(side * (w * 0.5 + 0.07), float(floor_i) * 2.5, 0), window_mat)
				_world_box(building, Vector3(1.55, 1.0, 0.12), Vector3(0, float(floor_i) * 2.5, side * (d * 0.5 + 0.07)), window_mat)
		_world_root.add_child(building)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(w, h, d)
		shape.shape = box
		shape.position.y = h * 0.5
		body.add_child(shape)
		building.add_child(body)

func _build_mountains() -> void:
	var rock_mats := [
		_world_material(Color(0.22, 0.27, 0.29), 0.0, 1.0),
		_world_material(Color(0.31, 0.34, 0.34), 0.0, 1.0),
		_world_material(Color(0.16, 0.21, 0.23), 0.0, 1.0)
	]
	var snow := _world_material(Color(0.76, 0.82, 0.84), 0.0, 0.96)
	# Mountain ridge is kept entirely inland on the west side; never place peaks in the sea.
	for i in range(16):
		var x := -305.0 - float(i % 3) * 12.0
		var z := -320.0 + float(i) * 42.0
		var height := 48.0 + float((i * 13) % 6) * 10.0
		var radius := 20.0 + float(i % 3) * 5.0
		if not _valid_landmark_site(x, z, radius + 5.0):
			continue
		var mountain := Node3D.new()
		mountain.add_to_group("map_mountains")
		mountain.position = Vector3(x, _terrain_height(x, z), z)
		mountain.rotation.y = float(i) * 0.47
		_world_cone(mountain, radius, height, Vector3(0, height * 0.5, 0), rock_mats[i % rock_mats.size()], 7)
		_world_cone(mountain, radius * 0.34, height * 0.23, Vector3(0, height * 0.88, 0), snow, 7)
		_world_root.add_child(mountain)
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
	for i in range(6 if OS.has_feature("mobile") else 12):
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
	var curb := _world_material(Color(0.43, 0.46, 0.45))
	var rail := _world_material(Color(0.30, 0.35, 0.38), 0.72, 0.3)
	for side in [-1.0, 1.0]:
		_world_box(_world_root, Vector3(0.8, 0.22, 720.0), Vector3(side * 7.5, 0.02, 0), curb)
		for z in range(-4950, 4951, 180 if OS.has_feature("mobile") else 80):
			_world_box(_world_root, Vector3(0.13, 0.8, 0.14), Vector3(side * 10.0, 0.4, float(z)), rail)
		_world_box(_world_root, Vector3(0.14, 0.15, 10000.0), Vector3(side * 10.0, 0.78, 0), rail)

func _build_coast_and_hills() -> void:
	var sand := _world_material(Color(0.72, 0.62, 0.43), 0.0, 0.96)
	var water_mat := _world_material(Color(0.025, 0.22, 0.34), 0.25, 0.16)
	var beach := MeshInstance3D.new()
	var beach_mesh := PlaneMesh.new()
	beach_mesh.size = Vector2(500, 10000)
	beach.mesh = beach_mesh
	beach.material_override = sand
	beach.position = Vector3(4150, -0.04, 0)
	_world_root.add_child(beach)
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(1200, 10400)
	water.mesh = water_mesh
	water.material_override = water_mat
	water.position = Vector3(4900, -0.28, 0)
	_world_root.add_child(water)
	var promenade_mat := _world_material(Color(0.42, 0.36, 0.27))
	_world_box(_world_root, Vector3(12, 0.24, 9600), Vector3(3885, 0.12, 0), promenade_mat)
	var palm_trunk := _world_material(Color(0.36, 0.24, 0.13))
	var palm_leaf := _world_material(Color(0.12, 0.30, 0.12))
	var palm_count := 35 if OS.has_feature("mobile") else 100
	for i in range(palm_count):
		var z := -4900.0 + float(i) * (9800.0 / float(maxi(1, palm_count - 1)))
		var x := 3780.0 + float(i % 2) * 35.0
		var palm := Node3D.new()
		palm.position = Vector3(x, _terrain_height(x, z), z)
		_world_cylinder(palm, 0.18, 0.25, 7.0, Vector3(0, 3.5, 0), palm_trunk)
		for leaf_i in range(7):
			var angle := TAU * float(leaf_i) / 7.0
			var branch := _world_box(palm, Vector3(0.16, 0.12, 4.4), Vector3(cos(angle) * 1.7, 6.7, sin(angle) * 1.7), palm_leaf)
			branch.rotation.y = -angle
			branch.rotation.x = -0.25
		_world_root.add_child(palm)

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


# Extra environmental dressing: instanced meshes keep the scene light on mobile.
func _build_environment_detail() -> void:
	var grass_mat := _world_material(Color(0.42, 0.52, 0.24), 0.0, 1.0)
	var grass_mesh := BoxMesh.new()
	grass_mesh.size = Vector3(0.10, 0.72, 0.055)
	var grass_multi := MultiMesh.new()
	grass_multi.transform_format = MultiMesh.TRANSFORM_3D
	grass_multi.mesh = grass_mesh
	var grass_count := 480 if OS.has_feature("mobile") else 1350
	grass_multi.instance_count = grass_count
	var grass_instances := MultiMeshInstance3D.new()
	grass_instances.name = "CoastalGrassInstances"
	grass_instances.multimesh = grass_multi
	grass_instances.material_override = grass_mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var placed := 0
	var attempts := 0
	while placed < grass_count and attempts < grass_count * 5:
		attempts += 1
		var x := rng.randf_range(-4900.0, 4900.0)
		var z := rng.randf_range(-4900.0, 4900.0)
		# Keep road corridors, the city core, and the sea clear.
		if x > 3750.0 or _near_road(x, z, 3.0) or _inside_city_clearance(x, z, 5.0):
			continue
		var y := _terrain_height(x, z)
		var blade := Transform3D()
		blade.origin = Vector3(x, y + 0.34, z)
		blade.basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(rng.randf_range(0.7, 1.25), rng.randf_range(0.65, 1.2), 1.0))
		grass_multi.set_instance_transform(placed, blade)
		placed += 1
	_world_root.add_child(grass_instances)

	# Low-poly stones and scrub add scale to the open areas without creating hundreds of nodes.
	var stone_mat := _world_material(Color(0.36, 0.38, 0.32), 0.0, 0.96)
	var stone_mesh := SphereMesh.new()
	stone_mesh.radial_segments = 7
	stone_mesh.rings = 4
	stone_mesh.radius = 0.8
	stone_mesh.height = 1.0
	var stone_multi := MultiMesh.new()
	stone_multi.transform_format = MultiMesh.TRANSFORM_3D
	stone_multi.mesh = stone_mesh
	var stone_count := 45 if OS.has_feature("mobile") else 95
	stone_multi.instance_count = stone_count
	var stones := MultiMeshInstance3D.new()
	stones.name = "ScatteredCoastalStones"
	stones.multimesh = stone_multi
	stones.material_override = stone_mat
	for i in range(stone_count):
		var x := rng.randf_range(-330.0, 330.0)
		var z := rng.randf_range(-330.0, 330.0)
		if x > 3750.0 or _near_road(x, z, 2.5) or _inside_city_clearance(x, z, 5.0):
			x = -265.0 + rng.randf_range(-10.0, 10.0)
			z = rng.randf_range(-330.0, 330.0)
		var t := Transform3D()
		t.origin = Vector3(x, _terrain_height(x, z) + 0.25, z)
		t.basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(rng.randf_range(0.7, 2.2), rng.randf_range(0.35, 0.9), rng.randf_range(0.7, 1.7)))
		stone_multi.set_instance_transform(i, t)
	_world_root.add_child(stones)

	# Soft shoreline foam strips break up the perfectly straight beach/water boundary.
	var foam_mat := _world_material(Color(0.72, 0.82, 0.82), 0.0, 0.42)
	var foam_count := 70 if OS.has_feature("mobile") else 240
	for i in range(foam_count):
		var z := -4900.0 + float(i) * (9800.0 / float(maxi(1, foam_count - 1)))
		var foam := _world_box(_world_root, Vector3(rng.randf_range(8.0, 24.0), 0.025, rng.randf_range(0.8, 2.5)), Vector3(4400.0 + rng.randf_range(-8.0, 8.0), -0.12, z), foam_mat)
		foam.rotation.y = rng.randf_range(-0.28, 0.28)

	# Distant cloud banks give the horizon more depth while remaining inexpensive.
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(0.88, 0.92, 0.96, 0.82)
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.roughness = 1.0
	for i in range(8 if OS.has_feature("mobile") else 18):
		var cloud := Node3D.new()
		cloud.position = Vector3(-330.0 + float(i % 6) * 132.0, 82.0 + float(i % 3) * 7.0, -300.0 + float(i / 6) * 280.0)
		cloud.rotation.y = float(i) * 0.37
		for puff in range(2 if OS.has_feature("mobile") else 3):
			var puff_mesh := SphereMesh.new()
			puff_mesh.radius = 8.0 + float((i + puff) % 4) * 2.2
			puff_mesh.height = puff_mesh.radius * 0.62
			var puff_node := MeshInstance3D.new()
			puff_node.mesh = puff_mesh
			puff_node.material_override = cloud_mat
			puff_node.position = Vector3(float(puff - 1) * 7.0, float(puff % 2) * 1.5, float(puff % 3) * 3.0)
			cloud.add_child(puff_node)
		_world_root.add_child(cloud)


# Expanded 10 x 10 km region layout: connected districts beyond the original starter area.
func _build_large_region_network() -> void:
	var asphalt := _world_material(Color(0.047, 0.055, 0.064), 0.0, 0.94)
	var line := _world_material(Color(0.88, 0.82, 0.65))
	# Four long east-west arterials and four north-south links form a traversable regional grid.
	for z in [-3000.0, -1000.0, 1000.0, 3000.0]:
		_add_road_segment(Vector3(-4900, 0.03, z), Vector3(3820, 0.03, z), 18.0, asphalt)
		for x in range(-4800, 3800, 300 if OS.has_feature("mobile") else 180):
			_world_box(_world_root, Vector3(8.0, 0.035, 0.22), Vector3(float(x), 0.14, z), line)
	for x in [-3000.0, -1000.0, 1000.0, 3000.0]:
		_add_road_segment(Vector3(x, 0.03, -4900), Vector3(x, 0.03, 4900), 18.0, asphalt)
		for z in range(-4800, 4800, 300 if OS.has_feature("mobile") else 180):
			_world_box(_world_root, Vector3(0.22, 0.035, 8.0), Vector3(x, 0.14, float(z)), line)
	# Coastal scenic road follows the inside edge of the beach.
	_add_road_segment(Vector3(3650, 0.03, -4900), Vector3(3650, 0.03, 4900), 15.0, asphalt)

func _build_remote_forests() -> void:
	var trunk := _world_material(Color(0.22, 0.13, 0.075))
	var foliage := [_world_material(Color(0.06, 0.20, 0.10)), _world_material(Color(0.12, 0.28, 0.13)), _world_material(Color(0.18, 0.30, 0.13))]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77321
	var regions := [Vector2(-3600, -3000), Vector2(-1800, 2500), Vector2(500, -3500), Vector2(2400, 2500)]
	for region in regions:
		var placed := 0
		var attempts := 0
		var forest_target := 55 if OS.has_feature("mobile") else 230
		while placed < forest_target and attempts < 1600:
			attempts += 1
			var x: float = region.x + rng.randf_range(-650.0, 650.0)
			var z: float = region.y + rng.randf_range(-650.0, 650.0)
			if x > 3500.0 or _near_road(x, z, 24.0) or _inside_city_clearance(x, z, 24.0):
				continue
			var tree := Node3D.new()
			tree.add_to_group("map_trees")
			tree.position = Vector3(x, _terrain_height(x, z), z)
			tree.rotation.y = rng.randf_range(0.0, TAU)
			tree.scale = Vector3.ONE * rng.randf_range(0.75, 1.5)
			_world_cylinder(tree, 0.18, 0.26, 3.2, Vector3(0, 1.6, 0), trunk)
			_world_sphere(tree, rng.randf_range(1.8, 2.8), Vector3(0, 3.8, 0), foliage[placed % foliage.size()])
			_world_root.add_child(tree)
			placed += 1

func _build_satellite_locations() -> void:
	var palettes := [_world_material(Color(0.28, 0.31, 0.33)), _world_material(Color(0.42, 0.34, 0.25)), _world_material(Color(0.18, 0.25, 0.30))]
	var glass := _world_material(Color(0.07, 0.20, 0.27), 0.35, 0.25)
	# Distinct remote destinations: mountain town, industrial port, lakeside village and desert service stop.
	var districts := [
		[Vector2(-3000, -3000), 18, "HIGHLAND"],
		[Vector2(2500, -3000), 22, "INDUSTRIAL"],
		[Vector2(-3000, 3000), 16, "LAKESIDE"],
		[Vector2(2200, 3000), 14, "OUTPOST"]
	]
	for district in districts:
		var center: Vector2 = district[0]
		var count: int = int(district[1] * (0.6 if OS.has_feature("mobile") else 1.0))
		for i in range(count):
			var row := float(i / 5)
			var col := float(i % 5)
			var x := center.x + (col - 2.0) * 54.0
			var z := center.y + (row - 1.5) * 62.0
			if _near_road(x, z, 12.0):
				z += 34.0
			var h := 8.0 + float((i * 7) % 7) * 4.0
			var building := Node3D.new()
			building.position = Vector3(x, _terrain_height(x, z), z)
			_world_box(building, Vector3(30.0, h, 26.0), Vector3(0, h * 0.5, 0), palettes[i % palettes.size()])
			for floor_i in range(1, int(h / 3.0)):
				_world_box(building, Vector3(30.3, 0.12, 0.5), Vector3(0, float(floor_i) * 3.0, 13.15), glass)
			_world_root.add_child(building)
