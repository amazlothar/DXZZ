# 背包&物品系统设计规格

> 日期：2026-05-13
> 状态：已批准

---

## 概述

为「大侠传」添加完整的背包&物品系统，支持消耗品使用和装备穿戴。物品可放置在底部快捷栏中快速使用。采用后端逻辑层与UI表现层分离的模块化架构。

---

## 物品类型

首期实现消耗品和装备，数据模型预留任务物品和宠物/坐骑类型。

### 消耗品
- 同类可堆叠，上限99
- 使用后从背包移除1个
- 首期效果：恢复HP、恢复内力

### 装备
- 不可堆叠，每件占一格
- 三个装备槽位：武器(weapon)、护甲(armor)、饰品(accessory)
- 穿戴后属性加成应用到玩家，脱下放回背包
- 穿戴时对应背包槽位锁定（标记已装备）

### 预留类型（数据模型支持，暂无逻辑）
- 任务物品：不可丢弃，不可使用
- 宠物/坐骑：可召唤，暂不实现

---

## 首期物品清单

| id | 名称 | 类型 | 效果 |
|----|------|------|------|
| healing_pill | 回春丹 | 消耗品 | 恢复30HP |
| mana_pill | 聚气丹 | 消耗品 | 恢复20内力 |
| iron_sword | 铁剑 | 装备(weapon) | 攻击+5 |
| cloth_armor | 布甲 | 装备(armor) | 最大HP+15 |
| jade_pendant | 玉佩 | 装备(accessory) | 最大内力+10 |

---

## 架构

### 分层原则

- **后端逻辑层**：纯数据处理，不依赖任何UI节点，通过信号通知变化
- **UI表现层**：只读后端数据，用户操作通过调用后端方法实现，不直接修改数据
- UI层依赖后端层，后端层不依赖UI层

### 后端逻辑层

#### `scripts/items/item_data.gd` — 物品数据定义

继承 Resource 的 `ItemData` 类：

```
属性：
  id: String              # 唯一标识
  name: String            # 显示名称
  description: String     # 描述文字
  type: ItemType          # CONSUMABLE / EQUIPMENT / QUEST / PET
  max_stack: int          # 堆叠上限（消耗品99，装备1）
  
  # 消耗品字段
  effect_type: ItemEffect # HEAL_HP / HEAL_MANA / NONE
  effect_value: int       # 效果数值
  
  # 装备字段
  equip_slot: EquipSlot   # WEAPON / ARMOR / ACCESSORY / NONE
  attack_bonus: int       # 攻击加成
  defense_bonus: int      # 防御加成（加到最大HP）
  mana_bonus: int         # 内力上限加成
```

枚举定义在同文件中：
```
enum ItemType { CONSUMABLE, EQUIPMENT, QUEST, PET }
enum ItemEffect { NONE, HEAL_HP, HEAL_MANA }
enum EquipSlot { NONE, WEAPON, ARMOR, ACCESSORY }
```

#### `scripts/items/item_database.gd` — 物品数据库（Autoload 单例）

- 在 `_ready()` 中注册所有物品模板到 `Dictionary[String, ItemData]`
- 提供 `get_item(id: String) -> ItemData` 查询方法
- 所有物品定义集中在这一处，方便后续扩展

#### `scripts/inventory/inventory.gd` — 背包管理

组件类（不继承 Node，作为 Player 的属性）：

```
常量：
  INITIAL_SIZE := 30
  MAX_STACK := 99

属性：
  slots: Array[InventorySlot]   # 30个槽位
  hotbar_items: Array[int]      # 快捷栏5个槽位（索引指向slots，-1为空）
  
  # InventorySlot 结构：
  # { item_id: String, count: int }

信号（通过 Player 转发）：
  inventory_changed()
  hotbar_changed()

方法：
  add_item(item_id: String, count: int = 1) -> bool    # 添加物品，返回是否成功
  remove_item(slot_index: int, count: int = 1)          # 从指定槽位移除
  use_item(slot_index: int) -> bool                     # 使用物品
  has_item(item_id: String) -> bool                     # 检查是否拥有
  swap_slots(from: int, to: int)                        # 交换两个槽位
  move_to_hotbar(slot_index: int, hotbar_index: int)    # 移动到快捷栏
  use_hotbar_item(hotbar_index: int) -> bool             # 使用快捷栏物品
  get_free_slot() -> int                                 # 找空槽位，-1为满
  find_item_slot(item_id: String) -> int                 # 查找物品所在槽位
```

添加物品逻辑：
1. 查找已有同类物品槽位，堆叠（不超过max_stack）
2. 堆叠满后找空槽位放置
3. 背包满则返回false

#### `scripts/inventory/equipment.gd` — 装备管理

组件类（不继承 Node，作为 Player 的属性）：

