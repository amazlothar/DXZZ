# Game Startup Flow Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a complete startup flow (boot screen → main menu → loading → game) with scene-based transitions to the DXZZ RPG.

**Architecture:** Scene flow switching with an Autoload SceneManager handling transitions. Each phase (boot, menu, loading, game) is its own .tscn scene. SettingsManager and SaveManager are Autoload singletons.

**Tech Stack:** Godot 4.6, GDScript, programmatic UI + image-based UI assets

---

## File Structure

### New Files
- `scripts/managers/scene_manager.gd` — Autoload scene transition manager with fade effects
- `scripts/managers/settings_manager.gd` — Autoload settings persistence (ConfigFile)
- `scripts/managers/save_manager.gd` — Autoload save/load placeholder
- `scripts/ui/boot_screen.gd` — Boot screen logic (logo display, auto-advance)
- `scripts/ui/main_menu.gd` — Main menu logic (buttons, settings panel)
- `scripts/ui/loading_screen.gd` — Loading screen with progress bar
- `scripts/ui/pause_menu.gd` — In-game pause menu
- `scenes/boot.tscn` — Boot screen scene
- `scenes/main_menu.tscn` — Main menu scene
- `scenes/loading_screen.tscn` — Loading screen scene
- `assets/ui/logo.png` — Game logo (placeholder pixel art)
- `assets/ui/bg_menu.png` — Menu background (placeholder)
- `assets/ui/btn_start.png` — Start button (placeholder)
- `assets/ui/btn_continue.png` — Continue button (placeholder)
- `assets/ui/btn_settings.png` — Settings button (placeholder)
- `assets/ui/btn_quit.png` — Quit button (placeholder)
- `assets/ui/btn_back.png` — Back button (placeholder)

### Modified Files
- `project.godot` — Change main_scene to boot.tscn, add Autoloads
- `scenes/main.tscn` → rename to `scenes/game.tscn` — Update script references
- `scripts/main.gd` → rename to `scripts/game.gd` — No logic changes
- `scripts/hud.gd` — Add pause menu child

---

### Task 1: Create Placeholder UI Assets

**Files:**
- Create: `assets/ui/logo.png`
- Create: `assets/ui/bg_menu.png`
- Create: `assets/ui/btn_start.png`
- Create: `assets/ui/btn_continue.png`
- Create: `assets/ui/btn_settings.png`
- Create: `assets/ui/btn_quit.png`
- Create: `assets/ui/btn_back.png`

- [ ] **Step 1: Create assets/ui directory and generate placeholder PNGs**

Create simple placeholder pixel-art PNGs using a GDScript utility script. Each image will be a minimal colored rectangle with text indicators. Run from project root:

```bash
mkdir -p assets/ui
```

Create a temporary script `tools/generate_placeholders.gd`:

```gdscript
extends SceneTree

func _init() -> void:
	var dir := DirAccess.open("res://")
	if not dir.dir_exists("assets/ui"):
		dir.make_dir_recursive("assets/ui")
	_make_placeholder("assets/ui/logo.png", 200, 80, Color(0.14, 0.16, 0.50))
	_make_placeholder("assets/ui/bg_menu.png", 384, 216, Color(0.12, 0.08, 0.06))
	_make_button("assets/ui/btn_start.png", "开始游戏", Color(0.30, 0.22, 0.10))
	_make_button("assets/ui/btn_continue.png", "继续游戏", Color(0.30, 0.22, 0.10))
	_make_button("assets/ui/btn_settings.png", "设置", Color(0.30, 0.22, 0.10))
	_make_button("assets/ui/btn_quit.png", "退出", Color(0.30, 0.22, 0.10))
	_make_button("assets/ui/btn_back.png", "返回", Color(0.30, 0.22, 0.10))
	print("Placeholders generated.")
	quit()

func _make_placeholder(path: String, w: int, h: int, color: Color) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(color)
	img.save_png(path)

func _make_button(path: String, _text: String, color: Color) -> void:
	var img := Image.create(120, 30, false, Image.FORMAT_RGBA8)
	img.fill(color)
	img.save_png(path)
```

Since we cannot run Godot headless directly, create the images with a Python/Image approach or use simple solid-color PNG generation. Instead, we'll create minimal valid PNG files programmatically:

