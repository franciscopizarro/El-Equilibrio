extends RefCounted # Provee un recurso SpriteFrames construido desde las hojas LPC del protagonista.

const FRAME_SIZE := Vector2i(64, 64) # Define el tamaño de cada celda del formato LPC.
const SIDE_VIEW_ROW := 1 # Selecciona la fila que mira hacia la izquierda para el plataformas lateral.
const SHEETS := { # Relaciona los estados del juego con sus hojas de animación compuestas.
	"idle": preload("res://assets/characters/player/lpc/sheets/idle.png"), # Carga el ciclo de reposo.
	"walk": preload("res://assets/characters/player/lpc/sheets/walk.png"), # Carga el ciclo de caminar.
	"jump": preload("res://assets/characters/player/lpc/sheets/jump.png"), # Carga la secuencia de salto.
	"attack": preload("res://assets/characters/player/lpc/sheets/slash.png"), # Carga el gesto de ataque cuerpo a cuerpo.
	"cast": preload("res://assets/characters/player/lpc/sheets/spellcast.png"), # Carga el gesto de lanzamiento mágico.
	"hurt": preload("res://assets/characters/player/lpc/sheets/hurt.png") # Carga la reacción al daño.
}
const ANIMATION_SPEEDS := {"idle": 3.0, "walk": 9.0, "jump": 9.0, "attack": 12.0, "cast": 10.0, "hurt": 10.0} # Ajusta la velocidad para que cada gesto tenga un ritmo legible.

static var _cached_frames: SpriteFrames # Reutiliza la hoja procesada para futuros NPC y reapariciones.

static func build() -> SpriteFrames: # Construye una sola vez las animaciones que consume ActorVisual.
	if _cached_frames != null: # Comprueba si ya se creó el recurso para este proceso.
		return _cached_frames # Devuelve la misma hoja y evita duplicar texturas en memoria.
	var frames := SpriteFrames.new() # Crea el contenedor de animaciones de Godot.
	frames.rename_animation("default", "idle") # Reutiliza la animación inicial como reposo.
	for animation_name: String in SHEETS: # Recorre los estados disponibles del personaje.
		if animation_name != "idle": # Comprueba si hace falta crear una animación adicional.
			frames.add_animation(animation_name) # Registra el nuevo estado en SpriteFrames.
		var sheet: Texture2D = SHEETS[animation_name] # Obtiene la hoja de sprites de este estado.
		var source_image := sheet.get_image() # Convierte la textura para poder recortar sus celdas.
		var used_columns := _find_used_columns(source_image) # Omite las columnas vacías al final de la hoja.
		for column in range(used_columns): # Recorre los fotogramas ocupados de izquierda a derecha.
			var cell := Rect2i(column * FRAME_SIZE.x, SIDE_VIEW_ROW * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y) # Delimita el fotograma lateral.
			var frame_image := source_image.get_region(cell) # Recorta una celda para convertirla en textura independiente.
			frames.add_frame(animation_name, ImageTexture.create_from_image(frame_image)) # Añade el fotograma en el orden de la hoja.
		frames.set_animation_speed(animation_name, float(ANIMATION_SPEEDS[animation_name])) # Define la velocidad de reproducción del estado.
		frames.set_animation_loop(animation_name, animation_name == "idle" or animation_name == "walk") # Mantiene en bucle solo las acciones continuas.
	_cached_frames = frames # Conserva la hoja para próximos actores que compartan este aspecto.
	return _cached_frames # Devuelve las animaciones preparadas.

static func _find_used_columns(image: Image) -> int: # Cuenta las celdas que contienen píxeles visibles en la fila lateral.
	var last_used_column := -1 # Guarda la posición de la celda visible más a la derecha.
	var column_count := floori(float(image.get_width()) / float(FRAME_SIZE.x)) # Calcula cuántas celdas completas caben sin división entera implícita.
	for column in range(column_count): # Examina cada columna de 64 píxeles.
		var cell := Rect2i(column * FRAME_SIZE.x, SIDE_VIEW_ROW * FRAME_SIZE.y, FRAME_SIZE.x, FRAME_SIZE.y) # Selecciona solo la dirección usada.
		if image.get_region(cell).get_used_rect().size != Vector2i.ZERO: # Comprueba si la celda contiene algún píxel opaco.
			last_used_column = column # Actualiza el último fotograma válido.
	return last_used_column + 1 # Devuelve el total de celdas desde el inicio de la secuencia.
