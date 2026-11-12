extends "res://scripts/character_base.gd"  # Hereda vida, velocidad base y daño como cualquier otro personaje.
class_name PlayerCharacter

@onready var curacion: Node = $Curacion
@onready var recuperacion_mana: Node = $RecuperacionMana

@onready var maquina_estados: Node = $Estados

signal reconciliacion_solicitada(npc: Node)
signal murio
signal gold_changed(total: int)
signal resources_changed
signal hud_state_changed
signal spell_loadout_changed

const CONTACTO = preload("res://scripts/contacto_combate.gd")
const CALCULO_COMBATE = preload("res://scripts/calculo_combate.gd")

const ACTOR_VISUAL_SCRIPT = preload("res://scripts/actor_visual.gd")  # Reutiliza el mismo componente de animación en los actores.
const LPC_PLAYER_FRAMES_SCRIPT = preload("res://scripts/lpc_player_frames.gd")  # Carga las animaciones preparadas desde los recursos LPC.
const PHYSICS_LAYERS = preload("res://scripts/physics_layers.gd")  # Comparte las capas de colisión entre el jugador y los NPC.
const SAVE_DATABASE = preload("res://scripts/game_save_database.gd")  # Guarda el estado persistente del jugador.
const WATER_STREAM_DURATION := 0.72  # Mantiene el chorro visible el tiempo suficiente para leer su recorrido y salpicadura.
const WATER_STREAM_RANGE := 330.0  # Mantiene el alcance visual y el alcance de impacto alineados.

@export_group("Combate y magia")
@export var danio_espiritual := 15
@export var costo_mana_espiritu := 10.0
@export var danio_agua := 1
@export var costo_mana_agua := 15.0
@export var ralentizacion_agua := 0.45
@export var duracion_ralentizacion_agua := 3.0

@export_group("Movimiento")
@export_range(1.0, 3.0, 0.05) var multiplicador_velocidad_correr := 1.6

var _combat_rewards: Node
var _combat_effects: Node
var _valley_interaction: Node

var gold := 0  # Guarda el dinero total del personaje, sumando las denominaciones recogidas.
var sword_xp := 0  # Acumula experiencia obtenida con la espada.
var spirit_xp := 0  # Acumula experiencia obtenida con magia.
var facing := 1  # Indica si el personaje mira a la derecha o a la izquierda.
var direccion_camara_anterior := 1 # Conserva la última dirección usada para activar el retardo.
var retardo_cambio_camara := 0.0 # Espera antes de mover la cámara después de girar.
var attack_time := 0.0  # Controla cuánto dura el efecto visual del ataque.
var attack_cooldown := 0.0  # Impide repetir ataques demasiado rápido.
var magic_time := 0.0  # Controla cuánto dura el efecto visual de la magia.
var magic_cooldown := 0.0  # Impide repetir magia demasiado rápido.
var active_magic_spell := ""  # Conserva el hechizo que originó el efecto visual activo.
var invulnerability := 0.0  # Controla el tiempo de invulnerabilidad tras recibir daño.
var debug_invincible := false  # Permite que el panel de depuración desactive el daño entrante.
var dead := false  # Indica si el protagonista ha perdido toda su vida.
var damaged_flash := 0.0  # Controla el destello visual al recibir daño.
var landing_time := 0.0  # Controla el pequeño efecto al aterrizar.
var water_stream_time := 0.0  # Controla cuánto dura el chorro visual de agua.
var progress_save_timer := 0.0  # Programa guardados periódicos de los recursos del jugador.
@onready var inventory_component: InventoryComponent = get_node_or_null("Inventario") as InventoryComponent
@onready var equipment_component: EquipmentComponent = get_node_or_null("Equipo") as EquipmentComponent
@onready var camara_seguimiento: Camera2D = $Camera2D # Reutiliza la cámara que acompaña al jugador.
var _scene_base_stats: Dictionary = {}
var equipment_defense := 0.0
var inventory: Array[Dictionary]:
	get:
		if is_instance_valid(inventory_component):
			return inventory_component.get_inventory_entries()
		return []
var top_down_mode := false  # Activa el movimiento cenital mientras se explora el Templo del Agua.
var temple_context: Node
var root_blessing_unlocked := false
var root_grip_remaining := 1.8
var water_magic_unlocked := false  # Registra si el jugador ya obtuvo la magia elemental del agua.
var known_spells: Array[String] = ["espiritu"]  # Guarda los hechizos que el jugador puede equipar.
var magic_loadout: Array[String] = ["espiritu", "", "", ""]  # Asigna un hechizo a cada una de las teclas 1, 2, 3 y 4.
var selected_magic_slot := 0  # Guarda cuál de las cuatro ranuras está seleccionada.
@export var perfil_visual: Resource  # Permite sustituir toda la apariencia del jugador desde un recurso de perfil.
@export var sprite_offset := Vector2(-48.0, -75.5)  # Baja el dibujo un poco más hasta la superficie visible del terreno.
@export var top_down_sprite_offset := Vector2(-32.0, -32.0)  # Centra el sprite en la colisión al entrar en el templo cenital.
@export var sprite_scale := Vector2(1.5, 1.5)  # Aumenta la lectura del personaje sin ampliar la cápsula física.
@export var top_down_sprite_scale := Vector2.ONE  # Mantiene la escala nativa de la hoja dentro del templo.
@export_group("Aspecto según equipo")
@export var apariencias_equipo: Array[Resource] = []
var sprite_frames: SpriteFrames  # Conserva la hoja resuelta desde el perfil o el respaldo temporal.
var actor_visual: Node2D  # Conserva el reproductor visual separado de las físicas del personaje.
var sprite_visual_active := false  # Indica si el estado actual usa un sprite en vez de las primitivas.
var body_collider: CollisionShape2D  # Conserva la colisión para evitar buscarla en cada fotograma.
var valley_collider_position := Vector2.ZERO  # Conserva la posición de la cápsula definida en la escena para el nivel lateral.
var plataforma_ignorada: StaticBody2D

func configure_gameplay_services(rewards: Node, effects: Node, interactions: Node) -> void:
	_combat_rewards = rewards
	_combat_effects = effects
	_valley_interaction = interactions  # Guarda el coordinador de interacciones para mostrar avisos contextuales.

