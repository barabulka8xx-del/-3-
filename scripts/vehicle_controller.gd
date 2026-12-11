extends RigidBody3D

@export var engine_force := 9500.0
@export var steering_torque := 2100.0
@export var max_speed := 42.0
var _camera_pivot: Node3D

func _ready() -> void:
	_build_visual_car()
	_build_camera()

func _physics_process(delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
	var steer := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var forward := -global_transform.basis.z
	var forward_speed := linear_velocity.dot(forward)
	if abs(forward_speed) < max_speed or sign(throttle) != sign(forward_speed):
		apply_central_force(forward * throttle * engine_force)
	if abs(forward_speed) > 1.0:
		apply_torque(Vector3.UP * steer * steering_torque * sign(forward_speed) * delta)
	# Gentle lateral grip keeps the prototype controllable.
	var lateral := global_transform.basis.x * linear_velocity.dot(global_transform.basis.x)
	apply_central_force(-lateral * 5.5 * mass)

func _build_visual_car() -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.72, 0.035, 0.045)
	body_mat.metallic = 0.55
	body_mat.roughness = 0.28
	var body_mesh := MeshInstance3D.new()
	var body_box := BoxMesh.new()
	body_box.size = Vector3(1.9, 0.62, 4.1)
	body_mesh.mesh = body_box
	body_mesh.material_override = body_mat
	body_mesh.position.y = 0.78
	add_child(body_mesh)

	var cabin := MeshInstance3D.new()
	var cabin_box := BoxMesh.new()
	cabin_box.size = Vector3(1.55, 0.62, 1.9)
	cabin.mesh = cabin_box
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.055, 0.12, 0.17)
	glass.metallic = 0.25
	glass.roughness = 0.18
	cabin.material_override = glass
	cabin.position = Vector3(0, 1.35, -0.15)
	add_child(cabin)

	for x in [-0.98, 0.98]:
		for z in [-1.35, 1.35]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.24
			wheel.mesh = cylinder
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.42, z)
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.018, 0.02, 0.023)
			wheel.material_override = rubber
			add_child(wheel)

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.position = Vector3(0, 2.5, 7.8)
	add_child(_camera_pivot)
	var camera := Camera3D.new()
	camera.current = true
	camera.position = Vector3(0, 1.0, 5.0)
	camera.rotation_degrees.x = -10
	_camera_pivot.add_child(camera)
