extends Node2D
## Una sola zona lateral en memoria. Las conexiones guardan IDs, no PackedScenes.
const Progress = preload("res://scripts/temple_progress.gd")
signal exit_requested
signal zone_requested(zone_id: String, entrance: String)
@export_enum("umbral", "pendulos", "santuario", "jardin", "ecos", "corazon") var zone_id := "umbral"
@export var zone_title := "El Umbral Olvidado"
@export var stone_color := Color("354b50")
var player: CharacterBody2D
var temple_hud: CanvasLayer
var objective_label: Label
var prompt_label: Label
var objects: Array[Dictionary] = []
var state: Dictionary = {}
var clock := 0.0
var notice_time := 0.0
var history: Array[Dictionary] = []
var echo_position := Vector2.ZERO
var echo_active := false
var hazards: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var mechanism_nodes: Array[Node2D] = []
var boss_clock := 0.0
var boss_cycle := -1
var entry_position := Vector2(140, 620)
var _busy := false
var _water_nodes: Array[Node2D] = []
var _garden_bridge: Node2D
var _past_bridge: Node2D
var past_until := 0.0
var pendulum_pause_until := 0.0
var standalone := false

func configure(character: CharacterBody2D) -> void:
	player = character

func _ready() -> void:
	state = Progress.read()
	_build_architecture()
	_build_zone()
	_build_hud()
	_apply_state()
	# F6 permite probar cada escena por separado, con el mismo personaje del juego.
	if player == null and get_tree().current_scene == self:
		standalone = true
		player = load("res://scenes/characters/nahui.tscn").instantiate()
		add_child(player)
		player.temple_context = self
		var camera := player.get_node("Camera2D") as Camera2D
		var settings := get_node("ConfiguracionCamara") as Camera2D
		camera.zoom = settings.zoom
		camera.limit_left = settings.limit_left
		camera.limit_right = settings.limit_right
		camera.limit_top = settings.limit_top
		camera.limit_bottom = settings.limit_bottom
		enter_from("")
		exit_requested.connect(func(): get_tree().change_scene_to_file("res://scenes/levels/nivel_1.tscn"))
		zone_requested.connect(func(id: String, _entrance: String): get_tree().change_scene_to_file(Progress.PATHS[id]))

func _unhandled_input(event: InputEvent) -> void:
	if standalone and event.is_action_pressed("interact"):
		interact()

func _build_architecture() -> void:
	if has_node("FondoTemplo"):
		return
	var background := Polygon2D.new()
	background.name = "FondoTemplo"
	background.polygon = PackedVector2Array([Vector2(0, -100), Vector2(2000, -100), Vector2(2000, 900), Vector2(0, 900)])
	background.color = Color("101d29")
	background.z_index = -10
	add_child(background)
	for x in range(80, 2000, 180):
		var pillar := Polygon2D.new()
		pillar.polygon = PackedVector2Array([Vector2(x, 200), Vector2(x + 60, 200), Vector2(x + 60, 720), Vector2(x, 720)])
		pillar.color = stone_color.darkened(0.6)
		pillar.z_index = -8
		add_child(pillar)
		_label("◇\n╬\n◇", Vector2(x + 15, 280), 30, Color("4c7778"))
	if zone_id == "jardin":
		_platform("SueloOeste", Vector2(0, 620), Vector2(1040, 140))
		_platform("SueloEste", Vector2(1320, 620), Vector2(680, 140))
	else:
		_platform("Suelo", Vector2(0, 620), Vector2(2000, 140))
	_platform("LimiteOeste", Vector2(-40, 0), Vector2(40, 800))
	_platform("LimiteEste", Vector2(2000, 0), Vector2(40, 800))

