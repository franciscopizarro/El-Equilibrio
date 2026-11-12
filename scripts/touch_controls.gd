extends CanvasLayer

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const DEBUG_PANEL_SCRIPT = preload("res://scripts/debug_panel.gd")

const Behavior = preload("res://scripts/touch_action_button.gd").Behavior

signal pause_requested
signal inventory_close_requested
signal inventory_toggle_requested
signal magic_slot_requested(slot_index: int)
signal attack_requested
signal curacion_solicitada
signal mana_solicitado
signal interact_requested

var active_pointers: Dictionary = {}
var action_press_counts: Dictionary = {}
var stick_pointer_id := -999
var stick_vector := Vector2.ZERO
var stick_base := Vector2.ZERO
var stick_radius := 68.0
var inventory_mode := false

@onready var controls_interface: Control = $Interfaz
@onready var debug_panel: DEBUG_PANEL_SCRIPT = get_node_or_null("ControlesDebug") as DEBUG_PANEL_SCRIPT
@onready var joystick_base: Panel = $Interfaz/Palanca/Base
@onready var joystick_knob: Panel = $Interfaz/Palanca/Base/Perilla
@onready var inventory_close_button: Button = $Interfaz/CerrarInventario
@onready var action_buttons: Array[Button] = [
	$Interfaz/BotonMagia2,
	$Interfaz/BotonMagia1,
	$Interfaz/BotonAtaque,
	$Interfaz/BotonInteractuar,
	$Interfaz/BotonInventario,
	$Interfaz/BotonPausa,
	$Interfaz/BotonCorrer,
	$Interfaz/BotonCuracion,
	$Interfaz/BotonMana
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	get_viewport().size_changed.connect(_on_viewport_resized)
	_refresh_stick_geometry()
	_refresh_visibility()

func configure_debug(player: PLAYER_SCRIPT) -> void:
	if OS.is_debug_build() and is_instance_valid(debug_panel):
		debug_panel.configure(player)

func toggle_debug_panel() -> void:
	if OS.is_debug_build() and is_instance_valid(debug_panel):
		debug_panel.toggle()

func set_controls_enabled(enabled: bool) -> void:
	if is_instance_valid(controls_interface):
		controls_interface.visible = enabled
	_refresh_visibility()
	if not enabled:
		release_all_actions()

func _input(event: InputEvent) -> void:
	if not visible or not controls_interface.is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var was_controlled := active_pointers.has(touch.index)
		if touch.pressed:
			_begin_pointer(touch.position, touch.index)
		else:
			_end_pointer(touch.index)
		if was_controlled or active_pointers.has(touch.index):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _pointer_controls_stick(drag.index):
			_update_stick(drag.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse := event as InputEventMouseButton
		var was_controlled := active_pointers.has(-1)
		if mouse.pressed:
			_begin_pointer(mouse.position, -1)
		else:
			_end_pointer(-1)
		if was_controlled or active_pointers.has(-1):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and active_pointers.has(-1) and _pointer_controls_stick(-1):
		_update_stick((event as InputEventMouseMotion).position)
		get_viewport().set_input_as_handled()

func _begin_pointer(position: Vector2, pointer_id: int) -> void:
	if not controls_interface.is_visible_in_tree() or active_pointers.has(pointer_id):
		return
	if not inventory_mode and _point_inside_stick(position):
		stick_pointer_id = pointer_id
		active_pointers[pointer_id] = -1
		_update_stick(position)
		return
	var button := _button_at(position)
	if button == null:
		return
	var behavior := int(button.get("behavior"))
	if inventory_mode and behavior not in [Behavior.INVENTORY_TOGGLE, Behavior.INVENTORY_CLOSE]:
		return
	active_pointers[pointer_id] = button
	if behavior == Behavior.TOGGLE_ACTION:
		var enabled := not button.button_pressed
		button.set_pressed_no_signal(enabled)
		if enabled:
			_press_action(String(button.get("action_name")))
		else:
			_release_action(String(button.get("action_name")))
		return
	button.set_pressed_no_signal(true)
	match behavior:
		Behavior.PAUSE:
			pause_requested.emit()
		Behavior.INVENTORY_TOGGLE:
			inventory_toggle_requested.emit()
		Behavior.INVENTORY_CLOSE:
			inventory_close_requested.emit()
		Behavior.MAGIC:
			magic_slot_requested.emit(int(button.get("magic_slot")))
		Behavior.ATTACK:
			attack_requested.emit()
		Behavior.INTERACT:
			interact_requested.emit()
		Behavior.CURACION:
			curacion_solicitada.emit()
		Behavior.POCION_MANA:
			mana_solicitado.emit()
		Behavior.ACTION:
			_press_action(String(button.get("action_name")))

func _end_pointer(pointer_id: int) -> void:
	if not active_pointers.has(pointer_id):
		return
	var held: Variant = active_pointers[pointer_id]
	active_pointers.erase(pointer_id)
	if typeof(held) == TYPE_INT and int(held) == -1:
		stick_pointer_id = -999
		stick_vector = Vector2.ZERO
		_set_stick_actions(Vector2.ZERO)
		_update_knob()
	elif held is Button:
		var button := held as Button
		if int(button.get("behavior")) == Behavior.TOGGLE_ACTION:
			return
		button.set_pressed_no_signal(false)
		if int(button.get("behavior")) == Behavior.ACTION:
			_release_action(String(button.get("action_name")))

func _button_at(position: Vector2) -> Button:
	if inventory_mode and inventory_close_button.visible and inventory_close_button.get_global_rect().has_point(position):
		return inventory_close_button
	for button in action_buttons:
		if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(position):
			return button
	return null

func _point_inside_stick(position: Vector2) -> bool:
	var rect := joystick_base.get_global_rect()
	stick_base = rect.position + rect.size * 0.5
	stick_radius = minf(rect.size.x, rect.size.y) * 0.5
	return position.distance_to(stick_base) <= stick_radius

func _refresh_stick_geometry() -> void:
	var rect := joystick_base.get_global_rect()
	stick_base = rect.position + rect.size * 0.5
	stick_radius = minf(rect.size.x, rect.size.y) * 0.5
	stick_vector = stick_vector.limit_length(stick_radius)
	_update_knob()

func _update_stick(position: Vector2) -> void:
	stick_vector = (position - stick_base).limit_length(stick_radius)
	_set_stick_actions(stick_vector / maxf(stick_radius, 1.0))
	_update_knob()

func _update_knob() -> void:
	if not is_instance_valid(joystick_base) or not is_instance_valid(joystick_knob):
		return
	joystick_knob.position = (joystick_base.size - joystick_knob.size) * 0.5 + stick_vector

func _set_stick_actions(direction: Vector2) -> void:
	var next_actions: Array[String] = []
	if direction.x <= -0.28:
		next_actions.append("move_left")
	if direction.x >= 0.28:
		next_actions.append("move_right")
	if direction.y <= -0.38:
		next_actions.append("move_up")
		next_actions.append("jump")
	if direction.y >= 0.38:
		next_actions.append("move_down")
	for action in ["move_left", "move_right", "move_up", "move_down", "jump"]:
		var was_active := int(action_press_counts.get(action, 0)) > 0
		var should_be_active := next_actions.has(action)
		if should_be_active and not was_active:
			_press_action(action)
		elif was_active and not should_be_active:
			_release_action(action)

func _press_action(action: String) -> void:
	var count := int(action_press_counts.get(action, 0))
	action_press_counts[action] = count + 1
	if count == 0:
		Input.action_press(action)

func _release_action(action: String) -> void:
	var count := maxi(0, int(action_press_counts.get(action, 0)) - 1)
	if count == 0:
		action_press_counts.erase(action)
		Input.action_release(action)
	else:
		action_press_counts[action] = count

func set_inventory_mode(is_open: bool) -> void:
	inventory_mode = is_open
	if inventory_mode:
		var sprint_button := get_node_or_null("Interfaz/BotonCorrer") as Button
		if sprint_button != null and sprint_button.button_pressed:
			sprint_button.set_pressed_no_signal(false)
			_release_action("sprint")
		for pointer_id in active_pointers.keys():
			var held: Variant = active_pointers[pointer_id]
			if held is Button and int((held as Button).get("behavior")) == Behavior.INVENTORY_TOGGLE:
				continue
			_end_pointer(int(pointer_id))
	_refresh_visibility()

func _refresh_visibility() -> void:
	if not is_instance_valid(joystick_base) or not is_instance_valid(controls_interface):
		return
	joystick_base.get_parent().visible = not inventory_mode
	inventory_close_button.visible = inventory_mode
	for button in action_buttons:
		button.visible = not inventory_mode

func _on_viewport_resized() -> void:
	_refresh_stick_geometry()

func release_all_actions() -> void:
	for action in action_press_counts.keys():
		Input.action_release(str(action))
	for held in active_pointers.values():
		if held is Button:
			(held as Button).set_pressed_no_signal(false)
	active_pointers.clear()
	action_press_counts.clear()
	stick_pointer_id = -999
	stick_vector = Vector2.ZERO
	_update_knob()

func _pointer_controls_stick(pointer_id: int) -> bool:
	var held: Variant = active_pointers.get(pointer_id, null)
	return typeof(held) == TYPE_INT and int(held) == -1

func _process(_delta: float) -> void:
	var ocultar := inventory_mode
	for pantalla in get_tree().get_nodes_in_group("pantallas_objetos"):
		if pantalla is Control and pantalla.is_visible_in_tree():
			ocultar = true
			break
	$Interfaz/BotonInventario.visible = not ocultar
