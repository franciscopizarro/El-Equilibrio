extends Node2D # Mantiene la presentación del actor separada de sus físicas y mecánicas.

const CULLED_SPRITE_SCRIPT = preload("res://scripts/visibility_culled_animated_sprite.gd") # Comparte el culling visual entre jugadores, aldeanos y Guardiana.

@export var sprite_frames: SpriteFrames # Permite asignar más adelante las animaciones del personaje desde el Inspector.
@export var sprite_offset := Vector2(0.0, -40.0) # Ajusta el punto de apoyo del sprite sin mover la colisión.
@export var sprite_scale := Vector2.ONE # Permite aumentar la figura sin cambiar el tamaño del cuerpo físico.
@export var corrupted_sprite_frames: SpriteFrames # Permite mostrar una hoja distinta cuando el mundo se corrompe.
@export var corrupted_sprite_offset := Vector2(0.0, -40.0) # Mantiene alineada la variante corrupta con sus propios pies.
@export var corrupted_sprite_scale := Vector2.ONE # Ajusta la variante corrupta sin alterar la colisión.
@export_group("Salto por altura")
@export var desplazamiento_pies_salto_px := 0.0
@export var salto_por_altura := false # Permite que este perfil elija cuadros según la altura real del actor.
@export_range(1.0, 1000.0, 1.0) var altura_referencia_salto_px := 70.0 # Altura desde el suelo que corresponde al último cuadro de la subida.
@export_flags_2d_physics var mascara_suelo_salto := 1 # Mide únicamente el terreno, no otros personajes.
@export_range(100.0, 5000.0, 50.0) var alcance_medicion_suelo_px := 1500.0 # Longitud máxima de la medición vertical al suelo.
@export var fotogramas_subida: PackedInt32Array = PackedInt32Array() # Índices de SpriteFrames ordenados desde el suelo hasta el punto alto.
@export var fotogramas_bajada: PackedInt32Array = PackedInt32Array() # Índices ordenados desde el punto alto hasta el aterrizaje.

var animated_sprite: AnimatedSprite2D # Conserva el reproductor de animaciones del actor.
var current_animation := "" # Evita reiniciar la animación mientras sigue en el mismo estado.
var current_frames: SpriteFrames # Recuerda qué perfil visual está activo para reiniciar animaciones al sustituirlo.
var sprite_faces_right := false # Mantiene por actor la orientación original de su hoja.
var equipment_layers: Dictionary = {}
var equipment_sprites: Dictionary = {}
var equipment_animation_overrides: Dictionary = {}
var current_covered_slots := PackedStringArray()

func _ready() -> void: # Prepara el sprite si se asignó un recurso antes de entrar al árbol.
	_ensure_animated_sprite() # Crea el nodo visual solo cuando hay animaciones disponibles.

func configure(frames: SpriteFrames, offset: Vector2, visual_scale: Vector2 = Vector2.ONE, corrupted_frames: SpriteFrames = null, corrupted_offset: Vector2 = Vector2.ZERO, corrupted_scale: Vector2 = Vector2.ONE, faces_right: bool = false) -> void: # Configura apariencia, orientación y escala sin mezclar sus colisiones.
	sprite_frames = frames # Guarda el recurso que contiene las animaciones.
	sprite_offset = offset # Guarda el desplazamiento visual independiente de la colisión.
	sprite_scale = visual_scale # Guarda la escala gráfica sin alterar la física del actor.
	corrupted_sprite_frames = corrupted_frames # Guarda la hoja que sustituirá al aspecto natural tras la corrupción.
	corrupted_sprite_offset = offset if corrupted_frames == null else corrupted_offset # Reutiliza el anclaje natural mientras no exista una variante.
	corrupted_sprite_scale = visual_scale if corrupted_frames == null else corrupted_scale # Reutiliza la escala natural mientras no exista una variante.
	sprite_faces_right = faces_right # Guarda la orientación inicial de esta hoja sin cambiar los perfiles de otros actores.
	_ensure_animated_sprite() # Actualiza el reproductor con el recurso recibido.

func set_offset(offset: Vector2) -> void: # Permite cambiar el anclaje visual al cambiar de perspectiva.
	if sprite_offset == offset: # Evita asignaciones repetidas en cada paso de física.
		return # Conserva la posición si la perspectiva no cambió.
	sprite_offset = offset # Guarda el nuevo punto de apoyo.
	if is_instance_valid(animated_sprite): # Comprueba que el sprite ya se haya creado.
		animated_sprite.position = sprite_offset # Actualiza su posición sin mover el actor ni la colisión.