func _ready() -> void:  # Prepara la colisión física del protagonista.
	curacion.uso_rechazado.connect(_avisar_curacion)
	recuperacion_mana.uso_rechazado.connect(_avisar_curacion)
	super._ready()  # Inicializa los valores base definidos en la escena de Nahui.
	_scene_base_stats = {"max_health": vida_maxima, "max_stamina": aliento_maximo, "max_mana": mana_maximo, "movement_speed": velocidad_movimiento, "attack_damage": danio_ataque, "strength": fuerza, "agility": agilidad, "spirit_power": poder_espiritual, "armor": armadura}
	var saved_state := SAVE_DATABASE.load_player_state()  # Recupera los valores actuales que guardó la partida.
	health = clampf(float(saved_state.get("health", vida_maxima)), 0.0, vida_maxima)  # Carga la vida sin superar el límite actualizado.
	if is_zero_approx(health):  # Evita que un guardado hecho al morir bloquee el reinicio del nivel.
		health = vida_maxima  # Restaura al protagonista con la vida base al volver a cargar después de caer.
	stamina = clampf(float(saved_state.get("stamina", aliento_maximo)), 0.0, aliento_maximo)  # Carga el aliento sin superar el límite actualizado.
	mana = clampf(float(saved_state.get("mana", mana_maximo)), 0.0, mana_maximo)  # Carga el maná sin superar el límite actualizado.
	gold = maxi(0, int(saved_state.get("gold", 0)))  # Recupera el dinero persistente sin aceptar saldos negativos.
	sword_xp = maxi(0, int(saved_state.get("sword_xp", 0)))
	spirit_xp = maxi(0, int(saved_state.get("spirit_xp", 0)))
	nivel_personaje = maxi(1, int(saved_state.get("nivel_personaje", nivel_personaje)))
	water_magic_unlocked = bool(saved_state.get("water_magic_unlocked", false))
	root_blessing_unlocked = bool(SAVE_DATABASE.load_progress("templo_cinco_ecos").get("bendicion", false))
	if saved_state.get("known_spells") is Array:
		known_spells.assign(saved_state.known_spells)
	if saved_state.get("magic_loadout") is Array and saved_state.magic_loadout.size() == magic_loadout.size():
		magic_loadout.assign(saved_state.magic_loadout)
	selected_magic_slot = clampi(int(saved_state.get("selected_magic_slot", 0)), 0, magic_loadout.size() - 1)
	if is_instance_valid(equipment_component):
		equipment_component.bind_inventory(inventory_component)
		if not equipment_component.changed.is_connected(apply_equipment_bonuses):
			equipment_component.changed.connect(apply_equipment_bonuses)
	collision_layer = PHYSICS_LAYERS.PLAYER_LAYER  # Separa al jugador del terreno para que los NPC neutrales puedan ignorarlo.
	collision_mask = PHYSICS_LAYERS.PLAYER_WORLD_MASK  # Permite chocar con el terreno y con NPC hostiles.
	if perfil_visual != null:  # Comprueba si el nivel asignó un perfil de presentación al jugador.
		sprite_offset = perfil_visual.get("world_offset")  # Toma del perfil el anclaje lateral del sprite.
		sprite_scale = perfil_visual.get("world_scale")  # Toma del perfil el tamaño visual del personaje.
		top_down_sprite_offset = perfil_visual.get("top_down_offset")  # Toma del perfil el anclaje cenital.
		top_down_sprite_scale = perfil_visual.get("top_down_scale")  # Toma del perfil la escala cenital.
		if bool(perfil_visual.call("has_replacement")):  # Prefiere la hoja nueva cuando el perfil ya tiene animaciones asignadas.
			sprite_frames = (perfil_visual.get("sprite_frames") as SpriteFrames).duplicate(true) as SpriteFrames  # Duplica la hoja para añadir el conjuro sin modificar el perfil guardado.
			_append_spellcast_animation(sprite_frames)  # Añade el movimiento mágico LPC ya disponible si esta hoja no lo incluye.
		else:  # Mantiene el aspecto temporal hasta preparar el reemplazo definitivo.
			sprite_frames = LPC_PLAYER_FRAMES_SCRIPT.build()  # Carga el conjunto LPC actual como respaldo provisional.
	else:  # Conserva un respaldo si el personaje se instancia fuera del nivel principal.
		sprite_frames = LPC_PLAYER_FRAMES_SCRIPT.build()  # Carga el conjunto temporal configurado para el protagonista.
	var collider := get_node_or_null("ColisionCuerpo") as CollisionShape2D  # Reutiliza la colisión editable de la escena del protagonista.
	if collider == null:  # Mantiene compatible la creación del jugador desde código antiguo.
		collider = CollisionShape2D.new()  # Crea una colisión si no se definió en la escena.
		collider.name = "ColisionCuerpo"  # Usa el mismo nombre que la forma de la escena independiente.
		var capsule := CapsuleShape2D.new()  # Crea una cápsula de respaldo para el personaje.
		capsule.radius = 18.0  # Ajusta el ancho inicial a la silueta del sprite.
		capsule.height = 75.0  # Ajusta la altura inicial a la silueta del sprite.
		collider.shape = capsule  # Asigna la cápsula de respaldo al nodo físico.
		collider.position.y = -33.5  # Alinea la cápsula inicial con los pies del sprite.
		add_child(collider)  # Incorpora al cuerpo la colisión de respaldo.
	elif collider.shape == null:  # Repara una escena editada que tenga una forma vacía.
		var capsule := CapsuleShape2D.new()  # Crea una cápsula para sustituir la forma ausente.
		capsule.radius = 18.0  # Ajusta el ancho inicial a la silueta del sprite.
		capsule.height = 75.0  # Ajusta la altura inicial a la silueta del sprite.
		collider.shape = capsule  # Asigna la forma de respaldo sin mover el nodo de escena.
	floor_max_angle = deg_to_rad(78.0)  # Permite caminar por las pendientes pronunciadas dibujadas en el nivel.
	floor_snap_length = 24.0  # Mantiene los pies pegados al perfil al avanzar por una pendiente.
	body_collider = collider  # Guarda la colisión editable para reutilizarla durante el movimiento.
	valley_collider_position = collider.position  # Toma la posición lateral desde nahui.tscn para no reemplazar el ajuste del editor.
	actor_visual = get_node_or_null("Presentacion") as Node2D  # Reutiliza la presentación que también se puede ver en la escena del editor.
	if actor_visual == null:  # Conserva compatibilidad si el jugador se instancia sin su escena independiente.
		actor_visual = ACTOR_VISUAL_SCRIPT.new() as Node2D  # Crea la presentación visual para instancias construidas desde código.
		actor_visual.name = "Presentacion"  # Identifica el componente de sprites en el árbol remoto.
		add_child(actor_visual)  # Añade la presentación como hija del cuerpo físico.
	var sprite_faces_right := bool(perfil_visual.get("sprite_faces_right")) if perfil_visual != null and bool(perfil_visual.call("has_replacement")) else false  # Lee la orientación nueva; el respaldo LPC conserva su orientación original.
	actor_visual.call("configure", sprite_frames, sprite_offset, sprite_scale, null, Vector2.ZERO, Vector2.ONE, sprite_faces_right)  # Configura animaciones, orientación y escala sin alterar la colisión.
	apply_equipment_bonuses()
	queue_redraw()  # Solicita dibujar la figura geométrica del personaje.