```bash
python3 -c "
import struct, zlib

def make_png(w, h, color):
    def chunk(ctype, data):
        c = ctype + data
        return struct.pack('>I', len(data)) + c + struct.pack('>I', zlib.crc32(c) & 0xffffffff)
    raw = b''
    for y in range(h):
        raw += b'\x00'
        for x in range(w):
            raw += bytes(color)
    return chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + \
           chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b'')

def png_header():
    return b'\x89PNG\r\n\x1a\n'

for name, w, h, color in [
    ('logo.png', 200, 80, (35, 40, 128)),
    ('bg_menu.png', 384, 216, (30, 20, 15)),
    ('btn_start.png', 120, 30, (76, 56, 25)),
    ('btn_continue.png', 120, 30, (76, 56, 25)),
    ('btn_settings.png', 120, 30, (76, 56, 25)),
    ('btn_quit.png', 120, 30, (76, 56, 25)),
    ('btn_back.png', 120, 30, (76, 56, 25)),
]:
    with open(f'assets/ui/{name}', 'wb') as f:
        f.write(png_header() + make_png(w, h, color))
print('Done')
"
```

- [ ] **Step 2: Verify assets exist**

```bash
ls -la assets/ui/
```

Expected: 7 PNG files listed.

- [ ] **Step 3: Commit**

```bash
git add assets/ui/
git commit -m "feat: add placeholder UI assets for startup flow"
```

---

### Task 2: Create SceneManager Autoload

**Files:**
- Create: `scripts/managers/scene_manager.gd`

- [ ] **Step 1: Create managers directory and scene_manager.gd**

```bash
mkdir -p scripts/managers
```

Create `scripts/managers/scene_manager.gd`:

```gdscript
extends Node

signal scene_changed

var _overlay: ColorRect
var _tween: Tween
var _transitioning := false

const FADE_DURATION := 0.3

func _ready() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color.BLACK
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.z_index = 100
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.add_child(_overlay)
	add_child(layer)
	_set_overlay_fullscreen()
	_overlay.modulate.a = 0.0

func _set_overlay_fullscreen() -> void:
	var vp := get_viewport()
	if vp:
		var size := vp.get_visible_rect().size
		_overlay.size = size
		_overlay.position = Vector2.ZERO

func change_scene(target: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	_set_overlay_fullscreen()
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_tween = create_tween()
	_tween.tween_property(_overlay, "modulate:a", 1.0, FADE_DURATION)
	_tween.tween_callback(func() -> void:
		get_tree().change_scene_to_file(target)
	)
	_tween.tween_interval(0.05)
	_tween.tween_property(_overlay, "modulate:a", 0.0, FADE_DURATION)
	_tween.tween_callback(func() -> void:
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transitioning = false
		scene_changed.emit()
	)

func change_scene_no_fade(target: String) -> void:
	if _transitioning:
		return
	get_tree().change_scene_to_file(target)
```

- [ ] **Step 2: Verify script has no syntax errors**

Open the file and visually confirm GDScript syntax is correct. The script:
- Uses CanvasLayer with z_index 100 for overlay
- Has fade-in/fade-out transition via Tween
- Guards against concurrent transitions
- Emits `scene_changed` signal

- [ ] **Step 3: Commit**

```bash
git add scripts/managers/scene_manager.gd
git commit -m "feat: add SceneManager autoload with fade transitions"
```

---

### Task 3: Create SettingsManager Autoload

**Files:**
- Create: `scripts/managers/settings_manager.gd`

- [ ] **Step 1: Create settings_manager.gd**

Create `scripts/managers/settings_manager.gd`:

```gdscript
extends Node

var _config := ConfigFile.new()
var _master_volume: float = 0.8
var _fullscreen: bool = false

func _ready() -> void:
	load_settings()

func load_settings() -> void:
	var err := _config.load("user://settings.cfg")
	if err == OK:
		_master_volume = _config.get_value("audio", "master_volume", 0.8)
		_fullscreen = _config.get_value("display", "fullscreen", false)
	_apply_settings()

func save_settings() -> void:
	_config.set_value("audio", "master_volume", _master_volume)
	_config.set_value("display", "fullscreen", _fullscreen)
	_config.save("user://settings.cfg")

func get_volume() -> float:
	return _master_volume

func set_volume(v: float) -> void:
	_master_volume = clampf(v, 0.0, 1.0)
	_apply_settings()

func is_fullscreen() -> bool:
	return _fullscreen

func set_fullscreen(v: bool) -> void:
	_fullscreen = v
	_apply_settings()

func _apply_settings() -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(_master_volume))
	if _fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
```

