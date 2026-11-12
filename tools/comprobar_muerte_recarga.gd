extends SceneTree
## Ejecutar con APPDATA y LOCALAPPDATA temporales para proteger las partidas reales.
const SAVE = preload("res://scripts/game_save_database.gd")
const NIVEL = "res://scenes/levels/nivel_1.tscn"
var fallos := 0
var comprobaciones := 0
var muertes := 0

func _initialize() -> void:
	call_deferred("ejecutar")

func comprobar(condicion: bool, mensaje: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(mensaje)

func _frenar_nahui() -> void:
	if current_scene != null:
		var nahui := current_scene.get_node_or_null("Nahui")
		if nahui != null:
			nahui.set_physics_process(false)
			nahui.get_node("Curacion").set_physics_process(false)

func _esperar_cambio(id_anterior: int) -> Node:
	for intento in range(40):
		await process_frame
		if current_scene != null and current_scene.get_instance_id() != id_anterior:
			return current_scene
	comprobar(false, "La escena debe cambiar")
	return current_scene

func _contar_muerte() -> void:
	muertes += 1

func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		push_error("Se requieren datos de usuario temporales.")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	scene_changed.connect(_frenar_nahui)
	comprobar(SAVE.guardar_secciones({"player": {"gold": 80, "health": 70.0, "stamina": 55.0, "mana": 10.0}, "inventory": {"casco_cuero": 1}, "equipment": {}, "quest_flags": {}}), "Preparar entrada con progreso de Nahui")
	var nivel = load(NIVEL).instantiate()
	root.add_child(nivel)
	current_scene = nivel
	_frenar_nahui()
	var inicio: Vector2 = nivel.player.global_position
	var pieza_inicial: String = nivel.player.inventory_component.get_inventory_entries()[0].instance_id
	comprobar(nivel.player.gold == 80 and nivel.player.health == 70, "Valores iniciales cargados")
	comprobar(nivel.player._save_player_state() and SAVE.save_slot(1, inicio), "Conservar una ranura manual")
	var ranura_original := FileAccess.get_file_as_string(SAVE.slot_path(1))
	comprobar(nivel.player.add_gold(200), "Cambiar oro durante el nivel")
	comprobar(nivel.player.add_item("espada_nahui", 1, null, false), "Recoger arma durante el nivel")
	comprobar(nivel.player.equipment_component.equip_item("espada_nahui"), "Equipar arma durante el nivel")
	nivel.get_node("NPCs/Tarek/Diario").registrar("agresion_nahui", "oido", "testigo")
	for bandera in ["chief_defeated", "nalo_defeated", "fruit_taken", "guardian_request", "world_corrupted"]:
		nivel.quest_manager.set_flag(bandera)
	nivel.cave_gate.open()
	nivel.controlador_progreso.aplicar_corrupcion_mundo()
	nivel.get_node("FrutaSagrada").set_available(false)
	nivel.get_node("NPCs/Lina/Diario").registrar("recuerdo_posterior_entrada", "visto", "prueba")
	SAVE.save_progress("merchant_prueba", {"gold": 1, "quantities": {}})
	# El reinicio del valle se comprueba antes de activar el checkpoint propio del templo.
	nivel.gameplay_flow.toggle_pause()
	comprobar(paused and nivel.gameplay_flow._pause_menu.visible, "Pausa abre correctamente")
	var id_anterior: int = nivel.get_instance_id()
	nivel.gameplay_flow._pause_menu.get_node("Panel/Opciones/Reiniciar").pressed.emit()
	nivel = await _esperar_cambio(id_anterior)
	comprobar(not paused and not SAVE.writes_suspended, "La recarga reanuda el juego y los guardados")
	comprobar(nivel.player.gold == 80 and nivel.player.health == 70, "Recarga restaura oro y vida de entrada")
	comprobar(is_equal_approx(nivel.player.stamina, 55.0) and is_equal_approx(nivel.player.mana, 10.0), "Recarga restaura aliento y maná")
	comprobar(nivel.player.global_position.is_equal_approx(inicio), "Recarga restaura posición inicial")
	comprobar(not nivel.in_water_temple and not nivel.in_merchant_shop, "Recarga elimina subescenas anteriores")
	comprobar(nivel.player.inventory_component.get_quantity("espada_nahui") == 0, "Recarga descarta recogidas posteriores")
	comprobar(nivel.player.inventory_component.has_item(pieza_inicial), "Recarga conserva identidad de piezas de entrada")
	comprobar(nivel.player.equipment_component.get_equipped_item("arma").is_empty(), "Recarga restaura equipo de entrada")
	comprobar(not nivel.quest_manager.has_flag("world_corrupted") and not nivel.quest_manager.has_flag("chief_defeated"), "Recarga restaura misiones y corrupción")
	comprobar(not nivel.cave_gate.is_open, "Recarga vuelve a cerrar la puerta")
	comprobar(nivel.get_node("FrutaSagrada").visible, "Recarga devuelve la fruta al mundo")
	comprobar(SAVE.load_progress("merchant_prueba").is_empty(), "Recarga descarta cambios de comerciantes posteriores")
	comprobar(not nivel.get_node("NPCs/Lina/Diario").conoce("recuerdo_posterior_entrada"), "Recarga restaura también recuerdos de entrada de los NPC")
	comprobar(nivel.get_node("NPCs/Tarek/Personalidad").decisiones.is_empty() and not nivel.get_node("NPCs/Tarek/Personalidad").venganza_pendiente, "Recarga descarta venganzas decididas después de la entrada")
	var enemigos = nivel.combat_rewards.get_enemies()
	comprobar(enemigos.size() >= 4, "Recarga devuelve los NPC y el jefe")
	var neutrales := true
	for enemigo in enemigos:
		if enemigo.id_personaje == "farmer":
			neutrales = not enemigo.es_hostil
	comprobar(neutrales, "Recarga restaura afinidad de NPC")
	comprobar(FileAccess.get_file_as_string(SAVE.slot_path(1)) == ranura_original, "Recarga conserva la ranura manual")
	# Otra recarga debe conservar la entrada original, sin convertirla en el estado intermedio.
	nivel.player.add_gold(25)
	nivel.gameplay_flow.toggle_pause()
	id_anterior = nivel.get_instance_id()
	nivel.gameplay_flow._pause_menu.get_node("Panel/Opciones/Reiniciar").pressed.emit()
	nivel = await _esperar_cambio(id_anterior)
	comprobar(nivel.player.gold == 80, "Recargas repetidas usan la misma entrada")
	# Muerte dentro de la tienda; sus compras deben deshacerse al recargar.
	await nivel._enter_merchant_shop(load("res://scenes/levels/tienda_del_valle.tscn"))
	var tienda = nivel.level_transitions._merchant_shop
	var comerciante = tienda.get_node("Comerciante/InventarioMercader")
	var oro_comerciante: int = comerciante.get_gold()
	var cascos_comerciante: int = comerciante.get_quantity("casco_cuero")
	comprobar(comerciante.buy_item(nivel.player, "casco_cuero"), "Compra antes de morir")
	nivel.player.murio.connect(_contar_muerte)
	nivel.player.debug_invincible = false
	nivel.player.invulnerability = 0.0
	nivel.player.take_hit(100000.0)
	var flujo = nivel.gameplay_flow
	comprobar(nivel.player.dead and paused, "La muerte detiene el mundo")
	comprobar(flujo._menu_muerte.visible, "Se muestra el menú de muerte")
	comprobar(flujo._menu_muerte.layer > 100, "Menú de muerte encima de las transiciones")
	comprobar(not flujo.can_use_world_actions(), "La muerte bloquea acciones")
	comprobar(not flujo._hud.visible and not flujo._pause_menu.visible, "La muerte oculta otras interfaces")
	flujo._resume_game()
	flujo.toggle_inventory()
	flujo.toggle_pause()
	comprobar(paused and flujo._menu_muerte.visible and not flujo.is_inventory_open(), "Pausa e inventario no reanudan a Nahui muerto")
	nivel.player.take_hit(100000.0)
	comprobar(muertes == 1, "La muerte se emite una sola vez")
	id_anterior = nivel.get_instance_id()
	flujo._menu_muerte.get_node("Panel/Opciones/Recargar").pressed.emit()
	flujo._menu_muerte.get_node("Panel/Opciones/Recargar").pressed.emit()
	nivel = await _esperar_cambio(id_anterior)
	comprobar(not nivel.player.dead and not paused, "Recargar desde muerte devuelve un jugador vivo")
	comprobar(nivel.player.gold == 80 and nivel.player.inventory_component.get_quantity("casco_cuero") == 1, "Recarga revierte la compra")
	comprobar(is_equal_approx(Engine.time_scale, 1.0), "Recarga restaura el tiempo después del impacto mortal")
	await nivel._enter_merchant_shop(load("res://scenes/levels/tienda_del_valle.tscn"))
	tienda = nivel.level_transitions._merchant_shop
	comerciante = tienda.get_node("Comerciante/InventarioMercader")
	comprobar(comerciante.get_gold() == oro_comerciante and comerciante.get_quantity("casco_cuero") == cascos_comerciante, "Comerciante vuelve al stock y oro iniciales")
	await nivel._leave_merchant_shop()
	await nivel.level_transitions.enter_water_temple(load("res://scenes/levels/water_temple.tscn"))
	nivel.player.invulnerability = 0.0
	nivel.player.take_hit(100000.0)
	comprobar(nivel.gameplay_flow._menu_muerte.visible, "La muerte también funciona en el templo")
	id_anterior = nivel.get_instance_id()
	nivel.gameplay_flow._menu_muerte.get_node("Panel/Opciones/MenuPrincipal").pressed.emit()
	var menu = await _esperar_cambio(id_anterior)
	comprobar(menu.scene_file_path == "res://scenes/menu.tscn" and not paused, "La muerte permite volver al menú principal")
	comprobar(FileAccess.get_file_as_string(SAVE.slot_path(1)) == ranura_original, "Volver al menú conserva partidas manuales")
	# Cargar otra ranura establece una nueva entrada independiente de la sesión previa.
	comprobar(SAVE.load_slot(1), "Preparar una segunda ranura")
	SAVE.writes_suspended = false
	var estado := SAVE.load_player_state()
	estado["gold"] = 215
	estado["health"] = 60.0
	comprobar(SAVE.guardar_secciones({"player": estado}) and SAVE.save_slot(2, inicio), "Guardar otro punto de partida")
	var segunda_ranura := FileAccess.get_file_as_string(SAVE.slot_path(2))
	id_anterior = menu.get_instance_id()
	menu._load_selected_slot(2)
	nivel = await _esperar_cambio(id_anterior)
	comprobar(nivel.player.gold == 215 and nivel.player.health == 60, "La ranura cargada tiene su propio estado de entrada")
	nivel.player.add_gold(500)
	# Simula un fallo del cambio de escena después de preparar la restauración.
	var antes_cancelacion := FileAccess.get_file_as_string(SAVE.SAVE_FILE)
	comprobar(SAVE.restaurar_entrada_nivel(NIVEL), "Preparar restauración cancelable")
	SAVE.cancelar_recarga_nivel()
	comprobar(FileAccess.get_file_as_string(SAVE.SAVE_FILE) == antes_cancelacion and not SAVE.writes_suspended, "Cancelar restaura archivo activo y permiso de escritura")
	nivel.gameplay_flow.toggle_pause()
	id_anterior = nivel.get_instance_id()
	nivel.gameplay_flow._pause_menu.get_node("Panel/Opciones/Reiniciar").pressed.emit()
	nivel = await _esperar_cambio(id_anterior)
	comprobar(nivel.player.gold == 215 and nivel.player.health == 60, "Recarga usa la nueva entrada y no una sesión anterior")
	comprobar(FileAccess.get_file_as_string(SAVE.slot_path(2)) == segunda_ranura, "La nueva ranura se conserva intacta")
	# El templo actual registra una nueva entrada por zona, incluida la curación activa.
	nivel.player.add_gold(10)
	nivel.player.health = nivel.player.vida_maxima * 0.1
	comprobar(nivel.player.add_item("pocion_curacion", 1, null, false), "Poción para comprobar checkpoint")
	nivel.player.curacion.usar()
	nivel.player.curacion.avanzar(2.0)
	var vida_checkpoint: float = nivel.player.health
	await nivel.level_transitions.enter_water_temple(load("res://scenes/levels/water_temple.tscn"))
	nivel.player.add_gold(99)
	nivel.player.curacion.avanzar(4.0)
	nivel.gameplay_flow.toggle_pause()
	id_anterior = nivel.get_instance_id()
	nivel.gameplay_flow._pause_menu.get_node("Panel/Opciones/Reiniciar").pressed.emit()
	nivel = await _esperar_cambio(id_anterior)
	await create_timer(1.0, true, false, true).timeout
	comprobar(nivel.in_water_temple and nivel.player.gold == 225, "Recargar respeta el checkpoint actual del templo")
	comprobar(is_equal_approx(nivel.player.health, vida_checkpoint) and nivel.player.curacion.tiempo_restante == 4, "Checkpoint conserva vida y curación pendiente")
	comprobar(nivel.player.curacion.obtener_resumen().cargas == 3, "Checkpoint conserva el llenado del frasco")
	print("MUERTE_RECARGA: %d comprobaciones, %d fallos" % [comprobaciones, fallos])
	quit(1 if fallos > 0 else 0)
