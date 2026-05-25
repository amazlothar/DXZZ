extends Control

signal toggle_inventory_pressed

const SLOT_SIZE := 24.0
const GAP := 3.0
const SKILL_COUNT := 3
const HOTBAR_ITEM_COUNT := 5
const TOTAL_SLOTS := SKILL_COUNT + HOTBAR_ITEM_COUNT

const SKILL_DEFS := [
	{"name": "斩", "key": "J"},
	{"name": "疾", "key": "K"},
	{"name": "破", "key": "L"},
]
const HOTBAR_KEYS := ["1", "2", "3", "4", "5"]

var player: CharacterBody2D
var _slot_positions: Array[Vector2] = []

func setup(p: CharacterBody2D) -> void:
	player = p
	player.inventory.hotbar_changed.connect(queue_redraw)
	player.inventory.inventory_changed.connect(queue_redraw)
	player.equipment.equipment_changed.connect(queue_redraw)
	_calculate_positions()
	size = _get_total_size()

func _calculate_positions() -> void:
	_slot_positions.clear()
	var total_w := TOTAL_SLOTS * SLOT_SIZE + (TOTAL_SLOTS - 1) * GAP
	var start_x := (384.0 - total_w) * 0.5
	var start_y := 186.0
	for i in range(TOTAL_SLOTS):
		_slot_positions.append(Vector2(start_x + i * (SLOT_SIZE + GAP), start_y))

func _get_total_size() -> Vector2:
	if _slot_positions.size() == 0:
		return Vector2.ZERO
	var last := _slot_positions[_slot_positions.size() - 1]
	return Vector2(last.x + SLOT_SIZE + 2, last.y + SLOT_SIZE + 14)

func _draw() -> void:
	for i in range(TOTAL_SLOTS):
		_draw_slot(i)

func _draw_slot(index: int) -> void:
	if index >= _slot_positions.size():
		return
	var pos := _slot_positions[index]
	var is_skill := index < SKILL_COUNT
	var key_text: String = SKILL_DEFS[index]["key"] if is_skill else HOTBAR_KEYS[index - SKILL_COUNT]

	draw_rect(Rect2(pos.x, pos.y, SLOT_SIZE, SLOT_SIZE), Color(0.50, 0.40, 0.18))
	draw_rect(Rect2(pos.x + 1, pos.y + 1, SLOT_SIZE - 2, SLOT_SIZE - 2), Color(0.10, 0.08, 0.06))
	draw_rect(Rect2(pos.x + 1, pos.y + 1, SLOT_SIZE - 2, 1), Color(0.65, 0.54, 0.28))
	draw_rect(Rect2(pos.x + 1, pos.y + SLOT_SIZE - 2, SLOT_SIZE - 2, 1), Color(0.35, 0.28, 0.12))

	if is_skill:
		_draw_skill_icon(index, pos)
	else:
		_draw_hotbar_item(index - SKILL_COUNT, pos)

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(pos.x + 2, pos.y + SLOT_SIZE + 8), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.55, 0.50, 0.40))

func _draw_skill_icon(index: int, pos: Vector2) -> void:
	match index:
		0:
			draw_line(Vector2(pos.x + 5, pos.y + SLOT_SIZE - 5), Vector2(pos.x + SLOT_SIZE - 5, pos.y + 5), Color(0.82, 0.82, 0.90), 2)
			draw_line(Vector2(pos.x + 8, pos.y + SLOT_SIZE - 5), Vector2(pos.x + SLOT_SIZE - 5, pos.y + 8), Color(0.60, 0.60, 0.70), 1)
		1:
			var cy := pos.y + SLOT_SIZE * 0.5
			draw_line(Vector2(pos.x + 4, cy - 5), Vector2(pos.x + SLOT_SIZE - 3, cy - 5), Color(0.55, 0.75, 0.95), 1)
			draw_line(Vector2(pos.x + 3, cy), Vector2(pos.x + SLOT_SIZE - 2, cy), Color(0.70, 0.90, 1.0), 2)
			draw_line(Vector2(pos.x + 4, cy + 5), Vector2(pos.x + SLOT_SIZE - 3, cy + 5), Color(0.55, 0.75, 0.95), 1)
		2:
			var cx := pos.x + SLOT_SIZE * 0.5
			var cy2 := pos.y + SLOT_SIZE * 0.5
			for angle_deg in range(0, 360, 45):
				var rad := deg_to_rad(float(angle_deg))
				var end := Vector2(cx, cy2) + Vector2(cos(rad), sin(rad)) * 8.0
				draw_line(Vector2(cx, cy2), end, Color(1.0, 0.82, 0.28), 1)
			draw_rect(Rect2(cx - 1.0, cy2 - 1.0, 3.0, 3.0), Color(1.0, 0.95, 0.50))

func _draw_hotbar_item(hotbar_index: int, pos: Vector2) -> void:
	if not player or not player.inventory:
		return
	var slot_idx: int = player.inventory.hotbar_items[hotbar_index]
	if slot_idx < 0 or slot_idx >= player.inventory.slots.size():
		draw_rect(Rect2(pos.x + 3, pos.y + 3, SLOT_SIZE - 6, SLOT_SIZE - 6), Color(0.06, 0.05, 0.04))
		return
	var slot = player.inventory.slots[slot_idx]
	var item_id: String = slot["item_id"]
	if item_id == "":
		return
	var item_data := ItemDatabase.get_item(item_id)
	if not item_data:
		return
	_draw_item_icon(item_data, pos)
	if slot["count"] > 1:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(pos.x + SLOT_SIZE - 10, pos.y + SLOT_SIZE - 3), str(slot["count"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.9, 0.9, 0.9))

func _draw_item_icon(data: ItemData, pos: Vector2) -> void:
	match data.type:
		ItemData.ItemType.CONSUMABLE:
			draw_rect(Rect2(pos.x + 8, pos.y + 4, 8, 6), Color(0.75, 0.15, 0.15))
			draw_rect(Rect2(pos.x + 7, pos.y + 10, 10, 8), Color(0.60, 0.50, 0.35))
			draw_rect(Rect2(pos.x + 9, pos.y + 5, 2, 2), Color(1.0, 1.0, 1.0))
		ItemData.ItemType.EQUIPMENT:
			draw_line(Vector2(pos.x + 6, pos.y + SLOT_SIZE - 5), Vector2(pos.x + SLOT_SIZE - 6, pos.y + 5), Color(0.72, 0.72, 0.78), 2)
			draw_rect(Rect2(pos.x + 4, pos.y + SLOT_SIZE - 8, 6, 3), Color(0.50, 0.30, 0.12))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_inventory"):
		toggle_inventory_pressed.emit()