- [ ] **Step 2: Commit**

```bash
git add scripts/managers/settings_manager.gd
git commit -m "feat: add SettingsManager autoload with ConfigFile persistence"
```

---

### Task 4: Create SaveManager Autoload (Placeholder)

**Files:**
- Create: `scripts/managers/save_manager.gd`

- [ ] **Step 1: Create save_manager.gd**

Create `scripts/managers/save_manager.gd`:

```gdscript
extends Node

func save_game(_slot: int) -> void:
	pass

func load_game(_slot: int) -> void:
	pass

func has_save(_slot: int) -> bool:
	return false

func get_save_list() -> Array:
	return []
```

- [ ] **Step 2: Commit**

```bash
git add scripts/managers/save_manager.gd
git commit -m "feat: add SaveManager autoload placeholder"
```

---

### Task 5: Register Autoloads in project.godot

**Files:**
- Modify: `project.godot`

- [ ] **Step 1: Update project.godot**

In `project.godot`, change the main scene and add autoload entries. Change:

```ini
run/main_scene="res://scenes/main.tscn"
```

to:

```ini
run/main_scene="res://scenes/boot.tscn"
```

And change the autoload section from:

```ini
[autoload]

ItemDatabase="*res://scripts/items/item_database.gd"
```

to:

```ini
[autoload]

ItemDatabase="*res://scripts/items/item_database.gd"
SceneManager="*res://scripts/managers/scene_manager.gd"
SettingsManager="*res://scripts/managers/settings_manager.gd"
SaveManager="*res://scripts/managers/save_manager.gd"
```

- [ ] **Step 2: Commit**

```bash
git add project.godot
git commit -m "feat: register autoloads and set boot scene as main"
```

---

### Task 6: Rename main.tscn to game.tscn

**Files:**
- Rename: `scenes/main.tscn` → `scenes/game.tscn`
- Rename: `scripts/main.gd` → `scripts/game.gd`

- [ ] **Step 1: Rename the script file**

```bash
git mv scripts/main.gd scripts/game.gd
```

- [ ] **Step 2: Rename the scene file**

```bash
git mv scenes/main.tscn scenes/game.tscn
```

- [ ] **Step 3: Update the script reference inside game.tscn**

In `scenes/game.tscn`, change the ext_resource path:

From:
```
[ext_resource type="Script" path="res://scripts/main.gd" id="1"]
```

To:
```
[ext_resource type="Script" path="res://scripts/game.gd" id="1"]
```

- [ ] **Step 4: Commit**

```bash
git add scenes/game.tscn scripts/game.gd
git commit -m "refactor: rename main to game for startup flow"
```

---

### Task 7: Create Boot Screen

**Files:**
- Create: `scripts/ui/boot_screen.gd`
- Create: `scenes/boot.tscn`

- [ ] **Step 1: Create boot_screen.gd**

Create `scripts/ui/boot_screen.gd`:

```gdscript
extends Control

const BOOT_DURATION := 2.0
const FADE_IN_DURATION := 0.5

var _timer := 0.0
var _fading_in := true
var _advance_triggered := false

@onready var logo: TextureRect = $Logo

func _ready() -> void:
	logo.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(logo, "modulate:a", 1.0, FADE_IN_DURATION)
	tween.tween_callback(func() -> void: _fading_in = false)

func _process(delta: float) -> void:
	if _advance_triggered:
		return
	_timer += delta
	if _timer >= BOOT_DURATION:
		_advance()

func _input(event: InputEvent) -> void:
	if _advance_triggered:
		return
	if event is InputEventKey or event is InputEventMouseButton:
		if event.pressed:
			_advance()

func _advance() -> void:
	_advance_triggered = true
	SceneManager.change_scene("res://scenes/main_menu.tscn")
```

- [ ] **Step 2: Create boot.tscn**

Create `scenes/boot.tscn`:

```
[gd_scene load_steps=3 format=3 uid="uid://bboot001"]

[ext_resource type="Script" path="res://scripts/ui/boot_screen.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/ui/logo.png" id="2"]

[node name="BootScreen" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1")

[node name="Background" type="ColorRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.02, 0.02, 0.05, 1)

[node name="Logo" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -100.0
offset_top = -40.0
offset_right = 100.0
offset_bottom = 40.0
grow_horizontal = 2
grow_vertical = 2
texture = ExtResource("2")
stretch_mode = 5
```

