extends Node3D

const CAR_SCENE := preload("res://scenes/vehicle.tscn")
const WORLD_HALF := 5000.0
const TERRAIN_RES := 128
const CAR_NAMES := ["REDLINE GT", "NIGHTFALL R", "VORTEX X", "APEX SEDAN", "STREET SEDAN", "ECLIPSE SUV", "THUNDER SUV", "NOVA VAN", "CARGO SPORT", "TITAN PICKUP"]
var _ui: Node
var _car: RigidBody3D
var _car_index := 0
var _is_playing := true
var _day_index := 0
var _weather_index := 0
var _day_clock := 0.28
var _sun: DirectionalLight3D
var _environment: WorldEnvironment
var _world_root: Node3D
var _road_mesh: MeshInstance3D

func _ready() -> void:
	_build_environment()
	_build_world()
	_spawn_car()
	_build_ui()

func _process(delta: float) -> void:
	if _is_playing and is_instance_valid(_car):
		_day_clock = fposmod(_day_clock + delta / 600.0, 1.0)
		var daylight := (sin(TAU * _day_clock - PI * 0.5) + 1.0) * 0.5
		_sun.rotation_degrees.x = lerpf(-8.0, -350.0, _day_clock)
		_sun.light_energy = lerpf(0.35, 1.15, daylight)
		_environment.environment.ambient_light_energy = lerpf(0.34, 0.72, daylight)
		_ui.call("update_speed", _car.linear_velocity.length() * 3.6)

func _build_ui() -> void:
	_ui = Node.new()
	_ui.name = "RedXUI"
	_ui.set_script(load("res://scripts/ui_controller.gd"))
	add_child(_ui)
	_ui.set("car_index", _car_index)
	_ui.connect("play_requested", Callable(self, "_start_game"))
	_ui.connect("garage_requested", Callable(self, "_open_garage"))
	_ui.connect("car_selected", Callable(self, "_select_car"))
	_ui.connect("camera_requested", Callable(self, "_toggle_camera"))
	_ui.connect("weather_requested", Callable(self, "_cycle_weather"))
	_ui.connect("day_requested", Callable(self, "_cycle_day"))
	_ui.connect("pause_requested", Callable(self, "_pause_game"))
	_ui.connect("resume_requested", Callable(self, "_resume_game"))
	_ui.connect("restart_requested", Callable(self, "_restart_game"))
	_ui.call("show_hud")

func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.10, 0.30, 0.56)
	sky_material.sky_horizon_color = Color(0.68, 0.82, 0.93)
	sky_material.ground_bottom_color = Color(0.08, 0.12, 0.09)
	sky_material.ground_horizon_color = Color(0.40, 0.50, 0.43)
	sky_material.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.60, 0.73, 0.82)
	env.fog_density = 0.0007
	_environment = WorldEnvironment.new()
	_environment.name = "WorldEnvironment"
	_environment.environment = env
	add_child(_environment)
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.rotation_degrees = Vector3(-42, -32, 0)
	_sun.light_color = Color(1.0, 0.91, 0.78)
	_sun.light_energy = 1.1
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 55.0
	add_child(_sun)

func _build_world() -> void:
	_world_root = Node3D.new()
	_world_root.name = "PlayableWorld"
	add_child(_world_root)
	_build_terrain()
	_build_roads()
	_build_coast()
	_build_vegetation()
	_build_city()
	_build_lamps()
	_build_clouds()

func _terrain_height(x: float, z: float) -> float:
	if x > 4200.0:
		return -6.0
	if x > 3850.0:
		return -0.05
	for road_x in [-4000.0, -2000.0, 0.0, 2000.0, 3500.0]:
		if absf(x - road_x) < 16.0:
			return 0.0
	for road_z in [-4000.0, -2000.0, 0.0, 2000.0, 4000.0]:
		if absf(z - road_z) < 16.0:
			return 0.0
	var broad := sin(x * 0.0017 + z * 0.0011) * 9.0 + cos(z * 0.0021 - x * 0.0013) * 6.0
	var hills := sin(x * 0.006 + z * 0.004) * 1.5 + cos(z * 0.008 - x * 0.005) * 1.2
	var inland := clampf((-x - 100.0) / 700.0, 0.0, 1.0)
	return broad + hills + inland * (sin(z * 0.003) * 20.0 + cos(z * 0.005) * 8.0)

