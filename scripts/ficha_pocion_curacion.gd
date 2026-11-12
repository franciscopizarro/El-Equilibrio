extends "res://scripts/item_definition.gd"
class_name FichaPocionCuracion

@export_group("Curación gradual")
@export_range(0.1, 100.0, 0.1) var porcentaje_vida_por_segundo := 5.0
@export_range(0.1, 120.0, 0.1) var duracion_segundos := 6.0
@export_range(1, 99, 1) var cargas_por_frasco := 4
@export_group("Apariencia del líquido")
## Orden: 100 %, 75 %, 50 %, 25 %, 0 %.
@export var texturas_cargas: Array[Texture2D] = []

func obtener_porcentaje() -> float:
	return porcentaje_vida_por_segundo

func to_dictionary() -> Dictionary:
	var datos := super.to_dictionary()
	datos.merge({"porcentaje_vida_por_segundo": porcentaje_vida_por_segundo, "duracion_curacion": duracion_segundos, "cargas_maximas": cargas_por_frasco, "texturas_cargas": texturas_cargas}, true)
	return datos
