extends Node
class_name MerchantInventoryComponent

signal changed

const SAVE_DATABASE := preload("res://scripts/game_save_database.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const ALMACEN = preload("res://scripts/almacen_objetos.gd")
const ITEM_CATALOG := preload("res://data/items/item_catalog.tres")

@export var perfil_stock: PerfilStockComerciante

var _almacen: ALMACEN = ALMACEN.new()
var _gold := 0

func _ready() -> void:
	_load_or_initialize()

func get_stock_entries() -> Array[Dictionary]:
	var entries := _almacen.entradas()
	for entry in entries:
		entry["price"] = get_item_price(str(entry.id))
	return entries

func get_quantity(item_id: String) -> int:
	return _almacen.cantidad(item_id)

func get_gold() -> int:
	return _gold

func get_item_price(item_id: String) -> int:
	var definition := _get_item_definition(item_id)
	if definition.is_empty() or str(definition.get("category", "")) in ["misión", "moneda"]:
		return 0
	# Los objetos anteriores al mercado pueden no tener un precio asignado.
	var explicit_price := int(definition.get("player_buy_price", -1))
	if explicit_price >= 0:
		return explicit_price
	return maxi(1, int(definition.get("price", 0)) if int(definition.get("price", 0)) > 0 else int(definition.get("value", 0)))

func get_buyback_price(item_id: String) -> int:
	var definition := _get_item_definition(item_id)
	if definition.is_empty() or perfil_stock == null:
		return 0
	if str(definition.get("category", "")) in ["misión", "moneda"]:
		return 0
	var explicit_price := int(definition.get("player_sell_price", -1))
	if explicit_price >= 0:
		return explicit_price
	if get_item_price(item_id) <= 0:
		return 0
	return clampi(int(floor(float(get_item_price(item_id)) * perfil_stock.multiplicador_precio_recompra)), 1, get_item_price(item_id))

func buy_item(buyer: PLAYER_SCRIPT, item_id: String, amount: int = 1, instance_id: String = "") -> bool:
	if not is_instance_valid(buyer) or not is_instance_valid(buyer.inventory_component) or amount <= 0:
		return false
	var total_price := get_item_price(item_id) * amount
	if total_price <= 0 or buyer.gold < total_price:
		return false
	var stock_candidato := _almacen.copiar() as ALMACEN
	var referencia := instance_id if not instance_id.is_empty() else item_id
	if str(stock_candidato.definicion(referencia).get("id", "")) != item_id:
		return false
	var registros := stock_candidato.retirar(referencia, amount)
	var mochila := buyer.inventory_component.copiar_almacen()
	if registros.is_empty() or not mochila.insertar(registros):
		return false
	return _confirmar_intercambio(buyer, mochila, stock_candidato, buyer.gold - total_price, _gold + total_price)

func sell_item(seller: PLAYER_SCRIPT, item_id: String, amount: int = 1, instance_id: String = "") -> bool:
	if not is_instance_valid(seller) or not is_instance_valid(seller.inventory_component) or amount <= 0:
		return false
	var total_price := get_buyback_price(item_id) * amount
	if total_price <= 0 or _gold < total_price:
		return false
	var mochila := seller.inventory_component.copiar_almacen()
	var referencia := instance_id if not instance_id.is_empty() else item_id
	if str(mochila.definicion(referencia).get("id", "")) != item_id:
		return false
	var registros := mochila.retirar(referencia, amount)
	var stock_candidato := _almacen.copiar() as ALMACEN
	if registros.is_empty() or not stock_candidato.insertar(registros):
		return false
	return _confirmar_intercambio(seller, mochila, stock_candidato, seller.gold + total_price, _gold - total_price)

func _confirmar_intercambio(jugador: PLAYER_SCRIPT, mochila: ALMACEN, stock: ALMACEN, oro_jugador: int, oro_comerciante: int) -> bool:
	var estado_jugador := jugador.obtener_estado_guardable()
	estado_jugador["gold"] = oro_jugador
	var secciones: Dictionary = jugador.obtener_secciones_guardables()
	secciones.merge(jugador.inventory_component.secciones_guardado(mochila), true)
	secciones["player"] = estado_jugador
	secciones[_get_save_section()] = {"quantities": stock.cantidades, "piezas": stock.piezas, "gold": oro_comerciante, "revision_catalogo": perfil_stock.revision_catalogo}
	if not SAVE_DATABASE.guardar_secciones(secciones):
		return false
	jugador.inventory_component.adoptar_almacen(mochila)
	_almacen = stock
	jugador.gold = oro_jugador
	_gold = oro_comerciante
	jugador.inventory_component.changed.emit()
	jugador.gold_changed.emit(oro_jugador)
	jugador.resources_changed.emit()
	changed.emit()
	return true

func _load_or_initialize() -> void:
	_almacen.catalogo = ITEM_CATALOG
	if perfil_stock == null:
		push_error("Inventario del comerciante: falta asignar su ficha de stock.")
		return
	var saved := SAVE_DATABASE.load_progress(_get_save_section())
	if saved.has("quantities"):
		_almacen.cargar(saved.get("quantities", {}), saved.get("piezas", []))
		_gold = maxi(0, int(saved.get("gold", perfil_stock.oro_inicial)))
		var revision_anterior := int(saved.get("revision_catalogo", 1))
		if revision_anterior < perfil_stock.revision_catalogo:
			for entrada in perfil_stock.mercaderia_inicial:
				if entrada != null and entrada.ficha_objeto != null and entrada.revision_incorporacion > revision_anterior and entrada.revision_incorporacion <= perfil_stock.revision_catalogo:
					if _almacen.cantidad(str(entrada.ficha_objeto.id)) == 0:
						_almacen.agregar(str(entrada.ficha_objeto.id), entrada.cantidad)
			_save_state()
		return
	_gold = perfil_stock.oro_inicial
	for entry in perfil_stock.mercaderia_inicial:
		if entry != null and entry.ficha_objeto != null and entry.cantidad > 0:
			_almacen.agregar(str(entry.ficha_objeto.id), entry.cantidad)
	_save_state()

func _save_state() -> void:
	if perfil_stock != null:
		SAVE_DATABASE.save_progress(_get_save_section(), {"quantities": _almacen.cantidades, "piezas": _almacen.piezas, "gold": _gold, "revision_catalogo": perfil_stock.revision_catalogo})

func _get_save_section() -> String:
	return "merchant_%s" % str(perfil_stock.id_comerciante)

func _get_item_definition(item_id: String) -> Dictionary:
	var resource := ITEM_CATALOG.call("get_item", item_id) as FichaObjeto
	return resource.to_dictionary() if resource != null else {}
