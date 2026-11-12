extends Control
class_name MerchantMarketScreen

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const MERCHANT_INVENTORY_SCRIPT := preload("res://scripts/merchant_inventory_component.gd")

signal close_requested

var _player: PLAYER_SCRIPT
var _merchant_inventory: MERCHANT_INVENTORY_SCRIPT
var _selected_id := ""
var _selected_buying := false
@export var escena_casilla: PackedScene = preload("res://scenes/ui/casilla_objeto.tscn")
@export_range(1, 100, 1) var casillas_minimas := InventoryComponent.CAPACITY
var _refresco_pendiente := false

@onready var _player_gold: Label = $Panel/Columnas/InventarioNahui/OroNahui
@onready var _merchant_gold: Label = $Panel/Columnas/InventarioComerciante/OroComerciante
@onready var _player_items: GridContainer = $Panel/Columnas/InventarioNahui/ScrollNahui/ListaNahui
@onready var _merchant_items: GridContainer = $Panel/Columnas/InventarioComerciante/ScrollComerciante/ListaComerciante
@onready var _message: Label = $Panel/Mensaje

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Panel/Cerrar.pressed.connect(_close)
	$Panel/Detalle/Accion.pressed.connect(_trade_selected)
	visible = false

func bind(player: PLAYER_SCRIPT, merchant_inventory: MERCHANT_INVENTORY_SCRIPT) -> void:
	_player = player
	_merchant_inventory = merchant_inventory
	if is_instance_valid(_merchant_inventory) and not _merchant_inventory.changed.is_connected(_solicitar_refresco):
		_merchant_inventory.changed.connect(_solicitar_refresco)
	if is_instance_valid(_player) and not _player.inventory_component.changed.is_connected(_solicitar_refresco):
		_player.inventory_component.changed.connect(_solicitar_refresco)
	if is_instance_valid(_player) and not _player.gold_changed.is_connected(_on_player_gold_changed):
		_player.gold_changed.connect(_on_player_gold_changed)
	refresh()

func open() -> void:
	refresh()
	visible = true
	_message.text = ""
	get_tree().paused = true

func refresh() -> void:
	_refresco_pendiente = false
	if not is_instance_valid(_player) or not is_instance_valid(_merchant_inventory):
		return
	_player_gold.text = "ORO DE NAHUI: %d" % _player.gold
	_merchant_gold.text = "ORO DE IVO: %d" % _merchant_inventory.get_gold()
	_mostrar_lista(_player_items, _player.inventory_component.get_inventory_entries(), false)
	_mostrar_lista(_merchant_items, _merchant_inventory.get_stock_entries(), true)
	_update_selection()

func _mostrar_lista(contenedor: GridContainer, entradas: Array[Dictionary], venta: bool) -> void:
	var cantidad := maxi(casillas_minimas, entradas.size())
	while contenedor.get_child_count() < cantidad:
		var casilla := escena_casilla.instantiate() as Control
		contenedor.add_child(casilla)
		casilla.connect("activada", _select_item.bind(venta))
	while contenedor.get_child_count() > cantidad:
		var sobrante := contenedor.get_child(contenedor.get_child_count() - 1)
		contenedor.remove_child(sobrante)
		sobrante.queue_free()
	for indice in range(cantidad):
		var datos: Dictionary = entradas[indice] if indice < entradas.size() else {}
		var id := str(datos.get("id", ""))
		var referencia := str(datos.get("instance_id", ""))
		if referencia.is_empty():
			referencia = id
		var precio := _merchant_inventory.get_item_price(id) if venta else _merchant_inventory.get_buyback_price(id)
		var ayuda := "%s · %d oro" % [tr(str(datos.get("name", id))), precio] if not datos.is_empty() else ""
		if not str(datos.get("instance_id", "")).is_empty():
			ayuda += "\nDurabilidad: %.0f · Mejora: %d" % [float(datos.get("durabilidad", 100.0)), int(datos.get("nivel_mejora", 0))]
		contenedor.get_child(indice).call("mostrar", datos, ayuda, venta == _selected_buying and referencia == _selected_id)

