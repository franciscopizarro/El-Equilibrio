extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		push_error("Ejecutar con datos de usuario temporales.")
		quit(1)
		return
	root.size = Vector2i(1280, 720)
	var player = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(player)
	player.hide()
	player.set_physics_process(false)
	player.get_node("Camera2D").enabled = false
	player.gold = 1000
	var merchant = load("res://scripts/merchant_inventory_component.gd").new()
	merchant.perfil_stock = load("res://data/merchant_stock/inventario_comerciante.tres")
	root.add_child(merchant)
	# Stock controlado y guardados aislados mediante APPDATA al ejecutar esta prueba.
	merchant._gold = 1000
	merchant._almacen.cargar({"casco_cuero": 3})
	player.inventory_component._almacen.cargar({"casco_cuero": 2})
	# Objetos obtenidos antes de conocer a Ivo y ausentes de su stock.
	assert(player.inventory_component.add_item("espada_nahui"))
	assert(player.inventory_component.add_item("Fruta_espiritual"))
	assert(merchant.get_quantity("espada_nahui") == 0)
	assert(merchant.get_buyback_price("espada_nahui") >= 1)
	var old_gold: int = player.gold
	assert(merchant.sell_item(player, "espada_nahui"))
	assert(player.inventory_component.get_quantity("espada_nahui") == 0)
	assert(player.gold > old_gold)
	assert(merchant.get_quantity("espada_nahui") == 1)
	var before_quest_gold: int = player.gold
	assert(merchant.get_buyback_price("Fruta_espiritual") == 0)
	assert(not merchant.sell_item(player, "Fruta_espiritual"))
	assert(player.inventory_component.get_quantity("Fruta_espiritual") == 1)
	assert(player.gold == before_quest_gold)
	assert(player.inventory_component.remove_item("Fruta_espiritual"))
	player.gold = 1000
	var helmet = load("res://data/items/casco_cuero.tres")
	helmet.precio_compra_jugador = 80
	helmet.precio_venta_jugador = 25
	assert(merchant.get_item_price("casco_cuero") == 80)
	assert(merchant.get_buyback_price("casco_cuero") == 25)
	helmet.precio_venta_jugador = 0
	assert(not merchant.sell_item(player, "casco_cuero"))
	helmet.precio_compra_jugador = 0
	assert(not merchant.buy_item(player, "casco_cuero"))
	helmet.precio_compra_jugador = -1
	helmet.precio_venta_jugador = -1
	var quest_item = load("res://data/items/fruta_espiritual.tres")
	quest_item.precio_venta_jugador = 999
	assert(merchant.get_buyback_price("Fruta_espiritual") == 0)
	quest_item.precio_venta_jugador = -1
	var market = load("res://scenes/ui/pantalla_mercado.tscn").instantiate()
	root.add_child(market)
	market.bind(player, merchant)
	market.open()
	assert(market._player_items is GridContainer)
	assert(market._player_items.get_child_count() == 24)
	assert(market._merchant_items.get_child_count() == 24)
	market._select_item("casco_cuero", true)
	var buying_price: int = merchant.get_item_price("casco_cuero")
	assert(buying_price > 0)
	market._trade_selected()
	assert(player.inventory_component.get_quantity("casco_cuero") == 3)
	assert(player.gold == 1000 - buying_price)
	assert(merchant.get_quantity("casco_cuero") == 2)
	market._select_item("casco_cuero", false)
	var selling_price: int = merchant.get_buyback_price("casco_cuero")
	market._trade_selected()
	assert(player.inventory_component.get_quantity("casco_cuero") == 2)
	assert(player.gold == 1000 - buying_price + selling_price)
	assert(merchant.get_quantity("casco_cuero") == 3)
	# El oro insuficiente no debe cambiar cantidades.
	player.gold = 0
	market._select_item("casco_cuero", true)
	assert(market.get_node("Panel/Detalle/Accion").disabled)
	market._trade_selected()
	assert(merchant.get_quantity("casco_cuero") == 3)
	player.gold = 1000
	market.refresh()
	market._select_item("casco_cuero", false)
	for frame in range(6):
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/mercado_integrado.png")
	market._close()
	assert(not paused)
	print("MARKET_GRID_OK: compra, venta, oro, stock, selección y cierre")
	quit()


