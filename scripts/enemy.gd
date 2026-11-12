extends "res://scripts/character_base.gd"  # Hereda vida, daño y velocidad base del personaje común.
class_name PersonajeEnemigo

signal attack_received(victim: PersonajeEnemigo)
signal hit_effect_requested(at: Vector2, miniboss_hit: bool, defeated: bool)
signal combat_defeated(enemy: PersonajeEnemigo, drop_position: Vector2)

const CONTACTO = preload("res://scripts/contacto_combate.gd")
const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const ACTOR_VISUAL_SCRIPT = preload("res://scripts/actor_visual.gd")  # Comparte el reproductor de animaciones con el jugador y NPC.
const LPC_NPC_FRAMES_SCRIPT = preload("res://scripts/lpc_npc_frames.gd")  # Prepara los sprites LPC entregados para los aldeanos.
const PHYSICS_LAYERS = preload("res://scripts/physics_layers.gd")  # Reutiliza las capas declaradas para todo el mundo.
const SAVE_DATABASE = preload("res://scripts/game_save_database.gd")  # Persiste la afinidad propia de cada NPC.
@export var alcance_vision := 650.0  # Ajusta desde el Inspector el alcance de cada instancia.
@export var alcance_vision_vertical := 200.0  # Ajusta por personaje qué diferencia de altura puede perseguir.

var vida_social: Node
var diario: Node
var personalidad: Node
var hostilidad_narrativa := false

var _player: PLAYER_SCRIPT
var _quest_manager: Node

@export var es_minijefe := false  # Identifica al enemigo cuya caída abre la cueva.
@export var es_guardiana := false  # Distingue la forma transformada de la Guardiana de los aldeanos.
@export var es_hostil := false  # Mantiene al NPC neutral hasta que el jugador lo ataque.
@export var id_personaje := ""  # Enlaza esta instancia con su afinidad y diálogo.
@export var perfil_personaje: Resource  # Permite configurar personaje, estadísticas y diálogo desde una ficha .tres.
@export var afinidad_inicial_jugador := "neutral"  # Permite definir desde el Inspector si empieza neutral u hostil.
var affinity_to_player := "neutral"  # Conserva la afinidad actual de esta instancia.
@export var nombre_visible := "Habitante"  # Nombre que aparece en la ayuda de interacción.
@export var perfil_dialogo: Resource  # Enlaza la conversación propia o compartida de este NPC.
@export_group("Recompensas")
@export_range(-1, 12, 1) var minimo_monedas_override := -1  # Usa -1 para heredar el mínimo del componente de recompensas del nivel.
@export_range(-1, 12, 1) var maximo_monedas_override := -1  # Usa -1 para heredar el máximo del componente de recompensas del nivel.
var facing := -1  # Dirección hacia la que mira el enemigo.
var origin_x := 960.0  # Centro de la zona de patrulla.
@export var velocidad_patrulla := 42.0  # Permite ajustar individualmente la patrulla de cada personaje.
var rango_patrulla := 0.0  # Límite opcional recibido del perfil del NPC.
var duracion_pausa_patrulla := 1.0  # Espera recibida del perfil al llegar al límite.
var patrol_paused := false  # Detiene temporalmente a un NPC neutral cerca del jugador o durante un diálogo.
var patrol_wait_time := 0.0
var patrol_time := 0.0  # Reloj que anima el movimiento de patrulla.
var attack_time := 0.0  # Temporizador entre golpes del enemigo.
var defeated := false  # Indica si el enemigo ya fue derrotado.
var collision_shape: CollisionShape2D  # Referencia a la colisión que se desactiva al morir.
var hit_flash := 0.0  # Tiempo restante del destello de impacto.
var status_effect_time := 0.0  # Tiempo restante del estado aplicado por una magia.
var status_speed_factor := 1.0  # Multiplicador temporal de velocidad para estados de ralentización.
var active_status_effect := ""  # Identifica el estado actualmente aplicado al NPC.
@export var perfil_visual: Resource  # Separa la apariencia natural del aldeano, jefe o enemigo especial.
@export var perfil_visual_corrupto: Resource  # Define la hoja alternativa que aparece cuando el valle se corrompe.
var sprite_frames: SpriteFrames  # Conserva la hoja natural resuelta para este personaje.
var corrupted_sprite_frames: SpriteFrames  # Conserva la hoja corrupta independiente de la apariencia natural.
var sprite_offset := Vector2(-48.0, -75.5)  # Mantiene el anclaje temporal hasta cargar el perfil.
var sprite_scale := Vector2(1.5, 1.5)  # Mantiene la escala temporal hasta cargar el perfil.
var corrupted_sprite_offset := Vector2(-48.0, -75.5)  # Conserva el anclaje corrupto hasta cargar su perfil.
var corrupted_sprite_scale := Vector2(1.5, 1.5)  # Conserva la escala corrupta hasta cargar su perfil.
var actor_visual: Node2D  # Conserva el componente de animación separado de la lógica enemiga.
var sprite_visual_active := false  # Indica si el estado actual está dibujado con una animación.