func apply_equipment_bonuses() -> void:
	if not is_instance_valid(equipment_component):
		return
	var bonuses: Dictionary = equipment_component.get_bonuses()
	vida_maxima = float(_scene_base_stats.get("max_health", vida_maxima)) + float(bonuses.get("max_health", 0.0))
	aliento_maximo = float(_scene_base_stats.get("max_stamina", aliento_maximo)) + float(bonuses.get("max_stamina", 0.0))
	mana_maximo = float(_scene_base_stats.get("max_mana", mana_maximo)) + float(bonuses.get("max_mana", 0.0))
	velocidad_movimiento = float(_scene_base_stats.get("movement_speed", velocidad_movimiento))
	fuerza = float(_scene_base_stats.get("strength", fuerza)) + float(bonuses.get("strength", 0.0))
	agilidad = float(_scene_base_stats.get("agility", agilidad)) + float(bonuses.get("agility", 0.0))
	poder_espiritual = float(_scene_base_stats.get("spirit_power", poder_espiritual)) + float(bonuses.get("spirit_power", 0.0))
	equipment_defense = float(bonuses.get("defense", 0.0))
	armadura = float(_scene_base_stats.get("armor", armadura)) + equipment_defense
	danio_ataque = float(_scene_base_stats.get("attack_damage", 0.0)) + _current_weapon_attack_damage()
	health = clampf(health, 0.0, vida_maxima)
	stamina = clampf(stamina, 0.0, aliento_maximo)
	mana = clampf(mana, 0.0, mana_maximo)
	var equipped_items: Dictionary = equipment_component.get_equipped_items()
	var appearance_layers: Dictionary = {}
	for slot in equipped_items:
		var item_id := str(equipment_component.get_equipped_item(str(slot)))
		if item_id.is_empty():
			continue
		var definition := equipment_component.obtener_definicion_equipada(str(slot))
		var frames := definition.get("appearance_frames") as SpriteFrames
		if frames != null:
			appearance_layers[str(slot)] = frames
	if is_instance_valid(actor_visual) and actor_visual.has_method("set_equipment_layers"):
		actor_visual.call("set_equipment_layers", appearance_layers)
	var animation_overrides: Dictionary = {}
	var best_scores: Dictionary = {}
	for appearance in apariencias_equipo:
		if appearance == null or not appearance.has_method("matches_equipment") or not bool(appearance.call("matches_equipment", equipped_items)):
			continue
		var variant_frames := appearance.get("sprite_frames") as SpriteFrames
		if variant_frames == null:
			continue
		var score: int = int(appearance.call("specificity"))
		for animation_name in variant_frames.get_animation_names():
			if variant_frames.get_frame_count(animation_name) <= 0 or score <= int(best_scores.get(animation_name, -1)):
				continue
			best_scores[animation_name] = score
			animation_overrides[animation_name] = {"frames": variant_frames, "offset": appearance.get("visual_offset"), "scale": appearance.get("visual_scale"), "covered_slots": appearance.call("covered_slots")}
	if is_instance_valid(actor_visual) and actor_visual.has_method("set_equipment_animation_overrides"):
		actor_visual.call("set_equipment_animation_overrides", animation_overrides)
	resources_changed.emit()

func _append_spellcast_animation(frames: SpriteFrames) -> void:  # Incorpora el conjuro existente al perfil nuevo sin gastar créditos externos.
	if frames == null or frames.has_animation("cast"):  # Evita duplicar el estado si el perfil ya trae lanzamiento mágico.
		return  # Conserva la animación de conjuro propia cuando ya existe.
	var lpc_frames: SpriteFrames = LPC_PLAYER_FRAMES_SCRIPT.build()  # Recupera las animaciones LPC incluidas en el proyecto.
	if not lpc_frames.has_animation("cast"):  # Comprueba que la hoja de respaldo tenga el estado de magia.
		return  # Deja el respaldo habitual si el recurso LPC no está disponible.
	frames.add_animation("cast")  # Registra el estado que selecciona el jugador al lanzar un hechizo.
	for frame_index in range(lpc_frames.get_frame_count("cast")):  # Recorre todos los cuadros de la secuencia de conjuro disponible.
		var source_texture: Texture2D = lpc_frames.get_frame_texture("cast", frame_index)  # Obtiene el cuadro LPC de la animación mágica.
		if source_texture == null:  # Ignora cuadros vacíos para no introducir texturas inválidas.
			continue  # Pasa al siguiente cuadro de la secuencia.
		var source_image := source_texture.get_image()  # Lee los píxeles del cuadro para ajustarlo al atlas del jugador.
		if source_image == null or source_image.is_empty():  # Comprueba que Godot haya podido acceder a la imagen.
			continue  # Evita crear un cuadro transparente por un recurso inaccesible.
		var cast_image := Image.create(72, 72, false, Image.FORMAT_RGBA8)  # Crea una celda transparente del mismo tamaño que las hojas SpriteCook.
		cast_image.fill(Color.TRANSPARENT)  # Mantiene transparente el margen alrededor del personaje.
		var copy_size := Vector2i(mini(source_image.get_width(), 64), mini(source_image.get_height(), 64))  # Limita la copia al tamaño nativo del cuadro LPC.
		cast_image.blit_rect(source_image, Rect2i(Vector2i.ZERO, copy_size), Vector2i(4, 5))  # Centra el conjuro y alinea sus pies con los otros estados.
		frames.add_frame("cast", ImageTexture.create_from_image(cast_image))  # Agrega el cuadro convertido a la animación activa de Nahui.
	frames.set_animation_speed("cast", 12.0)  # Ajusta la secuencia para que el gesto mágico se lea con claridad.
	frames.set_animation_loop("cast", false)  # Reproduce el lanzamiento una vez por cada hechizo.

