extends Label
class_name DamageNumber

var _lifetime: float = 0.8
var _elapsed: float = 0.0
var _start_pos: Vector2


func _ready() -> void:
	_start_pos = position
	z_index = 10


static func create(damage: int, pos: Vector2, parent: Node) -> void:
	var label := Label.new()
	label.text = str(damage)
	label.position = pos + Vector2(randf_range(-4, 4), -8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(1, 0.2, 0.2))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 1)
	label.set_script(preload("res://scripts/damage_number.gd"))
	parent.call_deferred("add_child", label)


func _process(delta: float) -> void:
	_elapsed += delta
	position = _start_pos + Vector2(0, -_elapsed * 20.0)
	modulate.a = 1.0 - (_elapsed / _lifetime)
	if _elapsed >= _lifetime:
		queue_free()
