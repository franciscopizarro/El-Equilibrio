extends PanelContainer
## Lectura pasiva: no usa el controlador de diálogo, no pausa y no captura entradas.
@export_range(50.0, 1500.0, 10.0) var radio_escucha := 450.0
@export_range(1, 4, 1) var lineas_visibles := 2
@export_range(0.05, 1.0, 0.05) var intervalo_actualizacion := 0.2
var _personaje: Node2D
var _fuente: Node
var _espera := 0.0
var _ultimo_texto := ""
@onready var participantes: Label = $Contenido/Participantes
@onready var conversacion: RichTextLabel = $Contenido/Conversacion

func _ready() -> void:
	# Visible al abrir la escena para diseñar el cuadro; se oculta en ejecución.
	hide()

func enlazar(personaje: Node2D) -> void:
	_personaje = personaje
	_fuente = null
	refrescar()

func _process(delta: float) -> void:
	if get_tree().paused or not is_instance_valid(_personaje) or _personaje.get("dead") == true:
		_ocultar()
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = intervalo_actualizacion
		refrescar()

func _datos_cercanos(fuente: Node) -> Dictionary:
	if not is_instance_valid(fuente) or not fuente.can_process():
		return {}
	var datos: Dictionary = fuente.obtener_conversacion_ambiental()
	if datos.is_empty() or _personaje.global_position.distance_to(datos.posicion) > radio_escucha:
		return {}
	return datos

func refrescar() -> void:
	if not is_instance_valid(_personaje) or _personaje.get("dead") == true or get_tree().paused:
		_ocultar()
		return
	# Conserva la charla que se está leyendo mientras siga cerca.
	var datos := _datos_cercanos(_fuente)
	if datos.is_empty():
		_fuente = null
		var distancia := INF
		for fuente in get_tree().get_nodes_in_group("vida_social_npc"):
			var candidata := _datos_cercanos(fuente)
			if candidata.is_empty():
				continue
			var separacion: float = _personaje.global_position.distance_to(candidata.posicion)
			if separacion < distancia:
				distancia = separacion
				_fuente = fuente
				datos = candidata
	if datos.is_empty():
		_ocultar()
		return
	var fragmentos := PackedStringArray()
	var lineas: Array = datos.lineas
	for indice in range(maxi(0, lineas.size() - lineas_visibles), lineas.size()):
		var linea: Dictionary = lineas[indice]
		fragmentos.append("%s: %s" % [linea.nombre, linea.texto])
	var texto := "\n\n".join(fragmentos)
	participantes.text = str(datos.participantes)
	if texto != _ultimo_texto:
		conversacion.text = texto
		_ultimo_texto = texto
	show()

func _ocultar() -> void:
	hide()
	_fuente = null
	_ultimo_texto = ""
	if is_instance_valid(conversacion):
		conversacion.text = ""