- [ ] **Step 3: Verify the scene references are correct**

Check that:
- Script path `res://scripts/ui/boot_screen.gd` matches actual file
- Texture path `res://assets/ui/logo.png` matches actual file

- [ ] **Step 4: Commit**

```bash
git add scripts/ui/boot_screen.gd scenes/boot.tscn
git commit -m "feat: add boot screen scene with logo display"
```

---

### Task 8: Create Main Menu

**Files:**
- Create: `scripts/ui/main_menu.gd`
- Create: `scenes/main_menu.tscn`

- [ ] **Step 1: Create main_menu.gd**

Create `scripts/ui/main_menu.gd`:

```gdscript
extends Control

var settings_panel: Control
var continue_button: TextureButton

func _ready() -> void:
	continue_button = %ContinueButton
	settings_panel = %SettingsPanel
	settings_panel.visible = false
	continue_button.disabled = not SaveManager.has_save(0)
	continue_button.modulate.a = 0.5 if continue_button.disabled else 1.0

func _on_start_pressed() -> void:
	SceneManager.change_scene("res://scenes/loading_screen.tscn")

func _on_continue_pressed() -> void:
	if SaveManager.has_save(0):
		SaveManager.load_game(0)

func _on_settings_pressed() -> void:
	settings_panel.visible = true

func _on_quit_pressed() -> void:
	get_tree().quit()
```

- [ ] **Step 2: Create settings_panel.gd**

Create `scripts/ui/settings_panel.gd`:

```gdscript
extends Control

var volume_slider: HSlider
var fullscreen_check: CheckBox

func _ready() -> void:
	volume_slider = %VolumeSlider
	fullscreen_check = %FullscreenCheck
	volume_slider.value = SettingsManager.get_volume() * 100.0
	fullscreen_check.button_pressed = SettingsManager.is_fullscreen()
	volume_slider.value_changed.connect(_on_volume_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)

func _on_volume_changed(value: float) -> void:
	SettingsManager.set_volume(value / 100.0)

func _on_fullscreen_toggled(pressed: bool) -> void:
	SettingsManager.set_fullscreen(pressed)

func _on_back_pressed() -> void:
	SettingsManager.save_settings()
	visible = false
```

- [ ] **Step 3: Create main_menu.tscn**

Create `scenes/main_menu.tscn`:

```
[gd_scene load_steps=8 format=3 uid="uid://bmenu001"]

[ext_resource type="Script" path="res://scripts/ui/main_menu.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/ui/bg_menu.png" id="2"]
[ext_resource type="Texture2D" path="res://assets/ui/logo.png" id="3"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_start.png" id="4"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_continue.png" id="5"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_settings.png" id="6"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_quit.png" id="7"]
[ext_resource type="Script" path="res://scripts/ui/settings_panel.gd" id="8"]

[node name="MainMenu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1")

[node name="Background" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
texture = ExtResource("2")
stretch_mode = 6

[node name="Logo" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 5
anchor_left = 0.5
anchor_right = 0.5
offset_left = -100.0
offset_top = 20.0
offset_right = 100.0
offset_bottom = 100.0
grow_horizontal = 2
texture = ExtResource("3")
stretch_mode = 5

[node name="ButtonContainer" type="VBoxContainer" parent="."]
layout_mode = 1
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_left = -60.0
offset_top = -140.0
offset_right = 60.0
offset_bottom = -20.0
grow_horizontal = 2
grow_vertical = 0
theme_override_constants/separation = 8

[node name="StartButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("4")
stretch_mode = 5

[node name="ContinueButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("5")
stretch_mode = 5

[node name="SettingsButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("6")
stretch_mode = 5

[node name="QuitButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("7")
stretch_mode = 5

[node name="SettingsPanel" type="Control" parent="."]
unique_name_in_owner = true
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("8")

[node name="Backdrop" type="ColorRect" parent="SettingsPanel"]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Panel" type="ColorRect" parent="SettingsPanel"]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -80.0
offset_top = -50.0
offset_right = 80.0
offset_bottom = 50.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.10, 0.08, 0.05, 0.95)

[node name="Title" type="Label" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 5
anchor_left = 0.5
anchor_right = 0.5
offset_left = -20.0
offset_top = 8.0
offset_right = 20.0
offset_bottom = 20.0
grow_horizontal = 2
text = "设置"
horizontal_alignment = 1

[node name="VolumeLabel" type="Label" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 0
offset_left = 10.0
offset_top = 30.0
offset_right = 60.0
offset_bottom = 42.0
text = "音量"

[node name="VolumeSlider" type="HSlider" parent="SettingsPanel/Panel"]
unique_name_in_owner = true
layout_mode = 1
anchors_preset = 0
offset_left = 50.0
offset_top = 30.0
offset_right = 130.0
offset_bottom = 42.0
max_value = 100.0
step = 1.0
value = 80.0

[node name="FullscreenLabel" type="Label" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 0
offset_left = 10.0
offset_top = 50.0
offset_right = 60.0
offset_bottom = 62.0
text = "全屏"

[node name="FullscreenCheck" type="CheckBox" parent="SettingsPanel/Panel"]
unique_name_in_owner = true
layout_mode = 1
anchors_preset = 0
offset_left = 50.0
offset_top = 48.0
offset_right = 70.0
offset_bottom = 64.0

[node name="BackButton" type="TextureButton" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_left = -30.0
offset_top = -26.0
offset_right = 30.0
offset_bottom = -6.0
grow_horizontal = 2
grow_vertical = 0
texture_normal = ExtResource("7")
stretch_mode = 5
```

