extends Marker2D
## Ubicalo sobre una zona caminable. No mueve ni recoge objetos.
@export_multiline var comentario := "Me pregunto cómo estará el río."
@export_range(20.0, 1000.0, 10.0) var radio_atraccion := 900.0
@export var banderas_excluidas: Array[String] = []
@export var id_interes := ""
## IDs de oficios a los que este lugar les interesa especialmente.
@export var roles_preferidos: Array[String] = []
## Opcional: hecho realmente observable al llegar (no un secreto que no pueda ver).
@export var hecho_observado := ""

func clave_interes() -> String:
	return id_interes if not id_interes.is_empty() else str(get_path()).trim_prefix("/root/")

func disponible(consultar: Callable) -> bool:
	for bandera in banderas_excluidas:
		if consultar.call(bandera):
			return false
	return true

func _enter_tree() -> void:
	add_to_group("puntos_interes_npc")
