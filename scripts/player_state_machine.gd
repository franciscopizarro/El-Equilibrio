extends Node
## Dos máquinas independientes: locomoción física y acción visual.

const MotionSettings = preload("res://scripts/player_motion_settings.gd")
const AnimationRule = preload("res://scripts/player_animation_rule.gd")

signal movimiento_cambiado(anterior: String, actual: String)
signal accion_cambiada(anterior: String, actual: String)

@export var ajustes: MotionSettings = preload("res://data/player/movimiento_nahui.tres")
@export var animaciones: Array[AnimationRule] = []
var movimiento := "idle"
var accion := "free"
var transicion_visual := ""
var tiempo_transicion := 0.0

func mover(actor: CharacterBody2D, delta: float) -> void:
	var multiplicador: float = actor.multiplicador_velocidad_correr if Input.is_action_pressed("sprint") else 1.0
	if actor.top_down_mode:
		var direccion := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		actor.velocity = direccion * ajustes.velocidad_cenital * multiplicador
		if not is_zero_approx(direccion.x):
			actor.facing = int(signf(direccion.x))
		return
	if not actor.is_on_floor():
		actor.velocity.y += actor.get_gravity().y * delta
	var eje := Input.get_axis("move_left", "move_right")
	if not is_zero_approx(eje):
		actor.facing = int(signf(eje))
	var velocidad: float = actor.velocidad_movimiento
	if not actor.is_on_floor():
		velocidad += ajustes.extra_velocidad_aire
	actor.velocity.x = eje * velocidad * multiplicador
	if actor.can_grip_natural_wall() and Input.is_action_pressed("move_up"):
		actor.velocity.y = -55.0
		if Input.is_action_just_pressed("jump"):
			actor.velocity = Vector2(actor.get_wall_normal().x * velocidad * 1.5, ajustes.impulso_salto)
	if Input.is_action_just_pressed("jump") and actor.is_on_floor():
		actor.velocity.y = ajustes.impulso_salto

func actualizar(actor: CharacterBody2D) -> void:
	var siguiente := "idle"
	if not actor.top_down_mode and not actor.is_on_floor():
		siguiente = "rise" if actor.velocity.y < 0.0 else "fall"
	elif actor.landing_time > 0.0 and not actor.top_down_mode:
		siguiente = "land"
	elif actor.velocity.length_squared() > 25.0:
		siguiente = "run" if Input.is_action_pressed("sprint") and not actor.top_down_mode else "walk"
	if movimiento != siguiente:
		var anterior := movimiento
		movimiento = siguiente
		if not actor.top_down_mode and anterior == "walk" and siguiente == "run":
			_iniciar_transicion("walk_to_run", ajustes.duracion_caminar_a_correr)
		elif not actor.top_down_mode and anterior == "run" and siguiente == "rise":
			_iniciar_transicion("run_to_jump", ajustes.duracion_carrera_a_salto)
		elif not actor.top_down_mode and anterior == "fall" and siguiente == "land" and absf(actor.velocity.x) > 25.0 and Input.is_action_pressed("sprint"):
			_iniciar_transicion("fall_to_run", ajustes.duracion_caida_a_carrera)
		elif not actor.top_down_mode and anterior == "fall" and siguiente == "land" and absf(actor.velocity.x) > 25.0 and not Input.is_action_pressed("sprint"):
			_iniciar_transicion("fall_to_walk", ajustes.duracion_salto_a_caminar)
		elif transicion_visual != "" and siguiente not in ["rise", "land", "run", "walk"]:
			transicion_visual = ""
			tiempo_transicion = 0.0
		movimiento_cambiado.emit(anterior, movimiento)
	if transicion_visual != "":
		tiempo_transicion = maxf(0.0, tiempo_transicion - actor.get_physics_process_delta_time())
		if tiempo_transicion <= 0.0 or actor.top_down_mode or (transicion_visual == "walk_to_run" and movimiento != "run") or (transicion_visual == "run_to_jump" and movimiento != "rise") or (transicion_visual == "fall_to_run" and movimiento not in ["land", "run"]) or (transicion_visual == "fall_to_walk" and movimiento not in ["land", "walk"]):
			transicion_visual = ""
	var nueva_accion := "free"
	if actor.dead:
		nueva_accion = "death"
	elif actor.damaged_flash > 0.0:
		nueva_accion = "hurt"
	elif actor.attack_time > 0.0:
		nueva_accion = "attack"
	elif actor.magic_time > 0.0:
		nueva_accion = "cast"
	if accion != nueva_accion:
		var anterior := accion
		accion = nueva_accion
		accion_cambiada.emit(anterior, accion)

func puede_iniciar(actor: CharacterBody2D) -> bool:
	return not actor.dead and actor.damaged_flash <= 0.0 and (ajustes.acciones_simultaneas or (actor.attack_time <= 0.0 and actor.magic_time <= 0.0))

func regla_visual() -> AnimationRule:
	var estado := estado_visual()
	for regla in animaciones:
		if regla != null and regla.estado_interno() == estado:
			return regla
	return null

func estado_visual() -> String:
	return accion if accion != "free" else (transicion_visual if transicion_visual != "" else movimiento)

func _iniciar_transicion(nombre: String, duracion: float) -> void:
	transicion_visual = nombre if duracion > 0.0 else ""
	tiempo_transicion = maxf(0.0, duracion)