func set_visual_scale(visual_scale: Vector2) -> void: # Ajusta el tamaño gráfico conservando intactas las colisiones.
	if sprite_scale == visual_scale: # Evita asignaciones repetidas durante cada fotograma.
		return # Conserva la escala si no ha cambiado.
	sprite_scale = visual_scale # Guarda la nueva escala visual.
	if is_instance_valid(animated_sprite): # Comprueba que exista el sprite animado.
		animated_sprite.scale = sprite_scale # Aplica el cambio únicamente al dibujo.

func set_equipment_layers(layers: Dictionary) -> void:
	equipment_layers = layers.duplicate()
	for slot in equipment_sprites.keys():
		if not equipment_layers.has(slot):
			(equipment_sprites[slot] as AnimatedSprite2D).queue_free()
			equipment_sprites.erase(slot)
	for slot in equipment_layers:
		var overlay := equipment_sprites.get(slot) as AnimatedSprite2D
		if overlay == null:
			overlay = AnimatedSprite2D.new()
			overlay.name = "Equipo_%s" % str(slot)
			overlay.centered = false
			overlay.set_script(CULLED_SPRITE_SCRIPT)
			add_child(overlay)
			equipment_sprites[slot] = overlay
		overlay.sprite_frames = equipment_layers[slot] as SpriteFrames
	_sync_equipment_layers()

func set_equipment_animation_overrides(overrides: Dictionary) -> void:
	equipment_animation_overrides = overrides.duplicate()
	current_animation = "" # Reevalúa la hoja activa aunque Nahui siga en el mismo estado.

func _process(_delta: float) -> void:
	_sync_equipment_layers()

func _sync_equipment_layers() -> void:
	if not is_instance_valid(animated_sprite):
		return
	for slot in equipment_sprites:
		var overlay := equipment_sprites[slot] as AnimatedSprite2D
		if current_covered_slots.has(str(slot)):
			overlay.visible = false
			continue
		var frames := equipment_layers.get(slot) as SpriteFrames
		var animation_name := animated_sprite.animation
		if frames == null or not frames.has_animation(animation_name):
			overlay.visible = false
			continue
		if overlay.sprite_frames != frames:
			overlay.sprite_frames = frames
		if overlay.animation != animation_name:
			overlay.play(animation_name)
		overlay.frame = mini(animated_sprite.frame, frames.get_frame_count(animation_name) - 1)
		overlay.frame_progress = animated_sprite.frame_progress
		overlay.position = animated_sprite.position
		overlay.scale = animated_sprite.scale
		overlay.flip_h = animated_sprite.flip_h
		overlay.modulate = animated_sprite.modulate
		overlay.visible = animated_sprite.visible

