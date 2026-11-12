extends Node
## Solo decide movimiento neutral y conversaciones; el cuerpo y combate siguen en enemy.gd.
const PERFIL = preload("res://scripts/perfil_vida_social.gd")
const TEMA = preload("res://scripts/conversacion_ambiental.gd")
enum Estado { ESPERA, PASEO, OBSERVACION, CONVERSACION }
@export var perfil: PERFIL
var estado := Estado.ESPERA
var _personaje: CharacterBody2D
var _origen := Vector2.ZERO
var _destino_x := 0.0
var _espera := 0.0
var _busqueda := 0.0
var _descanso := 0.0
var _tiempo_paseo := 0.0
var _interes: Marker2D
var _pareja: Node
var _tema: TEMA
var _ultima_conversacion: Resource
var _turno := 0
var _reloj_linea := 0.0
var _azar := RandomNumberGenerator.new()
var _en_precaucion := false
var _reloj_local := 0.0
var _puntos_bloqueados: Dictionary = {}
var _direccion_bloqueada := 0.0
var _ultima_x := 0.0
var _sin_avanzar := 0.0
@onready var movimiento: Node = get_parent().get_node_or_null("MovimientoAutonomo")
@onready var bocadillo: Label = $Bocadillo

func _ready() -> void:
	_personaje = get_parent() as CharacterBody2D
	_origen = _personaje.global_position
	_azar.randomize()
	_espera = _azar.randf_range(1.0, 4.0)
	_descanso = _azar.randf_range(15.0, 30.0)
	_ultima_x = _personaje.global_position.x
	add_to_group("vida_social_npc")

func habilitada() -> bool:
	return perfil != null and perfil.activo and is_instance_valid(_personaje) and _personaje.puede_socializar()

func obtener_velocidad(delta: float) -> float:
	if not habilitada():
		cancelar()
		return 0.0
	_reloj_local += delta
	if is_instance_valid(_personaje.diario):
		_personaje.diario.avanzar_reloj_social(delta)
	_descanso = maxf(0.0, _descanso - delta)
	var amenaza: Node2D = _personaje.agresor_conocido_cercano(_personaje.personalidad.perfil.distancia_precaucion if is_instance_valid(_personaje.personalidad) and _personaje.personalidad.perfil != null else 170.0)
	if is_instance_valid(amenaza):
		cancelar()
		_en_precaucion = true
		mostrar_linea("Prefiero mantener distancia de Nahui.")
		var direccion_huida := -1.0 if amenaza.global_position.x >= _personaje.global_position.x else 1.0
		_personaje.facing = int(direccion_huida)
		if absf(_personaje.global_position.x + direccion_huida * 35.0 - _origen.x) <= perfil.radio_paseo and camino_seguro(direccion_huida):
			return direccion_huida * perfil.velocidad_paseo
		return 0.0
	if _en_precaucion:
		_en_precaucion = false
		bocadillo.hide()
	if movimiento != null and movimiento.en_salto():
		return movimiento.continuar_salto(delta)
	if estado == Estado.CONVERSACION:
		_actualizar_conversacion(delta)
		return 0.0
	_busqueda -= delta
	if _busqueda <= 0.0 and _descanso <= 0.0 and not is_instance_valid(_interes) and _personaje.is_on_floor():
		_busqueda = perfil.intervalo_busqueda_conversacion * _azar.randf_range(0.8, 1.2)
		if _buscar_conversacion():
			return 0.0
	if estado == Estado.ESPERA or estado == Estado.OBSERVACION:
		_espera -= delta
		if _espera > 0.0:
			return 0.0
		bocadillo.hide()
		_elegir_destino()
	var distancia := _destino_x - _personaje.global_position.x
	_tiempo_paseo -= delta
	if absf(distancia) < 12.0 or _tiempo_paseo <= 0.0:
		_llegar()
		return 0.0
	var direccion := signf(distancia)
	_personaje.facing = int(direccion)
	var velocidad := direccion * minf(perfil.velocidad_paseo, absf(distancia) / maxf(delta, 0.001))
	if movimiento != null:
		velocidad = movimiento.resolver(velocidad, perfil, delta)
		if movimiento.bloqueado:
			_desviar_recorrido(direccion)
			return 0.0
	elif not camino_seguro(direccion):
		_desviar_recorrido(direccion)
		return 0.0
	if _personaje.is_on_floor() and absf(_personaje.global_position.x - _ultima_x) < 0.1:
		_sin_avanzar += delta
	else:
		_sin_avanzar = 0.0
	_ultima_x = _personaje.global_position.x
	if _sin_avanzar > 1.5:
		_desviar_recorrido(direccion)
		return 0.0
	return velocidad

