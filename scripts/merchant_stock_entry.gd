extends Resource
class_name EntradaStockComerciante

@export var ficha_objeto: FichaObjeto
@export_range(0, 9999, 1) var cantidad := 0

## Revisión del catálogo en que se añadió esta mercancía.
@export_range(1, 999, 1) var revision_incorporacion := 1
