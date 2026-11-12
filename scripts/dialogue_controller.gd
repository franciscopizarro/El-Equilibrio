extends Node
class_name DialogueController

const DIALOGUE_RUNNER_SCRIPT = preload("res://scripts/dialogue_runner.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")

signal choice_selected(accepted: bool)
signal dialogue_started(mode: String)
signal dialogue_closed(mode: String)

var _runner: DIALOGUE_RUNNER_SCRIPT
var _hud: CanvasLayer
var _speaker_label: Label
var _line_label: Label
var _panel: Control
var _frame: Control
var _yes_button: Button
var _no_button: Button
var _speaker := ""
var _mode := ""
var _is_open := false

func bind_hud(hud: CanvasLayer) -> void:
	_hud = hud
	_speaker_label = hud.get_node("Interfaz/NombreInterlocutor") as Label
	_line_label = hud.get_node("Interfaz/TextoDialogo") as Label
	_panel = hud.get_node("Interfaz/PanelDialogo") as Control
	_frame = hud.get_node("Interfaz/MarcoDialogo") as Control
	_yes_button = hud.get_node("Interfaz/AceptarFruta") as Button
	_no_button = hud.get_node("Interfaz/RechazarFruta") as Button
	_yes_button.text = tr("SÍ, QUE LA COMA")
	_no_button.text = tr("NO, MEJOR NO")
	_yes_button.pressed.connect(func() -> void: choice_selected.emit(true))
	_no_button.pressed.connect(func() -> void: choice_selected.emit(false))
	_runner = DIALOGUE_RUNNER_SCRIPT.new()
	_runner.name = "DialogueRunner"
	_runner.configure(_speaker_label, _line_label)
	_runner.set_process_mode(Node.PROCESS_MODE_ALWAYS)
	_runner.set_physics_process(false)
	add_child(_runner)
	_set_dialogue_visible(false)

func is_open() -> bool:
	return _is_open

func get_mode() -> String:
	return _mode

func show_sequence(speaker: String, lines: Array, mode: String) -> void:
	var translated_lines := PackedStringArray()
	for line in lines:
		translated_lines.append(TranslationServer.translate(str(line)))
	_show_dialogue(TranslationServer.translate(speaker), translated_lines, mode)

func show_choice(speaker: String, question: String) -> void:
	_show_dialogue(TranslationServer.translate(speaker), PackedStringArray([TranslationServer.translate(question)]), "choice")

func show_npc_dialogue(npc: ENEMY_SCRIPT, quest_manager: QUEST_MANAGER_SCRIPT) -> void:
	var id_personaje := npc.id_personaje
	var profile: Resource = npc.perfil_dialogo
	if not is_instance_valid(profile):
		push_warning("El NPC '%s' no tiene un perfil de diálogo asignado." % id_personaje)
		return
	var bandera_condicion := str(profile.get("bandera_condicion"))
	var line_keys: Array = []
	if not bandera_condicion.is_empty() and npc.conoce_hecho_social(bandera_condicion):
		line_keys = profile.get("lineas_condicion")
	elif not quest_manager.has_spoken(id_personaje):
		line_keys = profile.get("lineas_iniciales") + profile.get("lineas_continuacion")
	else:
		line_keys = profile.get("lineas_repeticion")
	quest_manager.record_interaction(id_personaje)
	show_sequence(str(profile.get("clave_nombre")), line_keys, "npc")

func advance() -> void:
	if not _is_open or _mode == "choice":
		return
	if _runner.advance(_speaker):
		close_dialogue()

func close_dialogue() -> void:
	if not _is_open:
		return
	var closed_mode := _mode
	_is_open = false
	_mode = ""
	_runner.clear()
	_set_dialogue_visible(false)
	get_tree().paused = false
	dialogue_closed.emit(closed_mode)

func _show_dialogue(speaker: String, lines: PackedStringArray, mode: String) -> void:
	_speaker = speaker
	_mode = mode
	_is_open = true
	if mode == "choice":
		_runner.show_choice(_speaker, lines[0] if not lines.is_empty() else "")
	else:
		_runner.start(_speaker, lines)
	_set_dialogue_visible(true)
	_yes_button.visible = mode == "choice"
	_no_button.visible = mode == "choice"
	get_tree().paused = true
	dialogue_started.emit(mode)

func _set_dialogue_visible(is_visible: bool) -> void:
	_speaker_label.visible = is_visible
	_line_label.visible = is_visible
	_panel.visible = is_visible
	_frame.visible = is_visible
	if not is_visible:
		_yes_button.visible = false
		_no_button.visible = false
