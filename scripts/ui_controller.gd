extends Node

signal play_requested
signal car_change_requested(direction: int)
signal camera_requested
signal weather_requested
signal day_requested
signal pause_requested
signal resume_requested
signal restart_requested
signal menu_requested

const CARS := ["REDLINE GT", "NIGHTFALL", "VORTEX S", "RANGER X", "STREET RS", "ECLIPSE", "THUNDER", "NOVA GT", "APEX R", "PHANTOM"]
const BG := Color(0.018, 0.023, 0.033, 0.98)
const PANEL := Color(0.035, 0.052, 0.073, 0.96)
const BLUE := Color(0.16, 0.68, 0.92)
const ORANGE := Color(0.98, 0.34, 0.16)
var layer: CanvasLayer
var root: Control
var car_index := 0
var load_value := 0.0
var load_done := false
var current_screen := "loading"
var speed_label: Label
var car_label: Label
var setting_quality := 3
var setting_fps := 60
var setting_sensitivity := 5
var _settings_from_pause := false

func _ready() -> void:
	layer = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)
	show_loading()

func _process(delta: float) -> void:
	if current_screen == "loading" and not load_done:
		load_value = minf(1.0, load_value + delta * 0.34)
		var bar := root.get_node_or_null("Loading/Progress") as ProgressBar
		var percent := root.get_node_or_null("Loading/Percent") as Label
		if bar: bar.value = load_value * 100.0
		if percent: percent.text = "%d%%" % int(load_value * 100.0)
		if load_value >= 1.0:
			load_done = true
			await get_tree().create_timer(0.45).timeout
			show_main_menu()

func _clear() -> void:
	for child in root.get_children():
		child.queue_free()

func _panel(parent: Control, rect: Rect2, accent := BLUE) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = accent
	s.set_border_width_all(1)
	s.set_corner_radius_all(18)
	p.add_theme_stylebox_override("panel", s)
	parent.add_child(p)
	return p