func _build_terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := WORLD_HALF * 2.0 / float(TERRAIN_RES)
	for z_i in range(TERRAIN_RES):
		for x_i in range(TERRAIN_RES):
			var x0 := -WORLD_HALF + float(x_i) * step
			var x1 := x0 + step
			var z0 := -WORLD_HALF + float(z_i) * step
			var z1 := z0 + step
			var a := Vector3(x0, _terrain_height(x0, z0), z0)
			var b := Vector3(x1, _terrain_height(x1, z0), z0)
			var c := Vector3(x0, _terrain_height(x0, z1), z1)
			var d := Vector3(x1, _terrain_height(x1, z1), z1)
			surface.add_vertex(a); surface.add_vertex(c); surface.add_vertex(b)
			surface.add_vertex(b); surface.add_vertex(c); surface.add_vertex(d)
	surface.generate_normals()
	var terrain := MeshInstance3D.new()
	terrain.name = "TerrainVisual"
	terrain.mesh = surface.commit()
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.22, 0.34, 0.19)
	grass.roughness = 1.0
	terrain.material_override = grass
	_world_root.add_child(terrain)

	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var collision := CollisionShape3D.new()
	collision.name = "TerrainCollision"
	var heightmap := HeightMapShape3D.new()
	heightmap.map_width = TERRAIN_RES + 1
	heightmap.map_depth = TERRAIN_RES + 1
	var heights := PackedFloat32Array()
	for z_i in range(TERRAIN_RES + 1):
		for x_i in range(TERRAIN_RES + 1):
			heights.append(_terrain_height(-WORLD_HALF + float(x_i) * step, -WORLD_HALF + float(z_i) * step))
	heightmap.map_data = heights
	collision.shape = heightmap
	collision.scale = Vector3(step, 1.0, step)
	ground.add_child(collision)
	_world_root.add_child(ground)

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
	st.add_vertex(b); st.add_vertex(c); st.add_vertex(d)

func _build_roads() -> void:
	var road := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var marking := SurfaceTool.new()
	marking.begin(Mesh.PRIMITIVE_TRIANGLES)
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.075, 0.085, 0.095)
	asphalt.roughness = 0.94
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.92, 0.84, 0.62)
	for x in [-4000.0, -2000.0, 0.0, 2000.0, 3500.0]:
		_add_quad(road, Vector3(x - 8, 0.10, -WORLD_HALF), Vector3(x + 8, 0.10, -WORLD_HALF), Vector3(x - 8, 0.10, WORLD_HALF), Vector3(x + 8, 0.10, WORLD_HALF))
		for z in range(-4900, 4901, 120):
			_add_quad(marking, Vector3(x - 0.11, 0.115, z), Vector3(x + 0.11, 0.115, z), Vector3(x - 0.11, 0.115, z + 6), Vector3(x + 0.11, 0.115, z + 6))
	for z in [-4000.0, -2000.0, 0.0, 2000.0, 4000.0]:
		_add_quad(road, Vector3(-WORLD_HALF, 0.10, z - 8), Vector3(WORLD_HALF, 0.10, z - 8), Vector3(-WORLD_HALF, 0.10, z + 8), Vector3(WORLD_HALF, 0.10, z + 8))
		for x in range(-4900, 4901, 120):
			_add_quad(marking, Vector3(x, 0.115, z - 0.11), Vector3(x + 6, 0.115, z - 0.11), Vector3(x, 0.115, z + 0.11), Vector3(x + 6, 0.115, z + 0.11))
	road.generate_normals()
	marking.generate_normals()
	var road_node := MeshInstance3D.new()
	road_node.name = "RoadNetwork"
	road_node.mesh = road.commit()
	road_node.material_override = asphalt
	_world_root.add_child(road_node)
	var paint_node := MeshInstance3D.new()
	paint_node.name = "RoadMarkings"
	paint_node.mesh = marking.commit()
	paint_node.material_override = paint
	_world_root.add_child(paint_node)

