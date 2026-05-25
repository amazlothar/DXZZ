class_name Equipment

signal equipment_changed

var _equipped: Dictionary = {}

func _init() -> void:
	_equipped[ItemData.EquipSlot.WEAPON] = ""
	_equipped[ItemData.EquipSlot.ARMOR] = ""
	_equipped[ItemData.EquipSlot.ACCESSORY] = ""

func equip_from_inventory(slot_index: int, inventory: Inventory, player: CharacterBody2D) -> void:
	if slot_index < 0 or slot_index >= inventory.slots.size():
		return
	var item_id: String = inventory.slots[slot_index]["item_id"]
	if item_id == "":
		return
	var item_data := ItemDatabase.get_item(item_id)
	if not item_data or item_data.type != ItemData.ItemType.EQUIPMENT:
		return
	var slot := item_data.equip_slot
	if slot == ItemData.EquipSlot.NONE:
		return
	var old_item: String = _equipped[slot]
	if old_item != "":
		inventory.add_item(old_item)
	_equipped[slot] = item_id
	inventory.remove_item(slot_index, 1)
	player.current_health = mini(player.current_health, player.effective_max_health)
	player.current_mana = mini(player.current_mana, player.effective_max_mana)
	player.health_changed.emit(player.current_health, player.effective_max_health)
	player.mana_changed.emit(player.current_mana, player.effective_max_mana)
	equipment_changed.emit()

func unequip(slot: int, inventory: Inventory, player: CharacterBody2D) -> void:
	if slot == ItemData.EquipSlot.NONE:
		return
	var item_id: String = _equipped.get(slot, "")
	if item_id == "":
		return
	if inventory.get_free_slot() == -1:
		return
	_equipped[slot] = ""
	inventory.add_item(item_id)
	player.current_health = mini(player.current_health, player.effective_max_health)
	player.current_mana = mini(player.current_mana, player.effective_max_mana)
	player.health_changed.emit(player.current_health, player.effective_max_health)
	player.mana_changed.emit(player.current_mana, player.effective_max_mana)
	equipment_changed.emit()

func get_equipped_id(slot: int) -> String:
	return _equipped.get(slot, "")

func get_attack_bonus() -> int:
	var total := 0
	for slot in _equipped:
		var item_id: String = _equipped[slot]
		if item_id != "":
			var data := ItemDatabase.get_item(item_id)
			if data:
				total += data.attack_bonus
	return total

func get_defense_bonus() -> int:
	var total := 0
	for slot in _equipped:
		var item_id: String = _equipped[slot]
		if item_id != "":
			var data := ItemDatabase.get_item(item_id)
			if data:
				total += data.defense_bonus
	return total

func get_mana_bonus() -> int:
	var total := 0
	for slot in _equipped:
		var item_id: String = _equipped[slot]
		if item_id != "":
			var data := ItemDatabase.get_item(item_id)
			if data:
				total += data.mana_bonus
	return total