func _label(parent: Control, text: String, rect: Rect2, size := 18, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func _button(parent: Control, text: String, rect: Rect2, callback: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color.WHITE)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.23, 0.34, 0.98) if primary else Color(0.035, 0.065, 0.09, 0.98)
	s.border_color = ORANGE if primary else BLUE
	s.set_border_width_all(1)
	s.set_corner_radius_all(14)
	b.add_theme_stylebox_override("normal", s)
	var h := s.duplicate()
	h.bg_color = Color(0.12, 0.32, 0.43, 1)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func _background(title: String, subtitle: String) -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	_label(root, "REDX", Rect2(28, 28, 220, 48), 28, BLUE)
	_label(root, "/  OPEN WORLD", Rect2(118, 35, 260, 34), 13, Color(0.65, 0.75, 0.84))
	_panel(root, Rect2(24, 104, 672, 1), Color(0.12, 0.2, 0.28))
	_label(root, title, Rect2(30, 125, 660, 48), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(root, subtitle, Rect2(30, 174, 660, 34), 12, Color(0.55, 0.67, 0.78), HORIZONTAL_ALIGNMENT_CENTER)

func show_loading() -> void:
	current_screen = "loading"
	_clear()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	_label(root, "REDX", Rect2(40, 420, 640, 90), 48, BLUE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(root, "OPEN WORLD  /  MOBILE EDITION", Rect2(40, 500, 640, 36), 14, Color(0.65, 0.75, 0.84), HORIZONTAL_ALIGNMENT_CENTER)
	_panel(root, Rect2(78, 1000, 564, 22), BLUE)
	var bar := ProgressBar.new()
	bar.name = "Progress"
	bar.position = Vector2(84, 1005)
	bar.size = Vector2(552, 12)
	bar.show_percentage = false
	bar.max_value = 100
	root.add_child(bar)
	_label(root, "ЗАГРУЗКА МИРА", Rect2(80, 1038, 400, 30), 12, Color(0.58, 0.7, 0.8))
	var percent := _label(root, "0%", Rect2(540, 1038, 100, 30), 14, BLUE, HORIZONTAL_ALIGNMENT_RIGHT)
	percent.name = "Percent"
	_label(root, "Подготавливаем автомобили и окружение", Rect2(40, 1100, 640, 32), 12, Color(0.4, 0.5, 0.6), HORIZONTAL_ALIGNMENT_CENTER)

func show_main_menu() -> void:
	current_screen = "menu"
	_clear()
	_background("WELCOME BACK", "СВОБОДА ДВИЖЕНИЯ НАЧИНАЕТСЯ ЗДЕСЬ")
	_panel(root, Rect2(48, 280, 624, 430), ORANGE)
	_label(root, "ТВОЙ АВТОМОБИЛЬ", Rect2(70, 305, 580, 34), 13, Color(0.65, 0.76, 0.86), HORIZONTAL_ALIGNMENT_CENTER)
	_label(root, CARS[car_index], Rect2(70, 630, 580, 42), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(root, "%02d  /  10     •     RANDOM SELECTION" % (car_index + 1), Rect2(70, 672, 580, 25), 11, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_button(root, "ИГРАТЬ", Rect2(72, 770, 576, 76), func(): play_requested.emit(), true)
	_button(root, "ГАРАЖ", Rect2(72, 862, 276, 66), func(): show_garage())
	_button(root, "НАСТРОЙКИ", Rect2(372, 862, 276, 66), func(): show_settings())
	_label(root, "ULTRA VISUALS  •  OPEN WORLD", Rect2(40, 1160, 640, 28), 11, Color(0.38, 0.51, 0.62), HORIZONTAL_ALIGNMENT_CENTER)

func show_garage() -> void:
	current_screen = "garage"
	_clear()
	_background("ГАРАЖ", "ВЫБЕРИ СВОЙ АВТОМОБИЛЬ")
	_panel(root, Rect2(48, 280, 624, 450), ORANGE)
	_label(root, "3D SHOWROOM", Rect2(70, 305, 580, 30), 12, BLUE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(root, CARS[car_index], Rect2(70, 650, 580, 44), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(root, "%02d / 10" % (car_index + 1), Rect2(70, 694, 580, 28), 13, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_button(root, "‹", Rect2(76, 500, 72, 72), func(): _change_car(-1))
	_button(root, "›", Rect2(572, 500, 72, 72), func(): _change_car(1))
	_button(root, "ВЫБРАТЬ ИГРАТЬ", Rect2(72, 790, 576, 70), func(): play_requested.emit(), true)
	_button(root, "НАЗАД", Rect2(72, 880, 576, 62), func(): show_main_menu())

func _change_car(direction: int) -> void:
	car_index = posmod(car_index + direction, CARS.size())
	car_change_requested.emit(direction)
	if current_screen == "garage":
		show_garage()
	elif current_screen == "menu":
		show_main_menu()

func show_settings() -> void:
	current_screen = "settings"
	_apply_settings()
	_clear()
	_background("НАСТРОЙКИ", "НАСТРОЙ ИГРУ ПОД СВОЙ ТЕЛЕФОН")
	_panel(root, Rect2(48, 270, 624, 610))
	_label(root, "КАЧЕСТВО ГРАФИКИ", Rect2(76, 305, 560, 38), 15, Color(0.7, 0.8, 0.9))
	var qualities := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
	_button(root, "−", Rect2(78, 360, 76, 60), _quality_down)
	_label(root, qualities[setting_quality], Rect2(165, 360, 390, 60), 20, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_button(root, "+", Rect2(566, 360, 76, 60), _quality_up)
	_label(root, "ЛИМИТ КАДРОВ", Rect2(76, 465, 560, 38), 15, Color(0.7, 0.8, 0.9))
	_button(root, "30 FPS", Rect2(78, 520, 170, 62), _fps_30)
	_button(root, "45 FPS", Rect2(275, 520, 170, 62), _fps_45)
	_button(root, "60 FPS", Rect2(472, 520, 170, 62), _fps_60)
	_label(root, "ТЕКУЩИЙ ЛИМИТ: %d FPS" % setting_fps, Rect2(76, 600, 560, 30), 12, BLUE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(root, "ЧУВСТВИТЕЛЬНОСТЬ УПРАВЛЕНИЯ", Rect2(76, 670, 560, 38), 15, Color(0.7, 0.8, 0.9))
	_button(root, "−", Rect2(78, 725, 76, 60), _sensitivity_down)
	_label(root, "%d / 10" % setting_sensitivity, Rect2(165, 725, 390, 60), 20, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_button(root, "+", Rect2(566, 725, 76, 60), _sensitivity_up)
	_button(root, "СОХРАНИТЬ И НАЗАД", Rect2(72, 930, 576, 68), func(): show_main_menu(), true)

func show_hud() -> void:
	current_screen = "game"
	_clear()
	var pause := _button(root, "Ⅱ", Rect2(22, 24, 74, 68), func(): show_pause())
	pause.add_theme_font_size_override("font_size", 26)
	_panel(root, Rect2(430, 24, 266, 86))
	speed_label = _label(root, "000 KM/H", Rect2(442, 30, 242, 48), 25, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_label(root, "GEAR 1  •  SPORT", Rect2(442, 76, 242, 22), 10, BLUE, HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(root, Rect2(210, 112, 300, 48), ORANGE)
	car_label = _label(root, "%02d / 10  %s" % [car_index + 1, CARS[car_index]], Rect2(220, 115, 280, 42), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_button(root, "CAM", Rect2(22, 128, 112, 60), func(): camera_requested.emit())
	_button(root, "TIME", Rect2(586, 128, 112, 60), func(): day_requested.emit())
	var left := _button(root, "◀", Rect2(22, 1000, 130, 230), func(): pass)
	_bind_hold(left, "steer_left")
	var right := _button(root, "▶", Rect2(160, 1000, 130, 230), func(): pass)
	_bind_hold(right, "steer_right")
	var brake := _button(root, "BRAKE", Rect2(430, 1040, 120, 190), func(): pass)
	_bind_hold(brake, "brake")
	var gas := _button(root, "GAS  ➤", Rect2(566, 980, 132, 250), func(): pass, true)
	_bind_hold(gas, "accelerate")

func update_speed(value: float) -> void:
	if is_instance_valid(speed_label):
		speed_label.text = "%03d KM/H" % int(value)

func show_pause() -> void:
	current_screen = "pause"
	pause_requested.emit()
	_clear()
	_background("ПАУЗА", "ТВОЯ ПОЕЗДКА ПРИОСТАНОВЛЕНА")
	_button(root, "ПРОДОЛЖИТЬ", Rect2(72, 300, 576, 72), _resume_pressed, true)
	_button(root, "НАСТРОЙКИ", Rect2(72, 390, 576, 66), func(): show_settings_from_pause())
	_button(root, "СМЕНИТЬ ВРЕМЯ СУТОК", Rect2(72, 474, 576, 66), func(): day_requested.emit())
	_button(root, "СМЕНИТЬ КАМЕРУ", Rect2(72, 558, 576, 66), func(): camera_requested.emit())
	_button(root, "СМЕНИТЬ МАШИНУ", Rect2(72, 642, 576, 66), func(): _change_car(1); show_pause())
	_button(root, "ПЕРЕЗАПУСК", Rect2(72, 726, 276, 66), _restart_pressed)
	_button(root, "В ГЛАВНОЕ МЕНЮ", Rect2(372, 726, 276, 66), _menu_pressed)

func show_settings_from_pause() -> void:
	_settings_from_pause = true
	show_settings()

func _bind_hold(button: Button, action: String) -> void:
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.tree_exiting.connect(func(): Input.action_release(action))

func _quality_down() -> void:
	setting_quality = posmod(setting_quality - 1, 4)
	show_settings()

func _quality_up() -> void:
	setting_quality = posmod(setting_quality + 1, 4)
	show_settings()

func _fps_30() -> void:
	setting_fps = 30
	show_settings()

func _fps_45() -> void:
	setting_fps = 45
	show_settings()

func _fps_60() -> void:
	setting_fps = 60
	show_settings()

func _sensitivity_down() -> void:
	setting_sensitivity = maxi(1, setting_sensitivity - 1)
	show_settings()

func _sensitivity_up() -> void:
	setting_sensitivity = mini(10, setting_sensitivity + 1)
	show_settings()

func _resume_pressed() -> void:
	resume_requested.emit()
	show_hud()

func _restart_pressed() -> void:
	restart_requested.emit()
	show_hud()

func _menu_pressed() -> void:
	menu_requested.emit()
	show_main_menu()

func _settings_back() -> void:
	if _settings_from_pause:
		_settings_from_pause = false
		show_pause()
	else:
		show_main_menu()

func _apply_settings() -> void:
	Engine.max_fps = setting_fps
	var scales := [0.62, 0.75, 0.88, 1.0]
	get_viewport().scaling_3d_scale = scales[setting_quality]

func _settings_back() -> void:
	if _settings_from_pause:
		_settings_from_pause = false
		show_pause()
	else:
		show_main_menu()

func _apply_settings() -> void:
	Engine.max_fps = setting_fps
	var scales := [0.62, 0.75, 0.88, 1.0]
	get_viewport().scaling_3d_scale = scales[setting_quality]
