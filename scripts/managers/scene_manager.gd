extends Node

signal scene_changed

var _overlay: ColorRect
var _tween: Tween
var _transitioning := false

const FADE_DURATION := 0.3

func _ready() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color.BLACK
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 100
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.add_child(_overlay)
	add_child(layer)
	_set_overlay_fullscreen()
	_overlay.modulate.a = 0.0

func _set_overlay_fullscreen() -> void:
	var vp := get_viewport()
	if vp:
		var size := vp.get_visible_rect().size
		_overlay.size = size
		_overlay.position = Vector2.ZERO

func change_scene(target: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	_set_overlay_fullscreen()
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_tween = create_tween()
	_tween.tween_property(_overlay, "modulate:a", 1.0, FADE_DURATION)
	_tween.tween_callback(func() -> void:
		get_tree().change_scene_to_file(target)
	)
	_tween.tween_interval(0.05)
	_tween.tween_property(_overlay, "modulate:a", 0.0, FADE_DURATION)
	_tween.tween_callback(func() -> void:
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transitioning = false
		scene_changed.emit()
	)

func change_scene_no_fade(target: String) -> void:
	if _transitioning:
		return
	get_tree().change_scene_to_file(target)
