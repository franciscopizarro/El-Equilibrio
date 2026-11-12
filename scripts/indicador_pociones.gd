extends Control
## La posición, iconos y etiquetas se editan en indicador_pociones.tscn.
var _personaje: Node
var _curacion: Node
var _mana: Node

func _ready() -> void:
	$Curacion.pressed.connect(_usar_curacion)
	$Mana.pressed.connect(_usar_mana)

func enlazar(personaje: Node) -> void:
	if is_instance_valid(_curacion) and _curacion.is_connected("changed", refrescar):
		_curacion.disconnect("changed", refrescar)
	if is_instance_valid(_mana) and _mana.is_connected("changed", refrescar):
		_mana.disconnect("changed", refrescar)
	_personaje = personaje
	_curacion = personaje.get_node_or_null("Curacion") if is_instance_valid(personaje) else null
	if is_instance_valid(_curacion):
		_curacion.connect("changed", refrescar)
	_mana = personaje.get_node_or_null("RecuperacionMana") if is_instance_valid(personaje) else null
	if is_instance_valid(_mana):
		_mana.connect("changed", refrescar)
	refrescar()

func refrescar() -> void:
	if not is_instance_valid(_curacion):
		return
	var datos: Dictionary = _curacion.obtener_resumen()
	$Curacion/Icono.texture = datos.get("icono") as Texture2D
	$Curacion/Cantidad.text = "Pociones x%d" % int(datos.get("cantidad", 0))
	$Curacion/Tecla.text = "F"
	$Estado.text = "Curando…" if bool(datos.get("activa", false)) else ""
	$Curacion.tooltip_text = "F · Recupera %.0f %% de vida máxima por segundo durante %.0f s." % [_curacion.ficha_curacion.porcentaje_vida_por_segundo, _curacion.ficha_curacion.duracion_segundos]
	if is_instance_valid(_mana):
		var datos_mana: Dictionary = _mana.obtener_resumen()
		$Mana/Icono.texture = datos_mana.get("icono") as Texture2D
		$Mana/Cantidad.text = "Pociones x%d" % int(datos_mana.get("cantidad", 0))
		$Mana/Estado.text = "Recuperando…" if bool(datos_mana.get("activa", false)) else ""
		$Mana.tooltip_text = "G · Añade %.0f %% de maná máximo por segundo durante %.0f s." % [_mana.ficha_curacion.obtener_porcentaje(), _mana.ficha_curacion.duracion_segundos]

func _usar_curacion() -> void:
	if is_instance_valid(_curacion):
		_curacion.usar()

func _usar_mana() -> void:
	if is_instance_valid(_mana):
		_mana.usar()
