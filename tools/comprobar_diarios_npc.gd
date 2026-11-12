extends SceneTree
const SAVE = preload("res://scripts/game_save_database.gd")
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
	var nivel = load("res://scenes/levels/nivel_1.tscn").instantiate()
	root.add_child(nivel)
	current_scene = nivel
	await physics_frame
	await physics_frame
	var a = nivel.get_node("NPCs/Tarek")
	var b = nivel.get_node("NPCs/Sira")
	var lejano = nivel.get_node("NPCs/Lina")
	var jugador = nivel.get_node("Nahui")
	jugador.set_physics_process(false)
	var gestor = a._quest_manager
	comprobar(a.diario != b.diario, "Diarios por instancia")
	comprobar(a.diario.conoce("sello_cripta") and not b.diario.conoce("sello_cripta"), "Oficios tienen conocimientos iniciales propios")
	comprobar(b.diario.conoce("guardiana_enferma"), "Sira conoce enfermedad")
	comprobar(nivel.get_node("Guardiana/Diario").conoce("guardiana_enferma"), "Guardiana conserva su diario")
	gestor.flags["fruit_taken"] = true
	comprobar(not a.conoce_hecho_social("fruit_taken") and not b.conoce_hecho_social("fruit_taken"), "Hecho global no implica conocimiento")
	var tema = load("res://data/conversaciones_ambientales/fruta_recuperada.tres")
	comprobar(not tema.admite(a.rol_social(), b.rol_social(), a.conoce_hecho_social), "Ignorancia impide hablar de la fruta")
	var origen := Node2D.new()
	nivel.add_child(origen)
	origen.global_position = a.global_position + Vector2(20,0)
	b.global_position = a.global_position + Vector2(1000,0)
	gestor.notificar_suceso("fruit_taken", origen)
	comprobar(a.diario.conoce("fruit_taken"), "Testigo próximo aprende")
	comprobar(a.diario.obtener_recuerdo("fruit_taken").tipo == "visto", "Distingue testimonio directo")
	comprobar(not b.diario.conoce("fruit_taken") and not lejano.diario.conoce("fruit_taken"), "Lejanos no se enteran")
	var cantidad: int = a.diario.registros.size()
	comprobar(not a.diario.registrar("fruit_taken", "visto", "otra vez") and a.diario.registros.size() == cantidad, "Evita registros repetidos")
	b.global_position = a.global_position + Vector2(85,0)
	var social = a.vida_social
	social._descanso = 0.0
	b.vida_social._descanso = 0.0
	comprobar(social.iniciar_conversacion(b.vida_social), "Testigo comparte su noticia")
	comprobar(b.diario.conoce("fruit_taken"), "Aprende al escuchar la línea informativa")
	var recuerdo: Dictionary = b.diario.obtener_recuerdo("fruit_taken")
	comprobar(recuerdo.tipo == "oido" and recuerdo.fuente == a.id_personaje, "Guarda rumor y fuente")
	comprobar(not a.diario.registrar("fruit_taken", "oido", b.id_personaje), "Rumor no sobrescribe lo visto")
	comprobar(b.diario.registrar("fruit_taken", "visto", "comprobado"), "Testimonio confirma rumor")
	comprobar(b.diario.obtener_recuerdo("fruit_taken").tipo == "visto", "Actualiza certeza")
	social.cancelar()
	comprobar(not a.diario.contar_a(b.diario, "fruit_refused"), "No transmite hechos desconocidos")
	# Solo se transmite lo pronunciado, también a terceros que oyen de cerca.
	var tercero = load("res://scenes/characters/npc_1.tscn").instantiate()
	tercero.id_personaje = "testigo_cercano"
	tercero.perfil_personaje = load("res://data/npcs/generic_villager.tres")
	nivel.get_node("NPCs").add_child(tercero)
	tercero.global_position = a.global_position + Vector2(130,0)
	tercero.set_physics_process(false)
	tercero.configure_context(jugador, gestor)
	var perfil_anterior = social.perfil
	social.perfil = perfil_anterior.duplicate()
	var noticia = load("res://scripts/conversacion_ambiental.gd").new()
	noticia.lineas.assign(["Buen día.", "Hola.", "Tengo noticias del camino.", "Gracias por contármelo."])
	noticia.hechos_compartidos.assign(["noticia_del_camino"])
	noticia.turno_informativo = 2
	social.perfil.conversaciones.assign([noticia])
	a.diario.registrar("noticia_del_camino", "visto", "camino")
	social._descanso = 0.0
	b.vida_social._descanso = 0.0
	comprobar(social.iniciar_conversacion(b.vida_social), "Empieza conversación con dato en tercer turno")
	comprobar(not b.diario.conoce("noticia_del_camino") and not tercero.diario.conoce("noticia_del_camino"), "No aprenden frases futuras")
	social._actualizar_conversacion(social.perfil.segundos_por_linea)
	comprobar(not tercero.diario.conoce("noticia_del_camino"), "Saludo no difunde la noticia")
	social._actualizar_conversacion(social.perfil.segundos_por_linea)
	comprobar(b.diario.conoce("noticia_del_camino") and tercero.diario.conoce("noticia_del_camino"), "Interlocutor y tercero aprenden la noticia pronunciada")
	comprobar(tercero.diario.obtener_recuerdo("noticia_del_camino").fuente == a.id_personaje, "Tercero registra a quien escuchó")
	social.cancelar()
	social.perfil = perfil_anterior
	tercero.free()

	# Oír un ataque conduce a apartarse, sin volver hostil al oyente.
	a.diario.registrar("agresion_nahui", "visto", "Nahui")
	comprobar(a.diario.contar_a(b.diario, "agresion_nahui"), "Se transmite advertencia")
	jugador.global_position = b.global_position + Vector2(50,0)
	comprobar(b.agresor_conocido_cercano(170.0) == jugador and not b.es_hostil, "Rumor provoca precaución, no combate")
	b.vida_social.obtener_velocidad(0.1)
	comprobar(b.vida_social._en_precaucion, "La memoria cambia el comportamiento")
	jugador.global_position.x += 2000
	b.vida_social.obtener_velocidad(0.1)
	comprobar(not b.vida_social._en_precaucion, "Sale de alerta al alejarse agresor")
	# La pared impide presenciar una noticia.
	var pared := StaticBody2D.new()
	var colision := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(12,200)
	colision.shape = forma
	pared.add_child(colision)
	nivel.add_child(pared)
	pared.global_position = b.global_position + Vector2(50,-40)
	origen.global_position = b.global_position + Vector2(100,0)
	await physics_frame
	gestor.notificar_suceso("fruit_refused", origen)
	comprobar(not b.diario.conoce("fruit_refused"), "Pared bloquea percepción")
	pared.free()
	# Datos no confirmados no se adoptan si falla el guardado.
	SAVE.writes_suspended = true
	comprobar(not b.diario.registrar("noticia_temporal", "oido", "prueba") and not b.diario.conoce("noticia_temporal"), "Fallo de guardado no altera memoria")
	SAVE.writes_suspended = false
	var id_guardado: String = b.id_personaje
	var copia = load("res://scenes/characters/npc_1.tscn").instantiate()
	copia.id_personaje = id_guardado
	copia.perfil_personaje = b.perfil_personaje
	root.add_child(copia)
	copia.set_physics_process(false)
	comprobar(copia.diario.conoce("agresion_nahui") and copia.diario.conoce("fruit_taken"), "Recarga conserva diario individual")
	comprobar(copia.diario.obtener_recuerdo("agresion_nahui").fuente == a.id_personaje, "Recarga conserva fuentes")
	copia.free()
	comprobar(not lejano.diario.conoce("agresion_nahui"), "No comparte memoria entre NPCs")
	origen.free()
	nivel.free()
	print("DIARIOS_NPC: %d comprobaciones, %d fallos" % [total,fallos])
	quit(1 if fallos else 0)
