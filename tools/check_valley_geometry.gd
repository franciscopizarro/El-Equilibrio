extends SceneTree # Comprueba la geometría real del valle sin iniciar una partida ni modificar guardados.

var failures: Array[String] = [] # Acumula problemas concretos de geometría y cobertura.

func _initialize() -> void: # Espera a que el árbol pueda recibir cuerpos físicos.
	call_deferred("_run") # Ejecuta las comprobaciones después de inicializar el motor.

func _check(condition: bool, message: String) -> void: # Registra un requisito incumplido.
	if not condition: # Conserva todos los fallos para que la revisión sea completa.
		failures.append(message) # Guarda la descripción del problema.

func _height_at(points: PackedVector2Array, x: float) -> float: # Interpola la altura de un recorrido ordenado por X.
	for index in range(points.size() - 1): # Recorre cada segmento del contorno.
		var a := points[index] # Obtiene el inicio del segmento.
		var b := points[index + 1] # Obtiene su final.
		if b.x > a.x and x >= a.x and x <= b.x: # Descarta paredes verticales y tramos ajenos a la consulta.
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x)) # Devuelve la altura lineal exacta.
	return NAN # Señala una consulta fuera del recorrido.

func _run() -> void: # Mide la geometría, comprueba fondos y atraviesa el túnel con una cápsula.
	var main_script = load("res://scripts/main.gd") # Carga el código que utiliza el nivel real.
	if main_script == null or not main_script.can_instantiate(): # Detecta también errores de compilación del nivel.
		printerr("No se pudo cargar main.gd") # Informa por qué no puede continuar la medición.
		quit(1) # Devuelve un resultado de fallo al proceso que ejecutó la revisión.
		return # Detiene las comprobaciones sin usar una instancia inválida.
	var level: Node2D = main_script.new() # Consulta las funciones sin ejecutar la construcción de una partida.
	var cave: PackedVector2Array = level.call("_mapped_cave_boundary") # Obtiene la cueva ya transformada al mundo.
	var surfaces: Array = level.call("_terrain_surface_segments") # Recupera los bordes usados por las colisiones exteriores.
	var floor_points := cave.slice(0, 11) # Separa el suelo interior de la cripta.
	var roof_points := cave.slice(12) # Separa el techo elevado y la entrada.
	roof_points.reverse() # Ordena el techo de izquierda a derecha para medir distancias.
	var min_clearance := INF # Busca el menor espacio vertical real.
	for point in floor_points + roof_points: # Comprueba todos los cambios de pendiente de ambos contornos.
		if point.x >= roof_points[0].x and point.x < roof_points[-1].x: # Omite el cierre vertical posterior.
			min_clearance = minf(min_clearance, _height_at(floor_points, point.x) - _height_at(roof_points, point.x)) # Mide la separación entre techo y piso.
	_check(min_clearance >= 110.0, "La cripta tiene menos de 110 unidades de altura libre.") # Garantiza margen para el cuerpo de 75.
	_check(Geometry2D.triangulate_polygon(level.call("_terrain_solid_points")).size() > 0, "El terreno sólido no puede triangularse.") # Detecta un contorno que impida dibujar el terreno.
	_check(surfaces[0][-1].is_equal_approx(cave[0]) and surfaces[1][0].is_equal_approx(cave[-1]), "La boca no coincide con el terreno.") # Evita grietas entre dibujo y colisión.
	for points in surfaces: # Comprueba el anclaje de actores sobre los nuevos tramos.
		for point in points: # Consulta cada extremo de la superficie física.
			_check(absf(float(level.call("_terrain_y", point.x)) - point.y) < 0.01, "Altura de apoyo distinta de la colisión.") # Detecta el uso de un perfil de terreno antiguo.
	for view_size in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1680, 720), Vector2(1280, 1024)]: # Incluye formatos 16:9, 20:9, 21:9 y una ventana alta.
		for factor in [0.16, 0.38]: # Examina ambos planos de paralaje.
			var layer := Node2D.new() # Crea un plano aislado para consultar su encuadre.
			var sprite := Sprite2D.new() # Usa el mismo tipo de nodo que el nivel.
			sprite.texture = load("res://assets/environment/parallax_fondo_lejano.png") if factor == 0.16 else load("res://assets/environment/parallax_bosque_intermedio.png") # Comprueba las texturas reales.
			layer.add_child(sprite) # Prepara la jerarquía esperada por el ajuste de cobertura.
			for left in [0.0, (5400.0 - view_size.x) * 0.5, 5400.0 - view_size.x]: # Examina inicio, centro y final del recorrido.
				for top in [minf(0.0, (900.0 - view_size.y) * 0.5), maxf(0.0, 900.0 - view_size.y)]: # Incluye los extremos verticales de cámara.
					var center: Vector2 = Vector2(left, top) + view_size * 0.5 # Convierte el encuadre en centro de cámara.
					level.call("_fit_parallax_layer", layer, factor, center, view_size) # Aplica la misma función que utiliza el juego.
					var origin := layer.position + sprite.position # Obtiene la esquina de la imagen en mundo.
					var end := origin + sprite.texture.get_size() * sprite.scale # Obtiene el límite opuesto del fondo.
					_check(origin.x <= left + 0.01 and end.x >= left + view_size.x - 0.01 and origin.y <= top + 0.01 and end.y >= top + view_size.y - 0.01, "Un fondo deja un borde del encuadre sin cubrir.") # Verifica cobertura completa.
					_check(is_equal_approx(sprite.scale.x, sprite.scale.y), "Un fondo deforma la imagen.") # Exige proporciones uniformes.
			layer.free() # Libera los nodos usados para comprobar este plano.
	for length in [22.0, 61.45, 391.5]: # Incluye piezas cortas, pendientes cortas y una pieza completa.
		var tile: Sprite2D = level.call("_make_terrain_tile", Rect2(20, 140, 435, 90), Vector2.ZERO, Vector2(length, 0), Vector2.RIGHT) # Construye una pieza con la función del juego.
		_check(is_equal_approx(tile.scale.x, tile.scale.y) and absf(tile.get_rect().size.x * tile.scale.x - length) <= 0.91, "El borde estira la textura o excede su tramo.") # Comprueba escala uniforme y tolera un píxel del redondeo interno de Sprite2D (0,9 unidades).
		tile.free() # Libera la pieza de revisión.
	var fixture := Node2D.new() # Prepara un mundo físico independiente de la partida.
	root.add_child(fixture) # Incorpora los cuerpos al espacio de física.
	var ground := StaticBody2D.new() # Agrupa suelo y techo reales de la cueva.
	fixture.add_child(ground) # Activa las colisiones que se añadirán al cuerpo.
	level.call("_add_collision_segments", ground, floor_points) # Construye el piso con los mismos segmentos del nivel.
	level.call("_add_collision_segments", ground, roof_points) # Construye el techo elevado sin crear una pared en la boca.
	var body := CharacterBody2D.new() # Representa únicamente la física del jugador.
	var collider := CollisionShape2D.new() # Prepara su cápsula de colisión.
	var capsule := CapsuleShape2D.new() # Usa las dimensiones actuales del protagonista.
	capsule.radius = 18.0 # Conserva el ancho físico de 36.
	capsule.height = 75.0 # Conserva la altura física real.
	collider.shape = capsule # Asigna la cápsula al cuerpo de prueba.
	collider.position.y = -33.5 # Reproduce la base local situada en Y=4.
	body.add_child(collider) # Incorpora la forma física al cuerpo.
	body.floor_max_angle = deg_to_rad(78.0) # Usa la tolerancia a pendientes del protagonista.
	body.floor_snap_length = 24.0 # Usa su ajuste al suelo.
	var start_x := roof_points[0].x + 40.0 # Sitúa al jugador junto al estrechamiento de entrada.
	var goal_x := cave[8].x # Usa como destino la posición horizontal del altar.
	body.position = Vector2(start_x, _height_at(floor_points, start_x) - 4.5) # Coloca los pies sobre el suelo y dentro del túnel.
	fixture.add_child(body) # Activa el personaje en el espacio de física.
	var visited_altar := false # Registra si consiguió atravesar toda la zona de acceso.
	for target_x in [goal_x, start_x]: # Recorre el túnel hacia el altar y de regreso.
		for step in range(1100): # Limita la duración si un obstáculo inesperado bloquea al personaje.
			await physics_frame # Avanza con pasos físicos reales del motor.
			var direction := signf(target_x - body.position.x) # Apunta al extremo actual del recorrido.
			body.velocity = Vector2(direction * 130.0, body.velocity.y + 980.0 / 60.0) # Aplica movimiento y gravedad sin teletransportar la cápsula.
			body.move_and_slide() # Resuelve los contactos con piso y techo.
			if absf(target_x - body.position.x) < 4.0: # Detecta que llegó al extremo esperado.
				break # Continúa con el regreso o termina el recorrido.
		_check(absf(target_x - body.position.x) < 4.0, "La cápsula no logró recorrer el túnel.") # Detecta bloqueos físicos reales.
		if target_x == goal_x: # Guarda el resultado de la ida.
			visited_altar = absf(goal_x - body.position.x) < 4.0 # Confirma el acceso a la cámara de la fruta.
	var bounds := Rect2(cave[0], Vector2.ZERO) # Prepara la envolvente exacta de la nueva cueva.
	var cave_json: Array = [] # Exporta las medidas para actualizar el plano documental.
	for point in cave: # Recorre el contorno definitivo.
		bounds = bounds.expand(point) # Amplía la caja envolvente con cada vértice.
		cave_json.append([point.x, point.y]) # Conserva coordenadas precisas para el plano.
	var surface_json: Array = [] # Prepara los tramos exteriores medidos.
	for points in surfaces: # Recorre los bordes físicos del valle.
		var segment_json: Array = [] # Prepara un tramo de superficie.
		for point in points: # Lee sus puntos de apoyo.
			segment_json.append([point.x, point.y]) # Exporta cada coordenada de mundo.
		surface_json.append(segment_json) # Añade el tramo al informe.
	var report := {"world_width": 5400, "camera_zoom": 1.0, "view_16_9": [1280,720], "cave": cave_json, "surfaces": surface_json, "cave_bounds": [bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y], "minimum_clearance": min_clearance, "capsule": [36,75], "visited_altar": visited_altar, "returned": absf(start_x-body.position.x)<4.0, "failures": failures} # Resume medidas y resultados.
	var output := FileAccess.open("res://docs/medidas_valle_actuales.json", FileAccess.WRITE) # Guarda la medición reproducible dentro de la documentación.
	output.store_string(JSON.stringify(report, "\t")) # Escribe el informe con formato legible.
	output.close() # Completa la escritura antes de cerrar el proceso.
	print(JSON.stringify(report)) # Permite inspeccionar el resultado desde la terminal.
	fixture.free() # Elimina los cuerpos físicos temporales.
	level.free() # Libera la instancia de consulta que nunca inició una partida.
	quit(0 if failures.is_empty() else 1) # Devuelve el estado final de la comprobación.



