extends SceneTree
const Progress = preload("res://scripts/temple_progress.gd")
const DB = preload("res://scripts/game_save_database.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("run_check")
func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error("MOVEMENT_CHECK: " + message)
func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
func run_check() -> void:
	if not OS.get_user_data_dir().contains("temple_test_runtime"):
		quit(1)
		return
	DB.guardar_secciones({Progress.SECTION: {"nivel_agua": 2, "bendicion": true, "puente_raices": true}, "player": {}, "inventory": {}, "equipment": {}})
	DB.writes_suspended = true
	var world := Node2D.new()
	root.add_child(world)
	var player = load("res://scenes/characters/nahui.tscn").instantiate()
	world.add_child(player)
	player.debug_invincible = true
	var zone = load(Progress.PATHS.santuario).instantiate()
	zone.configure(player)
	world.add_child(zone)
	player.temple_context = zone
	player.position = Vector2(840, 620)
	await frames(5)
	Input.action_press("move_right")
	# Saltar desde el suelo o desde cada escalón; movimiento real del jugador.
	for i in range(650):
		if player.is_on_floor():
			Input.action_press("jump")
		await physics_frame
		await process_frame
		Input.action_release("jump")
		if player.position.x > 1760:
			break
	Input.action_release("move_right")
	check(player.position.x > 1760 and player.position.y < 420, "Escalera de agua alcanzable con el salto actual: " + str(player.position))
	zone.free()
	zone = load(Progress.PATHS.jardin).instantiate()
	zone.configure(player)
	world.add_child(zone)
	player.temple_context = zone
	player.position = Vector2(990, 620)
	player.velocity = Vector2.ZERO
	await frames(5)
	Input.action_press("move_right")
	await frames(230)
	check(player.position.x > 1400 and player.position.y < 700, "Puente permite cruzar el abismo")
	Input.action_press("move_up")
	await frames(50)
	check(player.position.y < 610, "La bendición permite trepar la pared natural")
	check(player.root_grip_remaining < 1.8, "El agarre tiene duración limitada")
	Input.action_release("move_right")
	Input.action_release("move_up")
	player.temple_context = null
	world.free()
	print("TEMPLE_MOVEMENT_OK" if failures == 0 else "TEMPLE_MOVEMENT_FAILED: %d" % failures)
	quit(0 if failures == 0 else 1)
