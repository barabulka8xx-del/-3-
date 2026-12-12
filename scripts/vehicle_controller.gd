extends RigidBody3D

@export var engine_force := 10500.0
@export var steering_torque := 2400.0
@export var max_speed := 43.0
@export var lateral_grip := 5.8
@export var downforce_strength := 1.35

@export_range(0, 9) var car_index := 0
@export var menu_mode := true
var _camera_pivot: Node3D
var _wheel_nodes: Array[Node3D] = []
var _wheel_rays: Array[RayCast3D] = []
const SUSPENSION_REST := 0.72
var suspension_stiffness := 18500.0
var suspension_damping := 2850.0
var _wheel_base_positions: Array[Vector3] = []
var _wheel_spin := 0.0
var _steer_angle := 0.0
var _camera_mode := 0
var _camera_drag_active := false
var _camera_touch_index := -1

func _ready() -> void:
	get_tree().create_timer(0.1).timeout.connect(_initialize_vehicle, CONNECT_ONE_SHOT)

func _initialize_vehicle() -> void:
	_apply_vehicle_class_tuning()
	_build_car_model()
	_build_camera()

func _apply_vehicle_class_tuning() -> void:
	# 0-3: sports; 4: passenger sedan; 5-6: SUVs;
	# 7-8: passenger/commercial vans; 9: off-road pickup.
	match clampi(car_index, 0, 9):
		0, 1, 2, 3:
			engine_force = 12500.0
			steering_torque = 2700.0
			max_speed = 47.0
			lateral_grip = 7.2
			downforce_strength = 1.7
			suspension_stiffness = 18500.0
			suspension_damping = 2850.0
		4:
			engine_force = 9500.0
			steering_torque = 2100.0
			max_speed = 39.0
			lateral_grip = 6.3
			downforce_strength = 1.1
			suspension_stiffness = 15500.0
			suspension_damping = 2550.0
		5, 6:
			engine_force = 11200.0
			steering_torque = 1950.0
			max_speed = 36.0
			lateral_grip = 7.8
			downforce_strength = 0.9
			suspension_stiffness = 20500.0
			suspension_damping = 3400.0
		7:
			engine_force = 8500.0
			steering_torque = 1700.0
			max_speed = 31.0
			lateral_grip = 5.4
			downforce_strength = 0.7
			suspension_stiffness = 17500.0
			suspension_damping = 3100.0
		8:
			engine_force = 7800.0
			steering_torque = 1600.0
			max_speed = 29.0
			lateral_grip = 5.0
			downforce_strength = 0.6
			suspension_stiffness = 19000.0
			suspension_damping = 3300.0
		9:
			engine_force = 10800.0
			steering_torque = 1800.0
			max_speed = 34.0
			lateral_grip = 7.0
			downforce_strength = 0.8
			suspension_stiffness = 22000.0
			suspension_damping = 3650.0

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
	_update_suspension()
	_steer_angle = move_toward(_steer_angle, steer * 0.48, delta * 3.5)
	for i in range(_wheel_nodes.size()):
		var wheel: Node3D = _wheel_nodes[i]
		wheel.rotate_x(-forward_speed * delta / 0.38)
		if String(wheel.name).contains("front"):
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

const CAR_MODELS := [
	"res://assets/cars/hatchback-sports.glb",
	"res://assets/cars/race.glb",
	"res://assets/cars/race-future.glb",
	"res://assets/cars/sedan-sports.glb",
	"res://assets/cars/sedan.glb",
	"res://assets/cars/suv-luxury.glb",
	"res://assets/cars/suv.glb",
	"res://assets/cars/van.glb",
	"res://assets/cars/delivery-flat.glb",
	"res://assets/cars/truck-flat.glb"
]

func _build_car_model() -> void:
	var model_path: String = CAR_MODELS[clampi(car_index, 0, CAR_MODELS.size() - 1)]
	var model_scene := load(model_path) as PackedScene
	if model_scene == null:
		push_error("RedX vehicle model could not be loaded: " + model_path)
		return
	var model := model_scene.instantiate() as Node3D
	if model == null:
		push_error("RedX vehicle model root is not Node3D: " + model_path)
		return
	model.name = "ImportedCarModel"
	model.scale = Vector3.ONE * 1.28
	# Kenney glTF cars face +Z; the driving controller uses -Z as forward.
	model.rotation.y = PI
	add_child(model)
	_enhance_car_paint(model)
	_collect_wheels(model)
	_build_suspension_rays()

