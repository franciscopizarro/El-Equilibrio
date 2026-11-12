extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var shop = load("res://scenes/levels/tienda_del_valle.tscn").instantiate()
	root.add_child(shop)
	var player = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(player)
	player.get_node("Camera2D").enabled = false
	player.position = Vector2(820, 536)
	for frame in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/almacen_integrado.png")
	quit()
