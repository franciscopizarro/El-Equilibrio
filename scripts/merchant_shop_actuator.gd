extends Area2D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")

signal entry_requested(destination_scene: PackedScene)

@export var destination_scene: PackedScene
@export_node_path("CharacterBody2D") var ruta_nahui: NodePath = ^"../Nahui"
@export var entry_prompt := "PULSA E PARA ENTRAR AL MERCADO"

@onready var _player: PLAYER_SCRIPT = get_node_or_null(ruta_nahui) as PLAYER_SCRIPT
@onready var _prompt: Label = get_node_or_null("Indicacion") as Label

func _ready() -> void:
	if is_instance_valid(_prompt):
		_prompt.hide()

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or get_tree().paused or not is_instance_valid(_player):
		return
	var can_enter := overlaps_body(_player)
	if is_instance_valid(_prompt):
		_prompt.visible = can_enter
	if can_enter and Input.is_action_just_pressed("interact"):
		activate()

func activate() -> void:
	if not is_instance_valid(_player) or not overlaps_body(_player):
		return
	if destination_scene == null:
		push_error("El actuador de la tienda no tiene destination_scene asignada.")
		return
	entry_requested.emit(destination_scene)