func _build_zone() -> void:
	match zone_id:
		"umbral":
			_portal("Valle", Vector2(110, 620), "valle")
			for i in range(3):
				_object("runa_%d" % i, ["Brote", "Luna", "Cauce"][i], Vector2(410 + i * 190, 620), "rune", {"index": i})
			_portal("Sala de los Péndulos", Vector2(1080, 620), "pendulos", "runas")
			_portal("Jardín de las Raíces", Vector2(1480, 620), "jardin", "runas")
			_object("secreto_umbral", "Raíz sellada · bendición", Vector2(1680, 620), "secret")
			_portal("Atajo al Corazón", Vector2(1870, 620), "corazon", "atajo_corazon")
		"pendulos":
			_portal("Umbral", Vector2(110, 620), "umbral")
			_object("placa", "Mantén la placa: detiene los péndulos", Vector2(400, 620), "plate")
			for i in range(3):
				hazards.append({"origin": Vector2(700 + i * 250, 420), "position": Vector2.ZERO, "phase": i * 1.6})
			for i in range(4):
				_platform("Escalon%d" % i, Vector2(590 + i * 180, 580 - (i % 2) * 40), Vector2(100, 16), true)
			_object("disco", "Disco solar · alinea la luz hacia arriba", Vector2(1460, 620), "disc")
			_portal("Santuario Sumergido", Vector2(1820, 620), "santuario", "disco")
		"santuario":
			_portal("Péndulos", Vector2(110, 620), "pendulos")
			_object("valvula", "Válvula · eleva el agua dos veces", Vector2(530, 620), "valve")
			_object("agua", "Altar del agua", Vector2(760, 620), "water")
			for i in range(6):
				_water_nodes.append(_platform("EscaleraFlotante%d" % i, Vector2(880 + i * 110, 580 - i * 40), Vector2(120, 18), true))
			_platform("Balcon", Vector2(1520, 380), Vector2(420, 26))
			_portal("Cámara de los Ecos", Vector2(1800, 380), "ecos", "agua")
		"jardin":
			_portal("Umbral", Vector2(110, 620), "umbral")
			_object("bendicion", "Bendición de las Raíces", Vector2(740, 620), "blessing")
			_object("semilla", "Haz crecer el puente de raíces", Vector2(970, 620), "grow")
			_garden_bridge = _platform("PuenteRaices", Vector2(1030, 610), Vector2(300, 24), true)
			var wall := _platform("ParedNatural", Vector2(1540, 420), Vector2(35, 200))
			wall.add_to_group("temple_natural_surface")
			_object("purificar", "Purifica la raíz · E o magia espiritual", Vector2(1410, 620), "purify")
			_portal("Cámara de los Ecos", Vector2(1840, 620), "ecos", "jardin")
			enemies.append({"position": Vector2(550, 596), "home": 550.0, "health": 2})
		"ecos":
			_portal("Santuario", Vector2(110, 620), "santuario")
			_portal("Jardín", Vector2(300, 620), "jardin")
			_object("espejo", "Espejo del pasado · revela escalones", Vector2(540, 620), "mirror")
			_past_bridge = _platform("PlataformaDelPasado", Vector2(690, 570), Vector2(180, 16), true)
			_object("memoria_pasado", "Memoria del templo intacto", Vector2(770, 570), "memory")
			_object("activar_eco", "Altar de ecos · invoca tu reflejo", Vector2(850, 620), "echo")
			_object("placa_eco", "Tu reflejo debe pisar aquí", Vector2(1110, 620), "echo_plate")
			_object("placa_nahui", "Tú debes pisar aquí", Vector2(1330, 620), "echo_plate")
			_portal("Corazón del Templo", Vector2(1830, 620), "corazon", "corazon_abierto")
			enemies.append({"position": Vector2(1600, 596), "home": 1600.0, "health": 3})
		"corazon":
			_portal("Ecos", Vector2(110, 620), "ecos")
			_object("foco_0", "Foco oeste", Vector2(680, 620), "focus", {"index": 0})
			_object("foco_1", "Foco este", Vector2(1310, 620), "focus", {"index": 1})
			for i in range(4):
				_object("altar_%d" % i, ["Agua", "Tierra", "Fuego", "Viento"][i], Vector2(440 + i * 360, 620), "altar", {"index": i})
			_portal("Atajo al Umbral", Vector2(1870, 620), "umbral", "guardian_liberado")

func _platform(title: String, at: Vector2, size: Vector2, one_way: bool = false) -> StaticBody2D:
	if has_node(NodePath(title)):
		return get_node(NodePath(title)) as StaticBody2D
	var body := StaticBody2D.new()
	body.name = title
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	shape.position = size * 0.5
	shape.one_way_collision = one_way
	body.add_child(shape)
	var art := Polygon2D.new()
	art.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	art.color = stone_color if not title.contains("Raices") else Color("56844a")
	body.add_child(art)
	var top := Line2D.new()
	top.points = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0)])
	top.width = 4
	top.default_color = Color("93b59a")
	body.add_child(top)
	return body