func _desviar_recorrido(direccion: float) -> void:
	if is_instance_valid(_interes):
		_puntos_bloqueados[_interes.clave_interes()] = _reloj_local + perfil.reintento_destino_bloqueado
	_interes = null
	_direccion_bloqueada = direccion
	_sin_avanzar = 0.0
	bocadillo.hide()
	_elegir_destino()

func camino_seguro(direccion: float) -> bool:
	if not _personaje.is_on_floor():
		return false
	var espacio := _personaje.get_world_2d().direct_space_state
	var pies := _personaje.global_position
	var adelante := pies + Vector2(direccion * 35.0, 0.0)
	var pared := PhysicsRayQueryParameters2D.create(pies + Vector2(0, -30), adelante + Vector2(0, -30), 1)
	var suelo := PhysicsRayQueryParameters2D.create(adelante + Vector2(0, -24), adelante + Vector2(0, 55), 1)
	pared.exclude = [_personaje.get_rid()]
	suelo.exclude = [_personaje.get_rid()]
	return espacio.intersect_ray(pared).is_empty() and not espacio.intersect_ray(suelo).is_empty()

func _elegir_destino() -> void:
	estado = Estado.PASEO
	_interes = null
	var minimo := minf(perfil.longitud_minima_recorrido, perfil.radio_paseo)
	var actual := _personaje.global_position.x
	var izquierda := _origen.x - perfil.radio_paseo
	var derecha := _origen.x + perfil.radio_paseo
	_destino_x = izquierda if absf(actual - izquierda) > absf(actual - derecha) else derecha
	for intento in range(12):
		var candidato := _azar.randf_range(izquierda, derecha)
		if absf(candidato - actual) >= minimo and (_direccion_bloqueada == 0.0 or signf(candidato - actual) != _direccion_bloqueada):
			_destino_x = candidato
			break
	if _direccion_bloqueada != 0.0:
		_destino_x = izquierda if _direccion_bloqueada > 0.0 else derecha
		_direccion_bloqueada = 0.0
	elif _azar.randf() <= perfil.probabilidad_curiosear:
		var nuevos: Array[Marker2D] = []
		var conocidos: Array[Marker2D] = []
		for nodo in get_tree().get_nodes_in_group("puntos_interes_npc"):
			if not (nodo is Marker2D) or not nodo.is_visible_in_tree() or not nodo.can_process() or not nodo.disponible(_personaje.consultar_bandera_social):
				continue
			var clave: String = nodo.clave_interes()
			if float(_puntos_bloqueados.get(clave, 0.0)) > _reloj_local:
				continue
			if absf(nodo.global_position.x - _origen.x) > perfil.radio_paseo or absf(nodo.global_position.y - _personaje.global_position.y) > perfil.diferencia_altura_maxima or nodo.global_position.distance_to(_personaje.global_position) > nodo.radio_atraccion:
				continue
			if is_instance_valid(_personaje.diario):
				if _personaje.diario.visita_reciente(clave, perfil.descanso_visitas):
					continue
				if not _personaje.diario.conoce_lugar(clave):
					nuevos.append(nodo)
					continue
			conocidos.append(nodo)
		var candidatos: Array[Marker2D] = nuevos if not nuevos.is_empty() else conocidos
		var propios: Array[Marker2D] = []
		for punto in candidatos:
			if _personaje.rol_social() in punto.roles_preferidos:
				propios.append(punto)
		if not propios.is_empty() and _azar.randf() < perfil.preferencia_por_oficio:
			candidatos = propios
		if not candidatos.is_empty():
			_interes = candidatos[_azar.randi_range(0, candidatos.size() - 1)]
			_destino_x = _interes.global_position.x
	_tiempo_paseo = minf(perfil.duracion_maxima_recorrido, absf(_destino_x - actual) / maxf(1.0, perfil.velocidad_paseo) + 8.0)
	_sin_avanzar = 0.0
	_ultima_x = actual

