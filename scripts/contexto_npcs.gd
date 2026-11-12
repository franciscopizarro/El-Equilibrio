extends Node
## Nahui enlaza automáticamente los NPC existentes y los que aparezcan después.
var _jugador: Node
func _ready() -> void:
	_jugador = get_parent()
	get_tree().node_added.connect(_al_agregar_nodo)
	call_deferred("_vincular_existentes")

func _al_agregar_nodo(nodo: Node) -> void:
	if nodo.is_in_group("personajes_npc"):
		call_deferred("_vincular_diferido", weakref(nodo))
	elif nodo.is_in_group("gestores_misiones") or nodo.is_in_group("recompensas_combate"):
		call_deferred("_vincular_existentes")

func _vincular_existentes() -> void:
	for npc in get_tree().get_nodes_in_group("personajes_npc"):
		_vincular(npc)

func _vincular(npc: Node) -> void:
	if not is_instance_valid(npc) or npc.is_queued_for_deletion() or not is_instance_valid(_jugador):
		return
	var jugador_actual: Node = npc.obtener_jugador_contexto()
	if is_instance_valid(jugador_actual) and jugador_actual != _jugador:
		return
	var gestor: Node = npc.obtener_gestor_contexto()
	if not is_instance_valid(gestor):
		gestor = _servicio_cercano(npc, "gestores_misiones")
	npc.configure_context(_jugador, gestor)
	var recompensas := _servicio_cercano(npc, "recompensas_combate")
	if is_instance_valid(recompensas):
		recompensas.register_enemy(npc)

func _servicio_cercano(npc: Node, grupo: String) -> Node:
	var rama := npc.get_parent()
	while rama != null:
		for hijo in rama.get_children():
			if hijo.is_in_group(grupo):
				return hijo
		rama = rama.get_parent()
	return null

func _vincular_diferido(referencia: WeakRef) -> void:
	var npc: Node = referencia.get_ref() as Node
	if is_instance_valid(npc):
		_vincular(npc)