func _label(value: String, at: Vector2, size: int = 15, tint: Color = Color("d9e6d0")) -> Label:
	var label_name := "Texto_%s" % str((value + str(at)).hash())
	if has_node(NodePath(label_name)):
		return get_node(NodePath(label_name)) as Label
	var label := Label.new()
	label.name = label_name
	label.text = value
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	add_child(label)
	return label

func _object(id: String, title: String, feet: Vector2, kind: String, extra: Dictionary = {}) -> void:
	var data := {"id": id, "title": title, "position": feet, "kind": kind}
	data.merge(extra)
	objects.append(data)
	_label(title, feet + Vector2(-65, -100), 14)
	# Siluetas editables en las escenas; el dibujo dinámico añade su estado al jugar.
	if not has_node(NodePath("Mecanismo_" + id)):
		var art := Polygon2D.new()
		art.name = "Mecanismo_" + id
		art.position = feet
		if kind == "portal":
			art.polygon = PackedVector2Array([Vector2(-35, 0), Vector2(-35, -90), Vector2(35, -90), Vector2(35, 0), Vector2(25, 0), Vector2(25, -75), Vector2(-25, -75), Vector2(-25, 0)])
		else:
			art.polygon = PackedVector2Array([Vector2(-20, 0), Vector2(-20, -45), Vector2(0, -65), Vector2(20, -45), Vector2(20, 0)])
		art.color = stone_color.lightened(0.25)
		add_child(art)

func _portal(title: String, at: Vector2, target: String, requirement: String = "") -> void:
	_object("puerta_" + target, title, at, "portal", {"target": target, "requirement": requirement})

func _build_hud() -> void:
	temple_hud = CanvasLayer.new()
	temple_hud.name = "TempleHUD"
	temple_hud.layer = 6
	add_child(temple_hud)
	var panel := ColorRect.new()
	panel.position = Vector2(210, 12)
	panel.size = Vector2(860, 90)
	panel.color = Color(0.025, 0.07, 0.10, 0.94)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	temple_hud.add_child(panel)
	objective_label = Label.new()
	objective_label.position = Vector2(230, 20)
	objective_label.add_theme_font_size_override("font_size", 19)
	temple_hud.add_child(objective_label)
	prompt_label = Label.new()
	prompt_label.position = Vector2(230, 52)
	prompt_label.add_theme_font_size_override("font_size", 16)
	temple_hud.add_child(prompt_label)

func enter_from(entrance: String) -> void:
	entry_position = Vector2(140, 620)
	for object in objects:
		if object.kind == "portal" and str(object.target) == entrance:
			entry_position = object.position + Vector2(-65 if object.position.x > 1000 else 65, 0)
	if player != null:
		player.global_position = to_global(entry_position)
		player.velocity = Vector2.ZERO
		player.root_blessing_unlocked = bool(state.get("bendicion", false))
		if bool(state.get("agua", false)) and not player.water_magic_unlocked:
			player.unlock_water_magic()
			player.learn_spell("agua", true)

func _save(changes: Dictionary) -> bool:
	if not Progress.commit(changes):
		_notice("No se pudo guardar el avance. Intenta de nuevo.")
		return false
	state.merge(changes, true)
	_apply_state()
	return true

func _apply_state() -> void:
	for platform in _water_nodes:
		_set_platform(platform, int(state.get("nivel_agua", 0)) == 2)
	if _garden_bridge != null:
		_set_platform(_garden_bridge, bool(state.get("puente_raices", false)))
	if _past_bridge != null:
		_set_platform(_past_bridge, clock < past_until)
	if zone_id == "jardin":
		_set_platform(get_node("ParedNatural"), not bool(state.get("jardin", false)))
	queue_redraw()

func _set_platform(node: Node2D, enabled: bool) -> void:
	node.visible = enabled
	(node as StaticBody2D).collision_layer = 1 if enabled else 0

func interact() -> void:
	if _busy or player == null or player.dead:
		return
	var closest: Dictionary = {}
	var distance := 88.0
	for object in objects:
		var d: float = to_local(player.global_position).distance_to(object.position)
		if d < distance and object.kind not in ["plate", "echo_plate"]:
			distance = d
			closest = object
	if not closest.is_empty():
		activate(closest)