func _enter_tree() -> void:
	add_to_group("personajes_npc")
	if id_personaje.is_empty():
		id_personaje = str(get_path()).trim_prefix("/root/")

func configure_context(player: PLAYER_SCRIPT, quest_manager: Node) -> void:
	_player = player
	_quest_manager = quest_manager
	if is_instance_valid(diario):
		diario.configurar(quest_manager)

func _ready() -> void:  # Registra la patrulla y crea la colisión.
	if perfil_personaje != null:
		_apply_npc_profile()
	hostilidad_narrativa = es_hostil
	super._ready()  # Inicializa vida, recursos, daño y velocidad con sus valores de escena.
	var damage_scaling := get_node_or_null("AjusteDanioPorNivel")  # Recupera el componente visible que contiene la regla por nivel.
	if damage_scaling != null and damage_scaling.has_method("aplicar_a_nivel"):  # Permite que escenas derivadas sustituyan o quiten esta regla.
		danio_ataque = float(damage_scaling.call("aplicar_a_nivel", nivel_personaje, danio_ataque))  # Calcula el daño final sin cambiar el valor base del perfil.
	affinity_to_player = afinidad_inicial_jugador  # Usa la afinidad configurada en el Inspector o perfil del NPC.
	var saved_affinity := SAVE_DATABASE.load_npc_affinity(id_personaje)  # Recupera la relación guardada para este personaje.
	if not es_guardiana and not saved_affinity.is_empty():  # Restaura la afinidad guardada de todos los NPC salvo la Guardiana.
		affinity_to_player = saved_affinity  # Restaura la última afinidad registrada.
		es_hostil = saved_affinity.to_lower() == "hostil"  # Mantiene hostil al aldeano si ya reaccionó antes.
	if es_hostil:  # Comprueba si el personaje se creó hostil por una condición narrativa.
		affinity_to_player = "hostil"  # Sincroniza la afinidad visible con su estado inicial real.
	origin_x = global_position.x  # Guarda la posición inicial como centro de patrulla.
	collision_layer = PHYSICS_LAYERS.HOSTILE_NPC_LAYER if es_hostil else 0  # Hace que solo los hostiles sean detectables como obstáculo para el jugador.
	collision_mask = PHYSICS_LAYERS.HOSTILE_NPC_MASK if es_hostil else PHYSICS_LAYERS.NEUTRAL_NPC_MASK  # Los neutrales solo detectan el suelo y los hostiles también al jugador.
	var fallback_frames: SpriteFrames = null  # Prepara el respaldo geométrico para personajes especiales.
	if not es_guardiana:  # Comprueba si el personaje puede usar el atlas temporal de aldeanos.
		fallback_frames = LPC_NPC_FRAMES_SCRIPT.build()  # Comparte la hoja LPC actual entre aldeanos y jefe.
	if perfil_visual != null:  # Comprueba si el nivel asignó un perfil para este rol.
		sprite_offset = perfil_visual.get("world_offset")  # Carga el anclaje del perfil natural.
		sprite_scale = perfil_visual.get("world_scale")  # Carga la escala del perfil natural.
		sprite_frames = perfil_visual.get("sprite_frames") if bool(perfil_visual.call("has_replacement")) else fallback_frames  # Usa una hoja nueva o el respaldo temporal.
	else:  # Conserva una presentación básica si se crea el enemigo desde otra escena.
		sprite_frames = fallback_frames  # Asigna el atlas temporal solo a aldeanos y jefe.
	if perfil_visual_corrupto != null:  # Comprueba si existe un aspecto distinto para la corrupción.
		corrupted_sprite_offset = perfil_visual_corrupto.get("world_offset")  # Carga el anclaje del aspecto corrupto.
		corrupted_sprite_scale = perfil_visual_corrupto.get("world_scale")  # Carga la escala del aspecto corrupto.
		if bool(perfil_visual_corrupto.call("has_replacement")):  # Evita usar un SpriteFrames vacío o sin animaciones.
			corrupted_sprite_frames = perfil_visual_corrupto.get("sprite_frames")  # Lee la hoja corrupta independiente.
	collision_shape = get_node_or_null("ColisionCuerpo") as CollisionShape2D  # Reutiliza la colisión definida en la escena del NPC.
	if collision_shape == null:  # Conserva compatibilidad con instancias creadas desde código antiguo.
		collision_shape = CollisionShape2D.new()  # Crea la colisión si el actor no procede de npc.tscn.
		var shape := CapsuleShape2D.new()  # Prepara una cápsula para el cuerpo del personaje.
		shape.radius = 18.0  # Ajusta el ancho al sprite visible a escala 1.5.
		shape.height = 75.0  # Iguala la altura con el cuerpo visible del NPC.
		collision_shape.name = "ColisionCuerpo"  # Usa el mismo nombre que la escena reutilizable.
		collision_shape.shape = shape  # Asigna la forma al nodo.
		collision_shape.position.y = -33.5  # Alinea la cápsula con el punto de apoyo visual.
		add_child(collision_shape)  # Añade la colisión al personaje.
	actor_visual = get_node_or_null("Presentacion") as Node2D  # Recupera el componente visual guardado en la escena.
	if actor_visual == null:  # Conserva compatibilidad si falta el componente en una instancia heredada.
		actor_visual = ACTOR_VISUAL_SCRIPT.new() as Node2D  # Crea el componente visual reutilizable.
		actor_visual.name = "Presentacion"  # Identifica el componente en el árbol remoto.
		add_child(actor_visual)  # Añade los sprites sin cambiar la colisión.
	diario = get_node_or_null("Diario")
	if diario != null and perfil_personaje != null:
		diario.configurar(_quest_manager, perfil_personaje.recuerdos_iniciales)
	vida_social = get_node_or_null("VidaSocial")
	if vida_social != null and vida_social.perfil == null and not es_minijefe and not es_guardiana:
		vida_social.perfil = perfil_personaje.perfil_vida_social if perfil_personaje != null else preload("res://data/vida_social/aldeano_curioso.tres")
	personalidad = get_node_or_null("Personalidad")
	if personalidad != null:
		personalidad.configurar(perfil_personaje.perfil_reacciones if perfil_personaje != null else null)
	actor_visual.call("configure", sprite_frames, sprite_offset, sprite_scale, corrupted_sprite_frames, corrupted_sprite_offset, corrupted_sprite_scale)  # Separa las hojas natural y corrupta sin modificar las colisiones.

