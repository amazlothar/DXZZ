extends Node

var _items: Dictionary = {}

func _ready() -> void:
	_register_items()

func _register_items() -> void:
	var pill := ItemData.new()
	pill.id = "healing_pill"
	pill.name = "回春丹"
	pill.description = "恢复30点生命"
	pill.type = ItemData.ItemType.CONSUMABLE
	pill.max_stack = 99
	pill.effect_type = ItemData.ItemEffect.HEAL_HP
	pill.effect_value = 30
	_items[pill.id] = pill

	var mpill := ItemData.new()
	mpill.id = "mana_pill"
	mpill.name = "聚气丹"
	mpill.description = "恢复20点内力"
	mpill.type = ItemData.ItemType.CONSUMABLE
	mpill.max_stack = 99
	mpill.effect_type = ItemData.ItemEffect.HEAL_MANA
	mpill.effect_value = 20
	_items[mpill.id] = mpill

	var sword := ItemData.new()
	sword.id = "iron_sword"
	sword.name = "铁剑"
	sword.description = "攻击+5"
	sword.type = ItemData.ItemType.EQUIPMENT
	sword.max_stack = 1
	sword.equip_slot = ItemData.EquipSlot.WEAPON
	sword.attack_bonus = 5
	_items[sword.id] = sword

	var armor := ItemData.new()
	armor.id = "cloth_armor"
	armor.name = "布甲"
	armor.description = "最大生命+15"
	armor.type = ItemData.ItemType.EQUIPMENT
	armor.max_stack = 1
	armor.equip_slot = ItemData.EquipSlot.ARMOR
	armor.defense_bonus = 15
	_items[armor.id] = armor

	var pendant := ItemData.new()
	pendant.id = "jade_pendant"
	pendant.name = "玉佩"
	pendant.description = "最大内力+10"
	pendant.type = ItemData.ItemType.EQUIPMENT
	pendant.max_stack = 1
	pendant.equip_slot = ItemData.EquipSlot.ACCESSORY
	pendant.mana_bonus = 10
	_items[pendant.id] = pendant

func get_item(item_id: String) -> ItemData:
	return _items.get(item_id)

func get_all_ids() -> Array[String]:
	var ids: Array[String] = []
	for key in _items:
		ids.append(key)
	return ids
