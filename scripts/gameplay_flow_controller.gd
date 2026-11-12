extends Node

const HUD_SCRIPT = preload("res://scripts/game_hud.gd")
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const INVENTORY_SCRIPT = preload("res://scripts/inventory_screen.gd")
const DIALOGUE_SCRIPT = preload("res://scripts/dialogue_controller.gd")
const TRANSITION_SCRIPT = preload("res://scripts/level_transition_controller.gd")
const MENU_MUERTE_SCENE = preload("res://scenes/ui/menu_muerte.tscn")
const PAUSE_MENU_SCENE = preload("res://scenes/ui/menu_pausa.tscn")
const TOUCH_CONTROLS_SCENE = preload("res://scenes/ui/touch_controls.tscn")
const SETTINGS_SCRIPT = preload("res://scripts/game_settings.gd")
const SAVE_DATABASE = preload("res://scripts/game_save_database.gd")

enum Mode { ACTIVE, INVENTORY, PAUSE, DIALOGUE, MUERTE }

signal magic_slot_requested(slot_index: int)
signal magic_slot_selected(slot_index: int)
signal attack_requested
signal interact_requested
signal fruit_choice_requested(accepted: bool)

var mode: Mode = Mode.ACTIVE
var _hud: HUD_SCRIPT
var _inventory: INVENTORY_SCRIPT
var _dialogue: DIALOGUE_SCRIPT
var _transitions: TRANSITION_SCRIPT
var _player: PLAYER_SCRIPT
var _pause_menu: CanvasLayer
var _touch_controls: CanvasLayer
var _touch_controls_enabled := false
var _slot_picker: CanvasLayer
var _slot_saving := false
var _menu_muerte: CanvasLayer
var _cambiando_escena := false

func configure(hud: HUD_SCRIPT, inventory: INVENTORY_SCRIPT, dialogue: DIALOGUE_SCRIPT, transitions: TRANSITION_SCRIPT, player: PLAYER_SCRIPT) -> void:
	_hud = hud
	_hud.acuerdo_abierto.connect(dialogue_started)
	_hud.acuerdo_cerrado.connect(dialogue_closed)
	_inventory = inventory
	_dialogue = dialogue
	_transitions = transitions
	_player = player
	process_mode = Node.PROCESS_MODE_ALWAYS
	_inventory.close_requested.connect(_close_inventory)
	_build_pause_menu()
	_build_touch_controls()
	_menu_muerte = MENU_MUERTE_SCENE.instantiate() as CanvasLayer
	add_child(_menu_muerte)
	_menu_muerte.recargar_solicitado.connect(_restart_game)
	_menu_muerte.menu_principal_solicitado.connect(_return_to_main_menu)
	_player.murio.connect(_on_player_died)

func toggle_debug_panel() -> void:
	if is_instance_valid(_touch_controls):
		_touch_controls.call("toggle_debug_panel")

func is_inventory_open() -> bool:
	return mode == Mode.INVENTORY

func is_pause_open() -> bool:
	return mode == Mode.PAUSE

func can_use_world_actions() -> bool:
	return mode == Mode.ACTIVE and not _transitions.is_transitioning()

func toggle_inventory() -> void:
	if _transitions.is_transitioning() or _dialogue.is_open() or mode not in [Mode.ACTIVE, Mode.INVENTORY]:
		return
	_set_inventory_open(mode != Mode.INVENTORY)

func toggle_pause() -> void:
	if _transitions.is_transitioning() or mode not in [Mode.ACTIVE, Mode.PAUSE]:
		return
	if mode == Mode.PAUSE:
		_resume_game()
		return
	mode = Mode.PAUSE
	_touch_controls.call("set_controls_enabled", false)
	_pause_menu.call("show_menu")
	get_tree().paused = true

func dialogue_started() -> void:
	if mode == Mode.MUERTE:
		get_tree().paused = true
		return
	mode = Mode.DIALOGUE
	_hud.get_contextual_prompt().hide()

