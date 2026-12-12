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
signal garage_requested
signal car_selected(index: int)

const CARS := ["REDLINE GT", "NIGHTFALL R", "VORTEX X", "APEX SEDAN", "STREET SEDAN", "ECLIPSE SUV", "THUNDER SUV", "NOVA VAN", "CARGO SPORT", "TITAN PICKUP"]
const CAR_CLASSES := ["СПОРТКАР", "СПОРТКАР", "СПОРТКАР", "СПОРТСЕДАН", "ЛЕГКОВАЯ", "ВНЕДОРОЖНИК", "ВНЕДОРОЖНИК", "МИНИВЭН", "ФУРГОН", "ПИКАП 4×4"]
const CAR_DESCRIPTIONS := [
	"Низкий кузов • высокая скорость • точное управление",
	"Агрессивное купе • мощный разгон • спортивная подвеска",
	"Футуристичное купе • максимальная динамика",
	"Спортивный седан • скорость и устойчивость",
	"Городской седан • комфорт и сбалансированность",
	"Премиальный SUV • полный характер • высокий клиренс",
	"Крупный внедорожник • мягкая подвеска • бездорожье",
	"Пассажирский минивэн • просторный салон",
	"Городской фургон • практичность и грузовой кузов",
	"Пикап 4×4 • высокий клиренс • тяговитость"
]
const BLUE := Color(0.12, 0.68, 0.94)
const ORANGE := Color(1.0, 0.34, 0.13)
const BG := Color(0.012, 0.018, 0.028, 0.94)
const ART := "res://assets/redx_showcase.svg"

var layer: CanvasLayer
var root: Control
var car_index := 0
var load_value := 0.0
var load_done := false
var current_screen := "loading"
var speed_label: Label
var gear_label: Label
var setting_quality := 3
var setting_fps := 60
var setting_sensitivity := 5
var _settings_from_pause := false
var _held_actions: Array[String] = []
var minimap_display: Control

func _ready() -> void:
	layer = CanvasLayer.new()
	layer.layer = 30
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)
	get_tree().create_timer(0.1).timeout.connect(_attach_ui_layer, CONNECT_ONE_SHOT)
	show_loading()

func _attach_ui_layer() -> void:
	if is_instance_valid(layer) and not layer.is_inside_tree():
		add_child(layer)

func _process(delta: float) -> void:
	if not is_instance_valid(root):
		return
	if current_screen == "loading" and not load_done:
		load_value = minf(1.0, load_value + delta * 0.42)
		var bar := root.get_node_or_null("LoadBar") as ProgressBar
		var pct := root.get_node_or_null("LoadPercent") as Label
		if bar: bar.value = load_value * 100.0
		if pct: pct.text = "%02d%%" % int(load_value * 100.0)
		if load_value >= 1.0:
			load_done = true
			await get_tree().create_timer(0.35).timeout
			show_hud()
			play_requested.emit()

func _clear() -> void:
	_release_all_controls()
	for child in root.get_children():
		child.queue_free()

func _size() -> Vector2:
	return get_viewport().get_visible_rect().size

func _rect(x: float, y: float, w: float, h: float) -> Rect2:
	var s := _size()
	return Rect2(x * s.x / 1280.0, y * s.y / 720.0, w * s.x / 1280.0, h * s.y / 720.0)

func _background(dim := 0.34) -> void:
	# Transparent HUD over the real 3D showroom camera.
	var panel := ColorRect.new()
	panel.color = Color(0.004, 0.009, 0.016, clampf(dim + 0.28, 0.45, 0.82))
	panel.position = _rect(0, 0, 470, 720).position
	panel.size = _rect(0, 0, 470, 720).size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var edge := ColorRect.new()
	edge.color = Color(0.04, 0.58, 0.82, 0.95)
	edge.position = _rect(466, 0, 2, 720).position
	edge.size = _rect(466, 0, 2, 720).size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(edge)

func _label(text: String, r: Rect2, size := 18, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	root.add_child(l)
	return l

func _button(text: String, r: Rect2, cb: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.09, 0.14, 0.96) if not primary else Color(0.035, 0.34, 0.52, 0.98)
	normal.border_color = ORANGE if primary else Color(0.12, 0.55, 0.76, 0.9)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(9)
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	b.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.08, 0.22, 0.32, 1)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(cb)
	root.add_child(b)
	return b

