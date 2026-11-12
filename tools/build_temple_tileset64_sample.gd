extends SceneTree
const DIRECTORY := "res://assets/environment/tilesets/templo_64/"
const TILESET_PATH := DIRECTORY + "templo_ornamentado_64_v1.tres"
const DECOR_NAMES := ["columna", "relieve_serpiente", "puerta", "altar", "brasero", "friso", "escalera", "columna_rota", "disco_solar"]
const DECOR_LABELS := ["Columna", "Relieve", "Puerta", "Altar", "Brasero", "Friso", "Escalera", "Columna rota", "Disco solar"]
func _initialize() -> void:
	call_deferred("build_sample")
func label(parent: Node, value: String, at: Vector2, size: int = 22) -> void:
	var text := Label.new()
	text.text = value
	text.position = at
	text.add_theme_font_size_override("font_size", size)
	parent.add_child(text)
	text.owner = parent
func build_sample() -> void:
	root.size = Vector2i(1920, 1080)
	root.content_scale_size = Vector2i(1920, 1080)
	var tiles: TileSet = load(TILESET_PATH)
	assert(tiles.tile_size == Vector2i(64, 64))
	assert(tiles.get_source(0).get_tiles_count() == 16)
	if tiles.has_source(1):
		tiles.remove_source(1)
	var decorations := TileSetAtlasSource.new()
	decorations.resource_name = "Adornos del templo"
	decorations.texture = load(DIRECTORY + "decoraciones_atlas_128_v1.png")
	decorations.texture_region_size = Vector2i(128, 128)
	tiles.add_source(decorations, 1)
	for i in range(9):
		var cell := Vector2i(i % 3, i / 3)
		decorations.create_tile(cell)
		decorations.get_tile_data(cell, 0).texture_origin = Vector2i(0, -32)
		assert(decorations.get_tile_data(cell, 0).get_collision_polygons_count(0) == 0)
	assert(ResourceSaver.save(tiles, TILESET_PATH) == OK)
	var scene := Node2D.new()
	scene.name = "MuestraTemploOrnamentado64"
	scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(scene)
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)])
	background.color = Color("101c24")
	scene.add_child(background)
	background.owner = scene
	label(scene, "TEMPLO · PIEDRA ORNAMENTADA", Vector2(32, 24), 36)
	label(scene, "16 bloques de 64 × 64 px + 9 adornos independientes", Vector2(32, 75), 24)
	var atlas := Sprite2D.new()
	atlas.name = "AtlasBloques"
	atlas.centered = false
	atlas.texture = tiles.get_source(0).texture
	atlas.position = Vector2(32, 145)
	atlas.scale = Vector2(2, 2)
	scene.add_child(atlas)
	atlas.owner = scene
	label(scene, "Atlas 256 × 256 px · ampliación ×2", Vector2(32, 680))
	var map := TileMapLayer.new()
	map.name = "TerrenoOrnamentado"
	map.tile_set = tiles
	map.position = Vector2(760, 140)
	scene.add_child(map)
	map.owner = scene
	var cells: Array[Vector2i] = []
	for x in range(16):
		for y in range(7, 10):
			cells.append(Vector2i(x, y))
	for x in range(3):
		for y in range(3, 7):
			cells.append(Vector2i(x, y))
	for x in range(13, 16):
		for y in range(2, 7):
			cells.append(Vector2i(x, y))
	map.set_cells_terrain_connect(cells, 0, 0)
	var floating: Array[Vector2i] = [Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5), Vector2i(10, 3), Vector2i(10, 6)]
	map.set_cells_terrain_connect(floating, 0, 0)
	for cell in cells + floating:
		assert(map.get_cell_source_id(cell) == 0)
		assert(map.get_cell_tile_data(cell).get_collision_polygons_count(0) == 1)
	var ornament_layer := TileMapLayer.new()
	ornament_layer.name = "AdornosSinColision"
	ornament_layer.tile_set = tiles
	ornament_layer.position = map.position
	scene.add_child(ornament_layer)
	ornament_layer.owner = scene
	ornament_layer.set_cell(Vector2i(1, 2), 1, Vector2i(0, 0))
	ornament_layer.set_cell(Vector2i(6, 4), 1, Vector2i(1, 1))
	ornament_layer.set_cell(Vector2i(14, 1), 1, Vector2i(2, 0))
	label(scene, "Terreno con conexiones automáticas y colisión sólida", Vector2(760, 815))
	label(scene, "ADORNOS · sprites y piezas para una capa independiente", Vector2(32, 855), 24)
	for i in range(9):
		var sprite := Sprite2D.new()
		sprite.name = DECOR_NAMES[i]
		sprite.texture = load(DIRECTORY + "decoracion_%s_v1.png" % DECOR_NAMES[i])
		sprite.centered = false
		sprite.position = Vector2(32 + i * 205, 900)
		scene.add_child(sprite)
		sprite.owner = scene
		label(scene, DECOR_LABELS[i], Vector2(32 + i * 205, 1030), 19)
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/concepts/templo_cinco_ecos/tileset_64_ornamentado_muestra_v1.png")
	scene.free()
	print("TEMPLE_TILESET_64_OK: 16 terrain tiles, 9 decorative tiles, collisions and screenshot")
	quit()
