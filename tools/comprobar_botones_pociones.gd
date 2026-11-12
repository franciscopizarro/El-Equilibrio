extends SceneTree
var comprobaciones := 0
var fallos := 0
var solicitudes_mana := 0

func _initialize() -> void:
	call_deferred("ejecutar")

func comprobar(condicion: bool, mensaje: String) -> void:
	comprobaciones += 1
	if not condicion:
		fallos += 1
		push_error(mensaje)

func _solicitar_mana() -> void:
	solicitudes_mana += 1

func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	var nivel = load("res://scenes/levels/nivel_1.tscn").instantiate()
	root.add_child(nivel)
	current_scene = nivel
	var jugador = nivel.player
	jugador.set_physics_process(false)
	jugador.curacion.set_physics_process(false)
	jugador.health = jugador.vida_maxima * 0.1
	comprobar(jugador.add_item("pocion_curacion", 1, null, false), "Preparar poción")
	var controles = nivel.gameplay_flow._touch_controls
	controles.set_controls_enabled(true)
	var vida: Button = controles.get_node("Interfaz/BotonCuracion")
	var mana: Button = controles.get_node("Interfaz/BotonMana")
	controles.mana_solicitado.connect(_solicitar_mana)
	await process_frame
	comprobar(vida.is_visible_in_tree() and mana.is_visible_in_tree(), "Ambos botones visibles")
	comprobar(not vida.get_global_rect().intersects(mana.get_global_rect()), "Botones separados")
	var punto_vida := vida.get_global_rect().get_center()
	var punto_mana := mana.get_global_rect().get_center()
	comprobar(controles._button_at(punto_vida) == vida and controles._button_at(punto_mana) == mana, "Identificación correcta de botones")
	controles._begin_pointer(punto_vida, 1)
	comprobar(jugador.curacion.tiempo_restante == 6, "Botón táctil inicia la curación")
	comprobar(jugador.curacion.obtener_resumen().cargas == 3, "Botón consume exactamente un uso")
	controles._begin_pointer(punto_vida, 1)
	comprobar(jugador.curacion.obtener_resumen().cargas == 3, "Mantener presionado no repite el uso")
	controles._end_pointer(1)
	comprobar(not vida.button_pressed, "Botón se libera al soltar")
	controles._begin_pointer(punto_mana, 2)
	controles._end_pointer(2)
	comprobar(solicitudes_mana == 1, "Maná emite la señal preparada")
	comprobar(jugador.curacion.obtener_resumen().cargas == 3, "Maná no consume pociones de curación")
	controles.set_inventory_mode(true)
	comprobar(not vida.visible and not mana.visible, "Ambos se ocultan durante inventario")
	controles._begin_pointer(punto_vida, 3)
	comprobar(not controles.active_pointers.has(3), "Botones ocultos no reciben pulsaciones")
	controles.set_inventory_mode(false)
	controles.set_controls_enabled(false)
	controles._begin_pointer(punto_mana, 4)
	comprobar(not controles.active_pointers.has(4) and solicitudes_mana == 1, "Desactivar controles evita pulsaciones invisibles")
	# Las pilas guardan cada frasco y sus cargas aunque compartan casilla.
	comprobar(jugador.add_item("pocion_curacion", 2, null, false), "Añadir dos frascos completos a una pila")
	jugador.curacion.avanzar(6.0)
	for uso in range(3):
		jugador.health = jugador.vida_maxima * 0.1
		comprobar(jugador.curacion.usar(), "Terminar el frasco parcialmente usado")
		jugador.curacion.avanzar(6.0)
	comprobar(jugador.inventory_component.get_quantity("pocion_curacion") == 2 and jugador.curacion.obtener_resumen().cargas == 4, "Agotar un frasco conserva dos completos y selecciona el siguiente")
	comprobar(jugador.add_item("espada_nahui", 23, null, false), "Llenar la mochila alrededor de la pila de pociones")
	jugador.health = jugador.vida_maxima * 0.1
	comprobar(not jugador.curacion.usar() and jugador.inventory_component.get_quantity("pocion_curacion") == 2 and jugador.curacion.obtener_resumen().cargas == 4, "Separar un frasco en mochila llena no pierde cargas ni objetos")
	print("BOTONES_POCIONES: %d comprobaciones, %d fallos" % [comprobaciones, fallos])
	quit(1 if fallos > 0 else 0)
