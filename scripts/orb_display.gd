extends Control

var fill_color := Color(0.75, 0.12, 0.10)
var current_value := 100.0
var max_value := 100.0

const ORB_A := 11.0
const ORB_B := 15.0


func _ready() -> void:
	size = Vector2(34, 42)


func set_values(cur: float, mx: float) -> void:
	current_value = cur
	max_value = mx
	queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.5
	var cy := size.y * 0.5

	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.12, 0.09, 0.05))
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(0.55, 0.44, 0.20))
	draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(0.38, 0.30, 0.14))
	draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(0.60, 0.50, 0.25))
	draw_rect(Rect2(4, 4, size.x - 8, size.y - 8), Color(0.04, 0.04, 0.07))

	var pct := clampf(current_value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
	var fill_top := cy + ORB_B - (2.0 * ORB_B * pct)

	for i in range(int(ORB_B * 2.0)):
		var y := cy - ORB_B + i
		var ny := (y - cy) / ORB_B
		if abs(ny) >= 0.96:
			continue
		var hw := ORB_A * sqrt(1.0 - ny * ny)
		if y >= fill_top:
			var b_f: float = 0.70 + 0.30 * (1.0 - abs(ny))
			var c := Color(fill_color.r * b_f, fill_color.g * b_f, fill_color.b * b_f)
			draw_rect(Rect2(cx - hw, y, hw * 2.0, 1.0), c)
			draw_rect(Rect2(cx - hw + 1.0, y, max(hw * 0.22, 1.0), 1.0), Color(min(c.r * 1.35, 1.0), min(c.g * 1.35, 1.0), min(c.b * 1.35, 1.0)))
			if abs(y - fill_top) < 1.5:
				draw_rect(Rect2(cx - hw, y, hw * 2.0, 1.0), Color(min(c.r * 1.5, 1.0), min(c.g * 1.5, 1.0), min(c.b * 1.5, 1.0)))
		else:
			draw_rect(Rect2(cx - hw, y, hw * 2.0, 1.0), Color(0.04, 0.04, 0.07))

	for i in range(int(ORB_B * 0.45)):
		var y := cy - ORB_B + i + 4
		var ny := (y - cy) / ORB_B
		if abs(ny) >= 0.90:
			continue
		var hw := ORB_A * sqrt(1.0 - ny * ny)
		draw_rect(Rect2(cx - hw + 2.0, y, max(hw * 0.18, 1.0), 1.0), Color(1, 1, 1, 0.10))
