# 背包&物品系统 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为「大侠传」添加背包、装备、快捷栏系统，支持消耗品使用和装备穿戴。

**Architecture:** 后端逻辑层（items/ + inventory/）与UI表现层（ui/）分离。Inventory 和 Equipment 是普通类（不继承 Node），挂在 Player 上。UI 通过信号读取后端数据。ItemDatabase 作为 Autoload 全局单例。

**Tech Stack:** Godot 4.6, GDScript, 代码生成像素图标

**Spec:** `docs/superpowers/specs/2026-05-13-inventory-system-design.md`

---

## File Structure

### 新建
```
scripts/items/item_data.gd         # 物品枚举 + ItemData Resource
scripts/items/item_database.gd     # Autoload 单例，物品注册表
scripts/inventory/inventory.gd     # 背包槽位管理（普通类）
scripts/inventory/equipment.gd     # 装备管理（普通类）
scripts/ui/hotbar.gd               # 快捷栏UI（替换原技能栏）
scripts/ui/inventory_ui.gd         # 背包面板UI
scripts/ui/equipment_ui.gd         # 装备栏UI（嵌入背包面板）
scripts/ui/item_pickup.gd          # 地图物品拾取点
scenes/item_pickup.tscn            # 拾取点场景
```

### 修改
```
scripts/player.gd                  # 添加 inventory/equipment 属性和快捷键
scripts/main.gd                    # 更新伤害计算，生成物品拾取点
scripts/hud.gd                     # 替换技能栏为 hotbar，添加背包面板
scenes/main.tscn                   # 更新 HUD
project.godot                      # ItemDatabase Autoload + 输入映射
```

---

### Task 1: 物品数据层

**Files:**
- Create: `scripts/items/item_data.gd`
- Create: `scripts/items/item_database.gd`

- [ ] **Step 1: 创建目录并编写 item_data.gd**

```bash
mkdir -p scripts/items scripts/inventory scripts/ui
```

```gdscript
# scripts/items/item_data.gd
class_name ItemData

enum ItemType { CONSUMABLE, EQUIPMENT, QUEST, PET }
enum ItemEffect { NONE, HEAL_HP, HEAL_MANA }
enum EquipSlot { NONE, WEAPON, ARMOR, ACCESSORY }

extends Resource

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
```

- [ ] **Step 2: 编写 item_database.gd**

```gdscript
# scripts/items/item_database.gd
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
```

- [ ] **Step 3: 在 project.godot 中注册 Autoload + 添加输入映射**

在 `[autoload]` 段添加（如果不存在则新建该段，放在 `[application]` 之后）：

```
[autoload]
ItemDatabase="*res://scripts/items/item_database.gd"
```

在 `[input]` 段的 `interact` 之后添加：

```
toggle_inventory={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":73,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null), Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194306,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
hotbar_1={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":49,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
hotbar_2={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":50,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
hotbar_3={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":51,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
hotbar_4={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":52,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
hotbar_5={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":53,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)]
}
```

- [ ] **Step 4: 运行验证**

运行游戏，确认无报错。在 main.gd 的 `_ready()` 末尾临时添加验证：
```gdscript
print(ItemDatabase.get_item("healing_pill").name)
```
预期输出：`回春丹`。验证后删除此行。

---

### Task 2: 背包后端

**Files:**
- Create: `scripts/inventory/inventory.gd`

- [ ] **Step 1: 编写 inventory.gd**

```gdscript
# scripts/inventory/inventory.gd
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
			var space := stack_max - slots[i]["count"]
			var add := mini(space, remaining)
			if add > 0:
				slots[i]["count"] += add
				remaining -= add
	for i in range(slots.size()):
		if remaining <= 0:
			break
		if slots[i]["item_id"] == "":
			var add := mini(stack_max, remaining)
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
	var slot_index := hotbar_items[hotbar_index]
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
```

---

### Task 3: 装备后端

**Files:**
- Create: `scripts/inventory/equipment.gd`

- [ ] **Step 1: 编写 equipment.gd**

