extends Node
class_name ValleyInteractionCoordinator

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const INTERACTION_CONTROLLER_SCRIPT = preload("res://scripts/interaction_controller.gd")
const INTERACTION_CONTEXT_SCRIPT = preload("res://scripts/interaction_context.gd")
const GUARDIAN_SCRIPT = preload("res://scripts/guardian.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const CAVE_GATE_SCRIPT = preload("res://scripts/cave_gate.gd")
const REWARDS_SCRIPT = preload("res://scripts/combat_rewards_component.gd")
const TERRAIN_SCRIPT = preload("res://scripts/valley_terrain.gd")
const WORLD_ITEM_SCRIPT = preload("res://scripts/world_item.gd")

var _player: PLAYER_SCRIPT
var _interaction: INTERACTION_CONTROLLER_SCRIPT
var _guardian: GUARDIAN_SCRIPT
var _temple_area: Area2D
var _merchant_shop_area: Area2D
var _cave_gate: CAVE_GATE_SCRIPT
var _rewards: REWARDS_SCRIPT
var _terrain: TERRAIN_SCRIPT
var _quest_manager: Node
var _prompt: Label
var _message_time := 0.0

func configure(player: PLAYER_SCRIPT, interaction: INTERACTION_CONTROLLER_SCRIPT, guardian: GUARDIAN_SCRIPT, temple_area: Area2D, merchant_shop_area: Area2D, cave_gate: CAVE_GATE_SCRIPT, rewards: REWARDS_SCRIPT, terrain: TERRAIN_SCRIPT, quest_manager: Node, prompt: Label) -> void:
	_player = player
	_interaction = interaction
	_guardian = guardian
	_temple_area = temple_area
	_merchant_shop_area = merchant_shop_area
	_cave_gate = cave_gate
	_rewards = rewards
	_terrain = terrain
	_quest_manager = quest_manager
	_prompt = prompt

func show_message(text: String, duration: float) -> void:
	_prompt.text = TranslationServer.translate(text)
	_prompt.show()
	_message_time = duration

func get_context() -> INTERACTION_CONTEXT_SCRIPT:
	return _interaction.get_context(_player, _temple_area, _guardian, _rewards.get_enemies())

func dispatch_current_interaction() -> void:
	_interaction.dispatch(get_context(), _player)

func process_world(delta: float, inside_temple: bool) -> void:
	_message_time = maxf(0.0, _message_time - delta)
	if inside_temple:
		return
	var near_cave_wall := not _cave_gate.is_open and _player.global_position.distance_to(_cave_gate.global_position) < 145.0
	var context := get_context()
	var target_kind := context.kind
	var near_guardian := target_kind == INTERACTION_CONTEXT_SCRIPT.Kind.GUARDIAN
	var near_item := target_kind == INTERACTION_CONTEXT_SCRIPT.Kind.ITEM
	var item_target: WORLD_ITEM_SCRIPT = context.target as WORLD_ITEM_SCRIPT if near_item else null
	var nearby_npc: ENEMY_SCRIPT = context.target as ENEMY_SCRIPT if target_kind == INTERACTION_CONTEXT_SCRIPT.Kind.NPC else null
	var near_temple := target_kind == INTERACTION_CONTEXT_SCRIPT.Kind.TEMPLE
	var near_merchant_shop := is_instance_valid(_merchant_shop_area) and _merchant_shop_area.overlaps_body(_player)
	if _message_time <= 0.0:
		_update_prompt(context, near_temple, near_merchant_shop, near_cave_wall, near_guardian, near_item, item_target, nearby_npc)
	if _interaction.is_action_pressed(context):
		_interaction.dispatch(context, _player)
	var limit_right := _terrain.world_width - 120.0
	if _player.global_position.x > limit_right:
		show_message("EL CAMINO SIGUE MÁS ALLÁ DEL VALLE…", 5.0)
		_player.global_position.x = limit_right

func _update_prompt(context: INTERACTION_CONTEXT_SCRIPT, near_temple: bool, near_merchant_shop: bool, near_cave_wall: bool, near_guardian: bool, near_item: bool, item_target: WORLD_ITEM_SCRIPT, nearby_npc: ENEMY_SCRIPT) -> void:
	if near_merchant_shop:
		_prompt.text = str(_merchant_shop_area.get("entry_prompt"))
	elif near_temple:
		var temple_prompt_property := "entry_prompt" if bool(_temple_area.call("is_unlocked", _quest_manager)) else "sealed_prompt"
		_prompt.text = str(_temple_area.get(temple_prompt_property))
	elif near_cave_wall:
		_prompt.hide()
		return
	elif near_guardian:
		_prompt.text = "E  ·  ENTREGAR LA FRUTA" if _guardian.should_show_delivery_prompt(_player) else "E  ·  HABLAR CON LA GUARDIANA"
	elif near_item:
		var action_label := str(_interaction.get_action_prompt(context))
		if is_instance_valid(item_target) and item_target.get_item_id() == _guardian.get_mission_item_id():
			_prompt.text = "%s  ·  RECOGER LA FRUTA ESPIRITUAL" % action_label
		else:
			var item_name := item_target.get_display_name() if is_instance_valid(item_target) else tr("OBJETO")
			_prompt.text = "%s  ·  %s%s" % [action_label, tr("RECOGER "), TranslationServer.translate(item_name)]
	elif is_instance_valid(nearby_npc):
		_prompt.text = ("E · OFRECER COMPENSACIÓN A " if nearby_npc.puede_ofrecer_compensacion() else tr("E  ·  HABLAR CON ")) + TranslationServer.translate(nearby_npc.nombre_visible)
	else:
		_prompt.hide()
		return
	_prompt.text = TranslationServer.translate(_prompt.text)
	_prompt.show()
