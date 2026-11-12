extends CanvasLayer
signal abierta
signal cerrada
var _jugador: Node2D
var _npc: Node
var _pausa_anterior := false
var _confirmando := false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Panel/Contenido/Pagar.pressed.connect(_pagar)
	$Panel/Contenido/Cancelar.pressed.connect(cerrar)
	hide()
func abrir(jugador: Node2D, npc: Node) -> void:
	if visible or get_tree().paused or not is_instance_valid(npc) or not npc.puede_ofrecer_compensacion() or jugador.dead:
		return
	_jugador = jugador
	_npc = npc
	_pausa_anterior = get_tree().paused
	var costo: int = npc.personalidad.perfil.costo_compensacion
	$Panel/Contenido/Titulo.text = TranslationServer.translate(npc.nombre_visible)
	$Panel/Contenido/Descripcion.text = "Ofrecer %d monedas para reparar la relación. El personaje recordará lo ocurrido, pero dejará de buscar venganza por esos hechos." % costo
	$Panel/Contenido/Pagar.text = "PAGAR %d MONEDAS" % costo
	$Panel/Contenido/Aviso.text = ""
	get_tree().paused = true
	show()
	abierta.emit()
func _pagar() -> void:
	if _confirmando or not visible or not is_instance_valid(_npc) or not is_instance_valid(_jugador):
		return
	_confirmando = true
	var error: String = _npc.personalidad.reconciliar(_jugador)
	_confirmando = false
	if error.is_empty():
		cerrar()
	else:
		$Panel/Contenido/Aviso.text = error
func cerrar() -> void:
	if not visible:
		return
	hide()
	_npc = null
	get_tree().paused = _pausa_anterior
	cerrada.emit()
func _unhandled_key_input(evento: InputEvent) -> void:
	if visible and evento.is_action_pressed("ui_cancel"):
		cerrar()
		get_viewport().set_input_as_handled()