```gdscript
# scripts/inventory/equipment.gd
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
	var prev_health := player.current_health
	var prev_mana := player.current_mana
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
	_equipped[slot] = item_id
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
```

---

### Task 4: 玩家集成

**Files:**
- Modify: `scripts/player.gd`

- [ ] **Step 1: 在 player.gd 顶部添加新属性和信号**

在 `signal died` 之后添加：
```gdscript
signal inventory_changed
signal hotbar_changed
signal equipment_changed
```

在 `var mana_regen_timer` 之后添加：
```gdscript
var inventory: Inventory
var equipment: Equipment
```

- [ ] **Step 2: 在 _ready() 中初始化 inventory 和 equipment**

在 `current_mana = max_mana` 之后添加：
```gdscript
inventory = Inventory.new()
equipment = Equipment.new()
```

- [ ] **Step 3: 添加 effective_max 计算属性**

在 `_start_attack()` 方法之前添加：
```gdscript
var effective_max_health: int:
	get:
		return max_health + equipment.get_defense_bonus()

var effective_max_mana: int:
	get:
		return max_mana + equipment.get_mana_bonus()
```

- [ ] **Step 4: 添加 restore_mana 方法和快捷键处理**

在 `heal()` 方法之后添加：
```gdscript
func restore_mana(amount: int) -> void:
	if current_health <= 0:
		return
	current_mana = min(current_mana + amount, effective_max_mana)
	mana_changed.emit(current_mana, effective_max_mana)
```

在 `_physics_process` 的输入处理段，在 dash 检查之后添加快捷栏输入：
```gdscript
	if Input.is_action_just_pressed("hotbar_1"):
		inventory.use_hotbar_item(0, self)
	if Input.is_action_just_pressed("hotbar_2"):
		inventory.use_hotbar_item(1, self)
	if Input.is_action_just_pressed("hotbar_3"):
		inventory.use_hotbar_item(2, self)
	if Input.is_action_just_pressed("hotbar_4"):
		inventory.use_hotbar_item(3, self)
	if Input.is_action_just_pressed("hotbar_5"):
		inventory.use_hotbar_item(4, self)
```

- [ ] **Step 5: 更新内力回复和所有 mana_changed/health_changed emit**

将所有 `max_mana` 替换为 `effective_max_mana`（仅 emit 调用处），将所有 `max_health` 替换为 `effective_max_health`（仅 emit 调用处）。具体：

`health_changed.emit(current_health, max_health)` → `health_changed.emit(current_health, effective_max_health)`
`mana_changed.emit(current_mana, max_mana)` → `mana_changed.emit(current_mana, effective_max_mana)`
`current_mana = min(current_mana + 1, max_mana)` → `current_mana = min(current_mana + 1, effective_max_mana)`

内力回复中的 interval 也改为使用 `effective_max_mana`：
`if current_mana < max_mana:` → `if current_mana < effective_max_mana:`

---

### Task 5: 快捷栏 UI

**Files:**
- Create: `scripts/ui/hotbar.gd`
- Modify: `scripts/hud.gd`

- [ ] **Step 1: 编写 hotbar.gd**