func _apply_npc_profile() -> void:
	var profile_id := str(perfil_personaje.get("id_personaje"))
	if id_personaje.is_empty():
		id_personaje = profile_id
	nombre_visible = str(perfil_personaje.get("clave_nombre"))
	perfil_dialogo = perfil_personaje.get("perfil_dialogo")
	perfil_visual = perfil_personaje.get("perfil_visual")
	perfil_visual_corrupto = perfil_personaje.get("perfil_visual_corrupto")
	nivel_personaje = int(perfil_personaje.get("nivel_personaje"))
	vida_maxima = float(perfil_personaje.get("vida_maxima"))
	aliento_maximo = float(perfil_personaje.get("aliento_maximo"))
	mana_maximo = float(perfil_personaje.get("mana_maximo"))
	regeneracion_mana = float(perfil_personaje.get("regeneracion_mana"))
	velocidad_movimiento = float(perfil_personaje.get("velocidad_movimiento"))
	danio_ataque = float(perfil_personaje.get("danio_ataque"))
	velocidad_patrulla = float(perfil_personaje.get("velocidad_patrulla"))
	rango_patrulla = float(perfil_personaje.get("rango_patrulla"))
	duracion_pausa_patrulla = float(perfil_personaje.get("duracion_pausa_patrulla"))
	afinidad_inicial_jugador = str(perfil_personaje.get("afinidad_inicial_jugador"))
	agilidad = float(perfil_personaje.get("agilidad"))
	armadura = float(perfil_personaje.get("armadura"))
	es_minijefe = bool(perfil_personaje.get("es_minijefe"))
	es_guardiana = bool(perfil_personaje.get("es_guardiana"))
	scale = perfil_personaje.get("escala_personaje")
	es_hostil = es_hostil or es_guardiana or afinidad_inicial_jugador.to_lower() == "hostil"