func _build_coast() -> void:
	var beach := MeshInstance3D.new()
	var beach_mesh := PlaneMesh.new()
	beach_mesh.size = Vector2(520, 10000)
	beach.mesh = beach_mesh
	beach.position = Vector3(4080, -0.06, 0)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.72, 0.62, 0.43)
	sand.roughness = 0.95
	beach.material_override = sand
	_world_root.add_child(beach)
	var ocean := MeshInstance3D.new()
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(1800, 10400)
	ocean.mesh = ocean_mesh
	ocean.position = Vector3(5100, -0.22, 0)
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.025, 0.23, 0.36)
	water.metallic = 0.18
	water.roughness = 0.22
	ocean.material_override = water
	_world_root.add_child(ocean)

func _make_multimesh(mesh: Mesh, transforms: Array[Transform3D], label: String) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = multi
	_world_root.add_child(node)

func _build_vegetation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44321
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 3.2
	trunk_mesh.radial_segments = 7
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.65
	leaf_mesh.height = 3.5
	leaf_mesh.radial_segments = 7
	leaf_mesh.rings = 4
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.25, 0.16, 0.09)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.12, 0.30, 0.14)
	trunk_mesh.material = trunk_mat
	leaf_mesh.material = leaf_mat
	var trunks: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	var target := 360 if OS.has_feature("mobile") else 900
	var attempts := 0
	while trunks.size() < target and attempts < target * 8:
		attempts += 1
		var x := rng.randf_range(-4800, 3400)
		var z := rng.randf_range(-4800, 4800)
		if _near_road(x, z, 30.0) or x > 3700:
			continue
		var p := Vector3(x, _terrain_height(x, z), z)
		var scale := rng.randf_range(0.75, 1.5)
		trunks.append(Transform3D(Basis().scaled(Vector3.ONE * scale), p + Vector3(0, 1.6 * scale, 0)))
		leaves.append(Transform3D(Basis().scaled(Vector3.ONE * scale), p + Vector3(0, 4.0 * scale, 0)))
	_make_multimesh(trunk_mesh, trunks, "ForestTrunks")
	_make_multimesh(leaf_mesh, leaves, "ForestCanopies")

func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261212
	var building_mesh := BoxMesh.new()
	building_mesh.size = Vector3(1, 1, 1)
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(0.84, 0.06, 0.015)
	var building_mat := StandardMaterial3D.new()
	building_mat.albedo_color = Color(0.34, 0.39, 0.43)
	building_mat.roughness = 0.78
	building_mesh.material = building_mat
	var window_mat := StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.10, 0.25, 0.32)
	window_mat.metallic = 0.25
	glass_mesh.material = window_mat
	var blocks: Array[Transform3D] = []
	var windows: Array[Transform3D] = []
	for row in range(8):
		for col in range(10):
			var x := -900.0 + float(col) * 165.0
			var z := -620.0 + float(row) * 170.0
			if absf(x) < 95.0 or absf(z) < 95.0:
				continue
			var h := rng.randf_range(14.0, 52.0)
			var w := rng.randf_range(42.0, 72.0)
			var d := rng.randf_range(38.0, 70.0)
			blocks.append(Transform3D(Basis().scaled(Vector3(w, h, d)), Vector3(x, h * 0.5, z)))
			for floor_i in range(1, int(h / 5.0)):
				windows.append(Transform3D(Basis().scaled(Vector3(w * 0.65, 0.18, 0.025)), Vector3(x, float(floor_i) * 5.0, z + d * 0.501)))
	_make_multimesh(building_mesh, blocks, "CityBuildings")
	_make_multimesh(glass_mesh, windows, "CityWindows")