func _llegar() -> void:
	bocadillo.hide()
	estado = Estado.ESPERA
	_espera = _azar.randf_range(perfil.pausa_minima, maxf(perfil.pausa_minima, perfil.pausa_maxima))
	if is_instance_valid(_interes) and absf(_personaje.global_position.x - _interes.global_position.x) < 25.0:
		estado = Estado.OBSERVACION
		_espera = maxf(_espera, 4.0)
		mostrar_linea(TranslationServer.translate(_interes.comentario))
		if is_instance_valid(_personaje.diario):
			_personaje.diario.anotar_visita(_interes.clave_interes())
			_personaje.diario.registrar("visita:" + _interes.clave_interes(), "visto", str(_interes.name), "Visitó %s. %s" % [_interes.name, _interes.comentario])
			if not _interes.hecho_observado.is_empty():
				_personaje.diario.registrar(_interes.hecho_observado, "visto", str(_interes.name))
	_interes = null

func _buscar_conversacion() -> bool:
	var cercano: Node
	var mejor_distancia := perfil.radio_busqueda
	for otro in get_tree().get_nodes_in_group("vida_social_npc"):
		if otro == self or not otro.habilitada() or not otro.can_process() or not otro._personaje.is_visible_in_tree():
			continue
		if otro._personaje.get_parent() != _personaje.get_parent() or otro.estado in [Estado.CONVERSACION, Estado.OBSERVACION] or is_instance_valid(otro._interes) or otro._descanso > 0.0 or not otro._personaje.is_on_floor():
			continue
		var posicion: Vector2 = otro._personaje.global_position
		var distancia := _personaje.global_position.distance_to(posicion)
		if distancia < mejor_distancia and absf(posicion.y - _personaje.global_position.y) <= minf(perfil.diferencia_altura_maxima, otro.perfil.diferencia_altura_maxima):
			var encuentro_x := (posicion.x + _personaje.global_position.x) * 0.5
			if absf(encuentro_x - _origen.x) > perfil.radio_paseo or absf(encuentro_x - otro._origen.x) > otro.perfil.radio_paseo:
				continue
			if elegir_tema(otro) == null:
				continue
			cercano = otro
			mejor_distancia = distancia
	if not is_instance_valid(cercano):
		return false
	if mejor_distancia <= minf(perfil.distancia_conversacion, cercano.perfil.distancia_conversacion):
		return iniciar_conversacion(cercano)
	bocadillo.hide()
	estado = Estado.PASEO
	_interes = null
	_destino_x = clampf((_personaje.global_position.x + cercano._personaje.global_position.x) * 0.5, _origen.x - perfil.radio_paseo, _origen.x + perfil.radio_paseo)
	_tiempo_paseo = absf(_destino_x - _personaje.global_position.x) / maxf(1.0, perfil.velocidad_paseo) + 8.0
	return false

func elegir_tema(otro: Node) -> TEMA:
	var opciones: Array[TEMA] = []
	var prioridad := -1
	for tema in perfil.conversaciones:
		if tema == null or not tema.admite(_personaje.rol_social(), otro._personaje.rol_social(), _personaje.conoce_hecho_social):
			continue
		var clave := _clave_tema(tema)
		if is_instance_valid(_personaje.diario) and not _personaje.diario.puede_tratar_tema(clave, otro._personaje.id_personaje, perfil.descanso_mismo_tema, perfil.descanso_misma_persona_tema):
			continue
		if is_instance_valid(otro._personaje.diario) and not otro._personaje.diario.puede_tratar_tema(clave, _personaje.id_personaje, otro.perfil.descanso_mismo_tema, otro.perfil.descanso_misma_persona_tema):
			continue
		var novedad := 0
		for hecho in tema.hechos_compartidos:
			if not otro._personaje.conoce_hecho_social(hecho):
				novedad = 10
		var puntuacion: int = tema.prioridad * 100 + novedad
		if puntuacion > prioridad:
			opciones.clear()
			prioridad = puntuacion
		if puntuacion == prioridad:
			opciones.append(tema)
	if opciones.size() > 1:
		opciones.erase(_ultima_conversacion)
	return opciones[_azar.randi_range(0, opciones.size() - 1)] if not opciones.is_empty() else null

