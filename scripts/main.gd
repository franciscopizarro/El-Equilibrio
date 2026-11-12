@tool  # Permite dibujar una previsualización editable del valle dentro del editor.
extends Node2D  # Declara la clase base de Godot de la que hereda este script.

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const GUARDIAN_SCRIPT = preload("res://scripts/guardian.gd")
const ENEMY_SCRIPT = preload("res://scripts/enemy.gd")
const INTERACTION_CONTROLLER_SCRIPT = preload("res://scripts/interaction_controller.gd")
const MISSION_RESULT_SCRIPT = preload("res://scripts/guardian_mission_result.gd")
const FLOW_CONTROLLER_SCRIPT = preload("res://scripts/gameplay_flow_controller.gd")
const VALLEY_INTERACTION_SCRIPT = preload("res://scripts/valley_interaction_coordinator.gd")
const WATER_TEMPLE_SCRIPT = preload("res://scripts/water_temple.gd")
const LEVEL_TRANSITION_SCRIPT = preload("res://scripts/level_transition_controller.gd")
const COMBAT_REWARDS_SCRIPT = preload("res://scripts/combat_rewards_component.gd")
const COMBAT_EFFECTS_SCRIPT = preload("res://scripts/combat_effects_component.gd")
const DIALOGUE_CONTROLLER_SCRIPT = preload("res://scripts/dialogue_controller.gd")
const CAVE_GATE_SCRIPT = preload("res://scripts/cave_gate.gd")
const VALLEY_PARALLAX_SCRIPT = preload("res://scripts/valley_parallax.gd")
const PHYSICS_LAYERS = preload("res://scripts/physics_layers.gd")  # Reutiliza las capas físicas compartidas por los actores.
const HUD_SCENE = preload("res://scenes/ui/hud.tscn")  # Carga el HUD editable desde una escena propia.
const HUD_SCRIPT = preload("res://scripts/game_hud.gd")  # Expone las señales y propiedades del HUD como una interfaz tipada.
const GAME_SETTINGS_SCRIPT = preload("res://scripts/game_settings.gd")  # Carga las preferencias guardadas en el menú.
const SAVE_DATABASE = preload("res://scripts/game_save_database.gd")
const QUEST_MANAGER_SCRIPT = preload("res://scripts/quest_manager.gd")  # Centraliza las banderas narrativas de la partida.
const INVENTORY_SCREEN_SCRIPT = preload("res://scripts/inventory_screen.gd")  # Expone el contrato tipado de la interfaz de mochila.
const VALLEY_TERRAIN_SCRIPT = preload("res://scripts/valley_terrain.gd")
const CONTROLADOR_PROGRESO_SCRIPT = preload("res://scripts/controlador_progreso_nivel.gd")