func _build_lamps() -> void:
	var pole := CylinderMesh.new()
	pole.top_radius = 0.055
	pole.bottom_radius = 0.085
	pole.height = 6.0
	var arm := BoxMesh.new()
	arm.size = Vector3(1.1, 0.09, 0.09)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.12, 0.15, 0.18)
	pole.material = metal
	arm.material = metal
	var poles: Array[Transform3D] = []
	var arms: Array[Transform3D] = []
	for z in range(-4800, 4801, 240):
		for side in [-1.0, 1.0]:
			var x: float = side * 11.5
			poles.append(Transform3D(Basis(), Vector3(x, 3.0, float(z))))
			arms.append(Transform3D(Basis(), Vector3(x - side * 0.5, 6.0, float(z))))
	_make_multimesh(pole, poles, "StreetLightPoles")
	_make_multimesh(arm, arms, "StreetLightArms")

func _build_clouds() -> void:
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.0
	cloud_mesh.height = 1.0
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.albedo_color = Color(0.86, 0.91, 0.96)
	cloud_mesh.material = cloud_mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var transforms: Array[Transform3D] = []
	for i in range(22):
		var p := Vector3(rng.randf_range(-4700, 4700), rng.randf_range(125, 190), rng.randf_range(-4700, 4700))
		var s := Vector3(rng.randf_range(28, 75), rng.randf_range(8, 18), rng.randf_range(18, 48))
		transforms.append(Transform3D(Basis().scaled(s), p))
	_make_multimesh(cloud_mesh, transforms, "CloudBanks")

func _near_road(x: float, z: float, margin: float) -> bool:
	for road_x in [-4000.0, -2000.0, 0.0, 2000.0, 3500.0]:
		if absf(x - road_x) < 8.0 + margin:
			return true
	for road_z in [-4000.0, -2000.0, 0.0, 2000.0, 4000.0]:
		if absf(z - road_z) < 8.0 + margin:
			return true
	return false

func _spawn_car() -> void:
	if is_instance_valid(_car):
		remove_child(_car)
		_car.queue_free()
	_car = CAR_SCENE.instantiate()
	_car.set("car_index", _car_index)
	_car.set("menu_mode", false)
	_car.name = "PlayerCar"
	_car.position = Vector3(0, 1.2, 0)
	add_child(_car)
	_car.freeze = not _is_playing

func _open_garage() -> void:
	_is_playing = false
	if is_instance_valid(_car):
		_car.freeze = true
	_ui.call("show_garage")

func _select_car(index: int) -> void:
	_car_index = clampi(index, 0, CAR_NAMES.size() - 1)
	_is_playing = false
	_spawn_car()
	_car.freeze = true
	_ui.car_index = _car_index
	_ui.show_garage()

func _start_game() -> void:
	_is_playing = true
	if is_instance_valid(_car):
		_car.freeze = false
	_ui.show_hud()

func _pause_game() -> void:
	_is_playing = false
	if is_instance_valid(_car):
		_car.freeze = true

func _resume_game() -> void:
	_is_playing = true
	if is_instance_valid(_car):
		_car.freeze = false

func _restart_game() -> void:
	if is_instance_valid(_car):
		_car.freeze = false
		_car.global_position = Vector3(0, 1.2, 0)
		_car.global_rotation = Vector3.ZERO
		_car.linear_velocity = Vector3.ZERO
		_car.angular_velocity = Vector3.ZERO
	_is_playing = true

func _toggle_camera() -> void:
	if is_instance_valid(_car):
		_car.call("toggle_camera")

func _cycle_weather() -> void:
	_weather_index = (_weather_index + 1) % 3
	var env := _environment.environment
	if _weather_index == 0:
		env.fog_enabled = true
		env.fog_density = 0.0007
		_sun.light_color = Color(1.0, 0.91, 0.78)
		_sun.light_energy = 1.1
	elif _weather_index == 1:
		env.fog_enabled = false
		_sun.light_color = Color(0.68, 0.75, 0.84)
		_sun.light_energy = 0.62
	else:
		env.fog_enabled = true
		env.fog_density = 0.004
		_sun.light_energy = 0.75

func _cycle_day() -> void:
	_day_index = (_day_index + 1) % 3
	_day_clock = [0.28, 0.52, 0.78][_day_index]