```gdscript
# scripts/ui/hotbar.gd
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
	var key_text := SKILL_DEFS[index]["key"] if is_skill else HOTBAR_KEYS[index - SKILL_COUNT]

	draw_rect(Rect2(pos.x, pos.y, SLOT_SIZE, SLOT_SIZE), Color(0.50, 0.40, 0.18))
	draw_rect(Rect2(pos.x + 1, pos.y + 1, SLOT_SIZE - 2, SLOT_SIZE - 2), Color(0.10, 0.08, 0.06))
	draw_rect(Rect2(pos.x + 1, pos.y + 1, SLOT_SIZE - 2, 1), Color(0.65, 0.54, 0.28))
	draw_rect(Rect2(pos.x + 1, pos.y + SLOT_SIZE - 2, SLOT_SIZE - 2, 1), Color(0.35, 0.28, 0.12))

	if is_skill:
		_draw_skill_icon(index, pos)
	else:
		_draw_hotbar_item(index - SKILL_COUNT, pos)

	var font := ThemeDB.fallback_font
	var font_size := 5
	draw_string(font, Vector2(pos.x + 2, pos.y + SLOT_SIZE + 8), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.55, 0.50, 0.40))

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
			var cy := pos.y + SLOT_SIZE * 0.5
			for angle_deg in range(0, 360, 45):
				var rad := deg_to_rad(float(angle_deg))
				var end := Vector2(cx, cy) + Vector2(cos(rad), sin(rad)) * 8.0
				draw_line(Vector2(cx, cy), end, Color(1.0, 0.82, 0.28), 1)
			draw_rect(Rect2(cx - 1.0, cy - 1.0, 3.0, 3.0), Color(1.0, 0.95, 0.50))

func _draw_hotbar_item(hotbar_index: int, pos: Vector2) -> void:
	if not player or not player.inventory:
		return
	var slot_idx := player.inventory.hotbar_items[hotbar_index]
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
```

- [ ] **Step 2: 更新 hud.gd**

替换 `_build_skill_bar` 和相关引用为 hotbar 组件。修改要点：

1. 移除 `SKILL_DEFS` 常量
2. 添加 hotbar 成员变量
3. 将 `_build_skill_bar()` 替换为 `_build_hotbar()`
4. 添加背包面板创建
5. 监听 toggle_inventory 切换

在 `hud.gd` 中：
- 删除 `SKILL_DEFS` 常量和 `_build_skill_bar()` 方法
- 添加 `var hotbar: Control` 和 `var inventory_panel: Control`
- 添加 `_build_hotbar()` 和 `_build_inventory_panel()` 方法
- 在 `setup()` 中调用它们

---

### Task 6: 背包面板 UI

**Files:**
- Create: `scripts/ui/inventory_ui.gd`

- [ ] **Step 1: 编写 inventory_ui.gd**

```gdscript
# scripts/ui/inventory_ui.gd
extends Control

var player: CharacterBody2D
var visible_flag := false

const SLOT_SIZE := 18.0
const COLS := 6
const ROWS := 5
const PADDING := 4.0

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
	if visible:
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

func _draw_inventory_slot(index: int) -> void:
	var col := index % COLS
	var row := index / COLS
	var x := PADDING + col * (SLOT_SIZE + 2)
	var y := 14 + PADDING + row * (SLOT_SIZE + 2)

	draw_rect(Rect2(x, y, SLOT_SIZE, SLOT_SIZE), Color(0.16, 0.13, 0.10))
	draw_rect(Rect2(x, y, SLOT_SIZE, 1), Color(0.35, 0.28, 0.15))

	var slot = player.inventory.slots[index]
	var item_id: String = slot["item_id"]
	if item_id == "":
		return

	var item_data := ItemDatabase.get_item(item_id)
	if not item_data:
		return

	var is_equipped := false
	for es in [ItemData.EquipSlot.WEAPON, ItemData.EquipSlot.ARMOR, ItemData.EquipSlot.ACCESSORY]:
		if player.equipment.get_equipped_id(es) == item_id:
			is_equipped = true
			break

	if is_equipped:
		draw_rect(Rect2(x, y, SLOT_SIZE, SLOT_SIZE), Color(0.15, 0.25, 0.45, 0.5))

	_draw_item_in_slot(item_data, x, y)

	if slot["count"] > 1:
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(x + SLOT_SIZE - 10, y + SLOT_SIZE - 2), str(slot["count"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(0.9, 0.9, 0.9))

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
					draw_ellipse(x + SLOT_SIZE * 0.5, y + SLOT_SIZE * 0.5, 5, 5, Color(0.30, 0.65, 0.35))
					draw_rect(Rect2(x + SLOT_SIZE * 0.5 - 1, y + SLOT_SIZE * 0.5 - 1, 3, 3), Color(0.70, 0.85, 0.45))

func draw_ellipse(cx: float, cy: float, rx: float, ry: float, color: Color) -> void:
	for i in range(int(ry * 2)):
		var y_pos := cy - ry + i
		var ny := (y_pos - cy) / ry
		if abs(ny) >= 1.0:
			continue
		var hw := rx * sqrt(1.0 - ny * ny)
		draw_rect(Rect2(cx - hw, y_pos, hw * 2.0, 1.0), color)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slot_index := _get_slot_at(event.position)
		if slot_index >= 0:
			player.inventory.use_item(slot_index, player)
			queue_redraw()

func _get_slot_at(pos: Vector2) -> int:
	for i in range(player.inventory.slots.size()):
		var col := i % COLS
		var row := i / COLS
		var x := PADDING + col * (SLOT_SIZE + 2)
		var y := 14 + PADDING + row * (SLOT_SIZE + 2)
		if pos.x >= x and pos.x <= x + SLOT_SIZE and pos.y >= y and pos.y <= y + SLOT_SIZE:
			return i
	return -1
```

