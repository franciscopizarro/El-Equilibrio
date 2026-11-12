extends SceneTree
var total := 0
var fallos := 0
func comprobar(valor: bool, texto: String) -> void:
	total += 1
	if not valor:
		fallos += 1
		push_error(texto)
func _initialize() -> void:
	call_deferred("ejecutar")
func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	TranslationServer.set_locale("es")
	var nivel = load("res://scenes/levels/nivel_1.tscn").instantiate()
	root.add_child(nivel)
	current_scene = nivel
	await physics_frame
	await physics_frame
	var a = nivel.get_node("NPCs/Tarek/VidaSocial")
	var b = nivel.get_node("NPCs/Sira/VidaSocial")
	var hud = load("res://scenes/ui/hud.tscn").instantiate()
	root.add_child(hud)
	var jugador = nivel.get_node("Nahui")
	jugador.set_physics_process(false)
	hud.bind_character(jugador)
	var panel = hud.get_node("Interfaz/DialogosAmbientales")
	panel.set_process(false)
	comprobar(not panel.visible, "Sin conversaciones no muestra cuadro")
	b._personaje.global_position = a._personaje.global_position + Vector2(80,0)
	a._descanso = 0.0
	b._descanso = 0.0
	comprobar(a.iniciar_conversacion(b), "Inicia charla autónoma")
	jugador.global_position = a._personaje.global_position + Vector2(0,-10)
	var banderas: Dictionary = a._personaje._quest_manager.flags.duplicate(true)
	panel.refrescar()
	comprobar(panel.visible and panel.conversacion.text.length() > 0, "Se lee sin interactuar")
	comprobar(not paused, "Leer no pausa el juego")
	comprobar(panel.participantes.text.contains("Tarek") and panel.participantes.text.contains("Sira"), "Identifica participantes")
	comprobar(panel.conversacion.text.contains(TranslationServer.translate(a._tema.lineas[0])), "Muestra texto actual")
	comprobar(not panel.conversacion.text.contains(TranslationServer.translate(a._tema.lineas[1])), "No anticipa respuesta")
	comprobar(b.obtener_conversacion_ambiental().is_empty(), "No duplica diálogo del acompañante")
	a._actualizar_conversacion(a.perfil.segundos_por_linea)
	panel.refrescar()
	comprobar(panel.conversacion.text.contains("Sira") and panel.conversacion.text.contains("Tarek"), "Conserva contexto de ambos turnos")
	comprobar(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE and panel.conversacion.mouse_filter == Control.MOUSE_FILTER_IGNORE, "No captura ratón ni pantalla táctil")
	comprobar(a._personaje._quest_manager.flags == banderas, "Escuchar no modifica misiones")
	jugador.global_position.x += 2000
	panel.refrescar()
	comprobar(not panel.visible, "Se oculta al alejarse")
	jugador.global_position = a._personaje.global_position
	panel.refrescar()
	comprobar(panel.visible, "Puede acercarse durante conversación empezada")
	a._personaje.set_hostile(true)
	panel.refrescar()
	comprobar(not panel.visible and panel.conversacion.text.is_empty(), "Combate limpia el cuadro")
	a._personaje.set_hostile(false)
	a._descanso = 0.0
	b._descanso = 0.0
	a.iniciar_conversacion(b)
	panel.refrescar()
	paused = true
	panel.refrescar()
	comprobar(not panel.visible, "Pausa o diálogo principal oculta el cuadro")
	paused = false
	a._descanso = 0.0
	b._descanso = 0.0
	a.iniciar_conversacion(b)
	panel.refrescar()
	b._personaje.free()
	panel.refrescar()
	comprobar(not panel.visible, "Eliminación de un NPC no deja texto ni referencias inválidas")
	panel.enlazar(null)
	comprobar(not panel.visible, "Desconexión del jugador limpia la interfaz")
	hud.free()
	nivel.free()
	print("DIALOGOS_AMBIENTALES: %d comprobaciones, %d fallos" % [total,fallos])
	quit(1 if fallos else 0)
