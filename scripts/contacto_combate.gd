extends RefCounted
## Comprobación compartida de paredes para ataques, percepción y acuerdos.
static func linea_libre(origen: Node2D, destino: Node2D) -> bool:
	if not is_instance_valid(origen) or not is_instance_valid(destino) or origen.get_world_2d() != destino.get_world_2d():
		return false
	var consulta := PhysicsRayQueryParameters2D.create(origen.global_position + Vector2(0,-35), destino.global_position + Vector2(0,-35), 1)
	var excluir: Array[RID] = []
	if origen is CollisionObject2D:
		excluir.append(origen.get_rid())
	if destino is CollisionObject2D:
		excluir.append(destino.get_rid())
	consulta.exclude = excluir
	return origen.get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()
