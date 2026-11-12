extends Node
## Decide a partir del Diario; enemy.gd conserva movimiento físico y ataques.
const PERFIL = preload("res://scripts/perfil_reacciones_npc.gd")
const SAVE = preload("res://scripts/game_save_database.gd")
## Activar para usar este Perfil en lugar del de la ficha del personaje.
@export var usar_perfil_de_esta_instancia := false
@export var perfil: PERFIL
@export_group("Estado actual — consultar en Remoto")
@export var decisiones: Dictionary = {}
@export var venganza_pendiente := false
@export var motivo := ""
@export var tiempo_restante := 0.0
var _dueno: Node
var _diario: Node
var _lista := false
var _recibiendo_golpe := false
var hechos_reparados: Dictionary = {}
var _aviso_mostrado := false
var _tiempo_aviso := 0.0
@onready var intencion: Label = $Intencion
var _intervalo_guardado := 0.0
var _azar := RandomNumberGenerator.new()

func _ready() -> void:
	_dueno = get_parent()
	_diario = _dueno.get_node_or_null("Diario")
	_azar.randomize()
	var datos := SAVE.load_progress(_seccion())
	decisiones = datos.get("decisiones", {}).duplicate(true)
	hechos_reparados = datos.get("hechos_reparados", {}).duplicate(true)
	venganza_pendiente = bool(datos.get("venganza_pendiente", false))
	motivo = str(datos.get("motivo", ""))
	tiempo_restante = maxf(0.0, float(datos.get("tiempo_restante", 0.0)))

func configurar(personalidad: Resource = null) -> void:
	if personalidad != null and not usar_perfil_de_esta_instancia:
		perfil = personalidad
	_lista = true
	if is_instance_valid(_diario) and not _diario.cambiado.is_connected(_evaluar_memoria):
		_diario.cambiado.connect(_evaluar_memoria)
	if is_instance_valid(_diario) and not _diario.agresion_presenciada.is_connected(_al_presenciar_nueva_agresion):
		_diario.agresion_presenciada.connect(_al_presenciar_nueva_agresion)
	_evaluar_memoria()

func _seccion() -> String:
	return "personalidad_npc_" + str(get_parent().id_personaje)

func _estado() -> Dictionary:
	return {"hechos_reparados": hechos_reparados.duplicate(true), "decisiones": decisiones.duplicate(true), "venganza_pendiente": venganza_pendiente, "motivo": motivo, "tiempo_restante": tiempo_restante}

func _guardar() -> bool:
	return SAVE.guardar_secciones({_seccion(): _estado()})

func _vida_suficiente() -> bool:
	return _dueno.health / maxf(1.0, _dueno.vida_maxima) >= perfil.proporcion_vida_minima

func _evaluar_memoria() -> void:
	if _recibiendo_golpe or not _lista or perfil == null or not is_instance_valid(_diario) or _dueno.defeated or _dueno.es_guardiana or _dueno.es_minijefe:
		return
	for hecho in perfil.hechos_desencadenantes:
		if hechos_reparados.has(hecho):
			continue
		var recuerdo: Dictionary = _diario.obtener_recuerdo(hecho)
		if recuerdo.is_empty():
			continue
		var tipo := str(recuerdo.get("tipo", ""))
		var anterior: Dictionary = decisiones.get(hecho, {})
		if not anterior.is_empty() and (str(anterior.get("tipo", "")) == "visto" or tipo != "visto"):
			continue
		if perfil.exigir_testimonio_directo and tipo != "visto":
			continue
		var accion := perfil.al_presenciar if tipo == "visto" else perfil.al_enterarse
		if accion == "Decidir":
			accion = "Vengarse" if _azar.randf() < perfil.probabilidad_venganza else "Apartarse"
		if accion in ["Vengarse", "Defender"] and not _vida_suficiente():
			accion = "Apartarse"
		_aplicar_decision(hecho, tipo, accion)

func _aplicar_decision(hecho: String, tipo: String, accion: String) -> bool:
	var anterior := _estado()
	decisiones[hecho] = {"tipo": tipo, "accion": accion}
	if accion == "Vengarse" and not _dueno.es_hostil:
		venganza_pendiente = true
		motivo = hecho
		tiempo_restante = perfil.demora_venganza
	if accion != "Vengarse" and motivo == hecho:
		venganza_pendiente = false
		tiempo_restante = 0.0
	var confirmado := _activar_hostilidad() if accion == "Defender" else _guardar()
	if not confirmado:
		decisiones = anterior.decisiones
		venganza_pendiente = anterior.venganza_pendiente
		motivo = anterior.motivo
		tiempo_restante = anterior.tiempo_restante
		return false
	if not venganza_pendiente:
		_ocultar_aviso()
	return true

func _activar_hostilidad() -> bool:
	var afinidades := SAVE.load_progress("npc_affinity")
	afinidades[str(_dueno.id_personaje)] = "hostil"
	var estado := _estado()
	estado["venganza_pendiente"] = false
	estado["tiempo_restante"] = 0.0
	if not SAVE.guardar_secciones({_seccion(): estado, "npc_affinity": afinidades}):
		return false
	venganza_pendiente = false
	tiempo_restante = 0.0
	_ocultar_aviso()
	_dueno.set_hostile(true, false)
	return true

func _physics_process(delta: float) -> void:
	avanzar(delta)

