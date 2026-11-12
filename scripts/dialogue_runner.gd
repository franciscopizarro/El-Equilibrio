extends Node  # Administra turnos de diálogo sin decidir la lógica de las misiones.

var speaker_label: Label  # Referencia al nombre visible de quien habla.
var line_label: Label  # Referencia al texto de la línea actual.
var lines: PackedStringArray = PackedStringArray()  # Conserva las líneas en el orden que se mostrarán.
var line_index := 0  # Apunta a la línea visible actualmente.
var waiting_for_choice := false  # Impide avanzar con E mientras una decisión está abierta.

func configure(name_label: Label, text_label: Label) -> void:  # Conecta el gestor con las etiquetas creadas por el HUD.
	speaker_label = name_label  # Guarda la etiqueta del nombre.
	line_label = text_label  # Guarda la etiqueta de la frase.

func start(speaker: String, dialogue_lines: PackedStringArray) -> void:  # Inicia una conversación de varias líneas.
	lines = dialogue_lines  # Copia el guion que corresponde a este personaje.
	line_index = 0  # Comienza por la primera frase.
	waiting_for_choice = false  # Permite avanzar con E durante el diálogo normal.
	_show_current_line(speaker)  # Presenta el nombre y la primera frase.

func show_choice(speaker: String, question: String) -> void:  # Presenta una pregunta que debe resolverse con botones.
	lines = PackedStringArray([question])  # Conserva la pregunta como única línea de la decisión.
	line_index = 0  # Apunta a la pregunta.
	waiting_for_choice = true  # Deja la línea fija hasta recibir una respuesta.
	_show_current_line(speaker)  # Muestra la pregunta y su interlocutor.

func advance(speaker: String) -> bool:  # Avanza una línea y devuelve true al terminar el diálogo.
	if waiting_for_choice:  # Comprueba si la conversación está esperando una decisión.
		return false  # Conserva la elección abierta.
	line_index += 1  # Selecciona la línea siguiente.
	if line_index >= lines.size():  # Comprueba si ya no quedan frases.
		return true  # Informa al nivel que puede cerrar la conversación.
	_show_current_line(speaker)  # Actualiza la etiqueta con la línea siguiente.
	return false  # Mantiene la conversación abierta.

func clear() -> void:  # Limpia el estado al cerrar una conversación.
	lines = PackedStringArray()  # Libera las frases de la conversación anterior.
	line_index = 0  # Restablece el cursor de lectura.
	waiting_for_choice = false  # Permite iniciar otra conversación normal.
	if is_instance_valid(speaker_label):  # Comprueba que el HUD siga disponible.
		speaker_label.text = ""  # Borra el nombre anterior.
	if is_instance_valid(line_label):  # Comprueba que la etiqueta de diálogo siga disponible.
		line_label.text = ""  # Borra la frase anterior.

func _show_current_line(speaker: String) -> void:  # Actualiza las etiquetas para la línea seleccionada.
	if is_instance_valid(speaker_label):  # Comprueba que exista el rótulo del interlocutor.
		speaker_label.text = speaker  # Muestra quién está hablando.
	if is_instance_valid(line_label) and line_index < lines.size():  # Comprueba que exista una línea visible.
		line_label.text = lines[line_index]  # Muestra solo la frase actual.
