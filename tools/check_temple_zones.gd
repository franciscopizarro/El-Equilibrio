extends SceneTree
const Progress = preload("res://scripts/temple_progress.gd")
const DB = preload("res://scripts/game_save_database.gd")
const Transitions = preload("res://scripts/level_transition_controller.gd")
var transitions: Node
var player: CharacterBody2D
var world: Node2D
var failures := 0

func _initialize() -> void:
	call_deferred("run_check")

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error("TEMPLE_CHECK: " + message)

func object(id: String) -> Dictionary:
	for entry in transitions.get_current_temple().objects:
		if str(entry.id) == id:
			return entry
	return {}

func activate(id: String) -> void:
	var entry := object(id)
	check(not entry.is_empty(), "Objeto existente: " + id)
	if not entry.is_empty():
		transitions.get_current_temple().activate(entry)

func travel(id: String, entrance: String) -> void:
	var old: Node = transitions.get_current_temple()
	await transitions.change_temple_zone(id, entrance)
	check(not is_instance_valid(old), "La zona anterior debe liberarse")
	check(transitions.get_current_temple().zone_id == id, "Destino correcto: " + id)
	check(not player.top_down_mode, "Vista lateral")
	var count := 0
	for child in world.get_children():
		if child.get_script() == load("res://scripts/water_temple.gd"):
			count += 1
	check(count == 1, "Solo una zona instanciada")

func run_check() -> void:
	# Ejecutar con APPDATA apuntando a build/temple_test_runtime, nunca al guardado real.
	check(OS.get_user_data_dir().contains("temple_test_runtime"), "Guardados aislados")
	if failures:
		quit(1)
		return
	DB.guardar_secciones({Progress.SECTION: {}, "equipment": {}, "inventory": {}})
	world = Node2D.new()
	root.add_child(world)
	current_scene = world
	player = load("res://scenes/characters/nahui.tscn").instantiate()
	world.add_child(player)
	player.set_physics_process(false)
	player.debug_invincible = true
	transitions = Transitions.new()
	world.add_child(transitions)
	transitions.configure(world, player, player.get_node("Camera2D"), 5, 1)
	await transitions.enter_water_temple(load(Progress.PATHS.umbral))
	check(not player.top_down_mode, "Entrada lateral desde el valle")
	activate("runa_1")
	check(int(Progress.read().get("paso_runas", -1)) == 0, "Secuencia errónea reinicia")
	activate("runa_0")
	activate("runa_2")
	activate("runa_1")
	check(Progress.has_flag("runas"), "Runas abren las dos rutas")
	await travel("jardin", "umbral")
	activate("semilla")
	check(not Progress.has_flag("puente_raices"), "Puente requiere bendición")
	activate("bendicion")
	activate("semilla")
	activate("purificar")
	check(player.root_blessing_unlocked and Progress.has_flag("jardin"), "Habilidad y purificación")
	check(transitions.get_current_temple().get_node("PuenteRaices").collision_layer == 1, "Puente transitable")
	check(transitions.get_current_temple().get_node("ParedNatural").collision_layer == 0, "Raíz purificada abre camino")
	await travel("umbral", "jardin")
	check(Progress.has_flag("runas"), "Runas persisten al volver")
	activate("secreto_umbral")
	check(Progress.has_flag("secreto_umbral"), "Backtracking desbloquea secreto")
	await travel("pendulos", "umbral")
	for i in range(3):
		activate("disco")
	check(Progress.has_flag("disco"), "Disco solar alineado")
	await travel("santuario", "pendulos")
	activate("agua")
	check(not Progress.has_flag("agua"), "Altar exige agua elevada")
	activate("valvula")
	activate("valvula")
	activate("agua")
	check(Progress.has_flag("agua") and player.water_magic_unlocked, "Recompensa de agua")
	await travel("ecos", "santuario")
	activate("espejo")
	check(transitions.get_current_temple().get_node("PlataformaDelPasado").collision_layer == 1, "Pasado revela plataforma física")
	activate("activar_eco")
	var zone: Node = transitions.get_current_temple()
	zone.history.clear()
	zone.history.append({"time": zone.clock - 2.5, "position": Vector2(1110, 620)})
	zone._tick_echo(Vector2(1330, 620))
	check(Progress.has_flag("ecos"), "Eco y jugador activan placas distintas")
	await travel("corazon", "ecos")
	activate("altar_0")
	check(not Progress.has_flag("altar_0"), "Altares protegidos por focos")
	zone = transitions.get_current_temple()
	zone.boss_clock = 0.5
	player.position = Vector2(625, 620)
	player.facing = 1
	player._hit_enemies()
	check(not Progress.has_flag("foco_0"), "Foco invulnerable durante ataque")
	zone.boss_clock = 3.0
	player._hit_enemies()
	check(Progress.has_flag("foco_0"), "Ataque del jugador alcanza foco en reposo")
	player.position = Vector2(1260, 620)
	player._hit_enemies()
	for i in range(4):
		activate("altar_%d" % i)
	check(Progress.has_flag("guardian_liberado") and Progress.has_flag("atajo_corazon"), "Victoria no letal y atajo")
	await travel("jardin", "ecos")
	check(transitions.get_current_temple().get_node("PuenteRaices").collision_layer == 1, "Geometría restaurada al recargar")
	check(transitions.get_current_temple().get_node("ParedNatural").collision_layer == 0, "Purificación restaurada")
	await transitions.leave_water_temple()
	check(player.temple_context == null and not transitions.is_inside_temple(), "Salida limpia contexto")
	check(not Progress.has_flag("active"), "Salida persistida")
	await transitions.enter_water_temple(load(Progress.PATHS.umbral))
	await travel("ecos", "santuario")
	# Una ranura vuelve al umbral seguro de la misma zona y mantiene acertijos.
	await transitions.leave_water_temple()
	Progress.commit({"active": true, "zone": "ecos", "entrance": "santuario", "return_position": Vector2(20, 620)})
	await transitions.resume_temple()
	check(transitions.get_current_temple().zone_id == "ecos", "Reanudar dentro de la zona guardada")
	check(Progress.has_flag("guardian_liberado"), "Victoria persiste después de reanudar")
	await transitions.leave_water_temple()
	world.free()
	print("TEMPLE_ZONES_OK" if failures == 0 else "TEMPLE_ZONES_FAILED: %d" % failures)
	quit(0 if failures == 0 else 1)