func _physics_process(delta: float) -> void:  # Actualiza controles, físicas y temporizadores.
	if dead:  # Comprueba si el jugador ya fue derrotado.
		_update_actor_visual()  # Mantiene visible la animación de caída con el movimiento detenido.
		return  # Evita procesar controles mientras el personaje está derrotado.
	attack_time = maxf(0.0, attack_time - delta)  # Reduce el tiempo visual del ataque.
	attack_cooldown = maxf(0.0, attack_cooldown - delta)  # Reduce la espera entre ataques.
	magic_time = maxf(0.0, magic_time - delta)  # Reduce el tiempo visual de la magia.
	if magic_time > 0.0:  # Comprueba si el lanzamiento todavía requiere efectos dibujados.
		queue_redraw()  # Anima el pulso elemental en cada fotograma mientras dura el conjuro.
	magic_cooldown = maxf(0.0, magic_cooldown - delta)  # Reduce la espera entre hechizos.
	invulnerability = maxf(0.0, invulnerability - delta)  # Reduce el tiempo de invulnerabilidad.
	damaged_flash = maxf(0.0, damaged_flash - delta)  # Reduce el destello de daño.
	landing_time = maxf(0.0, landing_time - delta)  # Reduce el efecto del aterrizaje.
	var water_stream_was_active := water_stream_time > 0.0  # Recuerda si este fotograma debe limpiar el dibujo del chorro al terminar.
	water_stream_time = maxf(0.0, water_stream_time - delta)  # Reduce el tiempo restante de la animación del chorro.
	if water_stream_was_active or water_stream_time > 0.0:  # Incluye el fotograma final para borrar la última imagen del efecto.
		queue_redraw()  # Redibuja o limpia el chorro aunque el jugador use sprites animados.
	var previous_stamina := stamina
	var previous_mana := mana
	stamina = minf(aliento_maximo, stamina + 25.0 * delta)  # Recupera energía sin superar el máximo configurable.
	mana = minf(mana_maximo, mana + regeneracion_mana * delta)  # Recupera maná al ritmo configurado hasta su máximo.
	if not is_equal_approx(previous_stamina, stamina) or not is_equal_approx(previous_mana, mana):
		hud_state_changed.emit()
	progress_save_timer += delta  # Acumula tiempo para guardar recursos sin escribir en disco cada fotograma.
	if progress_save_timer >= 2.0:  # Comprueba si llegó el intervalo del guardado automático.
		_save_player_state()  # Persiste los recursos actuales cada dos segundos.
		progress_save_timer = 0.0  # Reinicia el intervalo después de guardar.
	if is_instance_valid(body_collider):  # Comprueba que la forma física siga disponible.
		body_collider.position = Vector2.ZERO if top_down_mode else valley_collider_position  # Centra la cápsula en el templo y restaura el ajuste guardado en la escena para el valle.
	_actualizar_bajada_plataforma()
	var was_on_floor := is_on_floor()  # Recuerda si estaba en el suelo antes del movimiento.
	if is_on_floor():
		root_grip_remaining = 1.8
	elif can_grip_natural_wall() and Input.is_action_pressed("move_up"):
		root_grip_remaining = maxf(0.0, root_grip_remaining - delta)
	maquina_estados.mover(self, delta)
	var desplazamiento_camara_objetivo := 0.0 # Prepara el encuadre de cámara de esta perspectiva.
	if top_down_mode: # Mantiene centrada la cámara dentro del templo.
		direccion_camara_anterior = facing # Evita un retardo pendiente al salir de la vista cenital.
		retardo_cambio_camara = 0.0 # Limpia cualquier espera de la cámara lateral.
	else: # Aplica el adelanto lateral después de un cambio de dirección.
		if facing != direccion_camara_anterior: # Detecta que Nahui comenzó a mirar hacia el otro lado.
			direccion_camara_anterior = facing # Guarda la nueva dirección para no reiniciar la espera cada fotograma.
			retardo_cambio_camara = 1.0 # Espera un segundo antes de iniciar el movimiento de cámara.
		else: # Continúa descontando la espera mientras Nahui mantiene su dirección.
			retardo_cambio_camara = maxf(0.0, retardo_cambio_camara - delta) # Reduce el retardo hasta llegar a cero.
		if retardo_cambio_camara > 0.0: # Comprueba si todavía debe mantenerse el encuadre actual.
			desplazamiento_camara_objetivo = camara_seguimiento.offset.x # Mantiene la cámara fija durante los tres segundos.
		else: # Mueve el encuadre cuando terminó la espera.
			desplazamiento_camara_objetivo = float(facing) * 80.0 # Adelanta la cámara hacia el lado al que mira Nahui.
	camara_seguimiento.offset.x = move_toward(camara_seguimiento.offset.x, desplazamiento_camara_objetivo, 100.0 * delta) # Suaviza el cambio de lado sin afectar el movimiento del jugador.
	if Input.is_action_just_pressed("attack"):  # Comprueba si se pulsó la tecla de ataque.
		perform_attack()  # Ejecuta el mismo ataque que usa el control táctil.
	if Input.is_action_just_pressed("magic"):  # Comprueba si se pulsó la tecla de magia.
		cast_selected_magic()  # Lanza el hechizo asignado a la ranura seleccionada.
	move_and_slide()  # Mueve el cuerpo y resuelve colisiones.
	if not top_down_mode and not was_on_floor and is_on_floor():  # Detecta el instante en que aterriza durante una plataforma.
		landing_time = maquina_estados.ajustes.duracion_aterrizaje  # Activa una breve compresión visual.
	var was_sprite_visual_active := sprite_visual_active  # Recuerda si el fotograma previo mostraba las primitivas.
	_update_actor_visual()  # Actualiza la animación sin mezclarla con las reglas de movimiento.
	if not sprite_visual_active or was_sprite_visual_active != sprite_visual_active:  # Redibuja las primitivas o limpia sus trazos al activar el sprite.
		queue_redraw()  # Borra el dibujo anterior cuando se cambia de primitivas a la animación.

func _actualizar_bajada_plataforma() -> void:
	if is_instance_valid(plataforma_ignorada):
		var forma := plataforma_ignorada.get_node_or_null("Colision") as CollisionShape2D
		var rectangulo := forma.shape as RectangleShape2D if forma != null else null
		var capsula := body_collider.shape as CapsuleShape2D if is_instance_valid(body_collider) else null
		# Basta con que los pies hayan pasado la plataforma: el suelo puede estar
		# demasiado cerca para que la cabeza llegue a quedar por debajo de ella.
		var pies_debajo := false
		if forma != null and rectangulo != null and capsula != null:
			var pies := body_collider.global_position.y + capsula.height * 0.5 * absf(body_collider.global_scale.y)
			var borde_inferior := forma.global_position.y + rectangulo.size.y * 0.5 * absf(forma.global_scale.y)
			pies_debajo = pies > borde_inferior + 2.0
		var aterrizo_en_otro_suelo := false
		if is_on_floor():
			for i in range(get_slide_collision_count()):
				var contacto := get_slide_collision(i)
				if contacto.get_normal().y < -0.7 and contacto.get_collider() != plataforma_ignorada:
					aterrizo_en_otro_suelo = true
					break
		if top_down_mode or forma == null or rectangulo == null or capsula == null or pies_debajo or aterrizo_en_otro_suelo:
			remove_collision_exception_with(plataforma_ignorada)
			plataforma_ignorada = null
	if top_down_mode or is_instance_valid(plataforma_ignorada) or not is_on_floor() or not Input.is_action_just_pressed("move_down"):
		return
	for i in range(get_slide_collision_count()):
		var contacto := get_slide_collision(i)
		var plataforma := contacto.get_collider() as StaticBody2D
		if plataforma != null and plataforma.is_in_group("plataformas_bajables") and contacto.get_normal().y < -0.7:
			plataforma_ignorada = plataforma
			add_collision_exception_with(plataforma)
			velocity.y = maxf(velocity.y, 30.0)
			break

func can_grip_natural_wall() -> bool:
	if not root_blessing_unlocked or root_grip_remaining <= 0.0 or not is_on_wall():
		return false
	for index in range(get_slide_collision_count()):
		var surface := get_slide_collision(index).get_collider() as Node
		if surface != null and surface.is_in_group("temple_natural_surface"):
			return true
	return false

func _update_actor_visual() -> void:  # Selecciona la animación adecuada y conserva las primitivas como respaldo.
	if not is_instance_valid(actor_visual):  # Comprueba que el componente visual ya se haya creado.
		return  # Espera a que el personaje termine de prepararse.
	var visual_offset := top_down_sprite_offset if top_down_mode else sprite_offset  # Escoge el anclaje correspondiente a la perspectiva activa.
	var visual_scale := top_down_sprite_scale if top_down_mode else sprite_scale  # Escoge una escala adecuada para cada perspectiva.
	maquina_estados.actualizar(self)
	var regla: Resource = maquina_estados.regla_visual()
	var estado: String = maquina_estados.estado_visual()
	var animacion: StringName = regla.animacion if regla != null else StringName(estado)
	var respaldo: StringName = regla.respaldo if regla != null else &"idle"
	actor_visual.call("set_offset", visual_offset + (regla.desplazamiento if regla != null else Vector2.ZERO))
	actor_visual.call("set_visual_scale", visual_scale * (regla.escala if regla != null else Vector2.ONE))
	if is_instance_valid(actor_visual.animated_sprite):
		actor_visual.animated_sprite.speed_scale = regla.velocidad if regla != null else 1.0
	# Las fases aéreas mantienen la medición por altura aunque usen otra secuencia.
	var estado_visual := "jump" if estado in ["rise", "fall"] else estado
	sprite_visual_active = bool(actor_visual.call("play_state", estado_visual, facing, false, false, animacion, respaldo, not top_down_mode))
	var tint := Color("#f1b8a0") if damaged_flash > 0.0 else Color.WHITE  # Conserva el destello de daño también con sprites.
	actor_visual.call("set_feedback", invulnerability <= 0.0 or int(Time.get_ticks_msec() / 90.0) % 2 != 0, tint)  # Sincroniza parpadeo y color del sprite.

