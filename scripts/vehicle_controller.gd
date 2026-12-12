extends RigidBody3D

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
@export_range(0, 9) var car_index := 0
@export var menu_mode := false
var engine_force := 13500.0
var max_speed := 54.0
var steering_power := 2100.0
var grip := 8.5
var _camera_pivot: Node3D
var _wheel_nodes: Array[Node3D] = []
var _steer_angle := 0.0
var _camera_mode := 0
var _dragging := false
var _drag_index := -1

func _ready() -> void:
	mass = 1180.0
	linear_damp = 0.42
	angular_damp = 3.8
	continuous_cd = true
	can_sleep = false
	_apply_vehicle_tuning()
	_build_model()
	_build_camera()

func _apply_vehicle_tuning() -> void:
	match clampi(car_index, 0, 9):
		0, 1, 2, 3:
			engine_force = 15000.0
			max_speed = 58.0
			steering_power = 2250.0
			grip = 8.5
		4:
			engine_force = 11800.0
			max_speed = 46.0
			steering_power = 2050.0
			grip = 8.0
		5, 6:
			engine_force = 13200.0
			max_speed = 43.0
			steering_power = 1950.0
			grip = 8.8
		7, 8:
			engine_force = 9800.0
			max_speed = 38.0
			steering_power = 1750.0
			grip = 7.2
		9:
			engine_force = 12500.0
			max_speed = 42.0
			steering_power = 1850.0
			grip = 8.4

func _physics_process(delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate")
	var brake := Input.get_action_strength("brake")
	var steer := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var forward := -global_transform.basis.z
	var forward_speed := linear_velocity.dot(forward)
	if throttle > 0.0 and forward_speed < max_speed:
		apply_central_force(forward * throttle * engine_force)
	if brake > 0.0:
		if absf(forward_speed) > 0.8:
			apply_central_force(-forward * signf(forward_speed) * engine_force * 2.0 * brake)
		else:
			apply_central_force(-forward * engine_force * brake * 0.55)
	if absf(forward_speed) > 0.5:
		var steer_scale := clampf(absf(forward_speed) / 11.0, 0.2, 1.0)
		apply_torque(Vector3.UP * steer * steering_power * steer_scale * signf(forward_speed))
	var lateral_speed := linear_velocity.dot(global_transform.basis.x)
	apply_central_force(-global_transform.basis.x * lateral_speed * mass * grip)
	apply_central_force(Vector3.DOWN * minf(linear_velocity.length_squared() * 1.1, 6200.0))
	_steer_angle = move_toward(_steer_angle, steer * 0.42, delta * 4.0)
	for wheel in _wheel_nodes:
		if String(wheel.name).begins_with("wheel-front"):
			wheel.rotation.y = _steer_angle
		wheel.rotate_x(-forward_speed * delta / 0.38)

func _build_model() -> void:
	var packed := load(CAR_MODELS[clampi(car_index, 0, CAR_MODELS.size() - 1)]) as PackedScene
	if packed == null:
		push_error("RedX: vehicle asset failed to load.")
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		push_error("RedX: vehicle asset root is not Node3D.")
		return
	model.name = "ImportedCarModel"
	model.scale = Vector3.ONE * 1.28
	model.rotation.y = PI
	add_child(model)
	_collect_wheels(model)

func _collect_wheels(node: Node) -> void:
	for child in node.get_children():
		if child is Node3D and String(child.name).begins_with("wheel-"):
			_wheel_nodes.append(child as Node3D)
		_collect_wheels(child)

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position = Vector3(0, 2.0, 0)
	var camera := Camera3D.new()
	camera.name = "FollowCamera"
	camera.position = Vector3(0, 3.2, 8.8)
	camera.rotation_degrees.x = -14.0
	camera.fov = 74.0
	_camera_pivot.add_child(camera)
	add_child(_camera_pivot)
	camera.make_current()

func toggle_camera() -> void:
	_camera_mode = 1 - _camera_mode
	var camera := _camera_pivot.get_child(0) as Camera3D
	if _camera_mode == 0:
		camera.position = Vector3(0, 3.2, 8.8)
		camera.rotation_degrees.x = -14.0
		camera.fov = 74.0
	else:
		camera.position = Vector3(0, 5.5, 12.5)
		camera.rotation_degrees.x = -22.0
		camera.fov = 82.0

func _input(event: InputEvent) -> void:
	if not is_instance_valid(_camera_pivot):
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_dragging = touch.position.x > get_viewport().get_visible_rect().size.x * 0.30 and touch.position.y < get_viewport().get_visible_rect().size.y * 0.76
			_drag_index = touch.index if _dragging else -1
		elif touch.index == _drag_index:
			_dragging = false
			_drag_index = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _dragging and drag.index == _drag_index:
			_orbit_camera(drag.relative)
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse.pressed
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		_orbit_camera(motion.relative)

func _orbit_camera(delta: Vector2) -> void:
	_camera_pivot.rotation.y -= delta.x * 0.005
	_camera_pivot.rotation.x = clampf(_camera_pivot.rotation.x - delta.y * 0.0035, -0.45, 0.22)
