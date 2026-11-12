extends Resource
class_name FichaObjeto

@export var id: StringName
@export var nombre_objeto: String
@export_multiline var descripcion: String
@export_enum("misión", "consumible", "material", "moneda", "equipamiento") var categoria := "material"
@export var apilable := false
@export_range(1, 999, 1) var tamano_maximo_pila := 99
@export var se_puede_usar := false
@export_range(0, 999999, 1) var valor := 0
@export_range(0, 999999, 1) var precio := 0
@export_group("Precios del mercado")
## Oro que paga el jugador para comprar una unidad. -1 usa Precio o Valor.
## 0 impide comprar este objeto.
@export_range(-1, 999999, 1) var precio_compra_jugador := -1
## Oro que recibe el jugador al vender una unidad. -1 usa el multiplicador de Ivo.
## 0 impide vender este objeto. Los objetos de misión nunca se venden.
@export_range(-1, 999999, 1) var precio_venta_jugador := -1
@export_group("Estado inicial de cada pieza")
## Datos propios de cada copia; todavía no se aplica desgaste automático.
@export_range(1.0, 10000.0, 1.0) var durabilidad_maxima := 100.0
@export_range(0, 100, 1) var nivel_mejora_inicial := 0
@export_group("Equipamiento")
@export_enum("ninguna", "casco", "hombros", "pecho", "manos", "piernas", "botas", "arma", "escudo") var ranura_equipo := "ninguna"
@export var bonificacion_vida_maxima := 0.0
@export var bonificacion_aliento_maximo := 0.0
@export var bonificacion_mana_maximo := 0.0
@export var bonificacion_armadura := 0.0
@export var bonificacion_danio_ataque := 0.0
@export var bonificacion_fuerza := 0.0
@export var bonificacion_agilidad := 0.0
@export var bonificacion_poder_espiritual := 0.0
@export_group("Combate del arma")
@export var danio_base_arma := 0.0
@export_enum("ninguno", "fuerza", "agilidad", "espíritu") var atributo_escalado_arma := "ninguno"
@export_range(0.0, 10.0, 0.05) var coeficiente_escalado_arma := 0.0
@export_range(-1.0, 999.0, 0.5) var costo_aliento_ataque := -1.0
@export_range(0.0, 999.0, 0.5) var costo_mana_ataque := 0.0
@export_range(-1.0, 999.0, 0.5) var costo_aliento_espiritu := -1.0
@export_range(-1.0, 999.0, 0.5) var costo_mana_espiritu := -1.0
@export_range(-1.0, 999.0, 0.5) var costo_aliento_agua := -1.0
@export_range(-1.0, 999.0, 0.5) var costo_mana_agua := -1.0
@export var bonificacion_danio_espiritual := 0.0
@export var bonificacion_danio_agua := 0.0
@export var coeficiente_escalado_magia := 0.0
@export var icono: Texture2D
@export var fotogramas_apariencia: SpriteFrames

func to_dictionary() -> Dictionary:
	return {
		"id": str(id),
		"display_name": nombre_objeto,
		"description": descripcion,
		"category": categoria,
		"stackable": apilable,
		"max_stack_size": tamano_maximo_pila,
		"usable": se_puede_usar,
		"value": valor,
		"price": precio,
		"player_buy_price": precio_compra_jugador,
		"player_sell_price": precio_venta_jugador,
		"equipment_slot": ranura_equipo,
		"durabilidad_maxima": durabilidad_maxima,
		"nivel_mejora_inicial": nivel_mejora_inicial,
		"max_health_bonus": bonificacion_vida_maxima,
		"max_stamina_bonus": bonificacion_aliento_maximo,
		"max_mana_bonus": bonificacion_mana_maximo,
		"defense_bonus": bonificacion_armadura,
		"attack_damage_bonus": bonificacion_danio_ataque,
		"strength_bonus": bonificacion_fuerza,
		"agility_bonus": bonificacion_agilidad,
		"spirit_power_bonus": bonificacion_poder_espiritual,
		"weapon_base_damage": danio_base_arma,
		"weapon_scaling_attribute": atributo_escalado_arma,
		"weapon_scaling_coefficient": coeficiente_escalado_arma,
		"attack_stamina_cost": costo_aliento_ataque,
		"attack_mana_cost": costo_mana_ataque,
		"spirit_stamina_cost": costo_aliento_espiritu,
		"spirit_mana_cost": costo_mana_espiritu,
		"water_stamina_cost": costo_aliento_agua,
		"water_mana_cost": costo_mana_agua,
		"spirit_damage_bonus": bonificacion_danio_espiritual,
		"water_damage_bonus": bonificacion_danio_agua,
		"magic_scaling_coefficient": coeficiente_escalado_magia,
		"icon": icono,
		"appearance_frames": fotogramas_apariencia
	}