func dialogue_closed() -> void:
	if mode == Mode.MUERTE:
		get_tree().paused = true
		return
	if mode == Mode.DIALOGUE:
		mode = Mode.ACTIVE
	get_tree().paused = mode != Mode.ACTIVE

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if mode == Mode.MUERTE:
		if event.is_action_pressed("restart") and not event.is_echo():
			_restart_game()
			get_viewport().set_input_as_handled()
		return
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		toggle_debug_panel()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
		toggle_pause()
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or mode == Mode.MUERTE:
		return
	if can_use_world_actions() and not _transitions.is_inside_merchant_shop():
		for slot_index in range(4):
			if Input.is_action_just_pressed("spell_slot_%d" % (slot_index + 1)):
				magic_slot_selected.emit(slot_index)
				break
	if Input.is_action_just_pressed("inventory") and mode in [Mode.ACTIVE, Mode.INVENTORY] and not _dialogue.is_open() and not _transitions.is_transitioning():
		toggle_inventory()
		return
	if _dialogue.is_open():
		if _dialogue.get_mode() == "choice":
			if Input.is_action_just_pressed("choose_yes"):
				fruit_choice_requested.emit(true)
			elif Input.is_action_just_pressed("choose_no"):
				fruit_choice_requested.emit(false)
		elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack"):
			_dialogue.advance()

func _build_pause_menu() -> void:
	_pause_menu = PAUSE_MENU_SCENE.instantiate() as CanvasLayer
	_pause_menu.resume_requested.connect(_resume_game)
	_pause_menu.main_menu_requested.connect(_return_to_main_menu)
	_pause_menu.restart_requested.connect(_restart_game)
	_pause_menu.quit_requested.connect(_quit_game)
	_pause_menu.save_requested.connect(_show_save_slots)
	_pause_menu.load_requested.connect(_show_load_slots)
	_pause_menu.continue_saved_requested.connect(_continue_saved)
	add_child(_pause_menu)
	_slot_picker = preload("res://scenes/ui/selector_partidas.tscn").instantiate()
	add_child(_slot_picker)
	_slot_picker.slot_selected.connect(_on_slot_selected)

func _show_save_slots() -> void:
	_slot_saving = true
	_slot_picker.show_slots(true, true)

func _show_load_slots() -> void:
	_slot_saving = false
	_slot_picker.show_slots(false, true)

func _continue_saved() -> void:
	var slot := SAVE_DATABASE.latest_slot()
	if slot > 0:
		_slot_saving = false
		_slot_picker.show_slots(false, true)
		_slot_picker.seleccionar_ranura(slot)

func _on_slot_selected(slot: int) -> void:
	if _slot_saving:
		if not _player._save_player_state():
			_pause_menu.show_save_notice("No se pudo preparar el guardado. Intentá nuevamente.")
			return
		var position: Vector2 = _player.global_position
		if _transitions.is_inside_merchant_shop():
			position = _transitions._merchant_return_position
		elif _transitions.get_current_temple() != null:
			position = _transitions._return_position
		if not SAVE_DATABASE.save_slot(slot, position):
			push_error("No se pudo guardar la partida en la ranura %d." % slot)
			_pause_menu.show_save_notice("No se pudo guardar la partida. Intentá nuevamente.")
		else:
			_pause_menu.show_save_notice("Partida guardada en la ranura %d." % slot)
	else:
		if SAVE_DATABASE.load_slot(slot):
			get_tree().paused = false
			get_tree().reload_current_scene()
		else:
			push_error("No se pudo cargar la ranura %d." % slot)
			_pause_menu.show_save_notice("No se pudo cargar la partida seleccionada.")

func _build_touch_controls() -> void:
	_touch_controls = TOUCH_CONTROLS_SCENE.instantiate() as CanvasLayer
	_touch_controls.pause_requested.connect(toggle_pause)
	_touch_controls.inventory_close_requested.connect(_close_inventory)
	_touch_controls.inventory_toggle_requested.connect(toggle_inventory)
	_touch_controls.magic_slot_requested.connect(_on_touch_magic)
	_touch_controls.attack_requested.connect(_on_touch_attack)
	_touch_controls.interact_requested.connect(_on_touch_interact)
	_touch_controls.curacion_solicitada.connect(_on_touch_curacion)
	_touch_controls.mana_solicitado.connect(_on_touch_mana)
	add_child(_touch_controls)
	_touch_controls.call("configure_debug", _player)
	_touch_controls_enabled = SETTINGS_SCRIPT.get_touch_controls_enabled()
	_touch_controls.call("set_controls_enabled", _touch_controls_enabled)

