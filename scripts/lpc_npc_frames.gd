extends RefCounted # Construye animaciones LPC para los aldeanos desde el atlas completo.

const FRAME_SIZE := Vector2i(64, 64) # Usa la celda estándar de 64 píxeles del formato LPC.
const SIDE_VIEW_ROW := 1 # Escoge la fila lateral para el plataformas de desplazamiento horizontal.
const SHEET: Texture2D = preload("res://assets/characters/npc/lpc/npc_spritesheet.png") # Carga el atlas original de los NPC.
const ANIMATIONS := {"idle": 22, "walk": 8, "attack": 12, "hurt": 20} # Asocia cada animación a su fila LPC inicial.
const ANIMATION_SPEEDS := {"idle": 3.0, "walk": 9.0, "attack": 12.0, "hurt": 10.0} # Ajusta la velocidad según la acción.

static var _cached_frames: SpriteFrames # Comparte el recurso procesado entre todos los aldeanos.

static func build() -> SpriteFrames: # Recorta las celdas necesarias y construye las animaciones de Godot.
	if _cached_frames != null: # Comprueba si el atlas ya fue procesado.
		return _cached_frames # Reutiliza el resultado para ahorrar memoria y tiempo.
	var frames := SpriteFrames.new() # Crea el contenedor de animaciones.
	frames.rename_animation("default", "idle") # Convierte la animación inicial en reposo.
	var source_image := SHEET.get_image() # Obtiene los píxeles para recortar las celdas transparentes.
	for animation_name: String in ANIMATIONS: # Recorre las animaciones que necesita un aldeano.
		if animation_name != "idle": # Comprueba si debe registrar una animación nueva.
			frames.add_animation(animation_name) # Añade la acción a SpriteFrames.
		var first_row: int = ANIMATIONS[animation_name] # Lee la fila inicial de la animación.
		var source_row := first_row + SIDE_VIEW_ROW # Selecciona el renglón lateral de esa acción.
		var frame_count := _find_used_columns(source_image, source_row) # Omite las columnas vacías del atlas.
		for column in range(frame_count): # Recorre los fotogramas visibles en orden.
			var cell := Rect2i(column * FRAME_SIZE.x, source_row * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y) # Delimita la celda lateral.
			var frame_image := source_image.get_region(cell) # Extrae un fotograma sin incluir los vecinos.
			frames.add_frame(animation_name, ImageTexture.create_from_image(frame_image)) # Convierte la celda en un fotograma reproducible.
		frames.set_animation_speed(animation_name, float(ANIMATION_SPEEDS[animation_name])) # Configura el ritmo de la acción.
		frames.set_animation_loop(animation_name, animation_name == "idle" or animation_name == "walk") # Repite solo reposo y caminata.
	_cached_frames = frames # Guarda el recurso compartido para siguientes personajes.
	return _cached_frames # Devuelve las animaciones listas para el componente visual.

static func _find_used_columns(image: Image, source_row: int) -> int: # Cuenta las celdas visibles del renglón elegido.
	var last_used_column := -1 # Guarda el índice del último fotograma que contiene píxeles.
	var column_count := floori(float(image.get_width()) / float(FRAME_SIZE.x)) # Calcula cuántas celdas completas caben sin división entera implícita.
	for column in range(column_count): # Examina cada columna de 64 píxeles.
		var cell := Rect2i(column * FRAME_SIZE.x, source_row * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y) # Delimita una posible celda.
		if image.get_region(cell).get_used_rect().size != Vector2i.ZERO: # Detecta si la celda no está vacía.
			last_used_column = column # Conserva la última columna ocupada.
	return last_used_column + 1 # Devuelve la cantidad de celdas desde el comienzo de la fila.
