extends SceneTree
const SAVE = preload("res://scripts/game_save_database.gd")
var total := 0
var fallos := 0
var nivel: Node2D
func comprobar(valor: bool, texto: String) -> void:
	total += 1
	if not valor:
		fallos += 1
		push_error(texto)
func _initialize() -> void:
	call_deferred("ejecutar")
func crear(id: String, personalidad: String, posicion: Vector2) -> Node:
	var npc = load("res://scenes/characters/npc_1.tscn").instantiate()
	npc.id_personaje = id
	npc.position = posicion
	npc.get_node("Personalidad").perfil = load("res://data/personalidades/" + personalidad + ".tres").duplicate()
	nivel.add_child(npc)
	npc.personalidad.set_physics_process(false)
	return npc
func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		quit(1)
		return
	nivel = Node2D.new()
	nivel.name = "NivelNuevoSinMain"
	root.add_child(nivel)
	current_scene = nivel
	var piso := StaticBody2D.new()
	var colision := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(1600,40)
	colision.shape = forma
	piso.add_child(colision)
	nivel.add_child(piso)
	piso.position = Vector2(800,570)
	var vengativo = crear("nuevo_vengativo", "vengativo", Vector2(500,546))
	var jugador = load("res://scenes/characters/nahui.tscn").instantiate()
	nivel.add_child(jugador)
	jugador.position = Vector2(700,546)
	jugador.set_physics_process(false)
	for paso in range(20):
		await physics_frame
	comprobar(vengativo.obtener_jugador_contexto() == jugador, "NPC previo a Nahui se enlaza sin main ni registro manual")
	var pacifico = crear("nuevo_pacifico", "pacifico", Vector2(300,546))
	await process_frame
	await process_frame
	comprobar(pacifico.obtener_jugador_contexto() == jugador, "NPC añadido en ejecución se enlaza automáticamente")
	var efimero = crear("efimero", "equilibrado", Vector2.ZERO)
	efimero.free()
	await process_frame
	comprobar(is_instance_valid(jugador), "NPC eliminado antes del enlace diferido no deja referencias inválidas")
	comprobar(jugador.obtener_objetivos_combate().has(pacifico) and jugador.obtener_objetivos_combate().has(vengativo), "Nahui puede combatir contra NPC nuevos sin lista por nivel")
	vengativo.set_physics_process(false)
	pacifico.set_physics_process(false)
	vengativo.diario.registrar("agresion_nahui", "oido", "testigo")
	comprobar(vengativo.personalidad.venganza_pendiente and not vengativo.es_hostil, "Rumor inicia decisión de venganza")
	var espera: float = vengativo.personalidad.tiempo_restante
	jugador.position.x = 1400
	vengativo.personalidad.avanzar(10.0)
	comprobar(vengativo.personalidad.tiempo_restante == espera and not vengativo.es_hostil, "No persigue a Nahui a distancia sin verlo")
	jugador.position.x = 600
	paused = true
	vengativo.personalidad.avanzar(10.0)
	comprobar(vengativo.personalidad.tiempo_restante == espera, "Pausa detiene preparación de venganza")
	paused = false
	vengativo.personalidad.avanzar(0.1)
	comprobar(vengativo.personalidad.intencion.visible and not vengativo.es_hostil, "Venganza avisa antes de atacar")
	vengativo.personalidad.avanzar(espera + 0.1)
	comprobar(vengativo.es_hostil and not vengativo.personalidad.venganza_pendiente, "Decide vengarse y se vuelve hostil")
	comprobar(SAVE.load_npc_affinity("nuevo_vengativo") == "hostil", "Guarda hostilidad de la venganza")
	jugador.position = vengativo.position + Vector2(30,0)
	jugador.invulnerability = 0.0
	jugador.debug_invincible = false
	var salud: float = jugador.health
	vengativo._physics_process(0.1)
	comprobar(jugador.health < salud, "Vengador ataca y causa daño real al jugador")
	pacifico.diario.registrar("agresion_nahui", "oido", "testigo")
	comprobar(pacifico.personalidad.debe_apartarse() and not pacifico.es_hostil and not pacifico.personalidad.venganza_pendiente, "Pacífico decide apartarse")
	pacifico.diario.registrar("agresion_nahui", "visto", "Nahui")
	comprobar(not pacifico.es_hostil and pacifico.personalidad.debe_apartarse(), "Pacífico mantiene su personalidad al confirmar noticia")
	var decidido = crear("decision_guardada", "equilibrado", Vector2(900,546))
	decidido.set_physics_process(false)
	decidido.personalidad.perfil.probabilidad_venganza = 1.0
	decidido.diario.registrar("agresion_nahui", "oido", "testigo")
	var decisiones: Dictionary = decidido.personalidad.decisiones.duplicate(true)
	comprobar(decidido.personalidad.venganza_pendiente, "Probabilidad configurable permite elegir venganza")
	decidido.free()
	decidido = crear("decision_guardada", "equilibrado", Vector2(900,546))
	decidido.set_physics_process(false)
	comprobar(decidido.personalidad.decisiones == decisiones and decidido.personalidad.venganza_pendiente, "Recarga no vuelve a sortear la decisión")
	var prudente = crear("exige_prueba", "vengativo", Vector2(1000,546))
	prudente.set_physics_process(false)
	prudente.personalidad.perfil.exigir_testimonio_directo = true
	prudente.diario.registrar("agresion_nahui", "oido", "testigo")
	comprobar(not prudente.personalidad.venganza_pendiente and not prudente.es_hostil, "Puede exigir pruebas directas")
	prudente.diario.registrar("agresion_nahui", "visto", "Nahui")
	comprobar(prudente.es_hostil, "Confirmar evidencia permite defender")
	var herido = crear("herido", "vengativo", Vector2(1100,546))
	herido.set_physics_process(false)
	herido.health = herido.vida_maxima * 0.1
	herido.diario.registrar("agresion_nahui", "oido", "testigo")
	comprobar(not herido.personalidad.venganza_pendiente and herido.personalidad.debe_apartarse(), "Con poca vida evita una venganza suicida")
	# El testigo se entera por los componentes compartidos, sin CombatRewards ni código del nivel.
	pacifico.position = Vector2(300,546)
	var testigo = crear("testigo_nuevo", "vengativo", Vector2(360,546))
	testigo.set_physics_process(false)
	pacifico.take_hit(1.0)
	comprobar(testigo.diario.conoce("agresion_nahui") and testigo.es_hostil, "NPC nuevo presencia agresión y defiende en nivel nuevo")
	comprobar(not pacifico.es_hostil, "Golpe directo respeta respuesta del perfil pacífico")
	# La reacción no interrumpe el turno con referencias al tema ya cancelado.
	var emisor = crear("emisor_pacifico", "pacifico", Vector2(1200,546))
	emisor.set_physics_process(false)
	emisor.diario.registrar("agresion_nahui", "oido", "testigo")
	var receptor = crear("receptor_defensor", "vengativo", Vector2(1280,546))
	receptor.set_physics_process(false)
	await process_frame
	await process_frame
	receptor.personalidad.perfil.al_enterarse = "Vengarse"
	receptor.personalidad.perfil.demora_venganza = 0.0
	var tema = load("res://data/conversaciones_ambientales/alerta_agresion.tres")
	emisor.vida_social.perfil = emisor.vida_social.perfil.duplicate()
	emisor.vida_social.perfil.conversaciones.assign([tema])
	emisor.vida_social._descanso = 0.0
	receptor.vida_social._descanso = 0.0
	jugador.position = Vector2(1400,546)
	comprobar(emisor.vida_social.iniciar_conversacion(receptor.vida_social), "Conversación transmite advertencia al vengativo")
	comprobar(receptor.personalidad.venganza_pendiente, "Oír noticia prepara represalia")
	receptor.personalidad.avanzar(0.1)
	receptor.personalidad.avanzar(2.1)
	comprobar(receptor.es_hostil and not emisor.vida_social.bocadillo.visible, "Venganza interrumpe conversación limpiamente")
	# Los límites detienen persecuciones fuera de su zona.
	vengativo.personalidad.perfil.evitar_precipicios = false
	vengativo.position.x = vengativo.origin_x + vengativo.personalidad.perfil.limite_persecucion + 20
	comprobar(not vengativo.personalidad.persecucion_segura(1.0), "Límite configurable impide persecución infinita")
	comprobar(vengativo.personalidad.persecucion_segura(-1.0), "Permite regresar hacia su zona")
	nivel.free()
	print("PERSONALIDADES_NPC: %d comprobaciones, %d fallos" % [total,fallos])
	quit(1 if fallos else 0)
