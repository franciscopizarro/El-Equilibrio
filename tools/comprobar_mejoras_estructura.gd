extends SceneTree
## Ejecutar únicamente con APPDATA y LOCALAPPDATA temporales.
const SAVE = preload("res://scripts/game_save_database.gd")
const CALCULO = preload("res://scripts/calculo_combate.gd")
const ALMACEN = preload("res://scripts/almacen_objetos.gd")
const PROGRESO = preload("res://scripts/controlador_progreso_nivel.gd")
var fallos := 0
var comprobaciones := 0
var avisos_pausa := 0

class Banderas extends Node:
	var datos: Dictionary = {}
	func has_flag(clave: String) -> bool: return bool(datos.get(clave, false))
	func set_flag(clave: String) -> void: datos[clave] = true

func _initialize() -> void:
	call_deferred("ejecutar")

func comprobar(condicion: bool, mensaje: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(mensaje)

func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		push_error("Se requiere un directorio temporal aislado para estas pruebas.")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	comprobar(CALCULO.calcular(20, 0, 0, 5, 10, 10) == 15, "Daño base")
	comprobar(CALCULO.calcular(20, 0, 0, 5, 20, 10) == 5, "Más agilidad del defensor reduce el daño")
	comprobar(CALCULO.calcular(20, 0, 0, 5, 10, 20) == 25, "Más agilidad del atacante aumenta el daño")
	comprobar(CALCULO.calcular(1, 0, 0, 100, 10, 10) == 0, "Daño nunca negativo")
	var banderas := Banderas.new()
	var progreso := PROGRESO.new()
	# La referencia tipada usa el gestor real; la puerta puede faltar o estar abierta.
	var gestor = load("res://scripts/quest_manager.gd").new()
	root.add_child(gestor)
	progreso.gestor_misiones = gestor
	progreso._on_miniboss_defeated()
	comprobar(gestor.has_flag("chief_defeated"), "La derrota se registra sin puerta")
	var puerta = load("res://scenes/props/cave_gate.tscn").instantiate()
	root.add_child(puerta)
	puerta.open()
	progreso._gate = puerta
	gestor.flags.erase("chief_defeated")
	progreso._on_miniboss_defeated()
	comprobar(gestor.has_flag("chief_defeated"), "La derrota se registra con puerta abierta")
	puerta.free()
	progreso.free()
	gestor.free()
	banderas.free()
	comprobar(SAVE.guardar_secciones({"inventory": {"espada_nahui": 2}, "inventory_instances": {}, "equipment": {}, "equipment_instances": {}}), "Preparación de guardado antiguo")
	var jugador = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(jugador)
	jugador.set_physics_process(false)
	jugador.get_node("Camera2D").enabled = false
	var mochila: InventoryComponent = jugador.inventory_component
	var equipo: EquipmentComponent = jugador.equipment_component
	var entradas := mochila.get_inventory_entries()
	comprobar(entradas.size() == 2, "Migración de dos armas no apilables")
	var primera := str(entradas[0].instance_id)
	var segunda := str(entradas[1].instance_id)
	comprobar(not primera.is_empty() and primera != segunda, "Identidades distintas para piezas iguales")
	comprobar(mochila.actualizar_estado_pieza(primera, 42, 2), "Estado individual editable")
	comprobar(equipo.equip_item(primera), "Equipar la pieza elegida")
	comprobar(str(equipo.obtener_pieza_equipada("arma").instance_id) == primera, "Equipamiento conserva identidad")
	comprobar(float(equipo.obtener_pieza_equipada("arma").durabilidad) == 42, "Equipamiento conserva durabilidad")
	comprobar(mochila.add_item("casco_cuero", 23), "Llenar las 24 casillas")
	comprobar(not equipo.unequip_slot("arma"), "Desequipar con mochila llena no pierde la pieza")
	comprobar(equipo.equip_item(segunda), "Intercambiar piezas iguales con mochila llena")
	comprobar(str(equipo.obtener_pieza_equipada("arma").instance_id) == segunda, "Intercambio selecciona la segunda copia")
	comprobar(float(mochila.get_item_definition(primera).durabilidad) == 42, "La primera copia vuelve intacta")
	comprobar(not mochila.add_item("casco_cuero"), "Rechazo por capacidad")
	var antes := FileAccess.get_file_as_string(SAVE.SAVE_FILE)
	SAVE.writes_suspended = true
	comprobar(not equipo.equip_item(primera), "Fallo de guardado cancela equipamiento")
	comprobar(str(equipo.obtener_pieza_equipada("arma").instance_id) == segunda, "Fallo conserva equipo original")
	comprobar(not mochila.remove_item(primera), "Fallo de guardado cancela retirada")
	SAVE.writes_suspended = false
	comprobar(FileAccess.get_file_as_string(SAVE.SAVE_FILE) == antes, "Fallo conserva archivo anterior")
	var comerciante = load("res://scripts/merchant_inventory_component.gd").new()
	comerciante.perfil_stock = load("res://data/merchant_stock/inventario_comerciante.tres")
	root.add_child(comerciante)
	comerciante._gold = 1000
	jugador.gold = 1000
	jugador._save_player_state()
	var oro_antes: int = jugador.gold
	comprobar(not comerciante.buy_item(jugador, "casco_cuero"), "Compra con mochila llena rechazada")
	comprobar(jugador.gold == oro_antes, "Compra rechazada conserva oro")
	comprobar(comerciante.sell_item(jugador, "espada_nahui", 1, primera), "Vender una copia concreta")
	var vendida: Dictionary = comerciante._almacen.obtener_pieza(primera)
	comprobar(float(vendida.get("durabilidad", 0)) == 42 and int(vendida.get("nivel_mejora", 0)) == 2, "La venta conserva datos individuales")
	comprobar(comerciante.buy_item(jugador, "espada_nahui", 1, primera), "Recomprar la misma copia")
	comprobar(str(mochila.get_item_definition(primera).instance_id) == primera, "La recompra conserva identidad")
	antes = FileAccess.get_file_as_string(SAVE.SAVE_FILE)
	oro_antes = jugador.gold
	SAVE.writes_suspended = true
	comprobar(not comerciante.sell_item(jugador, "espada_nahui", 1, primera), "Venta cancelada si falla persistencia")
	SAVE.writes_suspended = false
	comprobar(jugador.gold == oro_antes and mochila.has_item(primera), "Venta cancelada conserva objetos y oro")
	comprobar(FileAccess.get_file_as_string(SAVE.SAVE_FILE) == antes, "Venta cancelada conserva guardado")
	var pantalla = load("res://scenes/ui/inventory_screen.tscn").instantiate()
	root.add_child(pantalla)
	pantalla.bind_player(jugador)
	pantalla.refresh()
	comprobar(pantalla.get_node_or_null("Objeto_24/Icono") != null, "Casilla 24 editable")
	comprobar(pantalla.get_node_or_null("Equipo_08_Casilla/Icono") != null, "Equipo usa casilla compartida")
	var mercado = load("res://scenes/ui/pantalla_mercado.tscn").instantiate()
	root.add_child(mercado)
	mercado.bind(jugador, comerciante)
	mercado.open()
	var identidad_casilla: int = mercado._player_items.get_child(0).get_instance_id()
	mercado._select_item(primera, false)
	mercado._trade_selected()
	await process_frame
	await process_frame
	comprobar(not mochila.has_item(primera), "Mercado vende la copia seleccionada")
	comprobar(mercado._player_items.get_child(0).get_instance_id() == identidad_casilla, "Mercado reutiliza controles")
	comprobar(mercado._player_items.get_child_count() == 24, "Mercado mantiene 24 casillas")
	mercado._select_item(primera, true)
	mercado._trade_selected()
	await process_frame
	comprobar(mochila.has_item(primera), "Mercado recompra copia seleccionada")
	mercado._close()
	var pausa = load("res://scenes/ui/menu_pausa.tscn").instantiate()
	root.add_child(pausa)
	pausa.save_requested.connect(_guardar_solicitado)
	pausa.show_menu()
	pausa.get_node("Panel/Opciones/Guardar").pressed.emit()
	comprobar(avisos_pausa == 1 and pausa.visible, "Pausa editable conserva acciones")
	var selector = load("res://scenes/ui/selector_partidas.tscn").instantiate()
	root.add_child(selector)
	selector.show_slots(true)
	comprobar(not selector.get_node("Panel/Opciones/Ranura1").disabled, "Selector permite guardar")
	selector.show_slots(false)
	comprobar(selector.get_node("Panel/Opciones/Ranura1").disabled, "Selector desactiva ranura vacía")
	jugador._save_player_state()
	comprobar(SAVE.save_slot(1, Vector2(500, 500)), "Guardado completo de ranura")
	comprobar(SAVE.load_slot(1), "Carga de ranura")
	pantalla.free()
	mercado.free()
	selector.free()
	pausa.free()
	comerciante.free()
	jugador.free()
	var recargado = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(recargado)
	recargado.set_physics_process(false)
	SAVE.writes_suspended = false
	comprobar(recargado.inventory_component.has_item(primera), "Carga conserva identidad de mochila")
	comprobar(float(recargado.inventory_component.get_item_definition(primera).durabilidad) == 42, "Carga conserva desgaste")
	comprobar(str(recargado.equipment_component.obtener_pieza_equipada("arma").instance_id) == segunda, "Carga conserva equipo individual")
	recargado.free()
	var nivel = load("res://scenes/levels/nivel_1.tscn").instantiate()
	root.add_child(nivel)
	comprobar(is_instance_valid(nivel.player) and is_instance_valid(nivel.hud), "Nivel principal conecta personaje e interfaz")
	await nivel.level_transitions.enter_water_temple(load("res://scenes/levels/water_temple.tscn"))
	comprobar(nivel.in_water_temple, "Entrada al templo")
	await nivel.leave_water_temple()
	comprobar(not nivel.in_water_temple, "Salida del templo")
	await nivel._enter_merchant_shop(load("res://scenes/levels/tienda_del_valle.tscn"))
	comprobar(nivel.in_merchant_shop, "Entrada a tienda")
	await nivel._leave_merchant_shop()
	comprobar(not nivel.in_merchant_shop, "Salida de tienda")
	nivel.free()
	await process_frame
	print("MEJORAS_ESTRUCTURA: %d comprobaciones, %d fallos" % [comprobaciones, fallos])
	quit(1 if fallos > 0 else 0)

func _guardar_solicitado() -> void:
	avisos_pausa += 1
