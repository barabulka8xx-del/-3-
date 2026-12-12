extends Node

signal play_requested
signal garage_requested
signal car_selected(index: int)
signal camera_requested
signal weather_requested
signal day_requested
signal pause_requested
signal resume_requested
signal restart_requested

const CARS := ["REDLINE GT", "NIGHTFALL R", "VORTEX X", "APEX SEDAN", "STREET SEDAN", "ECLIPSE SUV", "THUNDER SUV", "NOVA VAN", "CARGO SPORT", "TITAN PICKUP"]
const CLASSES := ["SPORT", "SPORT", "HYPERCAR", "SPORT SEDAN", "SEDAN", "SUV", "OFF-ROAD", "VAN", "UTILITY", "PICKUP"]
const DESCRIPTIONS := [
	"Лёгкое спортивное купе для быстрых трасс.",
	"Трековый характер и точное управление.",
	"Максимальная динамика и агрессивный силуэт.",
	"Сбалансированный спортивный седан.",
	"Комфортный автомобиль для города.",
	"Высокий клиренс и уверенная посадка.",
	"Мощный внедорожник для грунтовых дорог.",
	"Просторный автомобиль для путешествий.",
	"Практичный коммерческий автомобиль.",
	"Пикап для дальних поездок и бездорожья."
]
const BLUE := Color(0.24, 0.72, 1.0)
const ORANGE := Color(1.0, 0.34, 0.16)
var car_index := 0
var current_screen := "game"
var setting_quality := 1
var setting_fps := 60
var speed_label: Label
var gear_label: Label
var _root: Control
var _layer: CanvasLayer
var _held: Array[String] = []
var _settings_from_pause := false

func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_layer.add_child(_root)

func _clear() -> void:
	_release_all()
	for child in _root.get_children():
		child.queue_free()
	speed_label = null
	gear_label = null

func _panel(parent: Control, rect: Rect2, fill: Color, border: Color, radius := 14) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	p.add_theme_stylebox_override("panel", s)
	parent.add_child(p)
	return p