func play_state(state: String, facing: int, corrupted: bool = false, force_restart: bool = false, animation_override: StringName = &"", animation_fallback: StringName = &"", allow_equipment_overrides: bool = true) -> bool: # Reproduce el estado solicitado y señala si existe ese sprite.
	if not is_instance_valid(animated_sprite): # Comprueba que el reproductor exista.
		return false # Conserva la representación geométrica si todavía no hay sprites.
	var selected_frames := corrupted_sprite_frames if corrupted else sprite_frames # Elige la hoja que corresponde al estado del mundo.
	if selected_frames == null or selected_frames.get_animation_names().is_empty(): # No muestra sprites naturales dentro de un perfil corrupto vacío.
		current_covered_slots = PackedStringArray()
		current_animation = "" # Deja que el actor dibuje sus primitivas como respaldo.
		current_frames = null # Limpia la referencia para reiniciar la animación si después se asigna una hoja.
		animated_sprite.visible = false # Evita que permanezca visible el fotograma natural anterior.
		return false # Informa que el aspecto geométrico debe dibujarse.
	var animation_name := String(animation_override) if not animation_override.is_empty() and selected_frames.has_animation(animation_override) else _find_animation(state, corrupted, selected_frames)
	if not animation_override.is_empty() and not selected_frames.has_animation(animation_override) and selected_frames.has_animation(animation_fallback):
		animation_name = String(animation_fallback)
	if animation_name.is_empty() and selected_frames.has_animation(animation_fallback):
		animation_name = String(animation_fallback) # Busca el estado dentro del perfil visual elegido.
	if animation_name.is_empty(): # Comprueba si el recurso incluye una animación compatible.
		current_covered_slots = PackedStringArray()
		current_animation = "" # Limpia el estado para que el dibujo geométrico sea el único respaldo visible.
		animated_sprite.visible = false # Deja visible el dibujo geométrico de respaldo.
		return false # Informa que este estado no tiene sprite asignado.
	var variant_data: Dictionary = equipment_animation_overrides.get(StringName(animation_name), {}) if allow_equipment_overrides and not corrupted else {}
	var variant_frames := variant_data.get("frames") as SpriteFrames
	if variant_frames != null and variant_frames.has_animation(animation_name):
		selected_frames = variant_frames
		current_covered_slots = variant_data.get("covered_slots", PackedStringArray())
	else:
		variant_data = {}
		current_covered_slots = PackedStringArray()
	var fotograma_salto := -1 # Conserva -1 para reproducir por tiempo si no se puede medir el suelo.
	if state == "jump" and salto_por_altura: # Usa la medición solo para el salto y solo en perfiles que la activan.
		fotograma_salto = _seleccionar_fotograma_por_altura(animation_name, selected_frames) # Calcula el cuadro a partir de la distancia y la fase del salto.
	animated_sprite.visible = true # Muestra el recurso cuando hay una animación utilizable.
	animated_sprite.flip_h = (facing > 0) != sprite_faces_right # Refleja solo cuando la dirección de movimiento difiere de la orientación base de esta hoja.
	var selected_offset := corrupted_sprite_offset if corrupted else sprite_offset # Obtiene el apoyo configurado para la apariencia elegida.
	var selected_scale := corrupted_sprite_scale if corrupted else sprite_scale # Obtiene el tamaño configurado para la apariencia elegida.
	if not variant_data.is_empty():
		var variant_offset: Vector2 = variant_data.get("offset", Vector2.ZERO)
		var variant_scale: Vector2 = variant_data.get("scale", Vector2.ONE)
		selected_offset += variant_offset
		selected_scale *= variant_scale
	animated_sprite.position = selected_offset # Actualiza el anclaje sin mover al actor ni su colisión.
	animated_sprite.scale = selected_scale # Aplica la escala solo a la presentación.
	if force_restart and current_frames == selected_frames and current_animation == animation_name: # Detecta un nuevo golpe mientras sigue seleccionado el mismo estado.
		animated_sprite.stop() # Reinicia el fotograma y el tiempo de reproducción del ataque anterior.
	if current_frames != selected_frames or current_animation != animation_name or force_restart: # Reinicia al cambiar de estado o cuando una acción pide comenzar de nuevo.
		animated_sprite.sprite_frames = selected_frames # Sustituye la hoja activa sin reconstruir el actor.
		if animated_sprite.has_method("refresh_screen_bounds"): # Revisa el tamaño si la nueva hoja usa cuadros distintos.
			animated_sprite.call("refresh_screen_bounds") # Mantiene correcto el detector de pantalla del sprite.
		current_frames = selected_frames # Recuerda el perfil que ahora está en pantalla.
		current_animation = animation_name # Recuerda el nuevo estado visual.
		animated_sprite.call("play_when_visible", animation_name) # Inicia la animación solo si está visible o la deja pausada.
	if fotograma_salto >= 0: # Comprueba que haya una medición de altura válida y cuadros configurados.
		animated_sprite.set_frame_and_progress(fotograma_salto, 0.0) # Elige el cuadro manualmente, sin depender de los FPS.
		animated_sprite.pause() # Evita que el reproductor avance el cuadro por tiempo.
	elif state == "jump" and salto_por_altura: # Recupera la reproducción normal si el rayo no encuentra suelo.
		animated_sprite.call("play_when_visible", animation_name) # Evita dejar congelado el último cuadro medido.
	return true # Informa que el sprite está representando este estado.

