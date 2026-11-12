extends CanvasLayer

signal slot_selected(slot: int)
signal cancelled

const SAVE = preload("res://scripts/game_save_database.gd")
var saving := false
var confirm_load := false
var pending_slot := 0
@onready var panel: PanelContainer = $Panel
@onready var choices: VBoxContainer = $Panel/Opciones
@onready var confirm: ConfirmationDialog = $Confirmar

func _ready() -> void:
	for slot in range(1, 4):
		(choices.get_node("Ranura%d" % slot) as Button).pressed.connect(seleccionar_ranura.bind(slot))
	$Panel/Opciones/Volver.pressed.connect(_cancelar)
	confirm.confirmed.connect(_confirm_selection)
	hide()

func _cancelar() -> void:
	hide()
	cancelled.emit()

func show_slots(for_saving: bool, in_game: bool = false) -> void:
	saving = for_saving
	confirm_load = in_game and not saving
	$Panel/Opciones/Titulo.text = "GUARDAR PARTIDA" if saving else "CARGAR PARTIDA"
	for slot in range(1, 4):
		var info := SAVE.slot_info(slot)
		var button := choices.get_node("Ranura%d" % slot) as Button
		button.text = "RANURA %d  ·  VACÍA" % slot
		if not info.is_empty():
			var date := Time.get_datetime_string_from_unix_time(int(info.saved_at)).replace("T", " ")
			button.text = "RANURA %d  ·  %s\n%s  ·  %d oro" % [slot, date, info.description, info.gold]
		button.disabled = not saving and info.is_empty()
	show()

func seleccionar_ranura(slot: int) -> void:
	pending_slot = slot
	if (saving and not SAVE.slot_info(slot).is_empty()) or confirm_load:
		confirm.dialog_text = "¿Sobrescribir la partida de la ranura %d?" % slot if saving else "¿Cargar la ranura %d? Se perderán los cambios desde el último guardado." % slot
		confirm.popup_centered()
	else:
		_confirm_selection()

func _confirm_selection() -> void:
	hide()
	slot_selected.emit(pending_slot)
