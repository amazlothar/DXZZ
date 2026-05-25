# Game Startup Flow Design

## Overview

Design a standard startup flow for "大侠传" (DXZZ), a Godot 4.6 2D pixel-art RPG. Currently the game launches directly into gameplay with no boot screen, menu, or loading. This spec adds a complete startup sequence with scene-based transitions.

## Requirements

- Standard startup flow: boot → main menu → loading → game
- Main menu with: Start Game, Continue (placeholder), Settings, Quit
- Settings panel with: volume slider, fullscreen toggle, saved to local config
- Loading screen with progress bar
- Save system placeholder (interface only)
- UI primarily image-based (logo, backgrounds, buttons)
- Loading progress bar drawn procedurally (consistent with existing HUD style)

## Architecture: Scene Flow

```
boot.tscn (boot screen, 2s auto-skip)
  ↓ SceneManager.change_scene("main_menu")
main_menu.tscn (main menu)
  ↓ click "Start Game"
loading_screen.tscn (loading screen with progress bar)
  ↓ load complete
game.tscn (game world, current main.tscn renamed)
```

Exit flow: ESC pause menu → "Return to Main Menu" → `main_menu.tscn`

## Components

### 1. SceneManager (Autoload)

**File:** `scripts/managers/scene_manager.gd`

Scene transition manager registered as Autoload.

Responsibilities:
- `change_scene(target: String)` — fade out current scene, switch, fade in new scene
- Uses a full-screen ColorRect + Tween for black fade transitions
- Signal `scene_changed` emitted after transition completes

Transition flow:
1. Create overlay ColorRect (black, alpha 0 → 1) over 0.3s
2. Call `get_tree().change_scene_to_file(target)`
3. Fade overlay alpha 1 → 0 over 0.3s
4. Free overlay, emit `scene_changed`

### 2. SettingsManager (Autoload)

**File:** `scripts/managers/settings_manager.gd`

Manages game settings persisted to `user://settings.cfg` via ConfigFile.

Settings:
- `audio/master_volume` (float 0.0–1.0, default 0.8)
- `display/fullscreen` (bool, default false)

API:
- `load_settings()` — called in `_ready()`, reads from file or uses defaults
- `save_settings()` — writes current values to file
- `get_volume() -> float`
- `set_volume(v: float)`
- `is_fullscreen() -> bool`
- `set_fullscreen(v: bool)`

### 3. SaveManager (Autoload, Placeholder)

**File:** `scripts/managers/save_manager.gd`

Placeholder interface for future save/load implementation.

API (all stub implementations):
- `save_game(slot: int) -> void` — no-op, prints placeholder message
- `load_game(slot: int) -> void` — no-op
- `has_save(slot: int) -> bool` — returns false
- `get_save_list() -> Array` — returns empty array

### 4. Boot Screen

**Files:** `scenes/boot.tscn`, `scripts/ui/boot_screen.gd`

Displays game logo for 2 seconds then transitions to main menu.

Behavior:
- Shows "大侠传" logo image (`assets/ui/logo.png`)
- Fade-in animation over 0.5s
- After 2 seconds total, calls `SceneManager.change_scene("res://scenes/main_menu.tscn")`
- Skip with any key/mouse click

### 5. Main Menu

**Files:** `scenes/main_menu.tscn`, `scripts/ui/main_menu.gd`

Primary menu with image-based UI.

Layout:
- Background: `assets/ui/bg_menu.png` (scaled to viewport)
- Centered logo image at top third
- Button column (centered, lower portion):
  - Start Game (`assets/ui/btn_start.png`) → `SceneManager.change_scene("res://scenes/loading_screen.tscn")`
  - Continue (`assets/ui/btn_continue.png`) → disabled (grayed out, `SaveManager.has_save()` returns false)
  - Settings (`assets/ui/btn_settings.png`) → show settings panel overlay
  - Quit (`assets/ui/btn_quit.png`) → `get_tree().quit()`

Buttons use TextureButton with normal/pressed/hovered/disabled states.

### 6. Settings Panel

**File:** `scripts/ui/settings_panel.gd` (added as child of main_menu.tscn)

Overlay panel for game settings.

Layout:
- Semi-transparent black backdrop (ColorRect, alpha 0.6)
- Centered panel with:
  - "设置" title label
  - Master volume: HSlider (0–100) + value label
  - Fullscreen: CheckBox
  - Back button (`assets/ui/btn_back.png`) → save settings, hide panel
- Reads/writes via SettingsManager

### 7. Loading Screen

**Files:** `scenes/loading_screen.tscn`, `scripts/ui/loading_screen.gd`

Shows progress bar while loading game scene in background.