Create `scenes/main_menu.tscn`:

```
[gd_scene load_steps=9 format=3 uid="uid://bmenu001"]

[ext_resource type="Script" path="res://scripts/ui/main_menu.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/ui/bg_menu.png" id="2"]
[ext_resource type="Texture2D" path="res://assets/ui/logo.png" id="3"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_start.png" id="4"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_continue.png" id="5"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_settings.png" id="6"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_quit.png" id="7"]
[ext_resource type="Script" path="res://scripts/ui/settings_panel.gd" id="8"]
[ext_resource type="Texture2D" path="res://assets/ui/btn_back.png" id="9"]

[node name="MainMenu" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1")

[node name="Background" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
texture = ExtResource("2")
stretch_mode = 6

[node name="Logo" type="TextureRect" parent="."]
layout_mode = 1
anchors_preset = 5
anchor_left = 0.5
anchor_right = 0.5
offset_left = -100.0
offset_top = 20.0
offset_right = 100.0
offset_bottom = 100.0
grow_horizontal = 2
texture = ExtResource("3")
stretch_mode = 5

[node name="ButtonContainer" type="VBoxContainer" parent="."]
layout_mode = 1
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_left = -60.0
offset_top = -140.0
offset_right = 60.0
offset_bottom = -20.0
grow_horizontal = 2
grow_vertical = 0
theme_override_constants/separation = 8

[node name="StartButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("4")
stretch_mode = 5

[node name="ContinueButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("5")
stretch_mode = 5

[node name="SettingsButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("6")
stretch_mode = 5

[node name="QuitButton" type="TextureButton" parent="ButtonContainer"]
unique_name_in_owner = true
layout_mode = 2
texture_normal = ExtResource("7")
stretch_mode = 5

[node name="SettingsPanel" type="Control" parent="."]
unique_name_in_owner = true
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("8")

[node name="Backdrop" type="ColorRect" parent="SettingsPanel"]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0, 0, 0, 0.6)

[node name="Panel" type="ColorRect" parent="SettingsPanel"]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -80.0
offset_top = -50.0
offset_right = 80.0
offset_bottom = 50.0
grow_horizontal = 2
grow_vertical = 2
color = Color(0.10, 0.08, 0.05, 0.95)

[node name="Title" type="Label" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 5
anchor_left = 0.5
anchor_right = 0.5
offset_left = -20.0
offset_top = 8.0
offset_right = 20.0
offset_bottom = 20.0
grow_horizontal = 2
text = "设置"
horizontal_alignment = 1

[node name="VolumeLabel" type="Label" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 0
offset_left = 10.0
offset_top = 30.0
offset_right = 60.0
offset_bottom = 42.0
text = "音量"

[node name="VolumeSlider" type="HSlider" parent="SettingsPanel/Panel"]
unique_name_in_owner = true
layout_mode = 1
anchors_preset = 0
offset_left = 50.0
offset_top = 30.0
offset_right = 130.0
offset_bottom = 42.0
max_value = 100.0
step = 1.0
value = 80.0

[node name="FullscreenLabel" type="Label" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 0
offset_left = 10.0
offset_top = 50.0
offset_right = 60.0
offset_bottom = 62.0
text = "全屏"

[node name="FullscreenCheck" type="CheckBox" parent="SettingsPanel/Panel"]
unique_name_in_owner = true
layout_mode = 1
anchors_preset = 0
offset_left = 50.0
offset_top = 48.0
offset_right = 70.0
offset_bottom = 64.0

[node name="BackButton" type="TextureButton" parent="SettingsPanel/Panel"]
layout_mode = 1
anchors_preset = 7
anchor_left = 0.5
anchor_top = 1.0
anchor_right = 0.5
anchor_bottom = 1.0
offset_left = -30.0
offset_top = -26.0
offset_right = 30.0
offset_bottom = -6.0
grow_horizontal = 2
grow_vertical = 0
texture_normal = ExtResource("9")
stretch_mode = 5
```

