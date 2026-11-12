extends Node  # Provee el catálogo de objetos a los sistemas que necesitan consultar definiciones.

const ITEM_CATALOG = preload("res://data/items/item_catalog.tres")
const SAVE_DATABASE := preload("res://scripts/game_save_database.gd")
const LEGACY_INVENTORY_FILE := "user://world_objects_inventory.csv"

var objects: Dictionary = {}

func _ready() -> void:
	_load_catalog()
	_migrate_legacy_inventory()

func _load_catalog() -> void:
	objects.clear()
	for item in ITEM_CATALOG.get("items") as Array:
		if item == null:
			continue
		var item_id := str(item.get("id"))
		if item_id.is_empty() or objects.has(item_id):
			push_error("ID vacío o duplicado en data/items/item_catalog.tres: " + item_id)
			continue
		objects[item_id] = item.call("to_dictionary")

func _migrate_legacy_inventory() -> void:
	var saved_inventory: Dictionary = SAVE_DATABASE.load_inventory_state()
	if saved_inventory.is_empty():
		saved_inventory = _read_legacy_inventory()
		if not saved_inventory.is_empty():
			var valid_inventory: Dictionary = {}
			for item_id in saved_inventory:
				var definition: Dictionary = objects.get(str(item_id), {})
				if not definition.is_empty() and str(definition.get("category", "")) != "moneda":
					valid_inventory[str(item_id)] = maxi(0, int(saved_inventory[item_id]))
			var old_player_state: Dictionary = SAVE_DATABASE.load_player_state()
			if not old_player_state.has("gold"):
				old_player_state["gold"] = _legacy_currency_value(saved_inventory)
				SAVE_DATABASE.save_player_state(old_player_state)
			SAVE_DATABASE.save_inventory_state(valid_inventory)
	if FileAccess.file_exists(LEGACY_INVENTORY_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_INVENTORY_FILE))

func _read_legacy_inventory() -> Dictionary:
	var result: Dictionary = {}
	if not FileAccess.file_exists(LEGACY_INVENTORY_FILE):
		return result
	var file := FileAccess.open(LEGACY_INVENTORY_FILE, FileAccess.READ)
	if file == null:
		return result
	file.get_csv_line()
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.size() >= 6 and objects.has(str(row[0]).strip_edges()):
			result[str(row[0]).strip_edges()] = maxi(0, int(str(row[5]).strip_edges()))
	file.close()
	return result

func _legacy_currency_value(legacy_inventory: Dictionary) -> int:
	var total := 0
	for item_id in legacy_inventory:
		var definition: Dictionary = objects.get(str(item_id), {})
		if str(item_id).begins_with("moneda_oro_") and not definition.is_empty():
			total += int(legacy_inventory[item_id]) * int(definition.get("value", 0))
	return total

func get_definition(item_id: String) -> Dictionary:
	return (objects.get(item_id, {}) as Dictionary).duplicate(true)

func get_item_resource(item_id: String) -> FichaObjeto:
	return ITEM_CATALOG.call("get_item", item_id) as FichaObjeto

func get_catalog_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for item_id in objects:
		var definition: Dictionary = objects[item_id]
		entries.append({"id": item_id, "name": str(definition.get("display_name", item_id)), "category": str(definition.get("category", "")), "value": int(definition.get("value", 0))})
	return entries

func reset_inventory() -> void:
	SAVE_DATABASE.guardar_secciones({"inventory": {}, "inventory_instances": {}})