Behavior:
- `_ready()`: call `ResourceLoader.load_threaded_request("res://scenes/game.tscn")`
- `_process()`: poll progress via `ResourceLoader.load_threaded_get_status()`
- Update progress bar (procedurally drawn, matches HUD style)
- Show "正在加载..." text
- When loaded: call `get_tree().change_scene_to_packed(loaded_scene)` (no fade transition, immediate)

Progress bar style:
- Background: dark gray ColorRect
- Fill: ColorRect with warm gold color (matching game title color)
- Centered, 60% of viewport width, 8px tall

### 8. Pause Menu

**File:** `scripts/ui/pause_menu.gd`

In-game overlay triggered by ESC.

Layout:
- Semi-transparent backdrop
- Centered panel:
  - "暂停" title
  - Resume button → hide panel, unpause (`get_tree().paused = false`)
  - Settings button → open settings panel (reuses SettingsManager logic)
  - Return to Main Menu button → `get_tree().paused = false`, `SceneManager.change_scene("res://scenes/main_menu.tscn")`

Input handling:
- `pause_menu.gd` is a child of HUD (or game scene)
- Listens for `ui_cancel` (ESC) input event
- On ESC: toggle `get_tree().paused`, show/hide menu
- When paused: set `process_mode = PROCESS_MODE_ALWAYS` to keep receiving input

### 9. Game Scene (Rename)

Rename `scenes/main.tscn` → `scenes/game.tscn` and update `main.gd` → `game.gd` (script reference in scene file).

The `_ready()` and gameplay logic remain unchanged. The scene is no longer the main entry point (`project.godot` points to `boot.tscn` instead).

## File Structure

```
scripts/
  managers/
    scene_manager.gd
    save_manager.gd
    settings_manager.gd
  ui/
    boot_screen.gd
    main_menu.gd
    loading_screen.gd
    settings_panel.gd
    pause_menu.gd
    inventory_ui.gd        (existing)
    equipment_ui.gd        (existing)
    hotbar.gd              (existing)
    item_pickup.gd         (existing)
  main.gd → game.gd        (renamed)
  player.gd                (existing, unchanged)
  enemy.gd                 (existing, unchanged)
  hud.gd                   (existing, add pause_menu child)
  ...

scenes/
  boot.tscn
  main_menu.tscn
  loading_screen.tscn
  game.tscn                (renamed from main.tscn)
  player.tscn              (existing)
  enemy.tscn               (existing)
  item_pickup.tscn         (existing)

assets/
  ui/
    logo.png
    bg_menu.png
    btn_start.png
    btn_continue.png
    btn_settings.png
    btn_quit.png
    btn_back.png
```

## project.godot Changes

```ini
[application]
run/main_scene="res://scenes/boot.tscn"

[autoload]
ItemDatabase="*res://scripts/items/item_database.gd"
SceneManager="*res://scripts/managers/scene_manager.gd"
SaveManager="*res://scripts/managers/save_manager.gd"
SettingsManager="*res://scripts/managers/settings_manager.gd"
```

## Scene Transition Sequence

```
[boot.tscn]
  _ready() → fade in logo → wait 2s → SceneManager.change_scene("main_menu")

[main_menu.tscn]
  "Start" clicked → SceneManager.change_scene("loading_screen")

[loading_screen.tscn]
  _ready() → ResourceLoader.load_threaded_request("res://scenes/game.tscn")
  _process() → poll progress → update bar
  loaded → get_tree().change_scene_to_packed(scene)

[game.tscn]
  _ready() → init map, player, enemies, items, HUD, pause_menu → gameplay
  ESC → toggle pause menu
  "Return to Menu" → SceneManager.change_scene("main_menu")
```

## Asset Requirements

Image assets needed (to be provided by user or created):
- `assets/ui/logo.png` — "大侠传" title logo, ~200x80px suggested
- `assets/ui/bg_menu.png` — menu background, 384x216 (native viewport)
- `assets/ui/btn_start.png` — start button (~120x30px)
- `assets/ui/btn_continue.png` — continue button
- `assets/ui/btn_settings.png` — settings button
- `assets/ui/btn_quit.png` — quit button
- `assets/ui/btn_back.png` — back button

Each button should have at minimum a normal state. The code will use TextureButton; if hover/pressed/disabled variants are provided they will be used, otherwise normal state is reused with modulation for visual feedback.

## Notes

- The loading screen uses `ResourceLoader.load_threaded_*` for non-blocking scene loading. For the current project size this will be nearly instant, but the architecture supports future growth.
- The pause menu uses Godot's built-in `get_tree().paused` with `PROCESS_MODE_ALWAYS` for the menu itself.
- Settings are saved immediately on change and on panel close.
- The current `main.tscn` will be preserved as `game.tscn` with only the filename and internal script reference changing.