- [ ] **Step 4: Connect button signals in main_menu.tscn**

After creating the .tscn, we need signal connections. Add these lines at the end of `scenes/main_menu.tscn`:

```
[connection signal="pressed" from="ButtonContainer/StartButton" to="." method="_on_start_pressed"]
[connection signal="pressed" from="ButtonContainer/ContinueButton" to="." method="_on_continue_pressed"]
[connection signal="pressed" from="ButtonContainer/SettingsButton" to="." method="_on_settings_pressed"]
[connection signal="pressed" from="ButtonContainer/QuitButton" to="." method="_on_quit_pressed"]
[connection signal="pressed" from="SettingsPanel/Panel/BackButton" to="SettingsPanel" method="_on_back_pressed"]
```

- [ ] **Step 5: Commit**

```bash
git add scripts/ui/main_menu.gd scripts/ui/settings_panel.gd scenes/main_menu.tscn
git commit -m "feat: add main menu with settings panel"
```

---

### Task 9: Create Loading Screen

**Files:**
- Create: `scripts/ui/loading_screen.gd`
- Create: `scenes/loading_screen.tscn`

- [ ] **Step 1: Create loading_screen.gd**

Create `scripts/ui/loading_screen.gd`:

```gdscript
extends Control

const GAME_SCENE := "res://scenes/game.tscn"
const BAR_WIDTH_RATIO := 0.6
const BAR_HEIGHT := 8.0

var _progress_bar_bg: ColorRect
var _progress_bar_fill: ColorRect
var _loading_label: Label
var _loaded := false

func _ready() -> void:
	ResourceLoader.load_threaded_request(GAME_SCENE)
	_setup_ui()

func _setup_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var vp_size := get_viewport_rect().size
	var bar_w := vp_size.x * BAR_WIDTH_RATIO
	var bar_x := (vp_size.x - bar_w) * 0.5
	var bar_y := vp_size.y * 0.55

	_progress_bar_bg = ColorRect.new()
	_progress_bar_bg.position = Vector2(bar_x, bar_y)
	_progress_bar_bg.size = Vector2(bar_w, BAR_HEIGHT)
	_progress_bar_bg.color = Color(0.15, 0.12, 0.08)
	add_child(_progress_bar_bg)

	_progress_bar_fill = ColorRect.new()
	_progress_bar_fill.position = Vector2(bar_x, bar_y)
	_progress_bar_fill.size = Vector2(0, BAR_HEIGHT)
	_progress_bar_fill.color = Color(0.85, 0.75, 0.40)
	add_child(_progress_bar_fill)

	_loading_label = Label.new()
	_loading_label.text = "正在加载..."
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_label.position = Vector2(bar_x, bar_y - 16)
	_loading_label.size = Vector2(bar_w, 14)
	_loading_label.add_theme_font_size_override("font_size", 7)
	_loading_label.add_theme_color_override("font_color", Color(0.70, 0.65, 0.50))
	add_child(_loading_label)

func _process(_delta: float) -> void:
	if _loaded:
		return
	var status := ResourceLoader.load_threaded_get_status(GAME_SCENE)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_loaded = true
		_progress_bar_fill.size.x = _progress_bar_bg.size.x
		var scene := ResourceLoader.load_threaded_get(GAME_SCENE) as PackedScene
		get_tree().change_scene_to_packed(scene)
	elif status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var bar_w := _progress_bar_bg.size.x
		_progress_bar_fill.size.x = bar_w * 0.5
```

- [ ] **Step 2: Create loading_screen.tscn**

Create `scenes/loading_screen.tscn`:

```
[gd_scene load_steps=2 format=3 uid="uid://bload001"]

[ext_resource type="Script" path="res://scripts/ui/loading_screen.gd" id="1"]

[node name="LoadingScreen" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1")
```

- [ ] **Step 3: Commit**

```bash
git add scripts/ui/loading_screen.gd scenes/loading_screen.tscn
git commit -m "feat: add loading screen with progress bar"
```

---

### Task 10: Create Pause Menu

**Files:**
- Create: `scripts/ui/pause_menu.gd`
- Modify: `scripts/hud.gd`

- [ ] **Step 1: Create pause_menu.gd**

Create `scripts/ui/pause_menu.gd`:

```gdscript
extends Control

var _is_paused := false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0, 0, 0, 0.5)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var panel := ColorRect.new()
	panel.color = Color(0.10, 0.08, 0.05, 0.95)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -60
	panel.offset_top = -50
	panel.offset_right = 60
	panel.offset_bottom = 50
	add_child(panel)

	var title := Label.new()
	title.text = "暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(-15, -45)
	title.size = Vector2(30, 14)
	title.add_theme_font_size_override("font_size", 8)
	title.add_theme_color_override("font_color", Color(0.85, 0.75, 0.50))
	panel.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "继续游戏"
	resume_btn.position = Vector2(-40, -20)
	resume_btn.size = Vector2(80, 20)
	resume_btn.pressed.connect(_on_resume)
	add_child(resume_btn)

	var menu_btn := Button.new()
	menu_btn.text = "返回主菜单"
	menu_btn.position = Vector2(-40, 10)
	menu_btn.size = Vector2(80, 20)
	menu_btn.pressed.connect(_on_return_to_menu)
	add_child(menu_btn)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _is_paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()

func _pause() -> void:
	_is_paused = true
	get_tree().paused = true
	visible = true

func _resume() -> void:
	_is_paused = false
	get_tree().paused = false
	visible = false

func _on_resume() -> void:
	_resume()

func _on_return_to_menu() -> void:
	get_tree().paused = false
	_is_paused = false
	SceneManager.change_scene("res://scenes/main_menu.tscn")
```

- [ ] **Step 2: Add pause menu to hud.gd**

In `scripts/hud.gd`, add the pause menu as a child in the `setup()` function. Add at the end of the `setup()` function:

```gdscript
	var pause_menu := Control.new()
	pause_menu.set_script(preload("res://scripts/ui/pause_menu.gd"))
	add_child(pause_menu)
```

So the full `setup()` function becomes:

```gdscript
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
```

- [ ] **Step 3: Commit**

```bash
git add scripts/ui/pause_menu.gd scripts/hud.gd
git commit -m "feat: add pause menu accessible via ESC"
```

---

### Task 11: Final Integration Test

**Files:**
- Verify all file references

- [ ] **Step 1: Verify all files exist**

```bash
find scripts/managers scripts/ui scenes assets/ui -type f | sort
```

Expected output:
```
assets/ui/bg_menu.png
assets/ui/btn_back.png
assets/ui/btn_continue.png
assets/ui/btn_settings.png
assets/ui/btn_quit.png
assets/ui/btn_start.png
assets/ui/logo.png
scenes/boot.tscn
scenes/game.tscn
scenes/loading_screen.tscn
scenes/main_menu.tscn
scripts/managers/save_manager.gd
scripts/managers/scene_manager.gd
scripts/managers/settings_manager.gd
scripts/ui/boot_screen.gd
scripts/ui/loading_screen.gd
scripts/ui/main_menu.gd
scripts/ui/pause_menu.gd
scripts/ui/settings_panel.gd
```

- [ ] **Step 2: Verify project.godot configuration**

```bash
grep -A5 "\[application\]" project.godot
grep -A5 "\[autoload\]" project.godot
```

Expected:
- `run/main_scene="res://scenes/boot.tscn"`
- All 4 autoloads listed

- [ ] **Step 3: Verify scene cross-references**

Check that all `ext_resource` paths in each .tscn file point to existing files:
- `boot.tscn` references `scripts/ui/boot_screen.gd` and `assets/ui/logo.png`
- `main_menu.tscn` references all UI scripts and textures
- `loading_screen.tscn` references `scripts/ui/loading_screen.gd`
- `game.tscn` references `scripts/game.gd`

- [ ] **Step 4: Commit any final fixes**

```bash
git add -A
git commit -m "feat: complete game startup flow integration"
```