func _label(parent: Control, text_value: String, rect: Rect2, size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text_value
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	parent.add_child(l)
	return l

func _button(parent: Control, text_value: String, rect: Rect2, callback: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = text_value
	b.position = rect.position
	b.size = rect.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color.WHITE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.045, 0.085, 0.13, 0.94) if not accent else Color(0.72, 0.19, 0.08, 0.98)
	normal.border_color = BLUE if not accent else ORANGE
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", normal)
	var pressed := normal.duplicate()
	pressed.bg_color = Color(0.10, 0.25, 0.36, 1.0) if not accent else Color(0.92, 0.28, 0.10, 1.0)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover", pressed)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func _hold_button(parent: Control, caption: String, rect: Rect2, action: String, accent := false) -> void:
	var b := _button(parent, caption, rect, func(): pass, accent)
	b.button_down.connect(func():
		if not _held.has(action):
			_held.append(action)
		Input.action_press(action)
	)
	b.button_up.connect(func(): _release(action))
	b.tree_exiting.connect(func(): _release(action))

func _release(action: String) -> void:
	Input.action_release(action)
	_held.erase(action)

func _release_all() -> void:
	for action in _held:
		Input.action_release(action)
	_held.clear()
	for action in ["accelerate", "brake", "steer_left", "steer_right"]:
		Input.action_release(action)

func show_hud() -> void:
	current_screen = "game"
	_clear()
	var viewport := get_viewport().get_visible_rect().size
	var w := viewport.x
	var h := viewport.y
	_panel(_root, Rect2(14, 12, minf(w - 28, 560), 54), Color(0.015, 0.035, 0.06, 0.84), Color(0.13, 0.48, 0.68, 0.9), 13)
	_label(_root, "REDX", Rect2(28, 18, 82, 38), 22, BLUE)
	_button(_root, "ГАРАЖ", Rect2(112, 20, 92, 38), func(): garage_requested.emit())
	_button(_root, "КАМЕРА", Rect2(210, 20, 92, 38), func(): camera_requested.emit())
	_button(_root, "ПОГОДА", Rect2(308, 20, 92, 38), func(): weather_requested.emit())
	_button(_root, "ВРЕМЯ", Rect2(406, 20, 76, 38), func(): day_requested.emit())
	_button(_root, "Ⅱ", Rect2(486, 20, 64, 38), func(): show_pause())
	_panel(_root, Rect2(w - 172, 78, 156, 66), Color(0.015, 0.035, 0.06, 0.78), Color(0.12, 0.48, 0.68, 0.7))
	speed_label = _label(_root, "000", Rect2(w - 160, 78, 132, 43), 29, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	gear_label = _label(_root, "KM/H  •  GEAR 1", Rect2(w - 160, 116, 132, 22), 10, BLUE, HORIZONTAL_ALIGNMENT_RIGHT)
	var control_y := h - 112.0
	_hold_button(_root, "◀", Rect2(18, control_y, 88, 88), "steer_left")
	_hold_button(_root, "▶", Rect2(114, control_y, 88, 88), "steer_right")
	_hold_button(_root, "ТОРМОЗ", Rect2(w - 204, control_y + 8, 86, 80), "brake")
	_hold_button(_root, "ГАЗ", Rect2(w - 108, control_y, 90, 88), "accelerate", true)

func update_speed(value: float) -> void:
	if is_instance_valid(speed_label):
		speed_label.text = "%03d" % int(value)
	if is_instance_valid(gear_label):
		gear_label.text = "KM/H  •  GEAR %d" % clampi(int(value / 38.0) + 1, 1, 6)

func show_garage() -> void:
	current_screen = "garage"
	_clear()
	var viewport := get_viewport().get_visible_rect().size
	var w := viewport.x
	var h := viewport.y
	_panel(_root, Rect2(10, 10, w - 20, h - 20), Color(0.008, 0.018, 0.032, 0.97), Color(0.12, 0.52, 0.72), 18)
	_label(_root, "REDX  /  ГАРАЖ", Rect2(28, 18, 300, 42), 23, BLUE)
	_button(_root, "×", Rect2(w - 70, 16, 48, 42), func(): play_requested.emit())
	var list_x := 28.0
	var list_y := 76.0
	var list_w := w * 0.36
	var list_h := h - 158.0
	_panel(_root, Rect2(list_x, list_y, list_w, list_h), Color(0.025, 0.05, 0.075, 0.96), Color(0.10, 0.28, 0.40), 12)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(list_x + 8, list_y + 8)
	scroll.size = Vector2(list_w - 16, list_h - 16)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5)
	scroll.add_child(list)
	for i in range(CARS.size()):
		var selected_index := i
		var item := Button.new()
		item.custom_minimum_size = Vector2(0, 46)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.text = "%02d   %s" % [i + 1, CARS[i]]
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.focus_mode = Control.FOCUS_NONE
		item.add_theme_font_size_override("font_size", 12)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.15, 0.22, 0.29) if i == car_index else Color(0.045, 0.075, 0.10)
		style.border_color = ORANGE if i == car_index else Color(0.08, 0.20, 0.29)
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		item.add_theme_stylebox_override("normal", style)
		item.add_theme_stylebox_override("hover", style)
		item.pressed.connect(func(): car_selected.emit(selected_index))
		list.add_child(item)
	var right_x := list_x + list_w + 28.0
	var right_w := w - right_x - 34.0
	_label(_root, "ВЫБРАННЫЙ АВТОМОБИЛЬ", Rect2(right_x, 90, right_w, 25), 11, BLUE)
	_label(_root, CARS[car_index], Rect2(right_x, 120, right_w, 42), 25, Color.WHITE)
	_label(_root, CLASSES[car_index] + "   •   %02d / 10" % (car_index + 1), Rect2(right_x, 164, right_w, 24), 12, ORANGE)
	_panel(_root, Rect2(right_x, 204, right_w, h - 300), Color(0.025, 0.05, 0.075, 0.72), Color(0.08, 0.23, 0.34), 12)
	_label(_root, "3D-МОДЕЛЬ АВТОМОБИЛЯ", Rect2(right_x + 14, 216, right_w - 28, 22), 10, BLUE)
	_label(_root, DESCRIPTIONS[car_index], Rect2(right_x + 14, 248, right_w - 28, 42), 12, Color(0.80, 0.86, 0.91))
	_label(_root, "МОЩНОСТЬ     •     СКОРОСТЬ     •     УПРАВЛЕНИЕ", Rect2(right_x + 14, h - 96, right_w - 28, 22), 10, Color(0.66, 0.76, 0.84))
	_button(_root, "ЕХАТЬ", Rect2(w - 220, h - 64, 190, 42), func(): play_requested.emit(), true)