func _build_suspension_rays() -> void:
	_wheel_rays.clear()
	_wheel_base_positions.clear()
	# Rays are aligned to the imported wheel centers, so the suspension
	# follows the actual model dimensions instead of assuming a tiny wheelbase.
	for i in range(_wheel_nodes.size()):
		var wheel := _wheel_nodes[i]
		var wheel_local := to_local(wheel.global_position)
		_wheel_base_positions.append(wheel.position)
		var ray := RayCast3D.new()
		ray.name = "SuspensionRay_%d" % i
		ray.position = wheel_local + Vector3.UP * 0.34
		ray.target_position = Vector3.DOWN * 1.18
		ray.collision_mask = 1
		ray.exclude_parent = true
		ray.enabled = true
		add_child(ray)
		_wheel_rays.append(ray)

func _update_suspension() -> void:
	for i in range(_wheel_rays.size()):
		var ray := _wheel_rays[i]
		ray.force_raycast_update()
		if not ray.is_colliding():
			continue
		var hit_distance := ray.to_local(ray.get_collision_point()).length()
		var compression := clampf(SUSPENSION_REST - (hit_distance - 0.34), 0.0, 0.42)
		var wheel := _wheel_nodes[i]
		var base_position := _wheel_base_positions[i]
		wheel.position = base_position + Vector3.UP * compression
		var offset := ray.position
		var point_velocity := linear_velocity + angular_velocity.cross(offset)
		var vertical_speed := point_velocity.dot(global_transform.basis.y)
		var spring_force := maxf(0.0, compression * suspension_stiffness - vertical_speed * suspension_damping)
		apply_force(global_transform.basis.y * spring_force, offset)

func _collect_wheels(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D and String(child.name).begins_with("wheel-"):
			_wheel_nodes.append(child as Node3D)
		_collect_wheels(child)

func _enhance_car_paint(node: Node) -> void:
	# Preserve each vehicle's original body color while adding metallic flake and clear coat.
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var node_name := String(node.name).to_lower()
		var is_wheel_or_glass := node_name.contains("wheel") or node_name.contains("tire") or node_name.contains("glass") or node_name.contains("window") or node_name.contains("light")
		if not is_wheel_or_glass and mesh_instance.mesh:
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				var source_material := mesh_instance.get_active_material(surface_index)
				if source_material is StandardMaterial3D:
					var paint := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
					paint.metallic = maxf(paint.metallic, 0.62)
					paint.roughness = minf(paint.roughness, 0.28)
					paint.clearcoat_enabled = true
					paint.clearcoat = 0.85
					paint.clearcoat_roughness = 0.18
					mesh_instance.set_surface_override_material(surface_index, paint)
	for child in node.get_children():
		_enhance_car_paint(child)

func set_menu_camera(enabled: bool) -> void:
	menu_mode = enabled
	if not is_instance_valid(_camera_pivot):
		return
	var camera := _camera_pivot.get_child(0) as Camera3D
	camera.current = not enabled
	_camera_pivot.rotation = Vector3.ZERO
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
	_camera_pivot.rotation = Vector3.ZERO
	if _camera_mode == 0:
		camera.position = Vector3(0, 2.6, 7.2)
		camera.rotation_degrees.x = -12
		camera.fov = 75.0
	else:
		camera.position = Vector3(0, 5.4, 10.5)
		camera.rotation_degrees.x = -23
		camera.fov = 82.0

func _input(event: InputEvent) -> void:
	if menu_mode or not is_instance_valid(_camera_pivot):
		return
	# Reserve HUD edges for driving buttons; drag in the central view to orbit 360 degrees.
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_camera_drag_active = touch.position.x > 260.0 and touch.position.x < 1010.0 and touch.position.y > 145.0 and touch.position.y < 545.0
			_camera_touch_index = touch.index if _camera_drag_active else -1
		elif touch.index == _camera_touch_index:
			_camera_drag_active = false
			_camera_touch_index = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _camera_drag_active and drag.index == _camera_touch_index:
			_orbit_camera(drag.relative)
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			_camera_drag_active = mouse_button.pressed and mouse_button.position.x > 260.0 and mouse_button.position.x < 1010.0 and mouse_button.position.y > 145.0 and mouse_button.position.y < 545.0
	elif event is InputEventMouseMotion and _camera_drag_active:
		_orbit_camera((event as InputEventMouseMotion).relative)

func _orbit_camera(relative_motion: Vector2) -> void:
	_camera_pivot.rotation.y -= relative_motion.x * 0.006
	_camera_pivot.rotation.x = clampf(_camera_pivot.rotation.x - relative_motion.y * 0.0045, -0.78, 0.34)

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.position = Vector3(0, 2.0, 0)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.6, 7.2)
	camera.rotation_degrees.x = -12
	_camera_pivot.add_child(camera)
	add_child(_camera_pivot)
	if not menu_mode:
		camera.make_current()
