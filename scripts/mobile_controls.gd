extends Node

signal car_change_requested(direction: int)
signal camera_toggle_requested
signal weather_cycle_requested

const CAR_NAMES := ["REDLINE GT", "NIGHTFALL", "VORTEX S", "RANGER X", "STREET RS", "ECLIPSE", "THUNDER", "NOVA GT", "APEX R", "PHANTOM"]
var _car_label: Label
var _speed_label: Label
var _gear_label: Label
var _speed_fill: ProgressBar

func _ready() -> void:
	_build_hud()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	var top := PanelContainer.new()
	top.anchor_left = 0.03
	top.anchor_top = 0.025
	top.anchor_right = 0.97
	top.anchor_bottom = 0.15
	_style_panel(top, Color(0.025, 0.045, 0.075, 0.88), Color(0.15, 0.72, 1.0))
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top.add_child(top_row)
	var brand := Label.new()
	brand.text = "REDX  /  OPEN WORLD"
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.add_theme_font_size_override("font_size", 15)
	brand.add_theme_color_override("font_color", Color(0.45, 0.82, 1.0))
	top_row.add_child(brand)
	var speed_box := VBoxContainer.new()
	speed_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_child(speed_box)
	_speed_label = Label.new()
	_speed_label.text = "0 KM/H"
	_speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_speed_label.add_theme_font_size_override("font_size", 25)
	_speed_label.add_theme_color_override("font_color", Color.WHITE)
	speed_box.add_child(_speed_label)
	_gear_label = Label.new()
	_gear_label.text = "GEAR  1  •  SPORT"
	_gear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gear_label.add_theme_font_size_override("font_size", 10)
	_gear_label.add_theme_color_override("font_color", Color(0.55, 0.7, 0.82))
	speed_box.add_child(_gear_label)

	var car_panel := PanelContainer.new()
	car_panel.anchor_left = 0.27
	car_panel.anchor_top = 0.17
	car_panel.anchor_right = 0.73
	car_panel.anchor_bottom = 0.255
	_style_panel(car_panel, Color(0.025, 0.045, 0.075, 0.82), Color(1.0, 0.35, 0.12))
	root.add_child(car_panel)
	var car_row := HBoxContainer.new()
	car_row.alignment = BoxContainer.ALIGNMENT_CENTER
	car_row.add_theme_constant_override("separation", 8)
	car_panel.add_child(car_row)
	var prev := _make_button("‹", 28)
	prev.custom_minimum_size = Vector2(42, 38)
	prev.pressed.connect(func(): car_change_requested.emit(-1))
	car_row.add_child(prev)
	_car_label = Label.new()
	_car_label.text = "01 / 10   " + CAR_NAMES[0]
	_car_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_car_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_car_label.add_theme_font_size_override("font_size", 13)
	_car_label.add_theme_color_override("font_color", Color.WHITE)
	car_row.add_child(_car_label)
	var next := _make_button("›", 28)
	next.custom_minimum_size = Vector2(42, 38)
	next.pressed.connect(func(): car_change_requested.emit(1))
	car_row.add_child(next)

	var camera_button := _make_button("CAM", 12)
	camera_button.anchor_left = 0.035
	camera_button.anchor_top = 0.18
	camera_button.anchor_right = 0.18
	camera_button.anchor_bottom = 0.235
	root.add_child(camera_button)
	camera_button.pressed.connect(func(): camera_toggle_requested.emit())
	var weather_button := _make_button("WEATHER", 11)
	weather_button.anchor_left = 0.82
	weather_button.anchor_top = 0.18
	weather_button.anchor_right = 0.97
	weather_button.anchor_bottom = 0.235
	root.add_child(weather_button)
	weather_button.pressed.connect(func(): weather_cycle_requested.emit())

	var left := _make_button("◀", 25)
	left.anchor_left = 0.035
	left.anchor_top = 0.79
	left.anchor_right = 0.18
	left.anchor_bottom = 0.94
	root.add_child(left)
	_bind_hold(left, "steer_left")
	var right := _make_button("▶", 25)
	right.anchor_left = 0.19
	right.anchor_top = 0.79
	right.anchor_right = 0.335
	right.anchor_bottom = 0.94
	root.add_child(right)
	_bind_hold(right, "steer_right")

	var brake := _make_button("BRAKE", 15)
	brake.anchor_left = 0.66
	brake.anchor_top = 0.81
	brake.anchor_right = 0.81
	brake.anchor_bottom = 0.94
	root.add_child(brake)
	_bind_hold(brake, "brake")
	var gas := _make_button("GAS  ➤", 17)
	gas.anchor_left = 0.825
	gas.anchor_top = 0.76
	gas.anchor_right = 0.97
	gas.anchor_bottom = 0.94
	root.add_child(gas)
	_bind_hold(gas, "accelerate")

func _make_button(caption: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.075, 0.12, 0.88)
	normal.border_color = Color(0.12, 0.62, 0.9, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(14)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	b.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.08, 0.35, 0.52, 0.98)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover", pressed)
	return b

func _style_panel(panel: PanelContainer, fill: Color, border: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(15)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", style)

func _bind_hold(button: Button, action: String) -> void:
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.tree_exiting.connect(func(): Input.action_release(action))

func set_car_name(index: int) -> void:
	if _car_label:
		_car_label.text = "%02d / 10   %s" % [posmod(index, CAR_NAMES.size()) + 1, CAR_NAMES[posmod(index, CAR_NAMES.size())]]

func update_vehicle(vehicle: RigidBody3D) -> void:
	if not is_instance_valid(vehicle) or not _speed_label:
		return
	var speed := vehicle.linear_velocity.length() * 3.6
	_speed_label.text = "%03d KM/H" % int(speed)
	_gear_label.text = "GEAR  %d  •  SPORT" % clampi(int(speed / 42.0) + 1, 1, 6)
