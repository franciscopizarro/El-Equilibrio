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
func cuerpo_rectangular(padre: Node, posicion: Vector2, tamano: Vector2) -> StaticBody2D:
	var cuerpo := StaticBody2D.new()
	var colision := CollisionShape2D.new()
	var forma := RectangleShape2D.new()
	forma.size = tamano
	colision.shape = forma
	cuerpo.add_child(colision)
	padre.add_child(cuerpo)
	cuerpo.position = posicion
	return cuerpo
func escenario(nombre: String, desplazamiento: float, alto: float, techo: bool = false) -> Node:
	var zona := Node2D.new()
	zona.name = nombre
	root.add_child(zona)
	zona.position.x = desplazamiento
	cuerpo_rectangular(zona, Vector2(1000,600), Vector2(2000,40))
	if alto > 0.0:
		cuerpo_rectangular(zona, Vector2(300,580-alto*0.5), Vector2(40,alto))
	if techo:
		cuerpo_rectangular(zona, Vector2(310,465), Vector2(260,15))
	var npc = load("res://scenes/characters/npc_1.tscn").instantiate()
	npc.id_personaje = nombre
	npc.position = Vector2(200,576)
	zona.add_child(npc)
	npc.vida_social.perfil = load("res://data/vida_social/aldeano_curioso.tres").duplicate()
	var social = npc.vida_social
	social.perfil.probabilidad_curiosear = 0.0
	social._descanso = 10000.0
	social.estado = social.Estado.PASEO
	social._destino_x = desplazamiento+900
	social._tiempo_paseo = 60.0
	return npc
func ejecutar() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		quit(1)
		return
	var bajo = escenario("ObstaculoBajo",0,32)
	var alto = escenario("MuroAlto",2500,180)
	var techo = escenario("TechoBajo",5000,32,true)
	var mayor_x_bajo := 0.0
	var mayor_x_alto := 0.0
	var menor_x_alto := 9999.0
	var altura_salto := 0.0
	for cuadro in range(600):
		await physics_frame
		mayor_x_bajo = maxf(mayor_x_bajo,bajo.position.x)
		mayor_x_alto = maxf(mayor_x_alto,alto.position.x)
		menor_x_alto = minf(menor_x_alto,alto.position.x)
		altura_salto = maxf(altura_salto,576-bajo.position.y)
	comprobar(mayor_x_bajo > 360, "Supera caja baja en movimiento real")
	comprobar(altura_salto > 35, "Salta para salvar el obstáculo")
	comprobar(mayor_x_alto < 282, "No atraviesa muro alto")
	comprobar(menor_x_alto < 150, "Busca recorrido opuesto ante muro alto")
	comprobar(techo.position.x < 282, "No intenta atravesar techo bajo")
	comprobar(bajo.position.y < 600 and alto.position.y < 600, "Se mantienen sobre el terreno")
	print("Movimiento: bajo=%s, altura=%s, muro=[%s,%s]" % [mayor_x_bajo,altura_salto,menor_x_alto,mayor_x_alto])
	bajo.set_physics_process(false)
	alto.set_physics_process(false)
	techo.set_physics_process(false)
	var a = escenario("TemasYVisitas",8000,0)
	a.set_physics_process(false)
	var b = load("res://scenes/characters/npc_1.tscn").instantiate()
	b.id_personaje = "acompanante_temas"
	a.get_parent().add_child(b)
	b.position = a.position+Vector2(80,0)
	b.set_physics_process(false)
	b.vida_social.perfil = a.vida_social.perfil.duplicate()
	var social = a.vida_social
	social._descanso = 0
	b.vida_social._descanso = 0
	comprobar(social.iniciar_conversacion(b.vida_social), "Primera charla permitida")
	social.cancelar()
	social._descanso = 0
	b.vida_social._descanso = 0
	comprobar(social.elegir_tema(b.vida_social) == null, "No repite único tema reciente aunque vuelva a encontrarse")
	a.diario.avanzar_reloj_social(240)
	b.diario.avanzar_reloj_social(240)
	comprobar(social.elegir_tema(b.vida_social) == null, "El descanso con la misma persona es más largo")
	a.diario.avanzar_reloj_social(180)
	b.diario.avanzar_reloj_social(180)
	comprobar(social.elegir_tema(b.vida_social) != null, "Tema vuelve tras el descanso configurado")
	a.diario.anotar_tema("tema_prueba", b.id_personaje)
	a.diario.registrar("otra_novedad", "oido", "prueba")
	var copia = load("res://scenes/characters/npc_1.tscn").instantiate()
	copia.id_personaje = a.id_personaje
	root.add_child(copia)
	copia.set_physics_process(false)
	comprobar(not copia.diario.puede_tratar_tema("tema_prueba",b.id_personaje,240,420), "Guardar otro recuerdo y recargar conserva historial social")
	copia.free()
	var punto1 = load("res://scripts/punto_interes_npc.gd").new()
	var punto2 = load("res://scripts/punto_interes_npc.gd").new()
	a.get_parent().add_child(punto1)
	a.get_parent().add_child(punto2)
	punto1.position = a.position+Vector2(100,0)
	punto2.position = a.position+Vector2(300,0)
	punto1.id_interes = "ya_visitado"
	punto2.id_interes = "por_descubrir"
	a.diario.anotar_visita(punto1.clave_interes())
	social.perfil.probabilidad_curiosear = 1.0
	social._elegir_destino()
	comprobar(social._interes == punto2, "Prefiere lugar no visitado")
	a.global_position = punto2.global_position
	social._llegar()
	comprobar(a.diario.conoce_lugar(punto2.clave_interes()) and social.estado == social.Estado.OBSERVACION, "Observación registra visita")
	comprobar(a.diario.conoce("visita:" + punto2.clave_interes()), "El diario visible registra qué lugar observó")
	copia = load("res://scenes/characters/npc_1.tscn").instantiate()
	copia.id_personaje = a.id_personaje
	root.add_child(copia)
	copia.set_physics_process(false)
	comprobar(copia.diario.visita_reciente(punto2.clave_interes(),180), "Recargar conserva las visitas recientes")
	copia.free()
	social._elegir_destino()
	comprobar(social._interes == null, "No vuelve enseguida a los mismos lugares")
	social.perfil.probabilidad_curiosear = 0.0
	social.perfil.longitud_minima_recorrido = 900.0
	a.global_position.x = social._origen.x
	social._elegir_destino()
	comprobar(absf(social._destino_x-a.global_position.x) >= 900 and social._tiempo_paseo > 15, "Paseos largos tienen distancia mínima y tiempo suficiente")
	print("EXPLORACION_NPC: %d comprobaciones, %d fallos" % [total,fallos])
	for zona in root.get_children():
		if zona != self:
			zona.queue_free()
	quit(1 if fallos else 0)
