extends CanvasLayer
class_name GameHUD

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const INVENTORY_SCRIPT = preload("res://scripts/inventory_screen.gd")

var character: PLAYER_SCRIPT
var world_corrupted := false
signal acuerdo_abierto
signal acuerdo_cerrado

@export_group("Conexiones del HUD")
@export_node_path("Control") var inventory_screen_path: NodePath = ^"PantallaInventario"
@export_node_path("Label") var contextual_prompt_path: NodePath = ^"Interfaz/AvisoContextual"
@export_node_path("ColorRect") var health_bar_path: NodePath = ^"Interfaz/BarraVida"
@export_node_path("ColorRect") var health_background_path: NodePath = ^"Interfaz/FondoVida"
@export_node_path("ColorRect") var stamina_bar_path: NodePath = ^"Interfaz/BarraAliento"
@export_node_path("ColorRect") var stamina_background_path: NodePath = ^"Interfaz/FondoAliento"
@export_node_path("ColorRect") var mana_bar_path: NodePath = ^"Interfaz/BarraMana"
@export_node_path("ColorRect") var mana_background_path: NodePath = ^"Interfaz/FondoMana"
@export_node_path("Label") var money_label_path: NodePath = ^"Interfaz/Oro"
@export_node_path("Label") var level_label_path: NodePath = ^"Interfaz/Nivel"
@export_node_path("Label") var memory_label_path: NodePath = ^"Interfaz/Memoria"
@export_node_path("Label") var mastery_label_path: NodePath = ^"Interfaz/Maestria"
@export_node_path("Control") var magic_selector_path: NodePath = ^"Interfaz/SelectorMagia"
@export_node_path("Label") var magic_center_label_path: NodePath = ^"Interfaz/SelectorMagia/NombreMagiaSeleccionada"
@export var magic_slot_paths: Array[NodePath] = [
	^"Interfaz/SelectorMagia/Ranura1",
	^"Interfaz/SelectorMagia/Ranura2",
	^"Interfaz/SelectorMagia/Ranura3",
	^"Interfaz/SelectorMagia/Ranura4"
]

@onready var contextual_prompt: Label = get_node(contextual_prompt_path) as Label
@onready var health_bar: ColorRect = get_node(health_bar_path) as ColorRect
@onready var health_background: ColorRect = get_node(health_background_path) as ColorRect
@onready var stamina_bar: ColorRect = get_node(stamina_bar_path) as ColorRect
@onready var stamina_background: ColorRect = get_node(stamina_background_path) as ColorRect
@onready var mana_bar: ColorRect = get_node(mana_bar_path) as ColorRect
@onready var mana_background: ColorRect = get_node(mana_background_path) as ColorRect
@onready var money_label: Label = get_node(money_label_path) as Label
@onready var level_label: Label = get_node(level_label_path) as Label
@onready var memory_label: Label = get_node(memory_label_path) as Label
@onready var mastery_label: Label = get_node(mastery_label_path) as Label
@onready var magic_selector: Control = get_node(magic_selector_path) as Control
@onready var magic_center_label: Label = get_node(magic_center_label_path) as Label
@onready var magic_slot_buttons: Array[Button] = [
	get_node(magic_slot_paths[0]) as Button,
	get_node(magic_slot_paths[1]) as Button,
	get_node(magic_slot_paths[2]) as Button,
	get_node(magic_slot_paths[3]) as Button
]
@onready var inventory_screen: INVENTORY_SCRIPT = get_node(inventory_screen_path) as INVENTORY_SCRIPT

func get_contextual_prompt() -> Label:
	return contextual_prompt

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	inventory_screen.process_mode = Node.PROCESS_MODE_ALWAYS
	inventory_screen.hide()
	$Reconciliacion.abierta.connect(acuerdo_abierto.emit)
	$Reconciliacion.cerrada.connect(acuerdo_cerrado.emit)
	for slot_index in range(magic_slot_buttons.size()):
		magic_slot_buttons[slot_index].pressed.connect(_select_magic_slot.bind(slot_index))
	_update_world_status()

func bind_character(value: PLAYER_SCRIPT) -> void:
	if is_instance_valid(character):
		if character.reconciliacion_solicitada.is_connected(mostrar_reconciliacion):
			character.reconciliacion_solicitada.disconnect(mostrar_reconciliacion)
		if character.resources_changed.is_connected(refresh_character_state):
			character.resources_changed.disconnect(refresh_character_state)
		if character.hud_state_changed.is_connected(refresh_character_state):
			character.hud_state_changed.disconnect(refresh_character_state)
		if character.spell_loadout_changed.is_connected(refresh_magic_selector):
			character.spell_loadout_changed.disconnect(refresh_magic_selector)
	character = value
	$Interfaz/DialogosAmbientales.enlazar(character)
	if not is_instance_valid(character):
		return
	character.reconciliacion_solicitada.connect(mostrar_reconciliacion)
	$Interfaz/IndicadorPociones.enlazar(character)
	inventory_screen.bind_player(character)
	_set_inventory_preview()
	if not character.resources_changed.is_connected(refresh_character_state):
		character.resources_changed.connect(refresh_character_state)
	if not character.hud_state_changed.is_connected(refresh_character_state):
		character.hud_state_changed.connect(refresh_character_state)
	if not character.spell_loadout_changed.is_connected(refresh_magic_selector):
		character.spell_loadout_changed.connect(refresh_magic_selector)
	refresh_character_state()
	refresh_magic_selector()

