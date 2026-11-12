extends Node2D
class_name WorldItem

signal collected(item_id: String, collector: Node)
signal collection_failed(item_id: String)

@export var ficha_objeto: FichaObjeto
@export var interaction_action: StringName = &"interact"

@onready var interaction_area: Area2D = $ZonaRecogida
var collected_from_world := false

func _ready() -> void:
	add_to_group("world_items")

func get_item_id() -> String:
	return str(ficha_objeto.id) if ficha_objeto != null else ""

func get_display_name() -> String:

	return ficha_objeto.nombre_objeto if ficha_objeto != null else str(name)

func can_interact_with(character: Node2D) -> bool:
	return not collected_from_world and is_instance_valid(character) and visible and interaction_area.overlaps_body(character)

func interact(collector: Node) -> bool:
	if collected_from_world or not is_instance_valid(collector):
		return false
	var collector_2d := collector as Node2D
	if not is_instance_valid(collector_2d) or not can_interact_with(collector_2d):
		return false
	var item_id := get_item_id()
	if item_id.is_empty() or not collector.has_method("add_item") or not bool(collector.call("add_item", item_id)):
		collection_failed.emit(item_id)
		return false
	collected_from_world = true
	visible = false
	interaction_area.set_deferred("monitoring", false)
	remove_from_group("world_items")
	collected.emit(item_id, collector)
	return true

func set_available(is_available: bool) -> void:
	collected_from_world = not is_available
	visible = is_available
	interaction_area.set_deferred("monitoring", is_available)
	if is_available:
		add_to_group("world_items")
	else:
		remove_from_group("world_items")