var player: PLAYER_SCRIPT  # Referencia tipada al personaje jugable creado para este nivel.
var interaction_controller: INTERACTION_CONTROLLER_SCRIPT  # Selecciona el objetivo desde el componente hijo de Nahui.
var valley_interaction: VALLEY_INTERACTION_SCRIPT
var guardian: GUARDIAN_SCRIPT  # Referencia tipada a la escena autónoma de la Guardiana neutral.
var world_art: Node2D  # Contenedor de los elementos del escenario en primer plano.
var terrain_profile: VALLEY_TERRAIN_SCRIPT  # Componente con perfiles editables, visuales y colisiones del valle.
var hud: HUD_SCRIPT  # Capa de interfaz que recibe cambios directamente desde Nahui.
var quest_manager: QUEST_MANAGER_SCRIPT  # Conserva el progreso de misión desacoplado de la interfaz.
var inventory_overlay: INVENTORY_SCREEN_SCRIPT  # Pantalla tipada que presenta la mochila y el equipo de Nahui.
var gameplay_flow: FLOW_CONTROLLER_SCRIPT
@export_group("Referencias editables del nivel")
@export_node_path("CharacterBody2D") var ruta_nahui: NodePath = ^"Nahui"
@export_node_path("CharacterBody2D") var ruta_guardiana: NodePath = ^"Guardiana"
@export_node_path("Node2D") var ruta_escenario: NodePath = ^"Escenario"
@export_node_path("Node2D") var ruta_terreno_valle: NodePath = ^"Escenario/TerrenoValle"
@export_node_path("Marker2D") var ruta_aparicion_nahui: NodePath = ^"PuntoAparicionNahui"
@export_node_path("Marker2D") var ruta_aparicion_guardiana: NodePath = ^"PuntoAparicionGuardiana"
@export_node_path("Area2D") var ruta_actuador_templo: NodePath = ^"ActuadorPuertaTemplo"
@export_node_path("Area2D") var ruta_actuador_comerciante: NodePath = ^"ActuadorEntradaComerciante"
@export_node_path("Node") var ruta_controlador_interacciones: NodePath = ^"Nahui/ControladorInteracciones"
@export_node_path("Camera2D") var ruta_camara_nahui: NodePath = ^"Nahui/Camera2D"
@export_group("Componentes editables del nivel")
@export_node_path("Node") var ruta_transiciones: NodePath = ^"LevelTransitions"
@export_node_path("Node") var ruta_recompensas_combate: NodePath = ^"CombatRewards"
@export_node_path("Node") var ruta_efectos_combate: NodePath = ^"CombatEffects"
@export_node_path("Node") var ruta_dialogos: NodePath = ^"DialogueController"
@export_node_path("Node") var ruta_puerta_cueva: NodePath = ^"ParedRompibleDeLaCueva"
@export_node_path("Node") var ruta_paralaje: NodePath = ^"CapasDeParalaje"
@export_node_path("Node") var ruta_progreso: NodePath = ^"ControladorProgresoNivel"
var world_width: float:
	get:
		return terrain_profile.world_width if is_instance_valid(terrain_profile) else 0.0
var player_camera: Camera2D  # Guarda la cámara del jugador para alternar el encuadre entre niveles.
var in_water_temple: bool:
	get:
		return is_instance_valid(level_transitions) and level_transitions.is_inside_temple()
var in_merchant_shop: bool:
	get:
		return is_instance_valid(level_transitions) and level_transitions.is_inside_merchant_shop()
var transition_in_progress: bool:
	get:
		return is_instance_valid(level_transitions) and level_transitions.is_transitioning()
var water_temple: WATER_TEMPLE_SCRIPT:
	get:
		return level_transitions.get_current_temple() if is_instance_valid(level_transitions) else null
var dialogue_open: bool:
	get:
		return dialogue_controller.is_open()
var dialogue_mode: String:
	get:
		return dialogue_controller.get_mode()
@onready var temple_actuator: Area2D = get_node_or_null(ruta_actuador_templo) as Area2D
@onready var merchant_shop_actuator: Area2D = get_node_or_null(ruta_actuador_comerciante) as Area2D
@onready var level_transitions: LEVEL_TRANSITION_SCRIPT = get_node_or_null(ruta_transiciones) as LEVEL_TRANSITION_SCRIPT
@onready var combat_rewards: COMBAT_REWARDS_SCRIPT = get_node_or_null(ruta_recompensas_combate) as COMBAT_REWARDS_SCRIPT
@onready var combat_effects: COMBAT_EFFECTS_SCRIPT = get_node_or_null(ruta_efectos_combate) as COMBAT_EFFECTS_SCRIPT
@onready var dialogue_controller: DIALOGUE_CONTROLLER_SCRIPT = get_node_or_null(ruta_dialogos) as DIALOGUE_CONTROLLER_SCRIPT
@onready var cave_gate: CAVE_GATE_SCRIPT = get_node_or_null(ruta_puerta_cueva) as CAVE_GATE_SCRIPT
@onready var valley_parallax: VALLEY_PARALLAX_SCRIPT = get_node_or_null(ruta_paralaje) as VALLEY_PARALLAX_SCRIPT
@onready var controlador_progreso: CONTROLADOR_PROGRESO_SCRIPT = get_node_or_null(ruta_progreso) as CONTROLADOR_PROGRESO_SCRIPT