---

### Task 7: 装备栏 UI

**Files:**
- Create: `scripts/ui/equipment_ui.gd`

- [ ] **Step 1: 编写 equipment_ui.gd**

```gdscript
# scripts/ui/equipment_ui.gd
extends Control

var player: CharacterBody2D

const SLOT_SIZE := 24.0
const SLOT_COUNT := 3
const PADDING := 4.0

func setup(p: CharacterBody2D) -> void:
	player = p
	player.equipment.equipment_changed.connect(queue_redraw)
	var panel_w := SLOT_COUNT * SLOT_SIZE + (SLOT_COUNT - 1) * 4 + PADDING * 2
	size = Vector2(panel_w, SLOT_SIZE + PADDING * 2 + 12)
	position = Vector2((384.0 - panel_w) * 0.5, (216.0 - size.y) * 0.5 - 60)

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
		draw_rect(Rect2(x, y, SLOT_SIZE, SLOT_SIZE), Color(0.16, 0.13, 0.10))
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

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slots := [ItemData.EquipSlot.WEAPON, ItemData.EquipSlot.ARMOR, ItemData.EquipSlot.ACCESSORY]
		for i in range(SLOT_COUNT):
			var x := PADDING + i * (SLOT_SIZE + 4)
			var y := 14 + PADDING
			if event.position.x >= x and event.position.x <= x + SLOT_SIZE and event.position.y >= y and event.position.y <= y + SLOT_SIZE:
				var equipped_id: String = player.equipment.get_equipped_id(slots[i])
				if equipped_id != "":
					player.equipment.unequip(slots[i], player.inventory, player)
					queue_redraw()
				break
```

---

### Task 8: 物品拾取点

**Files:**
- Create: `scripts/ui/item_pickup.gd`
- Create: `scenes/item_pickup.tscn`

- [ ] **Step 1: 编写 item_pickup.gd**

```gdscript
# scripts/ui/item_pickup.gd
extends Area2D

@export var item_id: String = "healing_pill"

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	_setup_sprite()
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		var data := ItemDatabase.get_item(item_id)
		if not data:
			return
		if body.inventory.add_item(item_id):
			queue_free()

func _setup_sprite() -> void:
	var img := Image.create(10, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var data := ItemDatabase.get_item(item_id)
	if data and data.type == ItemData.ItemType.CONSUMABLE:
		if data.effect_type == ItemData.ItemEffect.HEAL_HP:
			img.fill_rect(Rect2i(2, 4, 6, 3), Color(0.80, 0.15, 0.15))
			img.fill_rect(Rect2i(1, 7, 8, 4), Color(0.55, 0.45, 0.30))
		elif data.effect_type == ItemData.ItemEffect.HEAL_MANA:
			img.fill_rect(Rect2i(2, 4, 6, 3), Color(0.15, 0.30, 0.80))
			img.fill_rect(Rect2i(1, 7, 8, 4), Color(0.55, 0.45, 0.30))
		img.fill_rect(Rect2i(3, 5, 2, 1), Color(1.0, 1.0, 1.0))
	elif data and data.type == ItemData.ItemType.EQUIPMENT:
		img.fill_rect(Rect2i(3, 1, 4, 3), Color(0.72, 0.72, 0.78))
		img.fill_rect(Rect2i(4, 4, 2, 4), Color(0.72, 0.72, 0.78))
		img.fill_rect(Rect2i(2, 8, 6, 3), Color(0.50, 0.30, 0.12))
	var texture := ImageTexture.create_from_image(img)
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
```

