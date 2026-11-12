extends Node
class_name EquipmentComponent

signal changed

const SAVE_DATABASE := preload("res://scripts/game_save_database.gd")

@export var slot_definitions: Array[Resource] = []
@export var starting_equipment: Dictionary = {}

var equipped: Dictionary = {}
var _piezas_equipadas: Dictionary = {}
var inventory_component: InventoryComponent

func _ready() -> void:
	inventory_component = get_parent().get_node_or_null("Inventario") as InventoryComponent
	for slot in _slot_ids():
		equipped[slot] = ""
	var saved: Dictionary = SAVE_DATABASE.load_equipment_state()
	var piezas_guardadas := SAVE_DATABASE.load_progress("equipment_instances")
	if saved.is_empty():
		saved = starting_equipment.duplicate(true)
	for slot in _slot_ids():
		var item_id := str(saved.get(slot, ""))
		if item_id.is_empty():
			continue
		var definition := _get_definition(item_id)
		if not definition.is_empty() and str(definition.get("equipment_slot", "")) == slot:
			equipped[slot] = item_id
			var pieza: Dictionary = piezas_guardadas.get(slot, {})
			if str(pieza.get("id", "")) != item_id or str(pieza.get("instance_id", "")).is_empty():
				pieza = inventory_component.copiar_almacen().nueva_pieza(item_id)
			_piezas_equipadas[slot] = pieza.duplicate(true)

func bind_inventory(component: InventoryComponent) -> void:
	inventory_component = component

func get_slot_definitions() -> Array[Resource]:
	return slot_definitions

func _slot_ids() -> Array[String]:
	var ids: Array[String] = []
	for definition in slot_definitions:
		var slot_id := str(definition.get("id")) if definition != null else ""
		if not slot_id.is_empty() and not ids.has(slot_id):
			ids.append(slot_id)
	return ids

func equip_item(item_id: String) -> bool:
	if not can_equip_item(item_id):
		return false
	var candidato := inventory_component.copiar_almacen()
	var retiradas := candidato.retirar(item_id)
	if retiradas.is_empty():
		return false
	var pieza: Dictionary = retiradas[0]
	var slot := str(inventory_component.get_item_definition(item_id).get("equipment_slot", ""))
	var anterior: Dictionary = _piezas_equipadas.get(slot, {})
	if not anterior.is_empty():
		var devolucion: Array[Dictionary] = [anterior]
		if not candidato.insertar(devolucion):
			return false
	var nuevo_equipo := equipped.duplicate(true)
	var nuevas_piezas := _piezas_equipadas.duplicate(true)
	nuevo_equipo[slot] = str(pieza.id)
	nuevas_piezas[slot] = pieza
	return _confirmar(candidato, nuevo_equipo, nuevas_piezas)

func can_equip_item(item_id: String) -> bool:
	if not is_instance_valid(inventory_component) or not inventory_component.has_item(item_id):
		return false
	var definition := inventory_component.get_item_definition(item_id)
	return str(definition.get("equipment_slot", "ninguna")) in _slot_ids()

func unequip_slot(slot: String) -> bool:
	if not is_instance_valid(inventory_component) or str(equipped.get(slot, "")).is_empty():
		return false
	var candidato := inventory_component.copiar_almacen()
	var pieza: Dictionary = _piezas_equipadas.get(slot, {})
	if pieza.is_empty():
		return false
	var registros: Array[Dictionary] = [pieza]
	if not candidato.insertar(registros):
		return false
	var nuevo_equipo := equipped.duplicate(true)
	var nuevas_piezas := _piezas_equipadas.duplicate(true)
	nuevo_equipo[slot] = ""
	nuevas_piezas.erase(slot)
	return _confirmar(candidato, nuevo_equipo, nuevas_piezas)

func _confirmar(candidato: RefCounted, nuevo_equipo: Dictionary, nuevas_piezas: Dictionary) -> bool:
	var secciones := inventory_component.secciones_guardado(candidato)
	secciones["equipment"] = nuevo_equipo
	secciones["equipment_instances"] = nuevas_piezas
	if not SAVE_DATABASE.guardar_secciones(secciones):
		return false
	inventory_component.adoptar_almacen(candidato)
	equipped = nuevo_equipo
	_piezas_equipadas = nuevas_piezas
	# Todos los datos ya están confirmados cuando los observadores reciben señales.
	changed.emit()
	inventory_component.changed.emit()
	return true

func obtener_pieza_equipada(slot: String) -> Dictionary:
	return (_piezas_equipadas.get(slot, {}) as Dictionary).duplicate(true)

func obtener_definicion_equipada(slot: String) -> Dictionary:
	var datos := _get_definition(get_equipped_item(slot))
	datos.merge(obtener_pieza_equipada(slot), true)
	return datos

func secciones_guardado() -> Dictionary:
	return {"equipment": equipped.duplicate(true), "equipment_instances": _piezas_equipadas.duplicate(true)}

func get_equipped_item(slot: String) -> String:
	return str(equipped.get(slot, ""))

func get_bonuses() -> Dictionary:
	var bonuses := {"max_health": 0.0, "max_stamina": 0.0, "max_mana": 0.0, "defense": 0.0, "attack_damage": 0.0, "strength": 0.0, "agility": 0.0, "spirit_power": 0.0}
	for slot in equipped:
		var item_id := str(equipped[slot])
		if item_id.is_empty():
			continue
		var definition := obtener_definicion_equipada(str(slot))
		bonuses["max_health"] += float(definition.get("max_health_bonus", 0.0))
		bonuses["max_stamina"] += float(definition.get("max_stamina_bonus", 0.0))
		bonuses["max_mana"] += float(definition.get("max_mana_bonus", 0.0))
		bonuses["defense"] += float(definition.get("defense_bonus", 0.0))
		bonuses["attack_damage"] += float(definition.get("attack_damage_bonus", 0.0))
		bonuses["strength"] += float(definition.get("strength_bonus", 0.0))
		bonuses["agility"] += float(definition.get("agility_bonus", 0.0))
		bonuses["spirit_power"] += float(definition.get("spirit_power_bonus", 0.0))
	return bonuses

func get_equipped_weapon_definition() -> Dictionary:
	return obtener_definicion_equipada("arma")

func get_equipped_items() -> Dictionary:
	return equipped.duplicate(true)

func _get_definition(item_id: String) -> Dictionary:
	if is_instance_valid(inventory_component):
		return inventory_component.get_item_definition(item_id)
	return {}

