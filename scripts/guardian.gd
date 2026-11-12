extends "res://scripts/character_base.gd" # Hereda las propiedades comunes y conserva aquí la interacción de la Guardiana.
class_name GuardianCharacter

const PHYSICS_LAYERS = preload("res://scripts/physics_layers.gd") # Comparte las capas físicas del valle.
const GUARDIAN_FRAMES = preload("res://assets/characters/guardian/lpc/guardian_frames.tres") # Conserva las siete animaciones LPC como respaldo visible en el editor.
const MISSION_RESULT_SCRIPT = preload("res://scripts/guardian_mission_result.gd")

@export var perfil_visual: Resource # Permite sustituir la apariencia desde el Inspector o desde el catálogo.

@onready var presentation: Node2D = $Presentacion # Accede al reproductor visual guardado en la escena.
@onready var interaction_area: Area2D = $ZonaDeInteraccion # Accede al sensor de conversación independiente del cuerpo.
@onready var fruit_mission: Node = $MisionFruta # Mantiene la misión propia de la Guardiana dentro de su escena.

func configure_missions(progress_manager: Node) -> void:
	fruit_mission.call("configure", progress_manager)
	$Diario.configurar(progress_manager)

func interact_with_player(player: Node) -> MISSION_RESULT_SCRIPT:
	return fruit_mission.call("interact", player) as MISSION_RESULT_SCRIPT

func resolve_fruit_choice(accept: bool, player: Node) -> MISSION_RESULT_SCRIPT:
	return fruit_mission.call("resolve_choice", accept, player) as MISSION_RESULT_SCRIPT

func has_requested_fruit() -> bool:
	return bool(fruit_mission.call("has_requested_fruit"))

func should_show_delivery_prompt(player: Node) -> bool:
	return bool(fruit_mission.call("should_show_delivery_prompt", player))

func get_mission_item_id() -> String:
	return str(fruit_mission.call("get_item_id"))

func mark_fruit_taken() -> void:
	fruit_mission.call("mark_fruit_taken")

func _ready() -> void: # Prepara estadísticas, colisiones y animación inicial.
	super._ready() # Inicializa las propiedades base editables de la escena.
	collision_layer = 0 # Mantiene neutral a la Guardiana para que no bloquee al jugador.
	collision_mask = PHYSICS_LAYERS.TERRAIN_LAYER # Permite que su cuerpo se apoye solamente en el terreno.
	floor_snap_length = 12.0 # Mantiene su cápsula pegada a pequeñas pendientes del valle.
	var frames: SpriteFrames = GUARDIAN_FRAMES # Conserva las animaciones actuales si aún no hay un reemplazo.
	var offset := Vector2(-48.0, -93.0) # Alinea los píxeles de los pies con la base de la cápsula.
	var visual_scale := Vector2(1.5, 1.5) # Mantiene su tamaño similar al protagonista.
	var faces_right := false # La fila lateral de esta hoja LPC mira originalmente a la izquierda.
	if perfil_visual != null: # Aplica el perfil que también se puede editar desde el Inspector.
		offset = perfil_visual.get("world_offset") # Obtiene el anclaje visual sin desplazar la colisión.
		visual_scale = perfil_visual.get("world_scale") # Obtiene la escala visual sin ampliar el cuerpo físico.
		faces_right = bool(perfil_visual.get("sprite_faces_right")) # Registra la dirección original de la hoja.
		if bool(perfil_visual.call("has_replacement")): # Comprueba si el perfil ya contiene animaciones.
			frames = perfil_visual.get("sprite_frames") as SpriteFrames # Usa el recurso editable de la Guardiana.
	presentation.call("configure", frames, offset, visual_scale, null, Vector2.ZERO, Vector2.ONE, faces_right) # Conecta los sprites al reproductor de la escena.
	play_state("idle", global_position.x + 1.0) # Muestra reposo hasta conocer la posición del jugador.

func _physics_process(delta: float) -> void: # Deja que la cápsula repose sobre las curvas de colisión del valle.
	if not is_on_floor(): # Comprueba si todavía está descendiendo hacia la superficie.
		velocity.y += get_gravity().y * delta # Aplica la misma gravedad que al resto de personajes.
	else: # Comprueba si el suelo ya sostiene a la Guardiana.
		velocity.y = 0.0 # Evita acumular velocidad vertical mientras está quieta.
	move_and_slide() # Ajusta el cuerpo a las colisiones del terreno sin moverlo horizontalmente.

func play_state(state: String, player_x: float) -> void: # Reproduce un estado sin cambiar la neutralidad de la Guardiana.
	var facing := 1 if player_x >= global_position.x else -1 # Mira hacia la posición horizontal del jugador.
	presentation.call("play_state", state, facing, false) # Conserva su aspecto natural incluso tras la corrupción del mundo.

func face_player(player_x: float) -> void: # Actualiza la mirada sin reiniciar el gesto o el diálogo en curso.
	var state := str(presentation.get("current_animation")) # Recupera la animación que ya está mostrando.
	play_state("idle" if state.is_empty() else state, player_x) # Mantiene el estado y cambia únicamente la orientación.

func can_interact_with(body: PhysicsBody2D) -> bool: # Consulta el sensor de diálogo sin usar la cápsula física.
	return visible and interaction_area.overlaps_body(body) # Permite hablar solo si el jugador está dentro del círculo editable.
