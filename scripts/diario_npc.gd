extends Node
## Memoria individual persistente: distinguir testimonio, conocimiento previo y rumor.
signal agresion_presenciada
signal cambiado
const CONTACTO = preload("res://scripts/contacto_combate.gd")
const SAVE = preload("res://scripts/game_save_database.gd")
const PERFIL = preload("res://scripts/perfil_diario_npc.gd")
@export var perfil: PERFIL
## Vacío usa el ID del NPC. Cada personaje colocado debe tener un ID distinto.
@export var id_propietario := ""
@export var recuerdos_iniciales: Array[String] = []
@export_range(30.0, 1500.0, 10.0) var radio_percepcion := 500.0
@export_range(10.0, 500.0, 10.0) var diferencia_altura_maxima := 160.0
@export_range(10, 500, 1) var maximo_registros := 100
@export_group("Diario actual — consultar en Remoto")
## Datos de ejecución. Guardados por ID, separados de la ficha compartida.
@export var registros: Array[Dictionary] = []
var _conocimientos: Dictionary = {}
var _gestor: Node
var _dueno: Node2D
var _memoria_social: Dictionary = {"reloj": 0.0, "temas": {}, "encuentros": {}, "visitas": {}}

func _ready() -> void:
	_dueno = get_parent() as Node2D
	add_to_group("diarios_npc")
	if id_propietario.is_empty():
		id_propietario = str(_dueno.id_personaje) if _dueno.has_method("rol_social") else str(_dueno.get_path())
	var guardado := SAVE.load_progress(_seccion())
	_conocimientos = guardado.get("conocimientos", {}).duplicate(true)
	registros.assign(guardado.get("registros", []))
	_memoria_social.merge(guardado.get("vida_social", {}), true)
	for hecho in recuerdos_iniciales:
		registrar(hecho, "inicial", id_propietario)

func configurar(gestor: Node, iniciales: Array = []) -> void:
	if is_instance_valid(_gestor) and _gestor.is_connected("hecho_ocurrido", _al_ocurrir_hecho):
		_gestor.disconnect("hecho_ocurrido", _al_ocurrir_hecho)
	_gestor = gestor
	if is_instance_valid(_gestor) and not _gestor.is_connected("hecho_ocurrido", _al_ocurrir_hecho):
		_gestor.connect("hecho_ocurrido", _al_ocurrir_hecho)
	for hecho in iniciales:
		registrar(str(hecho), "inicial", id_propietario)

func conoce(hecho: String) -> bool:
	return _conocimientos.has(hecho)

func obtener_recuerdo(hecho: String) -> Dictionary:
	return _conocimientos.get(hecho, {}).duplicate(true)

func registrar(hecho: String, tipo: String = "visto", fuente: String = "", descripcion_propia: String = "") -> bool:
	if hecho.is_empty() or tipo not in ["visto", "oido", "inicial"]:
		return false
	var anterior := obtener_recuerdo(hecho)
	# Un rumor no borra un testimonio; conocerlo evita bucles de chismes.
	if not anterior.is_empty() and (str(anterior.get("tipo", "")) == "visto" or tipo != "visto"):
		return false
	var entrada := {"hecho": hecho, "tipo": tipo, "fuente": fuente, "descripcion": descripcion_propia if not descripcion_propia.is_empty() else (str(perfil.descripciones.get(hecho, hecho)) if perfil != null else hecho), "momento": int(Time.get_unix_time_from_system())}
	var conocimientos := _conocimientos.duplicate(true)
	conocimientos[hecho] = entrada
	var historial: Array[Dictionary] = registros.duplicate(true)
	historial.append(entrada)
	while historial.size() > maximo_registros:
		historial.pop_front()
	if not SAVE.guardar_secciones({_seccion(): {"conocimientos": conocimientos, "registros": historial, "vida_social": _memoria_social}}):
		return false
	_conocimientos = conocimientos
	registros = historial
	cambiado.emit()
	return true

