extends SceneTree
const DB = preload("res://scripts/game_save_database.gd")
const Progress = preload("res://scripts/temple_progress.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("run_check")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("RELOAD_CHECK: " + message)
func run_check() -> void:
	if not OS.get_user_data_dir().contains("temple_test_runtime"):
		quit(1)
		return
	DB.guardar_secciones({Progress.SECTION: {}, "player": {}, "slot": {}})
	var level = load("res://scenes/levels/nivel_1.tscn").instantiate()
	root.add_child(level)
	current_scene = level
	level.player.set_physics_process(false)
	await level.level_transitions.enter_water_temple(load(Progress.PATHS.umbral))
	for id in ["runa_0", "runa_2", "runa_1"]:
		for entry in level.water_temple.objects:
			if entry.id == id:
				level.water_temple.activate(entry)
	await level.level_transitions.change_temple_zone("jardin", "umbral")
	for entry in level.water_temple.objects:
		if entry.id == "bendicion":
			level.water_temple.activate(entry)
	check(Progress.has_flag("bendicion"), "Cambio dentro de la zona")
	var previous: int = level.get_instance_id()
	level.player.take_hit(99999)
	check(level.player.dead and paused, "Muerte pausa la partida")
	level.gameplay_flow._restart_game()
	for frame in range(600):
		await process_frame
		if current_scene != null and current_scene.get_instance_id() != previous:
			level = current_scene
			level.player.set_physics_process(false)
			if level.in_water_temple and not level.transition_in_progress:
				break
	check(level.get_instance_id() != previous, "Recarga real de la escena principal")
	check(level.in_water_temple and level.water_temple.zone_id == "jardin", "Vuelve al jardín después de morir")
	check(Progress.has_flag("runas"), "Conserva las zonas completadas antes del checkpoint")
	check(not Progress.has_flag("bendicion"), "Restaura el estado de entrada de la zona actual")
	check(not paused and not level.player.dead, "Vuelve a permitir jugar")
	print("TEMPLE_RELOAD_OK" if failures == 0 else "TEMPLE_RELOAD_FAILED: %d" % failures)
	quit(0 if failures == 0 else 1)