func _physics_process(delta: float) -> void:  # Mueve al enemigo y aplica sus ataques.
	if defeated:  # Comprueba si ya fue derrotado.
		return  # Evita que un enemigo derrotado siga actuando.
	patrol_time += delta  # Avanza el reloj de patrulla.
	attack_time = maxf(0.0, attack_time - delta)  # Reduce la espera entre ataques.
	hit_flash = maxf(0.0, hit_flash - delta)  # Reduce el destello de impacto.
	status_effect_time = maxf(0.0, status_effect_time - delta)  # Reduce el tiempo restante del estado actual.
	if status_effect_time <= 0.0:  # Comprueba si el estado temporal ya terminó.
		status_speed_factor = 1.0  # Restaura la velocidad normal del enemigo.
		active_status_effect = ""  # Limpia el identificador del estado terminado.
	if not is_on_floor():  # Comprueba si está en el aire.
		velocity.y += get_gravity().y * delta  # Aplica la gravedad.
	var player: Node2D = _player if is_instance_valid(_player) else null  # Usa la referencia inyectada por el componente de combate.
	var dx := player.global_position.x - global_position.x if player else 9999.0  # Calcula la distancia horizontal al jugador.
	var dy := player.global_position.y - global_position.y if player else 9999.0  # Calcula la diferencia vertical entre ambos personajes.
	var speed := 0.0  # Inicializa la velocidad horizontal.
	if es_hostil and absf(dx) < alcance_vision and absf(dy) < alcance_vision_vertical:  # Persigue si fue atacado o presenció una agresión dentro de su visión.
		facing = 1 if dx >= 0.0 else -1  # Mira hacia el jugador sin colapsar el dibujo cuando ambos están alineados.
		if absf(dx) > 47.0:  # Se acerca si todavía está lejos para golpear.
			speed = velocidad_movimiento * facing if personalidad == null or personalidad.persecucion_segura(float(facing)) else 0.0  # Usa la velocidad de persecución definida para este personaje.
		if absf(dx) < 48.0 and absf(dy) < 70.0 and attack_time <= 0.0 and is_instance_valid(player) and not player.dead and CONTACTO.linea_libre(self, player):  # Golpea solo dentro de su alcance horizontal y vertical.
			attack_time = 1.05  # Programa el siguiente golpe.
			if player:  # Comprueba que todavía exista el jugador.
				player.take_hit(float(danio_ataque), agilidad)  # Aplica el daño del enemigo y deja que Nahui compare armadura y agilidad.
	else:  # Patrulla sin atacar mientras el jugador no haya iniciado el combate.
		if patrol_paused:
			speed = 0.0
		elif not es_hostil and vida_social != null and vida_social.perfil != null and vida_social.perfil.activo:
			speed = vida_social.obtener_velocidad(delta)
		elif rango_patrulla > 0.0:
			patrol_wait_time = maxf(0.0, patrol_wait_time - delta)
			if patrol_wait_time <= 0.0:
				if facing < 0 and global_position.x <= origin_x - rango_patrulla:
					facing = 1
					patrol_wait_time = duracion_pausa_patrulla
				elif facing > 0 and global_position.x >= origin_x + rango_patrulla:
					facing = -1
					patrol_wait_time = duracion_pausa_patrulla
			speed = velocidad_patrulla * float(facing) if patrol_wait_time <= 0.0 else 0.0
		else:
			var patrol := sin(patrol_time * 1.05)  # Conserva la patrulla oscilatoria de los NPC existentes.
			speed = velocidad_patrulla * patrol
			if absf(speed) > 1.0:
				facing = int(signf(speed))
	velocity.x = speed * status_speed_factor  # Aplica la velocidad normal o la que indique el estado activo.
	move_and_slide()  # Mueve el cuerpo y resuelve las colisiones.
	var had_sprite_visual := sprite_visual_active  # Guarda si el fotograma anterior usó sprites.
	_update_actor_visual()  # Sincroniza la animación con la patrulla, el ataque y los estados.
	if not sprite_visual_active or had_sprite_visual != sprite_visual_active:  # Redibuja figuras geométricas o limpia su último fotograma al activar sprites.
		queue_redraw()  # Refresca el respaldo y evita que quede una silueta duplicada.

