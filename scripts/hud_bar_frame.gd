@tool
extends ColorRect

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), Color(0.08, 0.06, 0.03, 0.9), false, 3)
	draw_rect(Rect2(Vector2(-2, -2), size + Vector2(4, 4)), Color("#9d7943"), false, 1)
	draw_line(Vector2(0, -1), Vector2(size.x, -1), Color("#ddbc79"), 1)