func cast_selected_magic() -> void:  # Lanza la magia seleccionada desde teclado o desde un botón táctil.
	if not maquina_estados.puede_iniciar(self) or magic_cooldown > 0.0:  # Comprueba si sigue activa la espera entre hechizos.
		return  # Evita lanzar magia antes de tiempo o sin energía suficiente.
	var spell_id := _get_selected_spell()  # Lee la magia asignada a la ranura activa.
	if spell_id.is_empty():  # Comprueba si la ranura activa todavía no tiene hechizo.
		if is_instance_valid(_valley_interaction):  # Comprueba que el nivel pueda mostrar mensajes.
			_valley_interaction.call("show_message",  "RANURA VACÍA  ·  Asígnale una magia desde el inventario", 2.5)  # Explica por qué no se lanzó el hechizo.
		return  # Termina porque la ranura no contiene una magia.
	var action_name := "water" if spell_id == "agua" else "spirit"
	var fallback_mana_cost := costo_mana_agua if spell_id == "agua" else costo_mana_espiritu
	var costs := _get_action_costs(action_name, 0.0, fallback_mana_cost)
	if not _can_pay_costs(costs):
		return
	_pay_costs(costs)
	magic_time = maquina_estados.ajustes.duracion_magia  # Activa el efecto visual de la magia.
	magic_cooldown = maquina_estados.ajustes.recarga_magia  # Programa la siguiente magia permitida.
	_cast_magic()  # Aplica el efecto de la magia seleccionada.

func perform_attack() -> void:  # Ejecuta un ataque desde teclado o desde un toque nuevo.
	var costs := _get_action_costs("attack", 18.0, 0.0)
	if not maquina_estados.puede_iniciar(self) or attack_cooldown > 0.0 or not _can_pay_costs(costs):  # Comprueba si sigue enfriándose o faltan recursos.
		return  # Evita golpes antes de tiempo o sin energía suficiente.
	_pay_costs(costs)
	attack_time = maquina_estados.ajustes.duracion_ataque  # Mantiene visible la animación completa de ocho fotogramas.
	if is_instance_valid(actor_visual):  # Comprueba que el reproductor visual esté listo antes de iniciar el golpe.
		_update_actor_visual()  # Reinicia inmediatamente los fotogramas de ataque del spritesheet.
		queue_redraw()  # Borra la silueta geométrica mientras se reproduce el golpe con sprites.
	attack_cooldown = maquina_estados.ajustes.recarga_ataque  # Programa el siguiente ataque permitido.
	_hit_enemies()  # Busca enemigos en el alcance de la espada.

func _hit_enemies() -> void:  # Aplica daño a los enemigos frente al jugador.
	if is_instance_valid(temple_context):
		temple_context.receive_attack("sword")
		return
	if top_down_mode:  # Evita alcanzar enemigos invisibles que pertenecen al valle exterior.
		return  # Mantiene los ataques disponibles como animación dentro del templo.
	for target in obtener_objetivos_combate():  # NPC activos del mundo, incluidos los añadidos desde el editor.
		if not is_instance_valid(target) or target.defeated or not CONTACTO.linea_libre(self, target):  # Omite enemigos borrados o vencidos.
			continue  # Pasa al siguiente enemigo.
		var offset: Vector2 = target.global_position - global_position  # Calcula la posición relativa del enemigo.
		if absf(offset.x) < (160.0 if target.es_minijefe else 92.0) and absf(offset.y) < (120.0 if target.es_minijefe else 90.0) and offset.x * float(facing) >= -24.0:  # Comprueba distancia y dirección.
			var weapon := _get_equipped_weapon_definition()
			var damage := _calculate_damage_against(target, _current_weapon_base_damage() + _equipment_attack_damage_bonus(), _weapon_scaling_attribute(weapon), float(weapon.get("weapon_scaling_coefficient", 0.0)))
			target.take_hit(damage)
			add_weapon_xp(10)  # Aumenta la experiencia de espada sin pasar por el coordinador del nivel.

func _cast_magic() -> void:  # Aplica el efecto del hechizo equipado frente al jugador.
	if is_instance_valid(temple_context):
		active_magic_spell = _get_selected_spell()
		temple_context.receive_attack("magic", active_magic_spell)
		return
	if top_down_mode:  # Evita que un hechizo del templo alcance enemigos ocultos del valle.
		return  # Conserva el efecto visual y el gasto de energía del hechizo.
	var spell_id := _get_selected_spell()  # Lee el elemento asignado a la ranura activa.
	active_magic_spell = spell_id  # Guarda el elemento para mantener coherente la animación durante su duración.
	if spell_id == "agua":  # Separa el chorro de agua de las magias que causan daño.
		magic_time = WATER_STREAM_DURATION  # Sincroniza la pose de lanzamiento con el nuevo efecto de agua.
		water_stream_time = WATER_STREAM_DURATION  # Inicia el chorro y la expansión de su salpicadura.
		if is_instance_valid(_combat_effects):
			_combat_effects.call("spawn_spell_cast_effect", global_position + Vector2(float(facing) * WATER_STREAM_RANGE, -45.0), spell_id, facing)  # Añade rocío en la punta del chorro.
		_affect_enemies_with_water()  # Ralentiza y golpea levemente a cada NPC dentro del chorro.
		return  # Evita que el chorro ejecute el daño del hechizo espiritual.
	if is_instance_valid(_combat_effects):
		_combat_effects.call("spawn_spell_cast_effect", global_position + Vector2(float(facing) * 78.0, -48.0), spell_id, facing)  # Refuerza visualmente el pulso espiritual con recursos descargados.
	var weapon := _get_equipped_weapon_definition()
	var spell_damage := danio_espiritual + float(weapon.get("spirit_damage_bonus", 0.0))
	var spell_range := 300.0  # Define el alcance del pulso espiritual.
	for target in obtener_objetivos_combate():  # NPC activos del mundo, incluidos los añadidos desde el editor.
		if not is_instance_valid(target) or target.defeated or not CONTACTO.linea_libre(self, target):  # Omite enemigos borrados o vencidos.
			continue  # Pasa al siguiente enemigo.
		var offset: Vector2 = target.global_position - global_position  # Calcula la distancia al enemigo.
		if absf(offset.x) < spell_range and absf(offset.y) < 120.0 and signf(offset.x) == facing:  # Comprueba el alcance frontal del elemento activo.
			var damage := _calculate_damage_against(target, spell_damage, _weapon_scaling_attribute(weapon), float(weapon.get("magic_scaling_coefficient", 0.0)))
			target.take_hit(damage)
			add_spirit_xp(5)  # Aumenta la experiencia espiritual y avisa al HUD enlazado.

func _affect_enemies_with_water() -> void:  # Aplica daño leve y ralentización a los enemigos delante del jugador.
	for target in obtener_objetivos_combate():  # NPC activos del mundo, incluidos los añadidos desde el editor.
		if not is_instance_valid(target) or target.defeated or not CONTACTO.linea_libre(self, target):  # Omite enemigos borrados o vencidos.
			continue  # Pasa al siguiente enemigo.
		var offset: Vector2 = target.global_position - global_position  # Calcula la posición relativa del enemigo.
		var forward_distance := offset.x * float(facing)  # Convierte la distancia horizontal en distancia hacia delante.
		if forward_distance > 0.0 and forward_distance <= WATER_STREAM_RANGE and absf(offset.y) <= 100.0:  # Comprueba que esté dentro del chorro y a una altura alcanzable.
			var weapon := _get_equipped_weapon_definition()
			var scaled_water_damage := danio_agua + float(weapon.get("water_damage_bonus", 0.0))
			target.take_hit(_calculate_damage_against(target, scaled_water_damage, _weapon_scaling_attribute(weapon), float(weapon.get("magic_scaling_coefficient", 0.0))))
			if duracion_ralentizacion_agua > 0.0:
				target.apply_status_effect("ralentizar", duracion_ralentizacion_agua, ralentizacion_agua)

