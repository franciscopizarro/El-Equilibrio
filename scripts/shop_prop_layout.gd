@tool
extends Node2D
## Cambiá Tamaño relativo; la imagen y su colisión se ajustan juntas.
## Position coloca la esquina inferior izquierda del objeto sobre el suelo.

@export_range(0.05, 1.0, 0.01) var tamano_relativo := 0.2:
	set(value):
		var anterior := tamano_relativo
		tamano_relativo = value
		var imagen := get_node_or_null("Imagen") as Sprite2D
		if is_inside_tree() and imagen != null and anterior > 0.0:
			imagen.scale *= value / anterior
		_actualizar()
@export var region_imagen := Rect2(890, 400, 782, 480):
	set(value):
		region_imagen = value
		_actualizar()
@export var apoyo_desde_arriba := 464.0:
	set(value):
		apoyo_desde_arriba = value
		_actualizar()
@export var cuerpo_en_imagen := Rect2(18, 180, 750, 280):
	set(value):
		cuerpo_en_imagen = value
		_actualizar()

func _ready() -> void:
	_actualizar()

var _ultima_transformacion := Transform2D.IDENTITY

func _process(_delta: float) -> void:
	var imagen := get_node_or_null("Imagen") as Sprite2D
	if imagen != null and imagen.transform != _ultima_transformacion:
		_actualizar()

func _actualizar() -> void:
	if not is_inside_tree():
		return
	var imagen := get_node_or_null("Imagen") as Sprite2D
	var colision := get_node_or_null("Cuerpo/Colision") as CollisionShape2D
	if imagen == null or colision == null:
		return
	imagen.region_enabled = true
	imagen.region_rect = region_imagen
	# Respeta Position y Scale guardados en el editor, incluso al iniciar la escena.
	_ultima_transformacion = imagen.transform
	# Cada instancia tiene su forma propia; el cuerpo físico conserva escala 1.
	var forma := RectangleShape2D.new()
	forma.size = cuerpo_en_imagen.size * imagen.scale.abs()
	colision.shape = forma
	var origen := imagen.get_rect().position
	colision.position = imagen.transform * (origen + cuerpo_en_imagen.get_center())
	colision.rotation = imagen.rotation
