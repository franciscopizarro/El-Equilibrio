extends Area2D

@export_range(0.1, 10.0, 0.1) var duracion_dispersion := 2.0
@export_range(0.0, 50.0, 1.0) var desplazamiento_suave := 12.0

@onready var capa_densa: Sprite2D = $NieblaDensa
@onready var capa_suave: Sprite2D = $NieblaSuave
var tiempo := 0.0
var dispersada := false

func _ready() -> void:
	body_entered.connect(_al_entrar)

func _process(delta: float) -> void:
	if dispersada:
		return
	tiempo += delta
	capa_densa.position.x = sin(tiempo * 0.4) * desplazamiento_suave
	capa_suave.position.x = -sin(tiempo * 0.3) * desplazamiento_suave

func _al_entrar(cuerpo: Node2D) -> void:
	if dispersada or not cuerpo is PlayerCharacter:
		return
	dispersada = true
	var animacion := create_tween().set_parallel(true)
	animacion.tween_property(self, "modulate:a", 0.0, duracion_dispersion)
	animacion.tween_property(capa_densa, "position:x", capa_densa.position.x - 65.0, duracion_dispersion)
	animacion.tween_property(capa_suave, "position:x", capa_suave.position.x + 65.0, duracion_dispersion)
	animacion.chain().tween_callback(queue_free)