func _seleccionar_fotograma_por_altura(animation_name: StringName, frames: SpriteFrames) -> int: # Relaciona la altura sobre el suelo con un cuadro de subida o bajada.
	if frames.get_frame_count(animation_name) <= 0: # Evita calcular índices si la animación todavía no contiene cuadros.
		return -1 # Conserva la reproducción normal como alternativa.
	var actor := get_parent() as CharacterBody2D # Reutiliza el cuerpo físico padre sin depender de que sea Nahui.
	if actor == null or actor.is_on_floor() or altura_referencia_salto_px <= 0.0: # Evita medir actores sin cuerpo o ya aterrizados.
		return -1 # Permite que el reproductor normal actúe como alternativa.
	var origen := actor.global_position + Vector2(0, desplazamiento_pies_salto_px) # Usa el origen físico del personaje como referencia vertical.
	var destino := origen + Vector2.DOWN * alcance_medicion_suelo_px # Proyecta una consulta hacia el terreno bajo el actor.
	var consulta := PhysicsRayQueryParameters2D.create(origen, destino, mascara_suelo_salto) # Limita la consulta a las capas de suelo configuradas.
	consulta.exclude = [actor.get_rid()] # Evita que la consulta choque con el propio personaje.
	consulta.collide_with_areas = false # Ignora zonas de interacción y detecta superficies físicas.
	var impacto := actor.get_world_2d().direct_space_state.intersect_ray(consulta) # Obtiene la primera superficie de suelo bajo el personaje.
	if impacto.is_empty(): # Comprueba que haya terreno dentro del alcance.
		return frames.get_frame_count(animation_name) - 1 if actor.velocity.y < 0.0 else 0 # Sin suelo medible conserva una pose aérea, sin avanzar por tiempo.
	var punto_suelo: Vector2 = impacto["position"] # Lee el punto donde el rayo tocó el suelo.
	var distancia := maxf(0.0, punto_suelo.y - origen.y) # Convierte la separación vertical en altura sobre el suelo.
	var proporcion_altura := clampf(distancia / altura_referencia_salto_px, 0.0, 1.0) # Limita la altura al rango configurado.
	var subiendo := actor.velocity.y < 0.0 # En Godot, la velocidad vertical negativa indica que asciende.
	var lista_configurada := fotogramas_subida if subiendo else fotogramas_bajada # Escoge la secuencia correspondiente a la fase del salto.
	var fotogramas_validos: Array[int] = [] # Descarta índices que no existan en esta animación.
	for indice in lista_configurada: # Recorre los índices asignados desde el Inspector.
		if indice >= 0 and indice < frames.get_frame_count(animation_name): # Comprueba que el índice apunte a un cuadro real.
			fotogramas_validos.append(indice) # Conserva únicamente cuadros disponibles.
	if fotogramas_validos.is_empty(): # Permite usar el conjunto completo si aún no se configuraron listas.
		for indice in range(frames.get_frame_count(animation_name)): # Construye una secuencia con todos los cuadros existentes.
			fotogramas_validos.append(indice if subiendo else frames.get_frame_count(animation_name) - 1 - indice) # Invierte el orden automáticamente al bajar.
	var avance := proporcion_altura if subiendo else 1.0 - proporcion_altura # En subida avanza del suelo al punto alto; en bajada del punto alto al suelo.
	var posicion_lista := roundi(avance * float(fotogramas_validos.size() - 1)) # Busca el índice más cercano a la altura actual.
	return fotogramas_validos[posicion_lista] # Devuelve el fotograma local de SpriteFrames que debe mostrarse.

func set_feedback(should_show_sprite: bool, tint: Color) -> void: # Aplica efectos visuales sin cambiar el estado de animación.
	if not is_instance_valid(animated_sprite): # Comprueba que haya un sprite cargado.
		return # No hace nada mientras se utiliza el dibujo geométrico.
	animated_sprite.visible = should_show_sprite and not current_animation.is_empty() # Respeta el parpadeo de daño del personaje.
	animated_sprite.modulate = tint # Aplica el tono de daño, agua o corrupción que indique el actor.

