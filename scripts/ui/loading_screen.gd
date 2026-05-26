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
	elif status == ResourceLoader.THREAD_LOAD_FAILED:
		_loading_label.text = "加载失败！"
		_loading_label.add_theme_color_override("font_color", Color(0.85, 0.25, 0.20))
