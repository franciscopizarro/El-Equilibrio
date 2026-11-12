extends Node

const MISSION_RESULT_SCRIPT = preload("res://scripts/guardian_mission_result.gd")

const SWORD_REWARD_ITEM_ID := "espada_nahui"

@export var ficha_objeto: Resource
@export var perfil_dialogo: Resource

var quest_manager: Node


func configure(progress_manager: Node) -> void:
	quest_manager = progress_manager


func get_item_id() -> String:
	if ficha_objeto != null:
		return str(ficha_objeto.get("id"))
	return "fruta_espiritual"


func has_requested_fruit() -> bool:
	return _has_flag("guardian_request")


func should_show_delivery_prompt(player: Node) -> bool:
	return has_requested_fruit() and not _has_flag("fruit_choice_resolved") and _player_has_fruit(player)


func mark_fruit_taken() -> void:
	_set_flag("fruit_taken")


func interact(player: Node) -> MISSION_RESULT_SCRIPT:
	if not has_requested_fruit():
		_set_flag("guardian_request")
		var request_result := _dialogue([1, 2, 3], "request")
		if _give_sword_reward(player):
			request_result.lines.append(_event_text(15))
			request_result.inventory_changed = true
		else:
			request_result.lines.append("Cuando tengas espacio en el inventario vuelve")
		return request_result

	# También cubre partidas guardadas que ya registraban el pedido antes de
	# que la espada pasara a ser una recompensa de esta conversación.
	if not _has_flag("guardian_sword_given"):
		if not _give_sword_reward(player):
			return _inventory_full_dialogue()
		var reward_result := _dialogue([15], "request")
		reward_result.inventory_changed = true
		return reward_result

	if not _has_flag("fruit_choice_resolved") and _player_has_fruit(player):
		if not bool(player.call("remove_item", get_item_id())):
			return _dialogue([4, 5], "request")
		_set_flag("fruit_delivered")
		var result := _choice()
		result.inventory_changed = true
		return result

	if _has_flag("fruit_delivered") and not _has_flag("fruit_choice_resolved"):
		return _choice()

	if _has_flag("fruit_choice_resolved"):
		return _dialogue([8 if _has_flag("world_corrupted") else 9], "result")

	return _dialogue([6], "request")


func resolve_choice(accept: bool, player: Node) -> MISSION_RESULT_SCRIPT:
	if not _has_flag("fruit_delivered") or _has_flag("fruit_choice_resolved"):
		return null

	if accept:
		_set_flag("fruit_choice_resolved")
		_set_flag("world_corrupted")
		if is_instance_valid(player) and player.has_method("add_spirit_xp"):
			player.call("add_spirit_xp", 25)
		var acceptance_result := _dialogue([10, 11, 12], "result")
		acceptance_result.corrupt_world = true
		return acceptance_result

	if not is_instance_valid(player) or not player.has_method("add_item") or not bool(player.call("add_item", get_item_id())):
		return _inventory_full_dialogue()
	_set_flag("fruit_choice_resolved")
	_set_flag("fruit_refused")
	var resultado_rechazo := _dialogue([13, 14], "result")
	resultado_rechazo.inventory_changed = true
	return resultado_rechazo


func _inventory_full_dialogue() -> MISSION_RESULT_SCRIPT:
	var result := _dialogue([], "request")
	result.lines.append("Cuando tengas espacio en el inventario vuelve")
	return result

func _choice() -> MISSION_RESULT_SCRIPT:
	var result: MISSION_RESULT_SCRIPT = MISSION_RESULT_SCRIPT.new()
	result.kind = MISSION_RESULT_SCRIPT.Kind.CHOICE
	result.speaker = _speaker()
	result.text = _event_text(7)
	result.mode = "result"
	return result


func _dialogue(event_orders: Array, mode: String) -> MISSION_RESULT_SCRIPT:
	var lines := PackedStringArray()
	for event_order in event_orders:
		lines.append(_event_text(int(event_order)))
	var result: MISSION_RESULT_SCRIPT = MISSION_RESULT_SCRIPT.new()
	result.kind = MISSION_RESULT_SCRIPT.Kind.DIALOGUE
	result.speaker = _speaker()
	result.lines = lines
	result.mode = mode
	return result


func _speaker() -> String:
	return str(perfil_dialogo.call("get_display_name")) if is_instance_valid(perfil_dialogo) else tr("GUARDIAN_NAME")


func _event_text(event_order: int) -> String:
	return str(perfil_dialogo.call("get_event_text", event_order)) if is_instance_valid(perfil_dialogo) else ""


func _player_has_fruit(player: Node) -> bool:
	if not is_instance_valid(player):
		return false
	for item in player.get("inventory"):
		if item.get("id") == get_item_id() and int(item.get("quantity", 0)) > 0:
			return true
	return false


func _give_sword_reward(player: Node) -> bool:
	if _has_flag("guardian_sword_given") or not is_instance_valid(player):
		return false
	if not player.has_method("add_item") or not bool(player.call("add_item", SWORD_REWARD_ITEM_ID)):
		return false
	_set_flag("guardian_sword_given")
	return true


func _has_flag(flag_name: String) -> bool:
	return is_instance_valid(quest_manager) and bool(quest_manager.call("has_flag", flag_name))


func _set_flag(flag_name: String) -> void:
	if is_instance_valid(quest_manager):
		quest_manager.call("set_flag", flag_name, true, null if flag_name == "fruit_taken" else get_parent())