func _ensure_animated_sprite() -> void: # Crea o actualiza el reproductor cuando el recurso está disponible.
	var has_base_frames := sprite_frames != null and not sprite_frames.get_animation_names().is_empty() # Comprueba las animaciones naturales.
	var has_corrupted_frames := corrupted_sprite_frames != null and not corrupted_sprite_frames.get_animation_names().is_empty() # Comprueba las animaciones corruptas.
	if not has_base_frames and not has_corrupted_frames: # Mantiene las primitivas si todavía no hay recursos visuales.
		return # Mantiene el actor en modo de primitivas si todavía no hay sprites.
	if not is_instance_valid(animated_sprite): # Evita crear reproductores duplicados.
		animated_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D # Reutiliza el sprite guardado en escenas editables.
		if animated_sprite == null: # Comprueba si el actor se construyó dinámicamente.
			animated_sprite = AnimatedSprite2D.new() # Crea el nodo que reproducirá los fotogramas.
			animated_sprite.name = "AnimatedSprite2D" # Da un nombre claro para inspeccionarlo en Godot.
			animated_sprite.centered = false # Usa el origen superior izquierdo del fotograma para poder alinear los pies.
			animated_sprite.set_script(CULLED_SPRITE_SCRIPT) # Pausa la reproducción visual cuando el actor sale de la cámara.
			add_child(animated_sprite) # Añade el sprite como hijo visual, sin alterar el cuerpo físico.
		elif animated_sprite.get_script() != CULLED_SPRITE_SCRIPT: # Comprueba que el sprite guardado tenga la optimización habitual.
			animated_sprite.set_script(CULLED_SPRITE_SCRIPT) # Mantiene el culling aunque el sprite se haya creado en el editor.
		animated_sprite.sprite_frames = sprite_frames if has_base_frames else corrupted_sprite_frames # Asigna los cuadros antes de calcular el área visible.
	else: # Actualiza la hoja si el recurso visual se asigna después de crear el reproductor.
		animated_sprite.sprite_frames = sprite_frames if has_base_frames else corrupted_sprite_frames # Mantiene la hoja natural como preferida.
		if animated_sprite.has_method("refresh_screen_bounds"): # Comprueba si el reproductor usa el culling compartido.
			animated_sprite.call("refresh_screen_bounds") # Actualiza el área con el tamaño de la hoja nueva.
	current_frames = animated_sprite.sprite_frames # Recuerda el recurso que quedó asignado.
	animated_sprite.centered = false # Aplica también al sprite creado en el editor el origen superior izquierdo que usan los perfiles visuales.
	animated_sprite.position = sprite_offset # Coloca los pies del dibujo respecto al origen físico.
	animated_sprite.scale = sprite_scale # Escala el recurso sin modificar el nodo de colisión.

func _find_animation(state: String, corrupted: bool, frames: SpriteFrames) -> String: # Resuelve nombres comunes dentro de la hoja elegida.
	var candidates: Array[String] = [] # Prepara los nombres posibles para el estado solicitado.
	if corrupted: # Comprueba si el mundo activó la corrupción.
		candidates.append_array([state + "_corrupt", state + "_corrupto"]) # Prefiere la variante corrompida cuando está disponible.
	candidates.append(state) # Conserva la animación natural como alternativa.
	if state == "walk": # Acepta nombres alternativos para caminar.
		candidates.append_array(["run", "walking", "Walk"]) # Añade alias habituales de hojas de sprites.
	elif state == "idle": # Acepta nombres alternativos para reposo.
		candidates.append_array(["Idle", "default"]) # Añade alias habituales de hojas de sprites.
	elif state == "jump": # Acepta nombres alternativos para el salto.
		candidates.append_array(["Jump", "air", "fall"]) # Añade alias habituales para una pose aérea.
	elif state == "attack": # Acepta nombres alternativos para el ataque.
		candidates.append_array(["slash", "1h_slash", "1h_backslash", "thrust", "sword_attack", "Sword Attack", "Attack", "idle"]) # Reutiliza reposo como sprite si falta una animación de ataque.
	elif state == "cast": # Acepta nombres alternativos para lanzar magia.
		candidates.append_array(["spellcast", "magic_cast", "Magic Cast", "cast_magic", "idle"]) # Reutiliza reposo si el perfil aún no tiene una animación de magia.
	elif state == "hurt": # Acepta nombres alternativos para el daño recibido.
		candidates.append_array(["hurt", "hit", "Hit", "damage", "idle"]) # Mantiene el sprite visible hasta que exista una reacción al impacto.
	elif state == "death": # Acepta nombres alternativos para la derrota.
		candidates.append_array(["die", "Death", "dead", "idle"]) # Conserva el sprite visible mientras se prepara una animación de derrota.
	elif state == "dialogue": # Acepta nombres alternativos para hablar con un NPC.
		candidates.append_array(["talk", "Talk", "gesture", "idle"]) # Reutiliza reposo si la hoja no tiene una animación de diálogo.
	elif state == "gesture": # Acepta nombres alternativos para los gestos de un NPC.
		candidates.append_array(["talk", "Talk", "dialogue", "idle"]) # Reutiliza diálogo o reposo como respaldo.
	for candidate in candidates: # Revisa cada opción en orden de preferencia.
		if frames.has_animation(candidate): # Comprueba si el recurso contiene la animación.
			return candidate # Devuelve el primer nombre disponible.
	return "" # Indica que el dibujo geométrico debe representar este estado.


