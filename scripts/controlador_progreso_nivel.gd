extends Node
class_name ControladorProgresoNivel

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const GUARDIAN_SCRIPT = preload("res://scripts/guardian.gd")
const WORLD_ITEM_SCRIPT = preload("res://scripts/world_item.gd")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")
const REWARDS_SCRIPT = preload("res://scripts/combat_rewards_component.gd")
const CAVE_GATE_SCRIPT = preload("res://scripts/cave_gate.gd")
const CORRUPTION_SCRIPT = preload("res://scripts/world_corruption_controller.gd")
const PARALLAX_SCRIPT = preload("res://scripts/valley_parallax.gd")
const EFFECTS_SCRIPT = preload("res://scripts/combat_effects_component.gd")
const HUD_SCRIPT = preload("res://scripts/game_hud.gd")
const TRANSITIONS_SCRIPT = preload("res://scripts/level_transition_controller.gd")
const INTERACTION_SCRIPT = preload("res://scripts/valley_interaction_coordinator.gd")

@export_group("Referencias de progreso")
@export_node_path("Node") var ruta_fruta: NodePath = ^"../FrutaSagrada"
@export_node_path("Node") var ruta_guardiana: NodePath = ^"../Guardiana"
@export_node_path("Node") var ruta_puerta_cueva: NodePath = ^"../ParedRompibleDeLaCueva"
@export_node_path("Node") var ruta_recompensas: NodePath = ^"../CombatRewards"
@export_node_path("Node") var ruta_corrupcion: NodePath = ^"../WorldCorruption"
@export_node_path("Node") var ruta_paralaje: NodePath = ^"../CapasDeParalaje"
@export_node_path("Node") var ruta_efectos: NodePath = ^"../CombatEffects"
@export_node_path("Node") var ruta_hud: NodePath = ^"../HUD"
@export_node_path("Node") var ruta_transiciones: NodePath = ^"../LevelTransitions"
@export_node_path("Node") var ruta_interacciones: NodePath = ^"../ValleyInteractionCoordinator"
@export_node_path("Node") var ruta_nahui: NodePath = ^"../Nahui"

var gestor_misiones: QUEST_MANAGER_SCRIPT
var _fruit: WORLD_ITEM_SCRIPT
var _guardian: GUARDIAN_SCRIPT
var _gate: CAVE_GATE_SCRIPT
var _rewards: REWARDS_SCRIPT
var _corruption: CORRUPTION_SCRIPT
var _parallax: PARALLAX_SCRIPT
var _effects: EFFECTS_SCRIPT
var _hud: HUD_SCRIPT
var _transitions: TRANSITIONS_SCRIPT
var _interactions: INTERACTION_SCRIPT
var _player: PLAYER_SCRIPT
var _world_art: Node2D
var _level_root: Node2D
var _initialized := false
var _corrupted := false

func configurar(progress: QUEST_MANAGER_SCRIPT, world_art: Node2D, level_root: Node2D) -> void:
	gestor_misiones = progress
	_world_art = world_art
	_level_root = level_root
	_fruit = get_node_or_null(ruta_fruta) as WORLD_ITEM_SCRIPT
	_guardian = get_node_or_null(ruta_guardiana) as GUARDIAN_SCRIPT
	_gate = get_node_or_null(ruta_puerta_cueva) as CAVE_GATE_SCRIPT
	_rewards = get_node_or_null(ruta_recompensas) as REWARDS_SCRIPT
	_corruption = get_node_or_null(ruta_corrupcion) as CORRUPTION_SCRIPT
	_parallax = get_node_or_null(ruta_paralaje) as PARALLAX_SCRIPT
	_effects = get_node_or_null(ruta_efectos) as EFFECTS_SCRIPT
	_hud = get_node_or_null(ruta_hud) as HUD_SCRIPT
	_transitions = get_node_or_null(ruta_transiciones) as TRANSITIONS_SCRIPT
	_interactions = get_node_or_null(ruta_interacciones) as INTERACTION_SCRIPT
	_player = get_node_or_null(ruta_nahui) as PLAYER_SCRIPT
	if is_instance_valid(_rewards):
		_rewards.configure_quest_manager(gestor_misiones)
		if not _rewards.miniboss_defeated.is_connected(_on_miniboss_defeated):
			_rewards.miniboss_defeated.connect(_on_miniboss_defeated)
		if not _rewards.level_npc_defeated.is_connected(_on_level_npc_defeated):
			_rewards.level_npc_defeated.connect(_on_level_npc_defeated)
	_initialized = true
	_restore_progress()

func mundo_corrupto() -> bool:
	return _corrupted or (is_instance_valid(gestor_misiones) and gestor_misiones.has_flag("world_corrupted"))

func aplicar_corrupcion_mundo() -> void:
	if _corrupted:
		return
	_corrupted = true
	if is_instance_valid(_corruption):
		var enemies: Array[ENEMY_SCRIPT] = []
		if is_instance_valid(_rewards):
			enemies = _rewards.get_enemies()
		_corruption.apply(_world_art, _parallax, _effects, _guardian, _hud, _player, _transitions, enemies)
	if is_instance_valid(gestor_misiones) and not gestor_misiones.has_flag("world_corrupted"):
		gestor_misiones.set_flag("world_corrupted")

func _restore_progress() -> void:
	if not _initialized:
		return
	if is_instance_valid(_gate) and gestor_misiones.has_flag("chief_defeated"):
		_gate.open()
	if is_instance_valid(_fruit):
		_fruit.set_available(not gestor_misiones.has_flag("fruit_taken"))
		if not _fruit.collected.is_connected(_on_fruit_collected):
			_fruit.collected.connect(_on_fruit_collected)
		if not _fruit.collection_failed.is_connected(_on_fruit_collection_failed):
			_fruit.collection_failed.connect(_on_fruit_collection_failed)
	if is_instance_valid(_rewards):
		var defeated_ids: Array[String] = []
		if gestor_misiones.has_flag("nalo_defeated"):
			defeated_ids.append("guard")
		_rewards.register_level_enemies(_level_root, gestor_misiones.has_flag("chief_defeated"), defeated_ids)
	if gestor_misiones.has_flag("world_corrupted"):
		aplicar_corrupcion_mundo()

func _on_fruit_collected(item_id: String, collector: Node) -> void:
	if collector != _player or not is_instance_valid(_guardian) or item_id != _guardian.get_mission_item_id():
		return
	_guardian.mark_fruit_taken()
	gestor_misiones.notificar_suceso("fruit_taken", collector as Node2D)
	if is_instance_valid(_interactions):
		_interactions.show_message("Fruta espiritual guardada. Llévala con la guardiana.", 4.0)

func _on_fruit_collection_failed(_item_id: String) -> void:
	if is_instance_valid(_interactions):
		_interactions.show_message("No hay espacio en el inventario. El objeto queda en el piso.", 3.0)

func _on_miniboss_defeated() -> void:
	if not is_instance_valid(gestor_misiones):
		return
	gestor_misiones.set_flag("chief_defeated")
	if is_instance_valid(_gate) and not _gate.is_open:
		_gate.open()
	if is_instance_valid(_interactions):
		_interactions.show_message("EL JEFE HA CAÍDO. La derrota queda registrada en el valle.", 6.0)

func _on_level_npc_defeated(character_id: String) -> void:
	if character_id == "guard":
		gestor_misiones.set_flag("nalo_defeated")
