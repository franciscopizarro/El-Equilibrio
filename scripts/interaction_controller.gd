extends Node
class_name InteractionController

const GUARDIAN_SCRIPT = preload("res://scripts/guardian.gd")
const INTERACTION_CONTEXT_SCRIPT = preload("res://scripts/interaction_context.gd")

## Selecciona el objetivo contextual de Nahui. El nivel conserva la lógica de
## historia y decide qué hacer con el objetivo elegido.

@export_range(1.0, 500.0, 1.0) var npc_interaction_distance: float = 115.0
@export var interaction_action: StringName = &"interact"

signal temple_requested
signal guardian_requested
signal npc_requested(npc: Node)


func get_context(player: Node2D, temple_area: Area2D, guardian: GUARDIAN_SCRIPT, npcs: Array) -> INTERACTION_CONTEXT_SCRIPT:
	if not is_instance_valid(player):
		return INTERACTION_CONTEXT_SCRIPT.new()
	if is_instance_valid(temple_area) and temple_area.overlaps_body(player):
		return INTERACTION_CONTEXT_SCRIPT.new(INTERACTION_CONTEXT_SCRIPT.Kind.TEMPLE, temple_area)
	if is_instance_valid(guardian) and guardian.can_interact_with(player):
		return INTERACTION_CONTEXT_SCRIPT.new(INTERACTION_CONTEXT_SCRIPT.Kind.GUARDIAN, guardian)
	var nearest_item: Node
	var item_distance := INF
	for candidate in get_tree().get_nodes_in_group("world_items"):
		if not is_instance_valid(candidate) or not (candidate is WorldItem):
			continue
		var item := candidate as WorldItem
		if not item.can_interact_with(player):
			continue
		var distance := player.global_position.distance_to(item.global_position)
		if distance < item_distance:
			nearest_item = item
			item_distance = distance
	if is_instance_valid(nearest_item):
		return INTERACTION_CONTEXT_SCRIPT.new(INTERACTION_CONTEXT_SCRIPT.Kind.ITEM, nearest_item)

	var nearest_npc: Node2D
	var nearest_distance := npc_interaction_distance
	for candidate_variant in npcs:
		var candidate := candidate_variant as Node2D
		if not is_instance_valid(candidate):
			continue
		if candidate.get("defeated") == true or (candidate.get("es_hostil") == true and not candidate.puede_ofrecer_compensacion()):
			continue
		if not candidate.is_visible_in_tree() or not candidate.can_process() or not preload("res://scripts/contacto_combate.gd").linea_libre(player, candidate):
			continue
		var distance := player.global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_npc = candidate
			nearest_distance = distance
	if is_instance_valid(nearest_npc):
		return INTERACTION_CONTEXT_SCRIPT.new(INTERACTION_CONTEXT_SCRIPT.Kind.NPC, nearest_npc)
	return INTERACTION_CONTEXT_SCRIPT.new()


func is_action_pressed(context: INTERACTION_CONTEXT_SCRIPT) -> bool:
	if Input.is_action_just_pressed(interaction_action):
		return true
	if context.kind != INTERACTION_CONTEXT_SCRIPT.Kind.ITEM:
		return false
	var target := context.target as WorldItem
	if not is_instance_valid(target):
		return false
	var custom_action := target.interaction_action
	return not custom_action.is_empty() and Input.is_action_just_pressed(custom_action)


func get_action_prompt(context: INTERACTION_CONTEXT_SCRIPT) -> String:
	var actions: Array[StringName] = [interaction_action]
	if context.kind == INTERACTION_CONTEXT_SCRIPT.Kind.ITEM:
		var target := context.target as WorldItem
		if is_instance_valid(target):
			var custom_action := target.interaction_action
			if not custom_action.is_empty() and custom_action not in actions:
				actions.append(custom_action)
	var labels: PackedStringArray = []
	for action in actions:
		var events := InputMap.action_get_events(action)
		labels.append(events[0].as_text() if not events.is_empty() else String(action).to_upper())
	return " / ".join(labels)


func dispatch(context: INTERACTION_CONTEXT_SCRIPT, player: Node) -> void:
	match context.kind:
		INTERACTION_CONTEXT_SCRIPT.Kind.TEMPLE:
			temple_requested.emit()
		INTERACTION_CONTEXT_SCRIPT.Kind.GUARDIAN:
			guardian_requested.emit()
		INTERACTION_CONTEXT_SCRIPT.Kind.ITEM:
			var item := context.target as WorldItem
			if is_instance_valid(item):
				item.interact(player)
		INTERACTION_CONTEXT_SCRIPT.Kind.NPC:
			var npc := context.target
			if is_instance_valid(npc):
				if npc.puede_ofrecer_compensacion():
					player.reconciliacion_solicitada.emit(npc)
				else:
					npc_requested.emit(npc)