func _update_actor_visual() -> void:  # Elige la animación disponible y mantiene las primitivas como respaldo.
	if not is_instance_valid(actor_visual):  # Comprueba que el componente se haya creado.
		return  # Espera a que termine la preparación del enemigo.
	var state := "idle"  # Usa reposo como animación predeterminada.
	if hit_flash > 0.0:  # Comprueba si el enemigo recibió daño.
		state = "hurt"  # Solicita la reacción al impacto.
	elif attack_time > 0.72:  # Comprueba si comenzó el gesto de ataque.
		state = "attack"  # Solicita la animación de ataque.
	elif absf(velocity.x) > 5.0:  # Comprueba si patrulla o persigue al jugador.
		state = "walk"  # Solicita el ciclo de caminata.
	var world_is_corrupted := _is_world_corrupted()  # Consulta el estado narrativo sin depender del nodo raíz del nivel.
	sprite_visual_active = bool(actor_visual.call("play_state", state, facing, world_is_corrupted))  # Prioriza la variante corrompida y usa la natural como respaldo.
	var tint := Color("#fff0d6") if hit_flash > 0.0 else Color.WHITE  # Mantiene visible el destello de impacto con sprites.
	if active_status_effect == "ralentizar":  # Comprueba si está ralentizado por un estado de magia.
		tint = tint.lerp(Color("#63c9e8"), 0.42)  # Conserva la señal visual azul del efecto de agua.
	actor_visual.call("set_feedback", true, tint)  # Aplica el tono de estado al sprite.

func _is_world_corrupted() -> bool:
	return is_instance_valid(_quest_manager) and bool(_quest_manager.call("has_flag", "world_corrupted"))

func set_patrol_paused(paused: bool) -> void:
	patrol_paused = paused
	if paused and is_instance_valid(vida_social):
		vida_social.cancelar()
	if paused:
		velocity.x = 0.0

func set_hostile(value: bool, guardar: bool = true) -> void:  # Activa o desactiva la colisión física asociada al estado hostil.
	if value and is_instance_valid(vida_social):
		vida_social.cancelar()
	es_hostil = value  # Guarda el estado para la lógica de persecución y diálogo.
	affinity_to_player = "hostil" if value else "neutral"  # Refleja en el estado actual si el NPC ya se enfrenta al jugador.
	if guardar and is_inside_tree() and not es_guardiana:  # Persiste solo los cambios de aldeanos colocados en el nivel.
		SAVE_DATABASE.save_npc_affinity(id_personaje, affinity_to_player)  # Conserva la relación en el guardado unificado del jugador.
	set_deferred("collision_layer", PHYSICS_LAYERS.HOSTILE_NPC_LAYER if value else 0)  # Cambia la capa al terminar la consulta física actual.
	set_deferred("collision_mask", PHYSICS_LAYERS.HOSTILE_NPC_MASK if value else PHYSICS_LAYERS.NEUTRAL_NPC_MASK)  # Activa el contacto mutuo con el jugador solo durante el combate.

func take_hit(amount: float) -> void:  # Resta vida y resuelve la derrota del enemigo.
	if defeated:  # Comprueba si el enemigo ya fue derrotado.
		return  # Evita contar impactos repetidos.
	attack_received.emit(self)  # Informa al componente de combate antes de que cambie la hostilidad.
	if is_instance_valid(personalidad):
		personalidad.recibir_golpe()
	else:
		set_hostile(true)
	apply_health_damage(float(amount))  # Usa la operación común de la clase base para descontar vida.
	hit_flash = 0.18  # Activa el destello de impacto.
	var is_defeated_now := health <= 0  # Guarda si este impacto acaba de derrotar al enemigo.
	hit_effect_requested.emit(global_position, es_minijefe, is_defeated_now)  # Solicita la respuesta visual sin acoplarse al nivel.
	if health <= 0:  # Comprueba si ya no queda vida.
		defeated = true  # Marca al enemigo como derrotado.
		collision_shape.set_deferred("disabled", true)  # Desactiva la colisión al terminar el paso físico.
		visible = false  # Oculta al enemigo derrotado.
		combat_defeated.emit(self, global_position)  # Deja que el componente de recompensas gestione el botín y la progresión.
	queue_redraw()  # Actualiza el dibujo después del impacto.

