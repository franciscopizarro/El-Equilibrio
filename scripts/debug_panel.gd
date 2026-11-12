extends CanvasLayer
class_name DebugPanel

const PLAYER_SCRIPT = preload("res://scripts/player.gd")

@export var canvas_layer := 30
var player: PLAYER_SCRIPT
var overlay: PanelContainer
var open_button: Button
var invincible_toggle: CheckButton
var item_selector: OptionButton
var quantity_selector: OptionButton
var gold_amount_input: SpinBox
var status_label: Label

func _ready() -> void:
	if not OS.is_debug_build():
		visible = false
		return
	layer = canvas_layer
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_interface()

func configure(character: PLAYER_SCRIPT) -> void:
	player = character

func toggle() -> void:
	if not is_instance_valid(overlay):
		return
	overlay.visible = not overlay.visible
	if is_instance_valid(open_button):
		open_button.text = "CERRAR DEBUG" if overlay.visible else "DEBUG · F3"

func _build_interface() -> void:
	overlay = PanelContainer.new()
	overlay.name = "DebugTools"
	overlay.position = Vector2(820.0, 92.0)
	overlay.custom_minimum_size = Vector2(410.0, 370.0)
	overlay.size = Vector2(410.0, 370.0)
	overlay.visible = false
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	overlay.add_child(content)
	var heading := Label.new()
	heading.text = "DEBUG · PRUEBAS (F3)"
	content.add_child(heading)
	invincible_toggle = CheckButton.new()
	invincible_toggle.text = "Inmortalidad"
	invincible_toggle.toggled.connect(_set_invincible)
	content.add_child(invincible_toggle)
	var item_label := Label.new()
	item_label.text = "Objeto del catálogo"
	content.add_child(item_label)
	item_selector = OptionButton.new()
	item_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var database := get_node_or_null("/root/WorldObjectDatabase")
	if database != null:
		for entry: Dictionary in database.call("get_catalog_entries"):
			if str(entry.get("category", "")) == "moneda":
				continue
			item_selector.add_item("%s  [%s]" % [tr(str(entry.get("name", ""))), str(entry.get("id", ""))])
			item_selector.set_item_metadata(item_selector.item_count - 1, str(entry.get("id", "")))
	content.add_child(item_selector)
	var quantity_label := Label.new()
	quantity_label.text = "Cantidad a añadir"
	content.add_child(quantity_label)
	quantity_selector = OptionButton.new()
	for amount in [1, 5, 10, 25, 50, 100]:
		quantity_selector.add_item(str(amount))
		quantity_selector.set_item_metadata(quantity_selector.item_count - 1, amount)
	content.add_child(quantity_selector)
	var add_button := Button.new()
	add_button.text = "Añadir a la mochila"
	add_button.pressed.connect(_add_selected_item)
	content.add_child(add_button)
	var gold_label := Label.new()
	gold_label.text = "Oro para añadir a Nahui"
	content.add_child(gold_label)
	gold_amount_input = SpinBox.new()
	gold_amount_input.min_value = 1
	gold_amount_input.max_value = 999999
	gold_amount_input.step = 10
	gold_amount_input.value = 100
	gold_amount_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(gold_amount_input)
	var add_gold_button := Button.new()
	add_gold_button.text = "Añadir oro a Nahui"
	add_gold_button.pressed.connect(_add_selected_gold)
	content.add_child(add_gold_button)
	status_label = Label.new()
	content.add_child(status_label)
	overlay.z_index = 100
	open_button = Button.new()
	open_button.text = "DEBUG · F3"
	open_button.position = Vector2(1110.0, 222.0)
	open_button.size = Vector2(145.0, 34.0)
	open_button.pressed.connect(toggle)
	open_button.z_index = 100
	add_child(open_button)

func _set_invincible(enabled: bool) -> void:
	if is_instance_valid(player):
		player.debug_invincible = enabled
	if is_instance_valid(status_label):
		status_label.text = "Inmortalidad activada" if enabled else "Inmortalidad desactivada"

func _add_selected_item() -> void:
	if not is_instance_valid(player) or item_selector.item_count == 0 or item_selector.selected < 0 or quantity_selector.selected < 0:
		return
	var item_id := str(item_selector.get_item_metadata(item_selector.selected))
	var amount := int(quantity_selector.get_item_metadata(quantity_selector.selected))
	var inventory_component: InventoryComponent = player.inventory_component
	var definition: Dictionary = inventory_component.get_item_definition(item_id) if inventory_component != null else {}
	var added := player.add_item(item_id, amount, definition.get("icon") as Texture2D)
	status_label.text = "Añadido: %s ×%d" % [item_id, amount] if added else "No se pudo añadir: %s" % item_id

func _add_selected_gold() -> void:
	if not is_instance_valid(player) or not is_instance_valid(gold_amount_input):
		return
	var amount := int(gold_amount_input.value)
	if player.add_gold(amount):
		status_label.text = "Añadidos %d de oro. Total de Nahui: %d." % [amount, player.gold]
	else:
		status_label.text = "No se pudo añadir el oro."
