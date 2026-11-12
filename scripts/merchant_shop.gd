extends Node2D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const DIALOGUE_SCRIPT = preload("res://scripts/dialogue_controller.gd")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")
const MERCHANT_INVENTORY_SCRIPT = preload("res://scripts/merchant_inventory_component.gd")
const MARKET_SCREEN_SCRIPT = preload("res://scripts/merchant_market_screen.gd")

signal exit_requested

@export_node_path("CharacterBody2D") var ruta_comerciante: NodePath = ^"Comerciante"
@export_node_path("Area2D") var ruta_zona_salida: NodePath = ^"ZonaSalida"
@export_node_path("Marker2D") var ruta_entrada_jugador: NodePath = ^"PuntoEntradaJugador"
@export_range(20.0, 300.0, 1.0) var distancia_interaccion := 120.0

var _player: PLAYER_SCRIPT
var _dialogue: DIALOGUE_SCRIPT
var _quest_manager: QUEST_MANAGER_SCRIPT
var _merchant_inventory: MERCHANT_INVENTORY_SCRIPT
var _market_screen: MARKET_SCREEN_SCRIPT
var _pending_market_after_dialogue := false

@onready var _merchant: ENEMY_SCRIPT = get_node_or_null(ruta_comerciante) as ENEMY_SCRIPT
@onready var _exit_area: Area2D = get_node_or_null(ruta_zona_salida) as Area2D
@onready var _entry_marker: Marker2D = get_node_or_null(ruta_entrada_jugador) as Marker2D
@onready var _prompt: Label = get_node_or_null("Interfaz/Indicacion") as Label
@onready var _market: MARKET_SCREEN_SCRIPT = get_node_or_null("InterfazMercado/PantallaMercado") as MARKET_SCREEN_SCRIPT

func configure(player: PLAYER_SCRIPT, dialogue: DIALOGUE_SCRIPT, quest_manager: QUEST_MANAGER_SCRIPT) -> void:
	_player = player
	_dialogue = dialogue
	_quest_manager = quest_manager
	_merchant_inventory = _merchant.get_node_or_null("InventarioMercader") as MERCHANT_INVENTORY_SCRIPT if is_instance_valid(_merchant) else null
	_market_screen = _market
	if is_instance_valid(_market_screen):
		_market_screen.bind(_player, _merchant_inventory)
	if is_instance_valid(_dialogue) and not _dialogue.dialogue_closed.is_connected(_on_dialogue_closed):
		_dialogue.dialogue_closed.connect(_on_dialogue_closed)
	if is_instance_valid(_merchant):
		_merchant.configure_context(_player, _quest_manager)
	# La corrupción afecta también a quienes estén fuera del valle cuando se visita la tienda.
	if is_instance_valid(_quest_manager) and _quest_manager.has_flag("world_corrupted") and is_instance_valid(_merchant):
		_merchant.set_hostile(true)

func get_entry_marker() -> Marker2D:
	return _entry_marker

func _ready() -> void:
	# Mantiene a Ivo detrás del mostrador sin modificar su perfil del valle.
	if is_instance_valid(_merchant):
		_merchant.rango_patrulla = 20.0
	if is_instance_valid(_prompt):
		_prompt.hide()

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(_player) or not is_instance_valid(_merchant):
		return
	var market_open := is_instance_valid(_market_screen) and _market_screen.visible
	var dialogue_open := is_instance_valid(_dialogue) and _dialogue.is_open()
	var can_interact := is_instance_valid(_dialogue) and not dialogue_open and not market_open
	var near_exit := is_instance_valid(_exit_area) and _exit_area.overlaps_body(_player)
	var near_merchant := not _merchant.defeated and (not _merchant.es_hostil or _merchant.puede_ofrecer_compensacion()) and _player.global_position.distance_to(_merchant.global_position) <= distancia_interaccion
	_merchant.set_patrol_paused(near_merchant or dialogue_open or market_open)
	if is_instance_valid(_prompt):
		_prompt.visible = can_interact and (near_exit or near_merchant)
		if near_exit:
			_prompt.text = "E  ·  SALIR AL VALLE"
		elif near_merchant:
			_prompt.text = "E · OFRECER COMPENSACIÓN A IVO" if _merchant.puede_ofrecer_compensacion() else "E  ·  HABLAR CON IVO"
	if can_interact and Input.is_action_just_pressed("interact"):
		interact()

func interact() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_merchant) or not is_instance_valid(_dialogue) or _dialogue.is_open():
		return
	var near_exit := is_instance_valid(_exit_area) and _exit_area.overlaps_body(_player)
	var near_merchant := not _merchant.defeated and (not _merchant.es_hostil or _merchant.puede_ofrecer_compensacion()) and _player.global_position.distance_to(_merchant.global_position) <= distancia_interaccion
	if near_exit:
		exit_requested.emit()
	elif near_merchant:
		if _merchant.puede_ofrecer_compensacion():
			_player.reconciliacion_solicitada.emit(_merchant)
			return
		_merchant.set_patrol_paused(true)
		_pending_market_after_dialogue = true
		_dialogue.show_npc_dialogue(_merchant, _quest_manager)
		if not _dialogue.is_open():
			_pending_market_after_dialogue = false

func _on_dialogue_closed(mode: String) -> void:
	if not _pending_market_after_dialogue or mode != "npc":
		return
	_pending_market_after_dialogue = false
	if is_instance_valid(_merchant) and not _merchant.es_hostil and is_instance_valid(_market_screen):
		_merchant.set_patrol_paused(true)
		_market_screen.open()