func get_inventory_screen() -> INVENTORY_SCRIPT:
	return inventory_screen

func refresh_inventory() -> void:
	if is_instance_valid(inventory_screen):
		inventory_screen.refresh()

func _set_inventory_preview() -> void:
	if not is_instance_valid(character):
		return
	var frames: SpriteFrames = character.sprite_frames
	if frames == null or frames.get_animation_names().is_empty():
		return
	var preview_animation := "idle" if frames.has_animation("idle") else frames.get_animation_names()[0]
	var preview := inventory_screen.get_node_or_null("VistaNahui") as TextureRect
	if is_instance_valid(preview):
		preview.texture = frames.get_frame_texture(preview_animation, 0)

func refresh_character_state() -> void:
	if not is_instance_valid(character):
		return
	var health_width := health_background.size.x
	var stamina_width := stamina_background.size.x
	var mana_width := mana_background.size.x
	health_bar.size.x = health_width * character.health / maxf(1.0, character.vida_maxima)
	stamina_bar.size.x = stamina_width * character.stamina / maxf(1.0, character.aliento_maximo)
	mana_bar.size.x = mana_width * character.mana / maxf(1.0, character.mana_maximo)
	$Interfaz/EtiquetaVida.text = "%.0f / %.0f" % [character.health, character.vida_maxima]
	$Interfaz/EtiquetaAliento.text = tr("ALIENTO")
	$Interfaz/EtiquetaMana.text = tr("MANÁ")
	money_label.text = "%s: %d" % [tr("ORO"), character.gold]
	level_label.text = "%s: %d" % [tr("NIVEL"), character.nivel_personaje]
	var water_status := "   /   " + tr("Agua") if character.water_magic_unlocked else ""
	mastery_label.text = tr("MAESTRÍA  ·  ESPADA %d XP   /   ESPÍRITU %d XP%s") % [character.sword_xp, character.spirit_xp, water_status]
	_update_world_status()

func refresh_magic_selector() -> void:
	if not is_instance_valid(character):
		return
	var loadout: Array[String] = character.magic_loadout
	var selected_slot := clampi(character.selected_magic_slot, 0, magic_slot_buttons.size() - 1)
	for slot_index in range(magic_slot_buttons.size()):
		var spell_id := str(loadout[slot_index])
		var spell_data := _spell_display_data(spell_id) if not spell_id.is_empty() else {"name": "Vacía", "symbol": "·", "color": Color("#7c8a82")}
		var slot_button := magic_slot_buttons[slot_index]
		slot_button.text = "%d\n%s" % [slot_index + 1, str(spell_data["symbol"])]
		slot_button.tooltip_text = "Tecla %d · %s" % [slot_index + 1, str(spell_data["name"])]
		slot_button.add_theme_color_override("font_color", spell_data["color"])
		var base_style := slot_button.get_theme_stylebox("normal") as StyleBoxFlat
		if base_style != null:
			var slot_style := base_style.duplicate() as StyleBoxFlat
			slot_style.border_color = Color("#f1d493") if slot_index == selected_slot else spell_data["color"]
			slot_style.set_border_width_all(3 if slot_index == selected_slot else 2)
			slot_button.add_theme_stylebox_override("normal", slot_style)
		var ornate_style := slot_button.get_theme_stylebox("normal") as StyleBoxTexture
		if ornate_style != null:
			var ornate_copy := ornate_style.duplicate() as StyleBoxTexture
			ornate_copy.modulate_color = Color(1.3, 1.2, 0.9, 1) if slot_index == selected_slot else Color(0.8, 0.85, 0.8, 1)
			slot_button.add_theme_stylebox_override("normal", ornate_copy)
	var selected_spell := str(loadout[selected_slot])
	var selected_data := _spell_display_data(selected_spell) if not selected_spell.is_empty() else {"name": "VACÍA"}
	magic_center_label.text = str(selected_data["name"]).to_upper()
	magic_center_label.add_theme_font_size_override("font_size", 9 if str(selected_data["name"]).length() > 6 else 10)

func set_world_corrupted(value: bool) -> void:
	world_corrupted = value
	_update_world_status()

func set_magic_selector_visible(value: bool) -> void:
	magic_selector.visible = value

func _select_magic_slot(slot_index: int) -> void:
	if is_instance_valid(character):
		character.select_magic_slot(slot_index)

func _update_world_status() -> void:
	if world_corrupted:
		memory_label.text = tr("MEMORIA DEL VALLE  ·  EQUILIBRIO ROTO")
		memory_label.add_theme_color_override("font_color", Color("#d98688"))
	else:
		memory_label.text = tr("MEMORIA DEL VALLE  ·  EQUILIBRIO")
		memory_label.add_theme_color_override("font_color", Color("#b5d4bc"))

func _spell_display_data(spell_id: String) -> Dictionary:
	if spell_id == "agua":
		var danio_agua := character.danio_agua if is_instance_valid(character) else 1
		return {"name": tr("Agua"), "symbol": "≈", "description": tr("Daño %d · ralentiza") % danio_agua, "color": Color("#70cfff")}
	var danio_espiritual := character.danio_espiritual if is_instance_valid(character) else 15
	return {"name": tr("Espíritu"), "symbol": "✧", "description": tr("Pulso espiritual · daño %d") % danio_espiritual, "color": Color("#73e2c7")}


func mostrar_reconciliacion(npc: Node) -> void:
	$Reconciliacion.abrir(character, npc)