func _brand() -> void:
	_label("REDX", _rect(42, 24, 180, 54), 34, BLUE)
	_label("OPEN WORLD  /  MOBILE EDITION", _rect(44, 75, 340, 24), 11, Color(0.72, 0.81, 0.88))
	_label("01  —  10", _rect(1080, 30, 150, 26), 13, Color(0.85, 0.9, 0.95), HORIZONTAL_ALIGNMENT_RIGHT)

func show_loading() -> void:
	current_screen = "loading"
	_clear()
	_background(0.48)
	_label("REDX", _rect(400, 225, 480, 88), 64, BLUE, HORIZONTAL_ALIGNMENT_CENTER)
	_label("OPEN WORLD  /  MOBILE EDITION", _rect(400, 308, 480, 30), 14, Color(0.86, 0.9, 0.95), HORIZONTAL_ALIGNMENT_CENTER)
	var line := ColorRect.new()
	line.color = Color(0.1, 0.6, 0.83, 0.9)
	line.position = _rect(300, 580, 680, 2).position
	line.size = _rect(300, 580, 680, 2).size
	root.add_child(line)
	var bar := ProgressBar.new()
	bar.name = "LoadBar"
	bar.position = _rect(300, 600, 680, 14).position
	bar.size = _rect(300, 600, 680, 14).size
	bar.max_value = 100
	bar.show_percentage = false
	root.add_child(bar)
	_label("ЗАГРУЗКА МИРА", _rect(300, 620, 300, 28), 12, Color(0.72, 0.82, 0.9)).name = "LoadCaption"
	_label("00%", _rect(900, 620, 80, 28), 14, BLUE, HORIZONTAL_ALIGNMENT_RIGHT).name = "LoadPercent"
	_label("ПОДГОТОВКА МАШИН И ОКРУЖЕНИЯ", _rect(350, 660, 580, 24), 10, Color(0.55, 0.65, 0.75), HORIZONTAL_ALIGNMENT_CENTER)

func show_main_menu() -> void:
	# The game no longer has a separate main menu.
	play_requested.emit()
	show_hud()

