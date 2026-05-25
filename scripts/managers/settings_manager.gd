extends Node

var _config := ConfigFile.new()
var _master_volume: float = 0.8
var _fullscreen: bool = false

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var err := _config.load("user://settings.cfg")
	if err == OK:
		_master_volume = _config.get_value("audio", "master_volume", 0.8)
		_fullscreen = _config.get_value("display", "fullscreen", false)
	_apply_settings()

func save_settings() -> void:
	_config.set_value("audio", "master_volume", _master_volume)
	_config.set_value("display", "fullscreen", _fullscreen)
	_config.save("user://settings.cfg")

func get_volume() -> float:
	return _master_volume

func set_volume(v: float) -> void:
	_master_volume = clampf(v, 0.0, 1.0)
	_apply_settings()

func is_fullscreen() -> bool:
	return _fullscreen

func set_fullscreen(v: bool) -> void:
	_fullscreen = v
	_apply_settings()

func _apply_settings() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(_master_volume))
	if _fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