func activate(object: Dictionary) -> void:
	match str(object.kind):
		"portal":
			var requirement := str(object.requirement)
			var allowed := requirement.is_empty() or bool(state.get(requirement, false))
			if requirement == "corazon_abierto":
				allowed = bool(state.get("ecos", false)) and bool(state.get("agua", false)) and bool(state.get("bendicion", false))
			if not allowed:
				_notice("Paso sellado. Resuelve la prueba o consigue la bendición.")
				return
			_busy = true
			if object.target == "valle":
				exit_requested.emit()
			else:
				zone_requested.emit(str(object.target), zone_id)
		"rune":
			if bool(state.get("runas", false)):
				return
			var sequence := [0, 2, 1]
			var step := int(state.get("paso_runas", 0))
			step = step + 1 if int(object.index) == sequence[step] else 0
			if _save({"paso_runas": step, "runas": step == 3}):
				_notice("Las dos rutas se abren." if step == 3 else "Brote → cauce → luna · %d/3" % step)
		"disc":
			var angle := (int(state.get("disco_giro", 1)) + 1) % 4
			if _save({"disco_giro": angle, "disco": angle == 0}):
				_notice("El haz abre el santuario." if angle == 0 else "Gira el disco hasta que apunte al norte ↑")
		"valve":
			var level := (int(state.get("nivel_agua", 0)) + 1) % 3
			if _save({"nivel_agua": level}):
				_notice("Nivel del agua: %d/2. Las plataformas flotan al alcanzar 2." % level)
		"water":
			if int(state.get("nivel_agua", 0)) != 2:
				_notice("Eleva el agua para despertar el altar.")
			elif _save({"agua": true}):
				player.unlock_water_magic()
				player.learn_spell("agua", true)
				_notice("Magia del agua obtenida. Sube por las plataformas flotantes.")
		"blessing":
			if _save({"bendicion": true}):
				player.root_blessing_unlocked = true
				_notice("Bendición: E hace crecer raíces. Mantén arriba junto a paredes naturales.")
		"grow":
			if not bool(state.get("bendicion", false)):
				_notice("Busca la bendición del jardín.")
			elif _save({"puente_raices": true}):
				_notice("El puente de raíces conecta ambas orillas.")
		"purify":
			if bool(state.get("bendicion", false)) and _save({"jardin": true}):
				_notice("La raíz se purifica y deja libre el camino.")
		"secret":
			if bool(state.get("bendicion", false)) and _save({"secreto_umbral": true}):
				_notice("Memoria recuperada: alguien quebró los sellos desde dentro.")
			else:
				_notice("Esta raíz responde a una bendición que aún no tienes.")
		"mirror":
			past_until = clock + 12.0
			_apply_state()
			_notice("El pasado revela un escalón durante doce segundos.")
		"memory":
			if clock < past_until and _save({"memoria_pasado": true}):
				_notice("Memoria: los cinco ecos protegían un mismo corazón.")
		"echo":
			echo_active = true
			history.clear()
			_notice("Tu reflejo repite tus pasos 2,5 s después. Cruza ambas placas.")
		"focus":
			_notice("Golpea el foco durante el descanso del guardián.")
		"altar":
			if not bool(state.get("foco_0", false)) or not bool(state.get("foco_1", false)):
				_notice("Destruye los dos focos de corrupción antes de activar los altares.")
			else:
				var changes := {str(object.id): true}
				var all_lit := true
				for i in range(4):
					all_lit = all_lit and (i == int(object.index) or bool(state.get("altar_%d" % i, false)))
				if all_lit:
					changes.merge({"guardian_liberado": true, "atajo_corazon": true})
				if _save(changes):
					_notice("Guardián liberado: alguien alteró deliberadamente los cinco sellos." if all_lit else "Altar purificado. Mantén el equilibrio de los cuatro altares.")

func _notice(message: String) -> void:
	if prompt_label != null:
		prompt_label.text = message
		notice_time = 5.0

