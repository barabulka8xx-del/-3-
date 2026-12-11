extends Node3D

const CAR_SCENE := preload("res://scenes/vehicle.tscn")

func _ready() -> void:
	_build_test_world()
	var car := CAR_SCENE.instantiate()
	add_child(car)
	car.global_position = Vector3(0, 1.2, 0)

func _build_test_world() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	add_child(ground)

	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.22, 0.16)
	material.roughness = 0.95
	mesh.material_override = material
	ground.add_child(mesh)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(180, 1, 180)
	collision.shape = shape
	collision.position.y = -0.5
	ground.add_child(collision)

	_add_road()
	_add_hills()

func _add_road() -> void:
	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(12, 0.12, 150)
	road.mesh = road_mesh
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.075, 0.08, 0.09)
	road_mat.roughness = 0.82
	road.material_override = road_mat
	road.position.y = 0.04
	add_child(road)

	for z in range(-70, 71, 10):
		var stripe := MeshInstance3D.new()
		var stripe_mesh := BoxMesh.new()
		stripe_mesh.size = Vector3(0.18, 0.025, 4.2)
		stripe.mesh = stripe_mesh
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = Color(0.92, 0.88, 0.68)
		stripe.material_override = stripe_mat
		stripe.position = Vector3(0, 0.12, z)
		add_child(stripe)

func _add_hills() -> void:
	for i in range(10):
		var hill := MeshInstance3D.new()
		var hill_mesh := SphereMesh.new()
		hill_mesh.radius = 1.0
		hill_mesh.height = 2.0
		hill.mesh = hill_mesh
		hill.scale = Vector3(10 + (i % 3) * 3, 5 + (i % 4), 12)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.10, 0.19, 0.13)
		hill.material_override = mat
		var side := -1.0 if i % 2 == 0 else 1.0
		hill.position = Vector3(side * (25 + (i % 3) * 8), 2, -65 + i * 14)
		add_child(hill)
