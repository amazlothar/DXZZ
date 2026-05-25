extends Control

var skill_name := "斩"
var hotkey := "J"
var mana_cost := 0


func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, size.y), Color(0.55, 0.44, 0.20))
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(0.10, 0.08, 0.06))
	draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(0.06, 0.05, 0.04))
	draw_rect(Rect2(1, 1, size.x - 2, 1), Color(0.65, 0.54, 0.28))
	draw_rect(Rect2(1, size.y - 2, size.x - 2, 1), Color(0.35, 0.28, 0.12))

	match skill_name:
		"斩":
			_draw_slash_icon()
		"疾":
			_draw_dash_icon()
		"破":
			_draw_power_icon()


func _draw_slash_icon() -> void:
	draw_line(Vector2(5, size.y - 5), Vector2(size.x - 5, 5), Color(0.82, 0.82, 0.90), 2)
	draw_line(Vector2(8, size.y - 5), Vector2(size.x - 5, 8), Color(0.60, 0.60, 0.70), 1)


func _draw_dash_icon() -> void:
	var cy := size.y * 0.5
	draw_line(Vector2(4, cy - 5), Vector2(size.x - 3, cy - 5), Color(0.55, 0.75, 0.95), 1)
	draw_line(Vector2(3, cy), Vector2(size.x - 2, cy), Color(0.70, 0.90, 1.0), 2)
	draw_line(Vector2(4, cy + 5), Vector2(size.x - 3, cy + 5), Color(0.55, 0.75, 0.95), 1)


func _draw_power_icon() -> void:
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	for angle_deg in range(0, 360, 45):
		var rad := deg_to_rad(float(angle_deg))
		var end := Vector2(cx, cy) + Vector2(cos(rad), sin(rad)) * 8.0
		draw_line(Vector2(cx, cy), end, Color(1.0, 0.82, 0.28), 1)
	draw_rect(Rect2(cx - 1.0, cy - 1.0, 3.0, 3.0), Color(1.0, 0.95, 0.50))
