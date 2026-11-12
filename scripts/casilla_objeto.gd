extends Control
## Plantilla visual compartida; cada pantalla decide qué acción ejecutar.
signal activada(referencia: String)

@export var mostrar_nombre := false
@export var mostrar_cantidad_unitaria := false
var _referencia := ""

func _ready() -> void:
	$Equipar.pressed.connect(_activar)

func mostrar(datos: Dictionary, ayuda: String = "", seleccionada: bool = false) -> void:
	_referencia = str(datos.get("instance_id", ""))
	if _referencia.is_empty():
		_referencia = str(datos.get("id", ""))
	$Icono.texture = datos.get("icon") as Texture2D
	$Nombre.visible = mostrar_nombre
	$Nombre.text = str(datos.get("name", ""))
	var cantidad := int(datos.get("quantity", 0))
	$Cantidad.text = ("×%d" % cantidad) if cantidad > 1 or (mostrar_cantidad_unitaria and cantidad == 1) else ""
	$Marco.modulate = Color(1.4, 1.25, 0.85) if seleccionada else Color.WHITE
	$Equipar.tooltip_text = ayuda
	$Equipar.disabled = datos.is_empty()

func _activar() -> void:
	activada.emit(_referencia)
