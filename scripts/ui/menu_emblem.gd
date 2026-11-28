class_name MenuEmblem
extends Control


func _ready() -> void:
	custom_minimum_size = Vector2(92, 92)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.48
	var center := size * 0.5
	draw_circle(center, radius, Color(0.91, 0.76, 0.42))
	draw_circle(center + Vector2(0, size.y * 0.06), radius * 0.68, Color(0.1, 0.22, 0.24))
	var roof := center + Vector2(0, size.y * 0.02)
	var half := size.x * 0.24
	var rise := size.y * 0.2
	draw_colored_polygon(PackedVector2Array([
		roof + Vector2(-half, rise * 0.35),
		roof + Vector2(0, -rise),
		roof + Vector2(half, rise * 0.35),
	]), Color(0.93, 0.8, 0.48))
	draw_rect(Rect2(center.x - half * 0.72, center.y + rise * 0.42, half * 1.44, size.y * 0.045), Color(0.2, 0.55, 0.46), true)
