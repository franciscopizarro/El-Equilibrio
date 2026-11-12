extends Node
## Curación propia de Nahui. La ficha define el balance; el inventario conserva las cargas.
signal changed
signal uso_rechazado(mensaje: String)

const FICHA = preload("res://scripts/ficha_pocion_curacion.gd")
const SAVE = preload("res://scripts/game_save_database.gd")
@export var ficha_curacion: Resource = preload("res://data/items/pocion_curacion.tres")
@export var accion_curar: StringName = &"curar"

## Maná reutiliza el mismo consumo, persistencia y control de cargas.
@export_enum("vida", "mana") var recurso_recuperado := "vida"
@export var seccion_guardado := "curacion"

var _personaje: Node
var _inventario: InventoryComponent
var tiempo_restante := 0.0
var _porcentaje_por_segundo := 0.0

func _ready() -> void:
	_personaje = get_parent()
	_inventario = _personaje.get_node("Inventario") as InventoryComponent
	_inventario.changed.connect(_avisar_cambio)
	_personaje.connect("murio", _al_morir)
	var estado := SAVE.load_progress(seccion_guardado)
	tiempo_restante = clampf(float(estado.get("tiempo_restante", 0.0)), 0.0, ficha_curacion.duracion_segundos)
	_porcentaje_por_segundo = maxf(0.0, float(estado.get("porcentaje_por_segundo", ficha_curacion.obtener_porcentaje())))

func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(accion_curar) and not evento.is_echo():
		usar()
		get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	avanzar(delta)

func _avisar_cambio() -> void:
	changed.emit()

func _elegir_frasco() -> Dictionary:
	var elegido: Dictionary = {}
	for entrada in _inventario.get_inventory_entries():
		if str(entrada.get("id", "")) != str(ficha_curacion.id):
			continue
		var cargas := int(entrada.get("cargas_restantes", ficha_curacion.cargas_por_frasco))
		if cargas > 0 and (elegido.is_empty() or cargas < int(elegido.get("cargas_restantes", ficha_curacion.cargas_por_frasco))):
			elegido = entrada
	return elegido

func usar() -> bool:
	if not is_instance_valid(_personaje) or not is_instance_valid(_inventario) or bool(_personaje.dead) or get_tree().paused:
		return false
	if tiempo_restante > 0.0:
		uso_rechazado.emit("La recuperación ya está en curso.")
		return false
	if float(_personaje.get(_propiedad_actual())) >= float(_personaje.get(_propiedad_maxima())):
		uso_rechazado.emit("Ya tenés %s al máximo." % ("el maná" if recurso_recuperado == "mana" else "la vida"))
		return false
	var frasco := _elegir_frasco()
	if frasco.is_empty():
		uso_rechazado.emit("No quedan pociones de %s." % ("maná" if recurso_recuperado == "mana" else "curación"))
		return false
	var candidato := _inventario.copiar_almacen()
	var uid := str(frasco.instance_id)
	var cargas := int(frasco.get("cargas_restantes", ficha_curacion.cargas_por_frasco)) - 1
	if cargas <= 0:
		candidato.retirar(uid)
	else:
		for pieza in candidato.piezas:
			if str(pieza.get("instance_id", "")) == uid:
				pieza["cargas_restantes"] = cargas
	if candidato.entradas().size() > InventoryComponent.CAPACITY:
		uso_rechazado.emit("Necesitás una casilla libre para separar el frasco abierto de la pila.")
		return false
	var nuevo_estado := {"tiempo_restante": ficha_curacion.duracion_segundos, "porcentaje_por_segundo": ficha_curacion.obtener_porcentaje()}
	var secciones: Dictionary = _personaje.obtener_secciones_guardables()
	secciones.merge(_inventario.secciones_guardado(candidato), true)
	secciones[seccion_guardado] = nuevo_estado
	if not SAVE.guardar_secciones(secciones):
		uso_rechazado.emit("No se pudo guardar el uso de la poción. Intentá nuevamente.")
		return false
	_inventario.adoptar_almacen(candidato)
	tiempo_restante = ficha_curacion.duracion_segundos
	_porcentaje_por_segundo = ficha_curacion.obtener_porcentaje()
	_inventario.changed.emit()
	return true

func avanzar(delta: float) -> void:
	if tiempo_restante <= 0.0 or delta <= 0.0 or not is_instance_valid(_personaje) or bool(_personaje.dead) or get_tree().paused:
		return
	var paso := minf(delta, tiempo_restante)
	var anterior := float(_personaje.get(_propiedad_actual()))
	var recuperado := float(_personaje.get(_propiedad_maxima())) * _porcentaje_por_segundo * 0.01 * paso
	_personaje.set(_propiedad_actual(), minf(float(_personaje.get(_propiedad_maxima())), anterior + recuperado))
	tiempo_restante = maxf(0.0, tiempo_restante - paso)
	if not is_equal_approx(anterior, float(_personaje.get(_propiedad_actual()))):
		_personaje.hud_state_changed.emit()
	if tiempo_restante <= 0.0:
		changed.emit()
		_personaje._save_player_state()

func obtener_estado() -> Dictionary:
	return {"tiempo_restante": tiempo_restante, "porcentaje_por_segundo": _porcentaje_por_segundo}

func obtener_resumen() -> Dictionary:
	var elegido := _elegir_frasco()
	var cantidad := 0
	for entrada in _inventario.get_inventory_entries():
		if str(entrada.get("id", "")) == str(ficha_curacion.id) and int(entrada.get("cargas_restantes", 0)) > 0:
			cantidad += int(entrada.get("quantity", 1))
	var cargas := int(elegido.get("cargas_restantes", 0))
	var icono: Texture2D = elegido.get("icon") as Texture2D
	if icono == null and not ficha_curacion.texturas_cargas.is_empty():
		icono = ficha_curacion.texturas_cargas.back()
	return {"cantidad": cantidad, "cargas": cargas, "maximas": ficha_curacion.cargas_por_frasco, "icono": icono, "activa": tiempo_restante > 0.0}

func _al_morir() -> void:
	if tiempo_restante > 0.0:
		tiempo_restante = 0.0
		changed.emit()
		_personaje._save_player_state()

func _propiedad_actual() -> StringName:
	return &"mana" if recurso_recuperado == "mana" else &"health"

func _propiedad_maxima() -> StringName:
	return &"mana_maximo" if recurso_recuperado == "mana" else &"vida_maxima"
