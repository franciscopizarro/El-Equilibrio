extends CharacterBody2D  # Base común para personajes que se mueven y reciben daño.

@export_group("Atributos del personaje")
@export var nivel_personaje := 1
@export var vida_maxima := 100.0
@export var aliento_maximo := 100.0
@export var mana_maximo := 0.0
@export var regeneracion_mana := 0.0
@export var velocidad_movimiento := 130.0
@export var danio_ataque := 0.0
@export var fuerza := 10.0
@export var agilidad := 10.0
@export var poder_espiritual := 10.0
@export var armadura := 0.0

var health := 100.0  # Vida actual independiente para cada instancia.
var stamina := 100.0  # Aliento actual independiente para cada instancia.
var mana := 0.0  # Maná actual independiente para cada instancia.

func _ready() -> void:  # Inicializa el estado actual a partir de las propiedades editables.
	health = vida_maxima
	stamina = aliento_maximo
	mana = mana_maximo

func apply_health_damage(amount: float) -> float:  # Aplica daño común y mantiene la vida entre cero y su máximo.
	health = clampf(health - maxf(amount, 0.0), 0.0, vida_maxima)
	return health  # Permite que cada clase derivada resuelva su propia reacción al daño.
