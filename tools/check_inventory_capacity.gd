extends SceneTree

const SAVE = preload("res://scripts/game_save_database.gd")
const MISSION = preload("res://scripts/guardian_fruit_mission.gd")

class QuestFlags extends Node:
	var flags: Dictionary = {}
	func has_flag(key: String) -> bool:
		return flags.has(key)
	func set_flag(key: String) -> void:
		flags[key] = true

class TestDrop extends WorldItem:
	func can_interact_with(_character: Node2D) -> bool:
		return not collected_from_world

func _initialize() -> void:
	call_deferred("run_check")

func run_check() -> void:
	if not OS.get_user_data_dir().contains("equilibrio_pruebas_"):
		push_error("Ejecutar con datos de usuario temporales.")
		quit(1)
		return
	SAVE.writes_suspended = false
	var player = load("res://scenes/characters/nahui.tscn").instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var inventory: InventoryComponent = player.inventory_component
	inventory._almacen.cargar({})
	assert(inventory.add_item("espada_nahui", 24))
	assert(not player.add_item("casco_cuero"))
	assert(inventory.get_quantity("espada_nahui") == 24)
	var drop := TestDrop.new()
	drop.ficha_objeto = load("res://data/items/fruta_espiritual.tres")
	var area := Area2D.new()
	area.name = "ZonaRecogida"
	drop.add_child(area)
	root.add_child(drop)
	assert(not drop.interact(player))
	assert(drop.visible and not drop.collected_from_world)
	var flags := QuestFlags.new()
	var mission = MISSION.new()
	mission.configure(flags)
	var result = mission.interact(player)
	assert(result.lines.has("Cuando tengas espacio en el inventario vuelve"))
	assert(not flags.has_flag("guardian_sword_given"))
	assert(inventory.remove_item("espada_nahui"))
	assert(mission.interact(player).inventory_changed)
	assert(flags.has_flag("guardian_sword_given"))
	assert(inventory.remove_item("espada_nahui"))
	assert(drop.interact(player))
	assert(drop.collected_from_world and not drop.visible)
	assert(player._received_item_count == 2)
	assert(inventory.remove_item("espada_nahui"))
	assert(player.add_item("casco_cuero", 1, null, false))
	assert(player._received_item_count == 2)
	# Una pila parcialmente ocupada acepta unidades sin necesitar otra casilla.
	var stack := FichaObjeto.new()
	stack.id = &"prueba_pila"
	stack.apilable = true
	stack.tamano_maximo_pila = 10
	var catalog := CatalogoObjetos.new()
	catalog.items.assign([stack])
	var isolated := InventoryComponent.new()
	isolated.catalogo_objetos = catalog
	assert(isolated.add_item("prueba_pila", 239))
	assert(isolated.can_add_item("prueba_pila", 1))
	assert(not isolated.can_add_item("prueba_pila", 2))
	assert(not isolated.add_item("prueba_pila", 2))
	assert(isolated.get_quantity("prueba_pila") == 239)
	assert(isolated.add_item("prueba_pila", 1))
	await create_timer(1.6).timeout
	assert(player._received_item_count == 0)
	drop.free()
	mission.free()
	flags.free()
	isolated.free()
	player.free()
	print("INVENTORY_CAPACITY_OK: rechazo sin pérdidas, suelo, recompensa pendiente, pilas e iconos")
	quit()