func _physics_process(delta: float) -> void:
	clock += delta
	if player == null or player.dead:
		return
	var local_player := to_local(player.global_position)
	if local_player.y > 850:
		player.take_hit(18.0)
		player.global_position = to_global(entry_position)
		player.velocity = Vector2.ZERO
	_tick_echo(local_player)
	_tick_hazards(delta, local_player)
	_tick_enemies(delta, local_player)
	if zone_id == "corazon" and not bool(state.get("guardian_liberado", false)):
		_tick_boss(delta, local_player)
	if _past_bridge != null:
		_set_platform(_past_bridge, clock < past_until)
	objective_label.text = "TEMPLO DE LOS CINCO ECOS · " + zone_title
	notice_time -= delta
	if notice_time <= 0:
		prompt_label.text = _objective()
		for object in objects:
			if local_player.distance_to(object.position) < 85 and object.kind not in ["plate", "echo_plate"]:
				prompt_label.text = "E · " + str(object.title)
				break
	queue_redraw()

func _objective() -> String:
	match zone_id:
		"umbral": return "Activa las runas: brote → cauce → luna. Explora las dos rutas."
		"pendulos": return "Evita los péndulos y alinea el disco solar hacia arriba."
		"santuario": return "Eleva el agua, recibe su magia y alcanza el balcón."
		"jardin": return "Recibe la bendición, crea el puente y purifica la raíz."
		"ecos": return "Pasa por la primera placa; llega a la segunda antes que tu eco."
		"corazon":
			if bool(state.get("guardian_liberado", false)): return "El guardián vuelve a recordar. El atajo al Umbral está abierto."
			if bool(state.get("foco_0", false)) and bool(state.get("foco_1", false)): return "Purificación: activa los cuatro altares mientras evitas las ondas."
			return "Evita las ondas. Golpea los focos cuando el guardián descansa."
	return "Explora el templo."

func _tick_echo(at: Vector2) -> void:
	if not echo_active:
		return
	history.append({"time": clock, "position": at})
	while history.size() > 1 and float(history[1].time) <= clock - 2.5:
		history.pop_front()
	echo_position = history[0].position
	if at.distance_to(Vector2(1330, 620)) < 45 and echo_position.distance_to(Vector2(1110, 620)) < 55 and not bool(state.get("ecos", false)):
		if _save({"ecos": true}):
			_notice("Los ecos armonizan. El corazón exige agua y la bendición de raíces.")

func _tick_hazards(delta: float, at: Vector2) -> void:
	var held := zone_id == "pendulos" and at.distance_to(Vector2(400, 620)) < 40
	if held:
		pendulum_pause_until = clock + 4.0
	for hazard in hazards:
		if clock > pendulum_pause_until:
			hazard.phase = float(hazard.phase) + delta * 1.5
		hazard.position = hazard.origin + Vector2(sin(float(hazard.phase)) * 110, cos(float(hazard.phase)) * 135)
		if at.distance_to(hazard.position + Vector2(0, 30)) < 65:
			player.take_hit(20.0)
	for i in range(waves.size() - 1, -1, -1):
		var wave: Dictionary = waves[i]
		wave.position.x += float(wave.direction) * delta * 230
		if absf(at.x - wave.position.x) < 28 and at.y > 600:
			player.take_hit(22.0)
		if wave.position.x < 0 or wave.position.x > 2000:
			waves.remove_at(i)

func _tick_enemies(delta: float, at: Vector2) -> void:
	for enemy in enemies:
		if int(enemy.health) <= 0:
			continue
		enemy.position.x = move_toward(float(enemy.position.x), clampf(at.x, float(enemy.home) - 180, float(enemy.home) + 180), delta * 65)
		if at.distance_to(enemy.position + Vector2(0, 24)) < 45:
			player.take_hit(16.0)

func _tick_boss(delta: float, at: Vector2) -> void:
	if at.x < 300:
		return
	boss_clock += delta
	var cycle := int(boss_clock / 5.0)
	if cycle != boss_cycle and fmod(boss_clock, 5.0) >= 1.2:
		boss_cycle = cycle
		waves.append({"position": Vector2(1000, 610), "direction": -1})
		waves.append({"position": Vector2(1000, 610), "direction": 1})
		if bool(state.get("foco_0", false)) or bool(state.get("foco_1", false)):
			if enemies.size() < 4:
				enemies.append({"position": Vector2(900, 596), "home": 1000.0, "health": 2})
	if bool(state.get("foco_0", false)) or bool(state.get("foco_1", false)):
		if fmod(boss_clock, 5.0) > 1.2 and fmod(boss_clock, 5.0) < 2.0 and at.y > 600 and (absf(at.x - 850) < 40 or absf(at.x - 1150) < 40):
			player.take_hit(20.0)