func _enter_tree() -> void:
	if not Engine.is_editor_hint():
		SAVE_DATABASE.registrar_entrada_nivel(scene_file_path)

func _ready() -> void:  # Construye el nivel prototipo y prepara la interfaz inicial.
	if Engine.is_editor_hint():  # Evita crear enemigos, interfaz y física al abrir la escena en el editor.
		world_art = get_node_or_null(ruta_escenario) as Node2D
		terrain_profile = get_node_or_null(ruta_terreno_valle) as VALLEY_TERRAIN_SCRIPT
		return  # Deja que el juego real se construya al iniciar la ejecución.
	_prepare_level_state()
	_build_level()
	var save_db = preload("res://scripts/game_save_database.gd")
	var saved_slot: Dictionary = save_db.load_progress("slot")
	if saved_slot.has("position") and saved_slot.position is Vector2 and is_instance_valid(player):
		player.global_position = saved_slot.position
	save_db.writes_suspended = false
	if not is_instance_valid(player) or not is_instance_valid(guardian) or not is_instance_valid(terrain_profile):
		return
	_build_hud()
	_build_valley_interaction()
	_connect_level_flow()
	_crear_controlador_progreso()
	SAVE_DATABASE.completar_entrada_nivel(player.obtener_secciones_guardables())
	_show_message("EL VALLE DEL EQUILIBRIO  ·  PRIMERA RUN", 4.0)
	level_transitions.resume_temple()

func _prepare_level_state() -> void:
	TranslationServer.set_locale(GAME_SETTINGS_SCRIPT.get_language())  # Aplica el idioma guardado incluso si se ejecuta el nivel directamente.
	_translate_level_labels()
	process_mode = Node.PROCESS_MODE_ALWAYS  # Define si el nodo procesa durante la pausa del juego.
	quest_manager = QUEST_MANAGER_SCRIPT.new()  # Crea el gestor de progreso para esta partida.
	quest_manager.name = "QuestManager"  # Facilita localizar el estado narrativo en el árbol remoto.
	add_child(quest_manager)  # Mantiene el progreso disponible para todo el nivel.
	combat_rewards.hit_effect_requested.connect(combat_effects.spawn_enemy_hit_effect)
	combat_rewards.world_drop_spawned.connect(_register_valley_node)
	combat_rewards.npc_registered.connect(_register_valley_node)

func _crear_controlador_progreso() -> void:
	if not is_instance_valid(controlador_progreso):
		push_error("Falta ControladorProgresoNivel en la escena nivel_1.")
		return
	controlador_progreso.configurar(quest_manager, world_art, self)
	if is_instance_valid(hud):
		hud.set_world_corrupted(controlador_progreso.mundo_corrupto())

func _connect_level_flow() -> void:
	level_transitions.configure(self, player, player_camera, PHYSICS_LAYERS.PLAYER_WORLD_MASK, PHYSICS_LAYERS.PLAYER_TEMPLE_MASK)
	level_transitions.temple_exit_requested.connect(leave_water_temple)
	level_transitions.merchant_shop_exit_requested.connect(_leave_merchant_shop)
	_cache_valley_state()  # Guarda el estado del valle antes de alternar a otra zona.
	_build_gameplay_flow()

func _build_gameplay_flow() -> void:
	gameplay_flow = FLOW_CONTROLLER_SCRIPT.new() as FLOW_CONTROLLER_SCRIPT
	gameplay_flow.name = "GameplayFlowController"
	add_child(gameplay_flow)
	gameplay_flow.configure(hud, inventory_overlay, dialogue_controller, level_transitions, player)
	gameplay_flow.magic_slot_requested.connect(_cast_touch_magic)
	gameplay_flow.magic_slot_selected.connect(_select_magic_slot)
	gameplay_flow.attack_requested.connect(_attack_from_touch)
	gameplay_flow.interact_requested.connect(_interact_from_touch)
	gameplay_flow.fruit_choice_requested.connect(_resolve_fruit_choice)

