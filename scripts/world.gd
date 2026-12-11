extends Node3D

const CAR_SCENE := preload("res://scenes/vehicle.tscn")
const CAR_NAMES := ["REDLINE GT", "NIGHTFALL", "VORTEX S", "RANGER X", "STREET RS", "ECLIPSE", "THUNDER", "NOVA GT", "APEX R", "PHANTOM"]
var _controls: Node
var _car: RigidBody3D
var _car_index := 0

func _ready() -> void:
	_build_test_world()
	_controls = Node.new()
	_controls.set_script(load("res://scripts/mobile_controls.gd"))
	add_child(_controls)
	_controls.connect("car_change_requested", Callable(self, "_change_car"))
	_spawn_car()

func _process(_delta: float) -> void:
	if is_instance_valid(_car) and is_instance_valid(_controls):
		_controls.call("update_vehicle", _car)

func _change_car(direction: int) -> void:
	_car_index = posmod(_car_index + direction, CAR_NAMES.size())
	_spawn_car()
	_controls.call("set_car_name", _car_index)

func _spawn_car() -> void:
	var spawn_position := Vector3(0, 0.05, 0)
	if is_instance_valid(_car):
		spawn_position = _car.global_position + Vector3(0, 0.1, 0)
		_car.queue_free()
	_car = CAR_SCENE.instantiate()
	_car.set("car_index", _car_index)
	add_child(_car)
	_car.global_position = spawn_position
	_controls.call("set_car_name", _car_index)

func _build_test_world() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	ground_mesh.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.105, 0.19, 0.12)
	grass.roughness = 1.0
	ground_mesh.material_override = grass
	ground.add_child(ground_mesh)
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(220, 1, 220)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.5
	ground.add_child(floor_shape)
	_build_road()
	_build_lamps()
	_build_trees()
	_build_city_edge()

func _build_road() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.055, 0.062, 0.072)
	asphalt.roughness = 0.92
	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(13, 0.12, 190)
	road.mesh = road_mesh
	road.material_override = asphalt
	road.position.y = 0.03
	add_child(road)
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.95, 0.94, 0.82)
	for z in range(-90, 91, 10):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.16, 0.025, 4.5)
		stripe.mesh = stripe_mesh
		stripe.material_override = line_mat
		stripe.position = Vector3(0, 0.105, z)
		add_child(stripe)
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color(0.82, 0.82, 0.78)
	for x in [-6.25, 6.25]:
		var edge := MeshInstance3D.new()
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.12, 0.035, 190)
		edge.mesh = edge_mesh
		edge.material_override = edge_mat
		edge.position = Vector3(x, 0.11, 0)
		add_child(edge)

func _build_lamps() -> void:
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color(0.12, 0.14, 0.17)
	pole_mat.metallic = 0.7
	for z in range(-80, 81, 20):
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.07
			pole_mesh.bottom_radius = 0.1
			pole_mesh.height = 6.0
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(side * 8.8, 3.0, z)
			add_child(pole)
			var arm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(1.5, 0.08, 0.08)
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = Vector3(side * 8.1, 5.8, z)
			add_child(arm)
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
			add_child(bulb)

func _build_trees() -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.19, 0.105, 0.055)
	var leaf_colors := [Color(0.055, 0.22, 0.105), Color(0.09, 0.28, 0.12), Color(0.16, 0.3, 0.09)]
	for i in range(54):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -96.0 + float(i) * 3.6
		var x := side * (17.0 + float(i % 5) * 4.0)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.18
		trunk_mesh.bottom_radius = 0.28
		trunk_mesh.height = 2.6
		trunk.mesh = trunk_mesh
		trunk.material_override = trunk_mat
		trunk.position = Vector3(x, 1.3, z)
		add_child(trunk)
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
		add_child(crown)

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
		add_child(building)