func iniciar_conversacion(otro: Node) -> bool:
	if not habilitada() or not is_instance_valid(otro) or not otro.habilitada() or estado == Estado.CONVERSACION or otro.estado == Estado.CONVERSACION or _descanso > 0.0 or otro._descanso > 0.0:
		return false
	if _personaje.get_parent() != otro._personaje.get_parent():
		return false
	if _personaje.global_position.distance_to(otro._personaje.global_position) > minf(perfil.distancia_conversacion, otro.perfil.distancia_conversacion):
		return false
	if is_instance_valid(_personaje.diario) and not _personaje.diario.puede_presenciar(otro._personaje):
		return false
	var elegido := elegir_tema(otro)
	if elegido == null:
		return false
	if is_instance_valid(_personaje.diario):
		_personaje.diario.anotar_tema(_clave_tema(elegido), otro._personaje.id_personaje)
	if is_instance_valid(otro._personaje.diario):
		otro._personaje.diario.anotar_tema(_clave_tema(elegido), _personaje.id_personaje)
	_pareja = otro
	otro._pareja = self
	_tema = elegido
	otro._tema = null
	_ultima_conversacion = elegido
	otro._ultima_conversacion = elegido
	estado = Estado.CONVERSACION
	otro.estado = Estado.CONVERSACION
	_turno = 0
	_reloj_linea = perfil.segundos_por_linea
	_personaje.velocity.x = 0.0
	otro._personaje.velocity.x = 0.0
	_personaje.facing = 1 if otro._personaje.global_position.x >= _personaje.global_position.x else -1
	otro._personaje.facing = -_personaje.facing
	_mostrar_turno()
	return true

func _actualizar_conversacion(delta: float) -> void:
	if not is_instance_valid(_pareja) or not _pareja.habilitada() or not _pareja.can_process():
		cancelar()
		return
	# Solo el iniciador avanza el turno; sin temporizadores ni lambdas con nodos liberados.
	if _tema == null:
		return
	if not _tema.admite(_personaje.rol_social(), _pareja._personaje.rol_social(), _personaje.conoce_hecho_social):
		cancelar()
		return
	_reloj_linea -= delta
	if _reloj_linea <= 0.0:
		_turno += 1
		if _turno >= _tema.lineas.size():
			cancelar()
		else:
			_reloj_linea = perfil.segundos_por_linea
			_mostrar_turno()

func _mostrar_turno() -> void:
	bocadillo.hide()
	_pareja.bocadillo.hide()
	var hablante: Node = self if _turno % 2 == 0 else _pareja
	hablante.mostrar_linea(TranslationServer.translate(_tema.lineas[_turno]))
	if _turno == _tema.turno_informativo:
		var hechos: Array = _tema.hechos_compartidos.duplicate()
		var emisor: Node = hablante._personaje.diario
		if is_instance_valid(emisor):
			for oyente in get_tree().get_nodes_in_group("diarios_npc"):
				if oyente != emisor and oyente.puede_presenciar(hablante._personaje):
					for hecho in hechos:
						emisor.contar_a(oyente, hecho)

func mostrar_linea(texto: String) -> void:
	bocadillo.text = texto
	bocadillo.visible = not texto.is_empty()

func cancelar() -> void:
	var anterior: Node = _pareja if is_instance_valid(_pareja) else null
	_pareja = null
	_tema = null
	if is_instance_valid(bocadillo):
		bocadillo.hide()
	if estado == Estado.CONVERSACION:
		_descanso = perfil.descanso_conversaciones if perfil != null else 20.0
	estado = Estado.ESPERA
	_espera = maxf(_espera, 2.0)
	_interes = null
	if is_instance_valid(anterior) and anterior._pareja == self:
		anterior.cancelar()

func _notification(que: int) -> void:
	if que == NOTIFICATION_PAUSED:
		cancelar()

func _exit_tree() -> void:
	cancelar()

func obtener_conversacion_ambiental() -> Dictionary:
	# Solo el iniciador publica el historial; no se muestran turnos futuros.
	if estado != Estado.CONVERSACION or _tema == null or not habilitada() or not is_instance_valid(_pareja) or not _pareja.habilitada() or not _pareja.can_process():
		return {}
	var lineas: Array[Dictionary] = []
	for indice in range(mini(_turno + 1, _tema.lineas.size())):
		var hablante: Node = self if indice % 2 == 0 else _pareja
		lineas.append({"nombre": TranslationServer.translate(hablante._personaje.nombre_visible), "texto": TranslationServer.translate(_tema.lineas[indice])})
	return {"participantes": "%s · %s" % [TranslationServer.translate(_personaje.nombre_visible), TranslationServer.translate(_pareja._personaje.nombre_visible)], "lineas": lineas, "posicion": (_personaje.global_position + _pareja._personaje.global_position) * 0.5}

func _clave_tema(tema: Resource) -> String:
	return tema.resource_path if not tema.resource_path.is_empty() else tema.titulo + "|" + str(var_to_str(tema.lineas).hash())
