extends Resource
@export_group("Hechos del mundo")
## ID estable → descripción en español que se anota en el diario.
@export var descripciones: Dictionary = {}
@export_group("Información privada")
@export var hechos_privados: Array[String] = []
