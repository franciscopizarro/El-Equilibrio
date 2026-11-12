extends Resource
class_name PerfilDialogoNPC

@export var id_personaje := "aldeano_generico"
@export var clave_nombre := "NPC_GENERIC_NAME"
@export var lineas_iniciales: Array[String] = []
@export var lineas_continuacion: Array[String] = []
@export var lineas_repeticion: Array[String] = []
@export var bandera_condicion := ""
@export var lineas_condicion: Array[String] = []
@export var lineas_evento: Array[String] = []

func get_display_name() -> String:
	return _translate(clave_nombre)

func get_event_text(event_order: int) -> String:
	if event_order <= 0 or event_order > lineas_evento.size():
		push_warning("Falta el evento %d del perfil '%s'." % [event_order, id_personaje])
		return ""
	return _translate(lineas_evento[event_order - 1])

func _translate(key: String) -> String:
	var translated := TranslationServer.translate(key)
	if translated == key:
		push_warning("Falta la clave de traducción '%s' en localization/game.csv." % key)
	return translated