```
属性：
  equipped: Dictionary[EquipSlot, String]   # 装备槽位 -> item_id，空为""
  
信号（通过 Player 转发）：
  equipment_changed()

方法：
  equip(slot_index: int, inventory: Inventory) -> bool   # 穿戴装备
  unequip(slot: EquipSlot, inventory: Inventory) -> bool # 脱下装备
  get_attack_bonus() -> int    # 计算总攻击加成
  get_defense_bonus() -> int   # 计算总防御加成
  get_mana_bonus() -> int      # 计算总内力加成
  is_equipped(item_id: String) -> bool  # 检查某物品是否已穿戴
```

穿戴逻辑：
1. 检查目标槽位是否已有装备
2. 如有，先卸下旧装备放回背包
3. 从背包移除新装备，穿戴到对应槽位
4. 触发 equipment_changed 信号

属性加成应用：
- Player 在 `take_damage`、`_start_attack`、`_start_heavy_attack` 时读取装备加成
- 加成影响：攻击伤害、最大HP、最大内力

---

### UI 表现层

#### `scripts/ui/hotbar.gd` — 快捷栏（CanvasLayer 子节点）

- 替换当前 hud.gd 中的技能栏逻辑
- 8个槽位，前3个固定为技能（J/K/L），后5个为物品快捷栏（键1-5）
- 每个物品槽位显示：物品图标 + 数量
- 空槽位显示暗色底 + 快捷键提示
- 连接 inventory.hotbar_changed 信号刷新显示

#### `scripts/ui/inventory_ui.gd` — 背包面板（CanvasLayer 子节点）

- 按 Tab 或 I 键切换显示/隐藏
- 6列 x 5行 = 30格网格
- 每格 18x18 像素，显示物品像素图标 + 数量角标
- 已装备物品显示特殊边框标记
- 点击消耗品：直接使用
- 点击装备：穿戴/脱下
- 关闭时游戏不暂停（暂不实现暂停逻辑）

#### `scripts/ui/equipment_ui.gd` — 装备栏（嵌入背包面板内）

- 背包面板上方显示3个装备槽位
- 每个槽位显示：装备图标，空则显示槽位类型名称
- 点击已穿戴装备可脱下

---

### 玩家集成

#### `player.gd` 变更

```
新增属性：
  inventory: Inventory
  equipment: Equipment
  
新增信号：
  inventory_changed()
  hotbar_changed()
  equipment_changed()

_ready() 中：
  inventory = Inventory.new()
  equipment = Equipment.new()

_physics_process() 中：
  新增快捷键1-5的物品使用输入检测
```

攻击伤害计算变更：
```
# main.gd _on_attack_hit
var dmg := PLAYER_ATTACK_DAMAGE + player.equipment.get_attack_bonus()
body.take_damage(int(dmg * player.attack_damage_multiplier))
```

最大HP/内力变更：
```
# player.gd
var effective_max_health: int:
  get: return max_health + equipment.get_defense_bonus()

var effective_max_mana: int:
  get: return max_mana + equipment.get_mana_bonus()
```

---

### HUD 集成

#### `hud.gd` 变更

- 移除当前 `_build_skill_bar()` 逻辑，替换为 hotbar 组件
- 新增背包面板和装备面板的创建
- 监听 Tab/I 键切换背包面板

---

## 地图物品掉落

首期不实现怪物掉落，物品通过地图上预设的拾取点获取（类似现有药瓶机制）。

预留 `item_pickup.gd` 场景，拾取后调用 `player.inventory.add_item()`。

---

## 文件清单

### 新增
```
scripts/items/item_data.gd         # 物品数据定义 + 枚举
scripts/items/item_database.gd     # 物品数据库 Autoload
scripts/inventory/inventory.gd     # 背包管理
scripts/inventory/equipment.gd     # 装备管理
scripts/ui/hotbar.gd               # 快捷栏UI
scripts/ui/inventory_ui.gd         # 背包面板UI
scripts/ui/equipment_ui.gd         # 装备栏UI
scripts/ui/item_pickup.gd          # 地图物品拾取点
scenes/item_pickup.tscn            # 拾取点场景
```

### 修改
```
scripts/player.gd                  # 添加 inventory/equipment 组件
scripts/main.gd                    # 更新伤害计算，注册 Autoload
scripts/hud.gd                     # 替换技能栏为 hotbar，添加背包面板
scenes/main.tscn                   # 更新 HUD 结构
project.godot                      # 添加 ItemDatabase Autoload，Tab/I/1-5 输入映射
```

---

## 不在本期范围

- 拖拽操作（首期用点击交互）
- 物品丢弃
- 背包扩展道具
- 商店/交易
- 怪物掉落
- 宠物/坐骑召唤逻辑
- 装备外观变化