func show_pause() -> void:
	current_screen = "pause"
	pause_requested.emit()
	_clear()
	var w := get_viewport().get_visible_rect().size.x
	var h := get_viewport().get_visible_rect().size.y
	_panel(_root, Rect2(w * 0.32, h * 0.12, w * 0.36, h * 0.76), Color(0.008, 0.02, 0.035, 0.96), BLUE, 18)
	_label(_root, "ПАУЗА", Rect2(w * 0.36, h * 0.17, w * 0.28, 48), 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_button(_root, "ПРОДОЛЖИТЬ", Rect2(w * 0.37, h * 0.29, w * 0.26, 44), _resume, true)
	_button(_root, "ГАРАЖ", Rect2(w * 0.37, h * 0.41, w * 0.26, 42), func(): garage_requested.emit())
	_button(_root, "НАСТРОЙКИ", Rect2(w * 0.37, h * 0.53, w * 0.26, 42), show_settings)
	_button(_root, "ПЕРЕЗАПУСК", Rect2(w * 0.37, h * 0.65, w * 0.26, 42), _restart)

func show_settings() -> void:
	_settings_from_pause = true
	current_screen = "settings"
	_clear()
	var w := get_viewport().get_visible_rect().size.x
	var h := get_viewport().get_visible_rect().size.y
	_panel(_root, Rect2(w * 0.28, h * 0.12, w * 0.44, h * 0.76), Color(0.008, 0.02, 0.035, 0.97), BLUE, 18)
	_label(_root, "НАСТРОЙКИ", Rect2(w * 0.32, h * 0.17, w * 0.36, 42), 25, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_root, "ГРАФИКА", Rect2(w * 0.34, h * 0.31, w * 0.16, 30), 13, BLUE)
	_button(_root, "НИЖЕ", Rect2(w * 0.52, h * 0.30, w * 0.08, 38), func(): setting_quality = maxi(0, setting_quality - 1); _apply_settings(); show_settings())
	_button(_root, "ВЫШЕ", Rect2(w * 0.61, h * 0.30, w * 0.08, 38), func(): setting_quality = mini(2, setting_quality + 1); _apply_settings(); show_settings())
	_label(_root, ["LOW", "MEDIUM", "HIGH"][setting_quality], Rect2(w * 0.34, h * 0.43, w * 0.34, 28), 15, ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	_button(_root, "30 FPS", Rect2(w * 0.34, h * 0.53, w * 0.10, 38), func(): setting_fps = 30; _apply_settings(); show_settings())
	_button(_root, "45 FPS", Rect2(w * 0.45, h * 0.53, w * 0.10, 38), func(): setting_fps = 45; _apply_settings(); show_settings())
	_button(_root, "60 FPS", Rect2(w * 0.56, h * 0.53, w * 0.10, 38), func(): setting_fps = 60; _apply_settings(); show_settings())
	_button(_root, "НАЗАД", Rect2(w * 0.40, h * 0.70, w * 0.20, 42), func(): show_pause())

func _apply_settings() -> void:
	Engine.max_fps = setting_fps
	var scales := [0.62, 0.72, 0.82]
	get_viewport().scaling_3d_scale = scales[setting_quality]

func _resume() -> void:
	resume_requested.emit()
	show_hud()

func _restart() -> void:
	restart_requested.emit()
	show_hud()

func _exit_tree() -> void:
	_release_all()
