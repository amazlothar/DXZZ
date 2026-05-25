extends Control

var player: CharacterBody2D
var visible_flag := false

const SLOT_SIZE := 18.0
const COLS := 6
const ROWS := 5
const PADDING := 4.0

var _hovered_slot: int = -1
var _drag_source: int = -1
var _drag_start_pos: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_mouse_pos: Vector2 = Vector2.ZERO

func setup(p: CharacterBody2D) -> void:
	player = p
	player.inventory.inventory_changed.connect(queue_redraw)
	player.equipment.equipment_changed.connect(queue_redraw)
	var panel_w := COLS * SLOT_SIZE + (COLS - 1) * 2 + PADDING * 2
	var panel_h := ROWS * SLOT_SIZE + (ROWS - 1) * 2 + PADDING * 2 + 14
	size = Vector2(panel_w, panel_h)
	position = Vector2((384.0 - panel_w) * 0.5, (216.0 - panel_h) * 0.5)
	visible = false

func toggle() -> void:
	visible_flag = !visible_flag
	visible = visible_flag
	_hovered_slot = -1
	_dragging = false
	_drag_source = -1
	if visible:
		queue_redraw()

func _process(_delta: float) -> void:
	if not visible or not player or not player.inventory:
		return
	var new_hover := _get_slot_at(get_local_mouse_position())
	if new_hover != _hovered_slot:
		_hovered_slot = new_hover
		queue_redraw()

func _draw() -> void:
	if not player or not player.inventory:
		return
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.12, 0.09, 0.05, 0.92))
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(0.30, 0.24, 0.12, 0.92))
	draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(0.06, 0.05, 0.04, 0.95))

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(PADDING, 11), "背包", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.85, 0.75, 0.50))

	for i in range(player.inventory.slots.size()):
		_draw_inventory_slot(i)

	if _hovered_slot >= 0 and not _dragging:
		_draw_tooltip(_hovered_slot)
	if _dragging and _drag_source >= 0:
		_draw_drag_icon()

func _draw_inventory_slot(index: int) -> void:
	var col := index % COLS
	var row := index / COLS
	var x := PADDING + col * (SLOT_SIZE + 2)
	var y := 14 + PADDING + row * (SLOT_SIZE + 2)

	var bg := Color(0.16, 0.13, 0.10)
	if index == _hovered_slot:
		if _dragging and _drag_source >= 0 and _drag_source != index:
			bg = Color(0.20, 0.30, 0.18)
		elif not _dragging:
			bg = Color(0.25, 0.20, 0.12)

	draw_rect(Rect2(x, y, SLOT_SIZE, SLOT_SIZE), bg)
	draw_rect(Rect2(x, y, SLOT_SIZE, 1), Color(0.35, 0.28, 0.15))

	if _dragging and index == _drag_source:
		return

	var slot = player.inventory.slots[index]
	var item_id: String = slot["item_id"]
	if item_id == "":
		return

	var item_data := ItemDatabase.get_item(item_id)
	if not item_data:
		return

	var is_equipped := false
	if item_data.type == ItemData.ItemType.EQUIPMENT:
		var eslots := [ItemData.EquipSlot.WEAPON, ItemData.EquipSlot.ARMOR, ItemData.EquipSlot.ACCESSORY]
		for es in eslots:
			if player.equipment.get_equipped_id(es) == item_id and item_data.max_stack <= 1:
				is_equipped = true
				break

	if is_equipped:
		draw_rect(Rect2(x, y, SLOT_SIZE, SLOT_SIZE), Color(0.15, 0.25, 0.45, 0.5))

	_draw_item_in_slot(item_data, x, y)

	if slot["count"] > 1:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(x + SLOT_SIZE - 10, y + SLOT_SIZE - 2), str(slot["count"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.9, 0.9, 0.9))

