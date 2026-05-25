class_name Inventory

signal inventory_changed
signal hotbar_changed

const INITIAL_SIZE := 30
const MAX_STACK := 99

var slots: Array = []
var hotbar_items: Array = [-1, -1, -1, -1, -1]

func _init() -> void:
	for i in range(INITIAL_SIZE):
		slots.append({"item_id": "", "count": 0})

func add_item(item_id: String, count: int = 1) -> bool:
	var item_data := ItemDatabase.get_item(item_id)
	if not item_data:
		return false
	var remaining := count
	var stack_max := item_data.max_stack
	if stack_max <= 0:
		stack_max = MAX_STACK
	for i in range(slots.size()):
		if remaining <= 0:
			break
		if slots[i]["item_id"] == item_id:
			var space: int = stack_max - int(slots[i]["count"])
			var add: int = mini(space, remaining)
			if add > 0:
				slots[i]["count"] += add
				remaining -= add
	for i in range(slots.size()):
		if remaining <= 0:
			break
		if slots[i]["item_id"] == "":
			var add: int = mini(stack_max, remaining)
			slots[i]["item_id"] = item_id
			slots[i]["count"] = add
			remaining -= add
	if remaining < count:
		inventory_changed.emit()
		return true
	return false

func remove_item(slot_index: int, count: int = 1) -> void:
	if slot_index < 0 or slot_index >= slots.size():
		return
	slots[slot_index]["count"] -= count
	if slots[slot_index]["count"] <= 0:
		slots[slot_index]["item_id"] = ""
		slots[slot_index]["count"] = 0
		for h in range(hotbar_items.size()):
			if hotbar_items[h] == slot_index:
				hotbar_items[h] = -1
		hotbar_changed.emit()
	inventory_changed.emit()

func use_item(slot_index: int, player: CharacterBody2D) -> bool:
	if slot_index < 0 or slot_index >= slots.size():
		return false
	var item_id: String = slots[slot_index]["item_id"]
	if item_id == "":
		return false
	var item_data := ItemDatabase.get_item(item_id)
	if not item_data:
		return false
	if item_data.type == ItemData.ItemType.CONSUMABLE:
		_apply_consumable(item_data, player)
		remove_item(slot_index, 1)
		return true
	if item_data.type == ItemData.ItemType.EQUIPMENT:
		player.equipment.equip_from_inventory(slot_index, self, player)
		return true
	return false

func use_hotbar_item(hotbar_index: int, player: CharacterBody2D) -> bool:
	if hotbar_index < 0 or hotbar_index >= hotbar_items.size():
		return false
	var slot_index: int = hotbar_items[hotbar_index]
	if slot_index < 0:
		return false
	return use_item(slot_index, player)

func _apply_consumable(item_data: ItemData, player: CharacterBody2D) -> void:
	match item_data.effect_type:
		ItemData.ItemEffect.HEAL_HP:
			player.heal(item_data.effect_value)
		ItemData.ItemEffect.HEAL_MANA:
			player.restore_mana(item_data.effect_value)

func has_item(item_id: String) -> bool:
	for slot in slots:
		if slot["item_id"] == item_id and slot["count"] > 0:
			return true
	return false

func find_item_slot(item_id: String) -> int:
	for i in range(slots.size()):
		if slots[i]["item_id"] == item_id and slots[i]["count"] > 0:
			return i
	return -1

func get_free_slot() -> int:
	for i in range(slots.size()):
		if slots[i]["item_id"] == "":
			return i
	return -1

func swap_slots(from: int, to: int) -> void:
	if from == to:
		return
	var temp_item: String = slots[to]["item_id"]
	var temp_count: int = slots[to]["count"]
	slots[to]["item_id"] = slots[from]["item_id"]
	slots[to]["count"] = slots[from]["count"]
	slots[from]["item_id"] = temp_item
	slots[from]["count"] = temp_count
	inventory_changed.emit()

func move_to_hotbar(slot_index: int, hotbar_index: int) -> void:
	if hotbar_index < 0 or hotbar_index >= hotbar_items.size():
		return
	if slot_index < 0 or slot_index >= slots.size():
		return
	if slots[slot_index]["item_id"] == "":
		return
	var item_data := ItemDatabase.get_item(slots[slot_index]["item_id"])
	if not item_data:
		return
	if item_data.type == ItemData.ItemType.EQUIPMENT:
		return
	hotbar_items[hotbar_index] = slot_index
	hotbar_changed.emit()