func _solicitar_refresco() -> void:
	if not _refresco_pendiente:
		_refresco_pendiente = true
		call_deferred("_refrescar_pendiente")

func _refrescar_pendiente() -> void:
	if _refresco_pendiente:
		refresh()

func _entrada_seleccionada() -> Dictionary:
	var entradas: Array[Dictionary] = _merchant_inventory.get_stock_entries() if _selected_buying else _player.inventory_component.get_inventory_entries()
	for entrada in entradas:
		var referencia := str(entrada.get("instance_id", ""))
		if referencia == _selected_id or str(entrada.get("id", "")) == _selected_id:
			return entrada
	return {}

func _select_item(item_id: String, buying: bool) -> void:
	_selected_id = item_id
	_selected_buying = buying
	_message.text = ""
	refresh()

func _update_selection() -> void:
	var action := $Panel/Detalle/Accion as Button
	action.disabled = true
	var selected := _entrada_seleccionada()
	if selected.is_empty():
		_selected_id = ""
		$Panel/Detalle/Icono.texture = null
		$Panel/Detalle/Operacion.text = "SELECCIONÁ UN OBJETO"
		$Panel/Detalle/Nombre.text = "Tu mochila e Ivo"
		$Panel/Detalle/Precio.text = "Elegí una casilla para ver su precio."
		action.text = "COMPRAR / VENDER"
		return
	var price := _merchant_inventory.get_item_price(str(selected.id)) if _selected_buying else _merchant_inventory.get_buyback_price(str(selected.id))
	$Panel/Detalle/Icono.texture = selected.get("icon") as Texture2D
	$Panel/Detalle/Operacion.text = "MERCADERÍA DE IVO" if _selected_buying else "TU MOCHILA"
	$Panel/Detalle/Nombre.text = tr(str(selected.get("name", _selected_id)))
	$Panel/Detalle/Precio.text = "%d oro por unidad\nDisponibles: %d" % [price, int(selected.get("quantity", 0))] if price > 0 else "Este objeto no se puede vender."
	action.text = "COMPRAR 1" if _selected_buying else "VENDER 1"
	action.disabled = price <= 0 or (_player.gold < price if _selected_buying else _merchant_inventory.get_gold() < price)
	action.tooltip_text = "" if not action.disabled else "No hay oro suficiente para esta operación." if price > 0 else "Objeto no comerciable."

func _trade_selected() -> void:
	var seleccion := _entrada_seleccionada()
	if not seleccion.is_empty():
		_trade(str(seleccion.id), _selected_buying, str(seleccion.get("instance_id", "")))

func _trade(item_id: String, buying: bool, instance_id: String = "") -> void:
	if buying:
		var total_price := _merchant_inventory.get_item_price(item_id)
		if total_price <= 0:
			_message.text = tr("MARKET_ITEM_NOT_FOR_SALE")
			return
		if _player.gold < total_price:
			_message.text = tr("MARKET_NOT_ENOUGH_MONEY") % [total_price, _player.gold]
			return
	else:
		var buyback_price := _merchant_inventory.get_buyback_price(item_id)
		if buyback_price <= 0:
			_message.text = tr("MARKET_ITEM_NOT_FOR_SALE")
			return
		if _merchant_inventory.get_gold() < buyback_price:
			_message.text = tr("MARKET_MERCHANT_CANNOT_AFFORD")
			return
	var success := _merchant_inventory.buy_item(_player, item_id, 1, instance_id) if buying else _merchant_inventory.sell_item(_player, item_id, 1, instance_id)
	_message.text = "" if success else tr("MARKET_TRADE_FAILED")
	_solicitar_refresco()

func _on_player_gold_changed(_total: int) -> void:
	_solicitar_refresco()

func _process(_delta: float) -> void:
	if visible and Input.is_action_just_pressed("ui_cancel"):
		_close()

func _close() -> void:
	visible = false
	get_tree().paused = false
	close_requested.emit()