func apply_status_effect(effect_id: String, duration: float, magnitude: float) -> void:  # Aplica el estado de magia con los parámetros de la habilidad.
	if defeated or duration <= 0.0:  # Evita aplicar estados a NPC derrotados o con duración nula.
		return  # Termina si el estado no debe tener efecto.
	match effect_id:  # Selecciona el comportamiento que corresponde al estado solicitado.
		"ralentizar":  # Reduce la velocidad del NPC durante un tiempo limitado.
			status_effect_time = maxf(status_effect_time, duration)  # Conserva el mayor tiempo de ralentización recibido.
			status_speed_factor = minf(status_speed_factor, clampf(magnitude, 0.1, 1.0))  # Conserva el factor más fuerte sin permitir velocidad cero.
			active_status_effect = effect_id  # Registra el estado que debe mostrarse y actualizarse.
			queue_redraw()  # Actualiza el tinte visual que indica el estado activo.
		_:  # Atiende identificadores de estado que todavía no tienen comportamiento implementado.
			push_warning("Estado de magia no implementado: %s" % effect_id)  # Informa del tipo nuevo sin romper el combate.

func _draw() -> void:  # Dibuja un NPC humanoide con la misma silueta y paleta base del protagonista.
	if sprite_visual_active:  # Comprueba si el estado actual tiene un sprite compatible.
		return  # Evita que el dibujo geométrico se superponga a la animación.
	if defeated:  # Comprueba si el enemigo ya cayó.
		return  # Evita dibujar al enemigo derrotado.
	var corrupted := _is_world_corrupted()  # Consulta el estado narrativo sin depender del nodo raíz del nivel.
	var cloak_color := Color("#392d47") if corrupted else Color("#18534b")  # Colorea la capa igual que la del jugador o con tonos de corrupción.
	var tunic_color := Color("#713d68") if corrupted else Color("#258879")  # Mantiene la túnica turquesa del protagonista en estado natural.
	var hair_color := Color("#211b2b") if corrupted else Color("#202b27")  # Usa cabello oscuro para conservar el parecido de familia.
	var skin_color := Color("#bd805a")  # Conserva el tono cálido de piel del protagonista.
	var accent_color := Color("#df9a55") if corrupted else Color("#e5b75e")  # Diferencia los adornos corrompidos de los dorados naturales.
	var eye_color := Color("#f05d91") if corrupted else Color("#b5e78a")  # Cambia los ojos al magenta solo tras la corrupción.
	if active_status_effect == "ralentizar":  # Comprueba si el enemigo está afectado por una ralentización.
		cloak_color = cloak_color.lerp(Color("#63c9e8"), 0.48)  # Añade un tono azulado para señalar la ralentización.
		tunic_color = tunic_color.lerp(Color("#6bd9e8"), 0.32)  # Tiñe también la ropa con el efecto del agua.
	if hit_flash > 0.0:  # Comprueba si recibió un golpe hace poco.
		cloak_color = Color("#fff0d6")  # Aclara la ropa durante el impacto.
		tunic_color = Color("#fff0d6")  # Aclara la túnica durante el impacto.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))  # Orienta las figuras según la dirección.
	var leg_swing := sin(patrol_time * 9.0) * 6.0 if absf(velocity.x) > 5.0 else 0.0  # Anima las piernas mientras patrulla o persigue.
	draw_circle(Vector2(0, -1), 18.0, Color(0.06, 0.10, 0.09, 0.30))  # Dibuja una sombra para apoyar visualmente al NPC en el terreno.
	draw_line(Vector2(-8, -13), Vector2(-10 - leg_swing, -2), skin_color.darkened(0.14), 8.0)  # Dibuja la pierna trasera con movimiento.
	draw_line(Vector2(8, -13), Vector2(10 + leg_swing, -2), skin_color, 8.0)  # Dibuja la pierna delantera con movimiento.
	draw_line(Vector2(-10 - leg_swing, -2), Vector2(-3 - leg_swing, -2), Color("#554237"), 5.0)  # Añade la bota trasera.
	draw_line(Vector2(10 + leg_swing, -2), Vector2(17 + leg_swing, -2), Color("#554237"), 5.0)  # Añade la bota delantera.
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -12), Vector2(-24, -39), Vector2(-15, -59), Vector2(8, -56), Vector2(22, -35), Vector2(15, -10)]), cloak_color)  # Dibuja la capa amplia como la del protagonista.
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -12), Vector2(-12, -42), Vector2(10, -45), Vector2(14, -10)]), tunic_color)  # Dibuja la túnica del NPC.
	draw_line(Vector2(-9, -37), Vector2(6, -34), accent_color, 4.0)  # Añade el ribete del pecho.
	draw_line(Vector2(2, -46), Vector2(7, -29), accent_color, 4.0)  # Dibuja la franja dorada de la ropa.
	draw_circle(Vector2(7, -47), 5.0, Color("#5de0c2") if not corrupted else eye_color)  # Coloca el talismán turquesa que lo emparenta visualmente con el jugador.
	draw_line(Vector2(12, -39), Vector2(25, -24), skin_color, 6.0)  # Dibuja el brazo adelantado.
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -47), Vector2(-10, -66), Vector2(3, -78), Vector2(16, -67), Vector2(14, -47)]), skin_color)  # Dibuja la cabeza de proporciones humanas.
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -65), Vector2(-9, -78), Vector2(5, -81), Vector2(18, -69), Vector2(10, -66), Vector2(0, -72), Vector2(-8, -62)]), hair_color)  # Dibuja el cabello oscuro del protagonista.
	draw_circle(Vector2(12, -56), 2.5, eye_color)  # Dibuja el ojo visible del NPC.
	if es_minijefe:  # Comprueba si la figura corresponde al MiniJefe.
		draw_colored_polygon(PackedVector2Array([Vector2(-16, -68), Vector2(-22, -84), Vector2(-10, -78), Vector2(-3, -92), Vector2(4, -79), Vector2(18, -87), Vector2(16, -67)]), accent_color)  # Añade una corona de hojas y metal al humanoide más grande.
		draw_line(Vector2(-19, -37), Vector2(-25, -20), accent_color, 5.0)  # Añade una hombrera ornamental al MiniJefe.
		draw_line(Vector2(17, -37), Vector2(23, -20), accent_color, 5.0)  # Completa el manto distintivo del MiniJefe.
	if es_guardiana:  # Comprueba si esta figura es la Guardiana transformada.
		draw_colored_polygon(PackedVector2Array([Vector2(-17, -63), Vector2(-33, -80), Vector2(-23, -77), Vector2(-16, -96), Vector2(-8, -79), Vector2(2, -101), Vector2(7, -78), Vector2(21, -88), Vector2(15, -64)]), Color("#a64491"))  # Dibuja su tocado de plumas violetas para evitar que parezca caída.
		draw_line(Vector2(-15, -15), Vector2(-28, 2), Color("#8d3f82"), 8.0)  # Extiende una pluma larga desde su manto.
		draw_line(Vector2(9, -15), Vector2(27, 1), Color("#b44c9d"), 8.0)  # Completa la silueta de la capa corrompida.
	if attack_time > 0.72:  # Muestra la garra al iniciar un ataque.
		draw_line(Vector2(21, -31), Vector2(34, -23), skin_color, 6.0)  # Extiende el brazo durante el golpe.
		draw_line(Vector2(33, -23), Vector2(51, -47), accent_color, 4.0)  # Dibuja una hoja corta con el mismo acabado artesanal del equipo del jugador.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)  # Restaura la transformación de dibujo.