func show_garage() -> void:
	current_screen = "garage"
	_clear()
	var shade := ColorRect.new()
	shade.color = Color(0.006, 0.012, 0.022, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(shade)
	_label("REDX  /  OPEN WORLD", _rect(38, 20, 420, 34), 19, BLUE)
	_label("ГАРАЖ", _rect(38, 66, 430, 52), 34, Color.WHITE)
	_label("ВЫБЕРИ АВТОМОБИЛЬ", _rect(40, 122, 340, 24), 12, Color(0.65, 0.76, 0.86))
	_button("×", _rect(1190, 22, 52, 48), func(): play_requested.emit())
	var list_panel := Panel.new()
	list_panel.position = _rect(38, 158, 350, 520).position
	list_panel.size = _rect(38, 158, 350, 520).size
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.045, 0.066, 0.98)
	panel_style.border_color = Color(0.12, 0.34, 0.48, 0.9)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(12)
	list_panel.add_theme_stylebox_override("panel", panel_style)
	root.add_child(list_panel)
	var scroll := ScrollContainer.new()
	scroll.position = _rect(48, 168, 330, 500).position
	scroll.size = _rect(48, 168, 330, 500).size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	for i in range(CARS.size()):
		var item := Button.new()
		item.custom_minimum_size = Vector2(0, 58)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.text = "%02d   %s\\n       %s" % [i + 1, CARS[i], CAR_CLASSES[i]]
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.focus_mode = Control.FOCUS_NONE
		item.add_theme_font_size_override("font_size", 13)
		var item_style := StyleBoxFlat.new()
		item_style.bg_color = Color(0.12, 0.20, 0.28, 1.0) if i == car_index else Color(0.045, 0.075, 0.105, 1.0)
		item_style.border_color = ORANGE if i == car_index else Color(0.10, 0.22, 0.31, 1.0)
		item_style.set_border_width_all(1)
		item_style.set_corner_radius_all(8)
		item.add_theme_stylebox_override("normal", item_style)
		item.add_theme_stylebox_override("hover", item_style)
		item.add_theme_stylebox_override("pressed", item_style)
		item.pressed.connect(func(): _select_garage_car(i))
		list.add_child(item)
	_label("ВЫБРАННЫЙ АВТОМОБИЛЬ", _rect(430, 158, 500, 26), 12, Color(0.65, 0.76, 0.86))
	_label(CARS[car_index], _rect(430, 190, 700, 48), 30, Color.WHITE)
	_label("%s   •   %02d / 10" % [CAR_CLASSES[car_index], car_index + 1], _rect(432, 238, 500, 26), 13, ORANGE)
	_label("3D-ПРОСМОТР АВТОМОБИЛЯ", _rect(430, 500, 500, 24), 10, Color(0.62, 0.74, 0.84))
	_label(CAR_DESCRIPTIONS[car_index], _rect(430, 530, 790, 42), 13, Color(0.78, 0.84, 0.9))
	_label("ХАРАКТЕРИСТИКИ", _rect(430, 578, 260, 24), 12, BLUE)
	var stats := [
		["МОЩНОСТЬ", ["520 л.с.", "610 л.с.", "680 л.с.", "340 л.с.", "220 л.с.", "380 л.с.", "420 л.с.", "190 л.с.", "210 л.с.", "310 л.с."][car_index]],
		["МАКС. СКОРОСТЬ", ["320 км/ч", "335 км/ч", "350 км/ч", "260 км/ч", "210 км/ч", "220 км/ч", "205 км/ч", "175 км/ч", "185 км/ч", "195 км/ч"][car_index]],
		["РАЗГОН 0–100", ["3,8 сек", "3,4 сек", "3,1 сек", "5,2 сек", "8,4 сек", "6,8 сек", "7,4 сек", "10,2 сек", "9,6 сек", "7,9 сек"][car_index]],
		["ПРИВОД", ["RWD", "AWD", "AWD", "RWD", "FWD", "AWD", "4×4", "FWD", "RWD", "4×4"][car_index]]
	]
	for i in range(stats.size()):
		var col := i % 2
		var row := i / 2
		_label(stats[i][0], _rect(430 + col * 330, 604 + row * 26, 190, 20), 10, Color(0.56, 0.68, 0.78))
		_label(stats[i][1], _rect(610 + col * 330, 604 + row * 26, 140, 20), 13, Color.WHITE)
	_button("ЕХАТЬ", _rect(920, 660, 300, 48), func(): play_requested.emit(), true)

func _select_garage_car(index: int) -> void:
	car_index = clampi(index, 0, CARS.size() - 1)
	car_selected.emit(car_index)
	show_garage()

