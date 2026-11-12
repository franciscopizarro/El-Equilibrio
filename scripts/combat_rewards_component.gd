extends Node
class_name CombatRewardsComponent

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const COIN_SCRIPT = preload("res://scripts/gold_coin.gd")

signal hit_effect_requested(at: Vector2, miniboss_hit: bool, defeated: bool)
signal message_requested(message: String, duration: float)
signal miniboss_defeated
signal level_npc_defeated(id_personaje: String)
signal world_drop_spawned(drop: Node)
signal npc_registered(npc: Node)

@export_group("Botín de monedas")
@export var coin_scene: PackedScene = preload("res://scenes/items/gold_coin.tscn")
@export var catalogo_objetos: CatalogoObjetos = preload("res://data/items/item_catalog.tres")
@export_range(0, 12, 1) var minimum_coin_drops := 1
@export_range(0, 12, 1) var maximum_coin_drops := 3
@export_range(0.0, 128.0, 1.0) var coin_spacing := 30.0
@export_group("Mensajes")
@export var common_defeat_message := "La criatura cae. Espada +30 de maestría por uso."
@export_range(0.0, 30.0, 0.5) var common_defeat_message_duration := 4.0

var player: PLAYER_SCRIPT
var quest_manager: Node
var _level_root: Node2D
var _enemies: Array[ENEMY_SCRIPT] = []

func _enter_tree() -> void:
	add_to_group("recompensas_combate")

func bind_player(character: PLAYER_SCRIPT) -> void:
	player = character

func configure_quest_manager(progress_manager: Node) -> void:
	quest_manager = progress_manager

func register_level_enemies(level_root: Node2D, miniboss_already_defeated: bool, defeated_npc_ids: Array[String] = []) -> void:
	_level_root = level_root
	_enemies.clear()
	_register_enemies_recursive(level_root, miniboss_already_defeated, defeated_npc_ids)

func get_enemies() -> Array[ENEMY_SCRIPT]:
	return _enemies

func _register_enemies_recursive(parent: Node, miniboss_already_defeated: bool, defeated_npc_ids: Array[String]) -> void:
	for child in parent.get_children():
		if child is ENEMY_SCRIPT:
			var enemy := child as ENEMY_SCRIPT
			enemy.configure_context(player, quest_manager)
			if enemy.es_minijefe and miniboss_already_defeated:
				enemy.queue_free()
			elif defeated_npc_ids.has(enemy.id_personaje):
				enemy.queue_free()
			else:
				enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
				register_enemy(enemy)
		_register_enemies_recursive(child, miniboss_already_defeated, defeated_npc_ids)

func register_enemy(enemy: ENEMY_SCRIPT) -> void:
	if not is_instance_valid(enemy) or _enemies.has(enemy):
		return
	_enemies.append(enemy)
	npc_registered.emit(enemy)
	if not enemy.hit_effect_requested.is_connected(_on_enemy_hit_effect_requested):
		enemy.hit_effect_requested.connect(_on_enemy_hit_effect_requested)
	if not enemy.combat_defeated.is_connected(_on_enemy_defeated):
		enemy.combat_defeated.connect(_on_enemy_defeated)

func _on_enemy_hit_effect_requested(at: Vector2, miniboss_hit: bool, was_defeated: bool) -> void:
	hit_effect_requested.emit(at, miniboss_hit, was_defeated)

func _on_enemy_defeated(enemy: ENEMY_SCRIPT, drop_position: Vector2) -> void:
	_spawn_coin_drops(enemy, drop_position)
	if enemy.es_minijefe:
		miniboss_defeated.emit()
		if is_instance_valid(quest_manager):
			quest_manager.notificar_suceso("chief_defeated", enemy)
	else:
		level_npc_defeated.emit(enemy.id_personaje)
		if enemy.id_personaje == "guard" and is_instance_valid(quest_manager):
			quest_manager.notificar_suceso("nalo_defeated", enemy)
		message_requested.emit(common_defeat_message, common_defeat_message_duration)

func _spawn_coin_drops(enemy: ENEMY_SCRIPT, drop_position: Vector2) -> void:
	if coin_scene == null or catalogo_objetos == null:
		push_warning("El componente de recompensas necesita una escena de moneda y un catálogo de objetos.")
		return
	var currency_entries: Array[Dictionary] = []
	for entry in catalogo_objetos.get_entries():
		if str(entry.get("category", "")) == "moneda" and int(entry.get("value", 0)) > 0:
			currency_entries.append(entry)
	if currency_entries.is_empty():
		push_warning("No hay recursos de moneda con categoría currency y valor positivo en data/items/item_catalog.tres.")
		return
	var drop_minimum := minimum_coin_drops if enemy.minimo_monedas_override < 0 else enemy.minimo_monedas_override
	var drop_maximum := maximum_coin_drops if enemy.maximo_monedas_override < 0 else enemy.maximo_monedas_override
	var drop_count := randi_range(drop_minimum, maxi(drop_minimum, drop_maximum))
	var level_root := enemy.get_parent() as Node2D
	for index in range(drop_count):
		var coin := coin_scene.instantiate() as COIN_SCRIPT
		var currency: Dictionary = currency_entries[randi_range(0, currency_entries.size() - 1)]
		coin.ficha_objeto = catalogo_objetos.get_item(str(currency.get("id", "")))
		coin.picked_up.connect(_on_coin_picked_up)
		level_root.add_child(coin)
		var horizontal_offset := (float(index) - float(drop_count - 1) * 0.5) * coin_spacing
		coin.global_position = drop_position + Vector2(horizontal_offset, 0.0)
		world_drop_spawned.emit(coin)

func _on_coin_picked_up(coin_value: int, collector: Node) -> void:
	if collector == player:
		message_requested.emit(tr("MONEDA DE ORO RECOGIDA · VALOR %d") % coin_value, 2.0)
