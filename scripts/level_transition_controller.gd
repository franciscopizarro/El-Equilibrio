extends Node
class_name LevelTransitionController

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const WATER_TEMPLE_SCRIPT = preload("res://scripts/water_temple.gd")
const TEMPLE_PROGRESS = preload("res://scripts/temple_progress.gd")

signal temple_exit_requested
signal merchant_shop_exit_requested

var _level: Node2D
var _player: PLAYER_SCRIPT
var _camera: Camera2D
var _temple: WATER_TEMPLE_SCRIPT
var _merchant_shop: Node2D
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _valley_states: Array[Dictionary] = []
var _return_position := Vector2.ZERO
var _merchant_return_position := Vector2.ZERO
var _transition_in_progress := false
var _in_temple := false
var _world_collision_mask := 0
var _temple_collision_mask := 0
var _valley_camera_settings: Dictionary = {}

func _camera_settings(camera: Camera2D) -> Dictionary:
	return {
		"zoom": camera.zoom,
		"position_smoothing_enabled": camera.position_smoothing_enabled,
		"limit_left": camera.limit_left,
		"limit_right": camera.limit_right,
		"limit_top": camera.limit_top,
		"limit_bottom": camera.limit_bottom,
	}

func _apply_camera_settings(settings: Dictionary) -> void:
	for property in settings:
		_camera.set(property, settings[property])
	_camera.reset_smoothing()

func configure(level: Node2D, player: PLAYER_SCRIPT, camera: Camera2D, world_mask: int, temple_mask: int) -> void:
	_level = level
	_player = player
	_camera = camera
	_world_collision_mask = world_mask
	_temple_collision_mask = temple_mask
	_build_fade_overlay()

func is_transitioning() -> bool:
	return _transition_in_progress

func is_inside_temple() -> bool:
	return _in_temple

func is_inside_merchant_shop() -> bool:
	return is_instance_valid(_merchant_shop)

func interact_with_merchant_shop() -> void:
	if is_inside_merchant_shop() and _merchant_shop.has_method("interact"):
		_merchant_shop.call("interact")

func get_current_temple() -> WATER_TEMPLE_SCRIPT:
	return _temple

func register_valley_node(node: Node) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	for state in _valley_states:
		if state.get("node") == node:
			return
	var state: Dictionary = {"node": node, "process_mode": node.process_mode}
	if node is CanvasItem:
		state["visible"] = (node as CanvasItem).visible
	if node is CollisionObject2D:
		state["collision_layer"] = (node as CollisionObject2D).collision_layer
		state["collision_mask"] = (node as CollisionObject2D).collision_mask
	_valley_states.append(state)
	for child in node.get_children():
		register_valley_node(child)

func cache_level_nodes(nodes: Array, excluded: Array) -> void:
	for node in nodes:
		if node in excluded:
			continue
		register_valley_node(node)

func set_cached_visibility(node: Node, value: bool) -> void:
	for index in range(_valley_states.size() - 1, -1, -1):
		var state: Dictionary = _valley_states[index]
		var cached_value: Variant = state.get("node")
		if not is_instance_valid(cached_value):
			_valley_states.remove_at(index)
			continue
		var cached_node := cached_value as Node
		if cached_node.is_queued_for_deletion():
			_valley_states.remove_at(index)
			continue
		if cached_node == node:
			state["visible"] = value
			return

func set_level_active(active: bool) -> void:
	for index in range(_valley_states.size() - 1, -1, -1):
		var state: Dictionary = _valley_states[index]
		var cached_value: Variant = state.get("node")
		if not is_instance_valid(cached_value):
			_valley_states.remove_at(index)
			continue
		var node := cached_value as Node
		if node.is_queued_for_deletion():
			_valley_states.remove_at(index)
			continue
		if not active:
			state["process_mode"] = node.process_mode
			if node is CanvasItem:
				state["visible"] = (node as CanvasItem).visible
			if node is CollisionObject2D:
				state["collision_layer"] = (node as CollisionObject2D).collision_layer
				state["collision_mask"] = (node as CollisionObject2D).collision_mask
		node.process_mode = state["process_mode"] if active else Node.PROCESS_MODE_DISABLED
		if node is CanvasItem:
			(node as CanvasItem).visible = bool(state.get("visible", true)) if active else false
		if node is CollisionObject2D:
			var collision := node as CollisionObject2D
			collision.collision_layer = int(state.get("collision_layer", 0)) if active else 0
			collision.collision_mask = int(state.get("collision_mask", 0)) if active else 0

