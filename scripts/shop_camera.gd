extends Camera2D
## Encuadra la imagen completa y se adapta al tamaño de ventana y del fondo.

@export_node_path("Sprite2D") var ruta_fondo := NodePath("../Ambientacion/Fondo")

func _ready() -> void:
	position_smoothing_enabled = false
	_ajustar()
	make_current()

func _process(_delta: float) -> void:
	_ajustar()

func _ajustar() -> void:
	var fondo := get_node_or_null(ruta_fondo) as Sprite2D
	if fondo == null or fondo.texture == null:
		return
	var local := fondo.get_rect()
	var limites := Rect2(fondo.to_global(local.position), Vector2.ZERO)
	for punto in [local.position + Vector2(local.size.x, 0), local.end, local.position + Vector2(0, local.size.y)]:
		limites = limites.expand(fondo.to_global(punto))
	if limites.size.x <= 0 or limites.size.y <= 0:
		return
	global_position = limites.get_center()
	var ventana := get_viewport_rect().size
	var ajuste := minf(ventana.x / limites.size.x, ventana.y / limites.size.y)
	zoom = Vector2.ONE * ajuste
