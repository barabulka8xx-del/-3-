extends Node

func _ready() -> void:
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		_create_button("◀", "steer_left", Vector2(24, -116), Vector2(104, -20), false)
		_create_button("▶", "steer_right", Vector2(132, -116), Vector2(212, -20), false)
		_create_button("ТОРМОЗ", "brake", Vector2(-224, -116), Vector2(-116, -20), true)
		_create_button("ГАЗ", "accelerate", Vector2(-108, -116), Vector2(-12, -20), true)

func _create_button(label: String, action: String, top_left: Vector2, bottom_right: Vector2, right_side: bool) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(96, 96)
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.modulate = Color(1, 1, 1, 0.78)
	button.anchor_left = 1.0 if right_side else 0.0
	button.anchor_right = 1.0 if right_side else 0.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = top_left.x
	button.offset_top = top_left.y
	button.offset_right = bottom_right.x
	button.offset_bottom = bottom_right.y
	layer.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