func enter_water_temple(destination_scene: PackedScene, entrance: String = "valle") -> void:
	if _in_temple or _transition_in_progress or not is_instance_valid(_player):
		return
	if destination_scene == null:
		push_error("El actuador del templo no tiene una escena de destino asignada.")
		return
	var destination := destination_scene.instantiate() as WATER_TEMPLE_SCRIPT
	if destination == null:
		push_error("La escena de destino debe tener el script WaterTemple.")
		return
	var entry_marker := destination.get_node_or_null("PuntoEntradaJugador") as Marker2D
	if entry_marker == null:
		push_error("La escena de destino necesita un Marker2D llamado PuntoEntradaJugador.")
		destination.free()
		return
	var temple_camera := destination.get_node_or_null("ConfiguracionCamara") as Camera2D
	if temple_camera == null:
		push_error("La escena del templo necesita una Camera2D llamada ConfiguracionCamara.")
		destination.free()
		return
	await _fade_to_black()
	_valley_camera_settings = _camera_settings(_camera)
	_return_position = _player.global_position
	set_level_active(false)
	_temple = destination
	_temple.configure(_player)
	_temple.exit_requested.connect(_on_temple_exit_requested)
	_temple.process_mode = Node.PROCESS_MODE_PAUSABLE
	_level.add_child(_temple)
	_in_temple = true
	_temple.zone_requested.connect(_on_temple_zone_requested)
	_player.top_down_mode = false
	_player.temple_context = _temple
	_temple.enter_from(entrance)
	_player.velocity = Vector2.ZERO
	_player.collision_mask = _temple_collision_mask
	_apply_camera_settings(_camera_settings(temple_camera))
	_checkpoint_temple(entrance)
	await _fade_from_black()

func _checkpoint_temple(entrance: String) -> void:
	if not TEMPLE_PROGRESS.commit({"active": true, "zone": _temple.zone_id, "entrance": entrance, "return_position": _return_position}):
		_temple._notice("No se pudo guardar el punto de entrada de la zona.")
		return
	_record_checkpoint()

func _record_checkpoint() -> void:
	if get_tree().current_scene != null:
		var database = preload("res://scripts/game_save_database.gd")
		database.registrar_entrada_nivel(get_tree().current_scene.scene_file_path)
		database.completar_entrada_nivel(_player.obtener_secciones_guardables())

func resume_temple() -> void:
	var state := TEMPLE_PROGRESS.read()
	if not bool(state.get("active", false)):
		return
	var zone := str(state.get("zone", "umbral"))
	if not TEMPLE_PROGRESS.PATHS.has(zone):
		return
	var path: String = TEMPLE_PROGRESS.PATHS[zone]
	if ResourceLoader.load_threaded_request(path, "PackedScene") != OK:
		return
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
		return
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	# La posición del valle se conserva aunque una ranura se guardara dentro del templo.
	_player.global_position = state.get("return_position", _player.global_position)
	await enter_water_temple(packed, str(state.get("entrance", "valle")))

func _on_temple_zone_requested(zone_id: String, entrance: String) -> void:
	change_temple_zone(zone_id, entrance)

func change_temple_zone(zone_id: String, entrance: String) -> void:
	if not _in_temple or _transition_in_progress or not TEMPLE_PROGRESS.PATHS.has(zone_id):
		return
	var path: String = TEMPLE_PROGRESS.PATHS[zone_id]
	var request := ResourceLoader.load_threaded_request(path, "PackedScene")
	if request != OK:
		_temple._busy = false
		_temple._notice("No se pudo cargar la siguiente zona.")
		return
	await _fade_to_black()
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
		_temple._busy = false
		_temple._notice("No se pudo cargar la siguiente zona.")
		await _fade_from_black()
		return
	var packed := ResourceLoader.load_threaded_get(path) as PackedScene
	var destination := packed.instantiate() as WATER_TEMPLE_SCRIPT
	if destination == null:
		_temple._busy = false
		await _fade_from_black()
		return
	_player.temple_context = null
	_temple.free()
	_temple = destination
	_temple.configure(_player)
	_temple.exit_requested.connect(_on_temple_exit_requested)
	_temple.zone_requested.connect(_on_temple_zone_requested)
	_temple.process_mode = Node.PROCESS_MODE_PAUSABLE
	_level.add_child(_temple)
	_player.temple_context = _temple
	_temple.enter_from(entrance)
	_apply_camera_settings(_camera_settings(_temple.get_node("ConfiguracionCamara")))
	_checkpoint_temple(entrance)
	await _fade_from_black()

