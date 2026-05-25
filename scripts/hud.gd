extends CanvasLayer

const ORB_SIZE := Vector2(34, 42)
const ORB_Y := 170.0
const HP_X := 4.0
const MANA_X := 346.0

var player: CharacterBody2D
var hp_orb: Control
var mana_orb: Control
var hp_label: Label
var mana_label: Label
var hotbar: Control
var inventory_panel: Control
var equipment_panel: Control


func setup(p: CharacterBody2D) -> void:
	player = p
	_build_orbs()
	_build_hotbar()
	_build_labels()
	_build_inventory_panel()
	_build_equipment_panel()
	var pause_menu := Control.new()
	pause_menu.set_script(preload("res://scripts/ui/pause_menu.gd"))
	add_child(pause_menu)
	player.health_changed.connect(_on_hp_changed)
	player.mana_changed.connect(_on_mana_changed)
	_on_hp_changed(player.current_health, player.effective_max_health)
	_on_mana_changed(player.current_mana, player.effective_max_mana)


func _build_orbs() -> void:
	hp_orb = Control.new()
	hp_orb.set_script(preload("res://scripts/orb_display.gd"))
	add_child(hp_orb)
	hp_orb.fill_color = Color(0.75, 0.10, 0.08)
	hp_orb.position = Vector2(HP_X, ORB_Y)
	hp_orb.size = ORB_SIZE

	mana_orb = Control.new()
	mana_orb.set_script(preload("res://scripts/orb_display.gd"))
	add_child(mana_orb)
	mana_orb.fill_color = Color(0.10, 0.28, 0.78)
	mana_orb.position = Vector2(MANA_X, ORB_Y)
	mana_orb.size = ORB_SIZE


func _build_hotbar() -> void:
	hotbar = Control.new()
	hotbar.set_script(preload("res://scripts/ui/hotbar.gd"))
	add_child(hotbar)
	hotbar.setup(player)
	hotbar.toggle_inventory_pressed.connect(_toggle_inventory)


func _build_inventory_panel() -> void:
	inventory_panel = Control.new()
	inventory_panel.set_script(preload("res://scripts/ui/inventory_ui.gd"))
	add_child(inventory_panel)
	inventory_panel.setup(player)


func _build_equipment_panel() -> void:
	equipment_panel = Control.new()
	equipment_panel.set_script(preload("res://scripts/ui/equipment_ui.gd"))
	add_child(equipment_panel)
	equipment_panel.setup(player)


func _toggle_inventory() -> void:
	inventory_panel.toggle()
	equipment_panel.visible = inventory_panel.visible


func _build_labels() -> void:
	var title := Label.new()
	title.text = "大侠传"
	title.position = Vector2(4, 2)
	title.add_theme_font_size_override("font_size", 7)
	title.add_theme_color_override("font_color", Color(0.88, 0.78, 0.48))
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 1)
	add_child(title)

	hp_label = Label.new()
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.position = Vector2(HP_X, ORB_Y + 16)
	hp_label.size = Vector2(ORB_SIZE.x, 12)
	hp_label.add_theme_font_size_override("font_size", 7)
	hp_label.add_theme_color_override("font_color", Color.WHITE)
	hp_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hp_label.add_theme_constant_override("outline_size", 1)
	add_child(hp_label)

	mana_label = Label.new()
	mana_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mana_label.position = Vector2(MANA_X, ORB_Y + 16)
	mana_label.size = Vector2(ORB_SIZE.x, 12)
	mana_label.add_theme_font_size_override("font_size", 7)
	mana_label.add_theme_color_override("font_color", Color.WHITE)
	mana_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	mana_label.add_theme_constant_override("outline_size", 1)
	add_child(mana_label)


func _on_hp_changed(cur: int, mx: int) -> void:
	if hp_orb and hp_orb.has_method("set_values"):
		hp_orb.set_values(float(cur), float(mx))
	if hp_label:
		hp_label.text = "%d/%d" % [cur, mx]


func _on_mana_changed(cur: int, mx: int) -> void:
	if mana_orb and mana_orb.has_method("set_values"):
		mana_orb.set_values(float(cur), float(mx))
	if mana_label:
		mana_label.text = "%d/%d" % [cur, mx]