func _build_valley_interaction() -> void:
	valley_interaction = VALLEY_INTERACTION_SCRIPT.new() as VALLEY_INTERACTION_SCRIPT
	valley_interaction.name = "ValleyInteractionCoordinator"
	add_child(valley_interaction)
	valley_interaction.configure(player, interaction_controller, guardian, temple_actuator, merchant_shop_actuator, cave_gate, combat_rewards, terrain_profile, quest_manager, hud.get_contextual_prompt())
	player.configure_gameplay_services(combat_rewards, combat_effects, valley_interaction)
	combat_rewards.message_requested.connect(valley_interaction.show_message)

func _cast_touch_magic(slot_index: int) -> void:  # Selecciona y lanza una magia desde uno de los botones de color.
	_select_magic_slot(slot_index)  # Selecciona la ranura que corresponde al botón tocado.
	if is_instance_valid(player):  # Comprueba que el personaje esté disponible.
		player.cast_selected_magic()  # Lanza el hechizo de la ranura activa inmediatamente.

func _attack_from_touch() -> void:  # Ejecuta un ataque nuevo cada vez que se toca el botón azul.
	if is_instance_valid(player):  # Comprueba que el protagonista esté disponible.
		player.perform_attack()  # Ejecuta el ataque directamente, sin depender de pulsaciones sintéticas.

func _interact_from_touch() -> void:  # Ejecuta con el botón naranja la acción contextual de la tecla E.
	if in_merchant_shop:
		level_transitions.interact_with_merchant_shop()
		return
	if is_instance_valid(merchant_shop_actuator) and is_instance_valid(player) and merchant_shop_actuator.overlaps_body(player):
		merchant_shop_actuator.call("activate")
		return
	if in_water_temple:  # Comprueba si la partida está dentro del templo cenital.
		if is_instance_valid(water_temple):  # Comprueba que la escena del templo siga disponible.
			water_temple.interact()  # Activa la runa, válvula o altar más cercano.
		return  # Evita procesar los objetos del valle dentro del templo.
	valley_interaction.dispatch_current_interaction()

func _process(delta: float) -> void:  # Actualiza interacción, ventanas y estado de juego en cada fotograma.
	if Engine.is_editor_hint():  # Impide ejecutar controles e interacciones mientras solo se previsualiza el nivel.
		return  # Evita errores de InputMap y referencias vacías en el editor.
	_update_guardian_facing()  # Mantiene a la Guardiana mirando al jugador durante el juego y los diálogos.
	if not gameplay_flow.can_use_world_actions():
		return
	if in_merchant_shop:
		return
	valley_interaction.process_world(delta, in_water_temple)

func _cache_valley_state() -> void:
	level_transitions.cache_level_nodes(get_children(), [player, hud, level_transitions, combat_effects, valley_interaction])

func _register_valley_node(node: Node) -> void:
	level_transitions.register_valley_node(node)

func _enter_water_temple() -> void:
	if in_water_temple or transition_in_progress:
		return
	if not is_instance_valid(temple_actuator):
		push_error("Falta el nodo ActuadorPuertaTemplo en scenes/levels/nivel_1.tscn.")
		return
	if not bool(temple_actuator.call("is_unlocked", quest_manager)):
		return
	var destination_scene: PackedScene = temple_actuator.get("destination_scene") as PackedScene
	if destination_scene == null:
		push_error("ActuadorPuertaTemplo no tiene una escena de destino asignada.")
		return
	await level_transitions.enter_water_temple(destination_scene)
	combat_effects.set_valley_environment_visible(not in_water_temple)

func leave_water_temple() -> void:
	if not in_water_temple or transition_in_progress:
		return
	var water_magic_obtained: bool = await level_transitions.leave_water_temple()
	combat_effects.set_valley_environment_visible(not in_water_temple)
	_show_message("MAGIA DEL AGUA OBTENIDA  ·  El valle te espera" if water_magic_obtained else "VOLVISTE AL VALLE  ·  Puedes regresar al templo cuando quieras", 5.0)

