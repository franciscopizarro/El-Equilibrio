extends Node
## Esquiva muros y comprueba un arco de salto completo antes de salvar un obstáculo bajo.
var bloqueado := false
var _saltando := false
var _velocidad_salto := 0.0
var _tiempo_salto := 0.0
@onready var cuerpo: CharacterBody2D = get_parent() as CharacterBody2D

func en_salto() -> bool:
	return _saltando

func continuar_salto(delta: float) -> float:
	_tiempo_salto += delta
	if (cuerpo.is_on_floor() and _tiempo_salto > 0.1) or _tiempo_salto > 2.0:
		_saltando = false
		return 0.0
	return _velocidad_salto

func resolver(velocidad: float, perfil: Resource, delta: float) -> float:
	bloqueado = false
	if _saltando:
		return continuar_salto(delta)
	if absf(velocidad) < 0.01 or not cuerpo.is_on_floor():
		return 0.0
	var direccion := signf(velocidad)
	var pies := cuerpo.global_position
	var adelante := pies + Vector2(direccion * perfil.distancia_deteccion, 0)
	var pared := _rayo(pies + Vector2(0,-25), adelante + Vector2(0,-25))
	if pared.is_empty():
		pared = _rayo(pies + Vector2(0,-6), adelante + Vector2(0,-6))
	if not pared.is_empty() and Vector2(pared.normal).y < -0.65:
		pared = {} # Una pendiente transitable es suelo, no un muro.
	var suelo := _rayo(adelante + Vector2(0,-80), adelante + Vector2(0,55))
	if pared.is_empty() and not suelo.is_empty():
		return velocidad
	# No se salta al vacío: el salto es para obstáculos con suelo, no precipicios.
	if not pared.is_empty() and not suelo.is_empty() and perfil.saltar_obstaculos and puede_saltar(direccion, perfil):
		_saltando = true
		_tiempo_salto = 0.0
		_velocidad_salto = direccion * perfil.velocidad_horizontal_salto
		cuerpo.velocity.y = -perfil.impulso_salto
		return _velocidad_salto
	bloqueado = true
	return 0.0

func _rayo(desde: Vector2, hasta: Vector2) -> Dictionary:
	var consulta := PhysicsRayQueryParameters2D.create(desde, hasta, 1)
	consulta.exclude = [cuerpo.get_rid()]
	return cuerpo.get_world_2d().direct_space_state.intersect_ray(consulta)

func puede_saltar(direccion: float, perfil: Resource) -> bool:
	var colision := cuerpo.get_node_or_null("ColisionCuerpo") as CollisionShape2D
	if colision == null or colision.shape == null:
		return false
	var gravedad := maxf(1.0, cuerpo.get_gravity().y)
	var duracion: float = 2.0 * perfil.impulso_salto / gravedad
	var distancia: float = perfil.velocidad_horizontal_salto * duracion
	# Primero exige un apoyo al final; una pared alta no cuenta como suelo de llegada.
	var aterrizaje := cuerpo.global_position + Vector2(direccion * distancia, 0)
	if absf(aterrizaje.x - cuerpo.origin_x) > perfil.radio_paseo:
		return false
	var apoyo := _rayo(aterrizaje + Vector2(0,-18), aterrizaje + Vector2(0,35))
	if apoyo.is_empty():
		return false
	var espacio := cuerpo.get_world_2d().direct_space_state
	var consulta := PhysicsShapeQueryParameters2D.new()
	consulta.shape = colision.shape
	consulta.collision_mask = 1
	consulta.exclude = [cuerpo.get_rid()]
	consulta.margin = 0.1
	# Comprueba cuerpo completo y techo, no solo un punto que podría atravesar una caja.
	for muestra in range(1, 12):
		var tiempo: float = duracion * float(muestra) / 12.0
		var desplazamiento := Vector2(direccion * perfil.velocidad_horizontal_salto * tiempo, -perfil.impulso_salto * tiempo + 0.5 * gravedad * tiempo * tiempo)
		consulta.transform = colision.global_transform.translated(desplazamiento)
		if not espacio.intersect_shape(consulta, 1).is_empty():
			return false
	return true
