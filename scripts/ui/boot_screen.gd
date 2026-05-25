extends Control

const BOOT_DURATION := 2.0
const FADE_IN_DURATION := 0.5

var _timer := 0.0
var _fading_in := true
var _advance_triggered := false

@onready var logo: TextureRect = $Logo

func _ready() -> void:
	logo.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(logo, "modulate:a", 1.0, FADE_IN_DURATION)
	tween.tween_callback(func() -> void: _fading_in = false)

func _process(delta: float) -> void:
	if _advance_triggered:
		return
	_timer += delta
	if _timer >= BOOT_DURATION:
		_advance()

func _input(event: InputEvent) -> void:
	if _advance_triggered:
		return
	if event is InputEventKey or event is InputEventMouseButton:
		if event.pressed:
			_advance()

func _advance() -> void:
	_advance_triggered = true
	SceneManager.change_scene("res://scenes/main_menu.tscn")