func _on_touch_mana() -> void:
	if can_use_world_actions() and not get_tree().paused:
		_player.recuperacion_mana.usar()

func _on_touch_curacion() -> void:
	if can_use_world_actions() and not get_tree().paused:
		_player.curacion.usar()

func _on_touch_magic(slot_index: int) -> void:
	if can_use_world_actions():
		magic_slot_requested.emit(slot_index)

func _on_touch_attack() -> void:
	if _dialogue.is_open():
		_dialogue.advance()
	elif can_use_world_actions():
		attack_requested.emit()

func _on_touch_interact() -> void:
	if _dialogue.is_open():
		if _dialogue.get_mode() != "choice":
			_dialogue.advance()
	elif can_use_world_actions():
		interact_requested.emit()

func _close_inventory() -> void:
	if is_inventory_open():
		_set_inventory_open(false)

func _set_inventory_open(open: bool) -> void:
	mode = Mode.INVENTORY if open else Mode.ACTIVE
	_inventory.visible = open
	_touch_controls.call("set_inventory_mode", open)
	get_tree().paused = open
	if open:
		_hud.get_contextual_prompt().hide()
		_inventory.refresh()
		_hud.set_magic_selector_visible(false)
	else:
		_hud.set_magic_selector_visible(true)
	var temple = _transitions.get_current_temple()
	if temple != null:
		temple.temple_hud.visible = not open

func _resume_game() -> void:
	if mode == Mode.MUERTE:
		return
	mode = Mode.ACTIVE
	get_tree().paused = false
	_pause_menu.call("hide_menu")
	_touch_controls.call("set_controls_enabled", _touch_controls_enabled)

func _on_player_died() -> void:
	if mode == Mode.MUERTE:
		return
	mode = Mode.MUERTE
	_inventory.hide()
	_inventory.item_action_menu.hide()
	_pause_menu.hide_menu()
	_pause_menu.save_notice.hide()
	_slot_picker.hide()
	_slot_picker.get_node("Confirmar").hide()
	_touch_controls.call("set_controls_enabled", false)
	_hud.hide()
	_menu_muerte.mostrar()
	get_tree().paused = true

func _return_to_main_menu() -> void:
	if _cambiando_escena:
		return
	_cambiando_escena = true
	call_deferred("_volver_al_menu")

func _volver_al_menu() -> void:
	var arbol := get_tree()
	var error := arbol.change_scene_to_file("res://scenes/menu.tscn")
	if error == OK:
		arbol.paused = false
	else:
		_mostrar_error_cambio("No se pudo abrir el menú principal. Intentá nuevamente.")

func _restart_game() -> void:
	if _cambiando_escena:
		return
	_cambiando_escena = true
	call_deferred("_recargar_nivel")

func _recargar_nivel() -> void:
	var arbol := get_tree()
	if arbol.current_scene == null or not SAVE_DATABASE.restaurar_entrada_nivel(arbol.current_scene.scene_file_path):
		_mostrar_error_cambio("No se pudo restaurar el estado de entrada del nivel.")
		return
	var error := arbol.reload_current_scene()
	if error == OK:
		arbol.paused = false
	else:
		SAVE_DATABASE.cancelar_recarga_nivel()
		_mostrar_error_cambio("No se pudo recargar el nivel. Intentá nuevamente.")

func _mostrar_error_cambio(mensaje: String) -> void:
	_cambiando_escena = false
	if mode == Mode.MUERTE:
		_menu_muerte.mostrar_error(mensaje)
	else:
		_pause_menu.show_save_notice(mensaje)

func _quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()

