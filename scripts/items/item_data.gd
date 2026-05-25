extends Resource
class_name ItemData

enum ItemType { CONSUMABLE, EQUIPMENT, QUEST, PET }
enum ItemEffect { NONE, HEAL_HP, HEAL_MANA }
enum EquipSlot { NONE, WEAPON, ARMOR, ACCESSORY }

@export var id: String = ""
@export var name: String = ""
@export var description: String = ""
@export var type: ItemType = ItemType.CONSUMABLE
@export var max_stack: int = 99
@export var effect_type: ItemEffect = ItemEffect.NONE
@export var effect_value: int = 0
@export var equip_slot: EquipSlot = EquipSlot.NONE
@export var attack_bonus: int = 0
@export var defense_bonus: int = 0
@export var mana_bonus: int = 0
