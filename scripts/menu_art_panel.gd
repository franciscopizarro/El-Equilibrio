extends PanelContainer

const PANEL_ART = preload("res://assets/ui/inventario/casilla_equipo_recortado.tres")

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	draw_texture_rect(PANEL_ART, Rect2(Vector2.ZERO, size), false)