func contar_a(otro: Node, hecho: String) -> bool:
	if not conoce(hecho) or not is_instance_valid(otro) or otro == self:
		return false
	if perfil != null and hecho in perfil.hechos_privados:
		return false
	return otro.registrar(hecho, "oido", id_propietario)

func puede_presenciar(origen: Node2D) -> bool:
	if not is_instance_valid(_dueno) or not is_instance_valid(origen) or not _dueno.is_visible_in_tree() or _dueno.is_queued_for_deletion():
		return false
	if _dueno.get("defeated") == true:
		return false
	var ancestro: Node = _dueno
	while ancestro != null:
		if ancestro.process_mode == Node.PROCESS_MODE_DISABLED:
			return false
		ancestro = ancestro.get_parent()
	if origen == _dueno:
		return true
	if _dueno.global_position.distance_to(origen.global_position) > radio_percepcion or absf(_dueno.global_position.y - origen.global_position.y) > diferencia_altura_maxima:
		return false
	return CONTACTO.linea_libre(_dueno, origen)

func _al_ocurrir_hecho(hecho: String, origen: Node2D) -> void:
	if puede_presenciar(origen):
		var tipo := "oido" if hecho in ["guardian_request", "fruit_choice_resolved", "fruit_refused"] and origen != _dueno else "visto"
		registrar(hecho, tipo, str(origen.name))

func _seccion() -> String:
	return "diario_npc_" + id_propietario

func presenciar_agresion(victima: Node2D) -> void:
	if puede_presenciar(victima):
		registrar("agresion_nahui", "visto", "Nahui")
		agresion_presenciada.emit()

func avanzar_reloj_social(delta: float) -> void:
	_memoria_social["reloj"] = float(_memoria_social.get("reloj", 0.0)) + maxf(0.0, delta)

func puede_tratar_tema(tema: String, pareja: String, descanso: float, descanso_pareja: float) -> bool:
	var reloj := float(_memoria_social.reloj)
	return reloj - float(_memoria_social.temas.get(tema, -100000.0)) >= descanso and reloj - float(_memoria_social.encuentros.get(tema + "|" + pareja, -100000.0)) >= descanso_pareja

func anotar_tema(tema: String, pareja: String) -> bool:
	var copia := _memoria_social.duplicate(true)
	copia.temas[tema] = float(copia.reloj)
	copia.encuentros[tema + "|" + pareja] = float(copia.reloj)
	return _guardar_memoria_social(copia)

func visita_reciente(lugar: String, descanso: float) -> bool:
	return float(_memoria_social.reloj) - float(_memoria_social.visitas.get(lugar, -100000.0)) < descanso

func conoce_lugar(lugar: String) -> bool:
	return _memoria_social.visitas.has(lugar)

func anotar_visita(lugar: String) -> bool:
	var copia := _memoria_social.duplicate(true)
	copia.visitas[lugar] = float(copia.reloj)
	return _guardar_memoria_social(copia)

func _guardar_memoria_social(datos: Dictionary) -> bool:
	if not SAVE.guardar_secciones({_seccion(): {"conocimientos": _conocimientos, "registros": registros, "vida_social": datos}}):
		return false
	_memoria_social = datos
	return true

func nombre_seccion_guardado() -> String:
	return _seccion()

func estado_con_registro(hecho: String, descripcion: String) -> Dictionary:
	var entrada := {"hecho": hecho, "tipo": "visto", "fuente": "Nahui", "descripcion": descripcion, "momento": int(Time.get_unix_time_from_system())}
	var conocimientos := _conocimientos.duplicate(true)
	conocimientos[hecho] = entrada
	var historial := registros.duplicate(true)
	historial.append(entrada)
	while historial.size() > maximo_registros:
		historial.pop_front()
	return {"conocimientos": conocimientos, "registros": historial, "vida_social": _memoria_social.duplicate(true)}

func adoptar_estado(datos: Dictionary) -> void:
	_conocimientos = datos.conocimientos.duplicate(true)
	registros.assign(datos.registros)
	_memoria_social = datos.vida_social.duplicate(true)
	cambiado.emit()
