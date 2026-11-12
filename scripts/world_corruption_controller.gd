extends Node
class_name WorldCorruptionController

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const GUARDIAN_SCRIPT = preload("res://scripts/guardian.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const HUD_SCRIPT = preload("res://scripts/game_hud.gd")
const EFFECTS_SCRIPT = preload("res://scripts/combat_effects_component.gd")
const PARALLAX_SCRIPT = preload("res://scripts/valley_parallax.gd")
const TRANSITIONS_SCRIPT = preload("res://scripts/level_transition_controller.gd")

func apply(world_art: Node2D, parallax: PARALLAX_SCRIPT, effects: EFFECTS_SCRIPT, guardian: GUARDIAN_SCRIPT, hud: HUD_SCRIPT, player: PLAYER_SCRIPT, transitions: TRANSITIONS_SCRIPT, enemies: Array[ENEMY_SCRIPT]) -> void:
	if is_instance_valid(hud):
		hud.set_world_corrupted(true)
	if is_instance_valid(effects):
		effects.begin_corruption_weather()
	if is_instance_valid(world_art):
		world_art.modulate = Color("#d3a4b0")
	if is_instance_valid(parallax):
		parallax.set_corrupted(true)
	for tree_node in get_tree().get_nodes_in_group("valley_trees"):
		var tree := tree_node as Node2D
		if not is_instance_valid(tree):
			continue
		var natural_tree := tree.get_node_or_null("Natural") as AnimatedSprite2D
		var corrupted_tree := tree.get_node_or_null("Corrupto") as CanvasItem
		if natural_tree == null or corrupted_tree == null:
			continue
		natural_tree.stop()
		natural_tree.visible = false
		corrupted_tree.visible = true
	if is_instance_valid(guardian):
		guardian.visible = true
		guardian.modulate = Color.WHITE
		if is_instance_valid(transitions):
			transitions.set_cached_visibility(guardian, true)
		if is_instance_valid(player):
			guardian.play_state("idle", player.global_position.x)
	for enemy in enemies:
		if is_instance_valid(enemy) and not enemy.defeated:
			enemy.recordar_hecho("world_corrupted", "visto", "valle")
			enemy.set_hostile(true)