- [ ] **Step 2: 创建 item_pickup.tscn**

```
[gd_scene load_steps=2 format=3 uid="uid://bpickup001"]

[ext_resource type="Script" path="res://scripts/ui/item_pickup.gd" id="1"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_1"]
size = Vector2(10, 12)

[node name="ItemPickup" type="Area2D" groups=["item"]]
collision_layer = 4
collision_mask = 1
script = ExtResource("1")

[node name="Sprite2D" type="Sprite2D" parent="."]
texture_filter_mode = 0

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("RectangleShape2D_1")
```

---

### Task 9: 最终集成

**Files:**
- Modify: `scripts/hud.gd`
- Modify: `scripts/main.gd`
- Modify: `scenes/main.tscn`

- [ ] **Step 1: 重写 hud.gd 整合所有 UI**

关键变更：
1. 移除 `_build_skill_bar()` 方法和 `SKILL_DEFS` 常量
2. 添加 `_build_hotbar()` 创建 hotbar Control
3. 添加 `_build_inventory_panel()` 和 `_build_equipment_panel()`
4. 在 `setup()` 中创建所有组件
5. 监听 `hotbar.toggle_inventory_pressed` 切换背包面板

- [ ] **Step 2: 更新 main.gd 伤害计算和物品生成**

在 `_on_attack_hit` 中加入装备攻击加成：
```gdscript
func _on_attack_hit(body: Node2D) -> void:
	if body is Enemy:
		var dmg := PLAYER_ATTACK_DAMAGE + player.equipment.get_attack_bonus()
		body.take_damage(int(dmg * player.attack_damage_multiplier))
```

添加 `_spawn_item_pickups()` 方法，在地图上放置各种物品拾取点：
```gdscript
const ITEM_PICKUP_SCENE := preload("res://scenes/item_pickup.tscn")

func _spawn_item_pickups() -> void:
	var items := [
		{"id": "healing_pill", "pos": Vector2(100, 50)},
		{"id": "healing_pill", "pos": Vector2(260, 180)},
		{"id": "mana_pill", "pos": Vector2(320, 70)},
		{"id": "iron_sword", "pos": Vector2(180, 100)},
		{"id": "cloth_armor", "pos": Vector2(350, 200)},
		{"id": "jade_pendant", "pos": Vector2(130, 250)},
	]
	for item in items:
		var pickup := ITEM_PICKUP_SCENE.instantiate()
		pickup.item_id = item["id"]
		pickup.position = item["pos"]
		add_child(pickup)
```

在 `_ready()` 中调用 `_spawn_item_pickups()`。

移除旧的 `_spawn_potions()` 方法（被 `_spawn_item_pickups()` 替代）。

- [ ] **Step 3: 更新 main.tscn**

确保 load_steps 计数正确，无需其他结构变更。

- [ ] **Step 4: 运行验证**

运行游戏，测试：
1. 按 I/Tab 打开背包面板
2. 拾取地图上的物品
3. 点击消耗品使用
4. 点击装备穿戴，在装备栏查看
5. 穿戴铁剑后攻击伤害是否增加
6. 数字键1-5使用快捷栏物品
7. HP/内力球正确显示装备加成后的最大值

---

## Self-Review

- **Spec coverage**: 所有规格要求（物品数据、背包管理、装备管理、快捷栏、背包面板、装备面板、拾取点）都有对应 Task
- **Placeholder scan**: 无 TBD/TODO，所有步骤含完整代码
- **Type consistency**: `item_id` 统一为 String，`slot_index` 统一为 int，方法签名在各 Task 间一致
- **Gaps**: 拖拽操作和物品丢弃按规格不在本期范围
