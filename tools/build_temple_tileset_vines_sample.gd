extends SceneTree
## Prepara una escena editable y comprueba el atlas con el importador real de Godot.
const TILESET_PATH := "res://assets/environment/tilesets/templo_enredaderas/templo_enredaderas_64_v1.tres"

func _initialize() -> void:
	call_deferred("build_sample")

func title(parent: Node, value: String, at: Vector2, size: int = 18) -> void:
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
	assert(tiles != null and tiles.tile_size == Vector2i(64, 64))
	assert(tiles.get_source(0).get_tiles_count() == 16)
	assert(tiles.get_terrain_sets_count() == 1)
	assert(tiles.get_physics_layers_count() == 1)
	var scene := Node2D.new()
	scene.name = "MuestraTemploEnredaderas"
	scene.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(scene)
	var background := Polygon2D.new()
	background.polygon = PackedVector2Array([Vector2.ZERO, Vector2(1920, 0), Vector2(1920, 1080), Vector2(0, 1080)])
	background.color = Color("101c24")
	scene.add_child(background)
	background.owner = scene
	title(scene, "TEMPLO · ENREDADERAS Y RAÍCES", Vector2(32, 24), 34)
	title(scene, "16 piezas · 64 × 64 px · piedra ornamentada cubierta de vegetación", Vector2(32, 65))
	var atlas := Sprite2D.new()
	atlas.name = "AtlasAmpliado"
	atlas.centered = false
	atlas.texture = tiles.get_source(0).texture
	atlas.position = Vector2(32, 120)
	atlas.scale = Vector2(2, 2)
	scene.add_child(atlas)
	atlas.owner = scene
	title(scene, "Atlas completo (vista ×2)", Vector2(32, 680))
	var map := TileMapLayer.new()
	map.name = "PiedraTemplo"
	map.tile_set = tiles
	map.position = Vector2(760, 140)
	map.scale = Vector2.ONE
	scene.add_child(map)
	map.owner = scene
	var cells: Array[Vector2i] = []
	for x in range(14):
		for y in range(7, 11):
			cells.append(Vector2i(x, y))
	for x in range(3):
		for y in range(2, 7):
			cells.append(Vector2i(x, y))
	for x in range(10, 14):
		for y in range(1, 7):
			cells.append(Vector2i(x, y))
	map.set_cells_terrain_connect(cells, 0, 0)
	var floating: Array[Vector2i] = [Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4), Vector2i(8, 2), Vector2i(8, 5)]
	map.set_cells_terrain_connect(floating, 0, 0)
	for cell in cells + floating:
		assert(map.get_cell_source_id(cell) == 0)
		assert(map.get_cell_tile_data(cell).get_collision_polygons_count(0) == 1)
	title(scene, "Muros, esquinas y plataformas conectados", Vector2(760, 900))
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/concepts/templo_cinco_ecos/tileset_enredaderas_muestra_v1.png")
	scene.free()
	print("TEMPLE_TILESET_VINES_OK: 16 tiles, terrain matching, collisions and preview image")
	quit()

