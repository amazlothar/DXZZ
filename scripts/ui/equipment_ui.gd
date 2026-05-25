extends Control

var player: CharacterBody2D

const SLOT_SIZE := 24.0
const SLOT_COUNT := 3
const PADDING := 4.0

var _hovered_slot: int = -1

func setup(p: CharacterBody2D) -> void:
	player = p
	player.equipment.equipment_changed.connect(queue_redraw)
	player.inventory.inventory_changed.connect(queue_redraw)
	var panel_w := SLOT_COUNT * SLOT_SIZE + (SLOT_COUNT - 1) * 4 + PADDING * 2
	size = Vector2(panel_w, SLOT_SIZE + PADDING * 2 + 12)
	position = Vector2((384.0 - panel_w) * 0.5, 2.0)
	visible = false

func _process(_delta: float) -> void:
	if not visible or not player or not player.equipment:
		return
	var new_hover := _get_equip_slot_at(get_local_mouse_position())
	if new_hover != _hovered_slot:
		_hovered_slot = new_hover
		queue_redraw()

func _draw() -> void:
	if not player or not player.equipment:
		return
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.12, 0.09, 0.05, 0.92))
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(0.30, 0.24, 0.12, 0.92))
	draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(0.06, 0.05, 0.04, 0.95))

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(PADDING, 11), "装备", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.85, 0.75, 0.50))

	var slots := [ItemData.EquipSlot.WEAPON, ItemData.EquipSlot.ARMOR, ItemData.EquipSlot.ACCESSORY]
	var labels := ["武器", "护甲", "饰品"]

	for i in range(SLOT_COUNT):
		var x := PADDING + i * (SLOT_SIZE + 4)
		var y := 14 + PADDING
		var bg := Color(0.16, 0.13, 0.10)
		if i == _hovered_slot:
			bg = Color(0.25, 0.20, 0.12)
		draw_rect(Rect2(x, y, SLOT_SIZE, SLOT_SIZE), bg)
		draw_rect(Rect2(x, y, SLOT_SIZE, 1), Color(0.45, 0.38, 0.20))
		draw_rect(Rect2(x, y, 1, SLOT_SIZE), Color(0.45, 0.38, 0.20))

		var equipped_id: String = player.equipment.get_equipped_id(slots[i])
		if equipped_id != "":
			var data := ItemDatabase.get_item(equipped_id)
			if data:
				draw_rect(Rect2(x + 1, y + 1, SLOT_SIZE - 2, SLOT_SIZE - 2), Color(0.20, 0.18, 0.12))
				draw_string(font, Vector2(x + 2, y + SLOT_SIZE - 4), data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.9, 0.85, 0.7))
		else:
			draw_string(font, Vector2(x + 3, y + SLOT_SIZE * 0.5 + 2), labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.35, 0.30, 0.25))

	if _hovered_slot >= 0:
		_draw_equip_tooltip(_hovered_slot)

func _draw_equip_tooltip(equip_index: int) -> void:
	var slots := [ItemData.EquipSlot.WEAPON, ItemData.EquipSlot.ARMOR, ItemData.EquipSlot.ACCESSORY]
	if equip_index < 0 or equip_index >= slots.size():
		return
	var equipped_id: String = player.equipment.get_equipped_id(slots[equip_index])
	if equipped_id == "":
		return
	var data := ItemDatabase.get_item(equipped_id)
	if not data:
		return

	var font := ThemeDB.fallback_font
	var lines: Array[String] = [data.name]
	if data.attack_bonus > 0:
		lines.append("攻击+%d" % data.attack_bonus)
	if data.defense_bonus > 0:
		lines.append("生命上限+%d" % data.defense_bonus)
	if data.mana_bonus > 0:
		lines.append("内力上限+%d" % data.mana_bonus)
	lines.append("点击卸下")

	var tip_w := 80.0
	var tip_h := 6.0 + lines.size() * 9.0 + 2.0
	var x := PADDING + equip_index * (SLOT_SIZE + 4)
	var y := 14 + PADDING
	var tx := x + SLOT_SIZE + 2
	var ty := y
	if tx + tip_w > size.x:
		tx = x - tip_w - 2
	if ty + tip_h > size.y:
		ty = size.y - tip_h - 2

	draw_rect(Rect2(tx, ty, tip_w, tip_h), Color(0.08, 0.06, 0.04, 0.97))
	draw_rect(Rect2(tx, ty, tip_w, tip_h), Color(0.50, 0.42, 0.22), false, 1.0)
	var ly := ty + 10
	for i in range(lines.size()):
		var c := Color(0.90, 0.82, 0.60) if i == 0 else Color(0.70, 0.65, 0.50)
		draw_string(font, Vector2(tx + 4, ly), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 6, c)
		ly += 9

func _get_equip_slot_at(pos: Vector2) -> int:
	for i in range(SLOT_COUNT):
		var x := PADDING + i * (SLOT_SIZE + 4)
		var y := 14 + PADDING
		if pos.x >= x and pos.x <= x + SLOT_SIZE and pos.y >= y and pos.y <= y + SLOT_SIZE:
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slots := [ItemData.EquipSlot.WEAPON, ItemData.EquipSlot.ARMOR, ItemData.EquipSlot.ACCESSORY]
		var idx: int = _get_equip_slot_at(event.position)
		if idx >= 0:
			var equipped_id: String = player.equipment.get_equipped_id(slots[idx])
			if equipped_id != "":
				player.equipment.unequip(slots[idx], player.inventory, player)
				queue_redraw()
