extends SceneTree
const SAVE = preload("res://scripts/game_save_database.gd")
var comprobaciones := 0
var fallos := 0

func _initialize() -> void:
	call_deferred("ejecutar")

func comprobar(condicion: bool, mensaje: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(mensaje)

func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		push_error("Usar partidas temporales aisladas.")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	comprobar(InputMap.has_action("curar"), "Acción de curación en InputMap")
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_F
	tecla.pressed = true
	comprobar(tecla.is_action_pressed("curar"), "Curación asignada a F")
	var ficha = load("res://data/items/pocion_curacion.tres")
	comprobar(ficha.cargas_por_frasco == 4 and ficha.duracion_segundos == 6 and ficha.porcentaje_vida_por_segundo == 5, "Balance editable de curación")
	comprobar(ficha.texturas_cargas.size() == 5, "Cinco niveles visuales")
	for indice in range(5):
		var textura: AtlasTexture = ficha.texturas_cargas[indice]
		comprobar(textura.atlas != null and textura.region == Rect2(indice * 64 + 11, 12, 42, 56), "Corte uniforme del estado %d" % indice)
	# Comerciante de una partida anterior: conserva su stock existente y añade solo la novedad.
	comprobar(SAVE.guardar_secciones({"merchant_merchant": {"quantities": {"casco_cuero": 1}, "gold": 57}}), "Preparar comerciante antiguo")
	var comerciante = load("res://scripts/merchant_inventory_component.gd").new()
	comerciante.perfil_stock = load("res://data/merchant_stock/inventario_comerciante.tres")
	root.add_child(comerciante)
	comprobar(comerciante.get_quantity("casco_cuero") == 1 and comerciante.get_gold() == 57, "Migración conserva oro y mercancía anterior")
	comprobar(comerciante.get_quantity("pocion_curacion") == 10, "Pociones disponibles en partidas existentes")
	comprobar(comerciante.get_item_price("pocion_curacion") == 15, "Compra por 15 monedas")
	comerciante.free()
	comerciante = load("res://scripts/merchant_inventory_component.gd").new()
	comerciante.perfil_stock = load("res://data/merchant_stock/inventario_comerciante.tres")
	root.add_child(comerciante)
	comprobar(comerciante.get_quantity("pocion_curacion") == 10, "Reabrir no duplica el stock nuevo")
	var jugador = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(jugador)
	jugador.set_physics_process(false)
	jugador.curacion.set_physics_process(false)
	jugador.gold = 100
	var vida_maxima: float = jugador.vida_maxima
	jugador.health = vida_maxima * 0.1
	var mana_inicial: float = jugador.mana
	var curacion = jugador.curacion
	var inventario: InventoryComponent = jugador.inventory_component
	var hud = load("res://scenes/ui/hud.tscn").instantiate()
	root.add_child(hud)
	hud.bind_character(jugador)
	var indicador = hud.get_node("Interfaz/IndicadorPociones")
	comprobar(indicador.get_node("Curacion/Cantidad").text == "Pociones x0", "HUD inicia vacío")
	comprobar(not curacion.usar(), "Sin frascos no se cura")
	comprobar(comerciante.buy_item(jugador, "pocion_curacion"), "Compra integrada con inventario")
	comprobar(jugador.gold == 85 and inventario.get_quantity("pocion_curacion") == 1, "Compra descuenta oro y entrega frasco")
	comprobar(indicador.get_node("Curacion/Cantidad").text == "Pociones x1", "Compra actualiza el contador")
	var frasco: Dictionary = inventario.get_inventory_entries()[0]
	var uid := str(frasco.instance_id)
	comprobar(int(frasco.cargas_restantes) == 4 and frasco.icon == ficha.texturas_cargas[0], "Frasco comprado está al 100 %")
	jugador.health = vida_maxima
	comprobar(not curacion.usar() and int(inventario.get_item_definition(uid).cargas_restantes) == 4, "Vida completa no consume cargas")
	jugador.health = vida_maxima * 0.1
	curacion._unhandled_input(tecla)
	comprobar(curacion.tiempo_restante == 6 and int(inventario.get_item_definition(uid).cargas_restantes) == 3, "F activa curación y consume un cuarto")
	comprobar(is_equal_approx(jugador.health, vida_maxima * 0.1), "La curación no es instantánea")
	comprobar(inventario.get_item_definition(uid).icon == ficha.texturas_cargas[1], "Icono cambia al 75 %")
	comprobar(indicador.get_node("Curacion/Tecla").text == "F" and indicador.get_node("Curacion/Cantidad").text == "Pociones x1", "HUD muestra frascos y tecla, sin número de usos")
	comprobar(not curacion.usar() and int(inventario.get_item_definition(uid).cargas_restantes) == 3, "Curaciones no se superponen")
	curacion.avanzar(1.0)
	comprobar(is_equal_approx(jugador.health, vida_maxima * 0.15), "Recupera 5 % por segundo")
	paused = true
	curacion.avanzar(10.0)
	comprobar(is_equal_approx(jugador.health, vida_maxima * 0.15) and curacion.tiempo_restante == 5, "Pausa congela el efecto")
	comprobar(not curacion.usar(), "No se consume desde una interfaz pausada")
	paused = false
	curacion.avanzar(5.0)
	comprobar(is_equal_approx(jugador.health, vida_maxima * 0.4) and curacion.tiempo_restante == 0, "Seis segundos recuperan exactamente 30 %")
	SAVE.writes_suspended = true
	comprobar(not curacion.usar() and int(inventario.get_item_definition(uid).cargas_restantes) == 3 and curacion.tiempo_restante == 0, "Fallo de guardado no consume ni activa")
	SAVE.writes_suspended = false
	for cargas in [2, 1]:
		jugador.health = vida_maxima * 0.1
		comprobar(curacion.usar(), "Siguiente uso disponible")
		comprobar(int(inventario.get_item_definition(uid).cargas_restantes) == cargas, "Cargas independientes por pieza")
		comprobar(inventario.get_item_definition(uid).icon == ficha.texturas_cargas[4 - cargas], "Icono correcto para %d cargas" % cargas)
		comprobar(indicador.get_node("Curacion/Icono").texture == ficha.texturas_cargas[4 - cargas], "HUD cambia de líquido en cada uso")
		curacion.avanzar(6.0)
	jugador.health = vida_maxima * 0.95
	comprobar(curacion.usar(), "Último cuarto disponible")
	comprobar(inventario.get_quantity("pocion_curacion") == 0 and curacion.obtener_resumen().cargas == 0, "Frasco agotado deja de ocupar inventario")
	comprobar(indicador.get_node("Curacion/Icono").texture == ficha.texturas_cargas[4], "HUD vacío al 0 %")
	curacion.avanzar(10.0)
	comprobar(is_equal_approx(jugador.health, vida_maxima), "No supera la vida máxima ni prolonga el efecto")
	jugador.health = vida_maxima * 0.1
	comprobar(not curacion.usar(), "Al 0 % ya no cura")
	comprobar(jugador.mana == mana_inicial and indicador.get_node("Mana/Cantidad").text == "Pociones x0", "Curación no modifica maná y deja su contador preparado")
	comprobar(comerciante.buy_item(jugador, "pocion_curacion", 2), "Comprar dos frascos")
	var entradas := inventario.copiar_almacen().piezas
	comprobar(entradas.size() == 2 and str(entradas[0].instance_id) != str(entradas[1].instance_id), "Frascos con identidades independientes incluso si se apilan")
	comprobar(curacion.usar(), "Usar el siguiente frasco")
	curacion.avanzar(2.0)
	var vida_guardada: float = jugador.health
	jugador._save_player_state()
	var copia_guardada := SAVE.load_progress("curacion")
	comprobar(float(copia_guardada.tiempo_restante) == 4, "Se guarda el tiempo restante")
	hud.free()
	jugador.free()
	jugador = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(jugador)
	jugador.set_physics_process(false)
	jugador.curacion.set_physics_process(false)
	curacion = jugador.curacion
	inventario = jugador.inventory_component
	comprobar(curacion.tiempo_restante == 4 and is_equal_approx(jugador.health, vida_guardada), "Carga recupera efecto y vida sin reiniciarlos")
	var resumen: Dictionary = curacion.obtener_resumen()
	comprobar(resumen.cantidad == 2 and resumen.cargas == 3, "Carga conserva los frascos y su llenado")
	curacion.avanzar(4.0)
	comprobar(is_equal_approx(jugador.health, vida_maxima * 0.4), "Carga completa solo los segundos restantes")
	# El HUD táctil usa la misma operación que F.
	hud = load("res://scenes/ui/hud.tscn").instantiate()
	root.add_child(hud)
	hud.bind_character(jugador)
	indicador = hud.get_node("Interfaz/IndicadorPociones")
	indicador.get_node("Curacion").pressed.emit()
	comprobar(curacion.tiempo_restante == 6 and curacion.obtener_resumen().cargas == 2, "Botón del HUD activa la misma curación")
	jugador.invulnerability = 0.0
	jugador.take_hit(100000.0)
	comprobar(jugador.dead and curacion.tiempo_restante == 0, "Muerte cancela la curación")
	curacion.avanzar(6.0)
	comprobar(jugador.health == 0 and not curacion.usar(), "No cura ni consume después de morir")
	# El icono temporal usado por Debug no puede tapar el líquido restante.
	jugador.dead = false
	jugador.health = vida_maxima * 0.1
	comprobar(jugador.add_item("pocion_curacion", 1, ficha.icono, false), "Añadir frasco con icono temporal como Debug")
	comprobar(curacion.usar(), "Usar frasco parcial después de añadir desde Debug")
	comprobar(indicador.get_node("Curacion/Icono").texture == ficha.texturas_cargas[3], "El HUD prioriza 25 % sobre el icono lleno temporal")
	comprobar(indicador.get_node("Curacion/Cantidad").text == "Pociones x3", "El contador muestra tres frascos, no sus usos")
	comprobar(indicador.get_node_or_null("Curacion/Cargas") == null, "El indicador de usos numéricos fue retirado")
	hud.free()
	jugador.free()
	comerciante.free()
	await process_frame
	print("CURACION: %d comprobaciones, %d fallos" % [comprobaciones, fallos])
	quit(1 if fallos > 0 else 0)