func show_settings() -> void:
	current_screen = "settings"
	_apply_settings()
	_clear()
	_background(0.52)
	_brand()
	_label("НАСТРОЙКИ", _rect(48, 130, 450, 54), 34)
	_label("КАЧЕСТВО ГРАФИКИ", _rect(50, 218, 360, 28), 13, Color(0.7, 0.8, 0.88))
	var names := ["LOW", "MEDIUM", "HIGH", "ULTRA"]
	_button("−", _rect(48, 258, 64, 48), _quality_down)
	_label(names[setting_quality], _rect(124, 258, 250, 48), 20, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_button("+", _rect(386, 258, 64, 48), _quality_up)
	_label("ЧАСТОТА КАДРОВ", _rect(50, 340, 360, 28), 13, Color(0.7, 0.8, 0.88))
	_button("30 FPS", _rect(48, 380, 124, 48), _fps_30)
	_button("45 FPS", _rect(184, 380, 124, 48), _fps_45)
	_button("60 FPS", _rect(320, 380, 124, 48), _fps_60)
	_label("ЧУВСТВИТЕЛЬНОСТЬ УПРАВЛЕНИЯ", _rect(50, 466, 390, 28), 13, Color(0.7, 0.8, 0.88))
	_button("−", _rect(48, 506, 64, 48), _sensitivity_down)
	_label("%d / 10" % setting_sensitivity, _rect(124, 506, 250, 48), 20, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_button("+", _rect(386, 506, 64, 48), _sensitivity_up)
	_button("СОХРАНИТЬ И НАЗАД", _rect(48, 600, 396, 58), _settings_back, true)

func show_hud() -> void:
	current_screen = "game"
	_clear()
	var pause := _button("Ⅱ", _rect(24, 22, 64, 58), func(): show_pause())
	pause.add_theme_font_size_override("font_size", 25)
	speed_label = _label("000 KM/H", _rect(1020, 22, 230, 56), 29, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	gear_label = _label("GEAR 1   /   SPORT", _rect(1030, 76, 220, 22), 11, BLUE, HORIZONTAL_ALIGNMENT_RIGHT)
	_button("КАМЕРА", _rect(24, 96, 124, 44), func(): camera_requested.emit())
	_button("ВРЕМЯ СУТОК", _rect(296, 96, 150, 44), func(): day_requested.emit())
	_button("ПОГОДА", _rect(456, 96, 124, 44), func(): weather_requested.emit())
	var left := _button("◀", _rect(24, 570, 112, 116), func(): pass)
	_bind_hold(left, "steer_left")
	var right := _button("▶", _rect(146, 570, 112, 116), func(): pass)
	_bind_hold(right, "steer_right")
	var brake := _button("ТОРМОЗ", _rect(930, 570, 140, 116), func(): pass)
	_bind_hold(brake, "brake")
	var gas := _button("ГАЗ", _rect(1080, 550, 170, 136), func(): pass, true)
	_bind_hold(gas, "accelerate")

func update_speed(value: float) -> void:
	if is_instance_valid(speed_label):
		speed_label.text = "%03d KM/H" % int(value)
	if is_instance_valid(gear_label):
		var gear := clampi(int(value / 42.0) + 1, 1, 6)
		gear_label.text = "GEAR %d   /   SPORT" % gear

func show_pause() -> void:
	current_screen = "pause"
	pause_requested.emit()
	_clear()
	_background(0.62)
	_brand()
	_label("ПАУЗА", _rect(48, 120, 430, 58), 36)
	_button("ПРОДОЛЖИТЬ", _rect(48, 210, 390, 58), _resume_pressed, true)
	_button("НАСТРОЙКИ", _rect(48, 280, 390, 52), func(): show_settings_from_pause())
	_button("СМЕНИТЬ ВРЕМЯ СУТОК", _rect(48, 344, 390, 52), func(): day_requested.emit())
	_button("СМЕНИТЬ КАМЕРУ", _rect(48, 408, 390, 52), func(): camera_requested.emit())
	_button("СМЕНИТЬ МАШИНУ", _rect(48, 472, 390, 52), _change_car_from_pause)
	_button("ПЕРЕЗАПУСК", _rect(48, 536, 190, 52), _restart_pressed)
	_button("В МИР", _rect(248, 536, 190, 52), _menu_pressed)

func show_settings_from_pause() -> void:
	_settings_from_pause = true
	show_settings()

func _bind_hold(button: Button, action: String) -> void:
	# Keep the virtual control pressed only while the finger/mouse is on it.
	button.button_down.connect(func():
		if not _held_actions.has(action):
			_held_actions.append(action)
		Input.action_press(action, 1.0)
	)
	button.button_up.connect(func(): _release_action(action))
	button.mouse_exited.connect(func(): _release_action(action))
	button.tree_exiting.connect(func(): _release_action(action))
	button.focus_exited.connect(func(): _release_action(action))

func _release_action(action: String) -> void:
	Input.action_release(action)
	_held_actions.erase(action)

func _release_all_controls() -> void:
	for action in _held_actions:
		Input.action_release(action)
	_held_actions.clear()
	for action in ["accelerate", "brake", "steer_left", "steer_right"]:
		Input.action_release(action)

func _exit_tree() -> void:
	_release_all_controls()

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
func _change_car(direction: int) -> void:
	car_change_requested.emit(direction)
	car_index = posmod(car_index + direction, CARS.size())

func _change_car_from_pause() -> void:
	_change_car(1)
	show_pause()
