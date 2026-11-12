extends Resource
class_name CatalogoObjetos

@export var items: Array[FichaObjeto] = []

func get_item(item_id: String) -> FichaObjeto:
	for item in items:
		if item != null and str(item.id) == item_id:
			return item
	return null

func get_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for item in items:
		if item != null:
			entries.append(item.to_dictionary())
	return entries
