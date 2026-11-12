extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var background := TextureRect.new()
	background.texture = load("res://assets/environment/parallax_fondo_lejano.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.size = Vector2(1280, 720)
	root.add_child(background)
	var player = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(player)
	player.hide()
	player.get_node("Camera2D").enabled = false
	player.set_physics_process(false)
	var hud = load("res://scenes/ui/hud.tscn").instantiate()
	root.add_child(hud)
	hud.bind_character(player)
	player.health = player.vida_maxima * 0.65
	player.stamina = player.aliento_maximo * 0.75
	player.mana = player.mana_maximo * 0.5
	hud.refresh_character_state()
	assert(is_equal_approx(hud.health_bar.size.x, hud.health_background.size.x * 0.65))
	assert(is_equal_approx(hud.stamina_bar.size.x, hud.stamina_background.size.x * 0.75))
	assert(is_equal_approx(hud.mana_bar.size.x, hud.mana_background.size.x * 0.5))
	var touch = load("res://scenes/ui/touch_controls.tscn").instantiate()
	root.add_child(touch)
	touch.get_node("ControlesDebug").hide()
	touch.set_controls_enabled(true)
	touch.set_inventory_mode(true)
	touch._process(0)
	assert(not touch.get_node("Interfaz/BotonInventario").visible)
	touch.set_inventory_mode(false)
	touch._process(0)
	for frame in range(5):
		await process_frame
	# Comprueba que la palanca mantiene su centro y radio tras reorganizarla.
	touch._refresh_stick_geometry()
	assert(touch.stick_radius >= 60)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/hud_controles_redisenados.png")
	print("HUD_ART_OK: vida, maná, aliento, palanca y ocultación de inventario")
	quit()