func _enter_merchant_shop(destination_scene: PackedScene) -> void:
	if transition_in_progress or in_merchant_shop:
		return
	await level_transitions.enter_merchant_shop(destination_scene, dialogue_controller, quest_manager)

func _leave_merchant_shop() -> void:
	if not in_merchant_shop or transition_in_progress:
		return
	await level_transitions.leave_merchant_shop()

func _build_level() -> void:  # Resuelve y configura las instancias editables que ya están en el nivel.
	world_art = get_node_or_null(ruta_escenario) as Node2D
	if not is_instance_valid(world_art):
		push_error("La referencia Escenario del Inspector no apunta a un Node2D válido.")
		return
	terrain_profile = get_node_or_null(ruta_terreno_valle) as VALLEY_TERRAIN_SCRIPT
	player = get_node_or_null(ruta_nahui) as PLAYER_SCRIPT
	guardian = get_node_or_null(ruta_guardiana) as GUARDIAN_SCRIPT
	if not is_instance_valid(terrain_profile) or not is_instance_valid(player) or not is_instance_valid(guardian):
		push_error("Revisa las referencias Terreno, Nahui y Guardiana en el Inspector de nivel_1.")
		return
	player.process_mode = Node.PROCESS_MODE_PAUSABLE  # Define si el nodo procesa durante la pausa del juego.
	player.position = _grounded_spawn_position(ruta_aparicion_nahui, player.position)
	combat_rewards.bind_player(player)
	interaction_controller = get_node_or_null(ruta_controlador_interacciones) as INTERACTION_CONTROLLER_SCRIPT
	if not is_instance_valid(interaction_controller):
		push_error("Nahui necesita el componente ControladorInteracciones para usar objetos y NPCs.")
		player = null
		return
	player_camera = get_node_or_null(ruta_camara_nahui) as Camera2D
	if not is_instance_valid(player_camera):
		push_error("La ruta de la cámara de Nahui no apunta a una Camera2D válida.")
		player = null
		return
	interaction_controller.temple_requested.connect(_enter_water_temple)
	interaction_controller.guardian_requested.connect(_interact_with_guardian)
	interaction_controller.npc_requested.connect(_interact_with_npc)
	if is_instance_valid(merchant_shop_actuator):
		merchant_shop_actuator.connect("entry_requested", _enter_merchant_shop)
	player_camera.make_current()
	combat_effects.bind_camera(player_camera)
	valley_parallax.bind_camera(player_camera, world_width)
	guardian.position = _grounded_spawn_position(ruta_aparicion_guardiana, guardian.position)
	guardian.configure_missions(quest_manager)  # Inyecta el guardado del nivel en el componente de misión propio de la Guardiana.
	_set_guardian_animation("idle")  # Muestra la animación de reposo de la escena independiente.
	# El contenido visual del nivel ya está guardado en nivel_1.tscn.

func _build_hud() -> void:
	hud = HUD_SCENE.instantiate() as HUD_SCRIPT
	add_child(hud)
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	dialogue_controller.bind_hud(hud)
	dialogue_controller.choice_selected.connect(_resolve_fruit_choice)
	dialogue_controller.dialogue_started.connect(_on_dialogue_started)
	dialogue_controller.dialogue_closed.connect(_on_dialogue_closed)
	hud.bind_character(player)
	inventory_overlay = hud.get_inventory_screen()

func _translate_level_labels() -> void:
	for node in get_tree().get_nodes_in_group("level_labels"):
		if node is Label:
			var label := node as Label
			label.text = TranslationServer.translate(label.text)
func _update_inventory_ui() -> void:  # Delega el refresco visual a la escena desacoplada.
	if inventory_overlay == null or player == null:
		return
	hud.refresh_inventory()

