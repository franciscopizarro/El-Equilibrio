extends SceneTree
## Atlas manuales de 16 px. Conserva los IDs y celdas de las fuentes existentes.
const MANUAL := "res://assets/environment/tilesets/valle_manual_tileset.tres"
const DIRECTORY := "res://assets/environment/tilesets/atlas_16/"
const DEFINITIONS := [
 {"key": "templo_piedra", "name": "Templo - Piedra (16 px)", "texture": "res://assets/environment/tilesets/templo/templo_piedra_v1.png", "source_id": 6},
 {"key": "templo_ornamentado", "name": "Templo - Ornamentado (16 px)", "texture": "res://assets/environment/tilesets/templo_64/templo_ornamentado_64_limpio_v1.png", "source_id": 7},
 {"key": "templo_enredaderas", "name": "Templo - Enredaderas (16 px)", "texture": "res://assets/environment/tilesets/templo_enredaderas/templo_enredaderas_64_limpio_v1.png", "source_id": 8},
 {"key": "selva", "name": "Selva - Tierra y raices (16 px)", "texture": "res://assets/environment/tilesets/selva/selva_64_v1.png", "source_id": 9},
 {"key": "adornos_templo", "name": "Templo - Adornos (16 px)", "texture": "res://assets/environment/tilesets/templo_64/decoraciones_atlas_128_v1.png", "source_id": 10}
]
func _initialize() -> void:
	call_deferred("prepare")
func snapshot(tiles: TileSet) -> Dictionary:
	var result := {}
	for index in range(tiles.get_source_count()):
		var id := tiles.get_source_id(index)
		var source := tiles.get_source(id) as TileSetAtlasSource
		var coordinates: Array[Vector2i] = []
		for tile in range(source.get_tiles_count()):
			coordinates.append(source.get_tile_id(tile))
		result[id] = {"texture": source.texture.resource_path, "region_size": source.texture_region_size, "cells": coordinates}
	return result
func prepare() -> void:
	var manual: TileSet = load(MANUAL)
	assert(manual.tile_size == Vector2i(16, 16))
	var previous := snapshot(manual)
	var combined := TileSet.new()
	combined.tile_size = Vector2i(16, 16)
	combined.resource_name = "Templo y selva - Atlas manuales de 16 px"
	var counts := {}
	for definition in DEFINITIONS:
		var texture: Texture2D = load(definition.texture)
		var image := texture.get_image()
		assert(image.get_width() % 16 == 0 and image.get_height() % 16 == 0)
		var source := TileSetAtlasSource.new()
		source.resource_name = definition.name
		source.texture = texture
		source.texture_region_size = Vector2i(16, 16)
		for y in range(image.get_height() / 16):
			for x in range(image.get_width() / 16):
				if image.get_region(Rect2i(x * 16, y * 16, 16, 16)).get_used_rect().size != Vector2i.ZERO:
					source.create_tile(Vector2i(x, y))
		assert(source.get_tiles_count() > 0)
		var individual := TileSet.new()
		individual.tile_size = Vector2i(16, 16)
		individual.resource_name = definition.name
		individual.add_source(source, 0)
		assert(ResourceSaver.save(individual, DIRECTORY + definition.key + "_atlas_16.tres") == OK)
		combined.add_source(source.duplicate(true), int(definition.source_id))
		if manual.has_source(int(definition.source_id)):
			assert((manual.get_source(int(definition.source_id)) as TileSetAtlasSource).texture.resource_path == str(definition.texture), "No reemplazar una fuente distinta")
			manual.remove_source(int(definition.source_id))
		manual.add_source(source.duplicate(true), int(definition.source_id))
		counts[definition.key] = source.get_tiles_count()
	assert(ResourceSaver.save(combined, DIRECTORY + "templo_selva_atlas_16.tres") == OK)
	assert(ResourceSaver.save(manual, MANUAL) == OK)
	var saved: TileSet = ResourceLoader.load(MANUAL, "TileSet", ResourceLoader.CACHE_MODE_IGNORE)
	for id in previous:
		if id in [6, 7, 8, 9, 10]:
			continue
		assert(saved.has_source(id))
		var source := saved.get_source(id) as TileSetAtlasSource
		assert(source.texture.resource_path == previous[id].texture)
		assert(source.texture_region_size == previous[id].region_size)
		assert(source.get_tiles_count() == previous[id].cells.size())
		for cell in previous[id].cells:
			assert(source.has_tile(cell))
	for definition in DEFINITIONS:
		var source := saved.get_source(int(definition.source_id)) as TileSetAtlasSource
		assert(source.texture_region_size == Vector2i(16, 16))
		for index in range(source.get_tiles_count()):
			assert(source.get_tile_size_in_atlas(source.get_tile_id(index)) == Vector2i.ONE)
	var report := FileAccess.open("res://build/atlas16/result.json", FileAccess.WRITE)
	report.store_string(JSON.stringify(counts, "  "))
	report.close()
	print("MANUAL_ATLASES_16_OK: ", JSON.stringify(counts), "; fuentes anteriores conservadas: ", previous.size())
	quit()
