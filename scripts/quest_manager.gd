extends Node  # Centraliza las banderas y el avance de la historia durante la partida.

const SAVE_DATABASE := preload("res://scripts/game_save_database.gd")  # Usa el guardado unificado del juego para persistir el progreso.
signal hecho_ocurrido(hecho: String, origen: Node2D)

var flags: Dictionary = {}  # Guarda los hechos importantes que ya ocurrieron.
var interaction_counts: Dictionary = {}  # Cuenta cuántas veces habló el jugador con cada personaje.
var chapter_stage := "valle"  # Describe el tramo narrativo actual sin acoplarlo a la interfaz.

func _enter_tree() -> void:
	add_to_group("gestores_misiones")

func _ready() -> void:  # Recupera hechos narrativos y encuentros anteriores al iniciar el nivel.
	flags = SAVE_DATABASE.load_progress("quest_flags")  # Carga misiones por clave estable.
	interaction_counts = SAVE_DATABASE.load_progress("dialogue_interactions")  # Recupera cuántas veces habló con cada aldeano.
	_update_chapter_stage()  # Reconstruye la etapa a partir de las banderas guardadas.

func has_flag(flag_name: String) -> bool:  # Consulta si ya se registró un hecho.
	return bool(flags.get(flag_name, false))  # Devuelve false cuando la bandera todavía no existe.

func set_flag(flag_name: String, value: bool = true, origen: Node2D = null) -> void:  # Cambia una bandera de progreso.
	var es_nuevo := value and not has_flag(flag_name)
	flags[flag_name] = value  # Conserva el valor para las condiciones de misiones y diálogos.
	_update_chapter_stage()  # Mantiene una etapa legible a partir de los hechos registrados.
	SAVE_DATABASE.save_progress("quest_flags", flags)  # Guarda únicamente el progreso narrativo mutable.
	if es_nuevo and is_instance_valid(origen):
		notificar_suceso(flag_name, origen)

func record_interaction(id_personaje: String) -> int:  # Cuenta el encuentro con un personaje.
	interaction_counts[id_personaje] = int(interaction_counts.get(id_personaje, 0)) + 1  # Incrementa solo el contador de este personaje.
	SAVE_DATABASE.save_progress("dialogue_interactions", interaction_counts)  # Persiste el número de encuentros por ID.
	return int(interaction_counts[id_personaje])  # Devuelve el número de conversación actual.

func has_spoken(id_personaje: String) -> bool:  # Comprueba si el encuentro ya ocurrió antes.
	return int(interaction_counts.get(id_personaje, 0)) > 0  # Distingue la frase inicial de las respuestas posteriores.

func _update_chapter_stage() -> void:  # Deriva el tramo actual usando el evento más avanzado.
	if has_flag("world_corrupted"):  # Comprueba si la fruta ya alteró el valle.
		chapter_stage = "valle_corrompido"  # Registra la consecuencia irreversible de la decisión.
	elif has_flag("fruit_refused"):  # Comprueba si el jugador decidió conservar la fruta.
		chapter_stage = "fruta_conservada"  # Mantiene disponible la alternativa a la corrupción.
	elif has_flag("fruit_choice_resolved"):  # Comprueba si ya se tomó la decisión final.
		chapter_stage = "decision_resuelta"  # Marca que la pregunta de la Guardiana terminó.
	elif has_flag("fruit_delivered"):  # Comprueba si la Guardiana recibió la fruta.
		chapter_stage = "decision_de_la_fruta"  # Indica que falta resolver la elección.
	elif has_flag("fruit_taken"):  # Comprueba si la fruta salió de la cripta.
		chapter_stage = "fruta_recuperada"  # Indica que el jugador puede volver con la Guardiana.
	elif has_flag("chief_defeated"):  # Comprueba si cayó el jefe de la aldea.
		chapter_stage = "cripta_abierta"  # Indica que se desbloqueó la cámara de la fruta.
	elif has_flag("guardian_request"):  # Comprueba si la Guardiana ya pidió ayuda.
		chapter_stage = "buscar_la_fruta"  # Mantiene la misión principal activa.

func notificar_suceso(hecho: String, origen: Node2D) -> void:
	if is_instance_valid(origen):
		hecho_ocurrido.emit(hecho, origen)