func assign_spell_to_slot(slot_index: int, spell_id: String) -> bool:  # Equipa una magia aprendida en una ranura numérica.
	if slot_index < 0 or slot_index >= magic_loadout.size() or not known_spells.has(spell_id):  # Valida la tecla y comprueba que el hechizo ya se aprendió.
		return false  # Evita asignaciones fuera de rango o magias bloqueadas.
	magic_loadout[slot_index] = spell_id  # Modifica directamente el arreglo tipado del personaje.
	spell_loadout_changed.emit()
	return true  # Confirma que la asignación quedó aplicada.

func learn_spell(spell_id: String, equip_if_empty: bool = true) -> bool:  # Registra una magia y la equipa si hay una ranura libre.
	if spell_id.is_empty():  # Rechaza identificadores vacíos.
		return false  # Conserva intacta la lista de magias conocidas.
	var changed := false
	if not known_spells.has(spell_id):  # Comprueba que el hechizo sea nuevo.
		known_spells.append(spell_id)  # Añade la magia a la lista tipada del personaje.
		changed = true
	if equip_if_empty:  # Permite aprender la magia sin cambiar la barra cuando sea necesario.
		var empty_slot := magic_loadout.find("")  # Busca el primer número todavía libre.
		if empty_slot >= 0:  # Comprueba que exista una ranura vacía.
			magic_loadout[empty_slot] = spell_id  # Equipa la magia nueva en esa tecla.
			changed = true
	if changed:
		spell_loadout_changed.emit()
	return true  # Confirma que el personaje conoce el hechizo.

func select_magic_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= magic_loadout.size() or selected_magic_slot == slot_index:
		return false
	selected_magic_slot = slot_index
	spell_loadout_changed.emit()
	return true

func add_weapon_xp(amount: int) -> void:
	if amount <= 0:
		return
	sword_xp += amount
	resources_changed.emit()

func add_spirit_xp(amount: int) -> void:
	if amount <= 0:
		return
	spirit_xp += amount
	resources_changed.emit()

func unlock_water_magic() -> void:
	if water_magic_unlocked:
		return
	water_magic_unlocked = true
	resources_changed.emit()


func _get_selected_spell() -> String:  # Devuelve el hechizo asignado a la ranura activa.
	if selected_magic_slot < 0 or selected_magic_slot >= magic_loadout.size():  # Comprueba que la ranura esté dentro del arreglo.
		return ""  # Devuelve una ranura vacía si el índice no es válido.
	return magic_loadout[selected_magic_slot]  # Devuelve el identificador del hechizo seleccionado.

func _get_equipped_weapon_definition() -> Dictionary:
	return equipment_component.get_equipped_weapon_definition() if is_instance_valid(equipment_component) else {}

func _weapon_scaling_attribute(weapon: Dictionary) -> float:
	match str(weapon.get("weapon_scaling_attribute", "ninguno")):
		"fuerza": return fuerza
		"agilidad": return agilidad
		"espíritu": return poder_espiritual
	return 0.0

func _current_weapon_base_damage() -> float:
	var weapon := _get_equipped_weapon_definition()
	return float(weapon.get("weapon_base_damage", 0.0))

func _current_weapon_attack_damage() -> float:
	var weapon := _get_equipped_weapon_definition()
	return _current_weapon_base_damage() + _equipment_attack_damage_bonus() + _weapon_scaling_attribute(weapon) * float(weapon.get("weapon_scaling_coefficient", 0.0))

func _equipment_attack_damage_bonus() -> float:
	if not is_instance_valid(equipment_component):
		return 0.0
	return float(equipment_component.get_bonuses().get("attack_damage", 0.0))

func _calculate_damage_against(target: Node, base_damage: float, scaling_attribute: float, scaling_coefficient: float) -> float:
	var target_armor := float(target.get("armadura"))
	var target_agility := float(target.get("agilidad"))
	return CALCULO_COMBATE.calcular(base_damage, scaling_attribute, scaling_coefficient, target_armor, target_agility, agilidad)

func _get_action_costs(action_name: String, fallback_stamina: float, fallback_mana: float) -> Dictionary:
	var weapon := _get_equipped_weapon_definition()
	var stamina_cost := float(weapon.get(action_name + "_stamina_cost", -1.0))
	var mana_cost := float(weapon.get(action_name + "_mana_cost", -1.0))
	return {
		"stamina": fallback_stamina if stamina_cost < 0.0 else stamina_cost,
		"mana": fallback_mana if mana_cost < 0.0 else mana_cost
	}

func _can_pay_costs(costs: Dictionary) -> bool:
	return stamina >= float(costs.get("stamina", 0.0)) and mana >= float(costs.get("mana", 0.0))

func _pay_costs(costs: Dictionary) -> void:
	stamina = maxf(0.0, stamina - float(costs.get("stamina", 0.0)))
	mana = maxf(0.0, mana - float(costs.get("mana", 0.0)))
	resources_changed.emit()
	_save_player_state()

func take_hit(amount: float, attacker_agility: float = 10.0) -> void:  # Mitiga el golpe con armadura y diferencia de agilidad.
	if debug_invincible or invulnerability > 0.0 or dead:  # Omite daño con inmortalidad de depuración o durante invulnerabilidad normal.
		return  # Termina sin cambiar la vida.
	apply_health_damage(CALCULO_COMBATE.calcular(amount, 0.0, 0.0, armadura, agilidad, attacker_agility))
	_save_player_state()  # Conserva la vida actual al recibir daño.
	resources_changed.emit()
	invulnerability = 0.8  # Activa invulnerabilidad temporal.
	damaged_flash = 0.22  # Activa el destello visual de impacto.
	if is_instance_valid(_combat_effects):  # Comprueba si el nivel tiene el sistema opcional de respuesta de combate.
		_combat_effects.call("trigger_combat_impact", 0.32, 0.055)  # Aplica vibración y ralentización breve al recibir daño.
	if health <= 0.0:  # Comprueba si la vida llegó a cero.
		dead = true  # Marca al protagonista como derrotado.
		velocity = Vector2.ZERO
		_update_actor_visual()
		murio.emit()
	queue_redraw()  # Actualiza el aspecto tras recibir daño.

func _save_player_state() -> bool:  # Guarda los recursos actuales sin alterar los valores base de la escena.
	return SAVE_DATABASE.guardar_secciones(obtener_secciones_guardables())

func obtener_secciones_guardables() -> Dictionary:
	var secciones := {"player": obtener_estado_guardable()}
	if is_instance_valid(inventory_component):
		secciones.merge(inventory_component.secciones_guardado(inventory_component.copiar_almacen()), true)
	if is_instance_valid(equipment_component):
		secciones.merge(equipment_component.secciones_guardado(), true)
	if is_instance_valid(curacion):
		secciones["curacion"] = curacion.obtener_estado()
	if is_instance_valid(recuperacion_mana):
		secciones["recuperacion_mana"] = recuperacion_mana.obtener_estado()
	return secciones

