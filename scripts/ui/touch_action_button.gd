class_name TouchActionButton
extends PanelContainer
## Multi-touch Android control pad backed by Godot's native TouchScreenButton.
## Supports simultaneous multi-finger holds (e.g., Steer + Throttle + Nitro) and mouse emulation.

@export var action_name: StringName = &""
@export var button_text: String = "BTN"
@export var accent_color: Color = Color(0.0, 0.898, 1.0, 1.0)

var _touch_btn: TouchScreenButton
var _shape: RectangleShape2D
var _label: Label
var _style: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_visual_style()
	_build_label()
	_build_touch_button()
	resized.connect(_sync_hitbox)
	call_deferred("_sync_hitbox")

func _build_visual_style() -> void:
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.04, 0.055, 0.11, 0.72)
	_style.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.75)
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(14)
	add_theme_stylebox_override("panel", _style)

func _build_label() -> void:
	_label = Label.new()
	_label.text = button_text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 0.95))
	_label.add_theme_font_size_override("font_size", 20)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

func _build_touch_button() -> void:
	_shape = RectangleShape2D.new()
	_touch_btn = TouchScreenButton.new()
	_touch_btn.shape = _shape
	_touch_btn.action = action_name
	_touch_btn.passby_press = true
	_touch_btn.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	_touch_btn.pressed.connect(_on_pressed)
	_touch_btn.released.connect(_on_released)
	add_child(_touch_btn)

func _sync_hitbox() -> void:
	if _shape != null and _touch_btn != null:
		_shape.size = size
		_touch_btn.position = size * 0.5

func _on_pressed() -> void:
	if _style != null:
		_style.bg_color = Color(accent_color.r * 0.35, accent_color.g * 0.35, accent_color.b * 0.35, 0.88)
		_style.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 1.0)
	modulate = Color(1.08, 1.08, 1.08, 1.0)

func _on_released() -> void:
	if _style != null:
		_style.bg_color = Color(0.04, 0.055, 0.11, 0.72)
		_style.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.75)
	modulate = Color.WHITE