func _select_magic_slot(slot_index: int) -> void:  # Cambia la ranura activa del personaje.
	if slot_index < 0 or slot_index >= 4:  # Comprueba que el índice corresponda a una de las cuatro ranuras.
		return  # Ignora un índice fuera del selector.
	player.select_magic_slot(slot_index)  # Nahui guarda la selección y avisa directamente al HUD mediante spell_loadout_changed.

func _interact_with_guardian() -> void:  # Coordina la misión de la Guardiana con la interfaz común de diálogo.
	_set_guardian_animation("gesture")  # Pide una animación de gesto si la hoja de sprites la incluye.
	if dialogue_open:  # Comprueba si ya hay una conversación abierta.
		if dialogue_mode != "choice":  # Permite cerrar los diálogos normales con otra interacción.
			dialogue_controller.close_dialogue()  # Cierra la conversación actual y reanuda el juego.
		return  # Evita iniciar otro diálogo mientras el panel ya está abierto.
	var result: MISSION_RESULT_SCRIPT = guardian.interact_with_player(player)
	_present_guardian_mission_result(result)  # Presenta el resultado mediante la interfaz compartida.

func _present_guardian_mission_result(result: MISSION_RESULT_SCRIPT) -> void:
	if result == null:
		return
	if result.inventory_changed:
		_update_inventory_ui()
	if result.corrupt_world and is_instance_valid(controlador_progreso):
		controlador_progreso.aplicar_corrupcion_mundo()
	if result.kind == MISSION_RESULT_SCRIPT.Kind.CHOICE:
		dialogue_controller.show_choice(result.speaker, result.text)
	else:
		var dialogue_lines: Array[String] = []
		for line in result.lines:
			dialogue_lines.append(line)
		dialogue_controller.show_sequence(result.speaker, dialogue_lines, result.mode)

func _on_dialogue_started(mode: String) -> void:
	gameplay_flow.dialogue_started()
	if mode != "npc":
		_set_guardian_animation("dialogue")

func _on_dialogue_closed(mode: String) -> void:
	if mode != "npc":
		_set_guardian_animation("idle")
	gameplay_flow.dialogue_closed()

func _set_guardian_animation(state: String) -> void:  # Solicita a la escena de la Guardiana su animación actual.
	if not is_instance_valid(guardian) or not is_instance_valid(player):  # Espera a que ambos personajes estén disponibles.
		return  # Evita consultar posiciones durante la construcción del nivel.
	guardian.play_state(state, player.global_position.x)  # Deja que la Guardiana cambie de estado y mire al jugador.

func _update_guardian_facing() -> void: # Actualiza la orientación sin reiniciar la animación en curso.
	if not is_instance_valid(guardian) or not is_instance_valid(player): # Espera a que la escena de la Guardiana y el jugador existan.
		return # Evita consultar actores antes de construirlos.
	guardian.face_player(player.global_position.x) # Delegar la orientación conserva la animación activa dentro de su escena.

func _interact_with_npc(_npc: ENEMY_SCRIPT) -> void:  # Usa un guion propio o el perfil reutilizable de aldeano genérico.
	dialogue_controller.show_npc_dialogue(_npc, quest_manager)

func _resolve_fruit_choice(accept: bool) -> void:  # Delega la decisión narrativa al componente de misión de la Guardiana.
	var result: MISSION_RESULT_SCRIPT = guardian.resolve_fruit_choice(accept, player)
	if result == null:
		return
	_present_guardian_mission_result(result)

func _show_message(value: String, duration: float) -> void:  # Muestra un mensaje temporal en la interfaz.
	if is_instance_valid(valley_interaction):
		valley_interaction.show_message(value, duration)

func _grounded_spawn_position(marker_path: NodePath, fallback_position: Vector2) -> Vector2:
	var marker := get_node_or_null(marker_path) as Marker2D
	if not is_instance_valid(marker):
		push_warning("No se encontró el marcador de aparición '%s'; se conserva la posición guardada del personaje." % marker_path)
		return fallback_position
	return terrain_profile.grounded_spawn_position(marker, fallback_position) if is_instance_valid(terrain_profile) else fallback_position
