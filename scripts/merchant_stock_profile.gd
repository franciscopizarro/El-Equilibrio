extends Resource
class_name PerfilStockComerciante

@export var id_comerciante: StringName = &"merchant"
@export_range(0, 999999, 1) var oro_inicial := 100
@export_range(0.0, 1.0, 0.05) var multiplicador_precio_recompra := 0.5
@export var mercaderia_inicial: Array[EntradaStockComerciante] = []

## Aumentar al incorporar entradas nuevas a comerciantes de partidas existentes.
@export_range(1, 999, 1) var revision_catalogo := 1
