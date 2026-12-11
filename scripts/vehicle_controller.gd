extends RigidBody3D

@export var engine_force := 10500.0
@export var steering_torque := 2400.0
@export var max_speed := 43.0
@export var lateral_grip := 5.8
@export var downforce_strength := 1.35

@export_range(0, 9) var car_index := 0
var _camera_pivot: Node3D
var _wheel_nodes: Array[Node3D] = []
var _steer_angle := 0.0
var _camera_mode := 0

func _ready() -> void:
	_build_car_model()
	_build_camera()

func _physics_process(delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate")
	var brake_input := Input.get_action_strength("brake")
	var steer := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var forward := -global_transform.basis.z
	var forward_speed := linear_velocity.dot(forward)
	if abs(forward_speed) < max_speed:
		apply_central_force(forward * throttle * engine_force)
	if brake_input > 0.0 and abs(forward_speed) > 0.05:
		apply_central_force(-forward * sign(forward_speed) * brake_input * engine_force * 1.65)
	apply_central_force(Vector3.DOWN * clampf(linear_velocity.length_squared() * downforce_strength, 0.0, 5200.0))
	if abs(forward_speed) > 0.15:
		var steering_strength := clampf(abs(forward_speed) / 13.0, 0.18, 1.0)
		apply_torque(Vector3.UP * steer * steering_torque * steering_strength * sign(forward_speed))
	var lateral := global_transform.basis.x * linear_velocity.dot(global_transform.basis.x)
	apply_central_force(-lateral * lateral_grip * mass)
	_steer_angle = move_toward(_steer_angle, steer * 0.48, delta * 3.5)
	for i in range(_wheel_nodes.size()):
		var wheel: Node3D = _wheel_nodes[i]
		wheel.rotate_x(-forward_speed * delta / 0.38)
		if i < 2:
			wheel.rotation.y = _steer_angle

func _mat(color: Color, metallic := 0.0, roughness := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, bevel := false) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.position = pos
	n.material_override = material
	parent.add_child(n)
	return n

func _build_car_model() -> void:
	var paint_colors := [Color(0.82, 0.018, 0.028), Color(0.025, 0.045, 0.075), Color(0.02, 0.34, 0.72), Color(0.18, 0.2, 0.22), Color(0.8, 0.22, 0.025), Color(0.28, 0.035, 0.42), Color(0.78, 0.68, 0.12), Color(0.04, 0.48, 0.38), Color(0.72, 0.72, 0.76), Color(0.06, 0.065, 0.075)]
	var red := _mat(paint_colors[clampi(car_index, 0, 9)], 0.78, 0.22)
	var vehicle_scale := [Vector3(1.0, 1.0, 1.0), Vector3(1.0, 1.08, 1.04), Vector3(1.02, 0.92, 0.94), Vector3(1.06, 1.28, 1.08), Vector3(0.98, 1.02, 0.92), Vector3(1.0, 0.9, 1.12), Vector3(1.08, 1.12, 1.05), Vector3(0.96, 1.02, 0.96), Vector3(1.02, 0.88, 1.02), Vector3(1.0, 1.18, 1.1)]
	var silhouette: Vector3 = vehicle_scale[clampi(car_index, 0, 9)]
	var dark := _mat(Color(0.018, 0.024, 0.032), 0.15, 0.3)
	var glass := _mat(Color(0.035, 0.095, 0.14), 0.55, 0.12)
	var chrome := _mat(Color(0.55, 0.61, 0.67), 0.88, 0.2)
	var rubber := _mat(Color(0.012, 0.014, 0.018), 0.0, 0.88)
	var lamp := _mat(Color(0.92, 0.96, 1.0), 0.15, 0.16)
	var tail := _mat(Color(0.85, 0.012, 0.018), 0.25, 0.18)

	# Low, wide sports-coupe body with separate sculpted-looking panels.
	_box(self, Vector3(1.92, 0.48, 4.25), Vector3(0, 0.72, 0), red)
	_box(self, Vector3(1.84, 0.16, 3.45), Vector3(0, 0.48, -0.12), red)
	_box(self, Vector3(1.78, 0.18, 0.72), Vector3(0, 0.51, -1.82), red)
	_box(self, Vector3(1.82, 0.2, 0.68), Vector3(0, 0.51, 1.82), red)

	# Cabin, roof, windshield and rear glass.
	_box(self, Vector3(1.55, 0.62, 1.92), Vector3(0, 1.22, -0.12), glass)
	_box(self, Vector3(1.52, 0.12, 1.52), Vector3(0, 1.58, -0.12), red)
	_box(self, Vector3(1.56, 0.08, 0.08), Vector3(0, 1.24, -1.12), dark)
	_box(self, Vector3(1.56, 0.08, 0.08), Vector3(0, 1.24, 0.88), dark)
	_box(self, Vector3(0.035, 0.52, 1.65), Vector3(-0.79, 1.22, -0.12), red)
	_box(self, Vector3(0.035, 0.52, 1.65), Vector3(0.79, 1.22, -0.12), red)

	# Front fascia, grille, splitter and rear diffuser.
	_box(self, Vector3(1.5, 0.2, 0.12), Vector3(0, 0.61, -2.17), dark)
	_box(self, Vector3(1.35, 0.08, 0.08), Vector3(0, 0.48, -2.23), chrome)
	_box(self, Vector3(1.9, 0.12, 0.18), Vector3(0, 0.42, -2.12), dark)
	_box(self, Vector3(1.75, 0.12, 0.16), Vector3(0, 0.42, 2.12), dark)
	for x in [-0.62, 0.62]:
		_box(self, Vector3(0.42, 0.16, 0.08), Vector3(x, 0.88, -2.17), lamp)
		_box(self, Vector3(0.38, 0.13, 0.08), Vector3(x, 0.82, 2.17), tail)
		_box(self, Vector3(0.07, 0.11, 0.06), Vector3(x, 0.65, 2.2), chrome)

	# Side skirts, mirrors, door handles and vents.
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.1, 0.16, 2.55), Vector3(side * 0.96, 0.48, 0), dark)
		_box(self, Vector3(0.18, 0.12, 0.32), Vector3(side * 0.91, 1.24, -0.94), red)
		_box(self, Vector3(0.12, 0.11, 0.22), Vector3(side * 1.0, 1.26, -0.94), dark)
		_box(self, Vector3(0.035, 0.045, 0.34), Vector3(side * 0.97, 0.91, 0.18), chrome)
		_box(self, Vector3(0.035, 0.13, 0.42), Vector3(side * 0.97, 0.77, 1.25), dark)

	# Rear wing.
	_box(self, Vector3(1.72, 0.09, 0.34), Vector3(0, 1.28, 1.86), dark)
	for x in [-0.58, 0.58]:
		_box(self, Vector3(0.07, 0.28, 0.08), Vector3(x, 1.12, 1.82), chrome)

	# Four detailed wheels: tire, alloy rim, hub and visible spokes.
	for x in [-0.99, 0.99]:
		for z in [-1.38, 1.38]:
			var wheel_root := Node3D.new()
			wheel_root.position = Vector3(x, 0.43, z)
			add_child(wheel_root)
			_wheel_nodes.append(wheel_root)
			var tire := MeshInstance3D.new()
			var tire_mesh := CylinderMesh.new()
			tire_mesh.top_radius = 0.39
			tire_mesh.bottom_radius = 0.39
			tire_mesh.height = 0.25
			tire.mesh = tire_mesh
			tire.rotation.z = PI / 2.0
			tire.material_override = rubber
			wheel_root.add_child(tire)
			var rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.255
			rim_mesh.bottom_radius = 0.255
			rim_mesh.height = 0.265
			rim.mesh = rim_mesh
			rim.rotation.z = PI / 2.0
			rim.material_override = chrome
			wheel_root.add_child(rim)
			for i in range(10):
				var spoke := MeshInstance3D.new()
				var spoke_mesh := BoxMesh.new()
				spoke_mesh.size = Vector3(0.035, 0.43, 0.045)
				spoke.mesh = spoke_mesh
				spoke.rotation.x = TAU * float(i) / 10.0
				spoke.rotation.z = PI / 2.0
				spoke.material_override = dark
				wheel_root.add_child(spoke)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.075
			hub_mesh.bottom_radius = 0.075
			hub_mesh.height = 0.28
			hub.mesh = hub_mesh
			hub.rotation.z = PI / 2.0
			hub.material_override = red
			wheel_root.add_child(hub)

	# Cockpit hints visible through the glass.
	_box(self, Vector3(1.25, 0.08, 0.42), Vector3(0, 1.03, -0.22), dark)
	for child in get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			child.scale = silhouette
	_box(self, Vector3(0.08, 0.22, 0.08), Vector3(0, 1.18, -0.22), chrome)


	# Body-kit signatures make the selectable classes visually distinguishable.
	if car_index == 1:
		_box(self, Vector3(1.62, 0.12, 0.72), Vector3(0, 1.69, 1.78), dark)
	elif car_index == 2:
		_box(self, Vector3(1.45, 0.16, 0.5), Vector3(0, 1.68, 1.65), red)
		_box(self, Vector3(1.7, 0.08, 0.22), Vector3(0, 0.4, -2.28), chrome)
	elif car_index == 3:
		_box(self, Vector3(1.6, 0.13, 1.85), Vector3(0, 1.72, -0.1), dark)
		_box(self, Vector3(1.45, 0.1, 0.1), Vector3(0, 1.8, -0.1), chrome)
	elif car_index == 4:
		_box(self, Vector3(1.8, 0.32, 0.72), Vector3(0, 1.05, 1.45), red)
	elif car_index == 5:
		_box(self, Vector3(1.6, 0.12, 0.5), Vector3(0, 1.72, 1.7), dark)
		_box(self, Vector3(1.9, 0.08, 0.3), Vector3(0, 0.36, -2.25), dark)
	elif car_index == 6:
		_box(self, Vector3(1.72, 0.52, 1.15), Vector3(0, 1.05, 1.35), red)
		_box(self, Vector3(1.55, 0.08, 0.08), Vector3(0, 1.34, 0.82), chrome)
	elif car_index == 7:
		_box(self, Vector3(1.7, 0.12, 0.62), Vector3(0, 1.7, 1.7), red)
		for side in [-1.0, 1.0]:
			_box(self, Vector3(0.1, 0.2, 0.1), Vector3(side * 0.62, 1.55, 1.68), dark)
	elif car_index == 8:
		_box(self, Vector3(1.85, 0.09, 0.45), Vector3(0, 1.35, 1.92), dark)
		_box(self, Vector3(1.5, 0.06, 0.18), Vector3(0, 1.42, 1.92), chrome)
	elif car_index == 9:
		_box(self, Vector3(1.7, 0.18, 0.92), Vector3(0, 0.85, -1.45), red)
		_box(self, Vector3(1.62, 0.12, 0.45), Vector3(0, 1.7, 1.7), dark)


	# Strong visual identities for the ten selectable classes.
	match car_index:
		0: # REDLINE GT — road-focused sports coupe
			_box(self, Vector3(1.5, 0.07, 0.34), Vector3(0, 0.91, -1.68), chrome)
			_box(self, Vector3(1.65, 0.08, 0.24), Vector3(0, 1.35, 1.98), red)
		1: # NIGHTFALL — wide muscle car with hood intake
			_box(self, Vector3(0.62, 0.16, 0.82), Vector3(0, 0.99, -1.28), dark)
			_box(self, Vector3(2.05, 0.13, 0.58), Vector3(0, 0.51, 1.48), red)
		2: # VORTEX S — low mid-engine supercar
			_box(self, Vector3(0.52, 0.08, 0.9), Vector3(0, 1.05, 0.78), dark)
			_box(self, Vector3(0.12, 0.42, 0.92), Vector3(-0.78, 0.94, 0.15), red)
			_box(self, Vector3(0.12, 0.42, 0.92), Vector3(0.78, 0.94, 0.15), red)
	3: # RANGER X — tall performance SUV
			_box(self, Vector3(1.72, 0.16, 2.05), Vector3(0, 1.72, -0.1), dark)
			_box(self, Vector3(1.88, 0.12, 2.45), Vector3(0, 1.92, -0.1), chrome)
			_box(self, Vector3(1.98, 0.18, 0.22), Vector3(0, 0.95, -2.18), dark)
	4: # STREET RS — compact pickup utility build
			_box(self, Vector3(1.62, 0.58, 1.18), Vector3(0, 1.03, 1.24), dark)
			_box(self, Vector3(0.1, 0.62, 1.15), Vector3(-0.82, 1.18, 1.25), red)
			_box(self, Vector3(0.1, 0.62, 1.15), Vector3(0.82, 1.18, 1.25), red)
			_box(self, Vector3(1.72, 0.1, 0.1), Vector3(0, 1.38, 1.8), chrome)
	5: # ECLIPSE — track aero package
			_box(self, Vector3(2.05, 0.1, 0.5), Vector3(0, 1.42, 1.95), dark)
			for side in [-1.0, 1.0]:
				_box(self, Vector3(0.08, 0.55, 0.08), Vector3(side * 0.72, 1.14, 1.84), chrome)
			_box(self, Vector3(2.02, 0.1, 0.46), Vector3(0, 0.34, -2.28), dark)
	6: # THUNDER — off-road SUV with roof rack and bull bar
			_box(self, Vector3(1.7, 0.1, 2.2), Vector3(0, 1.9, -0.1), dark)
			_box(self, Vector3(1.9, 0.12, 0.18), Vector3(0, 0.9, -2.3), chrome)
			_box(self, Vector3(1.9, 0.14, 0.16), Vector3(0, 0.42, -2.32), dark)
			_box(self, Vector3(0.22, 0.48, 0.22), Vector3(0, 1.05, 2.36), rubber)
	7: # NOVA GT — clean electric fastback
			_box(self, Vector3(1.45, 0.07, 1.75), Vector3(0, 1.65, -0.1), glass)
			_box(self, Vector3(1.78, 0.1, 0.18), Vector3(0, 0.62, -2.2), chrome)
	8: # APEX R — extreme hypercar aero
			_box(self, Vector3(0.12, 0.38, 1.45), Vector3(-0.88, 0.84, -0.1), dark)
			_box(self, Vector3(0.12, 0.38, 1.45), Vector3(0.88, 0.84, -0.1), dark)
			_box(self, Vector3(2.08, 0.1, 0.58), Vector3(0, 1.48, 1.98), red)
	9: # PHANTOM — long grand-tourer with luxury trim
			_box(self, Vector3(1.62, 0.12, 2.4), Vector3(0, 1.61, -0.12), glass)
			_box(self, Vector3(1.88, 0.12, 0.16), Vector3(0, 0.58, -2.24), chrome)
			_box(self, Vector3(1.85, 0.08, 0.14), Vector3(0, 0.54, 2.24), chrome)

