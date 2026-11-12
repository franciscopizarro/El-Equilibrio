extends SceneTree
const SAVE = preload("res://scripts/game_save_database.gd")
var total := 0
var fallos := 0
func comprobar(valor: bool, mensaje: String) -> void:
	total += 1
	if not valor:
		fallos += 1
		push_error(mensaje)
func _initialize() -> void:
	call_deferred("ejecutar")
func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		quit(1)
		return
	var nivel = load("res://scenes/levels/nivel_1.tscn").instantiate()
	root.add_child(nivel)
	current_scene = nivel
	var jugador = nivel.player
	jugador.set_physics_process(false)
	var nuevo = load("res://scenes/characters/npc_1.tscn").instantiate()
	nuevo.id_personaje = "integracion_dinamico"
	nuevo.position = Vector2(6000,500)
	nivel.get_node("NPCs").add_child(nuevo)
	nuevo.set_physics_process(false)
	await process_frame
	await process_frame
	comprobar(nuevo.obtener_jugador_contexto()==jugador, "NPC dinámico enlaza jugador")
	comprobar(nivel.combat_rewards.get_enemies().has(nuevo) and nuevo.get_signal_connection_list("combat_defeated").size()==1, "NPC dinámico se registra para recompensas una sola vez")
	var pared := StaticBody2D.new()
	var colision := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(8,160)
	colision.shape = forma
	pared.add_child(colision)
	nivel.add_child(pared)
	pared.global_position = Vector2(6019,460)
	nuevo.set_hostile(true)
	await physics_frame
	nuevo.global_position = Vector2(6000,500)
	jugador.global_position = Vector2(6038,500)
	nuevo.attack_time = 0.0
	jugador.invulnerability = 0.0
	jugador.debug_invincible = false
	var salud: float = jugador.health
	nuevo._physics_process(0.01)
	comprobar(jugador.health==salud, "NPC no golpea a través de pared")
	jugador.facing = -1
	var salud_npc: float = nuevo.health
	jugador._hit_enemies()
	comprobar(nuevo.health==salud_npc and nuevo.diario.registros.size()==1, "Nahui no golpea ni provoca reacción a través de pared")
	pared.free()
	var prudente = load("res://scenes/characters/npc_1.tscn").instantiate()
	prudente.id_personaje = "integracion_prioridad"
	prudente.position = Vector2(10000,500)
	var perfil = load("res://data/personalidades/equilibrado.tres").duplicate()
	perfil.al_presenciar = "Defender"
	perfil.al_recibir_golpe = "Apartarse"
	prudente.get_node("Personalidad").perfil = perfil
	nivel.get_node("NPCs").add_child(prudente)
	prudente.set_physics_process(false)
	prudente.take_hit(1.0)
	comprobar(not prudente.es_hostil and prudente.personalidad.debe_apartarse(), "Respuesta propia Apartarse no activa antes la de testigo Defender")
	var otro_gestor = load("res://scripts/quest_manager.gd").new()
	nivel.add_child(otro_gestor)
	prudente.configure_context(jugador,otro_gestor)
	await process_frame
	await process_frame
	comprobar(prudente.obtener_gestor_contexto()==otro_gestor, "Conserva gestor asignado explícitamente")
	# Un enemigo creado durante la partida deja botín y no se salta el registro.
	var hijos_antes: int = nuevo.get_parent().get_child_count()
	nuevo.take_hit(10000)
	comprobar(nuevo.defeated and nuevo.get_parent().get_child_count()>hijos_antes, "NPC dinámico entrega monedas al morir")
	# Acuerdo pagado, usando UI real y pausa del controlador común.
	var social = nivel.get_node("NPCs/Tarek")
	social.set_physics_process(false)
	social.personalidad.set_physics_process(false)
	social.diario.registrar("agresion_nahui","oido","testigo")
	jugador.global_position = social.global_position+Vector2(85,0)
	jugador.gold = 100
	social.personalidad.perfil = social.personalidad.perfil.duplicate()
	social.personalidad.perfil.costo_compensacion = 30
	comprobar(social.puede_ofrecer_compensacion(), "NPC permite ofrecer acuerdo")
	nivel.hud.mostrar_reconciliacion(social)
	var pantalla = nivel.hud.get_node("Reconciliacion")
	comprobar(paused and pantalla.visible and not nivel.gameplay_flow.can_use_world_actions(), "Pantalla de acuerdo pausa combate y bloquea otras ventanas")
	pantalla.get_node("Panel/Contenido/Cancelar").pressed.emit()
	comprobar(not paused and jugador.gold==100 and social.personalidad.venganza_pendiente, "Cancelar no cobra ni borra rencor")
	jugador.gold = 10
	nivel.hud.mostrar_reconciliacion(social)
	pantalla.get_node("Panel/Contenido/Pagar").pressed.emit()
	comprobar(pantalla.visible and jugador.gold==10 and pantalla.get_node("Panel/Contenido/Aviso").text.contains("oro suficiente"), "Sin oro avisa y no cambia relación")
	jugador.gold = 100
	SAVE.writes_suspended = true
	pantalla.get_node("Panel/Contenido/Pagar").pressed.emit()
	comprobar(jugador.gold==100 and social.personalidad.venganza_pendiente, "Fallo de guardado no cobra ni cancela venganza")
	SAVE.writes_suspended = false
	pantalla.get_node("Panel/Contenido/Pagar").pressed.emit()
	comprobar(not paused and not pantalla.visible and jugador.gold==70, "Pago confirmado descuenta costo configurable una sola vez")
	comprobar(not social.es_hostil and not social.personalidad.venganza_pendiente and not social.puede_ofrecer_compensacion(), "Acuerdo cancela represalia y evita cobro doble")
	comprobar(social.diario.conoce("agresion_nahui") and social.diario.conoce("compensacion_nahui"), "Acuerdo conserva lo ocurrido y registra compensación")
	comprobar(SAVE.load_npc_affinity(social.id_personaje)=="neutral", "Acuerdo guarda afinidad neutral")
	social.diario.registrar("noticia_sin_relacion","oido","prueba")
	comprobar(not social.es_hostil and not social.personalidad.venganza_pendiente, "Otros recuerdos no reactivan agravios reparados")
	var copia = load("res://scenes/characters/npc_1.tscn").instantiate()
	copia.id_personaje = social.id_personaje
	copia.perfil_personaje = social.perfil_personaje
	nivel.get_node("NPCs").add_child(copia)
	copia.set_physics_process(false)
	comprobar(not copia.es_hostil and not copia.personalidad.venganza_pendiente and not copia.puede_ofrecer_compensacion(), "Recarga mantiene acuerdo")
	copia.free()
	social.take_hit(1.0)
	comprobar(social.es_hostil and not social.personalidad.hechos_reparados.has("agresion_nahui"), "Nueva agresión rompe el acuerdo")
	var jefe = nivel.get_node("NPCs/AldeanoJefe")
	comprobar(not jefe.puede_ofrecer_compensacion(), "No compra conflictos de misión")
	social.set_hostile(false)
	nivel.quest_manager.flags["world_corrupted"] = true
	comprobar(not social.puede_ofrecer_compensacion(), "Corrupción bloquea compensación")
	nivel.quest_manager.flags.erase("world_corrupted")
	var diagnostico = social.get_node("Diagnostico")
	diagnostico.actualizar_resumen()
	comprobar(diagnostico.resumen.contains("Destino X") and diagnostico.resumen.contains("Recuerdos"), "Diagnóstico expone destino, estado y memoria")
	var marco = load("res://scripts/punto_interes_npc.gd").new()
	marco.roles_preferidos.assign(["smith"])
	nivel.add_child(marco)
	marco.global_position = social.global_position + Vector2(100,0)
	social.vida_social.perfil = social.vida_social.perfil.duplicate()
	social.vida_social.perfil.preferencia_por_oficio = 1.0
	social.vida_social.perfil.probabilidad_curiosear = 1.0
	social.vida_social._elegir_destino()
	comprobar(is_instance_valid(social.vida_social._interes) and "smith" in social.vida_social._interes.roles_preferidos, "Oficio prioriza destinos apropiados sin código por NPC")
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_F4
	tecla.pressed = true
	diagnostico._unhandled_key_input(tecla)
	comprobar(diagnostico.mostrar_en_ejecucion, "F4 activa diagnóstico visual")
	await process_frame
	await process_frame
	diagnostico._unhandled_key_input(tecla)
	comprobar(not diagnostico.mostrar_en_ejecucion, "F4 vuelve a ocultar diagnóstico")
	nivel.free()
	print("INTEGRACION_NPC: %d comprobaciones, %d fallos" % [total,fallos])
	quit(1 if fallos else 0)