func _avisar_curacion(mensaje: String) -> void:
	if is_instance_valid(_valley_interaction):
		_valley_interaction.call("show_message", mensaje, 2.0)

func obtener_estado_guardable() -> Dictionary:
	return {"health": health, "stamina": stamina, "mana": mana, "gold": gold, "sword_xp": sword_xp, "spirit_xp": spirit_xp, "nivel_personaje": nivel_personaje, "water_magic_unlocked": water_magic_unlocked, "known_spells": known_spells, "magic_loadout": magic_loadout, "selected_magic_slot": selected_magic_slot}

func add_gold(amount: int) -> bool:  # Suma el valor nominal de una moneda al saldo del personaje.
	if amount <= 0:  # Rechaza cantidades nulas o negativas.
		return false  # Conserva el saldo cuando la cantidad no es válida.
	gold += amount  # Añade el valor de la moneda encontrada al dinero disponible.
	_save_player_state()  # Persiste el nuevo saldo junto con los recursos del jugador.
	gold_changed.emit(gold)
	resources_changed.emit()
	return true  # Confirma que el dinero se agregó.

func spend_gold(amount: int) -> bool:  # Permite al mercader cobrar desde el saldo persistente de Nahui.
	if amount <= 0 or gold < amount:
		return false
	gold -= amount
	_save_player_state()
	gold_changed.emit(gold)
	resources_changed.emit()
	return true

func _notification(what: int) -> void:  # Conserva los recursos cuando el jugador sale de la escena.
	if what == NOTIFICATION_PREDELETE:  # Detecta que el nodo está a punto de liberarse.
		_save_player_state()  # Escribe el último estado antes de eliminar el personaje.

func add_item(item_id: String, amount: int = 1, icon_override: Texture2D = null, show_pickup: bool = true) -> bool:  # Añade un objeto al inventario y confirma el resultado.
	if not is_instance_valid(inventory_component) or not inventory_component.add_item(item_id, amount, icon_override):  # Delega cantidades y persistencia al componente asociado a Nahui.
		return false  # Evita mostrar una cantidad para un objeto ausente del catálogo.
	if show_pickup:
		show_received_item(icon_override if icon_override != null else inventory_component.get_item_definition(item_id).get("icon") as Texture2D)
	return true  # Confirma que el objeto nuevo ya está en la lista visible del jugador.

var _received_item_count := 0

@export_group("Aviso de objeto recogido")
@export_range(8.0, 96.0, 1.0) var pickup_icon_size := 28.0
@export var pickup_icon_offset := Vector2(0.0, -100.0)
@export var pickup_icon_rise := 18.0
@export_range(0.1, 2.0, 0.1) var pickup_icon_fade_in := 0.3
@export_range(0.0, 3.0, 0.1) var pickup_icon_hold := 0.8
@export_range(0.1, 2.0, 0.1) var pickup_icon_fade_out := 0.3

func show_received_item(icon: Texture2D) -> void:
	if icon == null:
		return
	var popup := Sprite2D.new()
	popup.texture = icon
	popup.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	popup.scale = Vector2.ONE * (pickup_icon_size / maxf(icon.get_width(), icon.get_height()))
	popup.position = pickup_icon_offset + Vector2(0.0, -_received_item_count * pickup_icon_size * 1.1)
	popup.z_index = 20
	add_child(popup)
	_received_item_count += 1
	var tween := create_tween()
	tween.tween_property(popup, "position:y", pickup_icon_offset.y - pickup_icon_rise, pickup_icon_fade_in)
	tween.tween_interval(pickup_icon_hold)
	tween.tween_property(popup, "modulate:a", 0.0, pickup_icon_fade_out)
	tween.tween_callback(func():
		popup.queue_free()
		_received_item_count -= 1
	)

func remove_item(item_id: String, amount: int = 1) -> bool:  # Quita objetos del inventario si hay suficientes.
	return is_instance_valid(inventory_component) and inventory_component.remove_item(item_id, amount)  # Delega la retirada y actualización a la instancia de inventario.

func _draw() -> void:  # Dibuja al protagonista con figuras geométricas sin texturas.
	if magic_time > 0.0 and active_magic_spell == "agua":  # Dibuja el chorro aunque la silueta del jugador use sprites animados.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))  # Orienta el efecto hacia el lado al que mira el personaje.
		_draw_water_stream()  # Dibuja la corriente, las ondas de presión y las gotas de la punta.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)  # Restaura la transformación para no reflejar otros elementos.
	if magic_time > 0.0 and active_magic_spell != "agua":  # Dibuja también la magia espiritual cuando Nahui usa sprites.
		var pulse_phase := float(Time.get_ticks_msec()) * 0.012  # Desplaza el pulso para animar el lanzamiento sin imágenes nuevas.
		var pulse_scale := 1.0 + sin(pulse_phase) * 0.18  # Expande y contrae el núcleo de energía durante el conjuro.
		var pulse_color := Color("#69f0d0")  # Usa el tono turquesa de la magia espiritual del valle.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))  # Coloca el efecto delante de Nahui según hacia dónde mira.
		draw_circle(Vector2(30.0, -48.0), 10.0 * pulse_scale, Color(pulse_color, 0.35))  # Dibuja el núcleo luminoso que se intensifica al lanzar.
		draw_arc(Vector2(30.0, -48.0), 19.0 * pulse_scale, pulse_phase, pulse_phase + TAU * 0.82, 28, pulse_color, 2.5)  # Anima un anillo alrededor del núcleo mágico.
		draw_circle(Vector2(30.0 + cos(pulse_phase) * 18.0, -48.0 + sin(pulse_phase) * 12.0), 3.0, Color.WHITE)  # Orbita una chispa alrededor del pulso.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)  # Restaura la transformación antes de dibujar el personaje.
	if sprite_visual_active:  # Comprueba si una animación asignada ya representa este estado.
		return  # Deja visible el sprite y evita superponer las primitivas de respaldo.
	var blink := invulnerability > 0.0 and int(Time.get_ticks_msec() / 90.0) % 2 == 0  # Calcula el parpadeo de invulnerabilidad.
	var visible_spell := active_magic_spell if magic_time > 0.0 else _get_selected_spell()  # Elige el hechizo que se ve durante el efecto o el que está seleccionado.
	var magic_color := Color("#4aaeff") if visible_spell == "agua" else Color("#69f0d0")  # Colorea el efecto según su elemento.
	if blink:  # Omite algunos fotogramas para mostrar el parpadeo de daño.
		return  # Termina este dibujo durante el parpadeo.
	var tint := Color("#f1b8a0") if damaged_flash > 0.0 else Color.WHITE  # Elige el color normal o el destello.
	draw_set_transform(Vector2(0.0, 40.0) if top_down_mode else Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))  # Centra el dibujo sobre la colisión en vista cenital y lo refleja según la dirección.
	var squash := landing_time / 0.16  # Calcula la intensidad del efecto al aterrizar.
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -8), Vector2(-25, -39), Vector2(-16, -62), Vector2(7, -58), Vector2(21, -34), Vector2(15, -8)]), Color("#18534b") * tint)  # Dibuja la capa verde oscura.
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -11), Vector2(-12, -41), Vector2(10, -44), Vector2(14, -10)]), Color("#258879") * tint)  # Dibuja el torso.
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -47), Vector2(-10, -66), Vector2(3, -78), Vector2(16, -67), Vector2(14, -47)]), Color("#c98b57") * tint)  # Dibuja la cabeza.
	draw_colored_polygon(PackedVector2Array([Vector2(-13, -65), Vector2(-9, -78), Vector2(5, -81), Vector2(18, -69), Vector2(10, -66), Vector2(0, -72), Vector2(-8, -62)]), Color("#202b27") * tint)  # Dibuja el cabello.
	draw_line(Vector2(2, -48), Vector2(7, -31), Color("#e5b75e") * tint, 4.0)  # Dibuja la franja dorada del pecho.
	draw_circle(Vector2(7, -49), 5.0, Color("#5de0c2") * tint)  # Dibuja el talismán brillante.
	draw_line(Vector2(-8, -12), Vector2(-10, -2 - squash * 2.0), Color("#c98b57") * tint, 7.0)  # Dibuja la pierna trasera.
	draw_line(Vector2(8, -12), Vector2(11, -2 - squash * 2.0), Color("#c98b57") * tint, 7.0)  # Dibuja la pierna delantera.
	draw_line(Vector2(12, -39), Vector2(26, -24), Color("#c98b57") * tint, 6.0)  # Dibuja el brazo adelantado.
	if attack_time > 0.0:  # Muestra el arma mientras el ataque está activo.
		draw_line(Vector2(22, -28), Vector2(62, -57), Color("#e9d7a0"), 5.0)  # Dibuja la hoja de la espada.
		draw_line(Vector2(34, -38), Vector2(42, -27), Color("#49d7bd"), 3.0)  # Dibuja la guarda de la espada.
		draw_arc(Vector2(25, -34), 47.0, -1.15, 0.52, 20, Color("#9df1d8"), 3.0)  # Dibuja el arco del golpe.
	if magic_time > 0.0:  # Muestra el pulso mientras la magia está activa.
		if active_magic_spell != "agua":  # Conserva el pulso visual para las magias que no son agua.
			draw_circle(Vector2(51, -48), 17.0, Color(magic_color, 0.28))  # Dibuja el resplandor de la magia elemental activa.
			draw_arc(Vector2(51, -48), 27.0, -1.2, 1.2, 24, magic_color, 3.0)  # Dibuja el anillo de magia elemental.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)  # Restaura la transformación de dibujo original.

