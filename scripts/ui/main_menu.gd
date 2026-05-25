extends Control

var settings_panel: Control
var continue_button: TextureButton

func _ready() -> void:
	continue_button = %ContinueButton
	settings_panel = %SettingsPanel
	settings_panel.visible = false
	continue_button.disabled = not SaveManager.has_save(0)
	continue_button.modulate.a = 0.5 if continue_button.disabled else 1.0

func _on_start_pressed() -> void:
	SceneManager.change_scene("res://scenes/loading_screen.tscn")

func _on_continue_pressed() -> void:
	if SaveManager.has_save(0):
		SaveManager.load_game(0)

func _on_settings_pressed() -> void:
	settings_panel.visible = true

func _on_quit_pressed() -> void:
	get_tree().quit()
