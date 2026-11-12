extends SceneTree

var closed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var player = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(player)
	player.get_node("Camera2D").enabled = false
	player.set_physics_process(false)
	player.hide()
	var screen = load("res://scenes/ui/inventory_screen.tscn").instantiate()
	root.add_child(screen)
	screen.bind_player(player)
	var frame = player.get_node("Presentacion/AnimatedSprite2D").sprite_frames.get_frame_texture("idle", 0)
	screen.get_node("VistaNahui").texture = frame
	assert(screen.get_node("Cerrar") is TextureButton)
	screen.close_requested.connect(func(): closed = true)
	screen.get_node("Cerrar").pressed.emit()
	assert(closed, "El nuevo botón debe cerrar el inventario")
	for index in range(1, 25):
		assert(screen.get_node("Objeto_%02d/Marco" % index).texture != null)
	for index in range(1, 9):
		assert(screen.get_node("Equipo_%02d_Casilla/Marco" % index).texture != null)
	for frame_index in range(5):
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/inventario_integrado.png")
	print("INVENTORY_ART_OK: 24 casillas, 8 espacios de equipo y cierre funcional")
	quit()