func _draw_water_stream() -> void:  # Dibuja un chorro cónico en movimiento que termina en una salpicadura abierta.
	var progress := clampf(1.0 - water_stream_time / WATER_STREAM_DURATION, 0.0, 1.0)  # Calcula cuánto avanzó el impulso del agua.
	var stream_length := lerpf(42.0, WATER_STREAM_RANGE, progress)  # Extiende el chorro desde las manos hasta su alcance jugable.
	var phase := float(Time.get_ticks_msec()) * 0.022  # Desplaza ondas y partículas para animar la corriente.
	var fade := clampf(water_stream_time / 0.18, 0.0, 1.0)  # Mantiene el chorro brillante y lo desvanece al final.
	var outer_shape := PackedVector2Array()  # Prepara el contorno del halo exterior.
	var inner_shape := PackedVector2Array()  # Prepara el contorno de la corriente compacta.
	var highlights := PackedVector2Array()  # Prepara una línea móvil de espuma luminosa.
	var outer_lower := PackedVector2Array()  # Conserva el borde inferior del halo para cerrar su silueta.
	var inner_lower := PackedVector2Array()  # Conserva el borde inferior de la corriente.
	for index in range(19):  # Muestrea la corriente para obtener bordes suaves y ondulados.
		var t := float(index) / 18.0  # Convierte el punto actual a una fracción entre origen y punta.
		var x := lerpf(20.0, stream_length, t)  # Coloca el punto a lo largo de la corriente.
		var wave := sin(t * 15.0 - phase) * (2.0 + 8.0 * t)  # Mece más la punta que el origen del chorro.
		var thickness := lerpf(18.0, 4.0, t) * (0.72 + 0.28 * sin(progress * PI))  # Afina el agua hacia la salpicadura.
		var center_y := -45.0 + wave  # Mantiene el agua delante del torso a la altura de las manos.
		outer_shape.append(Vector2(x, center_y - thickness - 7.0))  # Dibuja el borde superior del halo amplio.
		outer_lower.append(Vector2(x, center_y + thickness + 7.0))  # Conserva el borde inferior del halo.
		inner_shape.append(Vector2(x, center_y - thickness))  # Dibuja el borde superior de la corriente principal.
		inner_lower.append(Vector2(x, center_y + thickness))  # Conserva el borde inferior de la corriente principal.
		highlights.append(Vector2(x, center_y + sin(t * 25.0 + phase * 1.8) * 3.0))  # Añade la espuma que recorre el centro.
	outer_lower.reverse()  # Invierte el borde inferior para cerrar el polígono en sentido contrario.
	inner_lower.reverse()  # Invierte el borde inferior de la corriente principal.
	outer_shape.append_array(outer_lower)  # Cierra la silueta exterior con su borde inferior.
	inner_shape.append_array(inner_lower)  # Cierra la silueta sólida del chorro.
	draw_colored_polygon(outer_shape, Color(0.12, 0.72, 0.94, 0.24 * fade))  # Dibuja la nube azul que envuelve el agua.
	draw_colored_polygon(inner_shape, Color(0.08, 0.54, 0.83, 0.78 * fade))  # Dibuja el volumen de la corriente.
	draw_polyline(highlights, Color(0.78, 0.97, 1.0, 0.92 * fade), 3.5, true)  # Dibuja la espuma blanca dentro del chorro.
	var splash_center := Vector2(stream_length, -45.0)  # Sitúa el centro de la salpicadura en la punta.
	var splash_radius := 7.0 + progress * 18.0  # Abre la salpicadura a medida que el chorro llega a su alcance.
	draw_arc(splash_center, splash_radius, -2.6, 2.6, 24, Color(0.55, 0.91, 1.0, 0.92 * fade), 3.0)  # Dibuja un arco abierto que da forma al impacto del agua.
	draw_arc(splash_center, splash_radius * 0.56, -2.1, 2.1, 20, Color(0.86, 0.99, 1.0, 0.9 * fade), 2.0)  # Añade un segundo arco interior de espuma.
	for index in range(12):  # Separa gotas en distintas direcciones desde la punta.
		var angle := phase * 0.8 + float(index) * TAU / 12.0  # Reparte las gotas alrededor del abanico.
		var spread := 4.0 + progress * float(13 + (index % 4) * 5)  # Expande cada gota con una trayectoria distinta.
		var drop := splash_center + Vector2(cos(angle) * spread, sin(angle) * spread * 0.72)  # Calcula la posición animada de la gota.
		var radius := 1.6 + float(index % 3) * 0.8  # Alterna gotas pequeñas y medianas.
		draw_circle(drop, radius, Color(0.66, 0.94, 1.0, fade))  # Dibuja una gota brillante de agua.

func obtener_objetivos_combate() -> Array:
	var objetivos: Array = []
	for npc in get_tree().get_nodes_in_group("personajes_npc"):
		if is_instance_valid(npc) and not npc.is_queued_for_deletion() and not npc.defeated and npc.is_visible_in_tree() and npc.can_process():
			objetivos.append(npc)
	return objetivos

func obtener_servicio_recompensas() -> Node:
	return _combat_rewards
