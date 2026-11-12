extends SceneTree
const Progress = preload("res://scripts/temple_progress.gd")
func _initialize() -> void:
	call_deferred("preview")
func preview() -> void:
	var world := Node2D.new()
	root.add_child(world)
	var player = load("res://scenes/characters/nahui.tscn").instantiate()
	world.add_child(player)
	player.set_physics_process(false)
	var camera: Camera2D = player.get_node("Camera2D")
	camera.zoom = Vector2(1.5, 1.5)
	camera.offset = Vector2(0, -100)
	camera.limit_left = 0
	camera.limit_right = 2000
	camera.limit_top = 180
	camera.limit_bottom = 800
	for id in Progress.PATHS:
		var zone = load(Progress.PATHS[id]).instantiate()
		zone.configure(player)
		world.add_child(zone)
		player.position = Vector2(900, 620)
		player.actor_visual.play_state("idle", 1)
		camera.reset_smoothing()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/temple_preview_%s.png" % id)
		zone.free()
	world.free()
	print("TEMPLE_PREVIEWS_OK")
	quit()