func leave_water_temple() -> bool:
	if not _in_temple or _transition_in_progress or not is_instance_valid(_player):
		return false
	var water_magic_obtained := _player.water_magic_unlocked
	if not TEMPLE_PROGRESS.commit({"active": false}):
		_temple._busy = false
		_temple._notice("No se pudo guardar la salida. Intenta de nuevo.")
		return water_magic_obtained
	await _fade_to_black()
	_player.temple_context = null
	if is_instance_valid(_temple):
		_temple.queue_free()
	_temple = null
	_in_temple = false
	set_level_active(true)
	_player.top_down_mode = false
	var exit_marker := _level.get_node_or_null("PuntoSalidaTemplo") as Marker2D
	_player.global_position = exit_marker.global_position if is_instance_valid(exit_marker) else _return_position
	_player.velocity = Vector2.ZERO
	_player.collision_mask = _world_collision_mask
	_apply_camera_settings(_valley_camera_settings)
	_record_checkpoint()
	await _fade_from_black()
	return water_magic_obtained

func enter_merchant_shop(destination_scene: PackedScene, dialogue_controller: Node, quest_manager: Node) -> void:
	if _in_temple or is_inside_merchant_shop() or _transition_in_progress or not is_instance_valid(_player):
		return
	if destination_scene == null:
		push_error("El actuador de la tienda no tiene una escena de destino asignada.")
		return
	var destination := destination_scene.instantiate() as Node2D
	if destination == null or destination.get_node_or_null("PuntoEntradaJugador") == null or not destination.has_method("configure") or not destination.has_signal("exit_requested"):
		push_error("La escena de la tienda necesita configure(), exit_requested y un Marker2D PuntoEntradaJugador.")
		if is_instance_valid(destination):
			destination.free()
		return
	await _fade_to_black()
	_merchant_return_position = _player.global_position
	set_level_active(false)
	_merchant_shop = destination
	_merchant_shop.process_mode = Node.PROCESS_MODE_PAUSABLE
	_merchant_shop.connect("exit_requested", _on_merchant_shop_exit_requested)
	_level.add_child(_merchant_shop)
	_merchant_shop.call("configure", _player, dialogue_controller, quest_manager)
	var entry_marker := _merchant_shop.get_node("PuntoEntradaJugador") as Marker2D
	_player.top_down_mode = false
	_player.global_position = entry_marker.global_position
	_player.velocity = Vector2.ZERO
	_player.collision_mask = _world_collision_mask
	await _fade_from_black()

func leave_merchant_shop() -> void:
	if not is_inside_merchant_shop() or _transition_in_progress or not is_instance_valid(_player):
		return
	await _fade_to_black()
	_camera.make_current()
	_camera.reset_smoothing()
	_merchant_shop.queue_free()
	_merchant_shop = null
	set_level_active(true)
	_player.global_position = _merchant_return_position
	_player.velocity = Vector2.ZERO
	_player.top_down_mode = false
	_player.collision_mask = _world_collision_mask
	await _fade_from_black()

func _on_temple_exit_requested() -> void:
	temple_exit_requested.emit()

func _on_merchant_shop_exit_requested() -> void:
	merchant_shop_exit_requested.emit()

func _build_fade_overlay() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "TransicionVisual"
	_fade_layer.layer = 100
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "Fundido"
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)

func _fade_to_black() -> void:
	_transition_in_progress = true
	get_tree().paused = true
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_rect, "color:a", 1.0, 0.55)
	await tween.finished

func _fade_from_black() -> void:
	get_tree().paused = false
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_rect, "color:a", 0.0, 0.65)
	await tween.finished
	_transition_in_progress = false
