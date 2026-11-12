extends Node
class_name InventoryComponent

signal changed

const SAVE_DATABASE := preload("res://scripts/game_save_database.gd")
const ALMACEN := preload("res://scripts/almacen_objetos.gd")
const CAPACITY := 24

@export var catalogo_objetos: Resource = preload("res://data/items/item_catalog.tres")
var _almacen: ALMACEN = ALMACEN.new()
var _icon_overrides: Dictionary = {}
func _preparar() -> void:
	_almacen.catalogo = catalogo_objetos
	_almacen.capacidad = CAPACITY

func _ready() -> void:
	_preparar()
	var guardado := SAVE_DATABASE.load_progress("inventory_instances")
	_almacen.cargar(SAVE_DATABASE.load_inventory_state(), guardado.get("piezas", []))

func get_inventory_entries() -> Array[Dictionary]:
	_preparar()
	var entradas := _almacen.entradas()
	for entrada in entradas:
		if _icon_overrides.has(str(entrada.id)) and not entrada.has("cargas_restantes"):
			entrada["icon"] = _icon_overrides[str(entrada.id)]
	return entradas

func get_item_definition(item_id: String) -> Dictionary:
	_preparar()
	return _almacen.definicion(item_id)

func get_quantity(item_id: String) -> int:
	_preparar()
	return _almacen.cantidad(item_id)

func copiar_almacen() -> ALMACEN:
	_preparar()
	return _almacen.copiar() as ALMACEN

func secciones_guardado(almacen: ALMACEN) -> Dictionary:
	return {"inventory": almacen.cantidades.duplicate(true), "inventory_instances": {"piezas": almacen.piezas.duplicate(true)}}

func adoptar_almacen(almacen: ALMACEN) -> void:
	_almacen = almacen

func _confirmar(almacen: ALMACEN) -> bool:
	if not SAVE_DATABASE.guardar_secciones(secciones_guardado(almacen)):
		return false
	adoptar_almacen(almacen)
	changed.emit()
	return true

func can_add_item(item_id: String, amount: int = 1) -> bool:
	return copiar_almacen().agregar(item_id, amount)

func add_item(item_id: String, amount: int = 1, icon_override: Texture2D = null) -> bool:
	var candidato := copiar_almacen()
	if not candidato.agregar(item_id, amount):
		return false
	if not SAVE_DATABASE.guardar_secciones(secciones_guardado(candidato)):
		return false
	adoptar_almacen(candidato)
	if icon_override != null:
		_icon_overrides[item_id] = icon_override
	else:
		_icon_overrides.erase(item_id)
	changed.emit()
	return true

func remove_item(item_id: String, amount: int = 1) -> bool:
	var candidato := copiar_almacen()
	if candidato.retirar(item_id, amount).is_empty():
		return false
	return _confirmar(candidato)

func has_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0:
		return false
	var candidato := copiar_almacen()
	return not candidato.retirar(item_id, amount).is_empty()

func actualizar_estado_pieza(uid: String, durabilidad: float, nivel_mejora: int) -> bool:
	var candidato := copiar_almacen()
	for pieza in candidato.piezas:
		if str(pieza.get("instance_id", "")) == uid:
			var datos := candidato.definicion(uid)
			pieza["durabilidad"] = clampf(durabilidad, 0.0, float(datos.get("durabilidad_maxima", 100.0)))
			pieza["nivel_mejora"] = maxi(0, nivel_mejora)
			return _confirmar(candidato)
	return false