func set_menu_camera(enabled: bool) -> void:
	if not is_instance_valid(_camera_pivot):
		return
	var camera := _camera_pivot.get_child(0) as Camera3D
	camera.current = not enabled
	if enabled:
		camera.position = Vector3(0, 3.8, 8.5)
		camera.rotation_degrees.x = -18
		camera.fov = 48.0
	else:
		camera.position = Vector3(0, 2.6, 7.2)
		camera.rotation_degrees.x = -12
		camera.fov = 75.0

func toggle_camera() -> void:
	if not is_instance_valid(_camera_pivot):
		return
	_camera_mode = 1 - _camera_mode
	var camera := _camera_pivot.get_child(0) as Camera3D
	if _camera_mode == 0:
		camera.position = Vector3(0, 2.6, 7.2)
		camera.rotation_degrees.x = -12
		camera.fov = 75.0
	else:
		camera.position = Vector3(0, 5.4, 10.5)
		camera.rotation_degrees.x = -23
		camera.fov = 82.0

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.position = Vector3(0, 2.0, 0)
	add_child(_camera_pivot)
	var camera := Camera3D.new()
	camera.current = true
	camera.position = Vector3(0, 2.6, 7.2)
	camera.rotation_degrees.x = -12
	_camera_pivot.add_child(camera)
