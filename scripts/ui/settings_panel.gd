extends Control

var volume_slider: HSlider
var fullscreen_check: CheckBox

func _ready() -> void:
	volume_slider = %VolumeSlider
	fullscreen_check = %FullscreenCheck
	volume_slider.value = SettingsManager.get_volume() * 100.0
	fullscreen_check.button_pressed = SettingsManager.is_fullscreen()
	volume_slider.value_changed.connect(_on_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)

func _on_volume_changed(value: float) -> void:
	SettingsManager.set_volume(value / 100.0)

func _on_fullscreen_toggled(pressed: bool) -> void:
	SettingsManager.set_fullscreen(pressed)

func _on_back_pressed() -> void:
	SettingsManager.save_settings()
	visible = false