func receive_attack(kind: String, spell_id: String = "") -> void:
	if player == null:
		return
	var at := to_local(player.global_position)
	var reach := 100.0 if kind == "sword" else 240.0
	for enemy in enemies:
		var difference: Vector2 = enemy.position - at
		if int(enemy.health) > 0 and absf(difference.x) < reach and absf(difference.y) < 90 and difference.x * player.facing >= -20:
			enemy.health = int(enemy.health) - 1
	for object in objects:
		var difference: Vector2 = object.position - at
		if difference.length() > reach or difference.x * player.facing < -20:
			continue
		if object.kind == "purify" and spell_id == "espiritu":
			activate(object)
		if object.kind == "focus" and not bool(state.get(str(object.id), false)):
			if fmod(boss_clock, 5.0) < 2.0:
				_notice("Espera al descanso: el foco aún está protegido.")
			elif _save({str(object.id): true}):
				_notice("Foco destruido. La corrupción pierde fuerza.")

func _draw() -> void:
	for object in objects:
		var at: Vector2 = object.position
		var lit := bool(state.get(str(object.id), false))
		var tint := Color("8de6b0") if lit else Color("bfa779")
		if object.kind == "portal":
			var requirement := str(object.requirement)
			tint = Color("6dbbab") if requirement.is_empty() or bool(state.get(requirement, false)) or (requirement == "corazon_abierto" and bool(state.get("ecos", false)) and bool(state.get("agua", false)) and bool(state.get("bendicion", false))) else Color("795268")
			draw_rect(Rect2(at + Vector2(-30, -80), Vector2(60, 80)), tint, false, 6)
		elif object.kind in ["plate", "echo_plate"]:
			draw_rect(Rect2(at + Vector2(-30, -6), Vector2(60, 6)), Color("7dd5ce"))
		else:
			draw_rect(Rect2(at + Vector2(-18, -47), Vector2(36, 47)), stone_color.lightened(0.2))
			draw_circle(at + Vector2(0, -50), 16, tint)
			if object.kind == "disc":
				var direction := Vector2.UP.rotated(int(state.get("disco_giro", 1)) * PI / 2)
				draw_line(at + Vector2(0, -50), at + Vector2(0, -50) + direction * 30, Color("ffe6a1"), 4)
	for hazard in hazards:
		draw_line(hazard.origin - Vector2(0, 170), hazard.position, Color("7c8a81"), 5)
		draw_rect(Rect2(hazard.position - Vector2(25, 25), Vector2(50, 50)), Color("a98368"))
	for wave in waves:
		draw_arc(wave.position, 18, PI, TAU, 12, Color("c497d5"), 5)
	for enemy in enemies:
		if int(enemy.health) > 0:
			draw_circle(enemy.position, 22, Color("9e5585"))
	if echo_active:
		draw_rect(Rect2(echo_position + Vector2(-16, -65), Vector2(32, 65)), Color(0.3, 0.9, 0.9, 0.45))
	if zone_id == "santuario":
		var height := 35.0 + int(state.get("nivel_agua", 0)) * 100.0
		draw_rect(Rect2(850, 620 - height, 1100, height), Color(0.15, 0.6, 0.7, 0.28))
	if zone_id == "corazon":
		var tint := Color("96bc9d") if bool(state.get("guardian_liberado", false)) else Color("816788")
		draw_rect(Rect2(930, 360, 140, 220), tint)
		draw_rect(Rect2(955, 330, 90, 70), tint.lightened(0.15))
		draw_line(Vector2(970, 360), Vector2(990, 360), Color("a2f2bd"), 6)
		draw_line(Vector2(1010, 360), Vector2(1030, 360), Color("a2f2bd"), 6)
		if not bool(state.get("guardian_liberado", false)):
			if fmod(boss_clock, 5.0) < 1.2:
				draw_arc(Vector2(1000, 610), 65, PI, TAU, 24, Color("ffce83"), 4)
			if bool(state.get("foco_0", false)) or bool(state.get("foco_1", false)):
				for x in [850, 1150]:
					var height := 45.0 if fmod(boss_clock, 5.0) > 1.2 and fmod(boss_clock, 5.0) < 2.0 else 5.0
					draw_rect(Rect2(x - 35, 620 - height, 70, height), Color("94518a"))
