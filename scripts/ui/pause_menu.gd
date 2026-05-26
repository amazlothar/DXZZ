extends Control

var _is_paused := false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.5)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var panel := ColorRect.new()
	panel.color = Color(0.10, 0.08, 0.05, 0.95)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -60
	panel.offset_top = -50
	panel.offset_right = 60
	panel.offset_bottom = 50
	add_child(panel)

	var title := Label.new()
	title.text = "暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(50, 5)
	title.size = Vector2(60, 14)
	title.add_theme_font_size_override("font_size", 8)
	title.add_theme_color_override("font_color", Color(0.85, 0.75, 0.50))
	panel.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "继续游戏"
	resume_btn.position = Vector2(20, 25)
	resume_btn.size = Vector2(80, 20)
	resume_btn.pressed.connect(_on_resume)
	panel.add_child(resume_btn)

	var menu_btn := Button.new()
	menu_btn.text = "返回主菜单"
	menu_btn.position = Vector2(20, 50)
	menu_btn.size = Vector2(80, 20)
	menu_btn.pressed.connect(_on_return_to_menu)
	panel.add_child(menu_btn)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _is_paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()

func _pause() -> void:
	_is_paused = true
	get_tree().paused = true
	visible = true

func _resume() -> void:
	_is_paused = false
	get_tree().paused = false
	visible = false

func _on_resume() -> void:
	_resume()

func _on_return_to_menu() -> void:
	get_tree().paused = false
	_is_paused = false
	SceneManager.change_scene("res://scenes/main_menu.tscn")