func avanzar(delta: float) -> void:
	if not _lista or perfil == null or not venganza_pendiente or delta <= 0.0 or get_tree().paused or _dueno.defeated or not _dueno.is_visible_in_tree():
		return
	if _dueno.es_hostil:
		_ocultar_aviso()
		venganza_pendiente = false
		_guardar()
		return
	if not _vida_suficiente():
		_aplicar_decision(motivo, str(decisiones.get(motivo, {}).get("tipo", "oido")), "Apartarse")
		return
	var jugador: Node2D = _dueno.obtener_jugador_contexto()
	if not is_instance_valid(jugador) or jugador.dead or _dueno.global_position.distance_to(jugador.global_position) > perfil.distancia_activacion or not _diario.puede_presenciar(jugador):
		_ocultar_aviso()
		return
	if not _aviso_mostrado:
		_aviso_mostrado = true
		_tiempo_aviso = perfil.tiempo_minimo_aviso
		if is_instance_valid(_dueno.vida_social):
			_dueno.vida_social.cancelar()
		intencion.text = perfil.aviso_venganza
		intencion.show()
		return
	_tiempo_aviso = maxf(0.0, _tiempo_aviso - delta)
	tiempo_restante = maxf(0.0, tiempo_restante - delta)
	_intervalo_guardado += delta
	if tiempo_restante <= 0.0 and _tiempo_aviso <= 0.0:
		_activar_hostilidad()
	elif _intervalo_guardado >= 1.0:
		_intervalo_guardado = 0.0
		_guardar()

func recibir_golpe() -> void:
	# La respuesta de la víctima tiene prioridad sobre su decisión anterior de un rumor.
	hechos_reparados.erase("agresion_nahui")
	_recibiendo_golpe = true
	get_tree().call_group("diarios_npc", "presenciar_agresion", _dueno)
	_recibiendo_golpe = false
	if perfil == null or _dueno.es_minijefe or _dueno.es_guardiana:
		_dueno.set_hostile(true)
		return
	_aplicar_decision("agresion_nahui", "visto", perfil.al_recibir_golpe)

func debe_apartarse() -> bool:
	if perfil == null:
		return false
	for dato in decisiones.values():
		if str(dato.get("accion", "")) == "Apartarse":
			return true
	return false

func persecucion_segura(direccion: float) -> bool:
	if perfil == null:
		return true
	if absf(_dueno.global_position.x - _dueno.origin_x) >= perfil.limite_persecucion and direccion * (_dueno.global_position.x - _dueno.origin_x) > 0.0:
		return false
	var social: Node = _dueno.get_node_or_null("VidaSocial")
	return not perfil.evitar_precipicios or social == null or social.camino_seguro(direccion)

func _exit_tree() -> void:
	if _lista and venganza_pendiente and is_instance_valid(_dueno):
		_guardar()

func _ocultar_aviso() -> void:
	_aviso_mostrado = false
	_tiempo_aviso = 0.0
	if is_instance_valid(intencion):
		intencion.hide()

func _al_presenciar_nueva_agresion() -> void:
	if _recibiendo_golpe or not hechos_reparados.has("agresion_nahui"):
		return
	hechos_reparados.erase("agresion_nahui")
	decisiones.erase("agresion_nahui")
	_evaluar_memoria()

func puede_reconciliar() -> bool:
	if perfil == null or not perfil.aceptar_compensacion or _dueno.defeated or _dueno.es_minijefe or _dueno.es_guardiana or _dueno.hostilidad_narrativa or _dueno.consultar_bandera_social("world_corrupted") or not _dueno.is_visible_in_tree():
		return false
	for dato in decisiones.values():
		if str(dato.get("accion", "")) in ["Defender", "Vengarse", "Apartarse"]:
			return true
	return false

func reconciliar(jugador: Node2D) -> String:
	if not puede_reconciliar() or not is_instance_valid(jugador) or jugador.dead:
		return "Este personaje no acepta un acuerdo."
	if jugador.global_position.distance_to(_dueno.global_position) > perfil.distancia_acuerdo or not preload("res://scripts/contacto_combate.gd").linea_libre(_dueno, jugador):
		return "Acercate al personaje para ofrecer la compensación."
	var costo := maxi(0, perfil.costo_compensacion)
	if jugador.gold < costo:
		return "No tenés oro suficiente. Necesitás %d monedas." % costo
	var estado := _estado()
	estado["venganza_pendiente"] = false
	estado["tiempo_restante"] = 0.0
	estado["motivo"] = "compensacion"
	for hecho in estado.decisiones:
		estado.hechos_reparados[hecho] = true
		estado.decisiones[hecho]["accion"] = "Reconciliado"
	var secciones: Dictionary = jugador.obtener_secciones_guardables()
	secciones.player["gold"] = jugador.gold - costo
	secciones[_seccion()] = estado
	var afinidades := SAVE.load_progress("npc_affinity")
	afinidades[str(_dueno.id_personaje)] = "neutral"
	secciones["npc_affinity"] = afinidades
	var memoria: Dictionary = _diario.estado_con_registro("compensacion_nahui", "Nahui pagó %d monedas de compensación; acepté el acuerdo sin olvidar lo ocurrido." % costo)
	secciones[_diario.nombre_seccion_guardado()] = memoria
	if not SAVE.guardar_secciones(secciones):
		return "No se pudo guardar el acuerdo. No se cobró la compensación."
	decisiones = estado.decisiones
	hechos_reparados = estado.hechos_reparados
	venganza_pendiente = false
	tiempo_restante = 0.0
	motivo = "compensacion"
	_ocultar_aviso()
	_dueno.set_hostile(false, false)
	_diario.adoptar_estado(memoria)
	jugador.gold -= costo
	jugador.gold_changed.emit(jugador.gold)
	jugador.resources_changed.emit()
	return ""