func puede_socializar() -> bool:
	return not defeated and not es_hostil and not es_minijefe and not es_guardiana and not patrol_paused and is_visible_in_tree() and can_process() and not is_queued_for_deletion() and not _is_world_corrupted()

func rol_social() -> String:
	return str(perfil_personaje.id_personaje) if perfil_personaje != null else id_personaje

func consultar_bandera_social(bandera: String) -> bool:
	return is_instance_valid(_quest_manager) and bool(_quest_manager.has_flag(bandera))

func conoce_hecho_social(hecho: String) -> bool:
	return is_instance_valid(diario) and diario.conoce(hecho)

func recordar_hecho(hecho: String, tipo: String, fuente: String) -> void:
	if is_instance_valid(diario):
		diario.registrar(hecho, tipo, fuente)

func agresor_conocido_cercano(distancia: float) -> Node2D:
	if is_instance_valid(personalidad) and personalidad.debe_apartarse() and is_instance_valid(_player) and not _player.dead and global_position.distance_to(_player.global_position) <= distancia:
		return _player
	return null

func obtener_jugador_contexto() -> Node2D:
	return _player

func obtener_gestor_contexto() -> Node:
	return _quest_manager

func puede_ofrecer_compensacion() -> bool:
	return is_instance_valid(personalidad) and personalidad.puede_reconciliar()
