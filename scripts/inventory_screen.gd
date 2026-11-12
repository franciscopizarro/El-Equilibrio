extends Control
class_name InventoryScreen

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const INVENTORY_COMPONENT_SCRIPT = preload("res://scripts/inventory_component.gd")
const EQUIPMENT_COMPONENT_SCRIPT = preload("res://scripts/equipment_component.gd")

signal close_requested

const SLOT_COUNT := InventoryComponent.CAPACITY
const ITEM_ACTION_EQUIP := 1
const ITEM_ACTION_UNEQUIP := 2
const DRAG_START_DISTANCE := 14.0

var player: PLAYER_SCRIPT
var inventory_component: INVENTORY_COMPONENT_SCRIPT
var equipment_component: EQUIPMENT_COMPONENT_SCRIPT
var _refresco_pendiente := false
var _slots: Array[Dictionary] = []
var _selected_item_id := ""
var _selected_equipment_slot := ""
var _active_pointer_id := -999
var _pointer_origin: Dictionary = {}
var _pointer_start_position := Vector2.ZERO
var _pointer_is_dragging := false
var _drag_preview: TextureRect
@onready var item_action_menu: PopupMenu = $MenuAccionesObjeto

func _ready() -> void:
	for index in range(SLOT_COUNT):
		var slot_root := get_node("Objeto_%02d" % (index + 1))
		_slots.append({"icon": slot_root.get_node("Icono"), "name": slot_root.get_node("Nombre"), "quantity": slot_root.get_node("Cantidad")})
	item_action_menu.id_pressed.connect(_on_item_action_selected)
	(get_node("Cerrar") as BaseButton).pressed.connect(func(): close_requested.emit())

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed:
			if _begin_item_pointer(mouse_event.position, -1):
				get_viewport().set_input_as_handled()
		elif _active_pointer_id == -1:
			_finish_item_pointer(mouse_event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _active_pointer_id == -1:
		if _move_item_pointer((event as InputEventMouseMotion).position):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			if _begin_item_pointer(touch_event.position, touch_event.index):
				get_viewport().set_input_as_handled()
		elif _active_pointer_id == touch_event.index:
			_finish_item_pointer(touch_event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag_event := event as InputEventScreenDrag
		if _active_pointer_id == drag_event.index and _move_item_pointer(drag_event.position):
			get_viewport().set_input_as_handled()

func bind_player(character: PLAYER_SCRIPT) -> void:
	player = character
	inventory_component = player.inventory_component
	equipment_component = player.equipment_component
	if inventory_component != null and not inventory_component.changed.is_connected(_solicitar_refresco):
		inventory_component.changed.connect(_solicitar_refresco)
	if not player.gold_changed.is_connected(_on_gold_changed):
		player.gold_changed.connect(_on_gold_changed)
	if not player.resources_changed.is_connected(_solicitar_refresco):
		player.resources_changed.connect(_solicitar_refresco)
	if equipment_component != null and not equipment_component.changed.is_connected(_solicitar_refresco):
		equipment_component.changed.connect(_solicitar_refresco)
	refresh()

func _on_gold_changed(_total: int) -> void:
	_solicitar_refresco()

func _solicitar_refresco() -> void:
	if not _refresco_pendiente:
		_refresco_pendiente = true
		call_deferred("_refrescar_pendiente")

func _refrescar_pendiente() -> void:
	if _refresco_pendiente:
		refresh()

func refresh() -> void:
	_refresco_pendiente = false
	if not is_instance_valid(player) or not is_instance_valid(inventory_component):
		return
	var items: Array[Dictionary] = inventory_component.get_inventory_entries()
	var total_items := 0
	for index in range(_slots.size()):
		var icon := _slots[index]["icon"] as TextureRect
		var item_name := _slots[index]["name"] as Label
		var cantidad := _slots[index]["quantity"] as Label
		if index >= items.size():
			icon.texture = null
			item_name.text = ""
			cantidad.text = ""
			(get_node("Objeto_%02d/Equipar" % (index + 1)) as Button).disabled = true
			continue
		var item: Dictionary = items[index]
		var item_quantity := int(item.get("quantity", 0))
		total_items += item_quantity
		var item_texture := item.get("icon") as Texture2D
		icon.texture = item_texture
		item_name.text = TranslationServer.translate(str(item.get("name", "Objeto")))
		cantidad.text = "×%d" % item_quantity if bool(item.get("stackable", false)) else ""
		var equip_button := get_node("Objeto_%02d/Equipar" % (index + 1)) as Button
		equip_button.disabled = equipment_component == null or not equipment_component.can_equip_item(str(item.get("id", "")))
		equip_button.tooltip_text = _get_item_action_label(str(item.get("id", ""))) if not equip_button.disabled else ""
		if item.has("cargas_restantes"):
			cantidad.text = "%d/%d" % [int(item.cargas_restantes), int(item.get("cargas_maximas", 4))]
			equip_button.tooltip_text = "%s · %s cargas · F para curarte" % [str(item.get("name", "Poción")), cantidad.text]
	(get_node("ContadorObjetos") as Label).text = "%d %s" % [total_items, tr("OBJETOS")]
	(get_node("Dinero") as Label).text = "%s: %d" % [tr("DINERO"), player.gold]
	(get_node("ResumenEquipo") as Label).text = "%s %d XP    ·    %s %d XP" % [tr("ESPADA"), player.sword_xp, tr("ESPÍRITU"), player.spirit_xp]
	(get_node("NivelNahui") as Label).text = "%s %d" % [tr("NIVEL"), player.nivel_personaje]
	var slot_definitions: Array[Resource] = equipment_component.get_slot_definitions() if equipment_component != null else []
	for index in range(mini(slot_definitions.size(), 8)):
		var slot_definition: Resource = slot_definitions[index]
		var slot_id := str(slot_definition.get("id"))
		var item_id := equipment_component.get_equipped_item(slot_id)
		var equipment_icon := get_node("Equipo_%02d_Casilla/Icono" % (index + 1)) as TextureRect
		var equipped_definition: Dictionary = equipment_component.obtener_definicion_equipada(slot_id) if not item_id.is_empty() else {}
		equipment_icon.texture = equipped_definition.get("icon") as Texture2D
		equipment_icon.visible = equipment_icon.texture != null
		var state_label := get_node("Equipo_%02d_Estado" % (index + 1)) as Label
		state_label.tooltip_text = tr(str(slot_definition.get("nombre_visible")))
		state_label.text = str(equipped_definition.get("display_name", item_id)) if not item_id.is_empty() else tr("ESPADA") if slot_id == "arma" else tr("VACÍO")
		var equipment_action_button := get_node("Equipo_%02d_Acciones" % (index + 1)) as Button
		equipment_action_button.tooltip_text = tr("DESEQUIPAR %s") % str(equipped_definition.get("display_name", item_id)) if not item_id.is_empty() else tr("ARRASTRAR_EQUIPO_A_MOCHILA")
	var stats := get_node("EstadisticasNahui") as Label
	stats.text = "%s %.0f / %.0f   ·   %s %.0f / %.0f\n%s %.0f   ·   %s %.0f\n%s %.0f" % [tr("VIDA"), player.health, player.vida_maxima, tr("MANÁ"), player.mana, player.mana_maximo, tr("VELOCIDAD"), player.velocidad_movimiento, tr("DAÑO"), player.danio_ataque, tr("DEFENSA"), player.equipment_defense]

func _on_item_action_selected(action_id: int) -> void:
	if not is_instance_valid(equipment_component):
		return
	if action_id == ITEM_ACTION_EQUIP and not _selected_item_id.is_empty():
		equipment_component.equip_item(_selected_item_id)
	elif action_id == ITEM_ACTION_UNEQUIP and not _selected_equipment_slot.is_empty():
		equipment_component.unequip_slot(_selected_equipment_slot)
	_selected_item_id = ""
	_selected_equipment_slot = ""

func _begin_item_pointer(pointer_position: Vector2, pointer_id: int) -> bool:
	if _active_pointer_id != -999:
		return false
	var origin := _get_pointer_origin(pointer_position)
	if origin.is_empty():
		return false
	_active_pointer_id = pointer_id
	_pointer_origin = origin
	_pointer_start_position = pointer_position
	_pointer_is_dragging = false
	return true

func _move_item_pointer(pointer_position: Vector2) -> bool:
	if _active_pointer_id == -999:
		return false
	if not _pointer_is_dragging and pointer_position.distance_to(_pointer_start_position) >= DRAG_START_DISTANCE and not str(_pointer_origin.get("item_id", "")).is_empty():
		_pointer_is_dragging = true
		_create_drag_preview()
	if _pointer_is_dragging and is_instance_valid(_drag_preview):
		_drag_preview.position = _canvas_to_local(pointer_position) + Vector2(10.0, 10.0)
	return true

func _finish_item_pointer(pointer_position: Vector2) -> void:
	var origin := _pointer_origin.duplicate(true)
	var was_dragging := _pointer_is_dragging
	if is_instance_valid(_drag_preview):
		_drag_preview.queue_free()
	_drag_preview = null
	_active_pointer_id = -999
	_pointer_origin.clear()
	_pointer_is_dragging = false
	if was_dragging:
		_handle_item_drop(origin, pointer_position)
	else:
		_open_slot_actions(origin)

func _get_pointer_origin(pointer_position: Vector2) -> Dictionary:
	for index in range(SLOT_COUNT):
		var inventory_button := get_node("Objeto_%02d/Equipar" % (index + 1)) as Button
		if not inventory_button.get_global_rect().has_point(pointer_position):
			continue
		var items: Array[Dictionary] = inventory_component.get_inventory_entries() if is_instance_valid(inventory_component) else []
		if index >= items.size():
			return {}
		return {"kind": "inventory", "item_id": str(items[index].get("id", "")), "instance_id": str(items[index].get("instance_id", "")), "index": index}
	for index in range(8):
		var equipment_button := get_node("Equipo_%02d_Acciones" % (index + 1)) as Button
		if not equipment_button.get_global_rect().has_point(pointer_position):
			continue
		var slot_id := _get_equipment_slot_id(index)
		if slot_id.is_empty() or not is_instance_valid(equipment_component):
			return {"kind": "equipment", "slot_id": slot_id, "item_id": "", "index": index}
		return {"kind": "equipment", "slot_id": slot_id, "item_id": equipment_component.get_equipped_item(slot_id), "index": index}
	return {}

func _open_slot_actions(origin: Dictionary) -> void:
	if not is_instance_valid(equipment_component):
		return
	_selected_item_id = ""
	_selected_equipment_slot = ""
	var anchor: Control
	if str(origin.get("kind", "")) == "inventory":
		_selected_item_id = str(origin.get("instance_id", ""))
		if _selected_item_id.is_empty():
			_selected_item_id = str(origin.get("item_id", ""))
		if _selected_item_id.is_empty() or not equipment_component.can_equip_item(_selected_item_id):
			return
		_selected_equipment_slot = ""
		item_action_menu.clear()
		item_action_menu.add_item(_get_item_action_label(_selected_item_id), ITEM_ACTION_EQUIP)
		anchor = get_node("Objeto_%02d/Equipar" % (int(origin.get("index", 0)) + 1)) as Button
	elif str(origin.get("kind", "")) == "equipment":
		_selected_equipment_slot = str(origin.get("slot_id", ""))
		if _selected_equipment_slot.is_empty() or str(origin.get("item_id", "")).is_empty():
			return
		_selected_item_id = ""
		item_action_menu.clear()
		item_action_menu.add_item(tr("DESEQUIPAR"), ITEM_ACTION_UNEQUIP)
		anchor = get_node("Equipo_%02d_Acciones" % (int(origin.get("index", 0)) + 1)) as Button
	else:
		return
	var anchor_rect := anchor.get_global_rect()
	var popup_position := Vector2i(roundi(anchor_rect.position.x), roundi(anchor_rect.position.y + anchor_rect.size.y))
	item_action_menu.popup(Rect2i(popup_position, Vector2i.ZERO))

func _get_item_action_label(item_id: String) -> String:
	if not is_instance_valid(equipment_component) or not is_instance_valid(inventory_component):
		return tr("EQUIPAR")
	var definition: Dictionary = inventory_component.get_item_definition(item_id)
	var slot := str(definition.get("equipment_slot", ""))
	var currently_equipped := equipment_component.get_equipped_item(slot) if not slot.is_empty() else ""
	return tr("INTERCAMBIAR") if not currently_equipped.is_empty() else tr("EQUIPAR")

func _handle_item_drop(origin: Dictionary, pointer_position: Vector2) -> void:
	if not is_instance_valid(equipment_component):
		return
	var kind := str(origin.get("kind", ""))
	if kind == "inventory":
		var target_slot := _get_equipment_target(pointer_position)
		if target_slot.is_empty():
			return
		var item_id := str(origin.get("instance_id", ""))
		if item_id.is_empty():
			item_id = str(origin.get("item_id", ""))
		if not equipment_component.can_equip_item(item_id):
			return
		var definition: Dictionary = inventory_component.get_item_definition(item_id)
		if str(definition.get("equipment_slot", "")) == target_slot:
			equipment_component.equip_item(item_id)
	elif kind == "equipment" and _get_inventory_target(pointer_position) >= 0:
		var slot_id := str(origin.get("slot_id", ""))
		if not slot_id.is_empty() and not str(origin.get("item_id", "")).is_empty():
			equipment_component.unequip_slot(slot_id)

func _get_equipment_target(pointer_position: Vector2) -> String:
	for index in range(8):
		var slot_button := get_node("Equipo_%02d_Acciones" % (index + 1)) as Button
		if slot_button.get_global_rect().has_point(pointer_position):
			return _get_equipment_slot_id(index)
	return ""

func _get_inventory_target(pointer_position: Vector2) -> int:
	for index in range(SLOT_COUNT):
		var slot_button := get_node("Objeto_%02d/Equipar" % (index + 1)) as Button
		if slot_button.get_global_rect().has_point(pointer_position):
			return index
	return -1

func _get_equipment_slot_id(index: int) -> String:
	if not is_instance_valid(equipment_component):
		return ""
	var slot_definitions: Array[Resource] = equipment_component.get_slot_definitions()
	if index < 0 or index >= mini(slot_definitions.size(), 8):
		return ""
	return str(slot_definitions[index].get("id"))

func _create_drag_preview() -> void:
	var texture: Texture2D
	if str(_pointer_origin.get("kind", "")) == "inventory":
		var definition: Dictionary = inventory_component.get_item_definition(str(_pointer_origin.get("item_id", "")))
		texture = definition.get("icon") as Texture2D
	else:
		texture = (get_node("Equipo_%02d_Casilla/Icono" % (int(_pointer_origin.get("index", 0)) + 1)) as TextureRect).texture
	if texture == null:
		return
	_drag_preview = TextureRect.new()
	_drag_preview.texture = texture
	_drag_preview.custom_minimum_size = Vector2(56.0, 56.0)
	_drag_preview.size = Vector2(56.0, 56.0)
	_drag_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_drag_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_drag_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_preview.modulate = Color(1.0, 1.0, 1.0, 0.8)
	add_child(_drag_preview)
	_drag_preview.position = _canvas_to_local(_pointer_start_position) + Vector2(10.0, 10.0)

func _canvas_to_local(canvas_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * canvas_position