func _draw_tooltip(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= player.inventory.slots.size():
		return
	var slot = player.inventory.slots[slot_index]
	var item_id: String = slot["item_id"]
	if item_id == "":
		return
	var item_data := ItemDatabase.get_item(item_id)
	if not item_data:
		return

	var font := ThemeDB.fallback_font
	var lines: Array[String] = [item_data.name]
	if item_data.type == ItemData.ItemType.CONSUMABLE:
		lines.append(item_data.description)
		lines.append("右键使用")
	elif item_data.type == ItemData.ItemType.EQUIPMENT:
		if item_data.attack_bonus > 0:
			lines.append("攻击+%d" % item_data.attack_bonus)
		if item_data.defense_bonus > 0:
			lines.append("生命上限+%d" % item_data.defense_bonus)
		if item_data.mana_bonus > 0:
			lines.append("内力上限+%d" % item_data.mana_bonus)
		lines.append("右键装备")
	else:
		lines.append(item_data.description)

	var tip_w := 80.0
	var tip_h := 6.0 + lines.size() * 9.0 + 2.0

	var scol := slot_index % COLS
	var srow := slot_index / COLS
	var sx := PADDING + scol * (SLOT_SIZE + 2)
	var sy := 14 + PADDING + srow * (SLOT_SIZE + 2)
	var tx := sx + SLOT_SIZE + 2
	var ty := sy
	if tx + tip_w > size.x:
		tx = sx - tip_w - 2
	if ty + tip_h > size.y:
		ty = size.y - tip_h - 2
	if ty < 0:
		ty = 2

	draw_rect(Rect2(tx, ty, tip_w, tip_h), Color(0.08, 0.06, 0.04, 0.97))
	draw_rect(Rect2(tx, ty, tip_w, tip_h), Color(0.50, 0.42, 0.22), false, 1.0)
	var ly := ty + 10
	for i in range(lines.size()):
		var c := Color(0.90, 0.82, 0.60) if i == 0 else Color(0.70, 0.65, 0.50)
		draw_string(font, Vector2(tx + 4, ly), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 6, c)
		ly += 9

func _draw_drag_icon() -> void:
	if _drag_source < 0 or _drag_source >= player.inventory.slots.size():
		return
	var slot = player.inventory.slots[_drag_source]
	var item_id: String = slot["item_id"]
	if item_id == "":
		return
	var item_data := ItemDatabase.get_item(item_id)
	if not item_data:
		return
	var pos := _drag_mouse_pos - Vector2(SLOT_SIZE * 0.5, SLOT_SIZE * 0.5)
	draw_rect(Rect2(pos.x, pos.y, SLOT_SIZE, SLOT_SIZE), Color(0.20, 0.16, 0.10, 0.85))
	draw_rect(Rect2(pos.x, pos.y, SLOT_SIZE, SLOT_SIZE), Color(0.55, 0.47, 0.27))
	_draw_item_in_slot(item_data, pos.x, pos.y)

func _draw_item_in_slot(data: ItemData, x: float, y: float) -> void:
	match data.type:
		ItemData.ItemType.CONSUMABLE:
			if data.effect_type == ItemData.ItemEffect.HEAL_HP:
				draw_rect(Rect2(x + 6, y + 3, 6, 4), Color(0.80, 0.15, 0.15))
				draw_rect(Rect2(x + 5, y + 7, 8, 6), Color(0.55, 0.45, 0.30))
				draw_rect(Rect2(x + 7, y + 4, 2, 2), Color(1.0, 0.6, 0.6))
			elif data.effect_type == ItemData.ItemEffect.HEAL_MANA:
				draw_rect(Rect2(x + 6, y + 3, 6, 4), Color(0.15, 0.30, 0.80))
				draw_rect(Rect2(x + 5, y + 7, 8, 6), Color(0.55, 0.45, 0.30))
				draw_rect(Rect2(x + 7, y + 4, 2, 2), Color(0.6, 0.6, 1.0))
		ItemData.ItemType.EQUIPMENT:
			match data.equip_slot:
				ItemData.EquipSlot.WEAPON:
					draw_line(Vector2(x + 4, y + SLOT_SIZE - 3), Vector2(x + SLOT_SIZE - 4, y + 3), Color(0.72, 0.72, 0.78), 2)
					draw_rect(Rect2(x + 3, y + SLOT_SIZE - 6, 5, 3), Color(0.50, 0.30, 0.12))
				ItemData.EquipSlot.ARMOR:
					draw_rect(Rect2(x + 4, y + 4, 10, 10), Color(0.45, 0.38, 0.28))
					draw_rect(Rect2(x + 6, y + 6, 6, 6), Color(0.55, 0.45, 0.32))
				ItemData.EquipSlot.ACCESSORY:
					_draw_ellipse(x + SLOT_SIZE * 0.5, y + SLOT_SIZE * 0.5, 5, 5, Color(0.30, 0.65, 0.35))
					draw_rect(Rect2(x + SLOT_SIZE * 0.5 - 1, y + SLOT_SIZE * 0.5 - 1, 3, 3), Color(0.70, 0.85, 0.45))

func _draw_ellipse(cx: float, cy: float, rx: float, ry: float, color: Color) -> void:
	for i in range(int(ry * 2)):
		var y_pos := cy - ry + i
		var ny := (y_pos - cy) / ry
		if abs(ny) >= 1.0:
			continue
		var hw := rx * sqrt(1.0 - ny * ny)
		draw_rect(Rect2(cx - hw, y_pos, hw * 2.0, 1.0), color)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _drag_source >= 0 and not _dragging:
			if event.position.distance_to(_drag_start_pos) > 3.0:
				_dragging = true
		if _dragging:
			_drag_mouse_pos = event.position
			queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_drag_source = _get_slot_at(event.position)
				_drag_start_pos = event.position
				_dragging = false
			else:
				if _dragging and _drag_source >= 0:
					var target: int = _get_slot_at(event.position)
					if target >= 0 and target != _drag_source:
						player.inventory.swap_slots(_drag_source, target)
				elif _drag_source >= 0:
					player.inventory.use_item(_drag_source, player)
				_dragging = false
				_drag_source = -1
				queue_redraw()

func _get_slot_at(pos: Vector2) -> int:
	for i in range(player.inventory.slots.size()):
		var col: int = i % COLS
		var row: int = i / COLS
		var x := PADDING + col * (SLOT_SIZE + 2)
		var y := 14 + PADDING + row * (SLOT_SIZE + 2)
		if pos.x >= x and pos.x <= x + SLOT_SIZE and pos.y >= y and pos.y <= y + SLOT_SIZE:
			return i
	return -1
